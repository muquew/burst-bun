# 全部音效和音乐都由这里合成：python3 tools/make_audio.py
import os
import subprocess
import wave

import numpy as np

SR = 32000
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sounds")
songs = os.path.join(out, "..", "music")
rng = np.random.default_rng(4)


def T(d):
    return np.arange(int(SR * d)) / SR


def sweep(f0, f1, d, k=1.0):
    t = T(d)
    f = f0 * (f1 / f0) ** ((t / d) ** k)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def env(n, a=0.003, p=3.0):
    t = np.arange(n) / n
    e = (1 - t) ** p
    m = max(1, int(a * SR))
    e[:m] *= np.linspace(0, 1, m)
    return e


def lp(x, fc):
    a = 1 - np.exp(-2 * np.pi * np.minimum(np.broadcast_to(fc, x.shape), SR * 0.45) / SR)
    y = np.zeros_like(x)
    s = 0.0
    for i in range(len(x)):
        s += a[i] * (x[i] - s)
        y[i] = s
    return y


def noise(d):
    return rng.uniform(-1, 1, int(SR * d))


def mix(*xs):
    n = max(len(x) + int(o * SR) for x, o in xs)
    y = np.zeros(n)
    for x, o in xs:
        i = int(o * SR)
        y[i : i + len(x)] += x
    return y


def save(n, x, g=0.85):
    x = np.tanh(x * 1.1)
    x = x / np.max(np.abs(x)) * g
    m = int(0.004 * SR)
    x[-m:] *= np.linspace(1, 0, m)
    w = wave.open(f"{out}/{n}.wav", "wb")
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((x * 32767).astype("<i2").tobytes())
    w.close()


def pop(f0, f1, d, p=3):
    x = sweep(f0, f1, d, 0.6)
    return x * env(len(x), 0.002, p)


def wet(d, fc, p=3):
    x = noise(d)
    n = len(x)
    return lp(x, np.linspace(fc, fc * 0.18, n)) * env(n, 0.002, p) * 2.2


save("spit", mix((pop(320, 820, 0.09), 0), (wet(0.07, 3800) * 0.5, 0)), 0.5)
save(
    "spit_big",
    mix((pop(150, 420, 0.17), 0), (wet(0.16, 2600) * 0.9, 0), (pop(90, 50, 0.2) * 0.8, 0.01)),
    0.75,
)
save("hit", mix((pop(300, 120, 0.13), 0), (wet(0.14, 3000), 0)), 0.65)
save(
    "hit_big",
    mix(
        (pop(210, 48, 0.32, 2.4) * 1.2, 0),
        (wet(0.34, 2300, 2.4) * 1.1, 0),
        (pop(520, 180, 0.1) * 0.5, 0.015),
    ),
    0.9,
)
save("eat", mix((pop(240, 420, 0.07), 0), (pop(300, 560, 0.08), 0.085)), 0.5)
save("wall", mix((pop(900, 520, 0.045), 0), (wet(0.04, 5000) * 0.4, 0)), 0.4)
t = T(0.36)
save(
    "boing",
    np.sin(
        2
        * np.pi
        * np.cumsum(260 + 150 * np.sin(2 * np.pi * 13 * t) * np.exp(-5 * t) + 180 * np.exp(-9 * t))
        / SR
    )
    * env(len(t), 0.003, 2.2),
    0.6,
)
t = T(0.75)
cr = np.sin(
    2 * np.pi * np.cumsum(170 + 260 * (t / 0.75) ** 2 + 30 * np.sin(2 * np.pi * 24 * t)) / SR
)
save(
    "over",
    mix(
        (np.sign(cr) * 0.25 * np.abs(np.sin(2 * np.pi * 17 * t)) + cr * 0.5, 0),
        (pop(880, 860, 0.09) * 0.7, 0.0),
        (pop(880, 860, 0.09) * 0.7, 0.2),
        (pop(990, 970, 0.09) * 0.7, 0.4),
    ),
    0.75,
)
save(
    "saved",
    mix(
        (sweep(900, 230, 0.42, 0.8) * env(int(SR * 0.42), 0.02, 1.4) * 0.7, 0),
        (wet(0.4, 2400, 1.4) * 0.6, 0),
        (pop(523, 523, 0.14), 0.36),
        (pop(784, 784, 0.22), 0.46),
    ),
    0.6,
)
t = T(1.0)
rasp = (
    np.sign(np.sin(2 * np.pi * np.cumsum(120 * np.exp(-1.6 * t) + 34) / SR))
    * np.exp(-3.2 * t)
    * 0.35
)
save(
    "burst",
    mix(
        (pop(130, 28, 0.8, 2) * 1.6, 0),
        (wet(0.9, 5200, 2.2) * 1.7, 0),
        (noise(0.03) * 1.2, 0),
        (lp(rasp, 1200), 0.05),
        *[
            (wet(0.08, rng.uniform(1500, 3600)) * rng.uniform(0.3, 0.7), rng.uniform(0.15, 0.85))
            for _ in range(16)
        ],
    ),
    0.98,
)


