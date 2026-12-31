# Releasing

[中文](releasing.zh.md)

From a commit to a game people can open.

| Where | How it updates |
|---|---|
| [bun.muquew.com](https://bun.muquew.com/) | Cloudflare Pages follows the `gh-pages` branch. This is the address to share |
| [muquew.github.io/burst-bun](https://muquew.github.io/burst-bun/) | GitHub Pages follows the same branch |
| [itch.io](https://muquew.itch.io/burst-bun) | `.github/workflows/itch.yml` follows the `itch` branch |
| CrazyGames | By hand, see `submission/web/crazygames/README.md` |
| Google Play (in preparation) | By hand, see `submission/app/google-play/README.md` |
| [link.muquew.com](https://link.muquew.com) | Cloudflare builds it from `server/` on `main` |

Pushing code changes nothing for players. Only a published build does, except for the matchmaker in `server/`, which goes live as soon as it reaches `main`.

## A new version

1. Raise `config/version` and set `config/date` in `project.godot`. That is the only place the version lives; the About page and every build read it from there.
2. Give it a section with the same number and date in both changelogs.
3. If the rules or controls changed, check that the player's manual and both front pages still hold. If the look changed, check the pictures on the front page and retake them if they are out of date:

   ```bash
   tools/docs_images.sh
   tools/docs_loops.sh
   ```

4. Push to `main` and wait for [Tests](https://github.com/muquew/burst-bun/actions/workflows/tests.yml) on GitHub to turn green. It runs every [test](developing.md#testing), in a quarter of an hour or so.
5. Build the website into `build/site`. It needs Godot's export templates, `godot` on the command line, and Python with `fonttools` and `Pillow`:

   ```bash
   tools/build_web.sh
   ```

6. Publish it to the websites and itch.io:

   ```bash
   tools/publish_web.sh
   ```

Publishing also puts a copy of the finished build in the `builds` branch, which keeps the last five versions for going back to.

For a few minutes afterwards Cloudflare may still hand out some old files. Two people playing online need the same version, so both should reload.

## Going back to an older version

If a release turns out badly broken, go back first and fix it after. It takes a few clicks on the web, with nothing to install:

1. Open [Roll back](https://github.com/muquew/burst-bun/actions/workflows/rollback.yml) and press **Run workflow** on the right.
2. Type the version to go back to, such as `1.7.3`. Leave it empty for the one before the live version.
3. Press the green **Run workflow**.

A few minutes later both sites and itch.io are on that version. Players get it the next time they open the game, and saves are untouched. The run checks the sites itself and writes the result on its page.

Release the fix under a higher version number. A used number can't be used again; `tools/publish_web.sh` refuses it. CrazyGames needs the old zip uploaded by hand. The matchmaker in `server/` isn't covered: revert that commit and push to `main`.

## Store builds

The zips for itch.io and CrazyGames land in `build/portal`. Run `tools/build_web.sh` first. The game is the same, minus the links that lead away from the page. The CrazyGames one also drops the full-screen button and online play, starts in English, and leaves saves and muting to their SDK (`tools/crazy.js`):

```bash
python3 tools/portal.py
```

Covers, screenshots, texts and steps for each store are in `submission/`.

## Windows and Android

For Android, set the paths of the Android SDK and Java in Godot's editor settings and have your own signing key; the variables to set are listed at the top of the script. These builds work but haven't been released:

```bash
tools/build_apps.sh
```

Google Play only takes an AAB, which needs a build template next to the export templates: `android_source.zip` from [Godot's export templates](https://godotengine.org/download). The bundle lands in `build/android/`. For the store steps and what goes in each form, see `submission/app/google-play/README.md`:

```bash
tools/build_apps.sh play
```

## Privacy policy

It lives at [bun.muquew.com/privacy.html](https://bun.muquew.com/privacy.html), comes from `tools/privacy.html` and goes out with the site. Before adding ads, analytics or online play on Android, update it first, then the Data safety form in the store.

## The trimmed engine

`engine/web_release.zip` is Godot's web engine without the parts this game doesn't use. Rebuild it only when moving to another Godot version, or when the game needs a class that `engine/profile.json` switches off. It takes about five minutes on four cores, plus the first download of the source and compiler:

```bash
engine/build.sh
```

It carries four patches:

| Patch | What it does |
|---|---|
| `engine/direct.patch` | Draws straight to the screen. With the stock engine the picture would come out upside down |
| `engine/members.patch` | Scripts look up variables with fewer steps |
| `engine/start.patch` | Skips a batch of unused shaders at startup |
| `engine/letters.patch` | Sends new letters to the graphics chip together instead of one at a time |
