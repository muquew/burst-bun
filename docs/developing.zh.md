# 开发说明

[English](developing.md)

## 目录

```
main.tscn            入口，只挂着 scripts/main.gd
lang/text.txt        游戏里所有的字，一行一条
scripts/
  main.gd            流程：标题、地图、对局、结算，页面怎么切换
  rules/             规则和数值，不碰画面，能在命令行里成千上万局地跑
  stage/             对局时看到的一切
  pages/             菜单、夜市街景、故事、教学
  base/              存档、声音、语言、操作
shaders/             团子、地面和小图形的着色器
assets/              字体、图标、音效、音乐，art/ 里是涂鸦图
tools/               打包、发布、截图、查词条和文档、生成素材
tests/               自动测试和调平衡
server/              联机的牵线，放在 Cloudflare 上
submission/          上架用的封面、截图、要填的字和步骤，一家平台一个文件夹
engine/              瘦身过的网页版引擎，重编它的脚本，Godot 的许可
```

`rules/` 里的 `Sim` 是整局的规则，一秒走 120 步。`stage/` 里的 `Stage` 每帧推它往前走，再照着它的状态画。规则从不反过来问画面，所以电脑能自己跟自己打，也能不画面地测。

## 想改什么，去哪改

| 想改 | 去哪 |
|---|---|
| 文案 | `lang/text.txt`。改完跑 `python3 tools/check_text.py` |
| 加一种语言 | 见 [translating.zh.md](translating.zh.md) |
| 角色、场地、配料、行头、花色、四十关 | `scripts/rules/data.gd`，名字和说明在 `lang/text.txt` |
| 规则和节奏 | `scripts/rules/sim.gd` 开头几行常量 |
| 八种炮：怎么飞、打中怎么样、画面 | `scripts/rules/shots.gd`、`scripts/stage/shots_art.gd`，图在 `tools/art/shots.py`。改了飞法，`where()`、`eta()`、`trace()` 也得对上，电脑和瞄准线靠它们算 |
| 绝活 | `scripts/rules/ult.gd`（规则）、`scripts/stage/cutin.gd`（特写） |
| 小怪、一波一波怎么来、上菜的客人 | `scripts/rules/horde.gd` |
| 压秤、传炮仗、滚锅：规则、画面 | `scripts/rules/games.gd`、`scripts/stage/games_art.gd` |
| 打来回：规则、画面 | `scripts/rules/rally.gd`、`scripts/stage/games_art.gd` |
| 掌柜的金炮和发飙的八招：规则、画面 | `scripts/rules/fury.gd`、`scripts/stage/fury_art.gd` |
| 电脑怎么打 | `scripts/rules/brain.gd` |
| 流水席一轮怎么排、怎么越来越难、加注 | `scripts/rules/feast.gd` |
| 成就 | `scripts/rules/feats.gd`（名目）、`scripts/pages/wall.gd`（页面） |
| 换场的圈：哪些地方有、多快 | `scripts/main.gd` 的 `later()`、`_change()`、`_lid()`。只有进出夜市、对局、故事、教学才放；菜单之间只让背景慢慢变暗，页签直接换 |
| 收藏顶上的四个页签 | `scripts/pages/pages.gd` 的 `tabs()`。点心谱和行头也在这个文件里 |
| 爆开的样子 | `scripts/stage/fx.gd` |
| 故事 | `scripts/pages/story.gd`（谁说、发生什么），台词在 `lang/text.txt` 的 `story.` |
| 夜市的街景 | `scripts/pages/street.gd` |
| 作者页、二维码、署名 | `scripts/pages/about.gd` |
| 对外的网址 | `scripts/rules/data.gd` 的 `SITE`。换了要重新生成二维码，做法写在 `about.gd` 开头 |
| 教学 | `scripts/pages/lesson.gd`。每一步按电脑、手机、手柄各有一套说法和按键图 |
| “怎么玩”那一页，炮弹的规则 | `scripts/pages/keys.gd`，哪种设备有哪几行在 `ROWS`。改了炮弹的规矩，“规则”那张和 `tests/play.gd` 的 `rules` 一起改 |
| 绝杀定格、集中线、顿一下 | `scripts/stage/stage.gd` 的 `_kill`、`_pop`、`_comic` |
| 老秘技和“后厨” | `scripts/pages/secret.gd`。开着开关玩的是存档的草稿，见 `save.gd` 的 `trick()` |
| 联机的牵线：两台设备怎么碰头、直连 | `server/`。`rooms.js` 是规矩，`worker.js` 放在 Cloudflare 上，`page/` 是连接测试页。怎么部署写在 `server/README.md`。测试页的图和字体由 `tools/link_art.sh` 从游戏里导出 |
| 联机的房间页 | `scripts/pages/room.gd`，二维码是 `scripts/pages/qr.gd` 当场画的 |
| 联机时两边说什么：谁在、用谁、什么时候开打、多久没动静算走了 | `scripts/base/net.gd`，和浏览器打交道的是 `tools/shell.html` 最后那段 `burstNet` |
| 联机的一局怎么走成一样 | `scripts/rules/pair.gd`。两边只互相递操作，每一拍等齐了再算；自己的操作晚几拍生效，晚多少照延迟定 |
| 切磋页 | `scripts/pages/versus.gd` |
| 音效和音乐 | `tools/make_audio.py`（要 `numpy` 和 `ffmpeg`） |
| 画面里的图：摊子、台面、小怪、行头、配料、图标 | `tools/art/` 里的脚本，见下面“怎么改图” |
| 应用图标、分享图、README 最上面那张图 | `tools/art/cover.py`，各个平台要的大小和留边都从这里出 |
| 按钮和面板的框 | `scripts/base/doodle.gd` |
| README 里的截图，itch.io 的截图 | `tools/docs_images.sh`，两种语言一起重拍 |
| 帧率档位 | `scripts/main.gd` 的 `CAPS`、`cap_to()` 和 `pace_to()`。网页的限帧在 `tools/shell.html` 的 `burstRaf` |
| 画质档位 | `scripts/main.gd` 的 `apply_pic()` 和 `_sharp()`。网页画多少像素在 `tools/shell.html` 的 `burstPic`，“自动”什么时候少画在同一处的 `gauge` |
| 摇杆的三种方式 | `scripts/base/controls.gd` 的 `FIXED`、`HERE`、`FOLLOW`，摆位置的页面是 `scripts/pages/pages.gd` 的 `place()`。死区、满速要推多远，是 `controls.gd` 开头那几个数 |
| 转屏 | `scripts/main.gd` 的 `_turn()` 和 `apply_turn()`。网页在 `tools/shell.html` 的 `burstTurn` |

