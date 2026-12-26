#!/usr/bin/env python3
"""Generate compact radio-filtered mumble syllables for Space Hulk squad vox.

The synthesis follows the public mumble-speech alphabet model:
https://github.com/basteez/mumble-speech

Italian vowel formants, a sawtooth source, a short pitch glide, and a
filtered noise burst for the radio squelch. Output is 16-bit mono WAV.
"""

from __future__ import annotations

import math
import os
import struct
import wave

SAMPLE_RATE = 22050
OUT_DIR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "mods",
    "spacehulk_squad_ai",
    "sounds",
    "vox",
)

# F1, F2, F3 from the mumble-speech alphabet voice.
VOWELS = {
    "a": ((850.0, 90.0), (1400.0, 110.0), (2800.0, 170.0)),
    "e": ((450.0, 80.0), (2200.0, 110.0), (2900.0, 170.0)),
    "i": ((310.0, 70.0), (2600.0, 120.0), (3300.0, 200.0)),
    "o": ((500.0, 80.0), (900.0, 100.0), (2800.0, 170.0)),
    "u": ((340.0, 70.0), (800.0, 100.0), (2700.0, 170.0)),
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


def syllable(vowel: str, duration: float = 0.085, pitch: float = 148.0) -> list[float]:
    n = int(SAMPLE_RATE * duration)
    tract = [Resonator(f, b, SAMPLE_RATE) for f, b in VOWELS[vowel]]
    glide = 2.0 ** (-1.5 / 12.0)
    step = glide ** (1.0 / max(n, 1))
    freq = pitch
    phase = 0.0
    out: list[float] = []
    attack = int(0.006 * SAMPLE_RATE)
    release = int(0.018 * SAMPLE_RATE)
    for i in range(n):
        saw = 2.0 * phase - 1.0
        phase += freq / SAMPLE_RATE
        if phase >= 1.0:
            phase -= 1.0
        freq *= step
        x = saw
        for resonator in tract:
            x = resonator.process(x)
        env = 1.0
        if i < attack:
            env = i / max(attack, 1)
        elif i > n - release:
            env = (n - i) / max(release, 1)
        # Light radio band emphasis.
        out.append(x * env * 0.22)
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
        click = math.sin(2.0 * math.pi * (1800.0 if rising else 920.0) * i / SAMPLE_RATE)
        out.append((noise * 0.35 + click * 0.25) * env)
    return out


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    write_wav(os.path.join(OUT_DIR, "click_on.wav"), squelch(0.028, True))
    write_wav(os.path.join(OUT_DIR, "click_off.wav"), squelch(0.024, False))
    for vowel in ("a", "e", "i", "o", "u"):
        write_wav(os.path.join(OUT_DIR, "syl_%s.wav" % vowel), syllable(vowel))
    total = 0
    for name in sorted(os.listdir(OUT_DIR)):
        total += os.path.getsize(os.path.join(OUT_DIR, name))
    print("wrote vox banks to %s (%d bytes)" % (OUT_DIR, total))


if __name__ == "__main__":
    main()