def crowd(d):
    n = int(SR * d)
    y = np.zeros(n)
    t = np.arange(n) / SR
    for _ in range(16):
        f = rng.uniform(260, 620)
        g = f * (1 + 0.22 * np.exp(-(((t - rng.uniform(0.15, 0.4)) / 0.25) ** 2)))
        s = 2 * np.pi * np.cumsum(g * (1 + 0.012 * np.sin(2 * np.pi * rng.uniform(5, 7) * t))) / SR
        y += (np.sin(s) + 0.5 * np.sin(2 * s) + 0.3 * np.sin(3 * s)) * rng.uniform(0.4, 1)
    return y / 16


c = crowd(1.6)
e = np.interp(np.arange(len(c)) / SR, [0, 0.18, 0.7, 1.6], [0, 1, 0.75, 0])
save("cheer", c * e + lp(noise(1.6), 2200) * e * 0.35, 0.55)
save("land", mix((pop(180, 80, 0.12), 0), (wet(0.09, 1800) * 0.6, 0)), 0.5)
save("stomp", mix((pop(95, 30, 0.6, 1.8) * 1.4, 0), (wet(0.5, 900, 2) * 1.2, 0)), 0.95)
save(
    "vent",
    lp(noise(0.55), np.linspace(5200, 900, int(SR * 0.55))) * env(int(SR * 0.55), 0.03, 1.5) * 2,
    0.5,
)
save("empty", mix((pop(200, 150, 0.06), 0), (pop(170, 120, 0.08), 0.08)), 0.4)
save("click", mix((pop(620, 880, 0.05), 0), (pop(880, 1100, 0.05) * 0.5, 0.03)), 0.45)
save("tick", pop(660, 655, 0.12), 0.5)
save("go", mix((pop(988, 985, 0.32, 1.8), 0), (pop(1318, 1314, 0.3, 1.8) * 0.7, 0)), 0.6)
t = T(0.5)
save(
    "catch",
    mix(
        (pop(260, 1040, 0.1) * 0.9, 0),
        (wet(0.07, 5200) * 0.5, 0),
        (pop(1568, 1560, 0.3, 2.2) * 0.45, 0.05),
        (pop(2093, 2085, 0.34, 2.2) * 0.35, 0.09),
    ),
    0.75,
)
save(
    "back",
    mix(
        (sweep(1500, 240, 0.26, 0.6) * env(int(SR * 0.26), 0.002, 2) * 0.7, 0),
        (pop(160, 60, 0.22) * 1.1, 0),
        (wet(0.22, 4200) * 0.8, 0),
    ),
    0.85,
)
save(
    "fire",
    mix(
        (
            lp(noise(0.9), np.linspace(500, 5200, int(SR * 0.9)))
            * env(int(SR * 0.9), 0.35, 1.6)
            * 1.6,
            0,
        ),
        (pop(392, 392, 0.16, 2), 0.1),
        (pop(523, 523, 0.16, 2), 0.24),
        (pop(784, 784, 0.34, 1.6), 0.38),
    ),
    0.7,
)
save(
    "gift",
    mix(
        *[
            (pop(f, f * 0.998, 0.34, 1.8) * 0.7, i * 0.075)
            for i, f in enumerate([784, 988, 1175, 1568, 2093])
        ]
    ),
    0.6,
)
save(
    "shell",
    mix(
        (noise(0.012) * 1.1, 0),
        *[
            (
                pop(rng.uniform(2200, 4600), rng.uniform(1800, 3000), 0.05) * rng.uniform(0.3, 0.6),
                rng.uniform(0, 0.16),
            )
            for _ in range(12)
        ],
    ),
    0.6,
)
save("full", mix((pop(740, 745, 0.05), 0), (pop(990, 995, 0.07) * 0.8, 0.03)), 0.3)