## 几条规矩

- **代码照各语言通行的写法。** GDScript 照 Godot 的[官方写法](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html)：`gdformat` 负责排版，`gdlint` 查命名、顺序和行长，两个都在 `gdtoolkit` 里。Python 用 `ruff`，命令行脚本用 `shfmt`，JavaScript 和 HTML 用 `prettier`。
- **给玩家看的字不写在代码里。** 写进 `lang/text.txt`，代码里用 `Lang.t("键")` 取。例外只有三处，都记在 `tools/check_text.py` 里。其中 `hash(day + "撑爆")` 是今日席的随机种子，翻译了各人就不是同一席了。
- **每帧都变的图形走 `scripts/stage/ink.gd`。** 它把几百个小图形合成一次画完。在每帧重画的地方用 `draw_circle`、`draw_arc` 或 `StyleBoxFlat`，网页和手机上会卡。
- **不变的图画好了再贴。** 用 `scripts/base/bits.gd` 的 `Bits.put(节点, 名字, 位置, 倍数)`，同一张图连着贴只算画一次。图里不写字，字要跟着语言换；只有标题的两个大字例外，中英文各画了一份。
- **高帧率时小动静隔帧画。** 每秒八十帧以上，表情、体重条、围观的人分两拨轮着重画，见 `stage.gd` 的 `_split`。要跟手的东西（走位、炮弹）别放进去。
- **帧率和画质分开管。** 选帧率只限每秒画几次，不许动清晰度；清晰度只听画质那一项：“流畅”和“高清”是定死的，“自动”在显卡画不到要的帧数时少画些像素，少画了也不管用就换回来，见 `tools/shell.html` 的 `gauge`。对打时掉到 45 帧以下，只提醒一次，见 `main.gd` 的 `_watch`，不背着玩家改设置。自动做的只有一样：菜单一直跑不动时，背后的街景少画几次。
- **没有显卡也要能玩。** 这种电脑上每个像素都是处理器算的，所以能不叠就不叠：透明度是零的整屏方块也要钱。菜单后面的街景先画成一张半大的图，一秒只换几次，见 `street.gd` 的 `_shoot`；网页认出没有显卡，会让“流畅”和“自动”少画些像素，见 `tools/shell.html` 的 `burstSoft`。
- **手指的远近按真实大小算。** `scripts/base/controls.gd` 里的数都是手指的单位，约六分之一毫米，乘上 `unit` 才是画面里的长度。直接写画面里的长度，换块屏幕手感就变了。
- **画面可能是斜着贴的。** iPhone 的浏览器不让网页锁方向，转屏是把画布转了九十度，手指的位置再换算回来。网页里要用屏幕大小，问 `burstBox()`，别直接拿 `innerWidth`。
- **不动的东西别每帧重画。** 躺稳的面团、体重条的底板、名字，都是变了才画一次，见 `stage.gd` 的 `_settle` 和 `hud.gd` 的 `_redo`。
- **舞台外面要改位置，先调 `stage._back()`。** 高刷屏上，画面会在两步规则之间补位。
- **网页版的游戏包分两份下。** 头一份够开门、学打、打第一摊；其余的在背后接着下，先台面和摊子、后曲子，名单在 `tools/split_pack.py`。右上角的圈（`main.gd` 的 `_ring`）报的是台面和摊子下到几成。用到第二份里的图之前先问 `Bits.has(名字)`，要开打就走 `main.gd` 的 `_match()`，没到它会先等着。新加的大图或音乐，第一摊用不着就写进那份名单。
- **音效导入时选 Quite OK Audio。** 网页自己解码，见 `tools/shell.html` 的 `qoa`。全是噪音的那种（撑爆那一声）压了会糊，单独选不压缩。
- **瘦身引擎里没有的类不能用。** 关掉了哪些见 `engine/profile.json`。用了的话编辑器里正常，网页版会报“找不到这个类”。

