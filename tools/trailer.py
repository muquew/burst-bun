"""剪短片：把 film.gd 录的镜头按拍子接起来，配上音乐和音效

python tools/trailer.py <录像目录> <封面图> <出哪儿.mp4> [<动图.webp>]

曲子是掌柜战那首，一分钟 144 拍，一拍正好 25 帧，所以每一刀、每一下爆都卡在拍子上。
音效不是另配的：录像时记了每一声在第几帧响、多高多响，这里照单放回去。
同时出两份：带声音的，结尾再亮一次封面；去掉声音、大字和结尾的，名字多个 -silent，给 CrazyGames 当预览（它不收声音，也不要宣传字样）。
写了动图的话，再从里面挑几段接成一张循环的，放在仓库首页，见 tools/docs_loops.sh。
整套怎么录、怎么剪，跑 tools/trailer.sh。
"""

import json
import os
import subprocess
import sys
import wave

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = __file__.rsplit("/", 2)[0]
ZH = os.environ.get("BUN_LANG") == "zh"  # 中文版：大字换成中文
FPS, BEAT, SR = 60, 25, 48000
# 镜头、对拍子的是哪件事、那件事落在第几拍、从第几拍放到第几拍。
# boom 是真正炸开的那一下：撑破以后先定格一会儿，隔几十帧才炸
CUTS = [
    ("fire", "hit", 5, 2, 6.5),
    ("burst", "boom", 10, 6.5, 11.75),
    ("curl", "hit", 13, 11.75, 13.75),
    ("soup", "hit", 15, 13.75, 15.75),
    ("ding", "hit", 17, 15.75, 17.75),
    ("snow", "hit", 19, 17.75, 19.75),
    ("lob", "hit", 21, 19.75, 21.75),
    ("catch", "catch", 23, 21.75, 26.5),
    ("ult2", "ult", 26.6, 26.5, 27.5),
    ("ult2", "slam", 28.5, 27.5, 29.5),
    ("rage2", "rage", 29.6, 29.5, 31),
    ("rage2", "leg", 31.5, 31, 33),
    ("rage5", "fury", 34, 33, 35),
    ("chain", "pop", 35.5, 35, 38.25),
    ("last", "boom", 42, 38.25, 44),
]
# 五种炮亮相时底下的大字，只有带声音的那份有
WORDS = {
    "curl": "CURVES!",
    "soup": "SPLASHES!",
    "ding": "BOUNCES!",
    "snow": "SNOWBALLS!",
    "lob": "LOBS!",
}
if ZH:
    WORDS = dict(zip(WORDS, ("拐弯！", "溅汤！", "弹墙！", "越滚越大！", "从天而降！")))
# 横版里挑四帧当截图，itch.io 和应用商店用：哪个镜头、哪件事之后第几帧、叫什么
STILLS = [
    ("burst", "boom", 14, "1-burst"),
    ("curl", "hit", -20, "2-shots"),
    ("chain", "pop", 48, "3-chain"),
    ("rage5", "fury", 18, "4-rage"),
]
DEMO = ("fire", "burst", "catch", "chain", "last")  # 动图用哪几段
END, TAIL = 44, 3  # 正片几拍，封面再亮几拍
LOUD = {"over": -8, "cheer": -3}  # 在游戏里合适、跟音乐一起放就太抢的，压低几分贝
SONG = 20  # 曲子从第几拍放起，正好在正片结束时转回开头那一重拍


def run(*a, **k):
    return subprocess.run(["ffmpeg", "-v", "error", *a], check=True, **k)


# ---------------- 画面 ----------------


def clip(path, first, n, w, h):
    how = f"select='between(n,{first},{first + n - 1})'"
    raw = run(
        *["-i", path, "-vf", how, "-fps_mode", "passthrough", "-f", "rawvideo"],
        *["-pix_fmt", "rgb24", "-"],
        capture_output=True,
    ).stdout
    a = np.frombuffer(raw, np.uint8).reshape(-1, h, w, 3)
    assert len(a) == n, f"{path} 只有 {len(a)} 帧，要 {n}"
    return a


def near(im, s, dx=0.0, dy=0.0):
    """推近 s 倍，dx dy 是抖开多少像素"""
    w, h = im.size
    bw, bh = w / s, h / s
    x = min(max((w - bw) / 2 + dx, 0), w - bw)
    y = min(max((h - bh) / 2 + dy, 0), h - bh)
    return im.resize((w, h), Image.BILINEAR, (x, y, x + bw, y + bh))


