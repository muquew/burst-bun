// 发新版时玩家的浏览器：没变的不重下，下到一半断了、断网、网站新旧文件混着给，都得打得开
//   node tests/web/update.js <打好的网站> [更早的一版，已经带好 sw.js 的]
// 几份“新版”是在同一份包上改一个填空的字节做出来的，大小不变，照样能跑
const { chromium } = require('playwright');
const { execFileSync } = require('child_process');
const http = require('http'),
  fs = require('fs'),
  os = require('os'),
  path = require('path'),
  zlib = require('zlib'),
  crypto = require('crypto');

const [src, before] = process.argv.slice(2);
const root = fs.mkdtempSync(path.join(os.tmpdir(), 'update-'));
const BIG = ['index.js', 'index.wasm', 'pack.txt', 'base.txt', 'more.txt'];
const sum = (d) => crypto.createHash('sha256').update(d).digest('hex');
let bad = false;
const check = (ok, name, more = '') => {
  console.log(`${ok ? '过  ' : '没过'} 更新 ${name} ${more}`);
  if (!ok) bad = true;
};

// 找一个对齐用的空字节改掉：两个文件之间填的零，游戏不看
const nudge = (file, k) => {
  const d = Buffer.from(fs.readFileSync(file, 'latin1'), 'base64');
  const z = Buffer.alloc(8);
  let at = file.endsWith('pack.txt') ? 200 : 32;
  for (at = d.indexOf(z, at); (at + 8) % 16; at++);
  d[at + 7] = k;
  fs.writeFileSync(file, d.toString('base64'));
};
const make = (name, from, change = {}) => {
  const d = path.join(root, name);
  fs.cpSync(from, d, { recursive: true });
  for (const f in change) nudge(path.join(d, f), change[f]);
  execFileSync('python3', [path.join(__dirname, '../../tools/pages_site.py'), d]);
  return d;
};

