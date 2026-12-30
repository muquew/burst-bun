// 在真浏览器里照着界面上的按钮走一遍：node tests/web/flow.js <网站目录> <宽> <高> <流程> [语言] [开关]
// 按钮按 lang/text.txt 的键来找，所以哪种语言都能跑。平时用 tests/web/run.sh 一次跑全部
const { chromium } = require('playwright'),
  http = require('http'),
  fs = require('fs'),
  path = require('path');
const [, , root, W0, H0, flow, lang = 'zh', hash = ''] = process.argv,
  W = +W0,
  H = +H0,
  pc = flow.startsWith('pc'),
  port = H > W;

const table = fs
  .readFileSync(path.join(__dirname, '../../lang/text.txt'), 'utf8')
  .split('\n')
  .filter((l) => l && l[0] !== '#')
  .map((l) => l.split('|'));
let col = table[0].indexOf(lang);
const T = (key) => {
  const row = table.find((r) => r[0] === key);
  if (!row) throw new Error('词条表里没有 ' + key);
  return row[col].replace(/\\n/g, '\n');
};
const same = (a, b) => a.replace(/\s/g, '') === b.replace(/\s/g, '');

const out = [];
let bad = false;
const check = (ok, name, more = '') => {
  out.push(`${ok ? '过  ' : '没过'} ${name} ${more}`);
  if (!ok) bad = true;
};

