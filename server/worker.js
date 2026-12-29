// 联机的牵线，放在 Cloudflare 上。所有房间记在同一个 Hub 的内存里，不存盘。网页（page/）由 Cloudflare 直接给，不经过这儿
import { HEAD, Rooms, serve } from './rooms.js';

export class Hub {
  constructor() {
    this.rooms = new Rooms();
  }

  async fetch(q) {
    const path = new URL(q.url).pathname.slice(1);
    const text = (await q.text()).slice(0, 20000);
    const r = await serve(this.rooms, q.method, path, text, q.headers.get('cf-connecting-ip'));
    return new Response(JSON.stringify(r.body), { status: r.status, headers: HEAD });
  }
}

export default {
  fetch: (q, env) => env.HUB.get(env.HUB.idFromName('hub')).fetch(q),
};
