// 后台缓存。网页本身有网就拿最新的，三秒拿不到、或者网站出错，就用存好的；带版本号的大文件存一次就够
const V = 'bun-5f2e17f7e8', FILES = ["./", "icon.png", "icon192.png", "icon512.png", "icon180.png", "mask512.png", "index.audio.worklet.js", "index.audio.position.worklet.js", "app.zh.webmanifest", "app.en.webmanifest", "index.js?v=5f2e17f7e8", "index.wasm?v=5f2e17f7e8", "pack.txt?v=5f2e17f7e8", "more.txt?v=5f2e17f7e8"];
// 换新版时，页面自己也正在下这几个大文件，旧的后台脚本会替它存进来；先等一会儿，别下两遍
const have = async (c, u) => { let h = await c.match(u); for (let i = 0; !h && i < 40 && self.registration.active && u.includes('?v='); i++) { await new Promise(f => setTimeout(f, 500)); h = await c.match(u); } return h; };
self.addEventListener('install', e => e.waitUntil(caches.open(V).then(c => Promise.all(FILES.map(u => have(c, u).then(h => h || fetch(new Request(u, { cache: u.includes('?v=') ? 'default' : 'no-cache' })).then(r => { if (!r.ok) throw new Error(u); return c.put(u, r); }))))).then(() => self.skipWaiting())));
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(k => Promise.all(k.filter(n => n.startsWith('bun-') && n !== V).map(n => caches.delete(n)))).then(() => self.clients.claim())));
self.addEventListener('fetch', e => {
  const q = e.request; if (q.method !== 'GET' || !q.url.startsWith(self.registration.scope)) return;
  const kept = () => caches.open(V).then(c => c.match(q.mode === 'navigate' ? './' : q));
  if (q.mode !== 'navigate') {
    const get = () => fetch(q).then(r => { // 页面要的是新版的大文件：递给它的同时替新版存一份
      const v = new URL(q.url).searchParams.get('v'); if (r.ok && v) { const k = r.clone(); e.waitUntil(caches.open('bun-' + v).then(c => c.put(q, k)).catch(() => {})); } return r; });
    // 页面说存着的信不过：先去网上拿，拿到就把存的换掉；拿不到再用存的
    const doubt = q.cache === 'no-cache' || q.cache === 'reload';
    e.respondWith(doubt ? get().then(r => r.ok ? r : kept().then(k => k || r), err => kept().then(k => { if (k) return k; throw err; })) : kept().then(r => r || get())); return; }
  e.respondWith(new Promise((ok, no) => { const t = setTimeout(() => kept().then(r => r && ok(r)), 3000); fetch(q.url, { cache: 'no-cache' }).then(r => { clearTimeout(t); r.ok ? ok(r) : kept().then(k => ok(k || r)); }, err => { clearTimeout(t); kept().then(r => r ? ok(r) : no(err)); }); }));
});
