# Burst Bun 撑爆

[中文](README.md)

[![Burst Bun](docs/images/en/banner.png)](https://muquew.github.io/burst-bun/)

Your ammo is your own dough. Stuff them till they burst.

**[Play in your browser](https://muquew.github.io/burst-bun/)** on a phone or a computer, in English or Chinese. The first visit downloads about 9 MB; after that it also works offline.

| | |
|---|---|
| ![Title](docs/images/en/title.jpg) | ![Special move](docs/images/en/ult.jpg) |
| ![Swarm](docs/images/en/wave.jpg) | ![Night Market map](docs/images/en/market.jpg) |
| ![Feats](docs/images/en/feats.jpg) | ![Firework burst](docs/images/en/boom.jpg) |

## The rules

- Every shot is a piece of you. Fire and you get thinner; hit someone and they get fatter.
- Get too fat and you have one second to hold it in. Spit dough out and you live. Take one more hit and you burst.
- Dough that misses stays on the floor. Anyone can eat it.
- Press right as a shot reaches you to catch it. What you send back flies faster and fills more.
- When your heat is full, charge all the way and let go for your special. Eight snacks, eight specials.

## Modes

| Mode | |
|---|---|
| Night Market | Eight stalls, 32 stages, a story with an ending, and friends who join along the way. Five kinds of stage: Duel, Swarm, Serving, Meatball and Boss. Finish it and you can walk the street again, Extra Spicy, for another ending |
| Endless Feast | Win a table and pick a topping. Lose one and they eat a topping. How many tables can you clear? |
| Daily Feast | One feast a day with the same snack, rivals and toppings for everyone. Copy your result and compare |
| Versus | Duel, Meatball or Co-op, for two on one screen or one keyboard, or with a CPU on Easy, Medium or Hard |
| Snack Book | Skills, specials, flavors and stories of all eight snacks, plus 19 hats to earn |
| Feats | 64 feats in eight groups. They pay coins, unlock hats and change what a burst looks like |

## Controls

| | Move | Fire (hold to charge, let go to shoot) |
|---|---|---|
| Computer, one player | WASD | Aim with the mouse and hold the left button, or hold Space to auto-aim |
| Computer, two players | WASD / arrow keys | Space / Enter, auto-aim |
| Phone, one player | Left thumb | Right thumb: drag to aim, or don't drag to auto-aim |
| Phone, two players | One thumb each: hold to move | Let go to fire |
| Gamepad | Left stick | Right stick to aim, RT or A |

Menus work with a keyboard or a gamepad too.

## Settings

- **Language**: English or Chinese. The first start follows your system.
- **FPS**: match the screen, or 30, 60, 90, 120, 144. Choices above what your screen can show are dimmed. Safari on iPhone holds web pages at 60 by default.
- **Move Save**: copy a code, paste it on your other device, and your progress comes along.
- Volume, vibration, screen shake, smooth mode, and swapped hands.

## Build it yourself

Open `project.godot` in [Godot 4.8](https://godotengine.org) and press F5.

To build the web version you need the `godot` command, Godot's export templates, and Python with `fonttools`:

```bash
tools/build_web.sh
```

The result is in `build/site`; put that folder on any static host.

- [Developer notes](docs/developing.md) (in Chinese): how the code is laid out, where to change things, building and testing
- [Adding a language](docs/translating.md#english)
- [Changelog](CHANGELOG.md) (in Chinese)

## Fonts

ZCOOL KuaiLe (Chinese) and Lilita One (English), both under the SIL Open Font License 1.1. The full texts are in `assets/fonts/`.
