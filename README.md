<p align="center">
  <a href="https://bun.muquew.com/"><img src="docs/images/en/banner.webp" width="100%" alt="Burst Bun: eight dim sum snacks stuffing one very worried bun"></a>
</p>

<h3 align="center">Your ammo is your own dough. Stuff them till they burst.</h3>

<p align="center">
  A dim sum brawler that opens in any browser, on a phone or a computer.<br>
  Free. Nothing to install, no sign-up.
</p>

<p align="center">
  <a href="https://bun.muquew.com/"><img src="docs/images/en/play.png" height="56" alt="Play Now"></a>&nbsp;&nbsp;
  <a href="https://muquew.itch.io/burst-bun"><img src="docs/images/en/itch.png" height="56" alt="itch.io"></a>
</p>

<p align="center">English · <a href="README.zh.md">简体中文</a></p>

<p align="center">
  <img src="docs/images/en/demo.webp" width="100%" alt="Fire, stuff, burst, catch, chain">
</p>

## Every shot is a bite out of you

Fire, and you get thinner. Land it, and they get fatter. Push them past their limit and they have one second to spit it out before they burst.

- **Thin is fast.** But keep firing and soon there's nothing left to fire.
- **Fat hits hard.** Every mouthful you land loads their cannon too.
- **Nothing is wasted.** A miss stays on the floor, and anyone can eat it.
- **Everything comes back.** Press just as a shot reaches you to catch it, then return it faster and heavier.

## Eight snacks, eight kinds of shot

<p align="center">
  <img src="docs/images/en/shots/tuanzi.webp" width="170" alt="Bun: fast and straight">
  <img src="docs/images/en/shots/tangyuan.webp" width="170" alt="Tangyuan: curves around posts">
  <img src="docs/images/en/shots/baozi.webp" width="170" alt="Big Bao: splashes hot soup">
  <img src="docs/images/en/shots/takoyaki.webp" width="170" alt="Takoyaki: three at once"><br>
  <img src="docs/images/en/shots/qingtuan.webp" width="170" alt="Qingtuan: brighter every bounce">
  <img src="docs/images/en/shots/maqiu.webp" width="170" alt="Sesame Ball: bursts into sesame">
  <img src="docs/images/en/shots/liulian.webp" width="170" alt="Durian Puff: snowballs as it rolls">
  <img src="docs/images/en/shots/shoutao.webp" width="170" alt="Grand Peach: drops from the sky">
</p>

Each one also has a special move of its own.

## Pull up a chair

<p align="center">
  <img src="docs/images/en/market.webp" width="380" alt="Night Market: eight stalls, 40 stages, a boss at every stall, and a story with an ending">
  <img src="docs/images/en/feast.webp" width="380" alt="Endless Feast: win a table, pick a topping; lose one, and they eat it">
  <img src="docs/images/en/versus.webp" width="380" alt="Versus: seven modes for two on one screen">
  <img src="docs/images/en/online.webp" width="380" alt="Online: create a room and send the link">
</p>

Every stall has a boss with a rage move of its own, and the story has an ending. The Daily Feast deals everyone the same hand. No friend around? The CPU goes all the way up to Brutal. Online, phone against computer works too.

## Controls

| | Move | Hold to charge, let go to fire | Take it back |
|---|---|---|---|
| Computer | WASD | Left mouse button, or Space to auto-aim | Right mouse button or E |
| Phone | Left thumb | Right thumb | Slide to Gulp |
| Gamepad | Left stick | RT or A | B or LB |

The game teaches you the rest when you start. Two players on one keyboard, settings, saves and online play are in the [player's manual](docs/manual.md).

## How it's made

- **Every picture, sound and song is code.** [Scripts](tools/art/) draw the art and [another one](tools/make_audio.py) plays the band. The only things from outside are the engine and two fonts.
- **You're playing after about 9 MB.** The [trimmed engine](engine/) is a little over half the size of the one [Godot](https://godotengine.org) ships, and the later stalls download while you fight at the first.
- **Online play with no game server.** Two devices link directly and run the same match in step, trading only button presses.
- **Rules that don't need a screen.** A match can run with no picture at all, so the CPU plays itself thousands of times to keep eight snacks fair.

The full story is in [How it works](docs/architecture.md).

## Documents

| For players | For the curious | For contributors |
|---|---|---|
| [Player's manual](docs/manual.md) | [How it works](docs/architecture.md) | [Contributing](docs/CONTRIBUTING.md) |
| [Changelog](CHANGELOG.md) | [Art and sound](docs/art.md) | [Developer guide](docs/developing.md) |
| [Roadmap](docs/roadmap.md) | [Releasing](docs/releasing.md) | [Adding a language](docs/translating.md) |

Found a bug or have an idea? [Open an issue](https://github.com/muquew/burst-bun/issues).

## Credits

Made by [@muquew](https://github.com/muquew) with [Godot](https://godotengine.org) ([MIT](engine/GODOT_LICENSE.txt), with the [notices](engine/GODOT_COPYRIGHT.txt) of the libraries inside it). The lettering is [ZCOOL KuaiLe](https://github.com/googlefonts/zcool-kuaile) and [Lilita One](https://fonts.google.com/specimen/Lilita+One), both under the [SIL Open Font License](assets/fonts/).

## License

© 2026 [muquew](https://github.com/muquew). All rights reserved; this is not an open-source license. Play it, stream it, share clips of it, read the code. Please don't copy, change, publish or sell any part of it without written permission. The details are in [LICENSE](LICENSE).
