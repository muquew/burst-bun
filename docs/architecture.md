# How it works

[中文](architecture.zh.md)

Burst Bun is a [Godot](https://godotengine.org) game written in GDScript, built first of all for the browser. A few decisions shape everything else: the rules know nothing about the picture, two devices online never send each other pictures, and the first download is kept small.

## The shape of it

```mermaid
flowchart LR
  hand["Controls<br>keyboard, mouse,<br>touch, gamepad"] --> sim
  brain["Brain<br>the CPU player"] --> sim
  pair["Pair<br>online play"] --> sim
  sim["Sim<br>all the rules,<br>120 steps a second"] -- state and events --> stage["Stage<br>picture, sound,<br>vibration"]
```

| Layer | Folder | What it knows |
|---|---|---|
| Rules | `scripts/rules/` | Dough, weight, shots, specials, bosses, the CPU. No nodes, no pictures, no sound |
| Stage | `scripts/stage/` | How a match looks and sounds. Reads the rules, never changes them |
| Pages | `scripts/pages/` | Menus, the night street, the story, the tutorial |
| Base | `scripts/base/` | Saves, sound, languages, input, the network |

`Sim` is one whole match. Each step takes what both players are pressing and moves everything on by 1/120 of a second, then leaves a list of events behind: a hit, a catch, a burst. `Stage` pushes it forward every frame, draws the state and turns the events into sound and splatter. Nothing ever flows the other way.

That one-way street pays off three times. Tests run whole matches from the command line with no window. The CPU can play itself thousands of times to check the balance. And two devices given the same presses end up with exactly the same match, which is all online play needs.

## Online play

There is no game server. The two devices link directly over WebRTC and each runs the full match on its own, passing along only what its player is pressing. One beat of play, a sixtieth of a second, is five bytes.

```mermaid
sequenceDiagram
  participant A as Host
  participant W as Matchmaker
  participant B as Friend
  A->>W: create a room
  W-->>A: code K7Q3
  Note over A,B: the host sends the link
  B->>W: join K7Q3
  A->>W: how to reach me
  W-->>B: how to reach the host
  B->>W: how to reach me
  W-->>A: how to reach the friend
  A->>B: linked directly
  Note over W: the room is deleted
  loop every beat
    A->>B: what I pressed
    B->>A: what I pressed
  end
```

- **Waiting for each other.** Neither side moves on until it has both players' input for that beat. Your own input takes effect a few beats late, more on a slower link, so the other side's has usually arrived in time.
- **Lost packets.** Every packet repeats whatever the other side hasn't confirmed yet, so losing one or two doesn't matter.
- **Keeping honest.** Twice a second both sides compare a fingerprint of the whole match and stop if they differ.
- **The matchmaker** is a small [Cloudflare Worker](../server/README.md). It introduces two devices and forgets them. It never sees a match, and it runs within the free plan.
- **The catch.** A few networks don't allow direct links. Getting through those would take a server that relays the traffic.

The code is in `scripts/rules/pair.gd` (keeping step), `scripts/base/net.gd` (who's here, who's ready) and `server/page/link.js` (linking up).

## A small first download

| | |
|---|---|
| Before you can play | about 9 MB: the engine 5 MB, the game 4 MB |
| While you play | another 4 MB, tables and stalls first, music after |
| After that | everything but online play works offline |
| On an update | only what changed: under 1 MB for code, 3 MB more if the pictures or sounds changed |

- **A trimmed engine.** Godot's web engine comes with 3D, physics and much more that this game never touches. Leaving that out takes it from 32 MB to 21.6 MB, or from 9.6 MB to 5.3 MB when compressed. Four small patches also make it start faster and draw more directly. See [Releasing](releasing.md#the-trimmed-engine).
- **Two packs.** The first holds just enough to open the door, learn to play and fight at the first stall. The rest arrives in the background, and a ring in the corner shows how far along it is.
- **Updates fetch only what changed.** The engine, the code, the opening pictures and sounds, and the second pack are separate files, and each address carries a fingerprint of that file's contents. Same contents, same address, so the stored copy is used. `tools/sw.js`, the background script, carries unchanged files over from the old version, checks every file against its fingerprint, and switches only when the set is complete.
- **Only the letters in use.** The Chinese font is cut down to the characters the game actually shows.

## Drawing it fast

The look is thick wobbly ink over marker strokes, with hundreds of little shapes on screen at once. The browser is the slowest place to draw that, so:

- **Small shapes go out in one batch.** `scripts/stage/ink.gd` merges crumbs, rings, trails and arrows into a single draw call.
- **Things that don't change aren't redrawn.** Pictures are packed into shared sheets, and a resting piece of dough or a name tag is drawn once.
- **High refresh rates get extra frames, not extra rules.** The rules always run at 120 steps a second, and the stage fills in positions between steps.
- **FPS and sharpness are separate.** Choosing a frame rate never blurs the picture. Quality on Auto gives up pixels only when the graphics chip can't keep up, and takes them back if that didn't help.
- **No graphics chip, still playable.** The page notices and draws fewer pixels.

## The CPU player

`scripts/rules/brain.gd` plays through the same door as a person: a direction, an aim and a button. It sees the same table you do. Its aim is shaky at lower levels; higher up it leads its shots, works out where yours will land, steps aside, and catches what it can't dodge.

It is also the tester. `tests/balance.gd` pits every snack against every other, over and over, and prints who wins how often. When a snack changes, that table decides whether the change was fair.

## Pictures and sound

There are no image or audio files from outside. Python scripts draw every sheet and synthesize every song and sound effect, so a change of style is a change of code. See [Art and sound](art.md).
