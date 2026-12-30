# Developer notes

[简体中文](developing.zh.md)

## Layout

```
main.tscn            entry point; it only holds scripts/main.gd
lang/text.txt        every word in the game, one entry per line
scripts/
  main.gd            the flow: title, map, fights, results, switching pages
  rules/             rules and numbers; no drawing, so thousands of rounds can run on the command line
  stage/             everything you see during a fight
  pages/             menus, the night market street, story, tutorial
  base/              saves, sound, languages, controls
shaders/             shaders for the snacks, the floor and small shapes
assets/              fonts, icons, sound effects, music; art/ holds the doodle pictures
tools/               building, publishing, screenshots, text and docs checks, asset generators
tests/               automated tests and balancing
server/              introduces two devices for online play; runs on Cloudflare
submission/          covers, screenshots, texts and steps for the stores, one folder each
engine/              the slimmed-down web engine, the script that builds it, Godot's license
```

`Sim` in `rules/` holds the rules of a whole match and runs 120 steps a second. `Stage` in `stage/` pushes it forward every frame, then draws what it finds. The rules never ask the screen anything, so the computer can play itself and tests need no window.

Comments in the code are in Chinese.

## Where to change things

| To change | Look in |
|---|---|
| Words | `lang/text.txt`, then run `python3 tools/check_text.py` |
| Add a language | See [translating.md](translating.md) |
| Snacks, arenas, toppings, hats, flavors, the 40 stages | `scripts/rules/data.gd`; names and descriptions are in `lang/text.txt` |
| Rules and pacing | The constants at the top of `scripts/rules/sim.gd` |
| The eight kinds of shot: flight, impact, pictures | `scripts/rules/shots.gd`, `scripts/stage/shots_art.gd`; the drawings come from `tools/art/shots.py`. If you change how one flies, keep `where()`, `eta()` and `trace()` in step: the CPU and the aiming line rely on them |
| Specials | `scripts/rules/ult.gd` (rules), `scripts/stage/cutin.gd` (close-up) |
| Small foes, their waves, and the guests in Serving | `scripts/rules/horde.gd` |
| Heavyweight, Firecracker, Hot Pot: rules and pictures | `scripts/rules/games.gd`, `scripts/stage/games_art.gd` |
| Rally: rules and pictures | `scripts/rules/rally.gd`, `scripts/stage/games_art.gd` |
| Golden shots and the eight boss rage moves: rules and pictures | `scripts/rules/fury.gd`, `scripts/stage/fury_art.gd` |
| How the CPU plays | `scripts/rules/brain.gd` |
| How a round of Endless Feast is laid out, how it gets harder, raising | `scripts/rules/feast.gd` |
| Feats | `scripts/rules/feats.gd` (list), `scripts/pages/wall.gd` (page) |
| The closing circle between scenes: where it plays and how fast | `later()`, `_change()` and `_lid()` in `scripts/main.gd`. It only plays on the way in and out of the Night Market, matches, stories and the tutorial. Between menus the background just dims, and tabs switch at once |
| The four tabs at the top of Collection | `tabs()` in `scripts/pages/pages.gd`, which also holds the Snack Book and Hats |
| What a burst looks like | `scripts/stage/fx.gd` |
| Story | `scripts/pages/story.gd` (who speaks, what happens); the lines are under `story.` in `lang/text.txt` |
| The night market street | `scripts/pages/street.gd` |
| The About page, its QR code and the credits | `scripts/pages/about.gd` |
| The public address | `SITE` in `scripts/rules/data.gd`. After changing it, make a new QR code as described at the top of `about.gd` |
| Tutorial | `scripts/pages/lesson.gd`. Every step has its own words and button pictures for computers, phones and gamepads |
| The How to Play page and the rules for shots | `scripts/pages/keys.gd`; `ROWS` lists the lines for each device. If you change how shots work, change its Rules tab and `rules` in `tests/play.gd` too |
| The freeze on the finishing blow, speed lines, hit stops | `_kill`, `_pop` and `_comic` in `scripts/stage/stage.gd` |
| The secret code and the Back Kitchen | `scripts/pages/secret.gd`. While a switch is on, play happens on a draft of the save; see `trick()` in `save.gd` |
| Matchmaking for online play: how two devices meet and connect | `server/`. `rooms.js` holds the rules, `worker.js` runs on Cloudflare and `page/` is a connection test page. `server/README.md` (in Chinese) says how to deploy it. The test page gets its pictures and fonts from the game through `tools/link_art.sh` |
| Online room page | `scripts/pages/room.gd`; the QR code is drawn on the spot by `scripts/pages/qr.gd` |
| What the two sides tell each other online: who is there, who they play, when to start, how long a silence means they left | `scripts/base/net.gd`; the browser half is `burstNet`, the last part of `tools/shell.html` |
| How an online match stays the same on both sides | `scripts/rules/pair.gd`. Only inputs are sent, and each beat waits for both. Your own inputs take effect a few beats late; how many depends on the ping |
| Versus page | `scripts/pages/versus.gd` |
| Sound effects and music | `tools/make_audio.py` (needs `numpy` and `ffmpeg`) |
| Pictures in the game: stalls, tables, mobs, hats, ingredients, icons | The scripts in `tools/art/`, see "Changing a picture" below |
| App icon, share image and the banner of the README | `tools/art/cover.py`, which makes every size and margin the platforms ask for |
| The frames of buttons and panels | `scripts/base/doodle.gd` |
| Screenshots in the README and on itch.io | `tools/docs_images.sh`, which retakes them in both languages |
| FPS choices | `CAPS`, `cap_to()` and `pace_to()` in `scripts/main.gd`. The web limiter is `burstRaf` in `tools/shell.html` |
| Quality choices | `apply_pic()` and `_sharp()` in `scripts/main.gd`. How many pixels the web version draws is `burstPic` in `tools/shell.html`; when Auto eases off is `gauge` in the same file |
| The three joystick styles | `FIXED`, `HERE` and `FOLLOW` in `scripts/base/controls.gd`; the page for placing the stick is `place()` in `scripts/pages/pages.gd`. The dead zone and the push for full speed are the numbers at the top of `controls.gd` |
| Rotating the picture | `_turn()` and `apply_turn()` in `scripts/main.gd`; on the web, `burstTurn` in `tools/shell.html` |