# ---- 乐器 ----
def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def marimba(m, d=0.5, v=1):
    t = T(d)
    f = hz(m)
    return v * (
        np.sin(2 * np.pi * f * t) * np.exp(-6.5 * t)
        + 0.35 * np.sin(2 * np.pi * f * 3.93 * t) * np.exp(-22 * t)
        + 0.12 * np.sin(2 * np.pi * f * 9.2 * t) * np.exp(-60 * t)
    )


def pluck(m, d=0.6, v=1):  # 拨弦
    f = hz(m)
    n = int(SR / f)
    b = rng.uniform(-1, 1, n)
    b = np.convolve(np.r_[b, b, b], np.ones(3) / 3, "same")[n : 2 * n]
    L = int(SR * d)
    y = np.zeros(L + n)
    y[:n] = b
    for i in range(n, L, n):
        y[i : i + n] = 0.994 * 0.5 * (y[i - n : i] + np.roll(y[i - n : i], 1))
    y = y[:L]
    y[-400:] *= np.linspace(1, 0, 400)
    return v * y * 1.3


def tuba(m, d=0.32, v=1):
    t = T(d)
    f = hz(m)
    return (
        v
        * (
            np.sin(2 * np.pi * f * t)
            + 0.4 * np.sin(4 * np.pi * f * t)
            + 0.18 * np.sin(6 * np.pi * f * t)
        )
        * np.interp(t, [0, 0.015, d * 0.6, d], [0, 1, 0.7, 0])
    )


def block(f=1500, v=1):
    return v * pop(f, f * 0.97, 0.05, 3)


def shake(v=1):
    x = noise(0.05)
    return v * (x - lp(x, 5000)) * env(len(x), 0.004, 2)


def kick(v=1):
    return v * pop(150, 45, 0.2, 2.5)


def clap(v=1):
    x = noise(0.12)
    return v * (lp(x, 3400) - lp(x, 900)) * env(len(x), 0.001, 3) * 2.2


save(
    "win",
    mix(
        *[
            (marimba(m, 0.7) + 0.5 * pluck(m, 0.7), i * 0.105)
            for i, m in enumerate([72, 76, 79, 84, 79, 84, 88])
        ]
    ),
    0.75,
)
save(
    "lose",
    mix(
        *[
            (marimba(m, 0.6) + 0.6 * tuba(m - 24, 0.6), i * 0.2)
            for i, m in enumerate([67, 65, 64, 60])
        ]
    ),
    0.65,
)


def er(m, d=0.5, v=1):  # 二胡似的长音，带点揉弦
    t = T(d)
    f = hz(m) * (1 + 0.007 * np.sin(2 * np.pi * 5.6 * t) * np.minimum(1, t * 5))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = sum(np.sin(k * ph) / k**1.25 for k in (1, 2, 3, 4, 5, 7))
    return v * x * np.interp(t, [0, 0.05, d * 0.75, d], [0, 1, 0.8, 0]) * 0.6


def suona(m, d=0.3, v=1):
    t = T(d)
    ph = 2 * np.pi * hz(m) * t + 0.09 * np.sin(2 * np.pi * 6.5 * t)
    x = (
        np.sin(ph)
        + 0.8 * np.sin(2 * ph)
        + 0.65 * np.sin(3 * ph)
        + 0.4 * np.sin(4 * ph)
        + 0.25 * np.sin(6 * ph)
    )
    return v * x * np.interp(t, [0, 0.012, d * 0.7, d], [0, 1, 0.75, 0]) * 0.32


def gong(d=1.4, v=1):
    t = T(d)
    return (
        v
        * sum(
            np.sin(2 * np.pi * f * t * (1 - 0.02 * t)) * np.exp(-k * t)
            for f, k in ((196, 2), (311, 2.6), (437, 3.3), (618, 4.4), (903, 6))
        )
        * 0.35
    )


def cym(v=1):
    x = noise(0.2)
    return v * (x - lp(x, 4200)) * env(len(x), 0.001, 3) * 1.4


def drum(v=1):
    return v * mix((pop(170, 78, 0.24, 2.6), 0), (wet(0.05, 1500) * 0.35, 0))


def out_song(name, y, L):
    y = y.copy()
    y[: SR * 2] += y[L : L + SR * 2]
    y = y[:L]
    y = np.tanh(y * 0.95)
    return y


