# 撑爆 burst-bun

子弹是你身上的肉。喂胖他，撑爆他。

**[点开就玩](https://muquew.github.io/burst-bun/)**，手机电脑都行，第一次要加载大约 32 MB。

![标题画面](docs/title.jpg)
![撑爆的一刻](docs/burst.jpg)
![流水席挑配料](docs/feast.jpg)

一对一的点心大乱斗，用 Godot 4.8 做的。

- 开炮吐的是自己的肉，打出去你就瘦，打中他他就胖
- 胖过头有一秒能憋住：赶紧吐肉就活，再挨一下就炸
- 没打中的面团留在地上，谁都能捡回来吃
- 炮飞到眼前那一下按住，能一口接住，还回去的更快更撑人

## 怎么玩

| 模式 | |
|---|---|
| 闯关 | 八笼对手，打赢谁就能用谁；全过之后可以加辣再来一遍 |
| 流水席 | 一桌接一桌，赢了挑一样配料，输了被对手吃掉一样，看能吃到第几桌 |
| 今日席 | 流水席的每日版，同一天所有人的角色、对手和配料都一样 |
| 双人 | 同一块屏幕或同一个键盘，三局两胜 |

8 个角色、8 个场地、16 样配料、14 样靠战绩解锁的行头。第一次玩会先带你走一遍教学。

## 操作

| | 走 | 打（按住蓄力，松手开炮） |
|---|---|---|
| 电脑单人 | WASD | 鼠标瞄准，按住左键；或者按空格自动瞄准 |
| 电脑双人 | WASD / 方向键 | 空格 / 回车，自动瞄准 |
| 手机单人 | 左拇指 | 右拇指，拖着瞄准，不拖就自动瞄 |
| 手机双人 | 一人一根拇指：按住走，松手打 | |
| 手柄 | 左摇杆 | 右摇杆瞄准，RT 或 A |

菜单用键盘和手柄也能操作。左右手对调、音量、震动、画面晃动和流畅优先都在设置里。

## 运行

装 [Godot 4.8](https://godotengine.org)，打开 `project.godot`，按 F5。

打网页版（要先装好 Godot 的导出模板，命令行里能用 `godot`，Python 装了 `fonttools`）：

```bash
tools/build_web.sh
```

结果在 `build/site`，整个文件夹放到任何静态网站上就能玩。发布到 GitHub Pages（线上只认发布过的包，光推代码不会变）：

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
| 角色、场地、配料、行头、八关难度 | `scripts/data.gd` |
| 流水席怎么越来越难 | `scripts/feast.gd` |
| 教学 | `scripts/lesson.gd` |
| 规则和节奏 | `scripts/sim.gd` 开头几行常量 |
| 电脑怎么打 | `scripts/brain.gd` |
| 音效和音乐 | `tools/make_audio.py`（要 `numpy` 和 `ffmpeg`） |
| 图标 | `tools/icon.gd`，直接用游戏里的角色画 |
| 画法 | `scripts/ink.gd`。每帧都变的图形都走它，几百个合成一次画完。别在每帧重画的地方用 `draw_circle`、`draw_arc`、`StyleBoxFlat`，网页和手机会卡 |
| 界面和文案 | `scripts/main.gd`、`scripts/pages.gd`，改完跑 `python3 tools/subset.py`，不然新字显示不出来 |

规则和画面是分开的，所以能让电脑自己跟自己打来调平衡：

```bash
godot --headless --path . -s tools/balance.gd -- len 24 .5
```

```bash
godot --headless --fixed-fps 20 --path . -s tools/soak.gd -- ladder .3 0 7
```

第一条看一局多长、翻盘几次；第二条让一个水平 0.3 的电脑从第一关打到最后。
把 `len 24 .5` 换成 `chars 10 0 1 2 3 4 5 6 7` 看角色胜率，换成 `adds 40 0 1 2` 看配料值不值；把 `ladder .3 0 7` 换成 `abuse` 会专门找茬：连点、中途退出、暂停时转屏。

## 字体

站酷快乐体，SIL Open Font License 1.1，许可全文在 `assets/字体许可-OFL.txt`。
