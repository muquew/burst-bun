# The matchmaker

[中文](README.zh.md)

Two devices can't link directly until each knows where the other is. That is all this does: one player creates a room and gets a code, the other joins with it, and they pass a few notes on how to reach each other. Once they're linked the room is deleted, and the match itself never comes through here.

- A room stays open while its host is in another app sending the link. It is deleted only after half an hour without any activity. There are no accounts and no records of who came by.
- A direct link shows each device the other's IP address, so there are only rooms for friends with a code, never matches with strangers.
- It uses only what Cloudflare's free plan offers. Past the limit it returns errors; it never costs money.

For the whole picture of online play, see [How it works](../docs/architecture.md#online-play).

## Files

| File | |
|---|---|
| `rooms.js` | All the rules: creating, joining, passing notes, when a room closes, who is kept out |
| `worker.js` | The layer on Cloudflare. It receives, replies, and saves every room to storage. Memory alone won't do: Cloudflare clears it after about ten idle seconds, and the room would be lost |
| `build.mjs` | Packs the test page into one file before deploying, so an update can't be served half old and half new |
| `wrangler.toml` | How it is deployed: its name and address |
| `page/link.js` | The browser's end: meeting, linking, and saying clearly what went wrong. The game uses it too; `tools/tune_web.py` puts it into the web build |
| `page/index.html`, `style.css`, `early.js`, `test.js` | The connection test page: open it on two devices to see whether they can link and how fast. Its words are in `text.js` |
| `page/scene.js`, `doodle.js`, `qr.js` | The two phones at the top of the test page, the drawn frames, the QR code |
| `page/art/` | Pictures and fonts for the test page, exported from the game by `tools/link_art.sh`. After changing words in `text.js`, run `tools/link_art.sh font` |
| `page/_headers` | Security headers: only its own scripts run, and no other site can embed it |

## Deploying

Do this once. After that, every push to `main` updates it.

1. In the Cloudflare dashboard go to **Workers & Pages** → **Create application** → **GitHub** and pick `burst-bun`.
2. Fill in the form and press **Save and Deploy**:

   | Field | Value |
   |---|---|
   | Project name | `burst-link`, the same as in `wrangler.toml` |
   | Build command | leave empty |
   | Deploy command | `npx wrangler deploy`, already there |
   | Path | `server` |
   | Enable Preview builds | off; the `gh-pages` and `itch` branches don't have this folder |

3. Open <https://link.muquew.com>. If you see the connection test, it works.

To move it to another address, change three places: `routes` in `wrangler.toml`, `URL` in `tools/shell.html`, and the line that swaps the address in `tests/web/online.js`. To get rid of it, delete `burst-link` in the dashboard; nothing stays behind, and everything in the game except online play carries on.

## What it guards against

- Only pages on our own addresses may use it; the list is `OURS` in `rooms.js`. A new address for the game has to be added there first, or online play won't work from it.
- A request is at most 20,000 bytes, one address can create or try 60 rooms in ten minutes, and the number of rooms and the memory they take are capped.
- One thing can't be stopped here: a script that keeps knocking until the free 100,000 requests of the day are gone. Online play would then be down until midnight UTC. It costs nothing, and matches already linked aren't affected.
- To slow that down, `muquew.com` has one rate-limiting rule under **Security → Security rules** in Cloudflare: more than 100 requests in ten seconds from one IP to `/open`, `/join`, `/say` or `/hear` are blocked for ten seconds. The free plan allows only one such rule.

## Testing

```bash
node --test server/rooms.test.js
```

Open two real browsers and link them. It needs `playwright`; add an address to test that one instead:

```bash
node tests/web/link.js
```