(async () => {
  const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm' };
  let cut = null; // 哪个文件下到三成就断线，试加载失败用
  let trick = null; // 头一份游戏包出一回岔子：still 下到三成就不动了，short 少一截
  let stall = 0; // 第二份游戏包：1 下到四成就停住，2 下到四成断线
  const srv = http
    .createServer((q, r) => {
      const u = q.url === '/' ? '/index.html' : q.url.split('?')[0];
      fs.readFile(path.join(root, u), (e, d) => {
        r.writeHead(e ? 404 : 200, {
          'content-type': types[path.extname(u)] || 'application/octet-stream',
          ...(cut && !e ? { 'content-length': d.length } : {}),
        });
        if (trick && u === '/pack.txt') {
          const s = trick === 'still';
          trick = null;
          r.write(d.subarray(0, (d.length * 0.3) & ~3));
          return s ? undefined : r.end();
        }
        if (stall && u === '/more.txt') {
          r.write(d.subarray(0, d.length * 0.4));
          const t = setInterval(() => {
            if (stall === 1) return;
            clearInterval(t);
            stall ? r.destroy() : r.end(d.subarray(d.length * 0.4));
          }, 50);
          return;
        }
        if (!cut || !/pack|wasm/.test(u)) return r.end(d);
        let i = 0;
        const n = (d.length / 15) | 0;
        const t = setInterval(() => {
          if (u.includes(cut) && i > d.length * 0.3) return (clearInterval(t), r.destroy());
          r.write(d.subarray(i, (i += n)));
          if (i >= d.length) (clearInterval(t), r.end());
        }, 100);
      });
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
    ...(['pic', 'auto'].includes(flow) ? { deviceScaleFactor: 3 } : {}),
    isMobile: !pc,
    locale: { zh: 'zh-CN', en: 'en-US' }[lang] || lang,
    permissions: ['clipboard-read', 'clipboard-write'],
  });
  const p = await cx.newPage(),
    errors = [],
    said = [];
  const wait = (ms) => p.waitForTimeout(ms);
  p.on('pageerror', (e) => errors.push(e.message));
  p.on('console', (m) => m.type() === 'error' && errors.push(m.text().slice(0, 260)));
  // 没有显卡的机器上画面很慢。不看画面时就不画，只跑逻辑；要截图就设 DRAW=1
  if (!process.env.DRAW)
    await p.addInitScript(() => {
      const P = WebGL2RenderingContext.prototype;
      P.drawElementsInstanced = P.drawArraysInstanced = P.drawElements = P.drawArrays = () => {};
    });
  // 装成一块真显卡：画布的点数超过 __cut，每帧就要多等一次屏幕刷新
  if (flow === 'auto')
    await p.addInitScript(() => {
      const P = WebGL2RenderingContext.prototype,
        get = P.getParameter,
        raf = window.requestAnimationFrame.bind(window);
      P.getParameter = function (k) {
        return k === 37446 || k === 7937 ? 'Adreno (TM) 730' : get.call(this, k);
      };
      window.__cut = +(localStorage.__cut || 1.9e6);
      window.requestAnimationFrame = (cb) => {
        const c = document.getElementById('canvas');
        return raf(c && c.width * c.height > __cut ? () => raf(cb) : cb);
      };
    });
  if (flow === 'nofull')
    await p.addInitScript(() => {
      Object.defineProperty(Document.prototype, 'fullscreenEnabled', { get: () => false });
    });
  // 加载时页面说过的话都记下来
  await p.addInitScript(() => {
    window.__said = [];
    new MutationObserver(() => {
      const s = document.getElementById('say');
      if (s && s.textContent && !__said.includes(s.textContent)) __said.push(s.textContent);
    }).observe(document, { childList: true, subtree: true, characterData: true });
  });
  const open = async (again) => {
    again ? await p.reload() : await p.goto(`http://127.0.0.1:${srv.address().port}/#${hash}`);
    await p.waitForSelector('#load', { state: 'detached', timeout: 60000 });
    await wait(1200);
    said.splice(0, 99, ...(await p.evaluate(() => __said)));
  };
  await open();

  const cdp = await cx.newCDPSession(p),
    st = () => p.evaluate(() => window.__st);
  const touch = (type, pts) =>
    cdp.send('Input.dispatchTouchEvent', {
      type,
      touchPoints: pts.map(([x, y, id]) => ({ x, y, id })),
    });
  // 一根一根地按和抬。上面那个办法少报一根并不会抬起来，要到 touchEnd 才一起抬
  const finger = (type, id, x, y) =>
    p.evaluate(
      ([type, id, x, y]) => {
        const c = document.getElementById('canvas');
        const t = new Touch({ identifier: id, target: c, clientX: x, clientY: y });
        window.__f = (window.__f || []).filter((o) => o.identifier !== id);
        if (type !== 'touchend') __f.push(t);
        const touches = { touches: __f, targetTouches: __f, changedTouches: [t] };
        c.dispatchEvent(new TouchEvent(type, { bubbles: true, cancelable: true, ...touches }));
      },
      [type, id, x, y],
    );
  // 按了“转屏”以后画面是斜着画的，按钮实际在哪得跟着换算
  let spun = false;
  const spot = (x, y) => (spun ? [(1 - y) * W, x * H] : [x * W, y * H]);
  const tap = (x, y) => (pc ? p.mouse.click(x, y) : p.touchscreen.tap(x, y));
  const has = async (t) => (await st()).buttons.some((b) => same(b[0], t));
  const press = async (t) => {
    // 按写着这句话的按钮；图标按钮用它的名字，比如 back、gear
    const s = await st(),
      b = s.buttons.find((b) => same(b[0], t));
    if (!b)
      throw new Error(
        `找不到按钮“${t}”，${s.screen} 页上有 ${s.buttons.map((b) => b[0]).join(' / ')}`,
      );
    await tap(...spot(b[1], b[2]));
    await wait(450);
  };
  const until = async (f, name, ms = 15000) => {
    for (const t = Date.now(); Date.now() - t < ms;) {
      const s = await st();
      if (s && f(s)) return s;
      await wait(60);
    }
    const s = await st();
    throw new Error(
      `等不到：${name}，停在 ${s.screen}，按钮有 ${s.buttons.map((b) => b[0]).join(' / ')}`,
    );
  };
  const on = (page, name) =>
    until((s) => s.screen === page, name, 4000).then(
      () => check(true, name),
      (e) => check(false, name, e.message),
    );
  const fighting = () => until((s) => s.on && s.state === 'fight', '开打');
  const leave = async () => {
    await press('pause');
    await until((s) => s.paused, '暂停');
    await press((await has(T('word.back'))) ? T('word.back') : T('pause.quit'));
    await wait(500);
  };

  const swap = hash.includes('swap'),
    L = [W * (swap ? 0.75 : 0.25), H * 0.75],
    R = [W * (swap ? 0.25 : 0.75), H * 0.75];
  const went = (a, b, i, d, name) => {
    const v = [b.blobs[i][0] - a.blobs[i][0], b.blobs[i][1] - a.blobs[i][1]];
    check(v[0] * d[0] + v[1] * d[1] > 30, name, v.map((x) => x.toFixed(0)).join(','));
  };
  const drag = async (name, i, from, d) => {
    const a = await st();
    await touch('touchStart', [[...from, 1]]);
    for (let k = 1; k < 7; k++) {
      await touch('touchMove', [[from[0] + d[0] * k * 8, from[1] + d[1] * k * 8, 1]]);
      await wait(16);
    }
    await wait(420);
    const b = await st();
    await touch('touchEnd', []);
    await wait(250);
    went(a, b, i, d, name);
  };
  const hold = async (name, i, key, d) => {
    const a = await st();
    await p.keyboard.down(key);
    await wait(550);
    const b = await st();
    await p.keyboard.up(key);
    await wait(200);
    went(a, b, i, d, name);
  };
  const shoot = async (name, i, from, d) => {
    await touch('touchStart', [[...from, 2]]);
    for (let k = 1; k < 5; k++) {
      await touch('touchMove', [[from[0] + d[0] * k * 9, from[1] + d[1] * k * 9, 2]]);
      await wait(20);
    }
    await wait(500);
    const m = await st();
    await touch('touchEnd', []);
    await wait(200);
    check(m.blobs[i][3] > 0.3, name, '蓄到 ' + m.blobs[i][3].toFixed(2));
  };
  const go = async () => {
    // 机器忙的时候页面还没换完，先等两种开打的按钮随便哪个出来
    const names = [T('market.fight'), T('market.open')];
    const s = await until(
      (s) => names.some((n) => s.buttons.some((b) => same(b[0], n))),
      '开打的按钮',
    );
    await press(names.find((n) => s.buttons.some((b) => same(b[0], n))));
  };

  const flows = {
    async first() {
      // 头一回玩：开场、教学、夜市
      await press(T('title.market'));
      await on('story', '头一次玩先看开场');
      for (let i = 0; i < 40 && (await st()).screen === 'story'; i++) {
        await tap(W / 2, H / 2);
        await wait(350);
      }
      await until((s) => s.mode === 'learn' && s.on, '教学');
      check(true, '接着进教学');
      await drag('教学里往上走', 0, L, [0, -1]);
      await drag('教学里往右走', 0, L, [1, 0]);
      // 拇指最顺手的那一片都是开炮的地方，不能按着按着就退出教学了
      for (const at of [
        [W - 30, H - 40],
        [W - 60, H - 90],
        [W * 0.8, H * 0.6],
      ]) {
        await touch('touchStart', [[...at, 1]]);
        await wait(450);
        const s = await st();
        check(
          s.screen === 'fight' && s.blobs[0][3] > 0,
          '右下角按住是蓄力',
          at.map(Math.round) + '',
        );
        await touch('touchEnd', []);
        await wait(300);
      }
      check((await st()).mode === 'learn', '还在教学里');
      await press('skip');
      await on('market', '跳过后到夜市');
      await flows.solo();
    },
    async solo() {
      // 手机上打一关
      if ((await st()).screen !== 'market') await press(T('title.market'));
      await until((s) => s.screen === 'market', '夜市');
      await go();
      await fighting();
      await drag('往右', 0, L, [1, 0]);
      await drag('往左', 0, L, [-1, 0]);
      await drag('往下', 0, L, [0, 1]);
      await drag('往上', 0, L, [0, -1]);
      await shoot('开炮', 0, R, [0, -1]);
      await leave();
      await on('market', '暂停后回夜市');
    },
    async games() {
      // 压秤、传炮仗、滚锅：两个人都动得了，退得出
      await flows.duo(['scale', 'bomb', 'ring']);
    },
    async duo(kinds = ['duel', 'ball', 'coop']) {
      // 一块屏幕两个人，每种玩法都来一局
      for (const k of kinds) {
        await press(T('title.versus'));
        await press('mode');
        await press(k);
        await press(T('market.fight'));
        await fighting();
        const A = port ? [W / 2, H * 0.82] : [W * 0.25, H * 0.7],
          B = port ? [W / 2, H * 0.18] : [W * 0.75, H * 0.7];
        await drag(k + ' 一号', 0, A, port ? [0, -1] : [1, 0]);
        await wait(900); // 一号松手那一炮会顶二号一下，等它过去
        await drag(k + ' 二号', 1, B, port ? [0, 1] : [-1, 0]);
        if (k === 'duel') {
          // 我正按着，对方的手指按过界，不能抢走我的摇杆，也不能替我开炮
          const over = port ? [W / 2 + 40, H * 0.56] : [W * 0.44, H * 0.6];
          await finger('touchstart', 1, ...A);
          await wait(250);
          const mine = (await st()).base;
          await finger('touchstart', 2, ...over);
          await wait(200);
          const held = (await st()).base;
          await finger('touchend', 2, ...over);
          await wait(200);
          const left = await st();
          await finger('touchend', 1, ...A);
          await wait(300);
          const same2 = (a, b) => a.length && b.length && a[0] === b[0] && a[1] === b[1];
          check(same2(mine, held), '过界的手指抢不走摇杆', held + '');
          check(
            same2(mine, left.base) && left.blobs[0][3] >= 0,
            '它抬起来也不会替我开炮',
            left.base + ' 蓄到 ' + left.blobs[0][3],
          );
          // 反过来，过界的先按着，我一按还是我的
          await touch('touchStart', [[...over, 1]]);
          await wait(200);
          await touch('touchStart', [
            [...over, 1],
            [...A, 2],
          ]);
          await wait(200);
          check(same2(mine, (await st()).base), '过界的占着时，我一按就拿回来');
          await touch('touchEnd', []);
          await wait(300);
          // 我抬手开炮了，过界那根还按着、还在抖，也轮不到它
          await finger('touchstart', 1, ...A);
          await finger('touchstart', 2, ...over);
          await wait(200);
          await finger('touchend', 1, ...A);
          await finger('touchmove', 2, over[0] + 3, over[1] + 3);
          await wait(200);
          check(!(await st()).base.length, '我抬手后，过界的也不会接着按');
          await finger('touchend', 2, ...over);
          await wait(200);
          // 换手：另一根按在靠中线一点的地方，抬起原来那根，新的不动也得接上
          const next = port ? [W * 0.7, H * 0.7] : [W * 0.3, H * 0.5];
          await finger('touchstart', 1, ...A);
          await finger('touchstart', 2, ...next);
          await wait(200);
          await finger('touchend', 1, ...A);
          await wait(200);
          const now = await st();
          check(
            now.base.length && Math.hypot(now.base[0] * W - next[0], now.base[1] * H - next[1]) < 3,
            '换一根手指，不动也接得上',
            now.base + '',
          );
          check(now.blobs[0][3] > 0, '换手时蓄的力不丢', now.blobs[0][3]);
          await finger('touchend', 2, ...next);
          await wait(300);
        }
        await leave();
        await until((s) => s.screen !== 'fight', '回去');
        if ((await st()).screen === 'versus') await press('back');
        await wait(400);
      }
    },
    async two() {
      // 一块屏幕两个人，每人两根手指：走的时候不蓄力，另一只手按住才蓄
      await press(T('title.versus'));
      await press('rival');
      await press(T('versus.one'));
      check(await has(T('versus.two')), '换成两根手指');
      await press(T('market.fight'));
      if (process.env.DRAW) {
        await wait(5200);
        await p.screenshot({ path: process.env.DRAW });
      }
      await fighting();
      const at = port
        ? [
            [0.25, 0.8],
            [0.75, 0.8],
            [0.75, 0.2],
            [0.25, 0.2],
          ]
        : [
            [0.12, 0.7],
            [0.38, 0.7],
            [0.62, 0.7],
            [0.88, 0.7],
          ];
      const [m1, f1, m2, f2] = at.map(([x, y]) => [x * W, y * H]),
        d = port ? [0, -1] : [1, 0],
        go = async (k, more) => {
          const step = (q) => [
            [m1[0] + (d[0] * k * q) / 8, m1[1] + (d[1] * k * q) / 8, 1],
            [m2[0] - (d[0] * k * q) / 8, m2[1] - (d[1] * k * q) / 8, 2],
            ...more,
          ];
          await touch('touchStart', step(0));
          for (let q = 1; q < 9; q++) {
            await touch('touchMove', step(q));
            await wait(30);
          }
          await wait(300);
          return st();
        };
      const a = await st(),
        b = await go(45, []);
      went(a, b, 0, d, '一号走');
      went(a, b, 1, [-d[0], -d[1]], '二号走');
      check(
        b.blobs.every((x) => x[3] < 0),
        '光走不蓄力',
        b.blobs.map((x) => x[3]) + '',
      );
      const c = await go(45, [
        [...f1, 3],
        [...f2, 4],
      ]);
      check(
        c.blobs.every((x) => x[3] > 0.05),
        '另一只手按住才蓄',
        c.blobs.map((x) => x[3]) + '',
      );
      await touch('touchEnd', []);
      await wait(300);
      check(
        (await st()).blobs.every((x) => x[3] < 0),
        '松手就打出去',
      );
      await leave();
      await on('versus', '回切磋');
    },
    async spar() {
      // 切磋换成电脑陪
      await press(T('title.versus'));
      for (const k of ['mode', 'rival', 'bun', 'table']) {
        await press(k);
        const card = { mode: 'ring', rival: 'cpu4', bun: 'p13', table: 'arena3' }[k];
        check(await has(card), '切磋页翻到 ' + k);
      }
      await press('rival');
      await press('cpu1');
      check(!(await has(T('versus.one'))), '对手换成电脑，就不问用几根手指');
      await press(T('market.fight'));
      await fighting();
      await drag('往右', 0, L, [1, 0]);
      await shoot('开炮', 0, R, [0, -1]);
      const a = await st();
      let far = 0; // 他也许绕一圈又回来，所以看最远走到哪
      for (let i = 0; i < 8; i++) {
        await wait(250);
        const b = await st();
        far = Math.max(
          far,
          Math.hypot(a.blobs[1][0] - b.blobs[1][0], a.blobs[1][1] - b.blobs[1][1]),
        );
      }
      check(far > 20, '电脑自己会动');
      await leave();
      await on('versus', '回切磋');
    },
    async pages() {
      // 每一页都进得去、退得出
      await press(T('title.shelf'));
      await on('book', '点心谱');
      await press('tale');
      await on('story', '重看故事');
      await press('skip');
      await wait(900);
      await on('book', '看完回点心谱');
      await press(T('book.hats'));
      await on('closet', '行头');
      await press(T('wall.feats'));
      await on('wall', '成就');
      await press(T('wall.stats'));
      await press(T('title.book'));
      await on('book', '页签来回翻');
      await press(T('wall.stats'));
      await press('back');
      await on('title', '哪一页退回去都是标题');
      await press('gear');
      await on('options', '设置');
      await press('back');
      await on('title', '回标题');
      // 作者页：手机弹系统的分享面板，没弹出来就复制；仓库开在新窗口，不让开就复制网址
      await press('info');
      await on('about', '作者页');
      const clip = () => p.evaluate(() => navigator.clipboard.readText());
      await p.evaluate(() => {
        navigator.share = async (o) => void (window.__sent = o);
      });
      await press(T('about.share'));
      const sent = await p.evaluate(() => window.__sent);
      check(sent && /^https:/.test(sent.url) && sent.text === T('about.text'), '弹出分享面板');
      await p.evaluate(() => {
        navigator.share = () => Promise.reject(new Error('没弹出来'));
      });
      await press(T('about.share'));
      await wait(700);
      check((await clip()).includes(sent.url) && (await has(T('word.copied'))), '没弹出来就复制');
      await p.evaluate(() => (window.open = (u) => ((window.__went = u), {})));
      await press('GitHub');
      check(
        (await p.evaluate(() => window.__went)) === 'https://github.com/muquew/burst-bun',
        '开仓库',
      );
      await p.evaluate(() => (window.open = () => null));
      await press(T('about.say'));
      await wait(700);
      check((await clip()).endsWith('/issues'), '新窗口打不开就复制网址', await clip());
      await press('back');
      await on('title', '作者页回标题');
      await press(T('title.feast'));
      await on('feast', '流水席');
      await press(T('feast.start'));
      await until((s) => ['pick', 'fight'].includes(s.screen), '开席', 5000);
      check(true, '开席');
    },
    async pc() {
      // 键盘走、鼠标打
      await press(T('title.market'));
      await until((s) => s.screen === 'market', '夜市');
      await go();
      await fighting();
      await hold('D 往右', 0, 'KeyD', [1, 0]);
      await hold('A 往左', 0, 'KeyA', [-1, 0]);
      await hold('S 往下', 0, 'KeyS', [0, 1]);
      await hold('W 往上', 0, 'KeyW', [0, -1]);
      await p.mouse.move(W * 0.8, H * 0.5);
      await p.mouse.down();
      await wait(500);
      const m = await st();
      await p.mouse.up();
      check(m.blobs[0][3] > 0.3, '鼠标蓄力', m.blobs[0][3].toFixed(2));
      await p.keyboard.press('Escape');
      await wait(400);
      check((await st()).paused, 'Esc 暂停');
      await p.keyboard.press('Escape');
      await wait(400);
      check(!(await st()).paused, '再按继续');
    },
    async tuck() {
      // 手机收炮：开炮的拇指滑到“收”，炮不打、肉还在，抬手也不会打出去
      await press(T('title.market'));
      await go();
      await fighting();
      check(!(await st()).tuck.length, '没按着的时候没有“收”');
      let n = 0;
      for (let k = 0; k < 8 && n < 2; k++) {
        const a = [R[0], R[1] + 40];
        await finger('touchstart', 2, ...a);
        const s = await until((s) => s.blobs[0][3] > 0.35, '蓄力', 4000);
        const b = spot(...s.tuck);
        for (const f of [0.35, 0.7, 1]) {
          await finger('touchmove', 2, a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f);
          await wait(16);
        }
        await wait(180);
        const m = await st();
        if (m.state !== 'fight') break;
        const got = m.blobs[0][3] >= 0.8; // 赶巧接住了一炮，这回不算
        if (!got && m.blobs[0][3] < 0 && m.blobs[0][2] >= s.blobs[0][2] - 0.01) n++;
        else if (!got) check(false, '滑到“收”就收炮', JSON.stringify([s.blobs[0], m.blobs[0]]));
        await finger('touchend', 2, ...b);
        await wait(160);
        const e = await st();
        if (!got)
          check(
            e.blobs[0][2] >= s.blobs[0][2] - 0.01,
            '收了再抬手，不开炮',
            JSON.stringify([s.blobs[0], m.blobs[0], e.blobs[0]]),
          );
        await wait(600);
      }
      check(n >= 2, '滑到“收”就收炮，肉一点没少', n);
    },
    async pctuck() {
      // 电脑收炮：左键蓄着点右键，空格蓄着按 E
      await press(T('title.market'));
      await go();
      await fighting();
      const menu = await p.evaluate(() => {
        const e = new MouseEvent('contextmenu', { bubbles: true, cancelable: true });
        document.getElementById('canvas').dispatchEvent(e);
        return e.defaultPrevented;
      });
      check(menu, '点右键不弹浏览器的菜单');
      await p.mouse.move(W * 0.8, H * 0.5);
      const ways = [
        ['右键', () => p.mouse.down(), () => p.mouse.up(), { button: 'right' }],
        ['E', () => p.keyboard.down('Space'), () => p.keyboard.up('Space'), 'KeyE'],
      ];
      for (const [name, down, up, key] of ways) {
        let ok = false;
        for (let k = 0; k < 4 && !ok; k++) {
          await down();
          const s = await until((s) => s.blobs[0][3] > 0.35, '蓄力', 4000);
          if (key.button) await p.mouse.click(W * 0.8, H * 0.5, key);
          else await p.keyboard.press(key, { delay: 40 });
          await wait(180);
          const m = await st();
          await up();
          await wait(160);
          const e = await st();
          ok = m.blobs[0][3] < 0 && e.blobs[0][2] >= s.blobs[0][2] - 0.01;
          await wait(600);
        }
        check(ok, name + '收炮，炮没打出去');
      }
    },
    async pcduo() {
      // 一副键盘两个人
      await press(T('title.versus'));
      await press(T('market.fight'));
      await fighting();
      await hold('一号往右', 0, 'KeyD', [1, 0]);
      await hold('二号往左', 1, 'ArrowLeft', [-1, 0]);
      await hold('一号往下', 0, 'KeyS', [0, 1]);
      await hold('二号往上', 1, 'ArrowUp', [0, -1]);
    },
    // 浏览器不让网页全屏：按钮照样在，点了说清楚怎么办
    async nofull() {
      await press('full');
      check(await has(T('word.ok')), '说了为什么不能全屏');
      await press(T('word.ok'));
      check(!(await has(T('word.ok'))) && (await st()).screen === 'title', '点了就收起来');
    },
    async pcfull() {
      // 全屏时弹框还能用；复制不上时把码亮出来
      await press('gear');
      await press('full');
      await wait(700);
      check(
        await p.evaluate(() => document.fullscreenElement === document.documentElement),
        '进全屏',
      );
      await press(T('set.move'));
      await press(T('move.paste'));
      await wait(400);
      check(
        await p.evaluate(() => {
          const r = document.querySelector('#ask textarea').getBoundingClientRect(),
            e = document.elementFromPoint(r.x + r.width / 2, r.y + r.height / 2);
          return !!e && e.id === 'code' && !!document.fullscreenElement;
        }),
        '贴码框盖在全屏画面上',
      );
      await p.keyboard.press('Escape');
      await wait(500);
      check(
        await p.evaluate(() => !document.getElementById('ask') && !window.burstAsking),
        'Esc 关掉框',
      );
      await p.evaluate(() => {
        navigator.clipboard.writeText = () => Promise.reject(new Error('no'));
        document.execCommand = () => false;
      });
      await press(T('move.copy'));
      await wait(900);
      check(
        await p.evaluate(() => {
          const t = document.querySelector('#ask textarea');
          return !!t && t.value.startsWith('BUN1.') && t.readOnly;
        }),
        '复制不上就把码亮出来',
      );
    },
    async auto() {
      // 画质选“自动”：显卡画不完就少画些点；少画也不管用，就换回最清楚的
      const size = () =>
        p.evaluate(() => {
          const c = document.getElementById('canvas');
          return +((c.width * c.height) / 1e6).toFixed(2);
        });
      const full = +((W * H * 9) / 1e6).toFixed(2);
      check((await size()) === full, '一上来就照屏幕最清楚的画', `${await size()} / ${full}`);
      await wait(11000);
      const less = await size();
      check(less > 1.2 && less < 1.9, '显卡跟不上，少画一些', less + ' 百万个点');
      await wait(5000);
      check((await size()) === less, '跟得上了就不再降', (await size()) + '');
      await open(true);
      check((await size()) === less, '刷新后不用重新试', (await size()) + '');
      await p.evaluate(() => {
        localStorage.__cut = 1;
        localStorage.removeItem('burstFine');
      });
      await open(true);
      let low = 99;
      for (let i = 0; i < 36; i++) {
        low = Math.min(low, await size());
        await wait(500);
      }
      check(low < full, '省电时只有 30 帧，先少画些试试', low + '');
      check((await size()) === full, '不管用，换回最清楚的', (await size()) + '');
    },
    async turn() {
      // 手机锁着方向，也能在游戏里把画面转过来；转过去以后，手指按哪还是哪
      const other = port ? 'land' : 'port';
      const whole = async (name) => {
        const r = await p.evaluate(() => {
          const c = document.getElementById('canvas'),
            r = c.getBoundingClientRect();
          return [r.x, r.y, r.width, r.height, c.width, c.height].map(Math.round);
        });
        const s = await st();
        check(
          r[0] === 0 && r[1] === 0 && r[2] === W && r[3] === H && r[4] > r[5] === !s.port,
          name + '，铺满整块屏',
          r + '',
        );
        return s;
      };
      // 画面里的横竖换成屏幕上的横竖
      const d = ([x, y]) => (spun ? [-y, x] : [x, y]);
      const walk = async (name) => {
        const now = await st(),
          l = now.port ? [0.25, 0.75] : [0.2, 0.7];
        for (const [n, v] of [
          ['右', [1, 0]],
          ['上', [0, -1]],
          ['左', [-1, 0]],
        ]) {
          const a = await st();
          const q = spot(...l),
            w = d(v);
          await touch('touchStart', [[...q, 1]]);
          for (let k = 1; k < 6; k++)
            await touch('touchMove', [[q[0] + w[0] * k * 9, q[1] + w[1] * k * 9, 1]]);
          await wait(420);
          const b = await st();
          await touch('touchEnd', []);
          await wait(250);
          went(a, b, 0, v, name + '往' + n);
        }
      };
      await whole('一开始');
      await press('turn');
      await wait(500);
      spun = true;
      let s = await whole('转过来');
      check(s.port !== port, '画面换了方向');
      await press(T('title.market'));
      await on('market', '转过来以后按钮点得中');
      await go();
      await fighting();
      await walk('转着打，');
      await press('pause');
      await until((s) => s.paused, '暂停');
      await press('turn');
      await wait(500);
      spun = false;
      s = await whole('暂停时转回去');
      check(s.port === port && s.paused, '还停着', s.port + '');
      await press(T('word.go_on'));
      await until((s) => !s.paused && s.on, '接着打');
      await walk('转回来，');
      await press('pause');
      await until((s) => s.paused, '暂停');
      await press('turn');
      await wait(300);
      spun = true;
      await press(T('pause.quit'));
      await wait(500);
      await open(true);
      s = await whole('刷新后还是转着的');
      check(s.port !== port, '记得转过');
      // 真把手机转过去了，画面跟着手机，不会再歪着
      await p.setViewportSize({ width: H, height: W });
      await wait(900);
      const r = await p.evaluate(() => {
        const r = document.getElementById('canvas').getBoundingClientRect();
        return [r.x, r.y, r.width, r.height].map(Math.round) + ' ' + burstSpun();
      });
      check(r === `0,0,${H},${W} false`, '手机真转过来，画面就是正的', r + ' ' + other);
    },
    async thumb() {
      // 真手指的毛病：拇指滚动、系统吞掉抬手
      await press(T('title.market'));
      await go();
      await fighting();
      const off = async () => {
        const s = await st(),
          f = [s.blobs[1][0] - s.blobs[0][0], s.blobs[1][1] - s.blobs[0][1]],
          n = Math.hypot(...f);
        return { cos: (f[0] * s.aim[0] + f[1] * s.aim[1]) / n, f: f.map((x) => x / n), s };
      };
      await touch('touchStart', [[...R, 1]]);
      await wait(250);
      let q = await off();
      check(q.cos > 0.75, '按住就自动瞄', q.cos.toFixed(2));
      const back = (k) => [[R[0] - q.f[0] * k, R[1] - q.f[1] * k, 1]];
      await touch('touchMove', back(8));
      await touch('touchMove', back(16));
      await wait(250);
      q = await off();
      check(q.cos > 0.75, '拇指滚了一点，还是自动瞄', q.cos.toFixed(2));
      await touch('touchMove', back(30));
      await touch('touchMove', back(48));
      await wait(200);
      q = await off();
      check(q.cos < -0.5, '拖出去才是自己瞄', q.cos.toFixed(2));
      await touch('touchEnd', []);
      await wait(400);
      // 手指被系统手势拿走，页面收不到抬手。再碰一下屏幕，就不该接着走
      await finger('touchstart', 1, ...L);
      await finger('touchmove', 1, L[0] + 40, L[1]);
      await wait(200);
      check((await st()).base.length, '正走着');
      await p.evaluate(() => (window.__f = []));
      await finger('touchstart', 2, ...R);
      await wait(200);
      check(!(await st()).base.length, '抬手没收到，再碰屏幕就不走了');
      await finger('touchend', 2, ...R);
      await wait(200);
      await leave();
    },
    async pcpause() {
      // 没在标题页点全屏，打到一半暂停也能点
      const full = () => p.evaluate(() => !!document.fullscreenElement);
      await press(T('title.versus'));
      check(await has('full'), '切磋页有全屏键');
      await press(T('market.fight'));
      await fighting();
      await press('pause');
      await until((s) => s.paused, '暂停');
      await press('full');
      await wait(900);
      check(await full(), '暂停页进全屏');
      check(await has('unfull'), '图标换成退出全屏');
      check((await st()).paused, '还停着');
      await press('unfull');
      await wait(900);
      check(!(await full()), '再点一下退出来');
    },
    async keys() {
      // “怎么玩”那一页：标题上和暂停时都翻得开，看完回到原来的地方
      await press('help');
      await on('keys', '标题上翻开怎么玩');
      check(await has(T('set.learn')), '再学一遍在这儿');
      for (const d of ['key', 'hand', 'pad', 'rule']) await press(T('keys.' + d));
      await press('back');
      await on('title', '回标题');
      await press(T('title.versus'));
      await press(T('market.fight'));
      await fighting();
      await press('pause');
      await until((s) => s.paused, '暂停');
      await press(T('keys.title'));
      check(await has(T('keys.pad')), '暂停时翻开怎么玩');
      check(!(await has(T('set.learn'))), '打着的时候不能再学一遍');
      await press('back');
      check((await has(T('word.go_on'))) && (await st()).paused, '看完还停着');
      await press(T('word.go_on'));
      await until((s) => !s.paused && s.state === 'fight', '接着打');
      check(true, '接着打');
    },
    async pctab() {
      // 只用键盘：Tab 一个个走，焦点不出去；弹框里也只在框里绕
      const at = async () => (await st()).hand,
        home = () => p.evaluate(() => document.activeElement.id === 'canvas'),
        tap = async (k) => (await p.keyboard.press(k), await wait(200));
      await tap('Tab');
      check(same((await at())[0], T('title.market')), '头一下 Tab 停在夜市上', (await at())[0]);
      const n = (await st()).buttons.length,
        been = [];
      for (let i = 0; i < n; i++) (been.push((await at()).slice(1, 3).join()), await tap('Tab'));
      check(
        new Set(been).size === n && been[0] === (await at()).slice(1, 3).join(),
        '标题页走一圈',
        n,
      );
      check(await home(), '焦点一直在游戏里');
      await tap('Shift+Tab');
      check((await at())[0] === 'full', '倒着走一格', (await at())[0]);
      // 设置：左右键调档位
      while ((await at())[0] !== 'gear') await tap('Shift+Tab');
      await tap('Enter');
      await on('options', '回车打开设置');
      check((await at())[0].includes('Language'), '停在头一项', (await at())[0]);
      const other = lang === 'zh' ? 'en' : 'zh';
      await tap(lang === 'zh' ? 'ArrowRight' : 'ArrowLeft');
      check((await st()).lang === other, '左右键换语言');
      await tap(lang === 'zh' ? 'ArrowLeft' : 'ArrowRight');
      check((await st()).lang === lang, '换回来');
      // 贴存档码的框
      while (!same((await at())[0], T('set.move'))) await tap('Tab');
      await tap('Enter');
      await on('move', '存档备份');
      while (!same((await at())[0], T('move.paste'))) await tap('Tab');
      await tap('Enter');
      await p.waitForSelector('#ask textarea');
      const box = [];
      for (let i = 0; i < 5; i++) {
        box.push(
          await p.evaluate(() => document.activeElement.textContent || document.activeElement.id),
        );
        await tap('Tab');
      }
      check(
        box[0] === 'code' && box[4] === 'code' && new Set(box).size === 4,
        '弹框里 Tab 绕圈',
        box.join(),
      );
      await tap('Escape');
      check(!(await p.$('#ask')) && (await home()), 'Esc 关掉，焦点回到游戏');
      await tap('Escape');
      await tap('Escape');
      await on('title', 'Esc 一路退回标题');
      // 打着的时候按 Tab，焦点也不能跑
      while (!same((await at())[0], T('title.market'))) await tap('Tab');
      await tap('Enter');
      await on('market', '夜市');
      const spot = (await st()).at[0];
      await tap('PageUp');
      check((await st()).at[0] === Math.max(0, spot - 1), 'PageUp 换摊');
      // 手柄：浏览器里插一个假的
      await p.evaluate(() => {
        const b = [...Array(17)].map(() => ({ pressed: false, value: 0 }));
        window.__pad = {
          id: 'pad',
          index: 0,
          connected: true,
          mapping: 'standard',
          axes: [0, 0, 0, 0],
          buttons: b,
        };
        navigator.getGamepads = () => [window.__pad];
        dispatchEvent(Object.assign(new Event('gamepadconnected'), { gamepad: window.__pad }));
      });
      const push = async (k, ms = 90) => {
        const set = (v) =>
          p.evaluate(([k, v]) => (__pad.buttons[k] = { pressed: !!v, value: v }), [k, v]);
        await set(1);
        await wait(ms);
        await set(0);
        await wait(250);
      };
      await wait(400);
      await push(1);
      await on('title', '手柄 B 返回');
      while (!same((await at())[0], T('title.market'))) await tap('Tab');
      await push(15);
      check(same((await at())[0], T('title.feast')), '十字键走一格', (await at())[0]);
      await push(15, 900);
      check(same((await at())[0], T('title.shelf')), '按住不放连着走', (await at())[0]);
      await push(0);
      await on('book', '手柄 A 按下');
      await push(5);
      await on('closet', 'RB 翻页签');
      await push(4);
      await on('book', 'LB 翻回来');
      // 门还没开就按 Tab，焦点也不能跑出去
      await p.reload();
      const out = await p.evaluate(async () => {
        const r = [];
        addEventListener('keydown', (e) => setTimeout(() => r.push(e.defaultPrevented)));
        window.__keys = r;
        return !!document.getElementById('load');
      });
      for (let i = 0; i < 4; i++) await tap('Tab');
      const kept = await p.evaluate(() => window.__keys);
      check(
        out && kept.length > 2 && kept.every(Boolean) && (await home()),
        '开门前按 Tab 也不跳走',
        kept.join(),
      );
    },
    async cook() {
      // 老秘技：电脑用方向键和 B、A，手机往八个方向划，再点冒出来的 B、A
      const way = 'ududlrlr',
        key = {
          u: 'ArrowUp',
          d: 'ArrowDown',
          l: 'ArrowLeft',
          r: 'ArrowRight',
          b: 'KeyB',
          a: 'KeyA',
        },
        to = { u: [0, -1], d: [0, 1], l: [-1, 0], r: [1, 0] };
      const coin = (await st()).coin;
      if (pc) {
        for (const k of way + 'baba') {
          await p.keyboard.press(key[k]);
          await wait(90);
        }
      } else {
        for (const k of way) {
          const a = [W / 2, H * 0.42];
          await touch('touchStart', [[...a, 1]]);
          for (let i = 1; i < 5; i++) {
            await touch('touchMove', [[a[0] + to[k][0] * i * 22, a[1] + to[k][1] * i * 22, 1]]);
            await wait(16);
          }
          await touch('touchEnd', []);
          await wait(120);
        }
        check((await has('B')) && (await has('A')), '划对了冒出 B、A');
        for (const k of 'BABA') await press(k);
      }
      await wait(500);
      await on('cook', '进后厨');
      await press('rich');
      await wait(300);
      check((await st()).coin > coin + 1000, '铜板管够', (await st()).coin);
      await open(true);
      check((await st()).coin === coin, '刷新后还是原来的进度', (await st()).coin);
      check(await has('cook'), '标题页多了后厨的入口');
      await press('cook');
      await on('cook', '点它就能再进');
      await press(T('cook.shut'));
      await on('title', '收起入口，回标题');
      check(!(await has('cook')), '标题页上没有入口了');
      await open(true);
      check(!(await has('cook')), '刷新后也没有');
    },
    async pccook() {
      await flows.cook();
    },
    async move() {
      // 存档搬家
      await press('gear');
      await press(T('set.move'));
      await press(T('move.copy'));
      await wait(600);
      check(await has(T('word.copied')), '复制');
      const code = await p.evaluate(() => navigator.clipboard.readText());
      check(code.startsWith('BUN1.'), '剪贴板里是存档码');
      await press(T('move.paste'));
      await p.waitForSelector('#ask');
      if (process.env.DRAW) await p.screenshot({ path: process.env.DRAW });
      check((await p.textContent('#ask label')) === T('web.paste'), '弹框说的是这种语言');
      await p.keyboard.type('wasd');
      check((await p.inputValue('#ask textarea')) === 'wasd', '框里能打字');
      await p.fill('#ask textarea', 'nonsense');
      await p.click('#ask button:last-child');
      await wait(700);
      check(!(await has(T('move.yes'))), '乱码不认');
      await press(T('move.paste'));
      await p.fill('#ask textarea', code);
      await p.click('#ask button:last-child');
      await wait(700);
      await press(T('move.yes'));
      await on('title', '换好回标题');
      check(await p.evaluate(() => document.activeElement.id === 'canvas'), '焦点回到画布');
    },
    async keep() {
      // 存档丢不丢：存完马上关、开两个页面、文件坏了、清空了反悔、存成文件再读回来
      const coin = (q) => q.evaluate(() => window.__st.coin);
      const earn = async (q, n) => {
        await q.evaluate((n) => (window.__earn = n), n);
        await q.waitForFunction(() => window.__earn === 0);
      };
      const more = async () => {
        const q = await cx.newPage();
        await q.goto(p.url());
        await q.waitForSelector('#load', { state: 'detached', timeout: 60000 });
        await q.waitForFunction(() => window.__st);
        await q.waitForTimeout(500);
        return q;
      };
      await earn(p, 100);
      const b = await more();
      check((await coin(b)) === 100, '刚存完，另一处马上读得到', await coin(b));
      check((await p.textContent('#ask p')) === T('web.away'), '旧页面停下来让位');
      await earn(b, 50);
      await p.evaluate(() => (window.__earn = 1));
      await b.close();
      await p.bringToFront();
      await wait(500);
      await p.keyboard.press('Escape');
      await p.keyboard.press('Escape');
      check(await p.isVisible('#ask p'), '按 Esc 也关不掉');
      await p.click('#ask button');
      await p.waitForTimeout(500);
      await p.waitForSelector('#load', { state: 'detached', timeout: 60000 });
      await p.waitForFunction(() => window.__st);
      check((await coin(p)) === 150, '点一下接回来，是新的那份', await coin(p));
      // 引擎存的文件只剩一半
      const cut = () =>
        new Promise((ok) => {
          const r = indexedDB.open('/userfs');
          r.onsuccess = () => {
            const t = r.result.transaction('FILE_DATA', 'readwrite');
            t.objectStore('FILE_DATA').openCursor().onsuccess = (e) => {
              const c = e.target.result;
              if (!c) return;
              if (/save\.cfg/.test(c.key))
                c.update({ ...c.value, contents: c.value.contents.slice(0, 40) });
              c.continue();
            };
            t.oncomplete = () => ok(r.result.close());
          };
        });
      await p.evaluate(cut);
      await open(true);
      check((await coin(p)) === 150, '文件坏了，靠浏览器里那份读回来', await coin(p));
      // 反过来，浏览器里那份坏了，靠文件
      await earn(p, 10);
      await wait(1500);
      await p.evaluate(() => (localStorage.burstSave = '999|BUN1.9.坏的.1'));
      await open(true);
      check((await coin(p)) === 160, '浏览器里那份坏了，靠文件', await coin(p));
      await earn(p, 10);
      check(!(await p.$('#ask')), '坏过之后照样能存');
      // 存成文件
      await press('gear');
      await press(T('set.move'));
      if (process.env.DRAW) await p.screenshot({ path: process.env.DRAW });
      const [got] = await Promise.all([p.waitForEvent('download'), press(T('move.file'))]);
      const name = got.suggestedFilename(),
        text = fs.readFileSync(await got.path(), 'utf8');
      check(/\d{4}-\d\d-\d\d\.txt$/.test(name) && text.startsWith('BUN1.'), '存成文件', name);
      await wait(400);
      check(await has(T('move.filed')), '说一声存好了');
      // 清空，再反悔
      await press('back');
      await press(T('set.wipe'));
      await press(T('set.wipe.sure'));
      check((await coin(p)) === 0, '清空');
      await press(T('set.move'));
      await press(T('move.was'));
      await press(T('move.yes'));
      check((await coin(p)) === 170, '反悔换回来', await coin(p));
      // 从文件读
      await press('gear');
      await press(T('set.wipe'));
      await press(T('set.wipe.sure'));
      await press(T('set.move'));
      await press(T('move.paste'));
      const [pick] = await Promise.all([p.waitForEvent('filechooser'), p.click('#ask .file')]);
      await pick.setFiles({ name, mimeType: 'text/plain', buffer: Buffer.from(text) });
      await wait(700);
      await press(T('move.yes'));
      check((await coin(p)) === 170, '从文件读回来', await coin(p));
    },
    async rough() {
      // 不顺的时候：断网、存不进去、切到别的应用、触屏外接键盘、两个页面一起开
      const coin = () => p.evaluate(() => window.__st.coin);
      const earn = async (n) => {
        await p.evaluate((n) => (window.__earn = n), n);
        await p.waitForFunction(() => window.__earn === 0, null, { timeout: 5000 });
      };
      const url = p.url();
      // 切走：浏览器不再给画面，也不再走计时器，得当场就停
      await press(T('title.market'));
      await go();
      await fighting();
      await p.keyboard.down('KeyA');
      await wait(300);
      await p.evaluate(() => {
        Object.defineProperty(document, 'hidden', { value: true, configurable: true });
        document.dispatchEvent(new Event('visibilitychange'));
        delete document.hidden;
      });
      await wait(200);
      check((await st()).paused, '一切走就暂停');
      await press(T('word.go_on'));
      await wait(200);
      const x = (await st()).blobs[0];
      await wait(600);
      const y = (await st()).blobs[0];
      check(x[0] - y[0] < 30, '回来后没松开的键不算按着', x + ' → ' + y);
      await p.keyboard.up('KeyA');
      // 触屏上点过一下，外接键盘的空格还得能用
      await tap(...R);
      await wait(200);
      await p.keyboard.down('Space');
      await wait(400);
      check((await st()).blobs[0][3] > 0, '点过屏幕，空格照样蓄力', (await st()).blobs[0][3]);
      await p.keyboard.up('Space');
      await leave();
      await on('market', '回夜市');
      // 同一个网址下别的东西把浏览器这一格占满了
      await earn(100);
      await p.evaluate(() => {
        for (let s = 'x'.repeat(1 << 20), k = 0; s.length;)
          try {
            localStorage['fill' + k] = s;
            k++;
          } catch (e) {
            s = s.slice(0, s.length >> 1);
          }
      });
      for (const n of [100000, 1000000, 10000000]) await earn(n);
      await wait(200);
      check(!(await p.$('#ask')) && (await coin()) === 11100100, '占满了照样能存', await coin());
      await wait(1500);
      await open(true);
      check((await coin()) === 11100100, '刷新后还在', await coin());
      await p.evaluate(() => localStorage.clear());
      // 两个页面一起开，只留一个
      await p.goto('about:blank');
      const two = await Promise.all([0, 1].map(() => cx.newPage()));
      await Promise.all(two.map((q) => q.goto(url)));
      await two[0].waitForTimeout(9000);
      const on2 = await Promise.all(
        two.map((q) => q.evaluate(() => !!window.__st && !document.querySelector('#ask'))),
      );
      check(on2.filter(Boolean).length === 1, '两个一起开，只停一个', on2 + '');
      for (const q of two) await q.close();
      // 哪儿都不让存：进来就说
      const shut = await browser.newContext({ locale: lang === 'zh' ? 'zh-CN' : 'en-US' });
      await shut.addInitScript(() => {
        const no = {
          get: () => {
            throw new Error('不让用');
          },
        };
        Object.defineProperty(window, 'localStorage', no);
        Object.defineProperty(window, 'indexedDB', { get: () => undefined });
      });
      const q = await shut.newPage();
      await q.goto(url);
      await q.waitForSelector('#load', { state: 'detached', timeout: 60000 });
      await q.waitForFunction(() => window.__st);
      await q.waitForTimeout(500);
      check(await q.evaluate(() => window.__st.loose), '不让存的浏览器认得出来');
      await shut.close();
      errors.length = 0; // 不让存的报错是故意弄出来的
    },
    async trip() {
      const url = p.url();
      // 开门前出岔子：先自己刷新一次，不行再说一声，不能停在半路
      for (const f of ['pack', 'wasm']) {
        cut = f;
        const q = await browser.newPage({ locale: lang === 'zh' ? 'zh-CN' : 'en-US' });
        await q.goto(url);
        let s = '';
        for (let i = 0; i < 40 && !/刷新|[Rr]efresh/.test(s); i++) {
          await q.waitForTimeout(500);
          s = await q.evaluate(() => document.getElementById('say')?.textContent).catch(() => '');
        }
        const again = await q.evaluate(() => sessionStorage.burstAgain);
        check(again === '1' && /刷新|[Rr]efresh/.test(s), f + ' 老断线，自己刷过一次才说', s);
        await q.close();
      }
      cut = null;
      // 只出一回岔子的，自己刷新一次就好
      await Promise.all(
        ['short', 'still'].map(async (k, i) => {
          await wait(i * 4000);
          trick = k;
          const q = await browser.newPage({ locale: lang === 'zh' ? 'zh-CN' : 'en-US' });
          await q.goto(url);
          const ok = await q
            .waitForSelector('#load', { state: 'detached', timeout: 60000 })
            .then(() => q.waitForFunction(() => window.__st, null, { timeout: 9000 }))
            .then(
              () => true,
              () => false,
            );
          check(ok && !trick, { short: '新旧对不上', still: '下到一半不动了' }[k] + '，自己好');
          await q.close();
        }),
      );
      errors.length = 0; // 断线的报错是故意弄出来的
    },
    async pic() {
      // 画质三档；帧率怎么选都不动清晰度
      const size = () => p.evaluate(() => document.getElementById('canvas').width);
      await press('gear');
      const pics = [];
      for (const i of [0, 1, 2]) {
        await cell(T('set.pic'), i, 3, 158);
        await wait(400);
        pics.push(await size());
      }
      const real = await p.evaluate(() => innerWidth * 3);
      check(pics[0] < pics[1] && pics[1] < pics[2], '画质三档画的点数不同', pics + '');
      check(Math.abs(pics[2] - real) < 4, '高清画满整块屏', `${pics[2]} / ${real}`);
      await cell(T('set.cap'), 1, 6, 146);
      await wait(500);
      check((await size()) === pics[2], '换帧率不动清晰度', (await size()) + '');
      await cell(T('set.cap'), 0, 6, 146);
      await cell(T('set.pic'), 1, 3, 158);
      check((await size()) === pics[1], '调回自动', (await size()) + '');
      await open(true);
      check((await size()) === pics[1], '刷新后还是这一档', (await size()) + '');
    },
    async stick() {
      // 摇杆三种：固定、随手、跟随
      const near = (a, b) => Math.hypot((a[0] - b[0]) * W, (a[1] - b[1]) * H) < 4;
      const rest = async (from, to) => {
        // 按下、拖到、量底座和走的方向，再松手
        const a = await st();
        await touch('touchStart', [[...from, 1]]);
        await wait(150);
        const first = await st();
        for (let k = 1; k < 7; k++) {
          await touch('touchMove', [
            [from[0] + ((to[0] - from[0]) * k) / 6, from[1] + ((to[1] - from[1]) * k) / 6, 1],
          ]);
          await wait(16);
        }
        await wait(420);
        const b = await st();
        await touch('touchEnd', []);
        await wait(250);
        return { a, first: first.base, last: b.base, b };
      };
      const set = async (i) => {
        await press('gear');
        await cell(T('set.stick'), i, 3, 158);
      };
      const play = async () => {
        await press(T('title.market'));
        await until((s) => s.screen === 'market', '夜市');
        await go();
        await fighting();
      };
      const home = async () => {
        await leave();
        await until((s) => s.screen === 'market', '回夜市');
        await press('back');
        await until((s) => s.screen === 'title', '回标题');
      };

      await set(0);
      await on('place', '选固定，先摆位置');
      const old = (await st()).spot,
        want = [swap ? 0.7 : 0.3, 0.7];
      await touch('touchStart', [[old[0] * W, old[1] * H, 1]]);
      for (let k = 1; k < 7; k++) {
        await touch('touchMove', [
          [
            (old[0] + ((want[0] - old[0]) * k) / 6) * W,
            (old[1] + ((want[1] - old[1]) * k) / 6) * H,
            1,
          ],
        ]);
        await wait(30);
      }
      await touch('touchEnd', []);
      await wait(200);
      check(near((await st()).spot, want), '拖到哪就是哪', (await st()).spot + '');
      await press(T('place.done'));
      await on('options', '摆好回设置');

      await press('back');

      await play();
      const C = [want[0] * W, want[1] * H];
      let r = await rest([C[0] + 6, C[1]], [C[0] + 60, C[1]]);
      check(near(r.first, want) && near(r.last, want), '固定：底座不动', r.last + '');
      went(r.a, r.b, 0, [1, 0], '固定：往右');
      // 按在离底座老远的地方，也按“手指在底座哪一边”来走
      r = await rest([C[0] - 50, C[1] + 2], [C[0] - 55, C[1]]);
      went(r.a, r.b, 0, [-1, 0], '固定：直接按左边就往左');
      await home();

      await set(1);
      check((await st()).screen === 'options', '随手不用摆');
      await press('back');
      await play();
      const A = [C[0] - 20, C[1] - 30],
        B = [A[0] + 100, A[1]],
        at = [A[0] / W, A[1] / H];
      r = await rest(A, B);
      check(near(r.first, at) && near(r.last, at), '随手：按哪在哪，不跟着走', r.last + '');
      went(r.a, r.b, 0, [1, 0], '随手：往右');
      await home();

      await set(2);
      await press('back');
      await play();
      r = await rest(A, B);
      check(near(r.first, at) && r.last[0] > at[0] + 0.03, '跟随：拖远了底座跟上', r.last + '');
      went(r.a, r.b, 0, [1, 0], '跟随：往右');
      await home();

      // 双人：一边一个固定的，各管各的
      await set(0);
      await press(T('place.reset'));
      await press(T('place.done'));
      await press('back');
      await press(T('title.versus'));
      await press('mode');
      await press('duel');
      await press(T('market.fight'));
      await fighting();
      const [x, y] = (await st()).spot,
        up = port ? -1 : 0,
        side = port ? 0 : 1,
        near1 = [x * W, y * H],
        near2 = port ? [x * W, H - y * H] : [W - x * W, y * H];
      const from = await st();
      await touch('touchStart', [
        [near1[0] + side * 40, near1[1] + up * 40, 1],
        [near2[0] - side * 40, near2[1] - up * 40, 2],
      ]);
      await wait(500);
      const to = await st();
      await touch('touchEnd', []);
      went(from, to, 0, [side, up], '双人固定：一号往中间');
      went(from, to, 1, [-side, -up], '双人固定：二号往中间');
      await open(true);
      await press('gear');
      const now = (await st()).buttons.find((b) => same(b[0], T('set.stick')));
      check(now[5] === 0, '刷新后还记得', now[5] + '');
    },
    async lang() {
      // 头一回跟浏览器走；换了就记住，刷新后连加载页都是新的
      const now = async (l, how) => {
        col = table[0].indexOf(l);
        const page = await p.evaluate(() => [document.title, document.documentElement.lang]);
        const s = await st();
        check(s.lang === l && (await has(T('title.market'))), how + '：游戏是 ' + l, s.lang);
        check(page[0] === T('title.name') && page[1] === l, how + '：网页标题也是', page.join(' '));
        check(
          said.length > 0 &&
            said.every(
              (x) =>
                x === T('web.ready') ||
                new RegExp('^' + T('web.load').replace('%d%%', '\\d+%') + '$').test(x),
            ),
          how + '：加载页也是',
          said.slice(-2).join(' / '),
        );
      };
      await now(lang, '头一回');
      const other = table[0].slice(1).find((l) => l !== lang),
        was = said.slice();
      await press('gear');
      await tapLang(other);
      await wait(500);
      said.splice(0);
      const s = await st();
      check(s.lang === other, '在设置里换', s.lang);
      col = table[0].indexOf(other);
      check(await has(T('set.wipe')), '这一页当场就换');
      await press('back');
      check(await has(T('title.market')), '回标题也是');
      await wait(1500);
      await open(true);
      await now(other, '刷新后');
    },
    // 游戏包分两份下：第二份慢、断线、到了，都要接得上
    late: async () => {
      for (let i = 0; i < 40 && (await p.evaluate(() => burstCame)) < 2; i++) await wait(250);
      check((await p.evaluate(() => burstCame)) === 2, '第二份自己下好了');
      stall = 1;
      await open(true);
      check(await has('part'), '右上角看得到下到几成了');
      check((await p.evaluate(() => burstCame)) === 0, '第二份没到也先开门');
      const go = async () => {
        await press('table');
        await press('arena5');
        await press(T('market.fight'));
        await wait(500);
      };
      await press(T('title.versus'));
      await go();
      await on('wait', '台面没到就等着');
      await press('back');
      await on('versus', '不等了，退回切磋');
      await go();
      await on('wait', '再点还是等着');
      stall = 2;
      await wait(1200);
      await on('wait', '断线了接着等');
      stall = 0;
      for (let i = 0; i < 40 && (await st()).screen !== 'fight'; i++) await wait(250);
      await on('fight', '到了自己开打');
      check((await p.evaluate(() => burstCame)) > 0, '断了会自己重下');
      errors.length = 0; // 断线那次浏览器会报一行
      // 今日席：等台面的时候刷新，不能算输。两张桌子的按钮同名，今日席是靠右、靠下的那张
      stall = 1;
      await open(true);
      const daily = async () => {
        await press(T('title.feast'));
        await wait(300);
        const two = (await st()).buttons.filter((b) =>
          ['feast.start', 'feast.go_on'].some((k) => same(b[0], T(k))),
        );
        const [, x, y] = two.sort((a, b) => b[1] + b[2] - a[1] - a[2])[0];
        await tap(...spot(x, y));
        await wait(900);
      };
      await daily();
      await on('pick', '今日席先挑配料');
      await tap(...spot(W > H ? 0.5 : 0.4, W > H ? 0.4 : 0.2));
      await wait(1500);
      if ((await st()).screen === 'wait') {
        await open(true);
        await daily();
        await on('wait', '今日席接着等');
        check((await st()).trace === '', '等台面时刷新不算输', (await st()).trace);
      } else check((await st()).screen === 'fight', '今天头一桌不用等', (await st()).screen);
      // 第一摊用不着第二份
      stall = 1;
      await p.evaluate(() => localStorage.clear());
      await open(true);
      await press(T('title.market'));
      await wait(1500);
      check(
        !['wait', 'title'].includes((await st()).screen),
        '没到也能进夜市',
        (await st()).screen,
      );
      stall = 0;
      for (let i = 0; i < 40 && !(await p.evaluate(() => burstCame)); i++) await wait(250);
      await wait(600);
      check((await st()).screen !== 'title', '到的时候不打断', (await st()).screen);
    },
  };
  // 几选一的那种长条是自己画的，按格子算位置。x0 是第一格从哪开始，和 scripts/pages 里的一致
  const cell = async (name, i, n, x0) => {
    const b = (await st()).buttons.find((b) => same(b[0], name));
    if (!b) throw new Error('找不到选项“' + name + '”');
    const [, x, y, w, all] = b,
      g = (w - x0 - 16) / n;
    await tap(...spot(x + (x0 + (i + 0.5) * g - w / 2) / all, y));
    await wait(450);
  };
  const tapLang = (l) => cell('语言 Language', table[0].indexOf(l) - 1, table[0].length - 1, 330);

  try {
    await flows[flow]();
  } catch (e) {
    check(false, e.message);
    if (process.env.DRAW) await p.screenshot({ path: process.env.DRAW });
  }
  if (errors.length) check(false, `页面报错 ${errors.length} 次`, errors.slice(0, 3).join(' | '));
  console.log(`== ${flow} ${W}x${H} ${lang} ${hash}\n` + out.join('\n'));
  await browser.close();
  srv.close();
  process.exit(bad ? 1 : 0);
})().catch((e) => {
  console.log(`== ${flow}\n没过 ${e.message}`);
  process.exit(1);
});
