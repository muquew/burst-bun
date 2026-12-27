# 撑爆（Burst Bun）

![撑爆](docs/images/zh/banner.png)

[English](README.md)

子弹是你身上的肉。喂胖他，撑爆他。

两个点心对打：每一炮都是从自己身上吐出去的肉，打中了，对面就更大，也更难惹。用 [Godot](https://godotengine.org) 做的。

**[点开就玩](https://muquew.github.io/burst-bun/)**：手机电脑都行，中文英文都有。第一次下大约 9 MB 就能开玩，剩下的 4 MB 边玩边下，下完断网也能玩。

| | |
|---|---|
| ![标题](docs/images/zh/title.jpg) | ![绝活](docs/images/zh/ult.jpg) |
| ![群殴](docs/images/zh/wave.jpg) | ![夜市地图](docs/images/zh/market.jpg) |
| ![成就](docs/images/zh/feats.jpg) | ![烟花爆法](docs/images/zh/boom.jpg) |

## 安装

只是想玩的话，什么都不用装，点上面的链接。

想跑源码，要先装 [Godot 4.8](https://godotengine.org/download)（标准版，不是 .NET 版）：

```bash
git clone https://github.com/muquew/burst-bun.git
cd burst-bun
godot --editor --path .
```

打开后按 F5。网页版、Windows 版和安卓版怎么打包，见[开发说明](docs/developing.zh.md)。

## 怎么玩

### 规则

- 开炮吐的是自己的肉：打出去你就瘦，打中他他就胖。
- 胖过头还有一秒能憋住。赶紧吐肉就能活，这时再挨一下就炸。
- 没打中的面团留在地上，谁都能捡回来吃。
- 炮飞到眼前那一下按住，能一口接住。还回去的更快，也更撑人。
- 火候攒满以后，蓄到底再松手，放绝活。八个角色八样。

### 操作

| | 走 | 打（按住蓄力，松手开炮） |
|---|---|---|
| 电脑，一个人 | WASD | 鼠标瞄准，按住左键；或者按空格，自动瞄准 |
| 电脑，两个人 | WASD / 方向键 | 空格 / 回车，自动瞄准 |
| 手机，一个人 | 左拇指 | 右拇指，拖着瞄准，不拖就自动瞄 |
| 手机，两个人 | 一人一根拇指，按住走 | 松手打 |
| 手柄 | 左摇杆 | 右摇杆瞄准，RT 或 A |

菜单用键盘和手柄也能操作。

### 玩法

| 模式 | |
|---|---|
| 夜市 | 八个摊、三十二关，一路打一路收伙伴，有头有尾有故事。八种关：对打、群殴、上菜、抢丸子、压秤、传炮仗、滚锅、掌柜。八个掌柜发起飙来各有一招。全过之后可以加辣再来一遍，另有一个结局 |
| 流水席 | 赢一桌，挑一样配料；输一桌，被对手吃掉一样。每桌玩的都不一样，每五桌来一个掌柜。胆子大可以加注，赢了多挑一样 |
| 今日席 | 每天一套，所有人的角色、对手和手气都一样，吃完能复制战绩找朋友比 |
| 切磋 | 对打、抢丸子、压秤、传炮仗、滚锅、一起扛。两个人用同一块屏幕或同一副键盘，也可以找电脑陪，分易、中、难、狠 |
| 点心谱 | 八个角色的本事、绝活、花色和故事，还有十九样靠战绩解锁的行头 |
| 成就 | 九组七十二个，能领铜板、换行头，攒够数还能换爆开的样子。旁边一页是战绩 |

### 设置

- **语言**：中文、英文。第一次打开跟着系统走。
- **帧率**：跟屏幕走，或者 30、60、90、120、144。超过屏幕上限的档位颜色会淡，选了也只能跑到上限。iPhone 的 Safari 默认把网页锁在 60 帧。
- **画质**：流畅、自动、高清。“自动”照屏幕最清楚的画，显卡画不到你要的帧数才少画一点；“高清”一直画到最清楚。
- **摇杆**（手机）：固定在你摆的地方，手指按哪就在哪，或者跟着手指走。两人面对面时，固定的摇杆在各自跟前。
- **同屏两个人**（在“切磋”里选）：每人一根手指，拖着走、松手打；或者每人两根，左手走、右手打。
- **存档备份**：进度只存在你自己的设备上。可以复制成一串码，或者存成文件，换手机、清了浏览器都能贴回来。清空或换了存档，还能换回上一份。
- **转屏**（手机）：右上角斜着的手机图标。手机锁着方向，也能把画面横过来或竖过来。
- 音乐和音效的音量、震动、画面晃动、左右手对调。

## 文档

- [开发说明](docs/developing.zh.md)：代码怎么分的、想改什么去哪改、怎么打包、怎么测
- [加一种语言](docs/translating.zh.md)
- [更新记录](CHANGELOG.zh.md)
- [待办](TODO.zh.md)：联机、排行榜这些还没做的

## 维护者

[@muquew](https://github.com/muquew)

## 致谢

- 引擎：[Godot](https://godotengine.org)，[MIT 许可](https://godotengine.org/license)。许可全文和它里面各个库的声明在 [`engine/`](engine/GODOT_LICENSE.txt)。
- 字体：[站酷快乐体](https://github.com/googlefonts/zcool-kuaile)（中文）和 [Lilita One](https://fonts.google.com/specimen/Lilita+One)（英文），都是 SIL Open Font License 1.1，许可全文在 [`assets/fonts/`](assets/fonts/)。
- 画面全由 [`tools/art/`](tools/art/) 里的脚本和游戏自己的代码画出来，音乐和音效全由 [`tools/make_audio.py`](tools/make_audio.py) 生成。

## 参与

有问题、有毛病、有主意，都欢迎到 [issues](https://github.com/muquew/burst-bun/issues) 里说。想提交代码，请先看 [CONTRIBUTING.zh.md](CONTRIBUTING.zh.md)。

## 许可证

UNLICENSED © [muquew](https://github.com/muquew)。保留所有权利，全文见 [LICENSE](LICENSE)。欢迎玩、分享视频、看代码；没有书面同意，请不要复制、修改、发布或出售其中任何部分。引擎和字体各有自己的许可，见[致谢](#致谢)。
