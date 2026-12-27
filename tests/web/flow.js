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
  const srv = http
    .createServer((q, r) => {
      const u = q.url === '/' ? '/index.html' : q.url.split('?')[0];
      fs.readFile(path.join(root, u), (e, d) => {
        r.writeHead(e ? 404 : 200, {
          'content-type': types[path.extname(u)] || 'application/octet-stream',
        });
        r.end(d);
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
    await tap(b[1] * W, b[2] * H);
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
    check(v[0] * d[0] + v[1] * d[1] > 45, name, v.map((x) => x.toFixed(0)).join(','));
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
  const go = async () =>
    press((await has(T('market.fight'))) ? T('market.fight') : T('market.open'));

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
    async duo() {
      // 一块屏幕两个人，三种玩法
      for (const k of ['duel', 'ball', 'coop']) {
        await press(T('title.versus'));
        await press(T('versus.' + k));
        await press(T('market.fight'));
        await fighting();
        const A = port ? [W / 2, H * 0.82] : [W * 0.25, H * 0.7],
          B = port ? [W / 2, H * 0.18] : [W * 0.75, H * 0.7];
        await drag(k + ' 一号', 0, A, port ? [0, -1] : [1, 0]);
        await drag(k + ' 二号', 1, B, port ? [0, 1] : [-1, 0]);
        await leave();
        await until((s) => s.screen !== 'fight', '回去');
        if ((await st()).screen === 'versus') await press('back');
        await wait(400);
      }
    },
    async spar() {
      // 切磋换成电脑陪
      await press(T('title.versus'));
      await press(T('versus.rival').replace('%s', T('versus.0')));
      check(await has(T('versus.rival').replace('%s', T('versus.1'))), '对手换成电脑');
      await press(T('market.fight'));
      await fighting();
      await drag('往右', 0, L, [1, 0]);
      await shoot('开炮', 0, R, [0, -1]);
      const a = await st();
      await wait(1500);
      const b = await st();
      check(
        Math.hypot(a.blobs[1][0] - b.blobs[1][0], a.blobs[1][1] - b.blobs[1][1]) > 20,
        '电脑自己会动',
      );
      await leave();
      await on('versus', '回切磋');
    },
    async pages() {
      // 每一页都进得去、退得出
      await press(T('title.book'));
      await on('book', '点心谱');
      await press('tale');
      await on('story', '重看故事');
      await press('skip');
      await wait(900);
      await on('book', '看完回点心谱');
      await press(T('book.hats'));
      await on('closet', '行头');
      await press('back');
      await press('back');
      await press('gear');
      await on('options', '设置');
      await press('back');
      await press('medal');
      await on('wall', '成就');
      await press(T('wall.stats'));
      await press(T('wall.feats'));
      await press('back');
      await on('title', '回标题');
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
    async pcfull() {
      // 全屏时弹框还能用；复制不上时把码亮出来
      await press('gear');
      await press('full');
      await wait(700);
      check(
        await p.evaluate(
          () => document.fullscreenElement && document.fullscreenElement.id === 'canvas',
        ),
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
      check(await has(T('set.learn')), '这一页当场就换');
      await press('back');
      check(await has(T('title.market')), '回标题也是');
      await wait(1500);
      await open(true);
      await now(other, '刷新后');
    },
  };
  const tapLang = async (l) => {
    // 语言那一行是自己画的，没有字可找：它是设置页最宽的一行，按格子算位置
    const s = await st(),
      b = s.buttons.reduce((a, b) => (b[0] === '' && b[2] < a[2] ? b : a), ['', 0.5, 1]),
      n = table[0].length - 1,
      i = table[0].indexOf(l) - 1;
    const unit = Math.max(1600 / W, 900 / H) < 1600 / W ? H / 900 : W / 1600,
      scale = port ? W / 900 : unit,
      w = Math.min(W / scale > 940 ? 900 : Math.min(860, W / scale - 30), 1e4),
      x0 = 330,
      g = (w - x0 - 16) / n;
    await tap(b[1] * W + (x0 + (i + 0.5) * g - w / 2) * scale, b[2] * H);
  };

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