## House rules

- **Code follows each language's usual style.** GDScript follows Godot's [style guide](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html). `gdformat` lays it out and `gdlint` checks names, order and line length; both come with `gdtoolkit`. Python uses `ruff`, shell scripts use `shfmt`, JavaScript and HTML use `prettier`.
- **No player-facing words in code.** Put them in `lang/text.txt` and fetch them with `Lang.t("key")`. There are only three exceptions, listed in `tools/check_text.py`. One of them, `hash(day + "撑爆")`, is the seed of the Daily Feast: translate it and players no longer share the same feast.
- **Shapes that change every frame go through `scripts/stage/ink.gd`.** It draws hundreds of small shapes in one batch. Using `draw_circle`, `draw_arc` or `StyleBoxFlat` in something redrawn every frame makes the web and phones stutter.
- **Things that keep their look are pictures.** Place them with `Bits.put(node, name, position, scale)` from `scripts/base/bits.gd`; several in a row from the same sheet cost one draw. Pictures carry no words, since words change with the language. The two big words of the title are the only exception and exist in both languages.
- **At high frame rates small motions are drawn every other frame.** Above 80 FPS, faces, weight bars and the crowd take turns being redrawn; see `_split` in `stage.gd`. Keep anything that must follow the hand, such as movement and shots, out of it.
- **FPS and quality are separate.** The FPS choice only limits how often a frame is drawn and must never touch sharpness; sharpness follows the Quality setting alone. Low and High are fixed. Auto draws fewer pixels when the graphics chip can't reach the FPS asked for, and goes back if that doesn't help; see `gauge` in `tools/shell.html`. If a fight drops below 45 FPS the game suggests a lower quality once (`_watch` in `main.gd`) and leaves the setting alone. The one thing it does by itself: when menus stay slow, the street behind them is redrawn less often.
- **It must run without a graphics chip.** On such computers the processor works out every pixel, so don't stack layers for nothing: even a full-screen rectangle at zero opacity costs time. The street behind the menus is first drawn into a half-size picture that changes a few times a second, see `_shoot` in `street.gd`; the web page notices a missing graphics chip and draws fewer pixels on Low and Auto, see `burstSoft` in `tools/shell.html`.
- **Touch distances are in real finger size.** The numbers in `scripts/base/controls.gd` are finger units of about a sixth of a millimetre; multiplied by `unit` they become lengths in the picture. Write picture lengths directly and the feel changes with every screen.
- **The picture may be drawn sideways.** Safari on iPhone doesn't let a page lock the orientation, so rotating turns the canvas by 90 degrees and maps the fingers back. When web code needs the screen size, ask `burstBox()` instead of `innerWidth`.
- **Don't redraw what stands still.** Dough at rest, the plates behind the weight bars and the names are drawn once, when they change; see `_settle` in `stage.gd` and `_redo` in `hud.gd`.
- **Call `stage._back()` before moving things from outside the stage.** On fast screens the picture is placed in between two rule steps.
- **The web version downloads its pack in two parts.** The first is enough to open the game, learn it and play the first stall; the rest follows in the background, tables and stalls first and music after, as listed in `tools/split_pack.py`. The ring in the top right corner (`_ring` in `main.gd`) shows how far the tables and stalls have come. Ask `Bits.has(name)` before using a picture from the second part, and start fights through `_match()` in `main.gd`, which waits until the part is there. Add new big pictures or music to that list unless the first stall needs them.
- **Import sounds as Quite OK Audio.** The web page decodes them itself, see `qoa` in `tools/shell.html`. Pure noise, such as the sound of a burst, turns muddy when compressed; import that one uncompressed.
- **Don't use classes the slim engine lacks.** `engine/profile.json` lists what is switched off. Such a class works in the editor but not in the web version.

