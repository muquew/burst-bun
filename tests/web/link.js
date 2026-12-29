// 联机的牵线和直连：两个浏览器真连一回，再把会出的岔子都试一遍。node tests/web/link.js [已经开着的网址]
const fs = require('fs');
const http = require('http');
const path = require('path');
const { chromium } = require('playwright');

const DIR = path.join(__dirname, '../../server/');
let bad = 0;
const check = (ok, what, more = '') => {
  console.log(ok ? '过  ' : '没过', what, more);
  if (!ok) bad++;
};

// 线上由 Cloudflare 收发，这儿用同一套规矩在本机开一个
async function serve() {
  require('child_process').execFileSync('node', [DIR + 'build.mjs']); // 和线上部署的是同一份
  const { HEAD, Rooms, serve } = await import(DIR + 'rooms.js');
  const rooms = new Rooms();
  const s = http.createServer(async (q, a) => {
    const at = new URL(q.url, 'http://x').pathname;
    const file = at === '/' ? 'index.html' : /^\/(art\/)?\w+\.\w+$/.test(at) ? at.slice(1) : '';
    if (q.method === 'GET' && file) {
      if (!fs.existsSync(DIR + 'dist/' + file)) return a.writeHead(404).end();
      const type = {
        js: 'text/javascript',
        css: 'text/css',
        html: 'text/html',
        webp: 'image/webp',
      }[file.split('.').pop()];
      // 安全头也照线上的来，免得把自己的脚本挡在外面还不知道
      const more = [
        ...fs.readFileSync(DIR + 'dist/_headers', 'utf8').matchAll(/^  ([\w-]+): (.+)$/gm),
      ];
      const head = Object.fromEntries(more.map((m) => [m[1], m[2]]));
      a.writeHead(200, { 'content-type': type || 'application/octet-stream', ...head });
      return a.end(fs.readFileSync(DIR + 'dist/' + file));
    }
    let text = '';
    for await (const c of q) text += c;
    const r = await serve(rooms, q.method, at.slice(1), text, 'me');
    a.writeHead(r.status, HEAD).end(JSON.stringify(r.body));
  });
  await new Promise((r) => s.listen(0, r));
  return s;
}

