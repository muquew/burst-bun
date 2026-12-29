// 牵线：两个人凭房号碰头，互相递几张纸条（WebRTC 的接头信息），接上以后就没它的事了。
// 全记在内存里，不存盘，也不知道谁是谁；重启了大不了重开一间。放到网上的是 worker.js，它只管收发，规矩都在这儿。
const LETTERS = 'ABCDEFGHJKMNPQRTUVWXY346789'; // 不放容易看错的 0O 1IL 2Z 5S
const WAIT = 25e3; // 没有新纸条时，最多让人等这么久再回一句“没有”
const LIFE = 10 * 60e3; // 房间多久没动静就收掉
const AWAY = 45e3; // 这么久没来问，算走了
const MOST = 2000; // 最多几间
const NOTE = 8000; // 一张纸条最多几个字
const NOTES = 100; // 给一个人最多递几张
const PILE = 60000; // 给一个人的加起来最多几个字，免得有人拿它塞满内存
const HEAP = 2e7; // 所有房间的纸条加起来最多几个字。那边一共只给 128 MB 内存
const SIZE = 20000; // 一个请求最多几个字节
const TRIES = 60; // 一个地址十分钟里最多开几间、试几个房号

// 只给自家的几个网址用，别的网站不能拿它去牵自己的线。挡不住写脚本的人，挡得住别人的网页
const OURS =
  /^https:\/\/((bun|link)\.muquew\.com|muquew\.github\.io|[a-z0-9-]+\.itch\.zone)$|^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/;

const random = (n) => [...crypto.getRandomValues(new Uint8Array(n))];
const bad = (status, error) => ({ status, body: { error } });
const good = (body) => ({ status: 200, body });

const code = (x) => (typeof x === 'string' ? x.slice(0, 8).toUpperCase() : '');

// IPv6 一家人就有数不清的地址，前半截一样的算同一个
export function home(ip) {
  if (typeof ip !== 'string' || !ip.includes(':')) return String(ip);
  const [a, b = ''] = ip.split('::').map((s) => s.split(':').filter(Boolean));
  const gap = Math.max(0, 8 - a.length - b.length);
  return [...a, ...Array(gap).fill('0'), ...b].slice(0, 4).join(':');
}

export class Rooms {
  constructor({ now = Date.now, wait = WAIT } = {}) {
    this.now = now;
    this.wait = wait;
    this.all = new Map();
    this.tries = new Map();
    this.swept = 0;
    this.heap = 0; // 现在一共攒着几个字
  }

  // path 是 open join say hear done bye，body 是对面发来的，ip 用来防有人一直试房号
  async handle(path, body, ip) {
    this.sweep();
    if (path === 'health') return good({ ok: true });
    if (path === 'open') return this.open(ip);
    if (path === 'join') return this.join(code(body.room), ip);
    const room = this.all.get(code(body.room));
    const seat = room && body.key ? room.keys.indexOf(body.key) : -1; // 空座位没有钥匙，空钥匙不算
    if (seat < 0) return bad(404, 'gone');
    room.seen[seat] = this.now();
    if (path === 'say') return this.say(room, seat, body.note);
    if (path === 'hear') return this.hear(room, seat, Math.max(0, Math.trunc(body.since) || 0));
    if (path === 'done') return this.done(room, seat);
    if (path === 'bye') return this.bye(room, seat);
    return bad(404, 'what');
  }

  busy(ip) {
    ip = home(ip);
    const n = (this.tries.get(ip) || 0) + 1;
    this.tries.set(ip, n);
    return n > TRIES;
  }

  open(ip) {
    if (this.busy(ip)) return bad(429, 'slow');
    if (this.all.size >= MOST) return bad(503, 'full');
    let name;
    do
      name = random(4)
        .map((x) => LETTERS[x % LETTERS.length])
        .join('');
    while (this.all.has(name));
    const room = {
      code: name,
      keys: [this.key(), ''],
      notes: [[], []], // 递给 0 号的、递给 1 号的
      pile: [0, 0],
      live: [false, false],
      seen: [this.now(), 0],
      wake: [null, null],
    };
    this.all.set(name, room);
    return good({ room: name, key: room.keys[0], seat: 0 });
  }

