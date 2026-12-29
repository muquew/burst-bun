import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import test from 'node:test';
import { make as qr } from './page/qr.js';
import { Rooms, serve, gate, home } from './rooms.js';

const make = (o) => {
  const rooms = new Rooms({ wait: 60, ...o });
  return (path, body = {}, ip = 'a') => serve(rooms, 'POST', path, JSON.stringify(body), ip);
};

test('开房、进房、互相递纸条', async () => {
  const f = make();
  const a = (await f('open')).body;
  assert.match(a.room, /^[A-Z346789]{4}$/);
  const wait = f('hear', { ...a, since: 0 });
  const b = (await f('join', { room: a.room.toLowerCase() })).body;
  assert.deepEqual((await wait).body, { list: [{ hi: true }], next: 1, here: true });
  await f('say', { ...a, note: '甲' });
  await f('say', { ...a, note: '乙' });
  const got = (await f('hear', { ...b, since: 0 })).body;
  assert.deepEqual(got.list, [{ note: '甲' }, { note: '乙' }]);
  const late = f('hear', { ...b, since: got.next });
  await f('say', { ...a, note: '丙' });
  assert.deepEqual((await late).body.list, [{ note: '丙' }]);
});

test('没有新纸条，等一会儿回空的', async () => {
  const f = make();
  const a = (await f('open')).body;
  const r = (await f('hear', { ...a, since: 0 })).body;
  assert.deepEqual(r, { list: [], next: 0, here: false });
});

test('房号不对、人满了、钥匙不对', async () => {
  const f = make();
  assert.equal((await f('join', { room: 'XXXX' })).body.error, 'gone');
  const a = (await f('open')).body;
  await f('join', a);
  assert.equal((await f('join', a)).body.error, 'taken');
  assert.equal((await f('say', { room: a.room, key: 'x', note: '' })).status, 404);
  assert.equal((await f('say', { room: a.room, key: '', note: '' })).status, 404);
});

test('空着的座位没有钥匙，不能拿空钥匙冒充', async () => {
  const f = make();
  const a = (await f('open')).body;
  assert.equal((await f('hear', { room: a.room, key: '' })).status, 404);
  assert.equal((await f('hear', { room: a.room })).status, 404);
});

test('走了，对面马上知道，房间收掉', async () => {
  const f = make();
  const a = (await f('open')).body;
  const b = (await f('join', a)).body;
  const w = f('hear', { ...a, since: 1 });
  await f('bye', b);
  assert.deepEqual((await w).body.list, [{ bye: true }]);
  assert.equal((await f('hear', a)).body.error, 'gone');
});

test('两边都连上了，房间当场删掉，挂着的请求也放掉', async () => {
  const f = make({ wait: 1e6 });
  const a = (await f('open')).body;
  const b = (await f('join', a)).body;
  const w = f('hear', { ...a, since: 1 });
  await f('done', a);
  assert.equal((await f('say', { ...b, note: '' })).status, 200);
  await f('done', b);
  await w;
  assert.equal((await f('say', { ...b, note: '' })).status, 404);
});

test('太长的、太多的、一直乱试的都挡住', async () => {
  const f = make();
  const a = (await f('open')).body;
  assert.equal((await f('say', { ...a, note: 'x'.repeat(8001) })).status, 400);
  assert.equal((await f('say', { ...a, note: { a: 1 } })).status, 400);
  let last;
  for (let i = 0; i < 101; i++) last = await f('say', { ...a, note: '' });
  assert.equal(last.status, 429);
  const b = (await f('open')).body;
  for (let i = 0; i < 8; i++) last = await f('say', { ...b, note: 'x'.repeat(8000) });
  assert.equal(last.status, 429);
  for (let i = 0; i < 61; i++) last = await f('join', { room: 'XXXX' }, 'b');
  assert.equal(last.status, 429);
  assert.equal((await f('open', {}, 'c')).status, 200);
});

