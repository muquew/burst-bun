# Contributing

[中文](CONTRIBUTING.zh.md)

Thanks for taking an interest in Burst Bun. English and Chinese are both fine.

## Bugs, questions and ideas

Open an [issue](https://github.com/muquew/burst-bun/issues). For a bug, tell us what you did, what happened, your device and browser, and the version number, which is near the bottom of the About page (the "i" on the title screen). If it stutters, turn on Show FPS in Settings and include the number.

## Code

This isn't an open-source project; all rights are reserved, see [LICENSE](../LICENSE). Changes are still welcome. You keep the copyright in what you send, and you allow it to be used in this game. Please open an issue to agree on the idea before writing code.

1. Read [How it works](architecture.md) and the [house rules](developing.md#house-rules).
2. Keep each pull request to one thing.
3. Format the code and run the tests. All of them should pass:

   ```bash
   tools/format.sh
   tests/run.sh
   ```

4. If you touched controls, pages or the loading page, run the browser tests too:

   ```bash
   tests/web/run.sh
   ```

5. If players will notice the change, add a line under "Unreleased" in both changelogs.

## Translations

See [Adding a language](translating.md). You don't need to know how to code.

## Documents

Every document comes in English (`X.md`) and Chinese (`X.zh.md`); please change both. `tests/run.sh` checks that links and files exist, that both versions have the same sections and commands, and that the numbers match the game.
