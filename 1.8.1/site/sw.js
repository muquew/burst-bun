// 后台缓存：第二次打开直接用存好的，断网也能玩。tools/pages_site.py 把等号后面的填好，写成网站上的 sw.js
// 网页本身有网就拿最新的，三秒拿不到、或者网站出错，就用存好的。
// 大文件的网址带着内容的指纹，内容没变网址就不变：更新时从旧版那份搬过来，只下变了的
const V = 'bun-744f892ee6',
  FILES = ["./", "icon.png", "icon192.png", "icon512.png", "icon180.png", "mask512.png", "index.audio.worklet.js", "index.audio.position.worklet.js", "app.zh.webmanifest", "app.en.webmanifest", "index.js?v=462e6aeae5", "index.wasm?v=1c05daa1d7", "pack.txt?v=1079e7346f", "base.txt?v=8890e8dabd", "more.txt?v=3fe7fbd400"];
const NEXT = 'bun-next'; // 页面已经在下新版的文件了，先搁这儿，等新版的后台脚本来收
const id = (u) => new URL(u, self.registration.scope).searchParams.get('v');
const mine = new Set(FILES.map((u) => new URL(u, self.registration.scope).href));
const nap = (ms) => new Promise((f) => setTimeout(f, ms));

// 内容对得上指纹才收。发新版那几分钟，网站可能拿旧文件应付新网址；没变的文件又会一版一版搬下去，存错一次就一直错
const sound = async (r, v) => {
  if (!r || !r.ok) return false;
  const h = await crypto.subtle.digest('SHA-256', await r.clone().arrayBuffer());
  const s = [...new Uint8Array(h)].map((b) => b.toString(16).padStart(2, '0')).join('');
  return s.startsWith(v);
};
const seek = async (u) => {
  for (const n of await caches.keys()) {
    if (!n.startsWith('bun-')) continue;
    const r = await (await caches.open(n)).match(u);
    if (await sound(r, id(u))) return r;
  }
};
const gather = async (c, u, until) => {
  for (;;) {
    const r = await seek(u);
    if (r) return c.put(u, r);
    // 换新版时页面自己也正在下，等它下完接过来，别下两遍
    if (!self.registration.active || Date.now() > until) break;
    await nap(1000);
  }
  for (const cache of ['default', 'reload']) {
    const r = await fetch(new Request(u, { cache }));
    if (await sound(r, id(u))) return c.put(u, r);
  }
  throw new Error(u);
};
const install = async () => {
  const c = await caches.open(V),
    until = Date.now() + 30000;
  // 大的一个一个来，少占点内存
  for (const u of FILES.filter(id)) await gather(c, u, until);
  await Promise.all(
    FILES.filter((u) => !id(u)).map(async (u) => {
      const r = await fetch(new Request(u, { cache: 'no-cache' }));
      if (!r.ok) throw new Error(u);
      await c.put(u, r);
    }),
  );
  await self.skipWaiting();
};
// 新版存齐了才轮到这一步，这时候才清旧的
const settle = async () => {
  for (const n of await caches.keys()) if (n.startsWith('bun-') && n !== V) await caches.delete(n);
  await self.clients.claim();
};
self.addEventListener('install', (e) => e.waitUntil(install()));
self.addEventListener('activate', (e) => e.waitUntil(settle()));

const kept = async (q) => {
  for (const n of [V, NEXT]) {
    const r = (await caches.has(n)) && (await (await caches.open(n)).match(q));
    if (r) return r;
  }
};
self.addEventListener('fetch', (e) => {
  const q = e.request;
  if (q.method !== 'GET' || !q.url.startsWith(self.registration.scope)) return;
  const home = new URL(self.registration.scope).pathname;
  const main = [home, home + 'index.html'].includes(new URL(q.url).pathname);
  if (q.mode === 'navigate' && !main) return; // 隐私政策那样的别的网页，别拿游戏顶替
  if (q.mode === 'navigate') {
    const old = () => caches.open(V).then((c) => c.match('./'));
    e.respondWith(
      new Promise((ok, no) => {
        const t = setTimeout(() => old().then((r) => r && ok(r)), 3000);
        fetch(q.url, { cache: 'no-cache' }).then(
          (r) => {
            clearTimeout(t);
            r.ok ? ok(r) : old().then((k) => ok(k || r));
          },
          (err) => {
            clearTimeout(t);
            old().then((r) => (r ? ok(r) : no(err)));
          },
        );
      }),
    );
    return;
  }
  const v = id(q.url);
  const get = async () => {
    const r = await fetch(q);
    if (r.ok && v) {
      const k = r.clone();
      const put = async () => {
        if (await sound(k, v)) await (await caches.open(mine.has(q.url) ? V : NEXT)).put(q, k);
      };
      e.waitUntil(put().catch(() => {}));
    }
    return r;
  };
  // 页面说存着的信不过：指纹对得上就还用它，对不上才去网上拿；拿不到再用存的
  const doubt = q.cache === 'no-cache' || q.cache === 'reload';
  const answer = async () => {
    const k = await kept(q);
    if (k && (!doubt || (v && (await sound(k, v))))) return k;
    const r = await get().catch((err) => {
      if (k) return k;
      throw err;
    });
    return r.ok ? r : k || r;
  };
  e.respondWith(answer());
});
