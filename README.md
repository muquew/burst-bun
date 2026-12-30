# Burst Bun

![Burst Bun](docs/images/en/banner.png)

[简体中文](README.zh.md)

Your ammo is your own dough. Stuff them till they burst.

A duel between two dim sum snacks: every shot is a piece of yourself, and everything that lands makes the other one bigger and more dangerous. Made with [Godot](https://godotengine.org).

**[Play in your browser](https://bun.muquew.com/)** on a phone or a computer, in English or Chinese. The first visit downloads about 9 MB before you can play and another 4 MB while you do; after that it also works offline.

| | |
|---|---|
| ![Title](docs/images/en/title.jpg) | ![Special move](docs/images/en/ult.jpg) |
| ![Swarm](docs/images/en/wave.jpg) | ![Night Market map](docs/images/en/market.jpg) |
| ![Feats](docs/images/en/feats.jpg) | ![Firework burst](docs/images/en/boom.jpg) |

## Install

There is nothing to install for playing: use the link above.

To run the source you need [Godot 4.8](https://godotengine.org/download) (the standard build, not .NET):

```bash
git clone https://github.com/muquew/burst-bun.git
cd burst-bun
godot --editor --path .
```

Then press F5. Building the web, Windows and Android versions is covered in the [developer notes](docs/developing.md).

## Usage

### Rules

- Every shot is a piece of you. Fire and you get thinner; hit someone and they get fatter.
- Get too fat and you have one second to hold it in. Spit dough out and you live. Take one more hit and you burst.
- Dough that misses stays on the floor. Anyone can eat it.
- Eight snacks, eight kinds of shot. You can tell whose it is while it's still in the air:

  | | |
  |---|---|
  | Bun | Fast and straight |
  | Tangyuan | Curves when fired on the run, around posts too |
  | Big Bao | Big and slow, splashes soup that shoves people away |
  | Takoyaki | Three at once, brutal up close |
  | Qingtuan | Bounces three times. Every bounce makes it glow and fill more |
  | Sesame Ball | Bursts into sesame on people and walls |
  | Durian Puff | Picks up dough on the way and grows as it rolls |
  | Grand Peach | Lobs right over obstacles |

- Press right as a shot reaches you to catch it. What you send back flies faster and fills more.
- You can take a shot back while charging. Press Gulp: nothing is fired, and you keep your dough and your special. Your mouth opens for a moment, so if a shot arrives right then, you catch it. Let go to send it back.
- When your heat is full, charge all the way and let go for your special. Eight snacks, eight specials.

### Controls

| | Move | Fire (hold to charge, let go to shoot) | Gulp (while charging) |
|---|---|---|---|
| Computer, one player | WASD | Aim with the mouse and hold the left button, or hold Space to auto-aim | Right mouse button or E |
| Computer, two players | WASD / arrow keys | Space / Enter, auto-aim | E / Period |
| Phone, one player | Left thumb | Right thumb: drag to aim, or don't drag to auto-aim | Slide the right thumb to Gulp |
| Phone, two players | One thumb each: hold to move | Let go to fire | Not available |
| Gamepad | Left stick | Right stick to aim, RT or A | B or LB |

Menus work with a keyboard or a gamepad too. Forgot a button? Open How to Play from the question mark on the title screen or from the pause screen.

### Modes

| Mode | |
|---|---|
| Night Market | Eight stalls, 40 stages, a story with an ending, and friends who join along the way. Nine kinds of stage: Duel, Rally, Swarm, Serving, Meatball, Heavyweight, Firecracker, Hot Pot and Boss. Each of the eight bosses has its own rage move, plus a golden shot you can't dodge: catch it, send it back, and the boss is stunned. The last stage at each stall is a bonus you can skip. Finish it and you can walk the street again, Extra Spicy, for another ending |
| Endless Feast | Win a table and pick a topping. Lose one and they eat a topping. Every table plays differently, with a boss every fifth. Feeling bold? Raise the table, and a win earns an extra topping |
| Daily Feast | One feast a day with the same snack, the same rivals and the same luck for everyone. Copy your result and compare |
| Versus | Duel, Rally, Meatball, Heavyweight, Firecracker, Hot Pot or Co-op, for two on one screen or one keyboard, online, or with a CPU on Easy, Medium, Hard or Brutal |
| Online | Tap Online on the title page. Create a room, get a four-character code and send your friend the link or QR code; opening it brings them straight in. The two devices link up directly, phone or computer, with no sign-up. Both need an internet connection and the latest version |
| Collection | Snack Book: skills, specials, flavors and stories of all eight snacks. Hats: 23 hats to earn. Feats: 80 feats in ten groups that pay coins, unlock hats and change what a burst looks like. Your records are on the last tab |

### Settings

- **Language**: English or Chinese. The first start follows your system.
- **FPS**: match the screen, or 30, 60, 90, 120, 144. Choices above what your screen can show are dimmed. Safari on iPhone holds web pages at 60 by default.
- **Quality**: low, auto or high. Auto draws as sharp as your screen allows and eases off only when the graphics chip can't reach the FPS you asked for. High always draws at its sharpest.
- **Stick** on phones: fixed where you put it, wherever your thumb lands, or following your thumb. With two players face to face, a fixed stick sits in front of each.
- **Two on one screen** (chosen on the Versus page): one finger each, drag to move and let go to fire; or two fingers each, left hand moves and right hand fires.
- **Back Up Save**: progress lives only on your own device. Copy it as a code or save it to a file, and you can load it on a new phone or after clearing the browser. If you erase or switch saves, the previous one can be brought back.
- **Full screen**: the square icon in the top right corner. iPhones don't let web pages do this; add the page to the Home Screen from Safari and open it from there instead.
- **Rotate** on phones: the tilted phone in the top right corner turns the picture sideways or upright, even when the phone's own rotation is locked.
- Music and sound volume, vibration, screen shake, and swapped hands.

## Documentation

- [Developer notes](docs/developing.md): how the code is laid out, where to change things, building and testing
- [Adding a language](docs/translating.md)
- [Changelog](CHANGELOG.md)
- [To do](TODO.md): leaderboards, cloud saves and other things not made yet

## Maintainers

[@muquew](https://github.com/muquew)

## Credits

- Engine: [Godot](https://godotengine.org), under the [MIT license](https://godotengine.org/license). The full text and the notices of the libraries inside it are in [`engine/`](engine/GODOT_LICENSE.txt).
- Fonts: [ZCOOL KuaiLe](https://github.com/googlefonts/zcool-kuaile) (Chinese) and [Lilita One](https://fonts.google.com/specimen/Lilita+One) (English), both under the SIL Open Font License 1.1. The full texts are in [`assets/fonts/`](assets/fonts/).
- All graphics are drawn by the scripts in [`tools/art/`](tools/art/) and the game's own code, and all music and sound effects are generated by [`tools/make_audio.py`](tools/make_audio.py).

## Contributing

Questions, bugs and ideas are welcome in the [issues](https://github.com/muquew/burst-bun/issues). Before you send a pull request, please read [CONTRIBUTING.md](CONTRIBUTING.md).

## License

UNLICENSED © [muquew](https://github.com/muquew). All rights reserved; see [LICENSE](LICENSE). You are welcome to play the game, share videos of it and read the code. Please don't copy, change, publish or sell any part of it without written permission. The engine and the fonts keep their own licenses, listed under [Credits](#credits).
