# Developer guide

[中文](developing.zh.md)

How to run the source, where to change what, and how to know nothing broke. For the ideas behind the code, read [How it works](architecture.md) first.

## Getting started

You need [Godot 4.8](https://godotengine.org/download), the standard build, not .NET:

```bash
git clone https://github.com/muquew/burst-bun.git
cd burst-bun
godot --editor --path .
```

Then press F5.

## Layout

```
main.tscn            the entry point; it only holds scripts/main.gd
lang/text.txt        every word in the game, one line each
scripts/
  main.gd            the flow: title, map, match, results, switching pages
  rules/             rules and numbers; never touches the picture
  stage/             everything you see during a match
  pages/             menus, the night street, story, tutorial
  base/              saves, sound, languages, controls, network
shaders/             shaders for the snacks, the floor and small shapes
assets/              fonts, icons, sounds, music; the pictures are in art/
tools/               building, publishing, screenshots, checks, art and sound
tests/               automated tests and balancing
server/              the matchmaker for online play, on Cloudflare
submission/          covers, screenshots, texts and steps for the stores
engine/              the trimmed web engine, the script that builds it, Godot's license
```

## Where to change things

### Words and numbers

| To change | Go to |
|---|---|
| Any text | `lang/text.txt`, then run `python3 tools/check_text.py` |
| A new language | [Adding a language](translating.md) |
| Snacks, arenas, toppings, hats, flavors, the forty stages | `scripts/rules/data.gd`; names and descriptions are in `lang/text.txt` |
| Rules and pace | the constants at the top of `scripts/rules/sim.gd` |
| Feats | `scripts/rules/feats.gd` (the list), `scripts/pages/wall.gd` (the page) |
| Public web address | `SITE` in `scripts/rules/data.gd`. The QR code has to be made again; how is written at the top of `scripts/pages/about.gd` |

### Fighting

| To change | Go to |
|---|---|
| The eight shots | `scripts/rules/shots.gd` (flight and hits), `scripts/stage/shots_art.gd` (looks). If the flight changes, `where()`, `eta()` and `trace()` must follow: the CPU and the aiming line rely on them |
| Specials | `scripts/rules/ult.gd` (rules), `scripts/stage/cutin.gd` (close-up) |
| Critters, waves, guests | `scripts/rules/horde.gd` |
| Heavyweight, Firecracker, Hot Pot | `scripts/rules/games.gd`, `scripts/stage/games_art.gd` |
| Rally | `scripts/rules/rally.gd`, `scripts/stage/games_art.gd` |
| Golden shots and the eight rage moves | `scripts/rules/fury.gd`, `scripts/stage/fury_art.gd` |
| The CPU player | `scripts/rules/brain.gd` |
| How an Endless Feast unfolds | `scripts/rules/feast.gd` |
| What a burst looks like | `scripts/stage/fx.gd` |
| The freeze at the winning hit | `_kill`, `_pop` and `_comic` in `scripts/stage/stage.gd` |

### Pages

| To change | Go to |
|---|---|
| Collection: the four tabs, Snack Book, Hats | `scripts/pages/pages.gd` |
| Versus | `scripts/pages/versus.gd` |
| Online rooms | `scripts/pages/room.gd`; the QR code is drawn on the spot by `scripts/pages/qr.gd` |
| Tutorial | `scripts/pages/lesson.gd`. Each step has its own words and key pictures for computer, touch and gamepad |
| How to Play | `scripts/pages/keys.gd`; which device shows which rows is in `ROWS`. If a rule about shots changes, change the Rules tab and the `rules` test in `tests/play.gd` with it |
| Story | `scripts/pages/story.gd` (who speaks, what happens); the lines are under `story.` in `lang/text.txt` |
| The night street | `scripts/pages/street.gd` |
| About | `scripts/pages/about.gd` |
| The old cheat code and the kitchen behind it | `scripts/pages/secret.gd`. With a switch on, you play on a draft of the save; see `trick()` in `save.gd` |
| Transitions | `later()`, `_change()` and `_lid()` in `scripts/main.gd`. The lid only closes on the way in and out of the market, a match, the story and the tutorial. Menus just dim, and tabs switch at once |

### Online

| To change | Go to |
|---|---|
| How a match stays in step | `scripts/rules/pair.gd` |
| Who's here, who's ready, when someone counts as gone | `scripts/base/net.gd`, with `burstNet` at the end of `tools/shell.html` talking to the browser |
| How two devices meet, and the connection test page | `server/`; see its [README](../server/README.md) |

### Screen and input

| To change | Go to |
|---|---|
| Frame rates | `CAPS`, `cap_to()` and `pace_to()` in `scripts/main.gd`; `burstRaf` in `tools/shell.html` for the web |
| Quality | `apply_pic()` and `_sharp()` in `scripts/main.gd`; `burstPic` in `tools/shell.html` decides how many pixels the web draws, and `gauge` next to it when Auto draws fewer |
| Rotating | `_turn()` and `apply_turn()` in `scripts/main.gd`; `burstTurn` in `tools/shell.html` for the web |
| The stick | `FIXED`, `HERE` and `FOLLOW` in `scripts/base/controls.gd`; the dead zone and reach are the first numbers in that file |
| Buttons and panels | `scripts/base/doodle.gd` |

Pictures, music and trailers are in [Art and sound](art.md); builds and stores are in [Releasing](releasing.md).

## House rules

**Code style**

- Each language follows its common style: `gdformat` and `gdlint` for GDScript, `ruff` for Python, `shfmt` for shell scripts, `prettier` for JavaScript and HTML.
- No player-facing words in the code. Put them in `lang/text.txt` and fetch them with `Lang.t("key")`. The three exceptions are listed in `tools/check_text.py`. One of them, `hash(day + "撑爆")`, is the seed of the Daily Feast; translate it and people would no longer share the same feast.

**Being seen**

- Tips, countdowns and rings that matter carry an ink outline or a background of their own. Some tables are white, some cream, some red; color alone always disappears on one of them. Yellow signs (`UI.note`) are for what matters, wooden ones for the rest.
- Every change needs to move. When a score, a life, a special or a tutorial step changes, it pops, sounds or bursts. Nobody notices a number that changes quietly.
- Visible doesn't mean loud. Say a thing once: if something is already moving elsewhere, this copy just stays lit. Anything that is always on screen never flashes or bobs; it moves only when it changes.
- What matters goes where the eyes are: next to the player's own snack. The copy at the edge of the screen is for looking back.
- Tips during a match go through `_hint()` in `main.gd`. It queues them, counts a tip as taught only after it has been up long enough, and shows each one in the first two matches. Setting `hud.hint` directly pushes other tips out.

**Drawing**

- Shapes that change every frame go through `scripts/stage/ink.gd`. Using `draw_circle`, `draw_arc` or `StyleBoxFlat` in something redrawn every frame makes phones and the web stutter.
- Shapes that don't change are pictures. Place them with `Bits.put(node, name, position, scale)`; a run of pictures from the same sheet costs one draw. No words in pictures, except the two logos.
- Don't redraw what hasn't changed. Resting dough, the weight bars and names are drawn when they change; see `_settle` in `stage.gd` and `_redo` in `hud.gd`.
- Small movements can skip frames at 80 FPS and above; see `_split` in `stage.gd`. Never put anything there that has to follow the player's hand.
- Before moving anything on stage from outside, call `stage._back()`. On fast screens the picture sits between two steps of the rules.

**Screens**

- FPS and quality are separate. Choosing FPS must never change sharpness, and nothing changes a player's settings behind their back.
- It has to run without a graphics chip. There every pixel costs, even a fully transparent sheet across the screen.
- Finger distances are real distances. The numbers in `scripts/base/controls.gd` are about a sixth of a millimeter each and are multiplied by `unit`.
- The picture may be turned. In the web page ask `burstBox()` for the screen size, never `innerWidth`.

**Keyboard and gamepad**

- Buttons on a menu page can be reached by Tab, arrows and gamepad on their own. The order comes from where they are, the way you'd read a page. Give buttons that belong together, such as a grid of characters, the same `lane`, and they are walked through before anything else.
- Say where a page starts with `root.set_meta("main", button)`. Never start on Back.
- Mark tabs with `tab`, and LB, RB, Page Up and Page Down will flip them. `UI.pick` and `UI.steps` already answer to left and right.
- Add a new page to `order` in `tools/capture.gd`, which photographs every page with the order numbered, and to `nav` in `tests/play.gd`, which checks that nothing is missed or visited twice.

**The web build**

- Ask `Bits.has(name)` before using a picture from the second pack, and start matches through `_match()` in `main.gd`, which waits for it. New large pictures or songs that the first stall doesn't need go on the list in `tools/split_pack.py`.
- On an update, players download only the files that changed. See `tools/split_pack.py`, `tools/pages_site.py` and `tools/sw.js`. After touching any of the three, run `tests/web/run.sh update`.
- Import sounds as Quite OK Audio. Pure noise, like the burst, goes fuzzy that way and stays uncompressed.
- Classes switched off in `engine/profile.json` work in the editor but fail on the web with "class not found".

## Testing

Install the format checkers once. Without them the tests skip that check and say so:

```bash
pip install "gdtoolkit==4.*" ruff shfmt-py
```

Format everything:

```bash
tools/format.sh
```

Run the format, text and document checks and every scenario, about a minute on four cores:

```bash
tests/run.sh
```

Walk through the game in real browsers, on phone and computer sizes and in both languages, and try both store builds inside another page. It needs [Playwright](https://playwright.dev) and takes about ten minutes:

```bash
tests/web/run.sh
```

In a test, hard-code the answer, never the starting point: don't assume Chinese or 60 frames a second. Give waits in seconds with `secs()` instead of counting frames. Running everything again at another frame rate with the languages swapped shows up anything hard-coded:

```bash
FPS=144 SWAP=1 tests/run.sh
```

You don't have to remember to run these: GitHub runs them all from scratch on every push to `main` (`.github/workflows/tests.yml`), and marks the commit red and sends an email if anything fails. A browser flow that fails is tried once more on its own, and only counts as failed if it fails twice.

Run one scenario. This one has a CPU of skill 0.4 play the whole Night Market and reports tries and stars for every stage. The others are listed at the top of `tests/play.gd`. Put `BUN_LANG=en` in front to play in English, and after touching the picture or the tutorial run it again with `144` instead of `60`, because some bugs only show on fast screens:

```bash
godot --headless --fixed-fps 60 --path . -s tests/play.gd -- street .4 0 8
```

Check the balance. This one reports how long matches last and how often the lead changes. Snacks, toppings, stalls and stages count from 0: `chars 10 3` gives Takoyaki's win rate, and `street 16 7 3 .4` how often stage 8-4 is cleared:

```bash
godot --headless --path . -s tests/balance.gd -- len 24 .5
```

Photograph every menu page into a folder that already exists. Other scenes are in `tools/capture.gd`:

```bash
xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 --path . -s tools/capture.gd -- menus /tmp 1600x900
```