def rush(im, a, base=1.0):
    """往里冲的那种糊"""
    if a < 0.004:
        return near(im, base) if base > 1 else im
    n = 7 if a < 0.12 else 18
    s = sum(np.asarray(near(im, base + a * i / n), np.float32) for i in range(n))
    return Image.fromarray((s / n).astype(np.uint8))


def flash(im, a):
    x = np.asarray(im, np.float32)
    return Image.fromarray((x + (np.array([255, 246, 222]) - x) * a).astype(np.uint8))


def label(s, w, h):
    """一个歪着的大字：黄的，厚厚一圈墨边"""
    z = round(min(w / len(s) * (0.8 if ZH else 1.05), h * 0.17))
    ttf = "tools/fonts/kuaile-full.ttf" if ZH else "assets/fonts/lilita.ttf"
    f = ImageFont.truetype(f"{ROOT}/{ttf}", z)
    edge = round(z * 0.13)
    x0, y0, x1, y1 = f.getbbox(s, stroke_width=edge)
    im = Image.new("RGBA", (x1 - x0 + 40, y1 - y0 + 40 + edge), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    at = (20 - x0, 20 - y0)
    ink = (58, 23, 18, 255)
    d.text((at[0], at[1] + edge * 0.8), s, font=f, fill=ink, stroke_width=edge, stroke_fill=ink)
    d.text(at, s, font=f, fill=(255, 181, 46, 255), stroke_width=edge, stroke_fill=ink)
    d.text((at[0], at[1] - z * 0.02), s, font=f, fill=(255, 197, 82, 255))
    return im.rotate(3, Image.BICUBIC, expand=True)


def stick(im, big, i):
    """第 i 帧：从大到小砸上来，再轻轻晃着"""
    t = min(1, i / 7)
    k = 1 + 0.9 * (1 - t) ** 3 - 0.06 * np.sin(np.pi * min(1, i / 12))
    a = big.resize((round(big.width * k), round(big.height * k)), Image.BICUBIC)
    if t < 0.5:
        a.putalpha(a.getchannel("A").point(lambda v: int(v * (0.3 + t * 1.4))))
    im = im.copy()
    im.paste(a, (round((im.width - a.width) / 2), round(im.height * 0.86 - a.height / 2)), a)
    return im


def cover(im, n, out):
    """封面：第一帧一动不动，每拍顶一下，最后一头扎进去"""
    for i in range(n):
        t = i / BEAT
        punch = np.exp(-(t % 1) * 7) * 0.05 * (i >= BEAT or not out)
        s = 1 + 0.02 * t + punch
        g = np.random.default_rng(i)
        k = punch * 160
        fr = near(im, s, *(g.uniform(-k, k, 2)))
        left = n - 1 - i
        yield rush(im, 0.5 * (1 - left / 8) ** 2, s) if out and left < 8 else fr


# ---------------- 声音 ----------------


def load(path):
    raw = run(
        *["-i", path, "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True
    ).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2)


def pitched(a, k):
    n = int(len(a) / k)
    x = np.arange(n) * k
    return np.stack([np.interp(x, np.arange(len(a)), a[:, c]) for c in range(2)], 1)


def sweep(sec, f0, f1, wide=0.6):
    """一阵风：噪音从低扫到高，或者反过来"""
    g = np.random.default_rng(int(f0 + f1))
    n, step = 2048, 512
    out = np.zeros(int(sec * SR) + n)
    f = np.fft.rfftfreq(n, 1 / SR)
    win = np.hanning(n)
    m = int(sec * SR) // step
    for i in range(m):
        c = f0 * (f1 / f0) ** (i / m)
        band = np.exp(-((np.log(np.maximum(f, 1) / c) / wide) ** 2))
        x = np.fft.irfft(band * np.exp(1j * g.uniform(0, 2 * np.pi, len(f))), n)
        out[i * step : i * step + n] += x * win
    return out / np.abs(out).max()


def stereo(x, pan=0.0):
    return np.stack([x * (1 - max(0, pan)), x * (1 + min(0, pan))], 1)


def low(a, hz):
    """捂住耳朵那种闷，慢动作时换成它"""
    s = np.fft.rfft(a, axis=0)
    f = np.fft.rfftfreq(len(a), 1 / SR)[:, None]
    return np.fft.irfft(s / (1 + (f / hz) ** 4), len(a), axis=0)


def sound(cuts, total):
    n = int(total * SR / FPS) + SR
    fx, song = np.zeros((n, 2)), np.zeros((n, 2))

    def put(a, fr, v):
        i = int(fr * SR / FPS)
        m = min(len(a), n - i)
        if m > 0:
            fx[i : i + m] += a[:m] * v

    lib = {}
    slow = np.ones(total + FPS)
    duck = np.zeros(n)
    t = np.arange(n) / SR
    for name, log, first, begin, count in cuts:
        last = {}
        for e in log:
            f = e["f"] - first + begin
            if not begin <= f < begin + count:
                continue
            if "slow" in e:
                slow[int(f)] = min(1, max(e["slow"], 0.12))
            elif "snd" in e:
                s = e["snd"]
                if f - last.get(s, -9) < 3:  # 游戏里挨得太近的同一声也只响一次
                    continue
                last[s] = f
                lib.setdefault(s, load(f"{ROOT}/assets/sounds/{s}.wav"))
                put(pitched(lib[s], e["pitch"]), f, 10 ** ((e["vol"] + LOUD.get(s, 0)) / 20))
            elif e["k"] == "boom":
                d = np.clip(t * FPS - f, 0, None) / FPS
                duck = np.maximum(duck, np.where(t * FPS >= f, np.exp(-d * 1.6), 0))
                k = np.arange(int(1.1 * SR)) / SR
                boom = np.sin(2 * np.pi * np.cumsum(34 + 90 * np.exp(-k * 9)) / SR)
                put(stereo(boom * np.exp(-k * 3.4)), f, 0.75)
                up = sweep(0.8, 260, 5200, 0.45)
                up *= np.linspace(0, 1, len(up)) ** 2.4
                put(stereo(up), f - len(up) / SR * FPS + 1, 0.3)
    wind = sweep(0.34, 5200, 420, 0.7) * np.sin(np.linspace(0, np.pi, int(0.34 * SR) + 2048)) ** 2
    for i, c in enumerate(cuts):
        put(stereo(wind, 0.35 * (-1) ** i), c[3] - 9, 0.3)
    drum, bang = (load(f"{ROOT}/assets/sounds/{x}.wav") for x in ("drum", "bang"))
    for b, v in [(0, 0.9), (1, 0.9), (1.5, 0.6), (END, 1.0)]:
        put(drum, b * BEAT, v)
    put(bang, END * BEAT, 0.5)

    a, h = (load(f"{ROOT}/assets/music/{x}.ogg") for x in ("boss", "boss_hot"))
    loop = 64 * BEAT * SR // FPS
    pick = (np.arange(n) + SONG * BEAT * SR // FPS) % loop
    dry = a[pick] + h[pick] * 0.9
    wet = low(dry, 520) * 1.25
    e = np.interp(t * FPS, np.arange(len(slow)), slow)
    k = int(0.05 * SR)
    e = np.convolve(np.pad(e, k // 2, "edge"), np.ones(k) / k, "same")[k // 2 : k // 2 + n]
    mix = np.clip((0.8 - e) / 0.45, 0, 1)[:, None]
    song = dry * (1 - mix) + wet * mix
    fx = np.tanh(fx * 0.8)  # 好几声撞在一起时别炸
    lead = np.abs(fx).max(1).reshape(-1, SR // FPS).max(1)  # 音效响的那一下，音乐让一让
    for i in range(1, len(lead)):
        lead[i] = max(lead[i], lead[i - 1] * 0.88)
    lead = np.interp(np.arange(n), np.arange(len(lead)) * (SR // FPS), lead)
    song *= ((1 - 0.7 * duck) * (1 - 0.4 * lead))[:, None]
    out = fx + song
    end = total * SR // FPS
    fade = np.clip((end - np.arange(n)) / (1.6 * BEAT * SR / FPS), 0, 1)[:, None] ** 1.5
    out = np.tanh(out * 0.8 * fade)[:end]
    return out / np.abs(out).max() * 0.84


def heard(path):
    """录像时记下的单子，补上炸开的那一帧：就是炸开那一声响的时候"""
    log = json.load(open(path))
    burst = next((e["f"] for e in log if e.get("k") == "burst"), None)
    if burst is not None:
        f = next(e["f"] for e in log if e.get("snd") == "burst" and e["f"] >= burst)
        log.append({"f": f, "k": "boom"})
    return log


def stills(where, to):
    """从录好的横版里挑四帧当截图"""
    w, h = json.load(open(f"{where}/size.json"))
    for name, key, after, pic in STILLS:
        f = next(e["f"] for e in heard(f"{where}/{name}.json") if e.get("k") == key)
        im = Image.fromarray(clip(f"{where}/{name}.mkv", f + after, 1, w, h)[0])
        im.save(f"{to}/{pic}.jpg", quality=92)


def main():
    if sys.argv[1] == "stills":  # 只要截图，不剪片子
        return stills(*sys.argv[2:4])
    where, front, to = sys.argv[1:4]
    size = json.loads(open(f"{where}/size.json").read())
    w, h = size
    face = Image.open(front).convert("RGB").resize((w, h), Image.LANCZOS)
    cuts = []
    for name, key, on, start, stop in CUTS:
        log = heard(f"{where}/{name}.json")
        f = next(e["f"] for e in log if e.get("k") == key)
        first = round(f - (on - start) * BEAT)
        assert first >= 0, f"{name} 开头不够长，差 {-first} 帧"
        cuts.append(
            (name, log, first, round(start * BEAT), round(stop * BEAT) - round(start * BEAT))
        )
    if w >= 1920 and not ZH:
        stills(where, f"{ROOT}/submission/web/itch/screenshots")
    total = (END + TAIL) * BEAT
    wav = to.replace(".mp4", ".wav")
    pcm = (sound(cuts, total) * 32767).astype("<i2")
    with wave.open(wav, "wb") as f:
        f.setnchannels(2)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(pcm.tobytes())
    look = ["-vf", "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p"]
    look += ["-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709"]
    look += ["-c:v", "libx264", "-preset", "medium", "-crf", "17", "-movflags", "+faststart"]
    raw = ["-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{w}x{h}", "-r", str(FPS), "-i", "-"]
    silent = to.replace(".mp4", "-silent.mp4")
    pipes = [
        subprocess.Popen(["ffmpeg", "-y", "-v", "error", *a], stdin=subprocess.PIPE)
        for a in (
            [*raw, "-i", wav, *look, "-c:a", "aac", "-b:a", "256k", "-shortest", to],
            [*raw, *look, "-an", silent],
        )
    ]
    demo = None
    if len(sys.argv) > 4:
        small = ["-vf", "fps=16,scale=800:-1:flags=lanczos", "-c:v", "libwebp_anim", "-loop", "0"]
        small += ["-q:v", "45", "-compression_level", "5", "-preset", "drawing", sys.argv[4]]
        demo = subprocess.Popen(
            ["ffmpeg", "-y", "-v", "error", *raw, *small], stdin=subprocess.PIPE
        )
        pipes.append(demo)
    n = 0

    def write(im, plain=None):  # plain 是没有大字的那一份
        nonlocal n
        pipes[0].stdin.write(np.asarray(im).tobytes())
        if n < END * BEAT:
            pipes[1].stdin.write(np.asarray(plain or im).tobytes())
        n += 1

    for im in cover(face, 2 * BEAT, True):
        write(im)
    for name, log, first, begin, count in cuts:
        text = label(WORDS[name], w, h) if name in WORDS else None
        big = {e["f"] - first for e in log if e.get("k") in ("boom", "slam", "revive")}
        for i, a in enumerate(clip(f"{where}/{name}.mkv", first, count, w, h)):
            im = Image.fromarray(a)
            if i < 6:  # 每换一个镜头，先冲一下再站稳
                im = rush(im, 0.16 * (1 - i / 6) ** 2, 1 + 0.07 * (1 - i / 6) ** 2)
            for b in big:
                if 0 <= i - b < 7:
                    im = rush(im, 0.22 * (1 - (i - b) / 7) ** 2)
                if 0 <= i - b < 3:
                    im = flash(im, [0.55, 0.3, 0.12][i - b])
            write(stick(im, text, i) if text else im, im)
            if demo and name in DEMO:
                demo.stdin.write(np.asarray(im).tobytes())
    for im in cover(face, TAIL * BEAT, False):
        write(im)
    for p in pipes:
        p.stdin.close()
        assert p.wait() == 0
    print(f"{to}：{n / FPS:.2f} 秒；{silent}：{END * BEAT / FPS:.2f} 秒")


main()
