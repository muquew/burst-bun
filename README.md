# 撑爆 burst-bun

子弹是你身上的肉。喂胖他，撑爆他。

**[点开就玩](https://muquew.github.io/burst-bun/)**，手机电脑都行，第一次要加载大约 32 MB。

![标题画面](docs/title.jpg)
![撑爆的一刻](docs/burst.jpg)

一对一的点心大乱斗，用 Godot 4.8 做的。

- 开炮吐的是自己的肉，打出去你就瘦，打中他他就胖
- 胖过头有一秒能憋住：赶紧吐肉就活，再挨一下就炸
- 没打中的面团留在地上，谁都能捡回来吃
- 8 个角色、8 个场地；单人闯八关，或者两个人同屏对打，三局两胜

## 操作

| | 走 | 打（按住蓄力，松手开炮） |
|---|---|---|
| 电脑单人 | WASD | 鼠标瞄准，按住左键；或者按空格自动瞄准 |
| 电脑双人 | WASD / 方向键 | 空格 / 回车，自动瞄准 |
| 手机单人 | 左拇指 | 右拇指，拖着瞄准，不拖就自动瞄 |
| 手机双人 | 一人一根拇指：按住走，松手打 | |
| 手柄 | 左摇杆 | 右摇杆瞄准，RT 或 A |

## 运行

装 [Godot 4.8](https://godotengine.org)，打开 `project.godot`，按 F5。

打网页版（要先装好 Godot 的导出模板，命令行里能用 `godot`，Python 装了 `fonttools`）：

```bash
tools/build_web.sh
```

结果在 `build/site`，整个文件夹放到任何静态网站上就能玩。发布到 GitHub Pages：

```bash
tools/publish_web.sh
```

打 Windows 和安卓版（安卓要 Android SDK 和自己的签名钥匙，变量写在脚本开头）：

```bash
tools/build_apps.sh
```

## 改东西

| 想改 | 去哪 |
|---|---|
| 角色、场地、八关难度 | `scripts/data.gd` |
| 规则和节奏 | `scripts/sim.gd` 开头几行常量 |
| 电脑怎么打 | `scripts/brain.gd` |
| 音效和音乐 | `tools/make_audio.py`（要 `numpy` 和 `ffmpeg`） |
| 图标 | `tools/icon.gd`，直接用游戏里的角色画 |
| 界面文案 | `scripts/main.gd`，改完跑 `python3 tools/subset.py`，不然新字显示不出来 |

规则和画面是分开的，所以能让电脑自己跟自己打来调平衡：

```bash
godot --headless --path . -s tools/balance.gd -- len 24 .5
```

```bash
godot --headless --fixed-fps 20 --path . -s tools/soak.gd -- ladder .3 0 7
```

第一条看一局多长、翻盘几次；第二条让一个水平 0.3 的电脑从第一关打到最后。

## 字体

站酷快乐体，SIL Open Font License 1.1，许可全文在 `assets/字体许可-OFL.txt`。
