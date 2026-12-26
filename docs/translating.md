# 加一种语言

[English below](#english)

游戏里所有的字都在 [`lang/text.txt`](../lang/text.txt)，一行一条，用竖线隔开：

```
key|zh|en
feast.go_on|接着吃|Continue
```

## 步骤

1. 第一行 `key|zh|en` 后面加上新语言的两位代号，比如 `key|zh|en|ja`。代号跟系统报的一样，游戏靠它判断该用哪种。
2. 每条后面多写一栏。`lang.name` 那条写这种语言对自己的叫法，它会出现在设置里。没翻的先空着，游戏会拿英文顶上。
3. 看字体里有没有这些字。拉丁字母的语言用 Lilita One；要是缺字，换一种字体放进 `assets/fonts/`，再到 `scripts/pages/ui.gd` 的 `speak()` 里接上。
4. 查一遍：

   ```bash
   python3 tools/check_text.py
   ```

   它会列出漏译、对不上的占位符和字体里没有的字。
5. 看每一页摆不摆得下：

   ```bash
   godot --headless --fixed-fps 60 --path . -s tests/play.gd -- text
   ```

加载页、网页标题和“装到桌面”的名字也从同一张表里取，打包时自动填进去。

## 写的时候

- `%d`、`%s` 会换成数字和名字。个数和先后要跟别的语言一样。
- `%%` 就是一个百分号。
- `\n` 是换行。
- `{s}` 是英文复数：前面那个数是 1 时不出现。别的语言用不上就不写。
- 按钮和标题要短。放不下时字会自动缩小，缩到看不清时第 5 步会报。
- `#` 开头的是说明，不会出现在游戏里。

# English

Every word the game shows is in [`lang/text.txt`](../lang/text.txt), one entry per line, columns split by `|`:

```
key|zh|en
feast.go_on|接着吃|Continue
```

## Steps

1. Add your language's two-letter code to the first line, for example `key|zh|en|fr`. It has to match what the system reports, because that is how the game picks a language on first start.
2. Add one more column to every line. In `lang.name`, write what your language calls itself; that is the label in Settings. Leave a column empty and the game falls back to English.
3. Check the font. Latin scripts use Lilita One. If it lacks letters you need, add another font to `assets/fonts/` and hook it up in `speak()` in `scripts/pages/ui.gd`.
4. Check the table for missing entries, mismatched placeholders and missing letters:

   ```bash
   python3 tools/check_text.py
   ```

5. Check that every page still fits:

   ```bash
   godot --headless --fixed-fps 60 --path . -s tests/play.gd -- text
   ```

The loading page, the page title and the home-screen name come from the same table and are filled in when the web version is built.

## Writing

- `%d` and `%s` become numbers and names. Keep the same ones in the same order as the other columns.
- `%%` is a percent sign, `\n` a line break.
- `{s}` is the English plural. It disappears when the number just before it is 1. Skip it if your language has no use for it.
- Keep buttons and titles short. Text shrinks to fit, and step 5 reports anything that shrinks too far to read.
- Lines starting with `#` are notes and never appear in the game.
