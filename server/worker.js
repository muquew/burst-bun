// 联机的牵线，放在 Cloudflare 上。所有房间都在同一个 Hub 里。网页（page/）由 Cloudflare 直接给，不经过这儿
import { HEAD, LIFE, Rooms, gate, serve } from './rooms.js';

const reply = (r) => new Response(JSON.stringify(r.body), { status: r.status, headers: HEAD });

export class Hub {
  // 房间都存进硬盘，不能只放在内存里：闲上十来秒，Cloudflare 就把内存清空。开房的切去别的应用发链接，正好就闲着
  constructor(ctx) {
    const box = (this.box = ctx.storage);
    this.rooms = new Rooms({
      save: (code, room) => (room ? box.put('room:' + code, room) : box.delete('room:' + code)),
    });
    ctx.blockConcurrencyWhile(async () => {
      this.rooms.load((await box.list({ prefix: 'room:' })).values());
      this.bell = await box.getAlarm();
    });
  }

  // 没人再来也到点就收，不让谁的房间一直存着
  async ring() {
    if (this.bell || !this.rooms.all.size) return;
    this.bell = Date.now() + LIFE;
    await this.box.setAlarm(this.bell);
  }

  async alarm() {
    this.bell = null;
    this.rooms.swept = 0;
    this.rooms.sweep();
    await this.ring();
  }

  async fetch(q) {
    const path = new URL(q.url).pathname.slice(1);
    const ip = q.headers.get('x-from');
    const r = await serve(this.rooms, q.method, path, await q.text(), ip);
    await this.ring();
    return reply(r);
  }
}

export default {
  async fetch(q, env) {
    const { no, text } = await gate(q);
    if (no) return reply(no);
    const { method, headers, url } = q;
    const hub = env.HUB.get(env.HUB.idFromName('hub'));
    return hub.fetch(url, {
      method,
      headers: { 'x-from': headers.get('cf-connecting-ip') || '' }, // 别的头都不带，冒充不了
      body: method === 'POST' ? text : undefined,
    });
  },
};
