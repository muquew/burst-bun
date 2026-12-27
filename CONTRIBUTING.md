# Contributing

[简体中文](CONTRIBUTING.zh.md)

Thanks for taking an interest in Burst Bun. English and Chinese are both fine.

## Questions, bugs and ideas

Open an [issue](https://github.com/muquew/burst-bun/issues). For a bug, say what you did, what happened, and which device and browser you used. If it stutters, turn on Show FPS in Settings and tell us the number.

## Code

This repository has no open-source license yet, so please open an issue and agree on the change before you write code.

1. Read the [developer notes](docs/developing.md), above all the house rules.
2. Keep one pull request to one thing.
3. Run the tests. They must all pass:

   ```bash
   tests/run.sh
   ```

4. If you touched controls, pages or the loading page, also run the browser test:

   ```bash
   tests/web/run.sh
   ```

5. If players will notice the change, add a line under Unreleased in `CHANGELOG.md` and `CHANGELOG.zh.md`.

## Translations

See [Adding a language](docs/translating.md). You don't need to know how to code.

## Documents

Every document has an English file (`X.md`) and a Chinese one (`X.zh.md`). Change both. `tests/run.sh` checks that links and file names exist, that both files have the same sections and commands, and that the numbers match the game.
