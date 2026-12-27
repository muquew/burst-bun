# Contributing

[简体中文](CONTRIBUTING.zh.md)

Thanks for taking an interest in Burst Bun. English and Chinese are both fine.

## Questions, bugs and ideas

Open an [issue](https://github.com/muquew/burst-bun/issues). For a bug, say what you did, what happened, which device and browser you used, and the version number near the bottom of the About page (the “i” on the title screen). If it stutters, turn on Show FPS in Settings and tell us the number.

## Code

This is not an open-source project: all rights are reserved, see [LICENSE](LICENSE). Changes are still welcome. You keep the copyright in what you send, and you allow it to be used in the game. Please open an issue and agree on the change before you write code.

1. Read the [developer notes](docs/developing.md), above all the house rules.
2. Keep one pull request to one thing.
3. Format the code. [House rules](docs/developing.md#house-rules) lists the tools.
4. Run the tests. They must all pass:

   ```bash
   tests/run.sh
   ```

5. If you touched controls, pages or the loading page, also run the browser test:

   ```bash
   tests/web/run.sh
   ```

6. If players will notice the change, add a line under Unreleased in `CHANGELOG.md` and `CHANGELOG.zh.md`.

## Translations

See [Adding a language](docs/translating.md). You don't need to know how to code.

## Documents

Every document has an English file (`X.md`) and a Chinese one (`X.zh.md`). Change both. `tests/run.sh` checks that links and file names exist, that both files have the same sections and commands, and that the numbers match the game.
