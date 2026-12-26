# 撑爆 burst-bun

子弹是你身上的肉。喂胖他，撑爆他。

**[点开就玩](https://muquew.github.io/burst-bun/)**，手机电脑都行，第一次要下载大约 9 MB，之后断网也能玩。

![夜市](docs/title.jpg)
![绝活](docs/ult.jpg)
![群殴，连爆](docs/wave.jpg)
![地图](docs/market.jpg)
![成就](docs/feats.jpg)
![烟花爆法](docs/boom.jpg)

用 Godot 4.8 做的点心大乱斗。

- 开炮吐的是自己的肉，打出去你就瘦，打中他他就胖
- 胖过头有一秒能憋住：赶紧吐肉就活，再挨一下就炸
- 没打中的面团留在地上，谁都能捡回来吃
- 炮飞到眼前那一下按住，能一口接住，还回去的更快更撑人
- 火候攒满以后鼓到底再松手，放绝活，八个角色八样

## 怎么玩

| 模式 | |
|---|---|
| 夜市 | 八个摊、三十二关，一路打一路收伙伴，有头有尾有故事。五种关：对打、群殴、上菜、抢丸子、掌柜。每关三颗星，攒星星换行头；全过之后可以加辣再来一遍，另有一个结局 |
| 流水席 | 一桌接一桌，赢了挑一样配料，输了被对手吃掉一样，看能吃到第几桌 |
| 今日席 | 流水席的每日版，同一天所有人的角色、对手和配料都一样，吃完能复制战绩找朋友比 |
| 切磋 | 对打、抢丸子、一起扛。和朋友同一块屏幕或同一个键盘，也可以找三档强弱的电脑来陪 |
| 点心谱 | 八个角色的本事、绝活和花色，十九样靠战绩解锁的行头，还能重看每个角色的故事。铜板打赢了就有 |
| 成就 | 八组六十四个，领铜板、换行头，攒够数还能换爆开的样子：撒花、铜钱雨、爆米花、泼墨、烟花…… 旁边是战绩 |

第一次玩会先带你走一遍教学。

## 操作

| | 走 | 打（按住蓄力，松手开炮） |
|---|---|---|
| 电脑单人 | WASD | 鼠标瞄准，按住左键；或者按空格自动瞄准 |
| 电脑双人 | WASD / 方向键 | 空格 / 回车，自动瞄准 |
| 手机单人 | 左拇指 | 右拇指，拖着瞄准，不拖就自动瞄 |
| 手机双人 | 一人一根拇指：按住走，松手打 | |
| 手柄 | 左摇杆 | 右摇杆瞄准，RT 或 A |

菜单用键盘和手柄也能操作。左右手对调、音量、震动、画面晃动、流畅优先都在设置里。

帧率可以选 30、60、90、120、144，或者跟着屏幕走；比屏幕刷新率还高的档位颜色会淡，选了也只能跑到屏幕的上限。打开“显示帧率”，左下角会显示实时 FPS。iPhone 的 Safari 默认把网页锁在 60 帧。

换手机时，设置里的“存档搬家”能把进度带过去。

## 运行

装 [Godot 4.8](https://godotengine.org)，打开 `project.godot`，按 F5。

打网页版（要先装好 Godot 的导出模板，命令行里能用 `godot`，Python 装了 `fonttools`）：

```bash
tools/build_web.sh
```

结果在 `build/site`，整个文件夹放到任何静态网站上就能玩。网页版用的是 `engine/` 里的瘦身引擎，只留了这个游戏用得到的部分，比官方的小四成多。换 Godot 版本，或者用上了 `engine/profile.json` 里关掉的类，要重编一次：

```bash
engine/build.sh
```

发布到 GitHub Pages（线上只认发布过的包，光推代码不会变）：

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
| 角色、场地、配料、行头、花色、三十二关 | `scripts/data.gd` |
| 绝活 | `scripts/ult.gd`（规则）、`scripts/cutin.gd`（特写） |
| 小怪、一波一波怎么来、上菜的客人 | `scripts/horde.gd` |
| 成就、爆法 | `scripts/feats.gd`（名目）、`scripts/wall.gd`（页面）、`scripts/fx.gd`（爆开的样子） |
| 故事 | `scripts/story.gd` |
| 夜市的街景 | `scripts/street.gd` |
| 流水席怎么越来越难 | `scripts/feast.gd` |
| 教学 | `scripts/lesson.gd` |
| 规则和节奏 | `scripts/sim.gd` 开头几行常量 |
| 电脑怎么打 | `scripts/brain.gd` |
| 音效和音乐 | `tools/make_audio.py`（要 `numpy` 和 `ffmpeg`） |
| 图标 | `tools/icon.gd`，直接用游戏里的角色画 |
| 帧率档位 | `scripts/main.gd` 的 `CAPS`、`goal()` 和 `_pace()`：到不了选的那档就自动降清晰度。网页的限帧在 `tools/shell.html` 的 `burstRaf` |
| 画法 | `scripts/ink.gd`。每帧都变的图形都走它，几百个合成一次画完。别在每帧重画的地方用 `draw_circle`、`draw_arc`、`StyleBoxFlat`，网页和手机会卡 |
| 界面和文案 | `scripts/main.gd`、`scripts/pages.gd`、`scripts/hud.gd`，改完跑 `python3 tools/subset.py`，不然新字显示不出来 |

规则和画面是分开的，所以能让电脑自己跟自己打来调平衡：

```bash
godot --headless --path . -s tools/balance.gd -- len 24 .5
```

```bash
godot --headless --fixed-fps 60 --path . -s tools/soak.gd -- street .4 0 8
```

第一条看一局多长、翻盘几次；第二条让一个水平 0.4 的电脑把夜市从头打到尾，报每关试了几次、拿了几颗星。

- `balance.gd` 还能换成 `chars 10 3` 看第 3 个角色的胜率，`adds 40 0 1 2` 看配料值不值，`street 16 7 3 .4` 单看 8-4 这一关的过关率
- `soak.gd` 还能换成 `run .5 2 0` 看流水席能吃到第几桌，`learn` 走一遍教学，`save` 查存档，`feats` 查成就和存档搬家，`spar 5` 看切磋三档电脑的强弱，`nav` 只用键盘逛菜单，`abuse` 专门找茬：连点、中途退出、暂停时转屏
- 改了画面或教学，把 `--fixed-fps 60` 换成 `144` 再跑一遍：高刷屏上画面会在两步规则之间补位，有些毛病只在那时候出现
- `tools/capture.gd` 给任何一页或一关拍照，写法在文件开头

## 字体

站酷快乐体，SIL Open Font License 1.1，许可全文在 `assets/字体许可-OFL.txt`。
