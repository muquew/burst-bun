# 联机的牵线

[English](README.md)

两台设备要直连，得先知道对方在哪儿。这里就管这一件事：一个人开房拿到房号，另一个人凭房号进来，互相递几张接头的纸条。连上以后房间当场删掉，对局的内容不经过这里。

- 开了房可以放心切出去发链接，房间会留着；半小时都没动静才删。没有账号，也不记谁来过。
- 直连会让两台设备知道对方的 IP 地址，所以只做凭房号进的好友房，不和陌生人配对。
- 只用 Cloudflare 免费版有的东西，超出额度只会报错，不会扣钱。

联机一整套是怎么回事，见[它是怎么转起来的](../docs/architecture.zh.md#联机)。

## 文件

| 文件 | |
|---|---|
| `rooms.js` | 规矩都在这儿：开房、进房、递纸条、什么时候收掉、什么人挡在外面 |
| `worker.js` | 放在 Cloudflare 上的那一层，管收发，还把每间房存进硬盘。只放在内存里不行：Cloudflare 闲上十来秒就会清空内存，房间就丢了 |
| `build.mjs` | 部署前把测试页并成一个文件。分开放的话，更新那几分钟里新旧会混着发出来，版面就散了 |
| `wrangler.toml` | 怎么部署：叫什么、网址是哪个 |
| `page/link.js` | 浏览器这一头：碰头、直连、说清楚是哪里出的错。游戏里用的也是它，打包时由 `tools/tune_web.py` 塞进网页 |
| `page/index.html`、`style.css`、`early.js`、`test.js` | 连接测试页，两台设备打开，看能不能直连、有多快。字在 `text.js` |
| `page/scene.js`、`doodle.js`、`qr.js` | 测试页上头那两台手机、手画的框、二维码 |
| `page/art/` | 测试页的图和字体，由 `tools/link_art.sh` 从游戏里导出来。改了 `text.js` 里的字要跑一次 `tools/link_art.sh font` |
| `page/_headers` | 网页的安全头：只跑自己的脚本，不许别的网站把它嵌进去 |

## 部署

做一回就行，以后推到 `main` 会自己更新。

1. Cloudflare 后台，**Workers & Pages** → **Create application** → **GitHub**，选 `burst-bun`。
2. 照下面填，点 **Save and Deploy**：

   | 栏目 | 填什么 |
   |---|---|
   | Project name | `burst-link`，要和 `wrangler.toml` 里的一样 |
   | Build command | 空着 |
   | Deploy command | `npx wrangler deploy`，本来就是 |
   | Path | `server` |
   | Enable Preview builds | 不勾。`gh-pages` 和 `itch` 分支里没有这个文件夹 |

3. 打开 <https://link.muquew.com>，看到“联机测试”就成了。

换网址要改三处：`wrangler.toml` 的 `routes`、`tools/shell.html` 里的 `URL`、`tests/web/online.js` 里换网址的那一句。不想要了，在后台把 `burst-link` 删掉就行，什么都不会留下；游戏里点联机会说“这会儿连不上”，别的照玩。

## 防什么

- 只有自家网址的网页能用，名单是 `rooms.js` 里的 `OURS`。游戏放到新的网址，要先加进去，不然那边联不了机。
- 一个请求最多两万字节，一个地址十分钟里最多开房、试房号六十回，房间数和占的内存都有上限。
- 防不住的只有一样：有人写脚本一直敲，把一天十万次的免费额度敲光。那天就联不了机，到北京时间早上八点恢复；不扣钱，已经连上的对局不受影响。
- 所以在 Cloudflare 后台 `muquew.com` 的 **Security → Security rules** 里加了一条限流：路径是 `/open`、`/join`、`/say`、`/hear` 的，同一个 IP 十秒超过一百次就拦十秒。免费版只能有这一条。它能让捣乱的人慢下来，挡不死。

## 测试

```bash
node --test server/rooms.test.js
```

真开两个浏览器连一回，要 `playwright`，后面跟网址就测那个网址：

```bash
node tests/web/link.js
```
