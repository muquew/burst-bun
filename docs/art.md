# Art and sound

[中文](art.zh.md)

Nothing in the game was drawn in a paint program or recorded with a microphone. Every picture, song and sound effect comes out of a script, so the whole look can be changed in one place.

## Pictures

The scripts in `tools/art/` draw thick wobbly ink over marker strokes. The brushes are in `doodle.py`; change one and every picture follows. Install three things first:

```bash
pip install skia-python numpy Pillow
```

| Script | Draws | Into |
|---|---|---|
| `stalls.py` | the eight stalls | `stall0` to `stall7` |
| `street.py` | far houses, paving, moon | `roof_far`, `roof_near`, `pave`, `moon` |
| `tables.py` | eight tables, cloths, turntable, belt | `top*`, `cloth*`, `disc`, `belt` |
| `bits.py` | dishes, onlookers, lanterns, posts, flames | `bits` |
| `things.py` | critters, hats, toppings, icons | `things` |
| `fury.py` | what bosses throw when they rage | `fury` |
| `shots.py` | the eight shots: flying, trailing, bursting | `shots` |
| `logo.py` | the big letters on the title | `logo` |
| `arenas.py` | arena thumbnails for Versus, cut from the `tops` scene of `tools/capture.gd` | `arenas` |
| `cover.py` | app icons | `assets/icon` |
| `store.py` | store covers and banners | `submission` |
| `readme.py` | the banners and buttons on the front page, and the link preview | `docs/images` |

Run them inside `tools/art/`. After changing a critter, for example:

```bash
python3 things.py ../../assets/art
```

Where each picture sits on its sheet is written to `scripts/base/bits_map.gd` for you; don't edit it by hand. Several scripts update that file, so run them one after another. A brand-new sheet also needs an `.import` file with `importer="keep"`, like its neighbors have, or it won't be in the build.

The snacks themselves aren't pictures. `scripts/stage/blob_view.gd` and a shader draw them live, so they can squash, swell and burst.

## Music and sound

`tools/make_audio.py` writes every song and sound effect from scratch. It needs `numpy` and `ffmpeg`:

```bash
python3 tools/make_audio.py
```

## Pictures for the front page and the stores

The four mode pictures, in both languages, and two screenshots for itch.io:

```bash
tools/docs_images.sh
```

The moving pictures on the front page, about eight minutes on four cores without a graphics card:

```bash
tools/docs_loops.sh
```

The trailers, upright and sideways, with and without sound, about ten minutes. They land in `build/trailer`:

```bash
tools/trailer.sh
```

Put `BUN_LANG=zh` in front and `横` after it for the Chinese cut. `tools/film.gd` stages and films each shot. `tools/trailer.py` cuts them on the beat of the music and puts every sound back where it was heard during filming.
