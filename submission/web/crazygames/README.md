# CrazyGames

要传的：`build/portal/` 里的 `burst-bun-<版本号>-crazygames.zip`、这里的三张封面、`build/trailer/` 里名字带 `-silent` 的两段短片（横的和竖的都要，它不收带声音的）。

## 步骤

1. 在 <https://developer.crazygames.com> 注册开发者账号。
2. 点 **Submit a game**，传压缩包，照下面的表填。
3. 用它的预览页玩一局，手机上也试一下，再提交。
4. 等邮件。每个游戏都有人亲自玩过再决定，没过会写明哪里不行，改好能再交。连着三次没过，要等 14 天。

过了先进 **Basic Launch**：给一小部分玩家玩，不放广告，也不用接它的 SDK。至少满 7 天、500 次游玩，最多 21 天。它看这几个数：

| 看什么 | 多少算好 |
|---|---|
| 平均玩多久 | 10 分钟以上 |
| 第二天还来的 | 10% 到 15% |
| 打开网页后真玩上一分钟的 | 80% 以上 |
| 加载 | 10 秒以内 |

数字好才进 **Full Launch**，那时要接它的 SDK，才有广告收入。试运营头 7 天里，修好大毛病可以从头再来一次，只有一次机会。

新开发者同时只能交一个游戏。

## 填什么

栏目名以网页上看到的为准。

| 栏目 | 填什么 |
|---|---|
| Game name | `Burst Bun` |
| Engine | Godot |
| Category | Action |
| Tags | `2 Player`、`Boss`、`Cute`、`Food`、`Shooting`、`Mobile`，没有的就跳过 |
| Orientation | 横屏、竖屏都支持 |
| Devices | 电脑、手机、平板 |
| SDK | 没接 |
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
- Eight dim sum snacks, each with their own shot and special move
- Night Market: 32 stages, eight bosses with their own rage moves, and a story with an ending
- Endless Feast: win a table and pick a topping, lose one and they eat it
- Daily Feast: the same feast for everyone, once a day
- Versus: six modes for two on one screen, or against the CPU
- 72 feats, 19 hats, and plenty of ways to burst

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
Dough that misses stays on the floor. Eat it.
```

## 它的规矩

封面上除了游戏名不许有字；短片 15 到 20 秒、不超过 50 MB、没有声音，第一帧就是封面；游戏里不许有往外带的链接，也不许自己做全屏按钮。压缩包、封面和短片都是照这些做的。原文：

- [总的要求](https://docs.crazygames.com/requirements/intro/)
- [封面和短片](https://docs.crazygames.com/requirements/game-covers/)
- [试运营看哪几个数](https://docs.crazygames.com/resources/basic-launch-metrics/)
- [常见问题](https://docs.crazygames.com/faq/)