## 怎么改图

画面里的图都是 `tools/art/` 里的脚本画的，线会抖、颜色像马克笔涂的。画法在 `doodle.py`，改一处，全部跟着变。要先装三样东西：

```bash
pip install skia-python numpy Pillow
```

| 脚本 | 画什么 | 写到哪 |
|---|---|---|
| `stalls.py` | 八个摊子 | `stall0` 到 `stall7` |
| `street.py` | 远处的房子、石板路、月亮 | `roof_far`、`roof_near`、`pave`、`moon` |
| `tables.py` | 八张台面、桌布、转盘、传送带 | `top*`、`cloth*`、`disc`、`belt` |
| `bits.py` | 碗碟、围观的点心、灯笼、木桩、绝活的火 | `bits` |
| `things.py` | 小怪、行头、配料、图标 | `things` |
| `fury.py` | 掌柜发飙冒出来的：章鱼腿、糯米坨、榴莲刺、长寿面 | `fury` |
| `shots.py` | 八种炮：飞着的、拖着的、炸开的 | `shots` |
| `logo.py` | 标题的大字 | `logo` |
| `arenas.py` | 切磋页里九张场地小图，从 `tools/capture.gd` 的 `tops` 截图裁出来 | `arenas` |
| `cover.py` | 应用图标、分享图 | `assets/icon`、`docs/images` |
| `store.py` | itch.io 和 CrazyGames 的封面 | `submission/web` |

在 `tools/art/` 里跑，比如改了小怪：

```bash
python3 things.py ../../assets/art
```

每样东西在图上的位置会自动记进 `scripts/base/bits_map.gd`，别手改。`stalls.py`、`bits.py`、`things.py`、`fury.py`、`shots.py`、`logo.py` 都要改这份记录，一个跑完再跑下一个。新添一张图，要照旁边的样子配一个写着 `importer="keep"` 的 `.import` 文件，不然打出来的包里没有它。

## 打包

