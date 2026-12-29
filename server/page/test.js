// 连接测试页（index.html）做的事。字在 text.js，上头那一幕在 scene.js，怎么连在 link.js
import { dress } from './doodle.js';
import { Link, look, strict } from './link.js';
import { N, make } from './qr.js';
import { Scene, graph } from './scene.js';
import { TEXT } from './text.js';

const $ = (id) => document.getElementById(id);
const here = location.origin;
const STUN = ['stun:stun.cloudflare.com:3478', 'stun:stun.miwifi.com:3478'];
const LONG = 10000; // 测多久
const report = { time: new Date().toISOString(), server: here, ua: navigator.userAgent };
const list = []; // 每一下：第几毫秒回来的、来回多久
let T;
let link;
let done = false;
let scene;

// ---- 背景：下好了再亮出来，没下好时底下是差不多颜色的夜空，不会突然蹦出来。挑横的还是竖的由 style.css 管 ----
const shape = () => (matchMedia('(min-aspect-ratio: 1/1)').matches ? 'wide' : 'tall');
function paint(l) {
  const pic = new Image();
  pic.src = `art/${shape()}_${l}.webp`;
  const on = () => {
    document.documentElement.dataset.sky = l;
    $('sky').classList.add('on');
  };
  pic.decode().then(on, on);
}

// ---- 语言：跟着系统走，也能自己换 ----
function speak(l) {
  T = TEXT[l];
  document.documentElement.lang = l === 'zh' ? 'zh-CN' : 'en';
  paint(l);
  for (const n of document.querySelectorAll('[data-t]')) n.textContent = T[n.dataset.t];
  document.title = (l === 'zh' ? '撑爆 · ' : 'Burst Bun · ') + T.title;
  $('logo').src = `art/logo_${l}.webp`;
  $('logo').alt = l === 'zh' ? '撑爆' : 'Burst Bun';
  $('lang').textContent = T.lang;
  $('lang').lang = l === 'zh' ? 'en' : 'zh-CN';
  $('code').placeholder = T.open;
  $('code').setAttribute('aria-label', T.code);
  if (scene) scene.names = [T.me, T.you];
}
let tongue = document.documentElement.dataset.sky; // early.js 定好了
speak(tongue);
$('lang').onclick = () => {
  tongue = tongue === 'zh' ? 'en' : 'zh';
  try {
    localStorage.lang = tongue;
  } catch {}
  speak(tongue);
  fresh();
};
scene = new Scene($('scene'), [T.me, T.you]);
dress(document.body);

// ---- 走到哪一步 ----
let fresh = () => {}; // 换了语言，正显示着的那句也要换
const say = (key) => {
  fresh = () => ($('now').textContent = T[key]);
  fresh();
};
function step(n, mode) {
  $('start').hidden = true;
  $('going').hidden = false;
  document.body.dataset.state = 'going';
  [...$('steps').children].forEach((li, i) => {
    li.className = i < n ? 'ok' : i === n ? 'at' : '';
  });
  scene.set(mode);
}

async function scout() {
  const all = await Promise.all(STUN.map(look));
  report.stun = Object.fromEntries(STUN.map((u, i) => [u, all[i] ? all[i].ms + ' 毫秒' : '没答']));
  const ok = STUN.filter((_, i) => all[i]);
  report.strict = ok.length > 1 ? await strict(ok) : null;
  return ok;
}

// ---- 结果 ----
function finish(kind, paint) {
  done = true;
  document.body.dataset.state = kind === 'fail' ? 'fail' : 'done';
  $('going').hidden = true;
  $('out').hidden = false;
  $('out').className = kind;
  scene.set({ good: 'good', fine: 'good', slow: 'bad', bad: 'bad' }[kind] || 'fail');
  fresh = paint;
  paint();
}
function facts(rows) {
  $('facts').hidden = !rows.length;
  $('facts').replaceChildren(
    ...rows.map(([a, b]) => {
      const [n, dt, dd] = ['div', 'dt', 'dd'].map((k) => document.createElement(k));
      dt.textContent = a;
      dd.textContent = b;
      n.append(dt, dd);
      return n;
    }),
  );
}
function tip(s) {
  $('tip').hidden = !s;
  $('tip').textContent = s;
}

function fail(e) {
  if (done) return;
  report.fail = e?.why || String(e);
  report.more = e?.message;
  finish('fail', () => {
    $('word').textContent = T.fail;
    $('why').textContent =
      T[['server', 'gone', 'taken', 'path', 'left'].find((k) => k === e?.why)] || T.odd;
    facts([]);
    tip((report.strict && e?.why === 'path' ? T.hard + ' ' : '') + T.tell);
  });
}

function pass(sent) {
  const { mid, slow } = report.ms;
  const lost = Math.max(0, 100 - (100 * list.length) / Math.max(1, sent));
  if (!list.length)
    return finish('fail', () => {
      $('word').textContent = T.fail;
      $('why').textContent = T.empty;
      facts([]);
      tip(T.tell);
    });
  let k = [60, 120, 200].findIndex((n) => mid < n);
  if (k < 0) k = 3;
  if (lost > 15) k = Math.max(k, 2);
  const kind = ['good', 'fine', 'slow', 'bad'][k];
  finish(kind, () => {
    const put = (key, ...x) => x.reduce((s, v) => s.replace('%s', v), T[key]);
    $('word').textContent = T[kind];
    const todo = mid > 200 ? T.vpn : lost > 5 ? T.drop : '';
    $('why').textContent = [T[kind + '_'], todo].filter(Boolean).join(tongue === 'zh' ? '' : ' ');
    facts([
      [T.ping, put('ping_', mid)],
      [T.late, put('ping_', slow)],
      [T.lost, put('lost_', lost < 0.05 ? 0 : lost.toFixed(1))],
      [T.jam, put('ping_', report.jam)],
    ]);
    tip('');
  });
  [...$('stars').children].forEach((s, i) => s.classList.toggle('on', i < 3 - k));
  graph($('line2'), list, LONG);
}

