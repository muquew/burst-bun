// 联机：两个真浏览器，一个开房一个进房，直连着打完一场。node tests/web/online.js <网站目录> <哪一段> [语言]
//   door 点链接进房的几种情形   nap 开房的切走发链接，网页停了、牵线的也睡了   lost 网页被收走、牵线的连不上、浏览器不能联机
//   play 手机开房、电脑点链接进来，换点心、换玩法、打完、再来一场   type 输房号进来，打到一半走人   shut 各种进不去
const { chromium } = require('playwright'),
  http = require('http'),
  fs = require('fs'),
  path = require('path');
const [, , root, part = 'play', lang = 'zh', mode = 0] = process.argv; // mode 是 main.gd 的 DUO 里第几种玩法
const table = fs
  .readFileSync(path.join(__dirname, '../../lang/text.txt'), 'utf8')
  .split('\n')
  .filter((l) => l && l[0] !== '#')
  .map((l) => l.split('|'));
const T = (k) => table.find((r) => r[0] === k)[table[0].indexOf(lang)];
let bad = 0;
const check = (ok, name, more = '') => {
  console.log(ok ? '过  ' : '没过', name, more);
  if (!ok) bad++;
};
const tidy = (s) => String(s).replace(/\s/g, '');
const wait = (ms) => new Promise((r) => setTimeout(r, ms));

