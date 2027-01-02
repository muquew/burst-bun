# 画和声音

[English](art.md)

游戏里没有一样是用画图软件画的、拿话筒录的。每张图、每首曲子、每声音效都是脚本做出来的，所以整个画风在一处就能改。

## 图

`tools/art/` 里的脚本画的是抖抖的粗墨线，底下涂着马克笔。笔都在 `doodle.py` 里，改一处，全部跟着变。要先装三样东西：

```bash
pip install skia-python numpy Pillow
```

| 脚本 | 画什么 | 写到哪 |
|---|---|---|
| `stalls.py` | 八个摊子 | `stall0` 到 `stall7` |
| `street.py` | 远处的房子、石板路、月亮 | `roof_far`、`roof_near`、`pave`、`moon` |
| `tables.py` | 八张台面、桌布、转盘、传送带 | `top*`、`cloth*`、`disc`、`belt` |
| `bits.py` | 碗碟、围观的点心、灯笼、木桩、火苗 | `bits` |
| `things.py` | 小怪、行头、配料、图标 | `things` |
| `fury.py` | 掌柜发飙时扔出来的 | `fury` |
| `shots.py` | 八种炮：飞着的、拖着的、炸开的 | `shots` |
| `logo.py` | 标题的大字 | `logo` |
| `arenas.py` | 切磋页的场地小图，从 `tools/capture.gd` 的 `tops` 截图裁出来 | `arenas` |
| `cover.py` | 应用图标 | `assets/icon` |
| `store.py` | 上架用的封面、横幅 | `submission` |
| `readme.py` | 首页的横幅和按钮，发链接时的预览图 | `docs/images` |

在 `tools/art/` 里跑，比如改了小怪：

```bash
python3 things.py ../../assets/art
```

每样东西在大图上的位置会自动记进 `scripts/base/bits_map.gd`，别手改。好几个脚本都要改这份记录，一个跑完再跑下一个。新添一张大图，要照旁边的样子配一个写着 `importer="keep"` 的 `.import` 文件，不然打出来的包里没有它。

点心本身不是图，是 `scripts/stage/blob_view.gd` 和着色器当场画的，所以能压扁、能胀大、能爆开。

## 音乐和音效

`tools/make_audio.py` 从零算出每首曲子、每声音效。要 `numpy` 和 `ffmpeg`：

```bash
python3 tools/make_audio.py
```

## 首页和上架用的图

首页那四张玩法图，两种语言一起重拍，再加 itch.io 的两张截图：

```bash
tools/docs_images.sh
```

首页那些会动的图，没有显卡的四核电脑约八分钟：

```bash
tools/docs_loops.sh
```

宣传短片，横的竖的、有声音的没声音的，约十分钟，出在 `build/trailer`：

```bash
tools/trailer.sh
```

前面加 `BUN_LANG=zh`、后面加 `横`，出的是中文版。镜头由 `tools/film.gd` 摆好再录，`tools/trailer.py` 照曲子的拍子剪，音效按录像时记下的位置放回去。
