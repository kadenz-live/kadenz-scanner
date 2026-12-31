#!/usr/bin/env python3
"""Writes the four answer tones.

Run from the repository root: python3 tool/make_sounds.py
Standard library only; the output is deterministic.
"""

import math
import pathlib
import struct
import wave

RATE = 22050
FADE = 0.008  # seconds of fade in and out, so that no tone clicks


def tone(frequency, seconds, level):
    count = int(RATE * seconds)
    fade = int(RATE * FADE)
    for i in range(count):
        envelope = min(1.0, i / fade, (count - 1 - i) / fade)
        yield level * envelope * math.sin(2 * math.pi * frequency * i / RATE)


def rich_tone(frequency, seconds, level):
    """A tone with two overtones, so that a small speaker carries it."""
    parts = [(1, 1.0), (2, 0.5), (3, 0.3)]
    count = int(RATE * seconds)
    fade = int(RATE * FADE)
    raw = [
        sum(w * math.sin(2 * math.pi * frequency * n * i / RATE) for n, w in parts)
        for i in range(count)
    ]
    peak = max(abs(s) for s in raw)
    for i, sample in enumerate(raw):
        envelope = min(1.0, i / fade, (count - 1 - i) / fade)
        yield level * envelope * sample / peak


def silence(seconds):
    return [0.0] * int(RATE * seconds)


def beeps(frequency, seconds, gap, times, level):
    samples = []
    for n in range(times):
        if n:
            samples += silence(gap)
        samples += tone(frequency, seconds, level)
    return samples


def write(path, samples):
    with wave.open(str(path), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(b"".join(struct.pack("<h", int(s * 32767)) for s in samples))


def main():
    sounds = pathlib.Path(__file__).resolve().parent.parent / "assets" / "sounds"
    # "Yes": one short high tone.
    write(sounds / "success.wav", list(tone(1100, 0.15, 0.8)))
    # "No": one long low tone.
    write(sounds / "fail.wav", list(rich_tone(400, 0.45, 0.8)))
    # "Already in": two equal tones.
    write(sounds / "already.wav", beeps(660, 0.12, 0.09, 2, 0.8))
    # "Not checked": three quiet ones.
    write(sounds / "open.wav", beeps(520, 0.08, 0.07, 3, 0.3))


if __name__ == "__main__":
    main()