(async () => {
  const { HEAD, Rooms, serve } = await import(path.join(__dirname, '../../server/rooms.js'));
  // 睡一觉：内存全没了，只剩存着的。没人说话十秒，Cloudflare 就是这样
  const box = new Map();
  let rooms;
  const nap = () => {
    for (const r of rooms?.all.values() || []) for (const f of r.wake) f?.(); // 挂着的都先放掉
    rooms = new Rooms({ save: (k, r) => (r ? box.set(k, structuredClone(r)) : box.delete(k)) });
    rooms.load(structuredClone([...box.values()]));
  };
  nap();
  let broken = false; // 牵线的出毛病：回一张网页，和 Cloudflare 超出额度时一样
  const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm' };
  // 牵线的单独开一处，和线上一样，跟游戏不是同一个网址
  const link = http
    .createServer(async (q, r) => {
      if (broken)
        return r.writeHead(429, { 'content-type': 'text/html' }).end('<title>1027</title>');
      let text = '';
      for await (const c of q) text += c;
      const o = await serve(rooms, q.method, q.url.slice(1), text, 'me');
      r.writeHead(o.status, HEAD).end(JSON.stringify(o.body));
    })
    .listen(0);
  let hold; // 有网页在这儿停着，回它一句才能接着动
  const srv = http
    .createServer((q, r) => {
      const u = q.url.split('?')[0];
      if (u === '/hold') return (hold = r);
      const f = u === '/' ? '/index.html' : u;
      fs.readFile(path.join(root, f), (e, d) => {
        // 联机照样连自己人：只把牵线的网址换成本机的
        if (f === '/index.html' && !e)
          d = String(d).replace(
            'https://link.muquew.com',
            `http://localhost:${link.address().port}`,
          );
        r.writeHead(e ? 404 : 200, {
          'content-type': types[path.extname(f)] || 'application/octet-stream',
        }).end(d);
      });
    })
    .listen(0);
  const base = `http://localhost:${srv.address().port}/`;
  const b = await chromium.launch({
    args: [
      '--use-gl=angle',
      '--use-angle=swiftshader',
      '--enable-unsafe-swiftshader',
      '--ignore-gpu-blocklist',
      '--disable-features=WebRtcHideLocalIpsWithMdns',
    ],
  });
  const seat = async (name, w, h, phone, at = '#old', first) => {
    const cx = await b.newContext({
      viewport: { width: w, height: h },
      hasTouch: phone,
      isMobile: phone,
      locale: { zh: 'zh-CN', en: 'en-US' }[lang],
      permissions: ['clipboard-read', 'clipboard-write'],
    });
    const p = await cx.newPage();
    p.on('pageerror', (e) => check(false, name + '报错', e.message));
    p.on('console', (m) => {
      // 故意弄坏时浏览器自己会记一笔，不算
      if (
        m.type() === 'error' &&
        !(/Failed to load resource/.test(m.text()) || (broken && /CORS/.test(m.text())))
      )
        check(false, name + '报错', m.text().slice(0, 300));
    });
    await p.addInitScript(() => {
      const P = WebGL2RenderingContext.prototype;
      if (!window.__draw)
        P.drawElementsInstanced = P.drawArraysInstanced = P.drawElements = P.drawArrays = () => {};
    });
    // 网页被系统收走时，它自己什么也来不及做
    await p.addInitScript(() =>
      addEventListener('pagehide', (e) => window.__killed && e.stopImmediatePropagation()),
    );
    if (first) await p.addInitScript(first);
    await p.goto(base + at);
    await p.waitForSelector('#load', { state: 'detached', timeout: 60000 });
    const me = {
      p,
      name,
      st: () => p.evaluate(() => window.__st),
      // 等到这样为止
      till: async (f, what, ms = 20000) => {
        const end = Date.now() + ms;
        let s;
        do {
          s = await me.st();
          if (s && f(s)) return s;
          await wait(80);
        } while (Date.now() < end);
        check(false, `${name}：等不到${what}`, JSON.stringify([s.screen, s.net, s.state, s.beat]));
        throw new Error('停');
      },
      // 同名的有几个时，nth 说点从上往下第几个
      hit: async (key, nth = 1) => {
        // 有字的按钮按字找，画着图的按它自己的代号找
        const names = [key, table.some((r) => r[0] === key) ? T(key) : key].map(tidy),
          is = (q) => names.includes(tidy(q[0]));
        const s = await me.till((s) => s.buttons.some(is), '按钮 ' + key);
        const q = s.buttons.filter(is).sort((x, y) => x[2] - y[2])[nth - 1];
        // 手机上画面转过九十度，点的地方也得跟着转
        const v = p.viewportSize(),
          spun = await p.evaluate(() => burstSpun());
        const [x, y] = spun
          ? [v.width * (1 - q[2]), v.height * q[1]]
          : [v.width * q[1], v.height * q[2]];
        phone ? await p.touchscreen.tap(x, y) : await p.mouse.click(x, y);
        await wait(250);
      },
    };
    return me;
  };
  const go = async (m) => {
    // 首页点一下就到联机页
    await m.hit('title.online');
    await m.till((s) => s.screen === 'room', '联机页');
  };
  const same = (x, y) => {
    const k = Object.keys(x.sum).filter((n) => n in y.sum);
    return [k.length, k.every((n) => x.sum[n] === y.sum[n])];
  };
  try {
    if (part === 'shut') {
      const a = await seat('电脑', 1280, 720, false);
      broken = true;
      await go(a);
      await a.hit('room.open');
      let s = await a.till((s) => s.net[5] === 'server', '说连不上');
      check(
        s.buttons.some((q) => q[0] === 'room.open'),
        '牵线的坏了：说一声，回到能重来的那页',
      );
      broken = false;
      await a.hit('room.enter');
      await a.till((s) => s.net[6], '输房号');
      for (const k of 'K7Q') await a.p.keyboard.press(k);
      await a.p.keyboard.press('Backspace');
      for (const k of 'Q3') await a.p.keyboard.press(k);
      s = await a.till((s) => s.net[5] === 'gone', '说没有这间房');
      check(s.net[1] === 'K7Q3', '键盘敲房号，敲错能退', s.net[1]);
      await a.hit('room.open');
      s = await a.till((s) => s.net[0] === 2, '房号');
      check(/^[A-Z346789]{4}$/.test(s.net[1]), '接着开房照样开得出', s.net[1]);
      const live = rooms.all.size;
      await a.hit('back');
      await a.till((s) => s.net[0] === 0, '退出来');
      await wait(400);
      check(live === 1 && !box.size, '退房，那边不留底');
      await a.hit('back');
      await a.till((s) => s.screen === 'title', '首页');
      return;
    }
    if (part === 'nap' || part === 'lost') {
      const a = await seat('手机', 390, 844, true);
      const open = async () => {
        await a.hit('room.open');
        return (await a.till((s) => s.net[0] === 2, '房号')).net[1];
      };
      const both = (c) =>
        Promise.all(
          [a, c].map((m) => m.till((s) => s.net[0] === 4 && s.screen === 'room', '连上')),
        );
      const part2 = async (c) => {
        await c.hit('back');
        await a.till((s) => s.net[0] === 0, '散了');
        await c.p.context().close();
      };
      // 切去别的应用，网页整个停住
      const live = async (on) => {
        if (on) return hold.end();
        hold = null;
        a.p
          .evaluate(() => {
            const x = new XMLHttpRequest();
            x.open('GET', 'hold', false);
            x.send();
          })
          .catch(() => {});
        while (!hold) await wait(30);
      };
      await go(a);
      let code = await open();
      if (part === 'nap') {
        // 手机切去发链接：网页整个停住，牵线的十秒没人理，也睡了
        await live(false);
        nap();
        let c = await seat('电脑', 1280, 720, false, '?room=' + code);
        await c.till((s) => s.net[0] === 3 && s.screen === 'room', '正在接');
        await wait(1500);
        check((await c.st()).net[0] === 3, '开房的还没回来，点链接的在等，没被赶出来');
        check((await c.p.evaluate(() => location.search)) === '?room=' + code, '房号还在网址上');
        nap();
        await live(true);
        await both(c);
        check(true, '开房的一回来，两边就连上了');
        check(!(await c.p.evaluate(() => location.search)), '进去了，房号从网址上抹掉');
        await part2(c);
        // 先在聊天软件里点开，又换浏览器打开
        code = await open();
        await live(false);
        nap();
        const x = await seat('聊天软件', 1280, 720, false, '?room=' + code);
        await x.till((s) => s.net[0] === 3, '正在接');
        c = await seat('电脑', 1280, 720, false, '?room=' + code);
        await wait(500);
        await c.p.reload();
        await c.p.waitForSelector('#load', { state: 'detached', timeout: 60000 });
        await c.till((s) => s.net[0] === 3, '刷新以后又在接');
        await live(true);
        await both(c);
        check((await x.st()).net[0] === 0, '点开两处，后来的那处进去了，前一处让开');
      } else {
        // 手机把网页收走了，回来是重新打开的：还在等那间房
        await a.p.evaluate(() => (window.__killed = 1));
        nap();
        await a.p.reload();
        await a.p.waitForSelector('#load', { state: 'detached', timeout: 60000 });
        const s = await a.till((s) => s.net[0] === 2, '接着等');
        check(s.net[1] === code && s.screen === 'room', '网页被收走又重开，还是那间房', s.net[1]);
        // 点链接的时候牵线的正好连不上
        broken = true;
        let c = await seat('电脑', 1280, 720, false, '?room=' + code);
        await c.till((s) => s.net[5] === 'server', '说连不上');
        broken = false;
        await c.hit('room.retry');
        await both(c);
        check(true, '没进成的那间，点一下就再进一次，不用重输');
        await part2(c);
        code = await open();
        c = await seat('电脑', 1280, 720, false, '?room=' + code, () => {
          delete window.RTCPeerConnection;
        });
        await wait(1500);
        check((await c.st()).screen === 'title', '不能联机的浏览器停在首页');
        check(
          (await c.p.evaluate(() => location.search)) === '?room=' + code,
          '链接还能拿去别处开',
        );
      }
      return;
    }
    const a = await seat('手机', 390, 844, true),
      c = await seat('电脑', 1280, 720, false);
    await go(a);
    await a.hit('room.open');
    let s = await a.till((s) => s.net[0] === 2, '房号');
    const code = s.net[1];
    if (part === 'play') {
      await a.hit('room.send');
      await wait(500);
      const text = await a.p.evaluate(() => navigator.clipboard.readText()).catch(() => '');
      check(text.includes('/?room=' + code), '发给朋友的话里带着链接', JSON.stringify(text));
      // 朋友点开链接：直接进房
      await c.p.goto('about:blank');
      await c.p.goto(base + '?room=' + code);
      await c.p.waitForSelector('#load', { state: 'detached', timeout: 60000 });
    } else if (part === 'door') {
      // 朋友那边游戏已经开着，又点了链接：只有网址后半截变了，网页不会重开
      await c.till((s) => s.screen === 'title', '首页');
      await c.p.evaluate((x) => (location.hash = x), code);
      await Promise.all([a, c].map((m) => m.till((s) => s.net[0] === 4, '连上')));
      check(true, '游戏开着时点链接，直接进房');
      await c.hit('back');
      await a.till((s) => s.net[0] === 0, '散了');
      await a.hit('room.open');
      s = await a.till((s) => s.net[0] === 2, '第二间房');
      // 点开链接时正巧在发新版，网页自己刷新了一次
      await c.p.goto(base + '?room=' + s.net[1], { waitUntil: 'commit' });
      await c.p.waitForFunction(() => window.burstFresh);
      await Promise.all([c.p.waitForNavigation(), c.p.evaluate(() => burstFresh())]);
      await c.p.waitForSelector('#load', { state: 'detached', timeout: 60000 });
      await Promise.all([a, c].map((m) => m.till((s) => s.net[0] === 4, '连上')));
      check(true, '进门前刷新过一次，还是进得了那间房');
      // 开房的切去别的应用，进房的那边看得见一句，不会干等
      const hide = (on) =>
        a.p.evaluate((on) => {
          Object.defineProperty(document, 'hidden', { value: on, configurable: true });
          document.dispatchEvent(new Event('visibilitychange'));
        }, on);
      await hide(true);
      await c.till((s) => s.net[8] === true, '知道他切出去了');
      await hide(false);
      await c.till((s) => s.net[8] === false, '知道他回来了');
      check(true, '一边切出去、切回来，另一边都知道');
      await c.p.reload();
      await c.p.waitForSelector('#load', { state: 'detached', timeout: 60000 });
      await wait(1500);
      check((await c.st()).screen === 'title', '进过以后自己再刷新，就回首页，不会一直去敲门');
      return;
    } else {
      await go(c);
      await c.hit('room.enter');
      for (const k of code) await c.hit(k);
    }
    await Promise.all(
      [a, c].map((m) => m.till((s) => s.net[0] === 4 && s.screen === 'room', '连上')),
    );
    check(true, '两边连上了，都在房间里');
    check(!(await c.p.evaluate(() => location.search + location.hash)), '房号从网址上抹掉了');
    await wait(1200);
    s = [await a.st(), await c.st()];
    check(s[0].net[2] === 0 && s[1].net[2] === 1, '开房的坐左边，进来的坐右边');
    check(s[0].net[3] < 0.2, '量得出延迟', Math.round(s[0].net[3] * 1000) + ' 毫秒');
    // 换点心、换场地
    await c.hit('p13');
    await a.hit('p15');
    for (let i = 0; i < 9 && (await a.st()).net[7] !== +mode; i++) await a.hit('right', 1);
    await c.till((s) => s.net[7] === +mode, '对面换好玩法');
    await wait(400);
    await a.hit('market.fight');
    await wait(300);
    check((await c.st()).net[4][0] === true, '一边按了开打，另一边看得见');
    await c.hit('market.fight');
    await Promise.all([a, c].map((m) => m.till((s) => s.state === 'fight', '开打', 30000)));
    await wait(1500);
    s = [await a.st(), await c.st()];
    check(s[0].land && s[1].land, '两边都是横的台面');
    check(await a.p.evaluate(() => burstSpun()), '手机竖着拿，画面自己横过来');
    if (+mode === 0) {
      // 真键盘走两步，两块屏幕上都要动
      const from = s[0].blobs[1];
      await c.p.keyboard.down('w');
      await wait(900);
      await c.p.keyboard.up('w');
      await wait(500);
      s = [await a.st(), await c.st()];
      check(
        s[0].blobs[1][1] < from[1] - 40,
        '电脑上按 W，手机上看见他往上走',
        [from[1], s[0].blobs[1][1]].map(Math.round).join(' → '),
      );
      // 开着中文输入法：有的浏览器 code 空着，有的只给一个 229
      const kb = await c.p.context().newCDPSession(c.p);
      const key = (type, more) => kb.send('Input.dispatchKeyEvent', { type, ...more });
      let y0 = s[0].blobs[1][1];
      const S = { windowsVirtualKeyCode: 83, key: 's' };
      await key('rawKeyDown', S);
      await wait(500);
      await key('keyUp', S);
      await wait(300);
      s = [await a.st(), await c.st()];
      check(
        s[0].blobs[1][1] > y0 + 40,
        '键码空着的 S 也走得动',
        [y0, s[0].blobs[1][1]].map(Math.round).join(' → '),
      );
      y0 = s[0].blobs[1][1];
      await key('rawKeyDown', { windowsVirtualKeyCode: 229, key: 'Process' });
      await wait(400);
      const hint = (await c.st()).hint;
      check(hint === T('tip.ime'), '认不出来的键，提醒切成英文', hint);
      await key('keyUp', { windowsVirtualKeyCode: 87, key: 'w' });
      await wait(400);
      s = [await a.st(), await c.st()];
      check(
        s[0].blobs[1][1] < y0 - 5,
        '松开时才认得出的，补走一步',
        [y0, s[0].blobs[1][1]].map(Math.round).join(' → '),
      );
      check(/\d/.test(s[1].dial), '延迟写在角上', s[1].dial);
      // 真手指按住蓄力
      const cdp = await a.p.context().newCDPSession(a.p);
      const m0 = s[1].blobs[0][3];
      await cdp.send('Input.dispatchTouchEvent', {
        type: 'touchStart',
        touchPoints: [{ x: 120, y: 700, id: 1 }],
      });
      await wait(500);
      s = await c.st();
      check(
        m0 < 0 && s.blobs[0][3] > 0,
        '手机上按住蓄力，电脑上看得见',
        JSON.stringify([m0, s.blobs[0][3]]),
      );
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
      // 点开暂停也停不下来
      await c.p.keyboard.press('Escape');
      await wait(700);
      const t0 = (await a.st()).beat;
      await wait(700);
      check((await a.st()).beat > t0 + 15, '一边点开暂停，另一边照样在打');
      await c.p.keyboard.press('Escape');
    }
    if (part === 'type') {
      // 切走四秒再回来：网页整个停住，对面等着，回来接着打
      const freeze = c.p.evaluate(() => {
        const e = Date.now() + 4000;
        while (Date.now() < e);
      });
      await wait(3000);
      const t1 = (await a.st()).beat;
      await wait(500);
      s = await a.st();
      check(s.state === 'fight' && s.beat === t1, '一边卡住不动，另一边停下来等');
      await freeze;
      await wait(1500);
      s = [await a.st(), await c.st()];
      check(s[0].beat > t1 + 30 && same(...s)[1], '回来以后接着打，还是对得上', s[0].beat - t1);
      // 打到一半关掉网页
      await c.p.close();
      s = await a.till((s) => s.screen === 'room' && s.net[0] === 0, '说对面走了', 40000);
      check(s.net[5] === 'left', '对面关了网页，这边收场并说明', s.net[5]);
      check(!(await a.p.evaluate(() => burstSpun())), '回到房间页，屏幕转回来');
      return;
    }
    for (const m of [a, c]) await m.p.evaluate(() => (window.__bot = 1));
    let most = 0;
    const end = Date.now() + 55000;
    for (;;) {
      s = [await a.st(), await c.st()];
      const [n, ok] = s[0].round === s[1].round ? same(...s) : [0, true];
      if (!ok) {
        check(false, '两边算出来不一样');
        break;
      }
      most = Math.max(most, n);
      if ((s[0].screen === 'result' && s[1].screen === 'result') || Date.now() > end) break;
      await wait(150);
    }
    check(most > 3, '一路对账都对得上', most + ' 回');
    if ([1, 2].includes(+mode) && s[0].screen === 'fight') return; // 一起扛没个完，抢丸子常要打一分多钟
    check(
      s[0].screen === 'result' && s[1].screen === 'result',
      '两边都打完了',
      JSON.stringify([s[0].wins, s[0].round, s[0].beat]),
    );
    check(
      s[0].w === s[1].w && String(s[0].wins) === String(s[1].wins),
      '谁赢了，两边说的一样',
      JSON.stringify([s[0].w, s[0].wins, s[1].wins]),
    );
    // 再来一场
    await a.hit('word.again');
    await c.hit('word.again');
    await Promise.all(
      [a, c].map((m) => m.till((s) => s.state === 'fight' && s.beat > 60, '再来一场', 30000)),
    );
    s = [await a.st(), await c.st()];
    check(same(...s)[1], '再来一场，还是对得上');
  } catch (e) {
    if (e.message !== '停') throw e;
  } finally {
    await b.close();
    srv.close();
    link.close();
    srv.closeAllConnections?.();
    console.log(`== 联机 ${part} ${lang} ${bad ? '没过' : '过了'}`);
    process.exit(bad ? 1 : 0);
  }
})();
