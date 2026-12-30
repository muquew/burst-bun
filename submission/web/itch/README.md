# itch.io

要传的：`build/portal/` 里的 `burst-bun-<版本号>-itch.zip`、这里的 `cover.png` 和 `screenshots/`。

## 步骤

1. 在 <https://itch.io/register> 注册，勾上“I'm interested in distributing content on itch.io”。
2. 右上角头像旁的箭头，点 **Upload new project**。
3. 照下面的表填，把压缩包和图传上去，点 **Save & view page**。这时是草稿，只有自己看得到。
4. 在草稿页点 **Run game** 玩一局，手机上也打开试一下。
5. 没问题，回编辑页把 **Visibility & access** 改成 **Public**，再存一次。

## 自动传

发布新版时（`tools/publish_web.sh`），包会跟着自动传上来，不用再手动换。只管游戏包和版本号；简介、截图、封面、标签 itch.io 不让程序改，还得在网页上改。

第一次要手动接上，做一回就行：

1. 登录 itch.io，打开 [API keys](https://itch.io/user/settings/api-keys)，点 **Generate new API key**，再点 **View** 复制。这把密钥能动整个账号，别发给任何人。
2. 打开仓库的 [Actions secrets](https://github.com/muquew/burst-bun/settings/secrets/actions/new)，Name 填 `BUTLER_API_KEY`，Secret 贴密钥，点 **Add secret**。
3. 跑一次 `tools/publish_itch.sh`。
4. 回 itch.io 的编辑页，Uploads 里会多出一份叫 `html5` 的。给它勾上 **This file will be played in the browser**，把原来手动传的那份删掉，存。

密钥漏出去了，去第 1 步那一页把它撤掉，换一把新的重存。

自动传不了的时候照旧手动换：在 Uploads 里删掉旧的，传 `build/portal/` 里的压缩包，再勾一次 **This file will be played in the browser**，存。

## 收录

刚公开的页面不会马上被搜到，itch.io 要先收录，快的几小时，慢的几周。这段时间用链接直接发给别人就能玩。

## 填什么

栏目名以网页上看到的为准。没写的不用管。

| 栏目 | 填什么 |
|---|---|
| Title | `Burst Bun` |
| Project URL | `burst-bun` |
| Short description or tagline | `Your ammo is your own dough. Stuff them till they burst.` |
| Classification | Games |
| Kind of project | **HTML** |
| Release status | Released |
| Pricing | No payments |
| Uploads | 传压缩包，传完勾上 **This file will be played in the browser** |
| Embed options | Embed in page，Manually set size，宽 `960`，高 `540` |
| Frame options | 只勾 **Mobile friendly**，方向选 Default。别勾 Fullscreen button，游戏里自己有 |
| Description | 下面“简介”和“操作”两段 |
| Genre | Action |
| Tags | `2d, casual, cute, fighting, food, hand-drawn, local-multiplayer, multiplayer, touch-friendly, versus` |
| AI generation disclosure | **Yes**，图、声音、文字、代码四样都勾 |
| Cover image | `cover.png` |
| Gameplay video or trailer | 只收 YouTube 或 Vimeo 的链接：先把带声音的横版短片传上去，再把链接贴过来。没有可以空着 |
| Screenshots | `screenshots/` 里的六张，按名字前面的数字排 |
| Community | Comments |

AI 那一栏要照实选。选了会带一个“AI Generated”的标签，有的人会把这类游戏筛掉；瞒着不说，被发现了更麻烦。

## 简介

```
Every shot you fire is a chunk of your own body. Land it and they get fatter. Fatten them past the limit and they burst.

So every shot is a trade. Fire too much and you're skinny. Eat too much and you're one mouthful from popping, with one second to spit it out.

FEATURES
- Eight dim sum snacks, each with a special move and a shot of their own: some curve, some splash, some bounce, some snowball, some drop from the sky
- Night Market: 40 stages, eight bosses with their own rage moves, and a story with an ending
- Endless Feast: win a table and pick a topping, lose one and they eat it
- Daily Feast: the same feast for everyone, once a day
- Versus: seven modes for two on one screen, online with a friend, or against the CPU
- Dozens of feats, hats to collect, and plenty of ways to burst

Plays on phones and computers, upright or sideways. English and Chinese.
```

## 操作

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