网页版。要先装好 Godot 的导出模板，命令行里能用 `godot`，Python 装了 `fonttools` 和 `Pillow`：

```bash
tools/build_web.sh
```

结果在 `build/site`，整个文件夹放到任何静态网站上就能玩。

发布到网上。网页成品推到 `gh-pages` 分支，Cloudflare Pages（[bun.muquew.com](https://bun.muquew.com/)，对外用这个）和 GitHub Pages 各自更新。线上只认发布过的包，光推代码不会变。每次发布前先换版本号：改 `project.godot` 里的 `config/version` 和 `config/date`，更新记录里开一节同样的，再重新打包。作者页显示的就是这两样。itch.io 上的那份接着自动更新，由 `tools/publish_itch.sh` 推到 `itch` 分支，`.github/workflows/itch.yml` 往上传：

```bash
tools/publish_web.sh
```

Windows 和安卓版。安卓要在 Godot 的编辑器设置里填好 Android SDK 和 Java 的位置，还要有自己的签名钥匙，要设的变量写在脚本开头。版本号也从 `project.godot` 取，不用另改：

```bash
tools/build_apps.sh
```

itch.io 和 CrazyGames 的压缩包。先跑上面的 `tools/build_web.sh`，再跑这条，出在 `build/portal`。游戏是同一个，只是去掉往外带的链接，大文件先压好，附上许可全文；CrazyGames 那份还没有全屏按钮，它不许；存档、静音走它的 SDK（`tools/crazy.js`），一打开是英文。怎么上架见 `submission/README.md`：

```bash
python3 tools/portal.py
```

上架和宣传用的短片，横竖各两份，出在 `build/trailer`。镜头由 `tools/film.gd` 摆好再录，`tools/trailer.py` 照曲子的拍子剪，音效按录像时记下的位置放回去。要 `ffmpeg`，还要 `numpy` 和 `Pillow`；没有显卡的四核电脑约十分钟：

```bash
tools/trailer.sh
```

重编瘦身引擎。它比官方的多四处改动：`engine/direct.patch` 让画面直接画到屏幕上，网页版换回官方引擎，画面会是倒的；`engine/members.patch` 让脚本读写变量时少查表；`engine/start.patch` 让开机时少编一批用不着的着色器；`engine/letters.patch` 让新冒出来的字攒到一起传给显卡。换 Godot 版本，或者要用 `engine/profile.json` 里关掉的类时才需要。四核电脑编译约五分钟，第一次还要下载源码和编译工具：

```bash
engine/build.sh
```

## 测试

先把查格式的工具装好，装一次就行。没装的话，测试会跳过格式检查，并且告诉你跳过了：

```bash
pip install "gdtoolkit==4.*" ruff shfmt-py
```

把所有代码排好版：

```bash
tools/format.sh
```

一次跑完格式检查、词条检查、文档检查和各种场景，四核电脑大约一分钟：

```bash
tests/run.sh
```

在真浏览器里把手机、电脑、两种语言的流程走一遍，也把两家平台的压缩包嵌在别的网页里试一遍，四核电脑大约五分钟，要先装好 [Playwright](https://playwright.dev)：

```bash
tests/web/run.sh
```

单独跑一个场景：

```bash
godot --headless --fixed-fps 60 --path . -s tests/play.gd -- street .4 0 8
```

这一条让一个水平 0.4 的电脑把夜市从头打到尾，报每关试了几次、拿了几颗星。能换成别的场景，写法在 `tests/play.gd` 开头。前面加 `BUN_LANG=en` 就用英文跑。改了画面或教学，把 `60` 换成 `144` 再跑一遍，有些毛病只在高刷屏上出现。

调平衡：

```bash
godot --headless --path . -s tests/balance.gd -- len 24 .5
```

这一条看一局多长、翻盘几次。角色、配料、摊和关都从 0 数：`chars 10 3` 看章鱼烧的胜率，`adds 40 0 1 2` 看头三样配料值不值，`street 16 7 3 .4` 单看 8-4 这一关的过关率。

给每一页菜单拍照。别的场景见 `tools/capture.gd`，图片存进一个已经建好的文件夹：

```bash
xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 --path . -s tools/capture.gd -- menus /tmp 1600x900
```
