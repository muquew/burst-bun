// 平台版：装作放在别家网站的小框里，照玩家的样子走一遍：node tests/web/portal.js <网站目录> <itch|crazy> <pc|phone> [zh|en]
// 外面的网页和游戏不在同一个网址下，除了文件全名别的一律不给，也不替我们压缩：平台上就是这样
// 要用装了探头的包，平时用 tests/web/run.sh 一次跑全部
const { chromium } = require('playwright'),
  http = require('http'),
  fs = require('fs'),
  path = require('path');
const [, , root, host, on, lang = 'en'] = process.argv,
  pc = on === 'pc',
  W = pc ? 1100 : 390,
  H = pc ? 760 : 844,
  box = pc ? [800, 450] : [390, 700]; // 800x450 是 CrazyGames 最小的那种框

const table = fs
    .readFileSync(path.join(__dirname, '../../lang/text.txt'), 'utf8')
    .split('\n')
    .filter((l) => l && l[0] !== '#')
    .map((l) => l.split('|')),
  T = (k) => table.find((r) => r[0] === k)[table[0].indexOf(lang)].replace(/\\n/g, '\n'),
  same = (a, b) => a.replace(/\s/g, '') === b.replace(/\s/g, '');
const out = [];
let bad = false;
const check = (ok, name, more = '') => {
  out.push(`${ok ? '过  ' : '没过'} ${name} ${more}`);
  if (!ok) bad = true;
};

