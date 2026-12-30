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
  T = (k, l = lang) => table.find((r) => r[0] === k)[table[0].indexOf(l)].replace(/\\n/g, '\n'),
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
  // 报错时带上走到了哪一步、第几次开门，不然光一句“取不到”没法查
  let opened = 0;
  const note = (s) =>
    errors.push(`${s}（第 ${opened} 次开门，在“${(out.at(-1) || '').slice(3).trim()}”之后）`);
  p.on('pageerror', (e) => note('页面 ' + (e.stack || e.message).slice(0, 260)));
  p.on(
    'console',
    (m) => m.type() === 'error' && note(m.text().slice(0, 260) + ' @' + m.location().lineNumber),
  );
  p.on('request', (q) => {
    if (q.url() === 'https://sdk.crazygames.com/crazygames-sdk-v3.js' && host === 'crazy') return;
    if (!/^(http:\/\/(127\.0\.0\.1|localhost):|data:|blob:)/.test(q.url())) away.push(q.url());
  });
  cx.on('page', (n) => away.push('新窗口 ' + n.url()));
  // 不看画面时就不画，只跑逻辑；要截图就设 DRAW=1
  // CrazyGames 的 SDK：照它文档里写的样子做一个假的。no 是被拦掉了，off 是提交时没选 Data Module
  let sdk = 'on';
  const fake = (off) => {
    let settings = { muteAudio: false },
      bank = {},
      ready = false;
    const heard = [],
      need = () => {
        if (!ready) throw { code: 'sdkNotInitialized' };
      },
      data = (go) => (need(), off ? raise() : go()),
      raise = () => {
        throw { code: 'dataModuleDisabled' };
      };
    window.__told = [];
    window.__mute = (on) => {
      settings = { muteAudio: on };
      heard.forEach((f) => f(settings));
    };
    const SDK = {
      environment: 'uninitialized',
      async init() {
        await new Promise((f) => setTimeout(f, 400));
        try {
          bank = JSON.parse(localStorage.SDK_DATA || '{}');
        } catch (e) {}
        ready = true;
        SDK.environment = 'crazygames';
      },
      data: {
        getItem: (k) => data(() => (k in bank ? bank[k] : null)),
        setItem: (k, v) =>
          data(() => {
            bank[k] = String(v);
            localStorage.SDK_DATA = JSON.stringify(bank);
          }),
      },
      game: {
        get settings() {
          return (need(), settings);
        },
        addSettingsChangeListener: (f) => (need(), heard.push(f)),
        gameplayStart: () => (need(), window.__told.push('start')),
        gameplayStop: () => (need(), window.__told.push('stop')),
      },
    };
    window.CrazyGames = { SDK };
  };
  if (host === 'crazy')
    await p.route('https://sdk.crazygames.com/crazygames-sdk-v3.js', (r) =>
      sdk === 'no'
        ? r.abort()
        : r.fulfill({
            contentType: 'text/javascript',
            body: `(${fake})(${sdk === 'off'})`,
          }),
    );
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
    opened++;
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
    const first = host === 'crazy' ? 'en' : lang;
    check((await st()).lang === first, host === 'crazy' ? '一打开是英文' : '跟着浏览器的语言走');
    if (first !== lang) {
      await press('gear');
      const b = (await st()).buttons.find((x) => x[0] === '语言 Language'),
        k = 0.5 * (b[3] - 346) * 0.5 + 330 - b[3] / 2; // 点“中文”那一格，见 scripts/pages/ui.gd 的 pick
      await tap((b[1] + k / b[4]) * box[0], b[2] * box[1]);
      await wait(450);
      await press('back');
      check((await st()).lang === lang, '设置里能换成中文');
    }
    const full = await has('full');
    check(full === (host === 'itch'), host === 'itch' ? '有全屏键' : '没有全屏键');
    await shot('title');
    if (!hash) {
      await press(T('title.market'));
      await until((s) => s.mode === 'learn' && s.on, '教学', 8000);
      check(true, '点一下就玩上了');
      const told = await f.evaluate(() => window.__told.join());
      check(told === 'start', '开始玩了，跟平台说了一声', told);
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
    if (host === 'crazy') {
      const at = await f.evaluate(() => [
        localStorage.SDK_DATA || '',
        localStorage.burstSave || '',
      ]);
      check((await st()).cloud && at[0].includes('burstSave') && !at[1], '进度存在平台那边');
      await f.evaluate(() => window.__mute(true));
      await wait(200);
      const hush = (await st()).hush;
      await f.evaluate(() => window.__mute(false));
      await wait(200);
      check(hush && !(await st()).hush, '听平台的静音');
      // 换了个账号：上一个人的进度不能带过来
      await f.evaluate(() => (localStorage.SDK_DATA = '{}'));
      await open();
      check((await st()).coin === 0, '换个账号，是新的进度', (await st()).coin);
      // 提交时没选 Data Module，或者 SDK 被插件拦了：存在浏览器里照玩。等连上了再搬过去
      for (const k of ['off', 'no']) {
        sdk = k;
        const t = await open();
        check(!(await st()).cloud, { off: '平台不给存', no: 'SDK 被拦了' }[k] + '，也开得了门', t);
      }
      await f.evaluate(() => (window.__earn = 77));
      await wait(500);
      sdk = 'on';
      await f.evaluate(() => (localStorage.SDK_DATA = '{}'));
      await open();
      check(
        (await st()).cloud && (await st()).coin >= 77,
        '连上以后，进度搬过去了',
        (await st()).coin,
      );
    }
    // 下到一半没动静：自己刷新一次就好
    trick = true;
    const before = errors.length;
    const slow = await open();
    errors.length = before; // 下载是故意卡住的，刷新那一下浏览器会报一句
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
    await press(T('title.market', first)); // 挑过的语言也留不住
    await until((s) => s.screen !== 'title', '点开始有反应');
    check(true, '不许存东西也能往下玩');
    check(away.length === 0, '没有往外面要过东西', away.join(' '));
  } catch (e) {
    check(false, '走完全程', e.message);
    await shot('bad');
  }
  const real = errors.filter(
    (e) =>
      !/favicon|403|Clipboard API|network error/.test(e) &&
      !(host === 'crazy' && /ERR_FAILED/.test(e)), // 自己拦掉 SDK 那一回
  );
  check(real.length === 0, '没有报错', real.slice(0, 4).join(' | '));
  console.log(`== 平台版 ${host} ${on} ${lang}\n` + out.join('\n'));
  await browser.close();
  game.close();
  shop.close();
  process.exit(bad ? 1 : 0);
})();
