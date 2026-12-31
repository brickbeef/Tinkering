#!/usr/bin/env python3
"""Generate radio-filtered Space Marine helmet-vox banks, tactical SFX, and faction audio.

Output is 16-bit mono WAV under mods/spacehulk_squad_ai/sounds/.
- sounds/vox/{click_on,click_off}.wav (radio squelch)
- sounds/vox/syl_{a,e,i,o,u}.wav (default tactical Space Marine)
- sounds/vox/hv_{a,e,i,o,u}.wav  (deep sub-octave heavy/assault/hammer brother)
- sounds/vox/tc_{a,e,i,o,u}.wav  (crisp narrow-band sergeant/flamer vox)
- sounds/vox/ps_{a,e,i,o,u}.wav  (resonant shimmering librarian/apothecary vox)
- sounds/chaos/{sight,active,pain,death}.wav
- sounds/ork/{sight,active,pain,death}.wav
- sounds/xenos/{click,screech}.wav
- sounds/{auspex_ping,weld,door_bash,charge,flare}.wav
"""

from __future__ import annotations

import math
import os
import struct
import wave

SAMPLE_RATE = 22050
SOUNDS_DIR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "mods",
    "spacehulk_squad_ai",
    "sounds",
)
VOX_DIR = os.path.join(SOUNDS_DIR, "vox")
CHAOS_DIR = os.path.join(SOUNDS_DIR, "chaos")
ORK_DIR = os.path.join(SOUNDS_DIR, "ork")
XENOS_DIR = os.path.join(SOUNDS_DIR, "xenos")

VOWELS = {
    "a": ((660.0, 95.0), (1120.0, 120.0), (2400.0, 180.0)),
    "e": ((410.0, 85.0), (1850.0, 120.0), (2550.0, 180.0)),
    "i": ((290.0, 75.0), (2150.0, 120.0), (2850.0, 200.0)),
    "o": ((440.0, 85.0), (800.0, 105.0), (2400.0, 180.0)),
    "u": ((310.0, 75.0), (700.0, 100.0), (2350.0, 180.0)),
}


class Resonator:
    def __init__(self, frequency: float, bandwidth: float, sample_rate: float) -> None:
        c = -math.exp(-2.0 * math.pi * bandwidth / sample_rate)
        b = 2.0 * math.exp(-math.pi * bandwidth / sample_rate) * math.cos(
            2.0 * math.pi * frequency / sample_rate
        )
        self.a = 1.0 - b - c
        self.b = b
        self.c = c
        self.y1 = 0.0
        self.y2 = 0.0

    def process(self, x: float) -> float:
        y = self.a * x + self.b * self.y1 + self.c * self.y2
        self.y2 = self.y1
        self.y1 = y
        return y