(async () => {
  const types = { '.html': 'text/html', '.js': 'text/javascript' };
  let hash = host === 'crazy' ? '' : '#old'; // CrazyGames 那边先看看头一回来的人
  let trick = false; // 游戏包下到三成就不动了
  const game = http
    .createServer((q, r) => {
      const u = q.url.split('?')[0].replace('/g/7/', '');
      const f = path.join(root, u);
      if (!u || !fs.existsSync(f)) return (r.writeHead(403), r.end());
      const d = fs.readFileSync(f);
      const head = { 'content-type': types[path.extname(u)] || 'application/octet-stream' };
      // itch.io 认得出压好的文件，会告诉浏览器先解开；CrazyGames 那份照原样给
      if (host === 'itch' && d[0] === 31 && d[1] === 139) head['content-encoding'] = 'gzip';
      r.writeHead(200, head);
      if (trick && u === 'pack.bin') {
        trick = false;
        return void r.write(d.subarray(0, d.length * 0.3));
      }
      r.end(d);
    })
    .listen(0);
  const shop = http
    .createServer((q, r) => {
      r.writeHead(200, { 'content-type': 'text/html' });
      r.end(`<!doctype html><meta name="viewport" content="width=device-width"><body style="margin:0;height:3000px">
<iframe id="g" src="http://127.0.0.1:${game.address().port}/g/7/index.html${hash}" allow="autoplay; fullscreen; gamepad"
style="border:0;display:block;width:${box[0]}px;height:${box[1]}px"></iframe><button id="else">别处</button>`);
    })
    .listen(0);
  const browser = await chromium.launch({
    args: [
      '--use-gl=angle',
      '--use-angle=swiftshader',
      '--enable-unsafe-swiftshader',
      '--ignore-gpu-blocklist',
    ],
  });
  const cx = await browser.newContext({
    viewport: { width: W, height: H },
    hasTouch: !pc,
    isMobile: !pc,
    locale: { zh: 'zh-CN', en: 'en-US' }[lang],
  });
  const p = await cx.newPage(),
    errors = [],
    away = [];
  const wait = (ms) => p.waitForTimeout(ms);
  p.on('pageerror', (e) => errors.push(e.message));
  p.on('console', (m) => m.type() === 'error' && errors.push(m.text().slice(0, 260)));
  p.on('request', (q) => {
    if (!/^(http:\/\/(127\.0\.0\.1|localhost):|data:|blob:)/.test(q.url())) away.push(q.url());
  });
  cx.on('page', (n) => away.push('新窗口 ' + n.url()));
  // 不看画面时就不画，只跑逻辑；要截图就设 DRAW=1
  await p.addInitScript(
    ([draw, old]) => {
      if (old) delete window.DecompressionStream; // 老 Safari 没有这个，得自己解压
      if (draw) return;
      const P = WebGL2RenderingContext.prototype;
      P.drawElementsInstanced = P.drawArraysInstanced = P.drawElements = P.drawArrays = () => {};
    },
    [!!process.env.DRAW, on === 'phone'],
  );
  let f;
  const open = async () => {
    const t = Date.now();
    await p.goto(`http://localhost:${shop.address().port}/`);
    f = p.frames().find((x) => x.url().includes('/g/7/'));
    for (let i = 0; !f && i < 50; i++) {
      await wait(100);
      f = p.frames().find((x) => x.url().includes('/g/7/'));
    }
    const up = () =>
      f.evaluate(() => !document.getElementById('load') && !!window.__st).catch(() => false);
    while (!(await up()) && Date.now() - t < 70000) await wait(200);
    await wait(700);
    return ((Date.now() - t) / 1000).toFixed(1) + ' 秒';
  };
  const st = () => f.evaluate(() => window.__st),
    has = async (t) => (await st()).buttons.some((b) => same(b[0], t)),
    tap = (x, y) => (pc ? p.mouse.click(x, y) : p.touchscreen.tap(x, y));
  const press = async (t) => {
    const s = await st(),
      b = s.buttons.find((b) => same(b[0], t));
    if (!b) throw new Error(`找不到按钮“${t}”，${s.screen} 页上有 ${s.buttons.map((b) => b[0])}`);
    await tap(b[1] * box[0], b[2] * box[1]);
    await wait(450);
  };
  const until = async (g, name, ms = 15000) => {
    for (const t = Date.now(); Date.now() - t < ms; await wait(60)) if (g(await st())) return;
    throw new Error('等不到：' + name);
  };
  const shot = async (n) => {
    if (process.env.DRAW)
      await p.screenshot({ path: `${process.env.DRAW}/${host}_${on}_${n}.png` });
  };
  try {
    const t = await open();
    check((await st()).screen === 'title', '小框里开得了门', t);
    check((await st()).lang === lang, '跟着浏览器的语言走');
    const full = await has('full');
    check(full === (host === 'itch'), host === 'itch' ? '有全屏键' : '没有全屏键');
    await shot('title');
    if (!hash) {
      await press(T('title.market'));
      await until((s) => s.mode === 'learn' && s.on, '教学', 8000);
      check(true, '点一下就玩上了');
      hash = '#old';
      await open();
    }
    await press('info');
    await until((s) => s.screen === 'about', '作者页');
    const left = (await st()).buttons.map((b) => b[0]);
    check(
      ![T('about.share'), T('about.say'), 'GitHub'].some((x) => left.some((y) => same(x, y))),
      '作者页没有往外走的按钮',
      left.join(' '),
    );
    await shot('about');
    await press('back');
    await press('gear');
    await press(T('set.move'));
    check(!(await has(T('move.file'))), '存档页不放“存成文件”');
    await shot('move');
    // 复制存档码：平台没给剪贴板的权限，也得有个法子
    await press(T('move.copy'));
    await wait(600);
    const asked = await f.evaluate(() => !!document.getElementById('ask'));
    check(asked || (await has(T('word.copied'))), '存档码拿得到', asked ? '亮出来自己复制' : '');
    if (asked) await f.evaluate(() => document.querySelector('#ask button').click());
    await wait(300);
    await press('back');
    if ((await st()).screen === 'options') await press('back');
    // 打一局
    await press(T('title.market'));
    await until((s) => s.screen === 'market', '夜市');
    await press((await has(T('market.fight'))) ? T('market.fight') : T('market.open'));
    await until((s) => s.on && s.state === 'fight', '开打');
    await shot('fight');
    const a = await st();
    if (pc) {
      await p.keyboard.down('KeyD');
      await wait(550);
      const b = await st();
      check(b.blobs[0][0] - a.blobs[0][0] > 30, '键盘走得动');
      // 按着键点到框外面去：人得停下，不能一直往墙上走
      await p.click('#else');
      await p.keyboard.up('KeyD');
      await wait(700);
      const c = await st();
      await wait(400);
      const d = await st();
      check(d.paused || Math.abs(d.blobs[0][0] - c.blobs[0][0]) < 12, '点到外面，人就停下');
      if (d.paused) await press(T('word.go_on'));
      await tap(box[0] / 2, 120);
      for (const k of ['Space', 'ArrowDown', 'PageDown']) await p.keyboard.press(k);
      await p.mouse.wheel(0, 400);
      await wait(300);
      check((await p.evaluate(() => scrollY)) === 0, '按空格、方向键、滚轮，外面的网页不跟着跑');
    } else {
      const cdp = await cx.newCDPSession(p),
        go = (type, x, y) =>
          cdp.send('Input.dispatchTouchEvent', {
            type,
            touchPoints: type === 'touchEnd' ? [] : [{ x, y, id: 1 }],
          }),
        [x, y] = [box[0] * 0.25, box[1] * 0.75];
      await go('touchStart', x, y);
      for (let k = 1; k < 7; k++) (await go('touchMove', x + k * 8, y), await wait(16));
      await wait(450);
      const b = await st();
      await go('touchEnd');
      check(b.blobs[0][0] - a.blobs[0][0] > 30, '手指拖得动');
      check((await p.evaluate(() => scrollY)) === 0, '拖摇杆时外面的网页不跟着跑');
    }
    // 存档：关掉再来还在
    await f.evaluate(() => (window.__earn = 123));
    await wait(500);
    const coin = (await st()).coin;
    await open();
    check(coin >= 123 && (await st()).coin === coin, '再打开，存档还在', coin);
    // 下到一半没动静：自己刷新一次就好
    trick = true;
    const slow = await open();
    check((await st()).screen === 'title', '下载卡住会自己重来', slow);
    // 无痕模式常不许嵌在别家网页里的游戏存东西：进度留不住，但得玩得起来
    await p.addInitScript(() => {
      const no = () => {
        throw new DOMException('不许存', 'SecurityError');
      };
      Object.defineProperty(window, 'localStorage', { get: no });
      IDBFactory.prototype.open = no;
    });
    const bare = await open();
    check((await st()).screen === 'title', '不许存东西也开得了门', bare);
    await press(T('title.market'));
    await until((s) => s.screen !== 'title', '点开始有反应');
    check(true, '不许存东西也能往下玩');
    check(away.length === 0, '没有往外面要过东西', away.join(' '));
  } catch (e) {
    check(false, '走完全程', e.message);
    await shot('bad');
  }
  const real = errors.filter((e) => !/favicon|403|Clipboard API|network error/.test(e));
  check(real.length === 0, '没有报错', real.slice(0, 4).join(' | '));
  console.log(`== 平台版 ${host} ${on} ${lang}\n` + out.join('\n'));
  await browser.close();
  game.close();
  shop.close();
  process.exit(bad ? 1 : 0);
})();
