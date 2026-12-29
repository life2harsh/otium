#!/usr/bin/env python3
import subprocess, sys
from pathlib import Path

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

RATE, OUT = 48000, Path(__file__).parent
rng = np.random.default_rng(7)


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def low(x, cut, order=2):
    return sosfilt(butter(order, cut, fs=RATE, output="sos"), x, axis=0)


def high(x, cut):
    return sosfilt(butter(2, cut, "high", fs=RATE, output="sos"), x, axis=0)


def room(seconds, dark):
    n = int(seconds * RATE)
    tail = rng.standard_normal((n, 2)) * np.exp(-6.5 * np.arange(n) / n)[:, None]
    tail = high(low(tail, dark), 160)
    return tail / np.sqrt((tail ** 2).sum(axis=0))


def wrap(x, n):
    out = np.zeros((n, 2))
    for i in range(0, len(x), n):
        part = x[i:i + n]
        out[:len(part)] += part
    return out


def pan(x, p):
    return np.stack([x * np.cos((p + 1) * np.pi / 4), x * np.sin((p + 1) * np.pi / 4)], axis=1)


def pad(note, seconds):
    t = np.arange(int(seconds * RATE)) / RATE
    out = np.zeros((len(t), 2))
    for k, detune in enumerate((-0.06, -0.02, 0.03, 0.07)):
        f, phase = hz(note + detune), rng.uniform(0, 6.28)
        voice = sum(np.sin(2 * np.pi * f * h * t + phase * h) / h ** 1.9 for h in range(1, 7))
        out += pan(voice, (-0.8, 0.5, -0.4, 0.8)[k])
    rise = np.clip(t / 4.5, 0, 1) * np.clip((seconds - t) / 5.5, 0, 1)
    sway = 1 + 0.12 * np.sin(2 * np.pi * 0.11 * t + rng.uniform(0, 6))
    return out * (np.sin(rise * np.pi / 2) ** 2 * sway)[:, None]


def felt(note, seconds=5.0, soft=1.0):
    t = np.arange(int(seconds * RATE)) / RATE
    f = hz(note)
    body = sum(a * np.sin(2 * np.pi * f * h * t) * np.exp(-t * d) for h, a, d in ((1, 1, 1.1), (2, 0.28 * soft, 2.2), (3, 0.09 * soft, 4), (4.02, 0.04 * soft, 7)))
    return body * np.clip(t / 0.012, 0, 1) * np.clip((seconds - t) / 0.3, 0, 1)


def ambience():
    bar = 11.0
    chords = [(38, 57, 61, 64, 66), (35, 54, 57, 62, 64), (31, 54, 57, 59, 62), (33, 52, 57, 59, 64),
              (38, 57, 61, 64, 69), (40, 55, 59, 62, 66), (31, 55, 59, 62, 66), (33, 52, 57, 59, 62)]
    tune = [(0, 5.2, 78), (0, 7.4, 76), (1, 3.1, 73), (1, 8.3, 74), (2, 4.6, 71), (3, 2.7, 69), (3, 4.4, 71), (3, 9.0, 76),
            (4, 5.0, 81), (4, 6.6, 78), (5, 3.8, 74), (5, 8.8, 71), (6, 4.1, 78), (6, 6.0, 74), (7, 3.0, 69), (7, 7.0, 64)]
    n = int(bar * len(chords) * RATE)
    dry, wet = np.zeros((n * 2, 2)), np.zeros((n * 2, 2))
    for i, chord in enumerate(chords):
        at = int(i * bar * RATE)
        for j, note in enumerate(chord):
            v = pad(note, bar + 5) * (0.55 if j == 0 else 0.3)
            dry[at:at + len(v)] += v
    dry = low(dry, 1100)
    for b, at, note in tune:
        s = int((b * bar + at) * RATE)
        for echo in range(4):
            v = pan(felt(note, soft=0.6 ** echo) * 0.34 * 0.42 ** echo, (0.25, -0.5, 0.55, -0.3)[echo])
            k = s + int(echo * 0.62 * RATE)
            wet[k:k + len(v)] += v
    air = high(low(rng.standard_normal((n, 2)), 2400, 1), 300) * 0.012
    air *= (1 + 0.6 * np.sin(2 * np.pi * np.arange(n) * 5 / n))[:, None]
    mix = np.concatenate([dry * 0.5 + wet, np.zeros((RATE * 6, 2))])
    hall = room(5.5, 3200)
    echoed = np.stack([fftconvolve(mix[:, c], hall[:, c]) for c in (0, 1)], axis=1)
    out = wrap(mix * 0.6, n) + wrap(echoed * 0.75, n) + air
    return high(out, 32)


def thud(cut, seconds, sharp):
    n = int(seconds * RATE)
    return low(low(rng.standard_normal(n), cut), cut) * np.exp(-np.arange(n) / RATE * sharp) * 6


