// 手画的框：抖抖的墨边、马克笔的底、右下角排线、左上角一道亮。和游戏里的 scripts/base/doodle.gd 一个样子
const INK = '#3a1712';

// 同样的种子抖出来同样的样子，不然一改大小就乱跳
export function dice(seed) {
  let s = (seed * 2654435761) >>> 0 || 1;
  return () => {
    s ^= s << 13;
    s ^= s >>> 17;
    s ^= s << 5;
    return (s >>> 0) / 4294967296;
  };
}

// 一圈抖动的圆角框，给 SVG 和 Path2D 都能用
export function rim(x, y, w, h, r, amp, rand) {
  r = Math.min(r, w / 2, h / 2);
  const p = [];
  const arc = (cx, cy, from) => {
    for (let i = 0; i <= 4; i++) {
      const a = from + (i / 4) * (Math.PI / 2);
      p.push([cx + Math.cos(a) * r, cy + Math.sin(a) * r]);
    }
  };
  const side = (x0, y0, x1, y1) => {
    const n = Math.floor(Math.hypot(x1 - x0, y1 - y0) / 34);
    for (let i = 1; i < n; i++) p.push([x0 + ((x1 - x0) * i) / n, y0 + ((y1 - y0) * i) / n]);
  };
  arc(x + w - r, y + r, -Math.PI / 2);
  side(x + w, y + r, x + w, y + h - r);
  arc(x + w - r, y + h - r, 0);
  side(x + w - r, y + h, x + r, y + h);
  arc(x + r, y + h - r, Math.PI / 2);
  side(x, y + h - r, x, y + r);
  arc(x + r, y + r, Math.PI);
  side(x + r, y, x + w - r, y);
  const q = p.map(([a, b]) => [a + (rand() - 0.5) * 2 * amp, b + (rand() - 0.5) * 2 * amp]);
  const mid = (a, b) => `${((a[0] + b[0]) / 2).toFixed(1)} ${((a[1] + b[1]) / 2).toFixed(1)}`;
  let d = 'M' + mid(q.at(-1), q[0]);
  q.forEach((a, i) => {
    d += `Q${a[0].toFixed(1)} ${a[1].toFixed(1)} ${mid(a, q[(i + 1) % q.length])}`;
  });
  return d + 'Z';
}

const KINDS = {
  yolk: { fill: '#ffb52e', dark: '#8a4a10' },
  paper: { fill: '#fff1d6', dark: '#a8704a' },
  white: { fill: '#ffffff', dark: '#b9a08c' },
  wood: { fill: '#4a231c', dark: '#1c0806', plain: true },
  leaf: { fill: '#4f9d4a', dark: '#1f4a24' },
};

function svg(w, h, { fill, dark, plain }, rad, drop) {
  const rand = dice(Math.round(w * 7 + h * 13 + rad));
  const amp = Math.min(1.7, Math.max(0.6, Math.min(w, h) * 0.018));
  const e = w < 80 ? 4 : 5;
  const [iw, ih] = [w - e * 2 - 2, h - e * 2 - drop - 2];
  const line = (x0, y0, x1, y1, s, c, o) =>
    `<path d="M${x0.toFixed(1)} ${y0.toFixed(1)}L${x1.toFixed(1)} ${y1.toFixed(1)}" stroke="${c}" stroke-width="${s}" stroke-opacity="${o}" stroke-linecap="round"/>`;
  let s = `<path d="${rim(1, 1, w - 2, h - 2, rad, amp, rand)}" fill="${INK}"/>`;
  s += `<path d="${rim(e + 1, e + 1, iw, ih, rad - e, amp * 0.8, rand)}" fill="${fill}"/>`;
  const [x, y, x1, y1] = [e + 1, e + 1, e + 1 + iw, e + 1 + ih];
  const ir = rad - e;
  if (!plain) {
    for (let u = 34 + rand() * 40; u < iw + ih / 2; u += 34 + rand() * 44) {
      const [a, b] = [x + u, x + u - ih / 2];
      if (b > x + ir * 0.6 && a < x1 - ir * 0.6)
        s += line(a, y + 6, b, y1 - 6, (6 + rand() * 7).toFixed(1), dark, 0.06);
    }
    s += line(x + ir, y1 - 3.5, x1 - ir * 0.7, y1 - 3.5, 3.4, dark, 0.35);
    const n = Math.min(12, Math.floor((iw * 0.3) / 8));
    const t = Math.min(ih * 0.24, 14);
    for (let k = 0; k < n; k++) {
      const a = x1 - ir * 0.75 - k * 8;
      const f = 1 - k / n;
      s += line(a, y1 - 5, a + t * 0.7 * f, y1 - 5 - t * f, 2, dark, 0.45);
    }
  }
  const wide = Math.min(iw * 0.28, 70);
  s += line(x + ir, y + 6, x + ir + wide, y + 6, 4, '#fff', plain ? 0.12 : 0.75);
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" fill="none">${s}</svg>`;
}

// 给写着 data-box 的都画上框，大小变了就重画
export function dress(root) {
  const see = new ResizeObserver((all) => {
    for (const { target: n } of all) {
      const [w, h] = [n.offsetWidth, n.offsetHeight];
      if (w < 12 || h < 12) continue;
      const pic = svg(w, h, KINDS[n.dataset.box], +n.dataset.rad || 22, +(n.dataset.drop ?? 6));
      n.style.backgroundImage = `url("data:image/svg+xml,${encodeURIComponent(pic)}")`;
    }
  });
  for (const n of root.querySelectorAll('[data-box]')) see.observe(n);
}