def write_wav(path: str, samples: list[float]) -> None:
    peak = max((abs(s) for s in samples), default=1.0)
    scale = 0.86 / peak if peak > 0.86 else 1.0
    frames = b"".join(
        struct.pack("<h", max(-32767, min(32767, int(s * scale * 32767.0))))
        for s in samples
    )
    with wave.open(path, "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(SAMPLE_RATE)
        wav.writeframes(frames)


def syllable(
    vowel: str,
    duration: float = 0.095,
    pitch: float = 96.0,
    formant_scale: float = 1.0,
    radio_freq: float = 1150.0,
    radio_bw: float = 950.0,
    sub_gain: float = 0.45,
    grit_gain: float = 0.10,
    shimmer_hz: float = 0.0,
    drive: float = 1.8,
) -> list[float]:
    n = int(SAMPLE_RATE * duration)
    tract = [Resonator(f * formant_scale, b * formant_scale, SAMPLE_RATE) for f, b in VOWELS[vowel]]
    radio_bp = Resonator(radio_freq, radio_bw, SAMPLE_RATE)
    glide = 2.0 ** (-2.0 / 12.0)
    step = glide ** (1.0 / max(n, 1))
    freq = pitch
    phase = 0.0
    sub_phase = 0.0
    seed = 0x51A7E ^ ord(vowel) ^ int(pitch * 13)
    out: list[float] = []
    attack = int(0.008 * SAMPLE_RATE)
    release = int(0.022 * SAMPLE_RATE)
    for i in range(n):
        t = i / SAMPLE_RATE
        saw = 2.0 * phase - 1.0
        sub = sub_gain * math.sin(2.0 * math.pi * sub_phase)
        seed = (1103515245 * seed + 12345) & 0x7FFFFFFF
        grit = ((seed / 0x40000000) - 1.0) * grit_gain
        phase += freq / SAMPLE_RATE
        sub_phase += (freq * 0.5) / SAMPLE_RATE
        if phase >= 1.0:
            phase -= 1.0
        if sub_phase >= 1.0:
            sub_phase -= 1.0
        freq *= step
        x = saw + sub + grit
        for resonator in tract:
            x = resonator.process(x)
        if shimmer_hz > 0.0:
            x *= 0.72 + 0.28 * math.sin(2.0 * math.pi * shimmer_hz * t)
        x = math.tanh(x * drive)
        x = radio_bp.process(x)
        env = 1.0
        if i < attack:
            env = i / max(attack, 1)
        elif i > n - release:
            env = (n - i) / max(release, 1)
        out.append(x * env * 0.45)
    return out


def squelch(duration: float, rising: bool) -> list[float]:
    n = int(SAMPLE_RATE * duration)
    out: list[float] = []
    seed = 0xC0FFEE if rising else 0xBADC0DE
    for i in range(n):
        seed = (1103515245 * seed + 12345) & 0x7FFFFFFF
        noise = (seed / 0x40000000) - 1.0
        t = i / max(n - 1, 1)
        env = t if rising else (1.0 - t)
        click = math.sin(2.0 * math.pi * (1450.0 if rising else 780.0) * i / SAMPLE_RATE)
        out.append((noise * 0.32 + click * 0.22) * env)
    return out


def auspex_ping() -> list[float]:
    duration = 0.14
    n = int(SAMPLE_RATE * duration)
    out: list[float] = []
    for i in range(n):
        t = i / SAMPLE_RATE
        env = math.exp(-t * 26.0) * min(1.0, t / 0.004)
        tone = 0.72 * math.sin(2.0 * math.pi * 1380.0 * t) + 0.28 * math.sin(2.0 * math.pi * 2760.0 * t)
        out.append(tone * env * 0.65)
    return out


def weld_arc() -> list[float]:
    duration = 0.42
    n = int(SAMPLE_RATE * duration)
    bp = Resonator(2400.0, 1400.0, SAMPLE_RATE)
    seed = 0xDEADBEEF
    out: list[float] = []
    for i in range(n):
        t = i / SAMPLE_RATE
        seed = (1103515245 * seed + 12345) & 0x7FFFFFFF
        noise = (seed / 0x40000000) - 1.0
        crackle = 1.0 if ((seed >> 16) & 15) == 0 else 0.35
        hum = 0.25 * math.sin(2.0 * math.pi * 120.0 * t)
        env = min(1.0, t / 0.02) * min(1.0, (duration - t) / 0.06)
        x = bp.process(noise * crackle) + hum
        out.append(math.tanh(x * 1.4) * env * 0.65)
    return out


def door_bash() -> list[float]:
    duration = 0.30
    n = int(SAMPLE_RATE * duration)
    seed = 0x1337FACE
    out: list[float] = []
    for i in range(n):
        t = i / SAMPLE_RATE
        seed = (1103515245 * seed + 12345) & 0x7FFFFFFF
        noise = (seed / 0x40000000) - 1.0
        thud = math.sin(2.0 * math.pi * (95.0 * math.exp(-t * 8.0) + 48.0) * t) * math.exp(-t * 11.0)
        clang = (
            0.45 * math.sin(2.0 * math.pi * 310.0 * t)
            + 0.30 * math.sin(2.0 * math.pi * 523.0 * t)
            + 0.20 * math.sin(2.0 * math.pi * 870.0 * t)
        ) * math.exp(-t * 14.0)
        burst = noise * math.exp(-t * 35.0) * 0.55
        out.append(math.tanh((thud * 0.9 + clang * 0.5 + burst) * 1.3) * 0.78)
    return out


def charge_servo() -> list[float]:
    duration = 0.28
    n = int(SAMPLE_RATE * duration)
    out: list[float] = []
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        freq = 110.0 + 260.0 * (t / duration)
        phase += freq / SAMPLE_RATE
        if phase >= 1.0:
            phase -= 1.0
        saw = 2.0 * phase - 1.0
        sub = math.sin(2.0 * math.pi * (freq * 0.5) * t)
        env = min(1.0, t / 0.02) * min(1.0, (duration - t) / 0.07)
        out.append(math.tanh((saw * 0.35 + sub * 0.65) * 1.2) * env * 0.60)
    return out


def flare_strike() -> list[float]:
    duration = 0.32
    n = int(SAMPLE_RATE * duration)
    hp = Resonator(3200.0, 1800.0, SAMPLE_RATE)
    seed = 0xF1A9E001
    out: list[float] = []
    for i in range(n):
        t = i / SAMPLE_RATE
        seed = (1103515245 * seed + 12345) & 0x7FFFFFFF
        noise = (seed / 0x40000000) - 1.0
        pop = math.exp(-t * 80.0) * 0.9
        hiss = hp.process(noise) * math.exp(-t * 5.0) * 0.6
        out.append(math.tanh((pop * noise + hiss) * 1.3) * 0.70)
    return out


# ---- Faction audio synthesizers ----

def chaos_vox(duration: float, f_start: float, f_end: float, seed_init: int, ring_hz: float = 34.0) -> list[float]:
    n = int(SAMPLE_RATE * duration)
    bp1 = Resonator(420.0, 260.0, SAMPLE_RATE)
    bp2 = Resonator(1100.0, 520.0, SAMPLE_RATE)
    phase = 0.0
    seed = seed_init
    out: list[float] = []
    for i in range(n):
        t = i / SAMPLE_RATE
        frac = t / duration
        freq = f_start + (f_end - f_start) * frac
        phase += freq / SAMPLE_RATE
        if phase >= 1.0:
            phase -= 1.0
        saw = 2.0 * phase - 1.0
        sub = math.sin(2.0 * math.pi * (freq * 0.5) * t)
        seed = (1103515245 * seed + 12345) & 0x7FFFFFFF
        noise = ((seed / 0x40000000) - 1.0) * 0.35
        raw = bp1.process(saw + sub * 0.8) + bp2.process(noise) * 0.6
        mod = 0.65 + 0.35 * math.sin(2.0 * math.pi * ring_hz * t)
        env = min(1.0, t / 0.025) * min(1.0, (duration - t) / 0.09)
        out.append(math.tanh(raw * mod * 2.2) * env * 0.78)
    return out


def ork_bark(duration: float, f_start: float, f_end: float, seed_init: int, rasp: float = 0.55) -> list[float]:
    n = int(SAMPLE_RATE * duration)
    bp = Resonator(780.0, 540.0, SAMPLE_RATE)
    lp = Resonator(320.0, 220.0, SAMPLE_RATE)
    phase = 0.0
    seed = seed_init
    out: list[float] = []
    for i in range(n):
        t = i / SAMPLE_RATE
        frac = t / duration
        freq = f_start + (f_end - f_start) * (frac ** 0.8)
        phase += freq / SAMPLE_RATE
        if phase >= 1.0:
            phase -= 1.0
        saw = 2.0 * phase - 1.0
        seed = (1103515245 * seed + 12345) & 0x7FFFFFFF
        noise = ((seed / 0x40000000) - 1.0) * rasp
        raw = bp.process(saw + noise) * 0.9 + lp.process(saw) * 0.7
        flutter = 0.80 + 0.20 * math.sin(2.0 * math.pi * 42.0 * t)
        env = min(1.0, t / 0.015) * min(1.0, (duration - t) / 0.08)
        out.append(math.tanh(raw * flutter * 2.4) * env * 0.82)
    return out


def xenos_click() -> list[float]:
    duration = 0.26
    n = int(SAMPLE_RATE * duration)
    bp = Resonator(2900.0, 1200.0, SAMPLE_RATE)
    seed = 0x5E770C1C
    pulses = (0.01, 0.06, 0.11, 0.18)
    out: list[float] = []
    for i in range(n):
        t = i / SAMPLE_RATE
        seed = (1103515245 * seed + 12345) & 0x7FFFFFFF
        noise = (seed / 0x40000000) - 1.0
        p = sum(math.exp(-abs(t - pt) * 260.0) for pt in pulses)
        x = bp.process(noise * p)
        out.append(math.tanh(x * 2.4) * 0.74)
    return out


def xenos_screech() -> list[float]:
    duration = 0.42
    n = int(SAMPLE_RATE * duration)
    bp1 = Resonator(1950.0, 750.0, SAMPLE_RATE)
    bp2 = Resonator(3400.0, 950.0, SAMPLE_RATE)
    phase = 0.0
    seed = 0x9E75C123
    out: list[float] = []
    for i in range(n):
        t = i / SAMPLE_RATE
        frac = t / duration
        freq = 540.0 + 620.0 * math.sin(frac * math.pi)
        phase += freq / SAMPLE_RATE
        if phase >= 1.0:
            phase -= 1.0
        saw = 2.0 * phase - 1.0
        seed = (1103515245 * seed + 12345) & 0x7FFFFFFF
        hiss = ((seed / 0x40000000) - 1.0) * 0.65
        env = min(1.0, t / 0.02) * min(1.0, (duration - t) / 0.11)
        x = bp1.process(saw + hiss) + bp2.process(hiss) * 0.8
        out.append(math.tanh(x * 2.0) * env * 0.76)
    return out


def main() -> None:
    for d in (VOX_DIR, CHAOS_DIR, ORK_DIR, XENOS_DIR):
        os.makedirs(d, exist_ok=True)

    # Radio clicks
    write_wav(os.path.join(VOX_DIR, "click_on.wav"), squelch(0.028, True))
    write_wav(os.path.join(VOX_DIR, "click_off.wav"), squelch(0.024, False))

    # 4 distinct Space Marine vox voice banks
    for vowel in ("a", "e", "i", "o", "u"):
        # Default tactical brother
        write_wav(
            os.path.join(VOX_DIR, f"syl_{vowel}.wav"),
            syllable(vowel, duration=0.095, pitch=96.0, formant_scale=1.0, radio_freq=1150.0, radio_bw=950.0, sub_gain=0.45, grit_gain=0.10),
        )
        # Heavy / Assault Cannon / Thunder Hammer (deep gravelly bass)
        write_wav(
            os.path.join(VOX_DIR, f"hv_{vowel}.wav"),
            syllable(vowel, duration=0.110, pitch=70.0, formant_scale=0.84, radio_freq=880.0, radio_bw=720.0, sub_gain=0.72, grit_gain=0.18, drive=2.3),
        )
        # Crisp Tactical / Sergeant / Flamer (tighter mid-high radio)
        write_wav(
            os.path.join(VOX_DIR, f"tc_{vowel}.wav"),
            syllable(vowel, duration=0.088, pitch=116.0, formant_scale=1.08, radio_freq=1480.0, radio_bw=860.0, sub_gain=0.25, grit_gain=0.07, drive=1.6),
        )
        # Psychic / Apothecary (resonant hollow shimmer)
        write_wav(
            os.path.join(VOX_DIR, f"ps_{vowel}.wav"),
            syllable(vowel, duration=0.102, pitch=132.0, formant_scale=1.18, radio_freq=1650.0, radio_bw=1100.0, sub_gain=0.20, grit_gain=0.05, shimmer_hz=26.0, drive=1.4),
        )

    # Tactical SFX
    write_wav(os.path.join(SOUNDS_DIR, "auspex_ping.wav"), auspex_ping())
    write_wav(os.path.join(SOUNDS_DIR, "weld.wav"), weld_arc())
    write_wav(os.path.join(SOUNDS_DIR, "door_bash.wav"), door_bash())
    write_wav(os.path.join(SOUNDS_DIR, "charge.wav"), charge_servo())
    write_wav(os.path.join(SOUNDS_DIR, "flare.wav"), flare_strike())

    # Chaos Warband
    write_wav(os.path.join(CHAOS_DIR, "sight.wav"), chaos_vox(0.46, 130.0, 74.0, 0xCA051, ring_hz=32.0))
    write_wav(os.path.join(CHAOS_DIR, "active.wav"), chaos_vox(0.32, 92.0, 68.0, 0xCA052, ring_hz=24.0))
    write_wav(os.path.join(CHAOS_DIR, "pain.wav"), chaos_vox(0.24, 185.0, 96.0, 0xCA053, ring_hz=44.0))
    write_wav(os.path.join(CHAOS_DIR, "death.wav"), chaos_vox(0.54, 150.0, 48.0, 0xCA054, ring_hz=28.0))

    # Ork Boarding Party
    write_wav(os.path.join(ORK_DIR, "sight.wav"), ork_bark(0.44, 118.0, 165.0, 0x04C01, rasp=0.60))
    write_wav(os.path.join(ORK_DIR, "active.wav"), ork_bark(0.26, 98.0, 82.0, 0x04C02, rasp=0.48))
    write_wav(os.path.join(ORK_DIR, "pain.wav"), ork_bark(0.22, 160.0, 110.0, 0x04C03, rasp=0.65))
    write_wav(os.path.join(ORK_DIR, "death.wav"), ork_bark(0.48, 145.0, 56.0, 0x04C04, rasp=0.58))

    # Xenos extras
    write_wav(os.path.join(XENOS_DIR, "click.wav"), xenos_click())
    write_wav(os.path.join(XENOS_DIR, "screech.wav"), xenos_screech())

    total = 0
    count = 0
    for root, _, files in os.walk(SOUNDS_DIR):
        for name in sorted(files):
            if name.endswith(".wav"):
                total += os.path.getsize(os.path.join(root, name))
                count += 1
    print(f"wrote {count} wav files to {SOUNDS_DIR} ({total} bytes)")


if __name__ == "__main__":
    main()
