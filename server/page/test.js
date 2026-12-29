// 连接测试页（index.html）做的事
import { Link, look, strict } from './link.js';

const $ = (id) => document.getElementById(id);
const here = location.origin;
const STUN = ['stun:stun.cloudflare.com:3478', 'stun:stun.miwifi.com:3478'];
const WHY = {
  server: '这会儿连不上牵线的地方，过会儿再试',
  gone: '没有这间房。房号对一对，或者让对面重新开一间',
  taken: '这间房已经有两个人了',
  path: '碰上头了，但是两边的网络直连不了',
  left: '对面走了',
};
const WAY = {
  host: '同一个网里直接到',
  srflx: '穿过路由器直连',
  prflx: '穿过路由器直连',
  relay: '中转',
};
const report = { time: new Date().toISOString(), server: here, ua: navigator.userAgent };
const say = (s, k = '') => {
  $('now').textContent = s;
  $('now').className = 'box ' + k;
};
let link;
let done = false;

async function scout() {
  const all = await Promise.all(STUN.map(look));
  report.stun = Object.fromEntries(STUN.map((u, i) => [u, all[i] ? all[i].ms + ' 毫秒' : '没答']));
  const ok = STUN.filter((_, i) => all[i]);
  report.strict = ok.length > 1 ? await strict(ok) : null;
  return ok;
}

function show(lines) {
  $('out').hidden = $('copy').hidden = $('again').hidden = false;
  $('out').innerHTML = '';
  for (const [s, k] of lines) {
    const d = document.createElement('div');
    d.textContent = s;
    d.className = k || '';
    $('out').append(d);
  }
}

function fail(e) {
  if (done) return;
  done = true;
  report.fail = e?.why || String(e);
  report.more = e?.message;
  say(WHY[e?.why] || '出错了：' + e, 'bad');
  const net = report.strict ? '这台的网络可能是最难直连的那种' : '';
  show([[net || '点下面复制结果，发回来看看是哪一步', '']]);
}

// 一秒六十来回，打十秒：和真对战时差不多密
function race(seat) {
  say('连上了，正在测十秒……', 'good');
  const back = [];
  let sent = 0;
  let heard = 0;
  let last = performance.now();
  let jam = 0;
  link.ondata = (d) => {
    // 对面发来的不能全信：样子不对的、多得离谱的，都不理
    if (!(d instanceof ArrayBuffer) || d.byteLength !== 24 || ++heard > 5000) return;
    const v = new DataView(d);
    if (v.getUint8(0) === 1) {
      v.setUint8(0, 2);
      link.send(d);
    } else if (v.getUint8(0) === 2) {
      const t = performance.now();
      back.push(t - v.getFloat64(4));
      jam = Math.max(jam, t - last);
      last = t;
    }
  };
  const beat = setInterval(() => {
    const v = new DataView(new ArrayBuffer(24));
    v.setUint8(0, 1);
    v.setFloat64(4, performance.now());
    link.send(v.buffer);
    sent++;
  }, 1000 / 60);
  setTimeout(() => clearInterval(beat), 10000);
  setTimeout(async () => {
    const way = await link.path().catch(() => null);
    back.sort((a, b) => a - b);
    const at = (k) => Math.round(back[Math.floor((back.length - 1) * k)] ?? -1);
    Object.assign(report, {
      seat,
      way,
      sent,
      got: back.length,
      ms: { least: at(0), mid: at(0.5), slow: at(0.95), most: at(1) },
      jam: Math.round(jam),
    });
    done = true;
    setTimeout(() => link.close(), 3000); // 测完就断开。对面可能慢一点，等他也测完
    const lost = Math.max(0, 100 - (100 * back.length) / Math.max(1, sent));
    const mid = report.ms.mid;
    const word = mid < 60 ? '很顺' : mid < 120 ? '能玩' : mid < 200 ? '有点拖' : '太慢';
    say(
      back.length ? '直连成功，' + word : '连上了，但是什么都没收到',
      back.length ? 'good' : 'bad',
    );
    show([
      [`来回一趟 ${mid} 毫秒，慢的时候 ${report.ms.slow} 毫秒`],
      [`丢了 ${lost.toFixed(1)}%，最长断了 ${report.jam} 毫秒`],
      ...(mid > 250 ? [['很慢，多半是有一边开着代理或 VPN，关掉再测一回']] : []),
      [`走法：${WAY[way?.mine] || '不清楚'}`],
    ]);
  }, 11500);
}

async function go(what) {
  $('start').hidden = true;
  say('先看看这台的网络……');
  const ice = (await scout()).map((urls) => ({ urls }));
  link = new Link({ url: here, ice });
  link.onopen = (seat) => {
    $('room').hidden = true;
    race(seat);
  };
  link.onclose = fail;
  try {
    await what(link);
  } catch (e) {
    fail(e);
  }
}

const copy = async (s, b, text) => {
  try {
    await navigator.clipboard.writeText(s);
    b.textContent = '复制好了';
    setTimeout(() => (b.textContent = text), 1500);
  } catch {
    prompt('长按复制', s);
  }
};
$('host').onclick = () =>
  go(async (l) => {
    $('name').textContent = await l.host();
    $('room').hidden = false;
    say('等另一台进来');
  });
const enter = (code) => {
  say('正在进房……');
  go((l) => l.join(code));
};
$('join').onclick = () => $('code').value.trim() && enter($('code').value);
$('code').onkeydown = (e) => e.key === 'Enter' && $('join').click();
$('share').onclick = () =>
  copy(here + '/#' + $('name').textContent, $('share'), '复制链接，发给另一台');
$('copy').onclick = () => copy(JSON.stringify(report, null, 1), $('copy'), '复制结果');
$('again').onclick = () => {
  history.replaceState(null, '', location.pathname);
  location.reload();
};
addEventListener('pagehide', () => link?.close());
if (location.hash.length > 1) enter(location.hash.slice(1));
window.report = report; // 自动测试要看
