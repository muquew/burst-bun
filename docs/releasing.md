# Releasing

[中文](releasing.zh.md)

From a commit to a game people can open.

| Where | How it updates |
|---|---|
| [bun.muquew.com](https://bun.muquew.com/) | Cloudflare Pages follows the `gh-pages` branch. This is the address to share |
| [muquew.github.io/burst-bun](https://muquew.github.io/burst-bun/) | GitHub Pages follows the same branch |
| [itch.io](https://muquew.itch.io/burst-bun) | `.github/workflows/itch.yml` follows the `itch` branch |
| CrazyGames | By hand, see `submission/web/crazygames/README.md` |
| [link.muquew.com](https://link.muquew.com) | Cloudflare builds it from `server/` on `main` |

Pushing code changes nothing for players. Only a published build does, except for the matchmaker in `server/`, which goes live as soon as it reaches `main`.

## A new version

1. Raise `config/version` and set `config/date` in `project.godot`. That is the only place the version lives; the About page and every build read it from there.
2. Give it a section with the same number and date in both changelogs.
3. Run the [tests](developing.md#testing).
4. Build the website into `build/site`. It needs Godot's export templates, `godot` on the command line, and Python with `fonttools` and `Pillow`:

   ```bash
   tools/build_web.sh
   ```

5. Publish it to the websites and itch.io:

   ```bash
   tools/publish_web.sh
   ```

For a few minutes afterwards Cloudflare may still hand out some old files. Two people playing online need the same version, so both should reload.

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
