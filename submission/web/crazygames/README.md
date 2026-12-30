# CrazyGames

要传的：`build/portal/` 里的 `burst-bun-<版本号>-crazygames.zip`（先解压，它不收压缩包）、这里的三张封面、`build/trailer/` 里名字带 `-silent` 的两段短片（横的和竖的都要，它不收带声音的）。

## 步骤

1. 在 <https://developer.crazygames.com> 注册开发者账号。
2. 点 **Submit a game**，先过一张清单，见下面“提交前的清单”。
3. 把压缩包解压，进到文件夹里，全选里面的 9 个文件，一起拖进上传的框里。拖文件，别拖文件夹，也别拖压缩包。
4. 照下面的表选好引擎、存档和那几个勾，点 **Preview** 在它的预览页玩一局，手机上也试一下。
5. 在预览页点继续，过了 QA 这一步，才能填 Details：封面、短片、简介。填完提交。它停收新游戏的时候（2026 年 12 月 21 日到 2027 年 1 月 10 日就停着），预览页只有 **Back to my draft**，QA 过不去，Details 也打不开，等它重开。
6. 等邮件。每个游戏都有人亲自玩过再决定，没过会写明哪里不行，改好能再交。连着三次没过，要等 14 天。

过了先进 **Basic Launch**：给一小部分玩家玩，不放广告。至少满 7 天、500 次游玩，最多 21 天。它看这几个数：

| 看什么 | 多少算好 |
|---|---|
| 平均玩多久 | 10 分钟以上 |
| 第二天还来的 | 10% 到 15% |
| 打开网页后真玩上一分钟的 | 80% 以上 |
| 加载 | 10 秒以内 |

数字好才进 **Full Launch**，那时才有广告收入，广告要另外接。试运营头 7 天里，修好大毛病可以从头再来一次，只有一次机会。

新开发者同时只能交一个游戏。

## 提交前的清单

它要六条都打勾才让往下走：

| 它问的 | 现在怎么样 |
|---|---|
| 电脑 Chrome 上 20 秒内打开，没有报错 | 做到了 |
| 手机上试过，能玩 | 做到了 |
| 默认英文 | 做到了，1.4.3 起 |
| 头一分钟就知道要干什么 | 做到了，点一下就开始学打 |
| 除了你，还有别人从头玩到尾 | 要真找人玩过再勾 |
| 不是套模板、不是照抄，代码、画、声音都有权用 | 做到了，用到的字体和引擎许可都附在包里 |

## 填什么

栏目名以网页上看到的为准。

| 栏目 | 填什么 |
|---|---|
| Game name | `Burst Bun` |
| Engine | Godot。拖进去要是说文件不对，改选 HTML5 |
| Does your game save progress? | Yes, using the Data Module from the CrazyGames SDK |
| The game supports mobile devices | 勾上 |
| The game is an online multiplayer game | 不勾 |
| The game supports CrazyGames muting audio through SDK | 勾上 |
| Category | Action |
| Tags | `2 Player`、`Boss`、`Cute`、`Food`、`Shooting`、`Mobile`，没有的就跳过 |
| Orientation | 横屏、竖屏都支持 |
| Devices | 电脑、手机、平板 |
| Landscape cover | `cover-landscape.png` |
| Portrait cover | `cover-portrait.png` |
| Square cover | `cover-square.png` |
| Landscape video | `burst-bun-landscape-silent.mp4` |
| Portrait video | `burst-bun-portrait-silent.mp4` |

问到是不是用 AI 做的，照实说是。

## Description

```
Your ammo is your own dough. Stuff them till they burst.

Every shot you fire is a chunk of your own body. Land it and they get fatter. Fatten them past the limit and they burst.

So every shot is a trade. Fire too much and you're skinny. Eat too much and you're one mouthful from popping, with one second to spit it out.

FEATURES
- Eight dim sum snacks, each with a special move and a shot of their own: some curve, some splash, some bounce, some snowball, some drop from the sky
- Night Market: 40 stages, eight bosses with their own rage moves, and a story with an ending
- Endless Feast: win a table and pick a topping, lose one and they eat it
- Daily Feast: the same feast for everyone, once a day
- Versus: seven modes for two on one screen, or against the CPU
- Dozens of feats, hats to collect, and plenty of ways to burst

Plays on phones and computers, upright or sideways. English and Chinese.
```

## Controls

```
COMPUTER
WASD: move
Mouse: aim. Hold the left button to charge, let go to fire
Space: hold to charge with auto-aim
Right mouse button or E: take the shot back while charging
P: pause

TWO PLAYERS, ONE KEYBOARD
Player 1: WASD, Space, E
Player 2: arrow keys, Enter, Period

PHONE
Left thumb: move
Right thumb: hold to charge, drag to aim, let go to fire
Slide the right thumb to Gulp: take the shot back

GAMEPAD
Left stick: move. Right stick: aim. RT or A: fire. B or LB: take the shot back

TIPS
Take the shot back just as theirs reaches you and you catch it. Let go to send it back bigger.
Bosses fire a golden shot you can't dodge. Catch it and send it back to stun them.
Dough that misses stays on the floor. Eat it.
```

## 它的规矩

封面上除了游戏名不许有字；短片 15 到 20 秒、不超过 50 MB、没有声音，第一帧就是封面；游戏里不许有往外带的链接，也不许自己做全屏按钮。压缩包、封面和短片都是照这些做的。原文：

- [总的要求](https://docs.crazygames.com/requirements/intro/)
- [封面和短片](https://docs.crazygames.com/requirements/game-covers/)
- [试运营看哪几个数](https://docs.crazygames.com/resources/basic-launch-metrics/)
- [玩法和语言](https://docs.crazygames.com/requirements/gameplay/)
- [存档怎么接](https://docs.crazygames.com/sdk/data/)
- [常见问题](https://docs.crazygames.com/faq/)
