// 画二维码，和游戏里的 scripts/pages/qr.gd 一样：只会一种规格（版本 3，纠错 M，最多 42 个字节），房间链接正好放得下
export const N = 29;
const DATA = 44;
const FIX = 26;

export function make(text) {
  const b = [...new TextEncoder().encode(text)];
  if (b.length > DATA - 2) return null;
  const bin = (x, n) => x.toString(2).padStart(n, '0');
  let bits = '0100' + bin(b.length, 8) + b.map((x) => bin(x, 8)).join('');
  bits += '0000'.slice(0, DATA * 8 - bits.length);
  while (bits.length % 8) bits += '0';
  const words = bits.match(/.{8}/g).map((s) => parseInt(s, 2));
  for (let i = 0; words.length < DATA; i++) words.push([0xec, 0x11][i % 2]);
  return lay([...words, ...fix(words)]);
}

// 纠错码：在 256 个数的有限域里做除法
function fix(words) {
  const up = [];
  for (let i = 0, x = 1; i < 255; i++) {
    up.push(x);
    x = (x << 1) ^ (x & 128 ? 0x11d : 0);
  }
  const mul = (a, b) => (a && b ? up[(up.indexOf(a) + up.indexOf(b)) % 255] : 0);
  let gen = [1];
  for (let i = 0; i < FIX; i++) {
    const next = [...gen, 0];
    gen.forEach((g, k) => (next[k + 1] ^= mul(g, up[i])));
    gen = next;
  }
  const rest = [...words, ...Array(FIX).fill(0)];
  for (let i = 0; i < words.length; i++) {
    const k = rest[i];
    if (k) gen.forEach((g, q) => (rest[i + q] ^= mul(g, k)));
  }
  return rest.slice(words.length);
}

function lay(words) {
  const on = Array.from({ length: N }, () => Array(N).fill(false));
  const used = Array.from({ length: N }, () => Array(N).fill(false));
  const set = (x, y, v) => {
    if (x < 0 || y < 0 || x >= N || y >= N) return;
    on[y][x] = v;
    used[y][x] = true;
  };
  for (let i = 0; i < N; i++) {
    set(i, 6, i % 2 === 0);
    set(6, i, i % 2 === 0);
  }
  for (const [cx, cy] of [
    [3, 3],
    [N - 4, 3],
    [3, N - 4],
  ])
    for (let y = -4; y < 5; y++)
      for (let x = -4; x < 5; x++) {
        const d = Math.max(Math.abs(x), Math.abs(y));
        set(cx + x, cy + y, d !== 2 && d !== 4);
      }
  for (let y = -2; y < 3; y++)
    for (let x = -2; x < 3; x++) set(22 + x, 22 + y, Math.max(Math.abs(x), Math.abs(y)) !== 1);
  for (let i = 0; i < 9; i++) used[i][8] = used[8][i] = true;
  for (let i = 0; i < 8; i++) used[8][N - 1 - i] = used[N - 1 - i][8] = true;
  set(8, N - 8, true);
  let i = 0;
  let up = true;
  for (let x = N - 1; x > 0; x -= 2) {
    if (x === 6) x--;
    for (let k = 0; k < N; k++) {
      const y = up ? N - 1 - k : k;
      for (const c of [x, x - 1]) {
        if (used[y][c]) continue;
        const v = i < words.length * 8 && ((words[i >> 3] >> (7 - (i & 7))) & 1) === 1;
        on[y][c] = v !== ((c + y) % 2 === 0);
        i++;
      }
    }
    up = !up;
  }
  const form = 0b101010000010010; // 纠错 M、花纹 0
  for (let n = 0; n < 15; n++) {
    const v = ((form >> n) & 1) === 1;
    if (n < 6) on[n][8] = v;
    else if (n < 8) on[n + 1][8] = v;
    else if (n === 8) on[8][7] = v;
    else on[8][14 - n] = v;
    if (n < 8) on[8][N - 1 - n] = v;
    else on[N - 15 + n][8] = v;
  }
  return on;
}
