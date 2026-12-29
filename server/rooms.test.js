import assert from 'node:assert/strict';
import test from 'node:test';
import { Rooms, serve } from './rooms.js';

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
  assert.equal((await f('health')).body.rooms, 1);
  await f('done', b);
  await w;
  assert.equal((await f('health')).body.rooms, 0);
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
  for (const s of ['{', 'null', '[]', '3', '"x"']) {
    assert.ok((await serve(rooms, 'POST', 'join', s, 'a')).status >= 400);
  }
  assert.equal((await serve(rooms, 'GET', 'open', '', 'a')).status, 405);
  assert.equal((await serve(rooms, 'GET', 'health', '', 'a')).body.ok, true);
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
