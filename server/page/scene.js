// 页面上头那一幕：两台手机，各住一个点心，中间一根面条。接上以后，测速的每一下都是真的一团面飞过去再飞回来
import { dice, rim } from './doodle.js';

const INK = '#3a1712';
const CELL = 240; // snacks.webp 一格多大
const CALM = 0;
const JOY = 1;
const SAD = 2;

export class Scene {
  constructor(canvas, names) {
    this.c = canvas;
    this.g = canvas.getContext('2d');
    this.names = names; // 两台手机底下写什么
    this.mode = 'idle'; // idle 没开始，look 查网络，wait 等人，dial 正在接，race 测速，good bad 测完，fail 没连上
    this.balls = [];
    this.bump = [0, 0];
    this.at = 0;
    this.calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
    const a = Math.floor(Math.random() * 8);
    this.who = [a, (a + 1 + Math.floor(Math.random() * 7)) % 8];
    this.pic = new Image();
    this.pic.src = 'art/snacks.webp';
    this.pic.onload = () => this.paint();
    new ResizeObserver(() => this.size()).observe(canvas);
    let last = performance.now();
    const tick = (t) => {
      const dt = Math.min(0.05, (t - last) / 1000);
      last = t;
      this.at += this.calm ? 0 : dt;
      this.step(dt);
      this.paint();
      requestAnimationFrame(tick);
    };
    requestAnimationFrame(tick);
  }

  size() {
    const k = Math.min(3, devicePixelRatio || 1);
    this.w = this.c.clientWidth;
    this.h = this.c.clientHeight;
    this.c.width = Math.round(this.w * k);
    this.c.height = Math.round(this.h * k);
    this.k = k;
    this.em = parseFloat(getComputedStyle(document.documentElement).fontSize) / 16; // 大屏上整页放大了几倍
    this.paths = null;
  }

  set(mode) {
    this.mode = mode;
    if (mode !== 'race') this.balls = [];
  }

  // 来回要 ms 毫秒的一下。真的速度眼睛看不清，放慢几倍
  toss(ms) {
    if (this.balls.length < 7)
      this.balls.push({ t: 0, side: 0, one: 0.16 + Math.min(ms, 900) / 330 });
  }

  step(dt) {
    for (const b of this.balls) {
      b.t += dt / b.one;
      if (b.t >= 1) {
        b.side++;
        b.t = 0;
        this.bump[b.side % 2] = 1;
      }
    }
    this.balls = this.balls.filter((b) => b.side < 2);
    this.bump = this.bump.map((x) => Math.max(0, x - dt * 5));
  }

  // 面条上 u 处（0 左 1 右）在哪
  rope(u, sag) {
    const { x0, x1, y } = this.box;
    return [x0 + (x1 - x0) * u, y + sag * 4 * u * (1 - u)];
  }

  paint() {
    const { g, w, h, k } = this;
    if (!w) return;
    g.setTransform(k, 0, 0, k, 0, 0);
    g.clearRect(0, 0, w, h);
    const ph = h - 34 * this.em;
    const pw = Math.min(ph * 0.66, w * 0.33);
    const gap = Math.min(w - pw * 2 - 8, pw * 1.5);
    const left = w / 2 - gap / 2 - pw;
    const right = w / 2 + gap / 2;
    this.box = { x0: left + pw - 4, x1: right + 4, y: ph * 0.5 };
    const m = this.mode;
    this.noodle(m, gap);
    const live = ['dial', 'race', 'good', 'bad'].includes(m);
    const mood = m === 'good' ? JOY : m === 'fail' || m === 'bad' ? SAD : CALM;
    this.phone(left, ph, pw, 0, mood, true);
    this.phone(right, ph, pw, 1, mood, live);
    for (const b of this.balls) {
      const u = b.side ? 1 - b.t : b.t;
      const [x, y] = this.rope(u, 0);
      this.dough(x, y - Math.sin(b.t * Math.PI) * ph * 0.24, 9, b.side ? '#fff1d6' : '#ffb52e');
    }
  }