## Changing a picture

Every picture in the game is drawn by a script in `tools/art/`, with wobbly lines and marker colours. The strokes themselves are in `doodle.py`; change them there and everything follows. Install three packages first:

```bash
pip install skia-python numpy Pillow
```

| Script | Draws | Writes |
|---|---|---|
| `stalls.py` | The eight stalls | `stall0` to `stall7` |
| `street.py` | Distant houses, paving, the moon | `roof_far`, `roof_near`, `pave`, `moon` |
| `tables.py` | The eight tables, their cloths, the turntable, the belt | `top*`, `cloth*`, `disc`, `belt` |
| `bits.py` | Dishes, the crowd, lanterns, posts, the flames of a ready special | `bits` |
| `things.py` | Mobs, hats, ingredients, icons | `things` |
| `fury.py` | What the raging bosses bring: tentacles, sticky rice, durian spikes, noodles | `fury` |
| `shots.py` | The eight kinds of shot: in flight, trailing, bursting | `shots` |
| `logo.py` | The big words of the title | `logo` |
| `arenas.py` | The nine small table pictures on the Versus page, cropped from the `tops` shots of `tools/capture.gd` | `arenas` |
| `cover.py` | App icon, share image | `assets/icon`, `docs/images` |
| `store.py` | Covers for itch.io and CrazyGames | `submission/web` |

Run them inside `tools/art/`. After changing a mob, for example:

```bash
python3 things.py ../../assets/art
```

Where each thing sits on its sheet is written to `scripts/base/bits_map.gd` for you; don't edit that by hand. `stalls.py`, `bits.py`, `things.py`, `fury.py`, `shots.py` and `logo.py` all update that record, so run them one after another. A new sheet needs an `.import` file next to it saying `importer="keep"`, like its neighbours, or it will be missing from the build.