def write(name, y):
    p = f"{out}/_{name}.wav"
    w = wave.open(p, "wb")
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((np.clip(y, -1, 1) * 32767).astype("<i2").tobytes())
    w.close()
    subprocess.run(
        [
            "ffmpeg",
            "-y",
            "-loglevel",
            "error",
            "-i",
            p,
            "-c:a",
            "libvorbis",
            "-q:a",
            "2",
            f"{songs}/{name}.ogg",
        ],
        check=True,
    )
    os.remove(p)
    print(name, round(len(y) / SR, 1), "s", os.path.getsize(f"{songs}/{name}.ogg") // 1024, "KB")


# 一首曲子分两层：平时只放底下那层；打急了，锣鼓和高音那层跟着响起来。两层一样长，对得上拍
def song(name, bpm, bars, chords, mel, kind):
    b = 60 / bpm
    L = int(bars * 4 * b * SR)
    lay = [np.zeros(L + SR * 3), np.zeros(L + SR * 3)]

    def put(x, beat, h=0):
        i = int(beat * b * SR)
        lay[h][i : i + len(x)] += x

    busy = kind not in ("menu", "street", "story")
    for k in range(bars):
        r, th = chords[k % len(chords)]
        o = k * 4
        tri = [r, r + (3 if th == "m" else 4), r + 7]
        if kind == "story":  # 只有拨弦和二胡，安安静静
            for s, n in enumerate((r - 12, r - 5, r, tri[1], r + 7, tri[1], r, r - 5)):
                put(pluck(n, 0.9, 0.26), o + s * 0.5)
            for beat, n in mel[k % len(mel)]:
                put(er(n - 12, min(b * 1.9, 1.4), 0.24), o + beat)
                put(marimba(n, 0.9, 0.13), o + beat)
            continue
        if kind == "boss":
            for s, v in ((0, 0.6), (0.75, 0.4), (1.5, 0.5), (2, 0.55), (2.75, 0.4), (3.5, 0.45)):
                put(tuba(r - 24 + (12 if s in (1.5, 3.5) else 0), 0.22, v), o + s)
            for s, v in (
                (0, 0.8),
                (0.5, 0.35),
                (1, 0.45),
                (1.5, 0.6),
                (2, 0.8),
                (2.75, 0.45),
                (3, 0.6),
                (3.5, 0.5),
            ):
                put(drum(v * 0.6), o + s)
            for s in (0.5, 1.5, 2.5, 3.5):
                [put(pluck(n, 0.22, 0.15), o + s) for n in tri]
        else:
            put(tuba(r - 24, 0.3, 0.55), o)
            put(tuba(r - 24 + 7, 0.3, 0.5), o + 2)
            if kind in ("fight2", "wave"):
                put(tuba(r - 12, 0.18, 0.3), o + 1.5)
                put(tuba(r - 12, 0.18, 0.3), o + 3.5)
            for s in (1, 3):
                [put(pluck(n, 0.35, 0.20), o + s) for n in tri]
            if busy:
                [put(pluck(n, 0.25, 0.13), o + s) for s in (1.5, 3.5) for n in tri]
            put(kick(0.55 if busy else 0.3), o)
            put(kick(0.5 if busy else 0.25), o + 2)
        for s in range(8):
            put(shake(0.10 if s % 2 else 0.06), o + s * 0.5)
        if busy:
            put(clap(0.26), o + 1)
            put(clap(0.26), o + 3)
            put(kick(0.3), o + 2.5)
        if k % 2:
            put(block(1500, 0.16), o + 3)
            put(block(1150, 0.16), o + 3.5)
        m = mel[k % len(mel)]
        for j, (beat, n) in enumerate(m):
            nx = m[j + 1][0] if j + 1 < len(m) else 4
            if kind == "boss":
                put(er(n - 12, min((nx - beat) * b * 1.05, 1.2), 0.34), o + beat)
                put(marimba(n, 0.4, 0.2), o + beat)
            elif kind == "street":
                put(pluck(n, 0.7, 0.42), o + beat)
                put(er(n - 12, min((nx - beat) * b, 1.1), 0.2), o + beat)
                put(marimba(n + 12, 0.4, 0.08), o + beat)
            elif kind == "wave":
                put(marimba(n, 0.4, 0.36), o + beat)
                put(suona(n - 12, min((nx - beat) * b * 0.8, 0.3), 0.16), o + beat)
            elif kind == "party":
                put(suona(n, min((nx - beat) * b * 0.9, 0.45), 0.34), o + beat)
                put(marimba(n - 12, 0.5, 0.26), o + beat)
                put(pluck(n, 0.5, 0.2), o + beat)
            elif kind == "fight2":
                put(pluck(n, 0.6, 0.5), o + beat)
                put(marimba(n - 12, 0.4, 0.18), o + beat)
            else:
                put(marimba(n, 0.55, 0.42), o + beat)
                put(pluck(n + (12 if busy and k >= bars // 2 else 0), 0.4, 0.13), o + beat)
            if busy:
                put(
                    suona(
                        n + (0 if kind == "boss" else 12 if n < 77 else 0),
                        min((nx - beat) * b * 0.9, 0.5),
                        0.30,
                    ),
                    o + beat,
                    1,
                )  # 热闹层：唢呐跟着唱
        if busy:
            for s in range(16):
                a = (0.55, 0.18, 0.3, 0.22)[s % 4]
                put(drum(a * 0.5), o + s * 0.25, 1)
            put(cym(0.4), o, 1)
            put(cym(0.3), o + 1.5, 1)
            put(cym(0.34), o + 3, 1)
            if k % 4 == 0:
                put(gong(1.3, 0.5), o, 1)
    a, h = [out_song(name, y, L) for y in lay]
    g = 0.8 / np.max(np.abs(a))
    if kind != "party":
        write(name, a * g)
    if kind == "party":
        write(name, np.clip((a + h * 0.75) * g * 0.8, -1, 1))
    elif busy:
        write(name + "_hot", h * min(g * 1.0, 0.62 / np.max(np.abs(h))))


C = [(60, "M"), (57, "m"), (65, "M"), (67, "M")]
D = [(65, "M"), (64, "m"), (62, "m"), (67, "M")]
A = [
    [(0, 79), (0.5, 76), (1, 79), (1.5, 81), (2.5, 79), (3, 76)],
    [(0, 72), (0.5, 74), (1, 76), (2, 74), (2.5, 72), (3, 69)],
    [(0, 69), (0.5, 72), (1, 74), (1.5, 77), (2.5, 76), (3, 74)],
    [(0, 74), (0.5, 76), (1, 74), (2, 79), (3, 79), (3.5, 79)],
]
B = [
    [(0, 84), (1, 81), (1.5, 79), (2, 81), (3, 77)],
    [(0, 79), (0.5, 76), (1, 79), (2, 76), (3, 74)],
    [(0, 74), (0.5, 77), (1, 81), (1.5, 77), (2, 74), (3, 72)],
    [(0, 74), (1, 79), (1.5, 81), (2, 83), (3, 79)],
]
song(
    "fight",
    152,
    16,
    C + C + D + C,
    A
    + [A[0], A[1], A[2], [(0, 74), (0.5, 76), (1, 79), (2, 72), (3, 72)]]
    + B
    + [A[0], A[1], A[2], [(0, 79), (0.5, 76), (1, 74), (2, 72)]],
    "fight",
)
song("menu", 108, 8, C + D, A + B, "menu")
# 第二首走小调五声，拨弦主奏
E = [(57, "m"), (57, "m"), (65, "M"), (67, "M")]
F = [(62, "m"), (57, "m"), (65, "M"), (64, "m")]
G = [
    [(0, 81), (0.75, 79), (1.5, 76), (2, 79), (3, 76)],
    [(0, 74), (0.5, 76), (1, 72), (2, 69), (3, 72), (3.5, 74)],
    [(0, 77), (0.75, 76), (1.5, 74), (2, 72), (3, 74)],
    [(0, 76), (0.5, 79), (1, 76), (2, 74), (3, 71)],
]
H = [
    [(0, 74), (0.5, 77), (1, 81), (2, 79), (3, 77)],
    [(0, 76), (1, 81), (1.5, 79), (2, 76), (3, 72)],
    [(0, 72), (0.5, 74), (1, 77), (1.5, 81), (2, 84), (3, 81)],
    [(0, 83), (1, 80), (2, 76), (3, 80)],
]
song(
    "fight2",
    164,
    16,
    E + E + F + E,
    G
    + G[:3]
    + [[(0, 76), (0.5, 74), (1, 72), (2, 69), (3, 69)]]
    + H
    + G[:3]
    + [[(0, 79), (0.5, 76), (1, 74), (2, 69)]],
    "fight2",
)
# 寿宴：低音鼓打头，二胡拉主旋律
boss_low = [(50, "m"), (50, "m"), (58, "M"), (57, "M"), (50, "m"), (55, "m"), (57, "M"), (50, "m")]
J = [
    [(0, 74), (1, 77), (1.5, 76), (2, 74), (3, 81)],
    [(0, 79), (0.5, 77), (1, 76), (2, 74)],
    [(0, 74), (0.5, 77), (1, 82), (2, 81), (3, 77)],
    [(0, 76), (1, 73), (2, 69), (3, 73)],
    [(0, 86), (1, 84), (1.5, 82), (2, 81), (3, 77)],
    [(0, 79), (0.5, 82), (1, 79), (2, 77), (3, 74)],
    [(0, 73), (0.5, 76), (1, 81), (2, 79), (3, 76)],
    [(0, 74), (2, 74), (3, 77)],
]
song(
    "boss",
    144,
    16,
    boss_low + boss_low,
    J
    + J[:4]
    + [
        [(0, 81), (0.5, 82), (1, 84), (2, 86), (3, 82)],
        [(0, 82), (1, 79), (2, 77), (3, 79)],
        [(0, 81), (1, 85), (2, 81), (3, 76)],
        [(0, 86), (1, 81), (2, 74)],
    ],
    "boss",
)
# ---- 夜市那一版加的 ----
save(
    "ult",
    mix(
        (sweep(120, 1500, 0.34, 0.8) * env(int(SR * 0.34), 0.02, 0.8) * 0.6, 0),
        (gong(1.1, 1.1), 0.3),
        (pop(110, 34, 0.6, 1.8) * 1.5, 0.3),
        (wet(0.5, 5200, 2) * 0.9, 0.3),
        *[(suona(m, 0.32, 0.5), 0.34 + i * 0.06) for i, m in enumerate((74, 79, 86))],
    ),
    0.95,
)
save(
    "ready",
    mix(*[(pop(f, f * 1.01, 0.16, 1.6) * 0.6, i * 0.05) for i, f in enumerate((1175, 1568, 2349))]),
    0.5,
)
save(
    "pop",
    mix(
        (pop(260, 900, 0.05) * 0.7, 0),
        (pop(420, 150, 0.14, 2.4) * 1.1, 0.03),
        (wet(0.16, 4200, 2.4) * 0.9, 0.03),
        (pop(1300, 1290, 0.09, 2) * 0.25, 0.04),
    ),
    0.7,
)
save(
    "bite", mix((pop(620, 240, 0.06), 0), (wet(0.07, 2600), 0.02), (pop(200, 90, 0.16), 0.07)), 0.65
)
t = T(0.95)
save(
    "fuse",
    (noise(0.95) - lp(noise(0.95), 4200))
    * (0.25 + 0.75 * rng.uniform(0, 1, len(t)))
    * np.linspace(0.35, 1, len(t))
    * 0.6
    + np.sin(2 * np.pi * np.cumsum(500 + 900 * (t / 0.95) ** 2) / SR)
    * 0.12
    * np.linspace(0, 1, len(t)),
    0.4,
)
t = T(0.6)
save(
    "clang",
    mix(
        (
            sum(
                np.sin(2 * np.pi * f * t) * np.exp(-k * t)
                for f, k in ((1180, 7), (1790, 9), (2630, 12), (3910, 16))
            )
            * 0.4,
            0,
        ),
        (noise(0.01), 0),
    ),
    0.55,
)
save(
    "serve",
    mix(
        *[
            (marimba(m, 0.5, 0.7) + pluck(m, 0.5, 0.3), i * 0.07)
            for i, m in enumerate((79, 84, 88))
        ],
        (pop(2093, 2085, 0.4, 2) * 0.3, 0.2),
    ),
    0.6,
)
t = T(0.5)
gr = np.sin(2 * np.pi * np.cumsum(330 - 190 * (t / 0.5) + 40 * np.sin(2 * np.pi * 19 * t)) / SR)
save(
    "angry",
    mix(
        (np.tanh(gr * 3) * 0.5 * env(len(t), 0.01, 1.2), 0),
        (pop(140, 60, 0.2), 0.0),
        (noise(0.02) * 0.6, 0.18),
    ),
    0.6,
)
save(
    "knock",
    mix(
        (pop(210, 96, 0.16, 2.4) * 1.2, 0),
        (pop(760, 520, 0.04) * 0.4, 0),
        (wet(0.06, 1700) * 0.5, 0),
    ),
    0.65,
)
save(
    "goal",
    mix(
        (gong(1.5, 1.0), 0),
        *[(suona(m, 0.26, 0.8), 0.02 + i * 0.11) for i, m in enumerate((79, 83, 86, 91))],
        (cym(0.8), 0),
        (cym(0.6), 0.22),
    ),
    0.85,
)
save("coin", mix((pop(1568, 1566, 0.09, 2) * 0.6, 0), (pop(2349, 2345, 0.3, 2) * 0.6, 0.06)), 0.4)
save("talk", mix((pop(420, 520, 0.05, 1.6), 0), (pop(840, 900, 0.04, 2) * 0.25, 0)), 0.35)
save(
    "rocket",
    mix(
        (sweep(380, 1700, 0.6, 0.8) * env(int(SR * 0.6), 0.04, 0.9) * 0.3, 0),
        (noise(0.6) * np.linspace(0.12, 0.02, int(SR * 0.6)), 0),
    ),
    0.3,
)
save(
    "bang",
    mix(
        (pop(120, 40, 0.5, 2) * 1.2, 0),
        (wet(0.7, 4600, 2), 0),
        *[
            (pop(rng.uniform(1800, 4200), 1500, 0.04) * 0.25, rng.uniform(0.12, 0.6))
            for _ in range(18)
        ],
    ),
    0.7,
)
K = [(60, "M"), (64, "m"), (65, "M"), (67, "M"), (57, "m"), (62, "m"), (65, "M"), (67, "M")]
M1 = [
    [(0, 76), (1.5, 79), (2, 81), (3, 79)],
    [(0, 76), (1, 74), (1.5, 72), (2, 74)],
    [(0, 72), (1.5, 74), (2, 77), (3, 76)],
    [(0, 74), (2, 79), (3, 81)],
    [(0, 84), (1.5, 81), (2, 79), (3, 76)],
    [(0, 77), (1, 76), (1.5, 74), (2, 69)],
    [(0, 72), (0.5, 74), (1, 77), (2, 81), (3, 79)],
    [(0, 79), (1, 76), (2, 74), (3, 71)],
]
song("street", 96, 16, K + K, M1 + M1[4:] + M1[:3] + [[(0, 74), (1, 76), (2, 72)]], "street")
N1 = [
    [(0, 79), (0.5, 79), (1, 81), (1.5, 79), (2, 76), (2.5, 79), (3, 84)],
    [(0, 83), (0.5, 81), (1, 79), (1.5, 76), (2, 79)],
    [(0, 77), (0.5, 77), (1, 79), (1.5, 77), (2, 74), (2.5, 77), (3, 81)],
    [(0, 79), (0.5, 76), (1, 74), (1.5, 76), (2, 79), (3, 79), (3.5, 79)],
]
N2 = [
    [(0, 84), (0.75, 83), (1.5, 81), (2, 79), (3, 76)],
    [(0, 81), (0.75, 79), (1.5, 76), (2, 74), (3, 72)],
    [(0, 77), (0.5, 79), (1, 81), (1.5, 84), (2, 86), (3, 84)],
    [(0, 83), (0.5, 81), (1, 79), (1.5, 81), (2, 83), (3, 86)],
]
song(
    "wave",
    172,
    16,
    C + C + D + C,
    N1
    + N1[:3]
    + [[(0, 79), (0.5, 76), (1, 74), (2, 72)]]
    + N2
    + N1[:3]
    + [[(0, 79), (0.5, 81), (1, 83), (2, 84)]],
    "wave",
)
song(
    "story",
    72,
    8,
    [(57, "m"), (65, "M"), (60, "M"), (67, "M"), (57, "m"), (62, "m"), (65, "M"), (67, "M")],
    [
        [(0, 76), (2, 72), (3, 74)],
        [(0, 72), (2, 69)],
        [(0, 67), (1, 72), (2, 76)],
        [(0, 74), (3, 71)],
        [(0, 72), (2, 76), (3, 79)],
        [(0, 77), (2, 74)],
        [(0, 72), (1, 74), (2, 69)],
        [(0, 71), (2, 74)],
    ],
    "story",
)
song("party", 132, 16, C + D + C + D, [M1[0], M1[1], M1[2], M1[3]] + B + N1 + B, "party")

# 后加的音效都写在最后：随机数是一路接着用的，插在前面会把别的声音也改了
save("drum", mix((pop(150, 62, 0.34, 2.2) * 1.3, 0), (wet(0.07, 1300) * 0.5, 0)), 0.75)
save(
    "splash",
    mix(
        (wet(0.5, 5200, 2.2) * 0.9, 0),
        (pop(240, 70, 0.3) * 1.1, 0),
        *[
            (pop(rng.uniform(260, 420), rng.uniform(600, 980), 0.07) * 0.5, 0.2 + i * 0.075)
            for i in range(6)
        ],
    ),
    0.8,
)
t = T(0.42)
f = np.interp(t, [0, 0.09, 0.2, 0.42], [520, 830, 760, 470])
y = np.cumsum(f) / SR * 2 * np.pi
save(
    "meow",
    (np.sin(y) + 0.5 * np.sin(2 * y) + 0.28 * np.sin(3 * y))
    * np.interp(t, [0, 0.04, 0.25, 0.42], [0, 1, 0.7, 0]),
    0.5,
)
# 收炮：先往回一吸，再“啵”地张开嘴
save(
    "tuck",
    mix(
        (sweep(300, 760, 0.1, 0.8) * np.linspace(0.15, 1, int(SR * 0.1)) * 0.6, 0),
        (wet(0.1, 2600, 1.2)[::-1] * 0.5, 0),
        (pop(700, 420, 0.07), 0.1),
    ),
    0.42,
)
# 绝杀定住的那一下：刀出鞘似的一声“锵”，底下一记闷鼓，再往上抽一口气，等着炸
t = T(0.6)
ring = sum(
    np.sin(2 * np.pi * f * t) / k for f, k in [(2093, 1), (3322, 1.6), (4710, 2.4), (6230, 3.4)]
)
save(
    "kill",
    mix(
        (ring * env(len(t), 0.001, 5) * 0.55, 0),
        (wet(0.12, 7000, 2) * 0.7, 0),
        (pop(110, 34, 0.5, 2.2) * 1.5, 0.01),
        (noise(0.34) * np.linspace(0, 1, int(SR * 0.34)) ** 3 * 0.35, 0.1),
        (sweep(180, 620, 0.34, 1.4) * np.linspace(0, 1, int(SR * 0.34)) ** 2 * 0.5, 0.1),
    ),
    0.85,
)

# ---- 八种炮。重新起个头，前面的改了也不影响这几声 ----
rng = np.random.default_rng(41)
save(
    "soup",  # 一包汤溅开
    mix(
        (pop(140, 52, 0.24, 2.4) * 1.1, 0),
        (wet(0.4, 2700, 1.9) * 1.2, 0),
        *((pop(700 + 500 * k % 900, 1300, 0.05) * 0.35, 0.1 + 0.05 * k) for k in range(4)),
    ),
    0.7,
)
save(
    "seeds",  # 一把芝麻撒在桌上
    mix(
        *(
            (pop(f, f * 0.8, 0.03, 2.5) * g, o)
            for f, g, o in zip(
                rng.uniform(2300, 4200, 11),
                rng.uniform(0.4, 1, 11),
                np.sort(rng.uniform(0, 0.17, 11)),
            )
        ),
        (wet(0.06, 6000) * 0.3, 0),
    ),
    0.42,
)
save("roll", mix((pop(230, 500, 0.09, 2), 0), (wet(0.07, 1700) * 0.7, 0.01)), 0.45)  # 粘上一块
save(
    "thud",  # 寿桃砸桌子
    mix(
        (pop(135, 40, 0.34, 2.2) * 1.3, 0),
        (wet(0.2, 1300, 2.2) * 0.9, 0),
        (pop(420, 170, 0.08) * 0.5, 0),
    ),
    0.8,
)
t = T(0.5)
save(
    "ding",  # 青团弹一下
    sum(
        np.sin(2 * np.pi * f * t) * np.exp(-d * t) * g
        for f, d, g in ((988, 9, 1), (1976, 13, 0.4), (2962, 20, 0.22))
    )
    * env(len(t), 0.002, 1),
    0.42,
)
x = sweep(210, 620, 0.26, 0.7)
save(
    "toss", mix((x * env(len(x), 0.03, 1.6) * 0.8, 0), (wet(0.22, 3000, 1.6) * 0.6, 0)), 0.5
)  # 高高抛出去
