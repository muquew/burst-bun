# 上架用的东西

先分网页、视频和 app，再一家平台一个文件夹：

```
submission/
  web/
    itch/          itch.io：封面、截图、要填的字、上传步骤
    crazygames/    CrazyGames：三张封面、要填的字、上传步骤
  video/
    youtube/       YouTube：标题、简介、标签、上传步骤
    zh/            中文短片的封面
  app/
    google-play/   Google Play：图标、横幅、截图、中英文简介、各张表怎么填
```

以后上 TapTap，放进 `app/`。

压缩包和短片太大，不进仓库，要用的时候现做：

| 做什么 | 跑哪条 | 出在哪 |
|---|---|---|
| 两家的压缩包 | `tools/build_web.sh`，再 `python3 tools/portal.py` | `build/portal/` |
| 短片，横竖各两份：带声音的、没声音的 | `tools/trailer.sh` | `build/trailer/` |
| 中文短片，只有横的 | `BUN_LANG=zh tools/trailer.sh 横` | `build/trailer/` |
| 封面、横幅 | `tools/art/store.py` | 直接写回这里 |
| Google Play 的包 | `tools/build_apps.sh play` | `build/android/` |
| Google Play 的截图 | `tools/play_images.sh` | 直接写回这里 |
| itch.io 的截图 | 1 到 4 跟着 `tools/trailer.sh` 出，5、6 跑 `tools/docs_images.sh en` | 直接写回这里 |

CrazyGames 不收压缩包，要先解压，再把里面的文件拖上去。

改了游戏要更新平台上的，先照 `docs/releasing.zh.md` 换版本号、发布。itch.io 会自己跟上，见 `web/itch/README.md` 的“自动传”；CrazyGames 要重打压缩包手动传。