(async () => {
  const A = make('a', src),
    B = make('b', src, { 'pack.txt': 1 }),
    C = make('c', src, { 'pack.txt': 2, 'base.txt': 1 }),
    D = make('d', src, { 'pack.txt': 3, 'base.txt': 1 });
  let site = before || A;
  let sent = {}; // 真发出去的内容，回“没变”的不算
  let stale = null; // 网站还没铺开：这个文件先拿旧版的应付
  let cut = null; // 这个文件头一回下到三成就断
  const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm' };
  const packed = {};
  const pack = (k, d) => (packed[k] = packed[k] || zlib.gzipSync(d, { level: 1 }));
  const socks = new Set();
  const srv = http.createServer((q, r) => {
    const n = q.url.split('?')[0].slice(1) || 'index.html';
    const from = stale && stale[0] === n ? stale[1] : site;
    let d;
    try {
      d = fs.readFileSync(path.join(from, n));
    } catch (e) {
      r.writeHead(404);
      return r.end();
    }
    const tag = `"${sum(d).slice(0, 16)}"`;
    const head = {
      'content-type': types[path.extname(n)] || 'application/octet-stream',
      'cache-control': 'public, max-age=0, must-revalidate',
      etag: tag,
    };
    if (q.headers['if-none-match'] === tag) {
      r.writeHead(304, head);
      return r.end();
    }
    sent[n] = (sent[n] || 0) + 1;
    d = pack(tag, d); // 和线上一样压着发，不然引擎太大，浏览器不留
    r.writeHead(200, { ...head, 'content-encoding': 'gzip', 'content-length': d.length });
    if (cut === n) {
      cut = null;
      return r.write(d.subarray(0, (d.length * 0.3) | 0), () => setTimeout(() => r.destroy(), 200));
    }
    r.end(d);
  });
  srv.on('connection', (s) => {
    socks.add(s);
    s.on('close', () => socks.delete(s));
  });
  await new Promise((f) => srv.listen(0, f));
  const port = srv.address().port,
    url = `http://localhost:${port}/`;
  const off = () => {
    srv.close();
    for (const s of socks) s.destroy();
  };
  const browser = await chromium.launch({
    args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'],
  });
  const cx = await browser.newContext({ viewport: { width: 390, height: 700 } });
  await cx.addInitScript(() => {
    const P = WebGL2RenderingContext.prototype;
    P.drawElementsInstanced = P.drawArraysInstanced = P.drawElements = P.drawArrays = () => {};
  });
  const p = await cx.newPage();
  const big = () => BIG.filter((n) => sent[n]).map((n) => n + (sent[n] > 1 ? `×${sent[n]}` : ''));
  // 开门了，第二份也到了
  const open = async (need = true) => {
    sent = {};
    await p.goto(url).catch(() => {});
    return p
      .waitForFunction(() => window.burstCame === 2 && !document.getElementById('load'), null, {
        timeout: need ? 40000 : 20000,
      })
      .then(
        () => true,
        () => false,
      );
  };
  const name = (d) => /const V = '(.+?)'/.exec(fs.readFileSync(path.join(d, 'sw.js'), 'utf8'))[1];
  // 后台脚本换成这一版的，存的每个大文件也都是这一版的
  const kept = async (d, ms = 25000) => {
    const want = name(d);
    let ok = false;
    for (const end = Date.now() + ms; !ok && Date.now() < end; await p.waitForTimeout(300))
      ok = await p.evaluate(async (want) => {
        const r = await navigator.serviceWorker.getRegistration();
        const k = (await caches.keys()).filter((n) => n.startsWith('bun-'));
        return !!(r && r.active && !r.installing && !r.waiting && k.join() === want);
      }, want);
    if (!ok) return '没换过来：' + (await p.evaluate(() => caches.keys())).join();
    const got = await p.evaluate(async (want) => {
      const c = await caches.open(want),
        o = {};
      for (const q of await c.keys()) {
        const h = await crypto.subtle.digest(
          'SHA-256',
          await (await c.match(q)).clone().arrayBuffer(),
        );
        const n = new URL(q.url).pathname.slice(1) || 'index.html';
        o[n] = [...new Uint8Array(h)].map((b) => b.toString(16).padStart(2, '0')).join('');
      }
      return o;
    }, want);
    const off = [...BIG, 'index.html'].filter(
      (n) => fs.existsSync(path.join(d, n)) && got[n] !== sum(fs.readFileSync(path.join(d, n))),
    );
    return off.length ? '存错了：' + off.join() : '';
  };
  const say = (s) => s || '';

  if (before) {
    check(await open(), '旧规则那版打得开');
    let k = await kept(before);
    check(!k, '旧规则那版存好了', k);
    site = A;
    check(await open(), '从旧规则换到新规则，打得开', big().join());
    k = await kept(A);
    check(!k, '换到新规则，存的都对', say(k));
    check(!big().some((n) => n.includes('×')), '换规则那次每个文件最多下一遍', big().join());
  } else {
    check((await open()) && big().length === BIG.length, '第一次来，全下', big().join());
    const k = await kept(A);
    check(!k, '第一次来，存好了', k);
    check(!big().some((n) => n.includes('×')), '第一次来，没有下两遍', big().join());
  }
  check((await open()) && !big().length, '没更新，一个大文件都不下', big().join());

  site = B;
  check(await open(), '只改了程序，打得开');
  let k = await kept(B);
  check(!k, '只改了程序，存的都对', k);
  check(big().join() === 'pack.txt', '只改了程序，只下程序那份', big().join());

  // 新版铺到一半：网页是新的，图片那份还是旧的，大小一样，页面看不出来
  site = C;
  stale = ['base.txt', B];
  check(await open(), '网站新旧混着给，打得开');
  k = await kept(C, 9000);
  check(/没换过来/.test(k), '混着给的不收', k);
  stale = null;
  check(await open(), '网站铺开以后，打得开');
  k = await kept(C);
  check(!k, '铺开以后存的都对', k);

  site = D;
  cut = 'pack.txt';
  check(await open(), '下到一半断了，自己刷新接着来', big().join());
  k = await kept(D);
  check(!k, '断过一次，存的都对', k);
  check(
    !big().some((n) => /wasm|base|more|js/.test(n)),
    '断过一次，没变的还是不重下',
    big().join(),
  );

  // 新版有毛病，退回以前那版：浏览器里装着的是新版的后台脚本
  site = before || B;
  check(await open(), '退回旧版，打得开', big().join());
  k = await kept(site);
  check(!k, '退回旧版，存的都对', k);

  off();
  check(await open(), '断网也打得开');
  await browser.close();
  fs.rmSync(root, { recursive: true, force: true });
  process.exit(bad ? 1 : 0);
})();