// ---- 测速：一秒六十来回，打十秒，和真对战时差不多密 ----
function race(seat) {
  step(3, 'race');
  say('race');
  $('room').hidden = true;
  $('speed').hidden = false;
  const from = performance.now();
  let sent = 0;
  let heard = 0;
  let last = from;
  let jam = 0;
  let shown = 0;
  link.ondata = (d) => {
    // 对面发来的不能全信：样子不对的、多得离谱的，都不理
    if (!(d instanceof ArrayBuffer) || d.byteLength !== 24 || ++heard > 5000) return;
    const v = new DataView(d);
    if (v.getUint8(0) === 1) {
      v.setUint8(0, 2);
      link.send(d);
    } else if (v.getUint8(0) === 2 && !done) {
      const t = performance.now();
      const ms = t - v.getFloat64(4);
      list.push([t - from, ms]);
      jam = Math.max(jam, t - last);
      last = t;
      if (t - shown > 240) {
        shown = t;
        scene.toss(ms);
        $('ms').textContent = Math.round(ms);
      }
    }
  };
  const beat = setInterval(() => {
    const v = new DataView(new ArrayBuffer(24));
    v.setUint8(0, 1);
    v.setFloat64(4, performance.now());
    link.send(v.buffer);
    sent++;
  }, 1000 / 60);
  const draw = () => {
    if (done) return;
    const t = performance.now() - from;
    graph($('line'), list, LONG);
    $('bar').firstChild.style.transform = `scaleX(${Math.min(1, t / LONG)})`;
    requestAnimationFrame(draw);
  };
  draw();
  setTimeout(() => clearInterval(beat), LONG);
  setTimeout(async () => {
    const way = await link.path().catch(() => null);
    if (done) return;
    const back = list.map((p) => p[1]).sort((a, b) => a - b);
    const at = (k) => Math.round(back[Math.floor((back.length - 1) * k)] ?? -1);
    Object.assign(report, {
      seat,
      way,
      sent,
      got: back.length,
      ms: { least: at(0), mid: at(0.5), slow: at(0.95), most: at(1) },
      jam: Math.round(jam),
    });
    pass(sent);
    setTimeout(() => link.close(), 3000); // 测完就断开。对面可能慢一点，等他也测完
  }, LONG + 1500);
}

async function go(what) {
  step(0, 'look');
  say('look');
  const ice = (await scout()).map((urls) => ({ urls }));
  link = new Link({ url: here, ice });
  link.onmeet = () => {
    if (done) return;
    step(2, 'dial');
    say('dial');
    $('room').hidden = true;
  };
  // 进房的还没连上就走了，接着等
  link.onoff = () => {
    if (done) return;
    step(1, 'wait');
    say('wait');
    $('room').hidden = false;
  };
  link.onopen = race;
  link.onclose = fail;
  try {
    await what(link);
  } catch (e) {
    fail(e);
  }
}

// ---- 按钮 ----
async function hand(s, b, key) {
  try {
    await navigator.clipboard.writeText(s);
    b.textContent = T.copied;
    setTimeout(() => (b.textContent = T[key]), 1500);
  } catch {
    prompt(T.hold, s);
  }
}
$('host').onclick = () =>
  go(async (l) => {
    const code = await l.host();
    step(1, 'wait');
    say('wait');
    $('name').textContent = code;
    $('room').hidden = false;
    const url = here + '/#' + code;
    const grid = make(url);
    $('qr').hidden = !grid;
    const g = $('qr').firstElementChild.getContext('2d');
    g.fillStyle = '#3a1712';
    grid?.forEach((row, y) =>
      row.forEach((on, x) => on && g.fillRect(x * (290 / N), y * (290 / N), 10, 10)),
    );
    // 手机上弹出系统的分享，电脑上复制
    $('share').onclick = () =>
      navigator.share && matchMedia('(pointer: coarse)').matches
        ? navigator.share({ title: document.title, text: T.said, url }).catch((e) => {
            if (e.name !== 'AbortError') hand(url, $('share'), 'share');
          })
        : hand(url, $('share'), 'share');
  });
const enter = (code) =>
  go((l) => {
    step(2, 'dial');
    say('going');
    return l.join(code);
  });
$('join').onclick = () => {
  const code = $('code').value.normalize('NFKC').replace(/\s/g, '');
  code ? enter(code) : $('code').focus();
};
$('code').onkeydown = (e) => {
  if (e.key === 'Enter') $('join').click();
};
// 不点框也能直接敲房号
addEventListener('keydown', (e) => {
  if ($('start').hidden || e.target !== document.body || e.ctrlKey || e.metaKey || e.altKey) return;
  if (/^[a-z0-9]$/i.test(e.key)) $('code').focus();
});
$('copy').onclick = () => hand(JSON.stringify(report, null, 1), $('copy'), 'copy');
$('again').onclick = () => {
  history.replaceState(null, '', location.pathname);
  location.reload();
};
addEventListener('pagehide', () => link?.close());
if (location.hash.length > 1) enter(location.hash.slice(1));
window.report = report; // 自动测试要看