test('坏的请求不会弄崩它', async () => {
  const rooms = new Rooms();
  const deep = `{"room":${'['.repeat(8000)}${']'.repeat(8000)}}`;
  const odd = ['{"room":{"toString":1}}', '{"room":["AAAA"]}', '{"room":1e999}', deep];
  for (const s of ['{', 'null', '[]', '3', '"x"', ...odd]) {
    assert.ok((await serve(rooms, 'POST', 'join', s, 'a')).status >= 400);
  }
  assert.equal((await serve(rooms, 'GET', 'open', '', 'a')).status, 405);
  assert.equal((await serve(rooms, 'GET', 'health', '', 'a')).body.ok, true);
});

test('所有房间加起来也有上限，房间收了就腾出来', async () => {
  const f = make();
  const full = async (n) => {
    const a = (await f('open', {}, 'p' + n)).body;
    let last;
    for (let i = 0; i < 7; i++) last = await f('say', { ...a, note: 'x'.repeat(8000) });
    return [a, last.status];
  };
  let n = 0;
  let got;
  const all = [];
  do {
    got = await full(n++);
    all.push(got[0]);
  } while (got[1] === 200 && n < 1000);
  assert.equal(got[1], 503);
  assert.ok(n > 300);
  await f('bye', all[0]);
  assert.equal((await f('say', { ...got[0], note: 'x'.repeat(8000) })).status, 200);
});

test('IPv6 换后半截地址，还是算同一个人', async () => {
  assert.equal(home('2001:db8:1:2:3:4:5:6'), home('2001:db8:1:2::9'));
  assert.notEqual(home('2001:db8:1:2::1'), home('2001:db8:1:3::1'));
  assert.equal(home('::1'), '0:0:0:0');
  assert.equal(home('1.2.3.4'), '1.2.3.4');
  const f = make();
  let last;
  for (let i = 0; i < 61; i++) last = await f('join', { room: 'XXXX' }, '2001:db8:1:2::' + i);
  assert.equal(last.status, 429);
});

test('门口：只让自家网页进，太大的不收', async () => {
  const ask = (origin, body = '{}', more = {}) =>
    gate(
      new Request('https://link.muquew.com/open', {
        method: 'POST',
        headers: origin ? { origin } : {},
        body,
        ...more,
      }),
    );
  for (const o of [
    'https://bun.muquew.com',
    'https://link.muquew.com',
    'https://muquew.github.io',
    'https://html-classic.itch.zone',
    'http://localhost:8080',
  ])
    assert.equal((await ask(o)).text, '{}', o);
  for (const o of [
    '',
    'null',
    'https://evil.example',
    'http://bun.muquew.com',
    'https://bun.muquew.com.evil.example',
    'https://evilitch.zone',
    'https://a.b.itch.zone.evil.example',
    'http://localhost.evil.example',
  ])
    assert.equal((await ask(o)).no?.status, 403, o);
  const mine = 'https://bun.muquew.com';
  assert.equal((await ask(mine, 'x'.repeat(20001))).no.status, 413);
  assert.equal((await ask(mine, 'x'.repeat(20000))).text.length, 20000);
  // 不报大小、一点一点塞的，也拦得住
  let fed = 0;
  const drip = new ReadableStream({
    pull(c) {
      fed += 5000;
      c.enqueue(new Uint8Array(5000));
    },
  });
  assert.equal((await ask(mine, drip, { duplex: 'half' })).no.status, 413);
  assert.ok(fed < 60000);
  const get = new Request('https://link.muquew.com/open');
  assert.equal((await gate(get)).no.status, 405);
});

test('没人管的房间十分钟后收掉', async () => {
  let t = 1e12;
  const f = make({ now: () => t });
  const a = (await f('open')).body;
  t += 9 * 60e3;
  assert.equal((await f('say', { ...a, note: '' })).status, 200);
  t += 11 * 60e3;
  assert.equal((await f('say', { ...a, note: '' })).status, 404);
});

test('二维码和游戏里画的一样，那一张拿扫码软件认过', () => {
  const grid = qr('https://bun.muquew.com/#K7Q3');
  const s = grid.map((r) => r.map(Number).join('')).join('/');
  assert.equal(
    createHash('sha1').update(s).digest('hex'),
    'a2b7b4bf138a8f673993290a2e7603269bcaee9c',
  );
  assert.equal(qr('x'.repeat(43)), null);
});