(async () => {
  const server = process.argv[2] ? null : await serve();
  const base = process.argv[2] || 'http://localhost:' + server.address().port;
  // 超出额度时 Cloudflare 回的就是这样一张网页
  const full = http.createServer((q, a) => {
    a.writeHead(429, { 'content-type': 'text/html', 'access-control-allow-origin': '*' });
    a.end('<title>Error 1027</title>');
  });
  await new Promise((r) => full.listen(0, r));
  const b = await chromium.launch({
    args: ['--disable-features=WebRtcHideLocalIpsWithMdns'],
  });
  const page = async (more = {}) => {
    const p = await (
      await b.newContext({ viewport: { width: 390, height: 844 }, ...more })
    ).newPage();
    p.on('pageerror', (e) => check(false, '网页报错', e.message));
    await p.goto(base);
    return p;
  };
  try {
    // 照人的走法：一边开房，另一边点链接进来
    const a = await page();
    await a.click('#host');
    await a.waitForSelector('#room:not([hidden])', { timeout: 20000 });
    const code = await a.textContent('#name');
    check(/^[A-Z346789]{4}$/.test(code), '开出一间房', code);
    const c = await page();
    await c.goto(base + '/#' + code);
    await c.reload();
    await Promise.all(
      [a, c].map((p) =>
        p.waitForFunction(() => /done|fail/.test(document.body.dataset.state), null, {
          timeout: 45000,
        }),
      ),
    );
    for (const [p, who] of [
      [a, '开房的'],
      [c, '进房的'],
    ]) {
      const r = await p.evaluate(() => window.report);
      check(
        r.ms && r.got > r.sent * 0.9,
        who + '测完了',
        JSON.stringify([r.ms, r.got, r.sent, r.way]),
      );
      if (process.env.SHOT) await p.screenshot({ path: `${process.env.SHOT}/${r.seat}.png` });
    }

    // 样子：几种窗口都一屏装下；电脑上左右两块各自居中，不会散开；房号要真能用键盘敲进去
    for (const [width, height] of [
      [1920, 978],
      [1536, 782],
      [1280, 585],
      [390, 844],
      [844, 390],
      [360, 640],
    ]) {
      const p = await (
        await b.newContext({ viewport: { width, height }, locale: 'zh-CN' })
      ).newPage();
      await p.goto(base);
      await p.waitForSelector('#sky.on');
      await p.waitForTimeout(200);
      await p.keyboard.type('k7q3'); // 没点框也收得到
      const r = await p.evaluate(() => {
        const mid = (q) => {
          const r = document.querySelector(q).getBoundingClientRect();
          return (r.top + r.bottom) / 2;
        };
        const d = document.documentElement;
        return {
          code: document.getElementById('code').value,
          over: [d.scrollWidth - innerWidth, d.scrollHeight - innerHeight],
          apart: Math.abs(mid('#show') - mid('main')),
        };
      });
      const side = width > 620;
      check(
        r.code === 'k7q3' && Math.max(...r.over) <= 0 && (!side || r.apart < 2),
        `${width}×${height}：一屏装下，房号敲得进去`,
        JSON.stringify(r),
      );
      await p.context().close();
    }

    // 岔子：直接用 link.js，不等那十秒。安全头不许页面另外加载脚本，这两页绕开它
    const [a2, c2] = [await page({ bypassCSP: true }), await page({ bypassCSP: true })];
    const run = (p, f, ...x) => p.evaluate(f, x);
    const host = (url) =>
      run(
        a2,
        async ([url]) => {
          const { Link } = await import('./link.js');
          window.l = new Link({ url, ice: [] });
          window.seen = [];
          l.onopen = () => seen.push('open');
          l.onclose = (e) => seen.push(e?.message || 'closed');
          return l.host().catch((e) => e.why);
        },
        url,
      );
    const join = (code) =>
      run(
        c2,
        async ([code, url]) => {
          const { Link } = await import('./link.js');
          const l = new Link({ url, ice: [] });
          window.seen = [];
          l.onopen = () => seen.push('open');
          l.onclose = (e) => seen.push(e?.message || 'closed');
          return l.join(code).then(
            () => ((window.l = l), 'in'),
            (e) => e.why,
          );
        },
        code,
        base,
      );
    const sees = (p, what) =>
      p
        .waitForFunction((w) => window.seen.includes(w), what, { timeout: 15000 })
        .then(
          () => true,
          () => false,
        );
    let x = await host(base);
    check((await join(x.toLowerCase())) === 'in', '照房号进得去，小写也认');
    check((await sees(a2, 'open')) && (await sees(c2, 'open')), '连上了');
    check(['taken', 'gone'].includes(await join(x)), '第三个人进不来');
    await c2.evaluate(() => l.close());
    check(await sees(a2, 'left'), '一边走了，另一边知道');

    let ok = 0;
    // 装作 Chrome 头两回说“身份还没备好”，也得连上
    x = await host(base);
    for (const p of [a2, c2])
      await p.evaluate(() => {
        const f = RTCPeerConnection.prototype.setLocalDescription;
        let n = 0;
        RTCPeerConnection.prototype.setLocalDescription = function (...x) {
          return ++n < 3 ? Promise.reject(new Error('no identity available')) : f.apply(this, x);
        };
      });
    await join(x);
    check((await sees(a2, 'open')) && (await sees(c2, 'open')), '头两下没备好，再试就连上了');
    await c2.evaluate(() => l.close());
    await sees(a2, 'left');

    const many = Number(process.env.MANY || 12);
    for (let i = 0; i < many; i++) {
      x = await host(base);
      await join(x);
      const both = [await sees(a2, 'open'), await sees(c2, 'open')];
      if (both.every(Boolean)) ok++;
      else
        console.log(
          '    第',
          i + 1,
          '回',
          both,
          await a2.evaluate(() => seen),
          await c2.evaluate(() => seen),
        );
      await c2.evaluate(() => l.close());
      await sees(a2, 'left');
    }
    check(ok === many, `一连连 ${many} 回，回回连得上`, ok);

    check((await host('http://localhost:9')) === 'server', '牵线的地方连不上，说得清');
    check(
      (await host('http://localhost:' + full.address().port)) === 'server',
      '超出额度回的是网页，也说得清',
    );
    check((await join('XXXX')) === 'gone', '房号不对');
    x = await host(base);
    await a2.evaluate(() => l.close());
    await new Promise((r) => setTimeout(r, 500));
    check((await join(x)) === 'gone', '开了又关的房进不去');
  } finally {
    await b.close();
    full.close();
    server?.close();
  }
  process.exit(bad ? 1 : 0);
})();
