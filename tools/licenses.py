# 游戏自己的许可，加上引擎和字体的，拼成一份。放到哪儿都得带着它
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
PARTS = [
    "LICENSE",
    "engine/GODOT_LICENSE.txt",
    "engine/GODOT_COPYRIGHT.txt",
    "assets/fonts/OFL-kuaile.txt",
    "assets/fonts/OFL-lilita.txt",
]


def write(path):
    all = [open(os.path.join(ROOT, p), encoding="utf8").read() for p in PARTS]
    open(path, "w", encoding="utf8").write("\n\n".join(all))