## Building

Web version. You need Godot's export templates, the `godot` command, and Python with `fonttools` and `Pillow`:

```bash
tools/build_web.sh
```

The result is in `build/site`; put that folder on any static host.

Publishing. The finished site goes to the `gh-pages` branch, and Cloudflare Pages ([bun.muquew.com](https://bun.muquew.com/), the address to give out) and GitHub Pages each update from it. The live site only shows what was published; pushing code alone does not change it. Give every release its own version first: change `config/version` and `config/date` in `project.godot`, add the same heading to the changelog, then build again. The About page shows both. The copy on itch.io follows by itself: `tools/publish_itch.sh` pushes it to the `itch` branch and `.github/workflows/itch.yml` uploads it:

```bash
tools/publish_web.sh
```

Windows and Android versions. Android needs the paths of the Android SDK and Java in Godot's editor settings, and your own signing key; the variables to set are at the top of the script. The version comes from `project.godot` too, so there is nothing else to change:

```bash
tools/build_apps.sh
```

The zips for itch.io and CrazyGames. Run `tools/build_web.sh` first, then this; they land in `build/portal`. It is the same game without the links that lead away from the site, with the big files already compressed and the full licences inside. The CrazyGames one has no full-screen button either, because the site forbids them; it saves and mutes through their SDK (`tools/crazy.js`) and opens in English. How to submit is in `submission/README.md` (in Chinese):

```bash
python3 tools/portal.py
```

The trailers for the stores, upright and sideways, two of each, in `build/trailer`. `tools/film.gd` stages and films the shots; `tools/trailer.py` cuts them on the beat of the music and puts every sound back where it was heard during filming. It needs `ffmpeg`, `numpy` and `Pillow`, and takes about ten minutes on four cores without a graphics card:

```bash
tools/trailer.sh
```

Rebuilding the slim engine. It carries four changes of ours: `engine/direct.patch` draws straight to the screen, and with the official engine the web version is upside down; `engine/members.patch` saves lookups when scripts read and write variables; `engine/start.patch` skips a batch of unneeded shaders at start; `engine/letters.patch` sends new letters to the graphics chip in one go. Rebuilding is only needed for a new Godot version, or to use a class that `engine/profile.json` switches off. Compiling takes about five minutes on four cores, and the first run also downloads the source and the compiler:

```bash
engine/build.sh
```

## Testing

Install the style tools once. Without them the tests skip the style check and say so:

```bash
pip install "gdtoolkit==4.*" ruff shfmt-py
```

Format everything:

```bash
tools/format.sh
```

The style check, the text check, the docs check and all scenes in one go, about a minute on four cores:

```bash
tests/run.sh
```

A walk through the phone and computer flows in a real browser, in both languages, plus both store zips embedded in another page, about five minutes on four cores. Install [Playwright](https://playwright.dev) first:

```bash
tests/web/run.sh
```

A single scene:

```bash
godot --headless --fixed-fps 60 --path . -s tests/play.gd -- street .4 0 8
```

This one has a CPU of skill 0.4 play the night market from start to end and reports how many tries and stars each stage took. The other scenes are listed at the top of `tests/play.gd`. Put `BUN_LANG=en` in front to run it in English. After changing visuals or the tutorial, run it again with `144` in place of `60`; some faults only show on fast screens.

Balancing:

```bash
godot --headless --path . -s tests/balance.gd -- len 24 .5
```

This one shows how long a round lasts and how often the lead changes. Snacks, toppings, stalls and stages count from 0: `chars 10 3` gives Takoyaki's win rate, `adds 40 0 1 2` tells whether the first three toppings are worth it, and `street 16 7 3 .4` gives the clear rate of stage 8-4 alone.

Pictures of every menu page. `tools/capture.gd` lists the other scenes; the folder must already exist:

```bash
xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 --path . -s tools/capture.gd -- menus /tmp 1600x900
```
