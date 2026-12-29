#!/usr/bin/env python3
"""Generate radio-filtered Space Marine helmet-vox syllables and tactical SFX.

Output is 16-bit mono WAV under mods/spacehulk_squad_ai/sounds/.
- sounds/vox/{click_on,click_off,syl_a,syl_e,syl_i,syl_o,syl_u}.wav (deep gravelly helmet vox)
- sounds/auspex_ping.wav (motion tracker radar ping)
- sounds/weld.wav (arc-welder crackle)
- sounds/door_bash.wav (heavy metallic bulkhead bang)
- sounds/charge.wav (Terminator servo burst)
- sounds/flare.wav (magnesium flare strike)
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

# Lowered male/armored vocal tract formants (F1, F2, F3) for deep Terminator helmet vox.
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


def syllable(vowel: str, duration: float = 0.095, pitch: float = 96.0) -> list[float]:
    n = int(SAMPLE_RATE * duration)
    tract = [Resonator(f, b, SAMPLE_RATE) for f, b in VOWELS[vowel]]
    radio_bp = Resonator(1150.0, 950.0, SAMPLE_RATE)
    glide = 2.0 ** (-2.0 / 12.0)
    step = glide ** (1.0 / max(n, 1))
    freq = pitch
    phase = 0.0
    sub_phase = 0.0
    seed = 0x51A7E ^ ord(vowel)
    out: list[float] = []
    attack = int(0.008 * SAMPLE_RATE)
    release = int(0.022 * SAMPLE_RATE)
    for i in range(n):
        saw = 2.0 * phase - 1.0
        sub = 0.45 * math.sin(2.0 * math.pi * sub_phase)
        seed = (1103515245 * seed + 12345) & 0x7FFFFFFF
        grit = ((seed / 0x40000000) - 1.0) * 0.10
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
        # Soft-clip for helmet vox saturation, then radio bandpass.
        x = math.tanh(x * 1.8)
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


def main() -> None:
    os.makedirs(VOX_DIR, exist_ok=True)
    write_wav(os.path.join(VOX_DIR, "click_on.wav"), squelch(0.028, True))
    write_wav(os.path.join(VOX_DIR, "click_off.wav"), squelch(0.024, False))
    for vowel in ("a", "e", "i", "o", "u"):
        write_wav(os.path.join(VOX_DIR, "syl_%s.wav" % vowel), syllable(vowel))
    write_wav(os.path.join(SOUNDS_DIR, "auspex_ping.wav"), auspex_ping())
    write_wav(os.path.join(SOUNDS_DIR, "weld.wav"), weld_arc())
    write_wav(os.path.join(SOUNDS_DIR, "door_bash.wav"), door_bash())
    write_wav(os.path.join(SOUNDS_DIR, "charge.wav"), charge_servo())
    write_wav(os.path.join(SOUNDS_DIR, "flare.wav"), flare_strike())
    total = 0
    for root, _, files in os.walk(SOUNDS_DIR):
        for name in sorted(files):
            total += os.path.getsize(os.path.join(root, name))
    print("wrote vox & tactical SFX banks to %s (%d bytes)" % (SOUNDS_DIR, total))


if __name__ == "__main__":
    main()
