"""切磋页选场地用的九张小图：把 tools/capture.gd 的 tops 拍下来的台面裁好、拼成一张。

python3 tools/art/arenas.py 放截图的目录 assets/art
"""

import sys

import sheet
from PIL import Image

BOX = (150, 130, 1450, 890)  # 连桌布带台面，tops 会报台面在哪
W, H = 384, 224


if __name__ == "__main__":
    im = Image.new("RGB", (W * 3 + 8, H * 3 + 8))
    at = {}
    for k in range(9):
        x, y = k % 3 * (W + 4), k // 3 * (H + 4)
        shot = Image.open(f"{sys.argv[1]}/top{k}.png").convert("RGB")
        im.paste(shot.crop(BOX).resize((W, H), Image.LANCZOS), (x, y))
        at[f"arenas_{k}"] = (x, y, W, H, W / 2, H / 2, 1)
    im.save(f"{sys.argv[2]}/arenas.webp", quality=82, method=6)
    sheet.note("arenas", at)
    print(im.size)
