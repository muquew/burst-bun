# 开发指南

[English](developing.md)

怎么把源码跑起来，想改什么去哪改，改完怎么知道没弄坏。代码背后的想法，先看[它是怎么转起来的](architecture.zh.md)。

## 跑起来

要装 [Godot 4.8](https://godotengine.org/download)，标准版，不是 .NET 版：

```bash
git clone https://github.com/muquew/burst-bun.git
cd burst-bun
godot --editor --path .
```

打开后按 F5。

## 目录

```
main.tscn            入口，只挂着 scripts/main.gd
lang/text.txt        游戏里所有的字，一行一条
scripts/
  main.gd            流程：标题、地图、对局、结算，页面怎么切换
  rules/             规则和数值，不碰画面
  stage/             对局时看到的一切
  pages/             菜单、夜市街景、故事、教学
  base/              存档、声音、语言、操作、联网
shaders/             点心、地面和小图形的着色器
assets/              字体、图标、音效、音乐，图在 art/ 里
tools/               打包、发布、截图、各种检查、画图和做声音
tests/               自动测试和调平衡
server/              联机的牵线，放在 Cloudflare 上
submission/          上架用的封面、截图、要填的字和步骤
engine/              瘦过身的网页版引擎，重编它的脚本，Godot 的许可
```

## 想改什么，去哪改

### 文案和数值

| 想改 | 去哪 |
|---|---|
| 文案 | `lang/text.txt`，改完跑 `python3 tools/check_text.py` |
| 加一种语言 | [加一种语言](translating.zh.md) |
| 角色、场地、配料、行头、花色、四十关 | `scripts/rules/data.gd`，名字和说明在 `lang/text.txt` |
| 规则和节奏 | `scripts/rules/sim.gd` 开头那几行常量 |
| 成就 | `scripts/rules/feats.gd`（名目）、`scripts/pages/wall.gd`（页面） |
| 对外的网址 | `scripts/rules/data.gd` 的 `SITE`。二维码要重新生成，做法写在 `scripts/pages/about.gd` 开头 |

### 对局

| 想改 | 去哪 |
|---|---|
| 八种炮 | `scripts/rules/shots.gd`（怎么飞、打中怎么样）、`scripts/stage/shots_art.gd`（画面）。改了飞法，`where()`、`eta()`、`trace()` 也得对上，电脑和瞄准线靠它们算 |
| 绝活 | `scripts/rules/ult.gd`（规则）、`scripts/stage/cutin.gd`（特写） |
| 小怪、一波一波怎么来、上菜的客人 | `scripts/rules/horde.gd` |
| 压秤、传炮仗、滚锅 | `scripts/rules/games.gd`、`scripts/stage/games_art.gd` |
| 打来回 | `scripts/rules/rally.gd`、`scripts/stage/games_art.gd` |
| 掌柜的金炮和发飙的八招 | `scripts/rules/fury.gd`、`scripts/stage/fury_art.gd` |
| 电脑怎么打 | `scripts/rules/brain.gd` |
| 流水席怎么排、怎么越来越难、加注 | `scripts/rules/feast.gd` |
| 爆开的样子 | `scripts/stage/fx.gd` |
| 绝杀那一下的定格 | `scripts/stage/stage.gd` 的 `_kill`、`_pop`、`_comic` |

### 页面

| 想改 | 去哪 |
|---|---|
| 收藏：四个页签、点心谱、行头 | `scripts/pages/pages.gd` |
| 切磋 | `scripts/pages/versus.gd` |
| 联机的房间 | `scripts/pages/room.gd`，二维码由 `scripts/pages/qr.gd` 当场画 |
| 教学 | `scripts/pages/lesson.gd`。每一步按电脑、手机、手柄各有一套说法和按键图 |
| 怎么玩 | `scripts/pages/keys.gd`，哪种设备有哪几行在 `ROWS`。改了炮弹的规矩，“规则”那张和 `tests/play.gd` 的 `rules` 一起改 |
| 故事 | `scripts/pages/story.gd`（谁说、发生什么），台词在 `lang/text.txt` 的 `story.` |
| 夜市的街景 | `scripts/pages/street.gd` |
| 作者页 | `scripts/pages/about.gd` |
| 老秘技和它后面的“后厨” | `scripts/pages/secret.gd`。开着开关玩的是存档的草稿，见 `save.gd` 的 `trick()` |
| 换场 | `scripts/main.gd` 的 `later()`、`_change()`、`_lid()`。只有进出夜市、对局、故事、教学才盖盖子；菜单之间只慢慢变暗，页签直接换 |

### 联机

| 想改 | 去哪 |
|---|---|
| 一局怎么走成一样 | `scripts/rules/pair.gd` |
| 谁在、谁准备好了、多久没动静算走了 | `scripts/base/net.gd`，和浏览器打交道的是 `tools/shell.html` 最后那段 `burstNet` |
| 两台设备怎么碰头，还有连接测试页 | `server/`，见那里的[说明](../server/README.zh.md) |

### 屏幕和操作

| 想改 | 去哪 |
|---|---|
| 帧率 | `scripts/main.gd` 的 `CAPS`、`cap_to()`、`pace_to()`，网页在 `tools/shell.html` 的 `burstRaf` |
| 画质 | `scripts/main.gd` 的 `apply_pic()`、`_sharp()`。网页画多少像素在 `tools/shell.html` 的 `burstPic`，“自动”什么时候少画在旁边的 `gauge` |
| 转屏 | `scripts/main.gd` 的 `_turn()`、`apply_turn()`，网页在 `tools/shell.html` 的 `burstTurn` |
| 摇杆 | `scripts/base/controls.gd` 的 `FIXED`、`HERE`、`FOLLOW`，死区、推多远算满速是文件开头那几个数 |
| 按钮和面板的框 | `scripts/base/doodle.gd` |

图、音乐和短片见[画和声音](art.zh.md)，打包和上架见[打包和发布](releasing.zh.md)。

## 几条规矩

**写法**

- 每种语言照各自通行的写法：GDScript 用 `gdformat` 和 `gdlint`，Python 用 `ruff`，命令行脚本用 `shfmt`，JavaScript 和 HTML 用 `prettier`。
- 给玩家看的字不写在代码里。写进 `lang/text.txt`，用 `Lang.t("键")` 取。例外只有三处，记在 `tools/check_text.py` 里。其中 `hash(day + "撑爆")` 是今日席的随机种子，翻译了，大家就不是同一席了。

**看得见**

- 要紧的提示、倒计时、光圈，都要有墨边或者自己的底色。桌布有白的、有米的、有红的，光靠颜色总有一张上看不见。黄底的牌子（`UI.note`）留给要紧的话，木头色的写平常的。
- 变了就得有动静。分数、命、绝活、新的一步，变的那一下要蹦、要响、要炸一圈，悄悄换个数字没人发现。
- 醒目不等于热闹。一件事只喊一遍：别处已经在动的，这里就安静地亮着。一直挂在屏幕上的东西不闪、不跳，只在变的那一下动。
- 要紧的事放在眼睛盯着的地方：自己的角色旁边。屏幕边上那份是留着回头看的。
- 对局里的提示从 `main.gd` 的 `_hint()` 走。它会排队，看够了时间才算教过，头两场各说一回；直接改 `hud.hint` 会把别人顶掉。

**画**

- 每帧都变的图形走 `scripts/stage/ink.gd`。在每帧重画的地方用 `draw_circle`、`draw_arc` 或 `StyleBoxFlat`，网页和手机上会卡。
- 不变的图画好了再贴，用 `Bits.put(节点, 名字, 位置, 倍数)`，同一张大图上的连着贴，只算画一次。图里不写字，只有标题的两个大字例外。
- 没变的别重画。躺稳的面团、体重条、名字，都是变了才画，见 `stage.gd` 的 `_settle` 和 `hud.gd` 的 `_redo`。
- 每秒八十帧以上，小动静可以隔帧画，见 `stage.gd` 的 `_split`。要跟手的东西别放进去。
- 舞台外面要挪东西，先调 `stage._back()`。高刷屏上，画面停在两步规则中间。

**屏幕**

- 帧率和画质分开管。选帧率不许动清晰度，什么都不许背着玩家改设置。
- 没有显卡也要能跑。那种电脑上每个像素都要钱，全透明的整屏方块也算。
- 手指的远近按真实大小算。`scripts/base/controls.gd` 里的数，一格约六分之一毫米，乘上 `unit` 才是画面里的长度。
- 画面可能是转过来的。网页里要用屏幕大小，问 `burstBox()`，别拿 `innerWidth`。

**键盘和手柄**

- 菜单页的按钮自动能用 Tab、方向键和手柄走到，不用登记。顺序照位置算，像看书一样；一伙的按钮（比如选角色的几格）记同一个 `lane`，会先走完这一伙。
- 每页用 `root.set_meta("main", 按钮)` 说好一进来停在哪，别停在“返回”上。
- 页签记 `tab`，LB、RB 和 PageUp、PageDown 就认得。能就地调的用 `UI.pick`、`UI.steps`，左右键直接管用。
- 加了新页，写进 `tools/capture.gd` 的 `order`，它把每页的顺序标上号拍下来；再写进 `tests/play.gd` 的 `nav`，它查有没有走不到、走重的。

**网页版**

- 用到第二份里的图，先问 `Bits.has(名字)`；要开打就走 `main.gd` 的 `_match()`，没下到它会先等着。新加的大图或曲子，第一摊用不着的，写进 `tools/split_pack.py` 的名单。
- 更新时玩家只下变了的文件，见 `tools/split_pack.py`、`tools/pages_site.py` 和 `tools/sw.js`。改了这三个，`tests/web/run.sh update` 单独跑一遍。
- 音效导入时选 Quite OK Audio。全是噪音的那种，比如撑爆那一声，压了会糊，单独选不压缩。
- `engine/profile.json` 里关掉的类，编辑器里用着正常，网页版会报“找不到这个类”。

## 测试

先装好查格式的工具，装一次就行。没装的话，测试会跳过这一项，并且告诉你跳过了：

```bash
pip install "gdtoolkit==4.*" ruff shfmt-py
```

把所有代码排好版：

```bash
tools/format.sh
```

一次跑完格式、词条、文档的检查和各种场景，四核电脑大约一分钟：

```bash
tests/run.sh
```

在真浏览器里走一遍，手机和电脑的大小、两种语言都走，也把两家平台的包嵌在别的网页里试。要先装 [Playwright](https://playwright.dev)，大约十分钟：

```bash
tests/web/run.sh
```

写测试时，结果可以写死，起点不能写死：别认定是中文、是 60 帧。等多久用 `secs()` 按秒说，别数帧。换个帧率、中英文对调再跑一遍，写死的就露馅了：

```bash
FPS=144 SWAP=1 tests/run.sh
```

这几套不用自己记着跑：每次推到 `main`，GitHub 都会从头跑一遍（`.github/workflows/tests.yml`），没过会标红、发邮件。浏览器里没过的那几条会自动再单独跑一遍，两遍都不过才算没过。

单独跑一个场景。这一条让一个水平 0.4 的电脑把夜市从头打到尾，报每关试了几次、拿了几颗星。别的场景写在 `tests/play.gd` 开头。前面加 `BUN_LANG=en` 就用英文跑；改了画面或教学，把 `60` 换成 `144` 再跑一遍，有些毛病只在高刷屏上出现：

```bash
godot --headless --fixed-fps 60 --path . -s tests/play.gd -- street .4 0 8
```

看平不平衡。这一条报一局多长、领先的换了几回。点心、配料、摊和关都从 0 数：`chars 10 3` 看章鱼烧的胜率，`street 16 7 3 .4` 看 8-4 这一关的过关率：

```bash
godot --headless --path . -s tests/balance.gd -- len 24 .5
```

给每一页菜单拍照，存进一个已经建好的文件夹。别的场景见 `tools/capture.gd`：

```bash
xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 --path . -s tools/capture.gd -- menus /tmp 1600x900
```
