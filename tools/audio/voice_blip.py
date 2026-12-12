#!/usr/bin/env python3
"""Writes game/audio/voice.wav, the soft sound under spoken lines.

One 70 ms note, like a felt-tipped key: 262 Hz with two quiet overtones and
a fast decay. The game sets each speaker's pitch from data/speakers.json.
"""
import math
import pathlib
import struct
import wave

RATE = 44100
out = pathlib.Path(__file__).resolve().parents[2] / "game/audio/voice.wav"
frames = []
for i in range(int(RATE * 0.07)):
    t = i / RATE
    rise = min(1.0, t / 0.004)
    tail = min(1.0, (0.07 - t) / 0.01)
    note = (math.sin(math.tau * 262 * t) * math.exp(-t / 0.020)
            + 0.28 * math.sin(math.tau * 524 * t) * math.exp(-t / 0.011)
            + 0.08 * math.sin(math.tau * 1310 * t) * math.exp(-t / 0.004))
    frames.append(struct.pack("<h", int(32767 * 0.5 * rise * tail * note)))
with wave.open(str(out), "wb") as w:
    w.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
    w.writeframes(b"".join(frames))