  join(name, ip) {
    if (this.busy(ip)) return bad(429, 'slow');
    const room = this.all.get(name);
    if (!room) return bad(404, 'gone');
    if (room.keys[1]) return bad(409, 'taken');
    room.keys[1] = this.key();
    room.seen[1] = this.now();
    this.push(room, 0, { hi: true });
    return good({ room: name, key: room.keys[1], seat: 1 });
  }

  say(room, seat, note) {
    if (typeof note !== 'string' || note.length > NOTE) return bad(400, 'long');
    const to = 1 - seat;
    const n = note.length;
    if (room.notes[to].length >= NOTES || room.pile[to] + n > PILE) return bad(429, 'slow');
    if (this.heap + n > HEAP) return bad(503, 'full');
    room.pile[to] += n;
    this.heap += n;
    this.push(room, to, { note });
    return good({ ok: true });
  }

  // 有新纸条马上给，没有就先挂着等。同一个人又来问，前一次就放掉
  hear(room, seat, since) {
    room.wake[seat]?.();
    const answer = () => {
      const list = room.notes[seat].slice(since);
      const at = room.seen[1 - seat];
      return good({ list, next: since + list.length, here: at > 0 && this.now() - at < AWAY });
    };
    if (room.notes[seat].length > since) return answer();
    return new Promise((done) => {
      const end = () => {
        clearTimeout(timer);
        if (room.wake[seat] === end) room.wake[seat] = null;
        done(answer());
      };
      const timer = setTimeout(end, this.wait);
      room.wake[seat] = end;
    });
  }

  // 直连上了。两边都说过，这间房就没用了
  done(room, seat) {
    room.live[seat] = true;
    if (room.live[0] && room.live[1]) this.drop(room);
    return good({ ok: true });
  }

  bye(room, seat) {
    this.push(room, 1 - seat, { bye: true });
    this.drop(room);
    return good({ ok: true });
  }

  drop(room) {
    if (this.all.delete(room.code)) this.heap -= room.pile[0] + room.pile[1];
    for (const f of room.wake) f?.();
  }

  push(room, seat, x) {
    room.notes[seat].push(x);
    room.wake[seat]?.();
  }

  key() {
    return random(12)
      .map((x) => x.toString(16).padStart(2, '0'))
      .join('');
  }

  sweep() {
    const t = this.now();
    if (t - this.swept < LIFE / 10) return;
    if (Math.floor(t / LIFE) !== Math.floor(this.swept / LIFE)) this.tries.clear();
    this.swept = t;
    for (const r of this.all.values()) if (t - Math.max(...r.seen) > LIFE) this.drop(r);
  }
}

// 读请求、回 JSON。用纯文本收，浏览器就不会每次先来问一遍行不行，省一半次数
export const HEAD = {
  'content-type': 'application/json',
  'access-control-allow-origin': '*',
  'cache-control': 'no-store',
};

export async function serve(rooms, method, path, text, ip) {
  if (method !== 'POST' && path !== 'health') return bad(405, 'what');
  let body = {};
  try {
    if (text) body = JSON.parse(text);
  } catch {
    return bad(400, 'what');
  }
  return rooms.handle(path, body && typeof body === 'object' ? body : {}, ip);
}

// 门口先看一眼：不是自家网页来的、太大的，不往里送。能进就给 text，不能进就给 no
export async function gate(q) {
  const at = new URL(q.url).pathname;
  if (at === '/health') return { text: '' };
  if (q.method !== 'POST') return { no: bad(405, 'what') };
  if (!OURS.test(q.headers.get('origin') || '')) return { no: bad(403, 'what') };
  if (Number(q.headers.get('content-length')) > SIZE) return { no: bad(413, 'long') };
  // 报的大小不能全信，边收边数
  const all = [];
  let size = 0;
  for await (const part of q.body || []) {
    size += part.length;
    if (size > SIZE) return { no: bad(413, 'long') };
    all.push(part);
  }
  return { text: await new Blob(all).text() };
}
