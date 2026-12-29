# 联机的牵线

两台设备要直连，得先互相知道对方在哪儿。这里就管这一件事：一个人开房拿到房号，另一个人凭房号进来，互相递几张接头的纸条。直连上以后房间当场删掉，对局的内容不经过这里。

不存盘，没有账号，也不记谁来过。只用 Cloudflare 免费版有的东西，超出额度只会报错，不会扣钱。

| 文件 | |
|---|---|
| `rooms.js` | 规矩都在这儿：开房、进房、递纸条、什么时候收掉、什么人挡在外面 |
| `worker.js` | 放在 Cloudflare 上的那一层，只管收发 |
| `wrangler.toml` | 怎么部署：叫什么、网址是哪个 |
| `page/link.js` | 浏览器这一头：碰头、直连、说清楚是哪里出的错。以后游戏里联机也用它 |
| `page/index.html` | 连接测试页，两台设备打开，看能不能直连、有多快 |

## 部署

做一回就行，以后推到 `main` 会自己更新。

1. Cloudflare 后台，**Workers & Pages** → **Create application** → **GitHub**，选 `burst-bun`。
2. 照下面填，点 **Save and Deploy**：

   | 栏目 | 填什么 |
   |---|---|
   | Project name | `burst-link`，要和 `wrangler.toml` 里的一样 |
   | Build command | 空着 |
   | Deploy command | `npx wrangler deploy`，本来就是 |
   | Root directory | `server` |
   | Builds for non-production branches | 不勾。`gh-pages` 和 `itch` 分支里没有这个文件夹 |

3. 打开 <https://link.muquew.com>，看到“联机测试”就成了。

不想要了：在后台把 `burst-link` 删掉，什么都不会留下。

## 测试

```bash
node --test server/rooms.test.js
node tests/web/link.js
```

第二条要 `playwright`，会真开两个浏览器连一回；后面跟网址就测那个网址。
