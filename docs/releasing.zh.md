# 打包和发布

[English](releasing.md)

从一次提交，到别人点开就能玩。

| 哪里 | 怎么更新 |
|---|---|
| [bun.muquew.com](https://bun.muquew.com/) | Cloudflare Pages 跟着 `gh-pages` 分支走。对外就用这个 |
| [muquew.github.io/burst-bun](https://muquew.github.io/burst-bun/) | GitHub Pages 跟着同一个分支 |
| [itch.io](https://muquew.itch.io/burst-bun) | `.github/workflows/itch.yml` 跟着 `itch` 分支 |
| CrazyGames | 手动，见 `submission/web/crazygames/README.md` |
| Google Play（准备中） | 手动，见 `submission/app/google-play/README.md` |
| [link.muquew.com](https://link.muquew.com) | Cloudflare 从 `main` 的 `server/` 部署 |

光推代码，玩的人看不到变化，只有发布过的包才算数。例外是 `server/` 里的牵线，一到 `main` 就上线。

## 出一个新版

1. 改 `project.godot` 里的 `config/version` 和 `config/date`。版本号只有这一处，作者页和所有的包都从这里取。
2. 两份更新记录里各开一节，版本号和日期一样。
3. 改过玩法或操作，看看玩家手册和两份首页还对不对。改过画面，看看首页的图旧没旧，旧了就重拍：

   ```bash
   tools/docs_images.sh
   tools/docs_loops.sh
   ```

4. 推到 `main`，等 GitHub 上的 [Tests](https://github.com/muquew/burst-bun/actions/workflows/tests.yml) 变绿。它跑的就是全部[测试](developing.zh.md#测试)，十几分钟。
5. 打网页版，出在 `build/site`。要装好 Godot 的导出模板，命令行里能用 `godot`，Python 装了 `fonttools` 和 `Pillow`：

   ```bash
   tools/build_web.sh
   ```

6. 发布到网站和 itch.io：

   ```bash
   tools/publish_web.sh
   ```

发布时，打好的包会另存一份进 `builds` 分支，只留最近五版，退回旧版时用。

发布后几分钟里，Cloudflare 可能还会发出几个旧文件。联机要两边版本一样，所以两边都刷新一下。

## 退回旧版

新版出了大毛病，先退回去，再慢慢修。网页上点几下就行，不用装任何东西：

1. 打开[退回旧版](https://github.com/muquew/burst-bun/actions/workflows/rollback.yml)，点右边的 **Run workflow**。
2. 填要退到的版本号，比如 `1.7.3`。空着就是线上的前一版。
3. 点绿色的 **Run workflow**。

几分钟后，两个网站和 itch.io 都是那一版了，玩家下次打开就会换过去，存档不动。它自己会去网站上核对，结果写在那次运行的页面上。

修好以后发一个更大的版本号。发过的号不能再用，`tools/publish_web.sh` 会拦住。CrazyGames 要自己传旧包。`server/` 里的牵线不归它管，要退就把那次提交撤回来，推到 `main`。

## 平台版

itch.io 和 CrazyGames 的压缩包，出在 `build/portal`，先跑 `tools/build_web.sh`。游戏是同一个，去掉了往外带的链接。CrazyGames 那份还没有全屏按钮和联机，一打开是英文，存档和静音交给它的 SDK（`tools/crazy.js`）：

```bash
python3 tools/portal.py
```

每家要的封面、截图、文字和步骤，都在 `submission/` 里。

## Windows 和安卓

安卓要在 Godot 的编辑器设置里填好 Android SDK 和 Java 的位置，还要有自己的签名钥匙，要设的变量写在脚本开头。这两种包打得出来，但还没发布过：

```bash
tools/build_apps.sh
```

Google Play 只收 AAB，要多一套构建模板，放在导出模板的文件夹里：[Godot 的导出模板](https://godotengine.org/download)里的 `android_source.zip`。包出在 `build/android/`，上架步骤和每张表怎么填，见 `submission/app/google-play/README.md`：

```bash
tools/build_apps.sh play
```

## 隐私政策

网址是 [bun.muquew.com/privacy.html](https://bun.muquew.com/privacy.html)，内容在 `tools/privacy.html`，跟着网站一起发布。加了广告、统计，或者安卓版能联网了，要先改它，再改商店里的“数据安全”。

## 瘦身引擎

`engine/web_release.zip` 是去掉了用不着的部分的 Godot 网页引擎。换 Godot 版本，或者要用 `engine/profile.json` 里关掉的类时，才需要重编。四核电脑约五分钟，第一次还要下载源码和编译工具：

```bash
engine/build.sh
```

它带着四处改动：

| 改动 | 做什么 |
|---|---|
| `engine/direct.patch` | 直接画到屏幕上。换回官方引擎，画面会是倒的 |
| `engine/members.patch` | 脚本读写变量时少查表 |
| `engine/start.patch` | 开机时少编一批用不着的着色器 |
| `engine/letters.patch` | 新冒出来的字攒到一起传给显卡，不再一个一个传 |
