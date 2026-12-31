# Google Play

要传的：`build/android/burst-bun.aab`、这里的 `icon.png`，还有 `en/`、`zh/` 里的横幅和截图。

后台的栏目名以网页上看到的为准。

## 一共几步

1. 建应用。
2. 照“填表”和“商店页”，把“完成游戏设置”里的每一项填完。
3. 在“封闭式测试”里传 AAB，拉至少 12 个人，连续测满 14 天。中途退出的不算，退了再进要从头数，所以多拉几个。
4. 申请正式版，谷歌通过以后发布。

个人开发者账号（2023 年 11 月 13 日以后注册的）才有第 3 步的要求，见[谷歌的说明](https://support.google.com/googleplay/android-developer/answer/14151465?hl=zh-Hans)。“内部测试”不算数，只用来自己先装一遍。

## 建应用

| 栏目 | 填什么 |
|---|---|
| 应用名称 | `Burst Bun` |
| 软件包名称 | `com.muquew.burstbun`，和 `export_presets.cfg` 里的 `package/unique_name` 一字不差。传过一次包就再也改不了 |
| 默认语言 | 英语（美国） |
| 应用或游戏 | 游戏 |
| 免费或付费 | 免费 |

## 填表

| 栏目 | 填什么 |
|---|---|
| 隐私权政策 | `https://bun.muquew.com/privacy.html` |
| 应用访问权限 | 所有功能都能直接用，没有要登录的 |
| 广告 | 不含广告 |
| 广告 ID | 不使用 |
| 内容分级 | 见下面 |
| 目标受众群体 | 勾 13-15、16-17、18 岁及以上，不勾 13 岁以下。问会不会无意中吸引儿童，答“会”，页面上会标一句“不是专为儿童设计” |
| 数据安全 | 问有没有收集或分享用户数据，答“否” |
| 政府应用、新闻、健康、金融 | 都不是，都没有 |
| 交易者身份 | 现在免费、没广告、没内购，选“不适用于此应用”；加广告或内购之前改成“适用”。[交易者的地址和电话会公开](https://revera.legal/news-and-analytical-materials/google-play-will-make-developers-addresses/) |
| 服务条款网址 | 选填，空着 |
| 应用类别 | 游戏，动作 |
| 联系方式 | 邮箱必填，会公开。网站填 `https://bun.muquew.com` |

不勾 13 岁以下，是因为勾了就要守[儿童应用那一套规矩](https://support.google.com/googleplay/android-developer/answer/9893335?hl=zh-Hans)，审得也更严。

“数据安全”答“否”，是因为安卓版没有联网的权限，什么都传不出去。以后加了广告、统计或联机，这张表、隐私政策（`tools/privacy.html`）都要跟着改。

内容分级的类别选“游戏”，只有这一项要答“是”：

| 问题 | 怎么答 |
|---|---|
| 暴力 | 有。卡通的点心互相喷面团，胖过头会撑爆；没有血，没有真人，没有真武器 |
| 暴力往下追问的 | 只勾“对人类以外的任何事物的暴力”；场景“虚构”；问画风那句翻译坏了，答“是”（儿童画风）；反应“不真实”；怎么呈现只勾“经常通过远景进行描绘”，血腥程度“无”；和人相似答“是”，点心会说话有表情；动物、吓人的声音角色都“否” |
| 恐怖、性、粗口、毒品烟酒 | 没有 |
| 赌博，包括模拟的 | 没有。“加注”是换个更难的对手，不押东西 |
| 玩家之间聊天、分享内容或位置 | 没有 |
| 花钱买东西 | 没有 |

## 商店页

先填英文，再在“管理翻译”里加简体中文（zh-CN）。

| 栏目 | 英文 | 中文 |
|---|---|---|
| 应用名称 | `Burst Bun` | `撑爆` |
| 简短说明 | `Your ammo is your own dough. Stuff them till they burst!` | `子弹是你身上的肉。喂胖他，撑爆他！` |
| 图标 | `icon.png` | 同一张 |
| 置顶大图 | `en/feature.png` | `zh/feature.png` |
| 视频 | YouTube 上横版短片的链接，没有可以空着 | 同一个 |
| 手机截图 | `en/screenshots/` 里六张 | `zh/screenshots/` 里六张 |
| 7 英寸、10 英寸平板截图 | 传同样六张 | 同左 |

完整说明，英文：

```
Every shot you fire is a chunk of your own body. Land it and they get fatter. Fatten them past the limit and they burst!

So every shot is a trade. Fire too much and you're skinny. Eat too much and you're one mouthful from popping, with one second to spit it out.

FEATURES
• Eight dim sum snacks, each with a special move and a shot of their own: some curve, some splash, some bounce, some snowball, some drop from the sky
• Night Market: 40 stages, eight bosses with their own rage moves, and a story with an ending
• Endless Feast: win a table and pick a topping, lose one and they eat it
• Daily Feast: the same feast for everyone, once a day
• Versus: seven modes for two on one screen, or against the CPU
• Dozens of feats, hats to collect, and plenty of ways to burst

Free, with no ads and no purchases. Plays offline, upright or sideways, by touch or with a gamepad. English and Chinese.
```

完整说明，中文：

```
每一炮都是从自己身上揪下来的一块肉。打中了，他就胖一圈；胖过头，砰，撑爆！

所以每一炮都要掂量：打多了，自己瘦成一小团；吃多了，再来一口就炸，只剩一秒把它吐出来。

有什么玩的
• 八种点心，各有绝活，炮弹也不一样：有的会拐弯，有的会溅汤，有的弹墙，有的越滚越大，有的从天上掉下来
• 夜市：四十关，八位各有发飙绝招的掌柜，还有一个有结局的故事
• 流水席：赢一桌挑一样配料，输一桌被他吃掉一样
• 每日一席：每天一次，人人同一桌
• 切磋：七种玩法，两个人同屏打，也能跟电脑打
• 几十个成就，一柜子行头，花样百出的爆法

免费，没有广告，没有内购。不联网也能玩，横屏竖屏都行，能用触屏，也能用手柄。中文、英文都有。
```

安卓版现在没有好友联机，简介里别写。

## 做包和图

| 做什么 | 跑哪条 |
|---|---|
| AAB | `tools/build_apps.sh play`，签名的变量见脚本开头 |
| 图标和横幅 | `tools/art/store.py` |
| 截图 | `tools/play_images.sh` |

每次传新包，版本号都要比上一次大，照 `project.godot` 里的自动算。

签名分两把钥匙：给玩家手机用的那把由谷歌保管（建应用时勾的“Play 应用签名”）；我们手里的只用来证明包是我们传的，别放进仓库。丢了能在后台申请换一把。