def ring(note, seconds, partials, attack):
    t = np.arange(int(seconds * RATE)) / RATE
    x = sum(level * np.sin(2 * np.pi * hz(note) * ratio * t) * np.exp(-t * decay) for ratio, level, decay in partials)
    return x * np.sin(np.clip(t / attack, 0, 1) * np.pi / 2) ** 2


def felt_key(note, decay=26):
    x = ring(note, 0.9, ((1, 1, decay), (2, 0.22, decay * 1.7), (3, 0.05, decay * 2.6)), 0.007)
    x[:4800] += 0.22 * thud(520, 0.1, 60)
    return low(x, 1700)


def wood_block(note, decay=48):
    x = ring(note, 0.9, ((1, 1, decay), (2.71, 0.2, decay * 2.2), (5.1, 0.04, decay * 4)), 0.0035)
    x[:4800] += 0.3 * thud(850, 0.1, 110)
    return low(x, 2400)


def cushion_press(note, decay=32):
    t = np.arange(int(0.9 * RATE)) / RATE
    f = hz(note) * (1 + 0.22 * np.exp(-t * 38))
    x = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t * decay) * np.sin(np.clip(t / 0.014, 0, 1) * np.pi / 2) ** 2
    x[:9600] += 0.55 * thud(420, 0.2, 34) * np.sin(np.clip(t[:9600] / 0.018, 0, 1) * np.pi / 2) ** 2
    return low(x, 1300)


def place(hits, seconds, wet):
    x = np.zeros((int(seconds * RATE), 2))
    for at, voice, level, side in hits:
        k = int(at * RATE)
        v = pan(voice * level, side)[:len(x) - k]
        x[k:k + len(v)] += v
    hall = room(0.7, 1400)
    y = x + wet * np.stack([fftconvolve(x[:, c], hall[:, c])[:len(x)] for c in (0, 1)], axis=1)
    return y * np.clip((len(y) - np.arange(len(y))) / (0.12 * RATE), 0, 1)[:, None]


def swell(notes, seconds, peak, cut):
    t = np.arange(int(seconds * RATE)) / RATE
    lift = np.where(t < peak, np.sin(np.clip(t / peak, 0, 1) * np.pi / 2) ** 2, np.cos(np.clip((t - peak) / (seconds - peak), 0, 1) * np.pi / 2) ** 2)
    x = sum(pan(sum(np.sin(2 * np.pi * hz(n + d) * h * t + rng.uniform(0, 6)) / h ** 2.4 for h in (1, 2, 3) for d in (-0.04, 0.04)), p) for n, p in zip(notes, (-0.4, 0.4, 0)))
    x = low(x, cut) * lift[:, None]
    return x / np.abs(x).max()


def style(name, voice, base, cut, wet):
    (OUT / name).mkdir(exist_ok=True)
    cents = lambda: rng.uniform(-0.12, 0.12)
    for i, step in enumerate((0, 0, -5, 0)):
        save(f"{name}/move{i + 1}.wav", place([(0, voice(base + step + cents()), 1, (-0.1, 0.1, 0, 0.05)[i])], 0.4, wet), -15 - rng.uniform(0, 1.5))
    save(f"{name}/edge1.wav", place([(0, voice(base - 12, 60), 1, 0)], 0.35, wet), -19)
    for i in (1, 2):
        save(f"{name}/select{i}.wav", place([(0, voice(base - 7 + cents(), 13), 1, -0.1), (0.012 * i, voice(base + cents(), 17), 0.55, 0.15)], 0.8, wet * 1.3), -10)
        save(f"{name}/back{i}.wav", place([(0, voice(base - 12 + cents(), 17), 1, 0.05), (0.004 * i, voice(base - 5 + cents(), 26), 0.35, -0.1)], 0.7, wet), -12)
    body = swell((base - 19, base - 12, base - 7), 3.2, 0.9, cut)
    hit = place([(0, voice(base - 7, 8), 1, 0)], 3.2, wet)
    save(f"{name}/launch1.wav", body + 0.6 * hit / np.abs(hit).max(), -9)
    save(f"{name}/open1.wav", swell((base - 12, base - 7, base), 2.2, 0.8, cut), -14)


def save(name, x, peak):
    x = x / np.abs(x).max() * 10 ** (peak / 20)
    raw = (x * 32767).astype("<i2").tobytes()
    codec = ["-c:a", "libvorbis", "-q:a", "4"] if name.endswith("ogg") else ["-c:a", "pcm_s16le"]
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "2", "-i", "-", *codec, str(OUT / name)], input=raw, check=True)


if "--music" in sys.argv:
    save("evening.ogg", ambience(), -6)
style("felt", felt_key, 69, 900, 0.2)
style("wood", wood_block, 74, 1100, 0.14)
style("cushion", cushion_press, 64, 700, 0.1)
