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


def saw(f, s):
    """Two saws a hair apart."""
    k = t(s)
    return sum(2 * ((f * d * k) % 1) - 1 for d in (0.997, 1.004))


def guitar(f, s, mute=False):
    """A power chord through an amplifier that is too small for it. Muted: the chug."""
    x = saw(f, s) + 0.8 * saw(f * 1.5, s) + 0.6 * saw(f * 2, s)
    x = env(x, 0.002, 16 if mute else 2.2)
    x = np.tanh(x * (3.2 if mute else 4.0))
    return low(low(x, 7), 5)


def kick(s=0.28):
    k = t(s)
    return np.tanh(2.2 * np.sin(2 * np.pi * (48 * k + 9 * (1 - np.exp(-k * 34)))) * np.exp(-k * 11))


def snare(s=0.2):
    k = t(s)
    return rng.normal(0, 0.5, len(k)) * np.exp(-k * 20) + 0.6 * np.sin(2 * np.pi * 185 * k) * np.exp(-k * 26)


def hat(s=0.05, d=70):
    k = t(s)
    x = rng.normal(0, 0.5, len(k))
    return (x - low(x, 5)) * np.exp(-k * d)


def acid(f, s, open_):
    """The techno half: a square with a filter that opens."""
    x = np.sign(np.sin(2 * np.pi * f * t(s)))
    return env(np.tanh(1.6 * low(x, max(2, int(26 - 22 * open_)))), 0.003, 7)


def lead(f, s):
    k = t(s)
    x = np.sin(2 * np.pi * f * k + 0.25 * np.sin(2 * np.pi * 5.5 * k) * np.minimum(1, k * 4))
    return env(np.tanh(2.5 * (x + 0.4 * np.sign(x))), 0.01, 1.6)


def bass(f, s):
    k = t(s)
    return env(np.tanh(1.8 * (np.sin(2 * np.pi * f * k) + 0.35 * np.sin(4 * np.pi * f * k))), 0.004, 2.4)


def metal(name, bpm, riffs, tune, order, heavy=1.0, down=1.0):
    """Sixteen steps to a bar. riffs: {letter: (root of each step, or . for nothing, - for a chug on the last root)}."""
    st = 60 / bpm / 4
    n = int(R * st * 16 * len(order))
    buf = np.zeros(n + 3 * R)
    roots = {"e": "E2", "f": "F2", "g": "G2", "a": "A2", "b": "A#2", "c": "C3", "d": "D3"}
    for bar, part in enumerate(order):
        steps, beat, sing = riffs[part]
        s0 = bar * 16 * st
        last = "e"
        for i, c in enumerate(steps):
            s = s0 + i * st
            if c in roots:
                last = c
                rest = len(steps[i + 1 :]) - len(steps[i + 1 :].lstrip("_"))
                at(buf, guitar(hz(roots[c]) * down, (1 + rest) * st + 0.08) * 0.33 * heavy, s)
            elif c == "-":
                at(buf, guitar(hz(roots[last]) * down, st * 1.6, True) * 0.3 * heavy, s)
            if beat in "gG":   # a slow beat: the drum drags its feet, a bass walks under it
                if i in (0, 7, 10):
                    at(buf, kick(0.4) * 0.85, s)
                    at(buf, bass(hz(roots[last]), 4 * st) * 0.42, s)
                if i in (4, 12):
                    at(buf, snare(0.3) * 0.5, s)
                if i % 2 == 0 or beat == "G" and i in (13, 15):
                    at(buf, hat() * (0.28 if i % 4 == 2 else 0.14), s + (0.3 * st if i % 4 == 2 else 0))
            if beat in "xX":
                at(buf, acid(hz(roots[last]) * (2 if i % 4 == 2 else 1), st * 0.95, 0.5 + 0.5 * np.sin(bar * 0.8 + i * 0.4)) * 0.16, s)
                at(buf, hat() * (0.3 if i % 4 == 2 else 0.12), s)
            if beat == "X" and i % 4 == 0 or beat == "x" and i in (0, 8) or beat == "D" and (i % 2 == 0 or i % 8 in (5, 7)):
                at(buf, kick() * 0.75, s)
            if beat not in ".gG" and i in (4, 12) or beat == "D" and i == 14:
                at(buf, snare() * 0.5, s)
        if sing:
            for when, note, long in tune[sing]:
                for late, loud in ((0, 0.16), (3 * st, 0.06)):
                    at(buf, lead(hz(note), long * st + 0.25) * loud, s0 + when * st + late)
    buf[: 3 * R] += buf[n : n + 3 * R]
    save(name, np.tanh(buf[:n] * 0.9), 0.55)


