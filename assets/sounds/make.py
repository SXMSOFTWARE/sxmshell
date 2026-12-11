#!/usr/bin/env python3
"""Makes the shell's sounds (synthesized here, no samples):
  volume.wav   a short soft tick, played when the volume changes
  welcome.wav  a small bell arpeggio, played once per login
  timer.wav    two soft double chimes, played when a timer ends
Run: python3 assets/sounds/make.py"""

import math
import os
import struct
import wave

RATE = 44100
HERE = os.path.dirname(os.path.abspath(__file__))


def bell(freq, start, length, gain, decay):
    """(start sample, samples) of a bell-ish tone: fundamental plus two
    softer partials, a quick attack and an exponential fade."""
    n = int(length * RATE)
    out = []
    for i in range(n):
        t = i / RATE
        env = min(1.0, t / 0.004) * math.exp(-t / decay)
        v = (math.sin(2 * math.pi * freq * t)
             + 0.28 * math.sin(2 * math.pi * freq * 2.0 * t) * math.exp(-t / (decay * 0.5))
             + 0.08 * math.sin(2 * math.pi * freq * 3.01 * t) * math.exp(-t / (decay * 0.3)))
        out.append(gain * env * v)
    return int(start * RATE), out


def mix(parts, seconds, peak):
    buf = [0.0] * int(seconds * RATE)
    for start, samples in parts:
        for i, v in enumerate(samples):
            if start + i < len(buf):
                buf[start + i] += v
    top = max(abs(v) for v in buf) or 1.0
    fade = int(0.08 * RATE)
    for i in range(fade):
        buf[-1 - i] *= i / fade
    return [v / top * peak for v in buf]


def write(name, samples):
    with wave.open(os.path.join(HERE, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v)) * 32767)) for v in samples))


def main():
    write("volume.wav", mix([bell(1318.5, 0, 0.09, 1.0, 0.018)], 0.1, 0.45))
    notes = [523.25, 659.25, 783.99, 1046.5]  # C5 E5 G5 C6
    write("welcome.wav", mix([bell(f, i * 0.13, 1.6, 1.0 - i * 0.12, 0.55) for i, f in enumerate(notes)], 2.1, 0.5))
    chime = [(987.77, 0.0), (1318.5, 0.16), (987.77, 0.7), (1318.5, 0.86)]  # B5 E6, twice
    write("timer.wav", mix([bell(f, t, 1.0, 1.0, 0.35) for f, t in chime], 2.0, 0.5))


if __name__ == "__main__":
    main()