  dough(x, y, r, c) {
    const { g } = this;
    g.fillStyle = INK;
    g.beginPath();
    g.arc(x, y, r + 3, 0, 7);
    g.fill();
    g.fillStyle = c;
    g.beginPath();
    g.arc(x, y, r, 0, 7);
    g.fill();
    g.fillStyle = 'rgba(255,255,255,.8)';
    g.beginPath();
    g.arc(x - r * 0.35, y - r * 0.35, r * 0.25, 0, 7);
    g.fill();
  }

  noodle(m, gap) {
    const { g } = this;
    const sag = gap * 0.09;
    const line = (from, to, drop) => {
      g.beginPath();
      for (let i = 0; i <= 20; i++) {
        const u = from + ((to - from) * i) / 20;
        const [x, y] = this.rope(u, sag);
        const end = drop ? (from < 0.5 ? i / 20 : 1 - i / 20) : 0;
        g.lineTo(x, y + end * end * gap * 0.32);
      }
    };
    const stroke = (from, to, drop) => {
      g.lineCap = 'round';
      g.setLineDash([]);
      g.lineWidth = 13;
      g.strokeStyle = INK;
      line(from, to, drop);
      g.stroke();
      g.lineWidth = 6.5;
      g.strokeStyle = '#ffe2a8';
      line(from, to, drop);
      g.stroke();
    };
    if (m === 'race' || m === 'good' || m === 'bad') return stroke(0, 1);
    if (m === 'fail') {
      stroke(0, 0.38, true);
      stroke(0.62, 1, true);
      return;
    }
    g.lineCap = 'round';
    g.lineWidth = 5;
    g.setLineDash([3, 15]);
    g.lineDashOffset = m === 'idle' ? 0 : -this.at * (m === 'dial' ? 90 : 34);
    g.strokeStyle = m === 'idle' ? 'rgba(255,241,214,.45)' : '#ffd98a';
    line(0, 1);
    g.stroke();
    g.setLineDash([]);
  }

