# Adding a language

[简体中文](translating.zh.md)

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

Step 4 keeps reporting missing entries until every line is translated. That is expected, and you can play in the meantime.

## Writing

- `%d` and `%s` become numbers and names. Keep the same ones in the same order as the other columns.
- `%%` is a percent sign.
- `\n` is a line break.
- `{s}` is the English plural. It disappears when the number just before it is 1. Skip it if your language has no use for it.
- Keep buttons and titles short. Text shrinks to fit, and step 5 reports anything that shrinks too far to read.
- Lines starting with `#` are notes and never appear in the game.
