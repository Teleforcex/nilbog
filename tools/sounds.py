#!/usr/bin/env python3
"""Makes every sound of the game from arithmetic: python3 tools/sounds.py  (needs numpy)"""

import os
import wave
import numpy as np

R = 22050
rng = np.random.default_rng(1)
OUT = os.path.join(os.path.dirname(__file__), "..", "sounds")


def t(s):
    return np.arange(int(R * s)) / R


def env(x, a=0.005, d=6.0):
    n = len(x)
    k = np.arange(n) / R
    return (
        x
        * np.minimum(1, k / a)
        * np.exp(-d * k)
        * np.minimum(1, (n - np.arange(n)) / 200)
    )


def low(x, k):
    return np.convolve(x, np.ones(k) / k, "same")


def save(name, x, peak=0.7):
    x = x / max(1e-9, np.abs(x).max()) * peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(R)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def tone(f, s, d=5, h=(1, 0.4, 0.2)):
    k = t(s)
    return env(
        sum(a * np.sin(2 * np.pi * f * (i + 1) * k) for i, a in enumerate(h)), d=d
    )


def sweep(a, b, s, d=8):
    k = t(s)
    f = a * (b / a) ** (k / s)
    return env(np.sin(2 * np.pi * np.cumsum(f) / R), d=d)


def at(buf, x, s):
    i = int(s * R)
    n = min(len(x), len(buf) - i)
    if n > 0:
        buf[i : i + n] += x[:n]


os.makedirs(OUT, exist_ok=True)
save("pick", sweep(300, 620, 0.12), 0.4)
save("drop", sweep(260, 130, 0.12), 0.4)
save("throw", env(low(rng.standard_normal(int(R * 0.3)), 9), a=0.08, d=9), 0.4)
save(
    "thud",
    env(low(rng.standard_normal(int(R * 0.22)), 30), d=24) * 3
    + sweep(120, 55, 0.22, 18) * 0.5,
    0.6,
)
save("hop", sweep(220, 520, 0.1, 14), 0.35)
b = np.zeros(int(R * 1.2))
for f, a in ((1320, 1), (2650, 0.5), (3980, 0.25)):
    b += a * tone(f, 1.2, 4, (1,))
save("bell", b, 0.45)
c = np.zeros(int(R * 0.6))
at(c, tone(1560, 0.4, 9), 0)
at(c, tone(2080, 0.5, 8), 0.07)
save("coin", c, 0.4)
g = np.zeros(int(R * 0.7))
at(g, tone(392, 0.3, 7), 0)
at(g, tone(523, 0.3, 7), 0.1)
at(g, tone(659, 0.45, 6), 0.2)
save("good", g, 0.45)
g = np.zeros(int(R * 0.8))
at(g, tone(233, 0.35, 6, (1, 0.6, 0.5)), 0)
at(g, tone(174, 0.55, 5, (1, 0.6, 0.5)), 0.2)
save("bad", g, 0.45)
save(
    "paper",
    env(rng.standard_normal(int(R * 0.4)) * (np.sin(t(0.4) * 90) > -0.2), a=0.03, d=7),
    0.3,
)
save(
    "curse",
    tone(110, 1.0, 2, (1, 0.7, 0.5, 0.6)) * (1 + 0.5 * np.sin(t(1.0) * 40)),
    0.4,
)
h = np.zeros(int(R * 0.45))
for start in (0, 0.2):
    k = t(0.2)
    at(h, env(np.sign(np.sin(2 * np.pi * np.cumsum(330 + 60 * np.sin(k * 25)) / R)) * (0.6 + 0.4 * np.sin(k * 190)), a=0.01, d=6), start)
