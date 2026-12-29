// 联机的牵线，放在 Cloudflare 上。所有房间记在同一个 Hub 的内存里，不存盘。网页（page/）由 Cloudflare 直接给，不经过这儿
import { HEAD, Rooms, gate, serve } from './rooms.js';

const reply = (r) => new Response(JSON.stringify(r.body), { status: r.status, headers: HEAD });

export class Hub {
  constructor() {
    this.rooms = new Rooms();
  }

  async fetch(q) {
    const path = new URL(q.url).pathname.slice(1);
    const ip = q.headers.get('x-from');
    return reply(await serve(this.rooms, q.method, path, await q.text(), ip));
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
