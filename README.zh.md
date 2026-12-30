<p align="center">
  <a href="https://bun.muquew.com/"><img src="docs/images/zh/banner.webp" width="100%" alt="撑爆：八个点心围着一只快要撑爆的包子"></a>
</p>

<h3 align="center">子弹是你身上的肉。喂胖他，撑爆他。</h3>

<p align="center">
  点心对打，手机电脑点开就能玩。<br>
  免费，不用装，不用注册。
</p>

<p align="center">
  <a href="https://bun.muquew.com/"><img src="docs/images/zh/play.png" height="56" alt="点开就玩"></a>&nbsp;&nbsp;
  <a href="https://muquew.itch.io/burst-bun"><img src="docs/images/zh/itch.png" height="56" alt="itch.io"></a>
</p>

<p align="center"><a href="README.md">English</a> · 简体中文</p>

<p align="center">
  <img src="docs/images/zh/demo.webp" width="100%" alt="开炮、喂胖、撑爆、接炮、连爆">
</p>

## 每一炮，都是身上掉下来的肉

打出去，你就瘦。打中了，他就胖。胖过了头，他只剩一秒，吐不出来就爆。

- **瘦了跑得快。** 可一直打，肉就打光了。
- **胖了火力猛。** 你喂他的每一口，也都是他的弹药。
- **打空也不浪费。** 面团掉在地上，谁捡到归谁。
- **喂来的能还回去。** 炮飞到眼前那一下按住，一口接住，还给他的更快、更撑。

## 八个点心，八种炮

<p align="center">
  <img src="docs/images/zh/shots/tuanzi.webp" width="170" alt="白团子：又快又直">
  <img src="docs/images/zh/shots/tangyuan.webp" width="170" alt="汤圆：拐着弯绕过木桩">
  <img src="docs/images/zh/shots/baozi.webp" width="170" alt="肉包：溅你一身汤">
  <img src="docs/images/zh/shots/takoyaki.webp" width="170" alt="章鱼烧：一炮三颗"><br>
  <img src="docs/images/zh/shots/qingtuan.webp" width="170" alt="青团：弹一次墙，亮一次">
  <img src="docs/images/zh/shots/maqiu.webp" width="170" alt="麻球：一碰就崩芝麻">
  <img src="docs/images/zh/shots/liulian.webp" width="170" alt="榴莲酥：越滚越大">
  <img src="docs/images/zh/shots/shoutao.webp" width="170" alt="大寿桃：从天上砸下来">
</p>

每个点心还各有一手绝活。

## 找张桌子坐下

<p align="center">
  <img src="docs/images/zh/market.webp" width="380" alt="夜市：八个摊、四十关，每摊一个掌柜，有头有尾一个故事">
  <img src="docs/images/zh/feast.webp" width="380" alt="流水席：赢一桌，挑一样配料；输一桌，被他吃掉一样">
  <img src="docs/images/zh/versus.webp" width="380" alt="切磋：七种玩法，两个人挤一块屏幕">
  <img src="docs/images/zh/online.webp" width="380" alt="联机：开个房，把链接发给朋友">
</p>

每摊一个掌柜，发起飙来各有一招，故事有头有尾。今日席天天换，人人同一席。朋友不在就找电脑练，最狠的那档一点都不让你。联机时，手机打电脑也行。

## 怎么操作

| | 走 | 按住蓄力，松手开炮 | 收炮 |
|---|---|---|---|
| 电脑 | WASD | 鼠标左键；或者按空格，自动瞄准 | 右键或 E |
| 手机 | 左拇指 | 右拇指 | 滑到“收” |
| 手柄 | 左摇杆 | RT 或 A | B 或 LB |

剩下的，一进游戏就会教你。两个人用一副键盘、设置、存档、联机，都在[玩家手册](docs/manual.zh.md)里。

## 怎么做出来的

- **图、声音、曲子，全是代码。** 画面由[脚本](tools/art/)画，音乐和音效由[另一个脚本](tools/make_audio.py)奏。从外面拿来的只有引擎和两种字体。
- **下大约 9 MB 就能开打。** [瘦过身的引擎](engine/)只比 [Godot](https://godotengine.org) 官方那份的一半大一点，后面几摊的东西，在你打第一摊的时候接着下。
- **联机不用游戏服务器。** 两台设备直接连着，各算各的，算出来一模一样，路上只递按键。
- **规则不靠画面也能跑。** 所以能让电脑自己跟自己打上几千局，把八个点心的强弱拉平。

来龙去脉见[它是怎么转起来的](docs/architecture.zh.md)。

## 文档

| 玩的人看 | 好奇的人看 | 想动手的人看 |
|---|---|---|
| [玩家手册](docs/manual.zh.md) | [它是怎么转起来的](docs/architecture.zh.md) | [参与说明](docs/CONTRIBUTING.zh.md) |
| [更新记录](CHANGELOG.zh.md) | [画和声音](docs/art.zh.md) | [开发指南](docs/developing.zh.md) |
| [接下来做什么](docs/roadmap.zh.md) | [打包和发布](docs/releasing.zh.md) | [加一种语言](docs/translating.zh.md) |

有毛病、有主意，[开个 issue](https://github.com/muquew/burst-bun/issues) 说一声。

## 致谢

[@muquew](https://github.com/muquew) 用 [Godot](https://godotengine.org) 做的（[MIT 许可](engine/GODOT_LICENSE.txt)，里面各个库的[声明](engine/GODOT_COPYRIGHT.txt)也在）。字体是[站酷快乐体](https://github.com/googlefonts/zcool-kuaile)和 [Lilita One](https://fonts.google.com/specimen/Lilita+One)，都是 [SIL 开放字体许可](assets/fonts/)。

## 许可证

© 2026 [muquew](https://github.com/muquew)，保留所有权利，这不是开源许可证。欢迎玩、直播、分享视频、看代码；没有书面同意，请不要复制、修改、发布或出售其中任何部分。细则见 [LICENSE](LICENSE)。