save("honk", low(h, 4), 0.4)
save("clang", sum(a * tone(f, 0.7, 7, (1,)) for f, a in ((510, 1), (823, 0.7), (1377, 0.5), (2210, 0.3))), 0.5)
save("zap", sweep(1800, 300, 0.25, 9) * (1 + 0.6 * np.sin(t(0.25) * 260)), 0.35)
save("splosh", env(low(rng.standard_normal(int(R * 0.5)), 14), a=0.02, d=7), 0.55)
# Blows: a dull thump, something that cracks, and iron for the pan.
n = rng.standard_normal(int(R * 0.35))
thump = sweep(150, 42, 0.35, 11)
crack = env(low(n, 3), a=0.001, d=38)
save("hit", thump + 0.5 * crack + 0.25 * env(low(n, 20), d=14), 0.7)
iron = sum(a * tone(f, 0.6, 9, (1,)) for f, a in ((390, 1), (640, 0.6), (1130, 0.4)))
h = np.zeros(int(R * 0.6))
at(h, 1.6 * sweep(120, 30, 0.6, 7), 0)
at(h, 0.9 * crack, 0)
at(h, 0.35 * iron, 0)
save("slam", h, 0.85)
save("swish", env(low(rng.standard_normal(int(R * 0.18)), 5), a=0.05, d=16), 0.3)
save("gore", env(low(rng.standard_normal(int(R * 0.3)), 26) * (1 + np.sin(t(0.3) * 300)), a=0.01, d=12), 0.5)
# Voices: short grumbled syllables. The game changes the pitch for each customer.
for i, (f, v) in enumerate(
    (
        (150, (1, 0.8, 0.3, 0.5)),
        (170, (1, 0.3, 0.7, 0.2)),
        (135, (1, 0.9, 0.6, 0.1)),
        (160, (1, 0.5, 0.2, 0.6)),
    )
):
    k = t(0.13)
    p = np.cumsum(f * (1 + 0.12 * np.sin(k * 30 + i))) / R
    save(
        "voice%d" % i,
        sum(a * np.sin(2 * np.pi * p * (j + 1)) for j, a in enumerate(v))
        * np.sin(np.pi * k / 0.13),
        0.45,
    )

NOTE = {n: i for i, n in enumerate("C C# D D# E F F# G G# A A# B".split())}


def hz(n):
    return 440 * 2 ** ((NOTE[n[:-1]] + 12 * (int(n[-1]) + 1) - 69) / 12)


def music(name, chords, tune, beat):
    """A crooked waltz: bass, two plucks, and a tune on top. Loops: tails wrap round to the start."""
    n = int(R * beat * 3 * len(chords))
    buf = np.zeros(n + 3 * R)
    for bar, (root, *rest) in enumerate(chords):
        s = bar * 3 * beat
        at(buf, tone(hz(root), 1.2, 3, (1, 0.5, 0.15)) * 0.9, s)
        for b2 in (1, 2):
            for r in rest:
                at(buf, tone(hz(r), 0.35, 10, (1, 0.3)) * 0.28, s + b2 * beat)
    for when, note, long in tune:
        if note:
            at(
                buf,
                tone(hz(note), long * beat + 0.5, 2.6, (1, 0.12, 0.3, 0.05)) * 0.5,
                when * beat,
            )
    buf[: 3 * R] += buf[n : n + 3 * R]
    save(name, buf[:n], 0.5)


ch = [
    ("A2", "E4", "C4"),
    ("E2", "D4", "G#3"),
    ("A2", "E4", "C4"),
    ("D2", "F4", "A3"),
    ("A2", "E4", "C4"),
    ("B2", "D4", "F4"),
    ("E2", "D4", "G#3"),
    ("A2", "C4", "E4"),
]
tu = [
    (0, "A4", 2),
    (2, "C5", 1),
    (3, "B4", 2),
    (5, "G#4", 1),
    (6, "A4", 1),
    (7, "E5", 1),
    (8, "D#5", 1),
    (9, "D5", 3),
    (12, "C5", 2),
    (14, "A4", 1),
    (15, "D5", 1),
    (16, "C5", 1),
    (17, "B4", 1),
    (18, "G#4", 2),
    (20, "B4", 1),
    (21, "A4", 3),
]
tu2 = [
    (24 + a, n, long)
    for a, n, long in [
        (0, "E5", 1),
        (1, "E5", 1),
        (2, "D#5", 1),
        (3, "E5", 2),
        (5, "B4", 1),
        (6, "C5", 1),
        (7, "B4", 1),
        (8, "A4", 1),
        (9, "F4", 3),
        (12, "E4", 2),
        (14, "A4", 1),
        (15, "B4", 1),
        (16, "D5", 1),
        (17, "F5", 1),
        (18, "E5", 2),
        (20, "G#4", 1),
        (21, "A4", 3),
    ]
]
music("night", ch * 2, tu + tu2, 0.42)
music(
    "home",
    [
        ("C3", "E4", "G4"),
        ("G2", "D4", "B3"),
        ("A2", "C4", "E4"),
        ("F2", "C4", "A3"),
        ("C3", "E4", "G4"),
        ("F2", "A3", "C4"),
        ("G2", "B3", "F4"),
        ("C3", "E4", "G4"),
    ],
    [
        (0, "G4", 2),
        (2, "E5", 1),
        (3, "D5", 3),
        (6, "C5", 2),
        (8, "B4", 1),
        (9, "A4", 3),
        (12, "G4", 1),
        (13, "C5", 1),
        (14, "E5", 1),
        (15, "F5", 2),
        (17, "A5", 1),
        (18, "G5", 1),
        (19, "D5", 2),
        (21, "C5", 3),
    ],
    0.6,
)
print(len(os.listdir(OUT)), "files")