  phone(x, ph, pw, i, mood, on) {
    const { g } = this;
    const key = Math.round(pw * 100 + ph);
    if (this.paths?.key !== key) {
      const at = (a, r, s) => new Path2D(rim(a, a, pw - a * 2, ph - a * 2, r, 1.1, dice(s)));
      this.paths = { key };
      for (const s of [0, 1])
        this.paths[s] = [
          at(1, pw * 0.17, 5 + s),
          at(6, pw * 0.14, 8 + s),
          at(13, pw * 0.08, 3 + s),
        ];
    }
    const [edge, body, glass] = this.paths[i];
    const b = this.bump[i];
    g.save();
    g.translate(x + pw / 2, ph / 2 + (i ? -1 : 1) * Math.sin(this.at * 1.7) * 2.5);
    g.rotate((i ? 1 : -1) * 0.035);
    g.scale(1 + b * 0.05, 1 - b * 0.04);
    g.translate(-pw / 2, -ph / 2);
    g.fillStyle = INK;
    g.fill(edge);
    g.fillStyle = i ? '#4a90c8' : '#ff9a3c';
    g.fill(body);
    g.fillStyle = on ? (i ? '#8fd8c6' : '#ffc0cf') : '#3b1c2c';
    g.fill(glass);
    g.save();
    g.clip(glass);
    if (on) {
      g.fillStyle = i ? '#ffffff30' : '#ffffff80';
      if (i) for (let s = -ph; s < pw; s += 26) this.stripe(s, ph);
      else
        for (let r = 0; r < ph / 22; r++)
          for (let c = 0; c < pw / 24; c++) {
            g.beginPath();
            g.arc(c * 24 + (r % 2) * 12 + 6, r * 22 + 8, 3.6, 0, 7);
            g.fill();
          }
    }
    const [cx, cy] = [pw / 2, ph * 0.52];
    if (on && this.pic.naturalWidth) {
      const hop = mood === JOY ? Math.abs(Math.sin(this.at * 6 + i)) * ph * 0.05 : 0;
      const puff = 1 + Math.sin(this.at * 3 + i * 2) * 0.02;
      const d = pw * 1.17;
      g.fillStyle = '#3a171230';
      g.beginPath();
      g.ellipse(cx, cy + pw * 0.4, pw * 0.3, pw * 0.07, 0, 0, 7);
      g.fill();
      const s = [this.who[i] * CELL, mood * CELL, CELL, CELL];
      g.drawImage(this.pic, ...s, cx - (d * puff) / 2, cy - d / puff / 2 - hop, d * puff, d / puff);
    } else if (!on) {
      const wave = this.mode === 'wait' || this.mode === 'look';
      g.strokeStyle = '#ffd98a';
      g.lineWidth = 3.5;
      if (wave)
        for (let n = 0; n < 2; n++) {
          const u = (this.at * 0.6 + n / 2) % 1;
          g.globalAlpha = 1 - u;
          g.beginPath();
          g.arc(cx, cy, pw * (0.16 + u * 0.4), 0, 7);
          g.stroke();
        }
      g.globalAlpha = wave ? 1 : 0.55;
      g.fillStyle = '#ffe2a8';
      g.font = `${Math.round(pw * 0.42)}px lilita, sans-serif`;
      g.textAlign = 'center';
      g.fillText('?', cx, cy + pw * 0.15);
      g.globalAlpha = 1;
    }
    g.restore();
    g.restore();
    const face = getComputedStyle(this.c).fontFamily;
    g.font = `${17 * this.em}px ${face}`;
    g.textAlign = 'center';
    g.lineJoin = 'round';
    g.lineWidth = 5;
    g.strokeStyle = INK;
    g.fillStyle = i ? '#fff1d6' : '#ffb52e';
    g.strokeText(this.names[i], x + pw / 2, ph + 24 * this.em);
    g.fillText(this.names[i], x + pw / 2, ph + 24 * this.em);
  }

  stripe(s, h) {
    const { g } = this;
    g.beginPath();
    g.moveTo(s, h);
    g.lineTo(s + 11, h);
    g.lineTo(s + 11 + h, 0);
    g.lineTo(s + h, 0);
    g.fill();
  }
}

// 一秒六十来下，每一下来回多久，画成一条线。底下三条带子是很顺、能玩、有点拖
export function graph(canvas, list, span) {
  const k = Math.min(3, devicePixelRatio || 1);
  const [w, h] = [canvas.clientWidth, canvas.clientHeight];
  if (!w) return;
  if (canvas.width !== Math.round(w * k)) canvas.width = Math.round(w * k);
  if (canvas.height !== Math.round(h * k)) canvas.height = Math.round(h * k);
  const g = canvas.getContext('2d');
  g.setTransform(k, 0, 0, k, 0, 0);
  g.clearRect(0, 0, w, h);
  const top = Math.max(130, ...list.map((p) => p[1] * 1.1));
  const y = (ms) => h - 5 - (Math.min(ms, top) / top) * (h - 14);
  for (const [from, to, c] of [
    [0, 60, '#4f9d4a40'],
    [60, 120, '#ffb52e30'],
    [120, 200, '#d8371f2c'],
  ]) {
    if (from > top) continue;
    g.fillStyle = c;
    g.fillRect(0, y(to), w, y(from) - y(to));
  }
  if (!list.length) return;
  g.beginPath();
  for (const [t, ms] of list) g.lineTo(5 + Math.min(1, t / span) * (w - 10), y(ms));
  g.lineJoin = g.lineCap = 'round';
  g.lineWidth = 7;
  g.strokeStyle = INK;
  g.stroke();
  g.lineWidth = 3;
  g.strokeStyle = '#ffd24a';
  g.stroke();
}
