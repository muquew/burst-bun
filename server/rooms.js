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
const TRIES = 60; // 一个地址十分钟里最多开几间、试几个房号

const random = (n) => [...crypto.getRandomValues(new Uint8Array(n))];
const bad = (status, error) => ({ status, body: { error } });
const good = (body) => ({ status: 200, body });

export class Rooms {
  constructor({ now = Date.now, wait = WAIT } = {}) {
    this.now = now;
    this.wait = wait;
    this.all = new Map();
    this.tries = new Map();
    this.swept = 0;
  }

  // path 是 open join say hear done bye，body 是对面发来的，ip 用来防有人一直试房号
  async handle(path, body, ip) {
    this.sweep();
    if (path === 'health') return good({ ok: true, rooms: this.all.size });
    if (path === 'open') return this.open(ip);
    if (path === 'join') return this.join(String(body.room || '').toUpperCase(), ip);
    const room = this.all.get(String(body.room || '').toUpperCase());
    const seat = room && body.key ? room.keys.indexOf(body.key) : -1; // 空座位没有钥匙，空钥匙不算
    if (seat < 0) return bad(404, 'gone');
    room.seen[seat] = this.now();
    if (path === 'say') return this.say(room, seat, body.note);
    if (path === 'hear') return this.hear(room, seat, Number(body.since) || 0);
    if (path === 'done') return this.done(room, seat);
    if (path === 'bye') return this.bye(room, seat);
    return bad(404, 'what');
  }

  busy(ip) {
    const n = (this.tries.get(ip) || 0) + 1;
    this.tries.set(ip, n);
    return n > TRIES;
  }

  open(ip) {
    if (this.busy(ip)) return bad(429, 'slow');
    if (this.all.size >= MOST) return bad(503, 'full');
    let code;
    do
      code = random(4)
        .map((x) => LETTERS[x % LETTERS.length])
        .join('');
    while (this.all.has(code));
    const room = {
      code,
      keys: [this.key(), ''],
      notes: [[], []], // 递给 0 号的、递给 1 号的
      pile: [0, 0],
      live: [false, false],
      seen: [this.now(), 0],
      wake: [null, null],
    };
    this.all.set(code, room);
    return good({ room: code, key: room.keys[0], seat: 0 });
  }

  join(code, ip) {
    if (this.busy(ip)) return bad(429, 'slow');
    const room = this.all.get(code);
    if (!room) return bad(404, 'gone');
    if (room.keys[1]) return bad(409, 'taken');
    room.keys[1] = this.key();
    room.seen[1] = this.now();
    this.push(room, 0, { hi: true });
    return good({ room: code, key: room.keys[1], seat: 1 });
  }

  say(room, seat, note) {
    if (typeof note !== 'string' || note.length > NOTE) return bad(400, 'long');
    const to = 1 - seat;
    room.pile[to] += note.length;
    if (room.notes[to].length >= NOTES || room.pile[to] > PILE) return bad(429, 'slow');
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
    this.all.delete(room.code);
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