TUNE = {
    1: [(0, "E4", 3), (3, "G4", 3), (6, "F4", 2), (8, "E4", 4), (12, "A#4", 2), (14, "A4", 2), (16, "G4", 3), (19, "F4", 3), (22, "E4", 2), (24, "D4", 4), (28, "E4", 4)],
    2: [(0, "B4", 3), (3, "C5", 3), (6, "B4", 2), (8, "G4", 4), (12, "F4", 2), (14, "G4", 2), (16, "E4", 6), (22, "F4", 2), (24, "E4", 8)],
}
metal(
    "night",
    138,
    {
        "a": ("e--e--f-e--e--g-", "X", 0),
        "b": ("e--e--f-g_f_e_d_", "X", 0),
        "A": ("e--e--f-e--e--g-", "X", 1),
        "B": ("e--e--f-g_f_e_d_", "X", 2),
        "n": ("c___b___a___g_f_", "D", 0),
        "m": ("e---e---f---b_a_", "D", 0),
        "t": ("................", "X", 0),
        "s": ("e_______________", "x", 0),
    },
    TUNE,
    "ababAbBbmnmnAbBbttabmnms",
)
metal(
    "home",
    84,
    {
        "s": ("e_______f___e___", ".", 0),
        "d": ("e_____--g___f___", "x", 0),
        "S": ("e_____--g___f___", "x", 1),
        "T": ("c_____--b___a_g_", "x", 2),
    },
    TUNE,
    "ssSdTdSdTdds",
    0.8,
)
TUNE[3] = [(0, "E4", 8), (8, "A#4", 6), (14, "A4", 2), (16, "G4", 8), (24, "F4", 4), (28, "D4", 4)]
TUNE[4] = [(i * 2, n, 2) for i, n in enumerate(("E4", "G4", "B4", "G4", "F4", "A4", "C5", "A4", "E4", "G4", "B4", "E5", "D5", "C5", "A#4", "F4"))]
metal(
    "slow",
    104,
    {
        "a": ("e___--e_f___--e_", "x", 0),
        "b": ("e___--e_a#__g_f_".replace("#", "_"), "x", 0),
        "A": ("e___--e_f___--e_", "x", 3),
        "B": ("c___--c_b___--g_", "x", 0),
        "h": ("e--e----g--g----", "X", 0),
        "H": ("e--e----b--a--g-", "X", 2),
        "t": ("e_______________", "X", 0),
    },
    TUNE,
    "abAbAbhHhHtaABhHAb",
    1.05,
)
metal(
    "fast",
    168,
    {
        "a": ("e-e-e-f-e-e-g-f-", "X", 0),
        "b": ("e-e-e-f-a-g-f-d-", "X", 0),
        "A": ("e-e-e-f-e-e-g-f-", "X", 4),
        "B": ("c-c-c-d-b-b-a-g-", "X", 1),
        "d": ("e---------------", "D", 0),
        "D": ("g_f_e___a_g_f___", "D", 4),
        "t": ("................", "X", 0),
        "s": ("e_______________", "x", 0),
    },
    TUNE,
    "ababAbABdDdDababttABABdDdDAbs",
)
TUNE[5] = [(0, "E4", 6), (6, "D4", 2), (8, "E4", 4), (12, "G4", 4), (16, "A4", 6), (22, "G4", 2), (24, "E4", 8)]
TUNE[6] = [(0, "B4", 4), (4, "A4", 4), (8, "G4", 6), (14, "F4", 2), (16, "E4", 4), (20, "D4", 4), (24, "E4", 8)]
metal(
    "beat",
    76,
    {
        "i": ("................", "g", 0),
        "a": ("e_______________", "g", 0),
        "b": ("c_______d_______", "G", 0),
        "A": ("e_______________", "g", 5),
        "B": ("c_______d_______", "G", 0),
        "C": ("a_______g_______", "g", 6),
        "D": ("f_______e_______", "G", 0),
        "h": ("e___--__g___--__", "G", 0),
        "H": ("c___--__f___e___", "G", 0),
    },
    TUNE,
    "iiabABabCDABhHhHCD",
    0.55,
)
TUNE[7] = [(0, "E4", 2), (2, "F4", 2), (4, "E4", 2), (6, "A#4", 2), (8, "A4", 4), (12, "F4", 4), (16, "E4", 2), (18, "F4", 2), (20, "G4", 2), (22, "A#4", 2), (24, "B4", 8)]
metal(
    "iron",
    190,
    {
        "a": ("e-----f-e-----b-", "D", 0),
        "b": ("e-----f-g---f-e-", "D", 0),
        "A": ("e-----f-e-----b-", "D", 7),
        "B": ("e-----f-g---f-e-", "D", 0),
        "h": ("e_______f_______", "x", 0),
        "H": ("b_______a___f___", "x", 0),
        "k": ("e-.e-.e-.e-.e-f-", "D", 0),
        "K": ("c-.c-.b-.b-.a-f-", "D", 0),
        "s": ("e_______________", "x", 0),
    },
    TUNE,
    "sababkKkKhHhHABABkKkKhHABabs",
    1.25,
    2 ** (-3 / 12),   # tuned down: it has to rattle the bones on the wall
)
print(len(os.listdir(OUT)), "files")
