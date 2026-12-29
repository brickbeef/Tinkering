# Bot mumble speech for the Unvanquished home server.
# Tails home-server/game/games.log. When a bot's chat line (Say / SayTeam) shows up,
# it plays a short mumble in that bot's voice: a deep Space Marine "battle brother"
# helmet-vox voice for Humans (baritone glottal source, vocal-tract formants,
# consonants, military cadence, helmet radio band + squelch), and a deep guttural
# xeno growl/hiss/chitter for Aliens.
# Each bot name gets its own pitch, and longer messages get more syllables.
# Started hidden by start-server.ps1 and join-server.ps1. Exits when the server stops.
# Uses only Windows PowerShell and .NET (System.Media.SoundPlayer); the DSP is
# in-memory compiled C# (Add-Type).
[CmdletBinding()]
param(
    # Build the syllable banks, then exit.
    [switch]$GenerateOnly,
    # Render one mumble WAV per demo line and play each one. For testing.
    [switch]$Demo,
    # With -Demo, write the WAVs but do not play them.
    [switch]$Silent,
    # Also keep a copy of every rendered utterance WAV in this folder (testing).
    [string]$SaveDir = ''
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

$SampleRate = 22050
$CR = [string][char]13
$projectRoot = Get-UnvProjectRoot
$workDir = Join-Path $projectRoot 'cache\bot-voice'
$bankDir = Join-Path $workDir 'bank'
$logFile = Join-Path $workDir 'bot-voice.log'
$bankVersion = 'v2-battle-brother'
$versionFile = Join-Path $workDir 'voice-bank.version'

function Write-VoiceLog {
    param([string]$Message)
    try {
        $line = '{0} {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Message
        Add-Content -LiteralPath $logFile -Value $line -Encoding ascii
    }
    catch { }
}

# ---------------------------------------------------------------- synthesis (C# DSP)

if (-not ('BattleVox' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;

public static class BattleVox
{
    public const int SR = 22050;
    static readonly double[] HumanF0 = { 78.0, 88.0, 98.0, 108.0, 118.0 };
    static readonly double[] AlienF0 = { 62.0, 70.0, 78.0, 87.0, 96.0 };

    // Deep male vowels: F1, F2, F3.  a o u uh e i
    static readonly double[,] Vowels = {
        { 680, 1120, 2440 },
        { 470,  820, 2380 },
        { 310,  680, 2260 },
        { 580, 1180, 2420 },
        { 440, 1700, 2520 },
        { 290, 1750, 2600 }
    };
    static readonly double[] VowelBw = { 80, 100, 150 };

    // ---------------- biquad ----------------
    class Bq
    {
        double b0 = 1, b1 = 0, b2 = 0, a1 = 0, a2 = 0;
        double z1 = 0, z2 = 0;
        public double P(double x)
        {
            double y = b0 * x + z1;
            z1 = b1 * x - a1 * y + z2;
            z2 = b2 * x - a2 * y;
            return y;
        }
        void Norm(double b0_, double b1_, double b2_, double a0, double a1_, double a2_)
        {
            b0 = b0_ / a0; b1 = b1_ / a0; b2 = b2_ / a0; a1 = a1_ / a0; a2 = a2_ / a0;
        }
        public void Bandpass(double f, double bw)
        {
            f = Clamp(f, 30, SR * 0.45);
            double w = 2 * Math.PI * f / SR;
            double q = f / Math.Max(bw, 10);
            double al = Math.Sin(w) / (2 * q);
            Norm(al, 0, -al, 1 + al, -2 * Math.Cos(w), 1 - al);
        }
        public void Lowpass(double f, double q)
        {
            double w = 2 * Math.PI * Clamp(f, 20, SR * 0.45) / SR;
            double al = Math.Sin(w) / (2 * q);
            double c = Math.Cos(w);
            Norm((1 - c) / 2, 1 - c, (1 - c) / 2, 1 + al, -2 * c, 1 - al);
        }
        public void Highpass(double f, double q)
        {
            double w = 2 * Math.PI * Clamp(f, 20, SR * 0.45) / SR;
            double al = Math.Sin(w) / (2 * q);
            double c = Math.Cos(w);
            Norm((1 + c) / 2, -(1 + c), (1 + c) / 2, 1 + al, -2 * c, 1 - al);
        }
        public void Peak(double f, double q, double db)
        {
            double A = Math.Pow(10, db / 40);
            double w = 2 * Math.PI * f / SR;
            double al = Math.Sin(w) / (2 * q);
            double c = Math.Cos(w);
            Norm(1 + al * A, -2 * c, 1 - al * A, 1 + al / A, -2 * c, 1 - al / A);
        }
    }

    static double Clamp(double v, double lo, double hi) { return v < lo ? lo : (v > hi ? hi : v); }
    static double Lerp(double a, double b, double t) { return a + (b - a) * t; }
    static double Smooth(double t) { t = Clamp(t, 0, 1); return t * t * (3 - 2 * t); }

    class Rng
    {
        uint s;
        public Rng(int seed) { s = (uint)seed; if (s == 0) s = 0x9E3779B9; }
        public double Next()
        {
            s ^= s << 13; s ^= s >> 17; s ^= s << 5;
            return (s / 2147483648.0) - 1.0; // -1..1
        }
        public double U() { return (Next() + 1.0) * 0.5; } // 0..1
        public int Int(int n) { return (int)(U() * n) % n; }
        public double Range(double a, double b) { return a + (b - a) * U(); }
    }

    // ---------------- consonant definitions ----------------
    // kind: 0 none, 1 voiceless plosive, 2 fricative, 3 voiced stop, 4 nasal, 5 liquid/glide
    class Cons
    {
        public int Kind; public double Dur; public double BurstF; public double BurstBw; public double Locus2; public double Locus1;
        public Cons(int k, double d, double bf, double bb, double l1, double l2) { Kind = k; Dur = d; BurstF = bf; BurstBw = bb; Locus1 = l1; Locus2 = l2; }
    }
    // onset pool weighted toward hard marine consonants k t d b g r
    static readonly Cons[] Onsets = {
        new Cons(1, 0.030, 1750, 700, 300, 1800), // k
        new Cons(1, 0.026, 2400, 900, 300, 1800), // t
        new Cons(1, 0.028,  800, 500, 300,  900), // p
        new Cons(1, 0.030, 1700, 700, 300, 1800), // k
        new Cons(3, 0.040,  500, 400, 250, 1700), // d
        new Cons(3, 0.045,  350, 300, 250,  800), // b
        new Cons(3, 0.042, 1400, 600, 250, 1700), // g
        new Cons(5, 0.050,    0,   0, 320, 1100), // r
        new Cons(4, 0.050,    0,   0, 250, 1100), // m
        new Cons(4, 0.050,    0,   0, 280, 1600), // n
        new Cons(2, 0.055, 2300, 800, 300, 1700), // s
        new Cons(2, 0.055, 1850, 600, 300, 1700), // sh
        new Cons(2, 0.045, 1300, 900, 300, 1200), // f
        new Cons(5, 0.045,    0,   0, 280,  700), // w
        new Cons(0, 0.000,    0,   0,   0,    0), // vowel onset
    };
    static readonly Cons[] Codas = {
        new Cons(1, 0.030, 1750, 700, 300, 1800), // k
        new Cons(1, 0.026, 2300, 900, 300, 1800), // t
        new Cons(3, 0.035,  500, 400, 250, 1700), // d
        new Cons(4, 0.055,    0,   0, 280, 1600), // n
        new Cons(2, 0.050, 2200, 800, 300, 1700), // s
        new Cons(5, 0.050,    0,   0, 400, 1200), // r
    };

    class Seg
    {
        public int Type;      // 0 vowel, 1 consonant, 2 gap, 3 alien click
        public Cons C;
        public int Vowel;
        public int NextVowel;
        public double Dur;
        public bool Stressed;
        public double Pos;    // 0..1 position in phrase
    }

    // ---------------- glottal source ----------------
    class Source
    {
        double phase = 0;
        double prevFlow = 0;
        double lp = 0;
        Rng rng;
        public Source(Rng r) { rng = r; }
        // Returns differentiated, slightly lowpassed glottal flow plus aspiration.
        public double Tick(double f0, double breath, double rough)
        {
            double period = SR / Math.Max(f0, 30);
            phase += 1.0 / period;
            if (phase >= 1.0)
            {
                phase -= 1.0;
            }
            double ph = phase;
            double tp = 0.42, tn = 0.18;
            double flow;
            if (ph < tp) { double x = ph / tp; flow = 0.5 * (1 - Math.Cos(Math.PI * x)); }
            else if (ph < tp + tn) { double x = (ph - tp) / tn; flow = Math.Cos(Math.PI * x * 0.5); }
            else flow = 0;
            double d = flow - prevFlow;
            prevFlow = flow;
            // gentle source rolloff
            lp += 0.55 * (d - lp);
            double asp = rng.Next() * breath * (0.25 + 0.75 * flow);
            double r = rough > 0 ? (rng.Next() * rough * 0.15) : 0;
            return lp * 6.0 + asp + r;
        }
        public double Flow { get { return prevFlow; } }
    }

    static double[] RenderHuman(int bucket, int seed, int syllables, bool singleBank, int bankVowel)
    {
        Rng rng = new Rng(seed);
        bucket = ((bucket % 5) + 5) % 5;
        double f0base = HumanF0[bucket];

        // ---- plan the phrase: words of 2-3 syllables
        List<Seg> segs = new List<Seg>();
        int remaining = syllables;
        int[] vowels = new int[syllables];
        for (int k = 0; k < syllables; k++) vowels[k] = singleBank ? bankVowel : rng.Int(6);
        int idx = 0;
        while (remaining > 0)
        {
            int wl = 2 + rng.Int(2);
            if (remaining <= 3) wl = remaining;
            else if (remaining - wl == 1) wl = remaining - 2;
            if (singleBank) wl = 1;
            for (int j = 0; j < wl; j++)
            {
                bool wordStart = j == 0;
                bool wordEnd = j == wl - 1;
                Cons on;
                if (wordStart) on = Onsets[rng.Int(Onsets.Length - 1)]; // words start with a consonant
                else { int pick = rng.Int(Onsets.Length + 3); on = pick >= Onsets.Length ? Onsets[Onsets.Length - 1] : Onsets[pick]; }
                if (on.Kind != 0)
                {
                    Seg cs = new Seg(); cs.Type = 1; cs.C = on; cs.Vowel = vowels[idx]; cs.Dur = on.Dur * rng.Range(0.9, 1.15);
                    segs.Add(cs);
                }
                Seg v = new Seg(); v.Type = 0; v.Vowel = vowels[idx];
                v.NextVowel = (j < wl - 1) ? vowels[idx + 1] : -1;
                v.Dur = rng.Range(0.095, 0.155);
                v.Stressed = wordStart;
                if (wordEnd && wl > 1) v.Dur *= 1.12;
                segs.Add(v);
                if (wordEnd)
                {
                    if (rng.U() < 0.6)
                    {
                        Cons cd = Codas[rng.Int(Codas.Length)];
                        Seg ce = new Seg(); ce.Type = 1; ce.C = cd; ce.Vowel = vowels[idx]; ce.Dur = cd.Dur * rng.Range(0.9, 1.1);
                        ce.NextVowel = -2; // coda marker
                        segs.Add(ce);
                    }
                    if (remaining - wl > 0)
                    {
                        Seg g = new Seg(); g.Type = 2; g.Dur = rng.Range(0.040, 0.070);
                        segs.Add(g);
                    }
                }
                idx++;
            }
            remaining -= wl;
        }

        double total = 0;
        foreach (Seg s in segs) total += s.Dur;
        double acc = 0;
        foreach (Seg s in segs) { s.Pos = (acc + s.Dur * 0.5) / Math.Max(total, 1e-6); acc += s.Dur; }

        // ---- render voice
        List<double> voice = new List<double>();
        Source src = new Source(rng);
        Bq f1 = new Bq(), f2 = new Bq(), f3 = new Bq();
        double vibRate = rng.Range(4.6, 5.6);
        double tGlobal = 0;
        double prevF1 = 500, prevF2 = 1200, prevF3 = 2450;
        double declStart = 1.0, declEnd = -2.6; // semitones

        foreach (Seg s in segs)
        {
            int n = Math.Max(1, (int)(s.Dur * SR));
            if (s.Type == 2)
            {
                for (int i = 0; i < n; i++) { voice.Add(0.0); src.Tick(f0base, 0, 0); }
                tGlobal += s.Dur;
                continue;
            }
            if (s.Type == 1)
            {
                Cons c = s.C;
                bool coda = s.NextVowel == -2;
                int tv = s.Vowel;
                double vF1 = Vowels[tv, 0], vF2 = Vowels[tv, 1], vF3 = Vowels[tv, 2];
                Bq nb = new Bq(); nb.Bandpass(c.BurstF > 0 ? c.BurstF : 1200, c.BurstBw > 0 ? c.BurstBw : 600);
                Bq nlow = new Bq(); nlow.Lowpass(900, 0.7);
                Bq nasalF = new Bq(); nasalF.Bandpass(270, 90);
                Bq nasalF2 = new Bq(); nasalF2.Bandpass(1100, 150);
                int closure = (c.Kind == 1) ? (int)(0.022 * SR) : 0;
                for (int i = 0; i < closure; i++)
                {
                    // silent closure, tiny voice bar for nothing; keep source running for phase continuity
                    src.Tick(f0base, 0, 0);
                    voice.Add(0.0);
                }
                for (int i = 0; i < n; i++)
                {
                    double t = (double)i / n;
                    double x;
                    double f0 = Contour(f0base, s.Pos, declStart, declEnd, vibRate, tGlobal + (double)i / SR, rng, false);
                    if (c.Kind == 1)
                    {
                        // voiceless plosive burst: decaying filtered noise
                        double env = Math.Exp(-5.0 * t) * Math.Min(1.0, i / (0.002 * SR));
                        x = nb.P(rng.Next()) * env * 0.9;
                        src.Tick(f0, 0, 0);
                    }
                    else if (c.Kind == 2)
                    {
                        // fricative: noise with soft attack/decay
                        double env = Math.Sin(Math.PI * Math.Min(1.0, t)) ;
                        env = Math.Pow(env, 0.6);
                        x = nb.P(rng.Next()) * env * 0.55;
                        src.Tick(f0, 0, 0);
                    }
                    else if (c.Kind == 3)
                    {
                        // voiced stop: voice bar then short voiced burst
                        double g = src.Tick(f0 * 0.92, 0.02, 0.2);
                        double env = coda ? (1 - t) : (0.35 + 0.65 * Math.Exp(-6.0 * (1 - t)) * (t > 0.7 ? 1 : 0.4));
                        x = (nlow.P(g) * 0.9 + nb.P(rng.Next()) * 0.25 * Math.Exp(-8.0 * (coda ? t : 1 - t))) * env * 0.8;
                    }
                    else if (c.Kind == 4)
                    {
                        // nasal murmur
                        double g = src.Tick(f0 * 0.95, 0.01, 0.1);
                        double env = Math.Sin(Math.PI * t);
                        x = (nasalF.P(g) * 1.0 + nasalF2.P(g) * 0.25) * (0.4 + 0.6 * env) * 0.9;
                    }
                    else
                    {
                        // liquid/glide: voiced, formants moving from locus toward vowel (or away for coda)
                        double g = src.Tick(f0, 0.02, 0.1);
                        double tt = coda ? 1 - t : t;
                        double a1 = Lerp(c.Locus1, vF1, Smooth(tt));
                        double a2 = Lerp(c.Locus2, vF2, Smooth(tt));
                        if (i % 8 == 0) { f1.Bandpass(a1, 80); f2.Bandpass(a2, 110); f3.Bandpass(vF3, 160); }
                        x = (f1.P(g) + 0.5 * f2.P(g) + 0.2 * f3.P(g)) * (0.55 + 0.45 * Math.Sin(Math.PI * t));
                    }
                    voice.Add(x);
                }
                tGlobal += s.Dur;
                prevF1 = vF1; prevF2 = vF2; prevF3 = vF3;
                continue;
            }

            // vowel nucleus
            int nv = s.Vowel;
            double tF1 = Vowels[nv, 0], tF2 = Vowels[nv, 1], tF3 = Vowels[nv, 2];
            // start from previous locus
            double sF1 = prevF1, sF2 = prevF2, sF3 = prevF3;
            double eF1 = tF1, eF2 = tF2, eF3 = tF3;
            if (s.NextVowel >= 0)
            {
                // anticipate next vowel at the tail (coarticulation)
                eF1 = Lerp(tF1, Vowels[s.NextVowel, 0], 0.25);
                eF2 = Lerp(tF2, Vowels[s.NextVowel, 1], 0.30);
                eF3 = Lerp(tF3, Vowels[s.NextVowel, 2], 0.20);
            }
            double stress = s.Stressed ? 1.0 : 0.82;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / n;
                double glideIn = Smooth(t / 0.35);
                double glideOut = Smooth((t - 0.7) / 0.3);
                double a1 = Lerp(Lerp(sF1, tF1, glideIn), eF1, glideOut);
                double a2 = Lerp(Lerp(sF2, tF2, glideIn), eF2, glideOut);
                double a3 = Lerp(Lerp(sF3, tF3, glideIn), eF3, glideOut);
                if (i % 4 == 0) { f1.Bandpass(a1, VowelBw[0]); f2.Bandpass(a2, VowelBw[1]); f3.Bandpass(a3, VowelBw[2]); }
                double bump = s.Stressed ? 0.7 * Math.Sin(Math.PI * Math.Min(1.0, t / 0.6)) : 0.0;
                double f0 = Contour(f0base, s.Pos, declStart, declEnd, vibRate, tGlobal + (double)i / SR, rng, false) * Math.Pow(2, bump / 12.0);
                double g = src.Tick(f0, 0.07, 0.35);
                double x = f1.P(g) * 1.0 + f2.P(g) * 0.62 + f3.P(g) * 0.30;
                // amplitude envelope: quick attack, gentle decay, slight dip at end
                double env = 1.0;
                double atk = 0.012 * SR, rel = 0.020 * SR;
                if (i < atk) env = i / atk;
                if (i > n - rel) env = Math.Min(env, (n - i) / rel);
                env *= 1.0 - 0.12 * t;
                voice.Add(x * env * stress);
            }
            prevF1 = eF1; prevF2 = eF2; prevF3 = eF3;
            tGlobal += s.Dur;
        }

        // ---- helmet vox processing
        double[] vox = voice.ToArray();
        Bq hp1 = new Bq(), hp2 = new Bq(), lp1 = new Bq(), lp2 = new Bq(), pres = new Bq(), chest = new Bq();
        hp1.Highpass(260, 0.707); hp2.Highpass(260, 0.707);
        lp1.Lowpass(2600, 0.707); lp2.Lowpass(2600, 0.707);
        pres.Peak(1100, 1.1, 4.0);
        chest.Peak(420, 1.0, 2.5);
        Bq stLp = new Bq(); stLp.Bandpass(1800, 1600);
        double[] proc = new double[vox.Length];
        // normalize voice before drive
        double pk = 0; foreach (double q in vox) pk = Math.Max(pk, Math.Abs(q));
        double pre = pk > 0 ? 1.0 / pk : 1.0;
        double drive = 2.4;
        double th = Math.Tanh(drive);
        for (int i = 0; i < vox.Length; i++)
        {
            double x = vox[i] * pre;
            x = hp2.P(hp1.P(x));
            x = lp2.P(lp1.P(x));
            x = pres.P(x);
            x = chest.P(x);
            x = Math.Tanh(drive * x) / th;
            proc[i] = x;
        }

        // ---- assemble with vox key-up and squelch tail
        List<double> outp = new List<double>();
        AddKeyUp(outp, rng);
        int lead = (int)(0.012 * SR);
        for (int i = 0; i < lead; i++) outp.Add(RadioFloor(rng, stLp) );
        double fadeIn = 0.006 * SR, fadeOut = 0.012 * SR;
        for (int i = 0; i < proc.Length; i++)
        {
            double env = 1.0;
            if (i < fadeIn) env = i / fadeIn;
            if (i > proc.Length - fadeOut) env = Math.Min(env, (proc.Length - i) / fadeOut);
            outp.Add(proc[i] * 0.8 * env + RadioFloor(rng, stLp));
        }
        int tail = (int)(0.010 * SR);
        for (int i = 0; i < tail; i++) outp.Add(RadioFloor(rng, stLp));
        AddSquelchTail(outp, rng);
        double[] o = outp.ToArray();
        Normalize(o, 0.89, 0.20);
        return o;
    }

    static double RadioFloor(Rng rng, Bq f)
    {
        return f.P(rng.Next()) * 0.012;
    }

    static double Contour(double f0, double pos, double startSt, double endSt, double vibRate, double t, Rng rng, bool alien)
    {
        double st = Lerp(startSt, endSt, Smooth(pos));
        double vib = Math.Sin(2 * Math.PI * vibRate * t) * (alien ? 0.25 : 0.14);
        return f0 * Math.Pow(2, (st + vib) / 12.0);
    }

    static void AddKeyUp(List<double> o, Rng rng)
    {
        // crisp tactical key-up: short click + filtered noise burst, rising
        int n = (int)(0.034 * SR);
        Bq bp = new Bq(); bp.Bandpass(2100, 1400);
        for (int i = 0; i < n; i++)
        {
            double t = (double)i / n;
            double env = Math.Min(1.0, t * 6) * (1.0 - 0.6 * t);
            double click = Math.Sin(2 * Math.PI * 1650 * i / SR) * Math.Exp(-i / (0.003 * SR));
            double low = Math.Sin(2 * Math.PI * 190 * i / SR) * Math.Exp(-i / (0.006 * SR));
            o.Add((bp.P(rng.Next()) * 0.45 + click * 0.55 + low * 0.35) * env * 0.7);
        }
    }

    static void AddSquelchTail(List<double> o, Rng rng)
    {
        // squelch tail: noise burst that drops, ending in a short low thunk
        int n = (int)(0.060 * SR);
        Bq bp = new Bq(); bp.Bandpass(2400, 1800);
        Bq lp = new Bq(); lp.Lowpass(700, 0.8);
        for (int i = 0; i < n; i++)
        {
            double t = (double)i / n;
            double env = Math.Exp(-3.2 * t);
            double x = bp.P(rng.Next()) * 0.55 * env;
            if (t > 0.55)
            {
                double tt = (t - 0.55) / 0.45;
                x += lp.P(rng.Next()) * 0.0 + Math.Sin(2 * Math.PI * 140 * i / SR) * 0.45 * Math.Sin(Math.PI * tt) * Math.Exp(-2.0 * tt);
            }
            o.Add(x * 0.75);
        }
    }

    static void Normalize(double[] o, double peakTarget, double rmsTarget)
    {
        double pk = 0, sum = 0; int cnt = 0;
        foreach (double q in o) { pk = Math.Max(pk, Math.Abs(q)); }
        for (int i = 0; i < o.Length; i++) { sum += o[i] * o[i]; cnt++; }
        double rms = Math.Sqrt(sum / Math.Max(cnt, 1));
        double g = rms > 1e-9 ? rmsTarget / rms : 1.0;
        if (pk * g > peakTarget) g = peakTarget / pk;
        for (int i = 0; i < o.Length; i++)
        {
            double x = o[i] * g;
            // safety soft limit
            if (x > 0.95 || x < -0.95) x = Math.Tanh(x);
            o[i] = x;
        }
    }

    // ---------------- alien: deep guttural xeno growl / hiss / chitter ----------------
    static double[] RenderAlien(int bucket, int seed, int syllables, bool singleBank, int bankVowel)
    {
        Rng rng = new Rng(seed ^ 0x5bd1e995);
        bucket = ((bucket % 5) + 5) % 5;
        double f0base = AlienF0[bucket];
        List<double> o = new List<double>();
        Source src = new Source(rng);
        Bq f1 = new Bq(), f2 = new Bq(), f3 = new Bq();
        Bq hiss = new Bq(); hiss.Bandpass(4200, 2200);
        Bq sub = new Bq(); sub.Lowpass(160, 0.8);

        AddAlienClicks(o, rng, 2, true);
        for (int i = 0; i < (int)(0.012 * SR); i++) o.Add(0);

        int wordsLeft = syllables;
        int k = 0;
        while (wordsLeft > 0)
        {
            int wl = singleBank ? 1 : Math.Min(wordsLeft, 2 + rng.Int(2));
            for (int j = 0; j < wl; j++, k++)
            {
                int vw = singleBank ? bankVowel : rng.Int(6);
                // alien formants: darker, lower, narrower
                double a1 = Vowels[vw, 0] * 0.9, a2 = Vowels[vw, 1] * 0.85, a3 = Vowels[vw, 2] * 0.95;
                double dur = singleBank ? 0.075 : rng.Range(0.070, 0.120);
                int n = (int)(dur * SR);
                double pos = (double)k / Math.Max(1, syllables - 1);
                double growlRate = rng.Range(26, 38);
                bool hissy = rng.U() < 0.35;
                // onset chitter click on some syllables
                if (!singleBank && rng.U() < 0.4) AddAlienClicks(o, rng, 1, rng.U() < 0.5);
                for (int i = 0; i < n; i++)
                {
                    double t = (double)i / n;
                    double tt = (double)i / SR;
                    double f0 = f0base * Math.Pow(2, Lerp(0.8, -1.8, pos) / 12.0);
                    f0 *= 1.0 + 0.05 * Math.Sin(2 * Math.PI * growlRate * 0.5 * tt);
                    // rough source: narrow pulse + strong noise, subharmonic growl
                    double g = src.Tick(f0, 0.10, 0.45);
                    double subOsc = Math.Sin(2 * Math.PI * f0 * 0.5 * tt) * 0.3;
                    double growl = 0.55 + 0.45 * Math.Sin(2 * Math.PI * growlRate * tt);
                    if (i % 8 == 0)
                    {
                        double mv = Math.Sin(Math.PI * t);
                        f1.Bandpass(a1 * (0.9 + 0.15 * mv), 60);
                        f2.Bandpass(a2 * (1.05 - 0.1 * mv), 80);
                        f3.Bandpass(a3, 140);
                    }
                    double x = f1.P(g + subOsc) * 1.0 + f2.P(g) * 0.55 + f3.P(g) * 0.35;
                    x *= growl;
                    double h = hiss.P(rng.Next()) * (hissy ? 0.07 : 0.025) * Math.Sin(Math.PI * t);
                    double env = Math.Pow(Math.Sin(Math.PI * t), 0.5);
                    o.Add((x * 1.0 + sub.P(g) * 0.15 + h) * env);
                }
                double gap = rng.Range(0.012, 0.028);
                for (int i = 0; i < (int)(gap * SR); i++) o.Add(0);
            }
            wordsLeft -= wl;
            if (wordsLeft > 0 && !singleBank)
            {
                AddAlienClicks(o, rng, 2, false);
                for (int i = 0; i < (int)(0.03 * SR); i++) o.Add(0);
            }
        }
        AddAlienClicks(o, rng, 3, false);

        double[] r = o.ToArray();
        // organic processing: keep lows, tame extreme highs, light saturation
        Bq hp = new Bq(); hp.Highpass(70, 0.707);
        Bq lp = new Bq(); lp.Lowpass(4800, 0.707);
        Bq body = new Bq(); body.Peak(240, 0.8, 3.0);
        double pk = 0; foreach (double q in r) pk = Math.Max(pk, Math.Abs(q));
        double pre = pk > 0 ? 1 / pk : 1;
        for (int i = 0; i < r.Length; i++)
        {
            double x = lp.P(hp.P(r[i] * pre));
            x = body.P(x);
            r[i] = Math.Tanh(1.6 * x) / Math.Tanh(1.6);
        }
        Normalize(r, 0.86, 0.19);
        return r;
    }

    static void AddAlienClicks(List<double> o, Rng rng, int ticks, bool rising)
    {
        int tickLen = (int)(0.005 * SR);
        int spacing = (int)(0.011 * SR);
        for (int k = 0; k < ticks; k++)
        {
            double baseF = rising ? 1500 + 450 * k : 2400 - 400 * k;
            Bq bp = new Bq(); bp.Bandpass(baseF, 900);
            for (int j = 0; j < spacing; j++)
            {
                double x = 0;
                if (j < tickLen)
                {
                    double env = 1.0 - (double)j / tickLen;
                    x = (bp.P(rng.Next()) * 0.6 + Math.Sin(2 * Math.PI * baseF * j / SR) * 0.4) * env * env * 0.4;
                }
                else bp.P(rng.Next());
                o.Add(x);
            }
        }
    }

    public static double[] Utterance(string voice, int bucket, int seed, int syllables)
    {
        if (syllables < 1) syllables = 1;
        if (voice == "alien") return RenderAlien(bucket, seed, syllables, false, 0);
        return RenderHuman(bucket, seed, syllables, false, 0);
    }

    public static double[] BankSyllable(string voice, int bucket, int vowel)
    {
        int seed = 1000 + bucket * 37 + vowel * 11 + (voice == "alien" ? 5000 : 0);
        if (voice == "alien") return RenderAlien(bucket, seed, 1, true, vowel % 6);
        return RenderHuman(bucket, seed, 1, true, vowel % 6);
    }

    public static double[] Marker(string voice, bool on)
    {
        Rng rng = new Rng(on ? 77 : 78);
        List<double> o = new List<double>();
        if (voice == "alien") AddAlienClicks(o, rng, on ? 2 : 3, on);
        else if (on) AddKeyUp(o, rng);
        else AddSquelchTail(o, rng);
        return o.ToArray();
    }
}

'@
}

function Write-VoiceWav {
    param([string]$Path, [double[]]$Samples, [double]$Gain = 1.0)
    $peak = 0.0
    foreach ($s in $Samples) { $a = [Math]::Abs($s); if ($a -gt $peak) { $peak = $a } }
    $scale = $Gain
    if ($peak * $Gain -gt 0.95) { $scale = 0.95 / $peak }
    $count = $Samples.Length
    $ms = New-Object System.IO.MemoryStream
    $writer = New-Object System.IO.BinaryWriter($ms)
    $dataLen = $count * 2
    $writer.Write([System.Text.Encoding]::ASCII.GetBytes('RIFF'))
    $writer.Write([int](36 + $dataLen))
    $writer.Write([System.Text.Encoding]::ASCII.GetBytes('WAVE'))
    $writer.Write([System.Text.Encoding]::ASCII.GetBytes('fmt '))
    $writer.Write([int]16)
    $writer.Write([int16]1)
    $writer.Write([int16]1)
    $writer.Write([int]$SampleRate)
    $writer.Write([int]($SampleRate * 2))
    $writer.Write([int16]2)
    $writer.Write([int16]16)
    $writer.Write([System.Text.Encoding]::ASCII.GetBytes('data'))
    $writer.Write([int]$dataLen)
    $pcm = New-Object byte[] $dataLen
    for ($i = 0; $i -lt $count; $i++) {
        $v = [int][Math]::Round($Samples[$i] * $scale * 32767.0)
        if ($v -gt 32767) { $v = 32767 }
        if ($v -lt -32767) { $v = -32767 }
        if ($v -lt 0) { $v += 65536 }
        $pcm[2 * $i] = [byte]($v -band 0xFF)
        $pcm[2 * $i + 1] = [byte](($v -shr 8) -band 0xFF)
    }
    $writer.Write($pcm)
    $writer.Flush()
    [System.IO.File]::WriteAllBytes($Path, $ms.ToArray())
    $writer.Close()
}

# Pitch buckets: each bot name maps to one of five voices.
# Humans: 78, 88, 98, 108, 118 Hz. Aliens: 62, 70, 78, 87, 96 Hz.
$VowelNames = @('a', 'e', 'i', 'o', 'u')

function Initialize-VoiceBanks {
    if (-not (Test-Path -LiteralPath $bankDir)) {
        New-Item -ItemType Directory -Force -Path $bankDir | Out-Null
    }
    $complete = $false
    if (Test-Path -LiteralPath $versionFile) {
        $stampText = ''
        try { $stampText = [string](Get-Content -LiteralPath $versionFile -TotalCount 1) } catch { }
        if ($stampText -and $stampText.Trim() -eq $bankVersion) { $complete = $true }
    }
    if ($complete) {
        foreach ($voice in 'human', 'alien') {
            foreach ($part in 'on', 'off') {
                if (-not (Test-Path -LiteralPath (Join-Path $bankDir ('{0}_{1}.wav' -f $voice, $part)))) { $complete = $false }
            }
            for ($p = 0; $p -lt 5; $p++) {
                foreach ($v in $VowelNames) {
                    if (-not (Test-Path -LiteralPath (Join-Path $bankDir ('{0}_{1}_{2}.wav' -f $voice, $p, $v)))) { $complete = $false }
                }
            }
        }
    }
    if ($complete) { return $false }

    # Older or missing bank: wipe stale WAVs (bank and demo) and rebuild.
    Get-ChildItem -LiteralPath $bankDir -Filter *.wav -File -ErrorAction SilentlyContinue | Remove-Item -Force
    $oldStamp = Join-Path $bankDir 'version.txt'
    if (Test-Path -LiteralPath $oldStamp) { Remove-Item -LiteralPath $oldStamp -Force }
    $demoDir = Join-Path $workDir 'demo'
    if (Test-Path -LiteralPath $demoDir) {
        Get-ChildItem -LiteralPath $demoDir -Filter *.wav -File -ErrorAction SilentlyContinue | Remove-Item -Force
    }

    foreach ($voice in 'human', 'alien') {
        Write-VoiceWav -Path (Join-Path $bankDir ('{0}_on.wav' -f $voice)) -Samples ([BattleVox]::Marker($voice, $true))
        Write-VoiceWav -Path (Join-Path $bankDir ('{0}_off.wav' -f $voice)) -Samples ([BattleVox]::Marker($voice, $false))
        for ($p = 0; $p -lt 5; $p++) {
            for ($vi = 0; $vi -lt $VowelNames.Count; $vi++) {
                $samples = [BattleVox]::BankSyllable($voice, $p, $vi)
                Write-VoiceWav -Path (Join-Path $bankDir ('{0}_{1}_{2}.wav' -f $voice, $p, $VowelNames[$vi])) -Samples $samples
            }
        }
    }
    Set-Content -LiteralPath $versionFile -Value $bankVersion -Encoding ascii
    return $true
}

function Get-NameHash {
    param([string]$Name)
    $h = 5381
    foreach ($ch in $Name.ToLowerInvariant().ToCharArray()) {
        $h = (($h * 33) + [int]$ch) % 1000003
    }
    return $h
}

function Get-SyllableCount {
    param([string]$Text)
    $words = @($Text -split '\s+' | Where-Object { $_ })
    $count = [int][Math]::Ceiling($words.Count * 0.8)
    if ($count -lt 2) { $count = 2 }
    if ($count -gt 9) { $count = 9 }
    return $count
}

function New-MumbleUtterance {
    param(
        [string]$Voice,
        [string]$Name,
        [string]$Text,
        [string]$Path
    )
    $bucket = (Get-NameHash -Name $Name) % 5
    $seed = Get-NameHash -Name ($Name + '|' + $Text)
    $count = Get-SyllableCount -Text $Text
    # Whole phrases are synthesized at once so pitch contour, formant glides
    # (coarticulation), consonants and word gaps carry across syllables.
    $samples = [BattleVox]::Utterance($Voice, $bucket, $seed, $count)
    Write-VoiceWav -Path $Path -Samples $samples
    return [pscustomobject]@{
        Voice     = $Voice
        Name      = $Name
        Bucket    = $bucket
        Syllables = $count
        Seconds   = [Math]::Round($samples.Length / $SampleRate, 3)
        Path      = $Path
    }
}

function Remove-ColorCodes {
    param([string]$Text)
    if (-not $Text) { return '' }
    $t = $Text -replace '\^(?:x[0-9A-Fa-f]{3}|.)', ''
    return $t.Trim()
}

# ---------------------------------------------------------------- main

if (-not (Test-Path -LiteralPath $workDir)) {
    New-Item -ItemType Directory -Force -Path $workDir | Out-Null
}

$built = Initialize-VoiceBanks
if ($built) { Write-VoiceLog 'Generated mumble syllable banks.' }

if ($GenerateOnly) {
    $files = @(Get-ChildItem -LiteralPath $bankDir -Filter *.wav)
    Write-Output ('banks: {0} wav files in {1} (rebuilt: {2})' -f $files.Count, $bankDir, $built)
    return
}

if ($Demo) {
    if (-not $SaveDir) { $SaveDir = Join-Path $workDir 'demo' }
    if (-not (Test-Path -LiteralPath $SaveDir)) { New-Item -ItemType Directory -Force -Path $SaveDir | Out-Null }
    $demoLines = @(
        @('human', 'Brick', 'building up the base, cover me'),
        @('human', 'Beef', 'base is taking hits, get back here'),
        @('human', 'NightShift', 'contact, guns up'),
        @('alien', 'Skulk', 'eggs first, then we hunt'),
        @('alien', 'Fade', 'they are hitting the base, defend the overmind'),
        @('alien', 'Shade', 'prey spotted, swarm them')
    )
    $i = 0
    foreach ($d in $demoLines) {
        $i++
        $path = Join-Path $SaveDir ('demo{0}_{1}_{2}.wav' -f $i, $d[0], $d[1])
        $u = New-MumbleUtterance -Voice $d[0] -Name $d[1] -Text $d[2] -Path $path
        Write-Output ('demo {0}: voice={1} name={2} pitch_bucket={3} syllables={4} seconds={5} file={6}' -f $i, $u.Voice, $u.Name, $u.Bucket, $u.Syllables, $u.Seconds, $u.Path)
        if (-not $Silent) {
            $p = New-Object System.Media.SoundPlayer $path
            $p.PlaySync()
            Start-Sleep -Milliseconds 250
        }
    }
    return
}

$createdNew = $false
$mutex = New-Object System.Threading.Mutex($true, 'Local\UnvanquishedBotVoice', [ref]$createdNew)
if (-not $createdNew) {
    Write-VoiceLog 'Another bot voice watcher is already running. Exiting.'
    $mutex.Dispose()
    return
}

try {
    Read-UnvServerConfig
    $install = Get-UnvLocalValue 'UNV_INSTALL'
    $pidFile = Get-UnvPidFile $install
    $gamesLog = Join-Path (Get-UnvHomePath -GameDir $install -Name 'home-server') 'game\games.log'

    function Get-WatchedServerId {
        if (-not (Test-Path -LiteralPath $pidFile)) { return 0 }
        $raw = (Get-Content -LiteralPath $pidFile -TotalCount 1)
        if (-not $raw) { return 0 }
        $serverPid = 0
        if (-not [int]::TryParse($raw.Trim(), [ref]$serverPid)) { return 0 }
        $proc = Get-Process -Id $serverPid -ErrorAction SilentlyContinue
        if (-not $proc) { return 0 }
        if ($proc.ProcessName -notmatch '^daemon') { return 0 }
        return $serverPid
    }

    # The pid file appears right after the server process starts. Wait up to 60 s.
    $serverId = 0
    $deadline = (Get-Date).AddSeconds(60)
    while ((Get-Date) -lt $deadline) {
        $serverId = Get-WatchedServerId
        if ($serverId) { break }
        Start-Sleep -Milliseconds 500
    }
    if (-not $serverId) {
        Write-VoiceLog 'No running server found. Exiting.'
        return
    }
    Write-VoiceLog ('Watching server pid {0}, log {1}' -f $serverId, $gamesLog)

    $bots = @{}
    $teams = @{}
    $names = @{}
    $pending = New-Object System.Collections.Queue
    $recent = @{}
    $position = [long]-1
    $carry = ''
    $player = $null
    $busyUntil = Get-Date
    $slotFile = 0
    $lastServerCheck = Get-Date
    $utterCount = 0

    # Learn who is a bot from the part of the log written before the watcher started.
    function Read-History {
        if (-not (Test-Path -LiteralPath $gamesLog)) { return }
        $text = ''
        $fs = New-Object System.IO.FileStream($gamesLog, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, ([System.IO.FileShare]::ReadWrite -bor [System.IO.FileShare]::Delete))
        try {
            $sr = New-Object System.IO.StreamReader($fs)
            $text = $sr.ReadToEnd()
            $script:histLen = $fs.Position
        }
        finally { $fs.Close() }
        $lastInit = $text.LastIndexOf('InitGame:')
        if ($lastInit -gt 0) { $text = $text.Substring($lastInit) }
        foreach ($line in ($text -split "\n")) {
            Update-Roster $line.TrimEnd($CR)
        }
    }

    function Update-Roster {
        param([string]$line)
        if ($line -match '^\s*[\d:]+:\d\d\s+InitGame:') {
            $bots.Clear(); $teams.Clear(); $names.Clear()
            return
        }
        if ($line -match '^\s*[\d:]+:\d\d\s+ClientConnect:\s+(\d+)\s') {
            $slot = [int]$matches[1]
            $bots[$slot] = $line.TrimEnd().EndsWith('[BOT]')
            return
        }
        if ($line -match '^\s*[\d:]+:\d\d\s+ClientDisconnect:\s+(\d+)\s') {
            $slot = [int]$matches[1]
            $bots.Remove($slot)
            $teams.Remove($slot)
            return
        }
        if ($line -match '^\s*[\d:]+:\d\d\s+ChangeTeam:\s+(\d+)\s+(\w+):\s*(.*)$') {
            $slot = [int]$matches[1]
            $teams[$slot] = $matches[2].ToLowerInvariant()
            $names[$slot] = Remove-ColorCodes $matches[3].Replace(' switched teams', '')
            return
        }
    }

    $script:histLen = [long]0
    Read-History
    $position = $script:histLen
    Write-VoiceLog ('Roster from history: {0} bot slots' -f @($bots.Keys | Where-Object { $bots[$_] }).Count)

    while ($true) {
        if (((Get-Date) - $lastServerCheck).TotalSeconds -ge 2) {
            $lastServerCheck = Get-Date
            if ((Get-WatchedServerId) -ne $serverId) {
                Write-VoiceLog 'Server stopped. Exiting.'
                break
            }
        }

        if (Test-Path -LiteralPath $gamesLog) {
            $fs = $null
            try {
                $fs = New-Object System.IO.FileStream($gamesLog, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, ([System.IO.FileShare]::ReadWrite -bor [System.IO.FileShare]::Delete))
                $len = $fs.Length
                if ($len -lt $position) {
                    $position = 0
                    $carry = ''
                }
                if ($len -gt $position) {
                    [void]$fs.Seek($position, [System.IO.SeekOrigin]::Begin)
                    $toRead = [int]($len - $position)
                    $bytes = New-Object byte[] $toRead
                    $got = 0
                    while ($got -lt $toRead) {
                        $n = $fs.Read($bytes, $got, $toRead - $got)
                        if ($n -le 0) { break }
                        $got += $n
                    }
                    $position += $got
                    $text = $carry + [System.Text.Encoding]::UTF8.GetString($bytes, 0, $got)
                    $lines = $text -split "\n"
                    $carry = $lines[$lines.Length - 1]
                    for ($li = 0; $li -lt $lines.Length - 1; $li++) {
                        $line = $lines[$li].TrimEnd($CR)
                        if ($line -match '^\s*[\d:]+:\d\d\s+(Say|SayTeam|SayArea|SayAreaTeam):\s+(\d+)\s+"(.*?)":\s?(.*)$') {
                            $slot = [int]$matches[2]
                            $kind = $matches[1]
                            $speaker = Remove-ColorCodes $matches[3]
                            $message = Remove-ColorCodes $matches[4]
                            if ($slot -lt 0) { continue }
                            if (-not ($bots.ContainsKey($slot) -and $bots[$slot])) { continue }
                            $now = Get-Date
                            if ($recent.ContainsKey($slot) -and (($now - $recent[$slot]).TotalSeconds -lt 3)) { continue }
                            $recent[$slot] = $now
                            $voice = 'human'
                            if ($teams.ContainsKey($slot) -and $teams[$slot] -eq 'alien') { $voice = 'alien' }
                            if ($pending.Count -ge 4) { [void]$pending.Dequeue() }
                            $pending.Enqueue([pscustomobject]@{ Voice = $voice; Name = $speaker; Text = $message })
                            Write-VoiceLog ('bot chat: {0} [{1}] {2}: {3}' -f $kind, $voice, $speaker, $message)
                            continue
                        }
                        Update-Roster $line
                    }
                }
            }
            finally {
                if ($fs) { $fs.Close() }
            }
        }

        # Play queued mumbles one after another, without blocking the log tail.
        if ($pending.Count -gt 0 -and (Get-Date) -ge $busyUntil) {
            $item = $pending.Dequeue()
            try {
                $slotFile = 1 - $slotFile
                $path = Join-Path $workDir ('utter{0}.wav' -f $slotFile)
                $u = New-MumbleUtterance -Voice $item.Voice -Name $item.Name -Text $item.Text -Path $path
                if ($SaveDir) {
                    if (-not (Test-Path -LiteralPath $SaveDir)) { New-Item -ItemType Directory -Force -Path $SaveDir | Out-Null }
                    $utterCount++
                    Copy-Item -LiteralPath $path -Destination (Join-Path $SaveDir ('utter{0:D3}_{1}_{2}.wav' -f $utterCount, $item.Voice, ($item.Name -replace '[^\w-]', '_'))) -Force
                }
                if ($player) { $player.Dispose() }
                $player = New-Object System.Media.SoundPlayer $path
                $player.Load()
                $player.Play()
                $busyUntil = (Get-Date).AddSeconds($u.Seconds + 0.2)
                Write-VoiceLog ('mumble: {0} [{1}] pitch_bucket={2} syllables={3} seconds={4}' -f $item.Name, $item.Voice, $u.Bucket, $u.Syllables, $u.Seconds)
            }
            catch {
                Write-VoiceLog ('mumble failed: {0}' -f $_.Exception.Message)
                $busyUntil = (Get-Date).AddMilliseconds(300)
            }
        }

        Start-Sleep -Milliseconds 200
    }
}
finally {
    try { $mutex.ReleaseMutex() } catch { }
    $mutex.Dispose()
}
