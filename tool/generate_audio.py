#!/usr/bin/env python3
"""Synthesizes clean, soft WAV sound effects and a looping ambient track
for TwistWord (no external audio dependencies required)."""

import math
import os
import struct
import wave

SAMPLE_RATE = 22050
OUT_DIR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "assets",
    "audio",
)


def write_wav(filename: str, samples: list[float]) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, filename)
    with wave.open(path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for s in samples:
            clamped = max(-1.0, min(1.0, s))
            frames.extend(struct.pack("<h", int(clamped * 32767)))
        wf.writeframes(bytes(frames))


def tone(freq: float, dur: float, amp: float = 0.35, attack: float = 0.008) -> list[float]:
    n = int(SAMPLE_RATE * dur)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        env = min(1.0, t / attack) if attack > 0 else 1.0
        env *= math.exp(-5.0 * t / dur)
        out.append(math.sin(2.0 * math.pi * freq * t) * amp * env)
    return out


def concat(*parts: list[float]) -> list[float]:
    res: list[float] = []
    for p in parts:
        res.extend(p)
    return res


def main() -> None:
    write_wav("tap.wav", tone(520, 0.06, 0.25))
    write_wav("select.wav", tone(660, 0.07, 0.28))
    write_wav("button.wav", tone(587, 0.08, 0.30))
    write_wav("valid.wav", concat(tone(523.25, 0.09, 0.3), tone(659.25, 0.11, 0.32), tone(783.99, 0.16, 0.35)))
    write_wav("invalid.wav", concat(tone(240, 0.10, 0.3), tone(190, 0.16, 0.28)))
    write_wav("clear.wav", concat(tone(440, 0.07, 0.25), tone(587, 0.10, 0.25)))
    write_wav(
        "level_complete.wav",
        concat(
            tone(523.25, 0.10, 0.32),
            tone(659.25, 0.10, 0.32),
            tone(783.99, 0.10, 0.34),
            tone(1046.50, 0.28, 0.38),
        ),
    )
    write_wav("level_fail.wav", concat(tone(392.0, 0.14, 0.28), tone(329.63, 0.16, 0.26), tone(261.63, 0.26, 0.24)))

    # Soft 4-second looping warm chord pad (C major 9)
    dur = 4.0
    n = int(SAMPLE_RATE * dur)
    bgm = []
    freqs = [261.63, 329.63, 392.00, 493.88]
    for i in range(n):
        t = i / SAMPLE_RATE
        # Smooth loop envelope
        env = 0.5 - 0.5 * math.cos(2.0 * math.pi * t / dur)
        val = sum(math.sin(2.0 * math.pi * f * t) for f in freqs) / len(freqs)
        bgm.append(val * 0.12 * (0.4 + 0.6 * env))
    write_wav("bgm.wav", bgm)
    print(f"Generated 9 WAV files in {OUT_DIR}")


if __name__ == "__main__":
    main()
