// 平台版用：把 gzip 压好的一股数据解开。tools/portal.py 会把等号后面的填进 index.html
// itch.io 认得出压好的文件，会让浏览器先解一遍；别家原样给。所以先看开头两个字节，还压着才解
const UNZIP = (body) => {
  const from = body.getReader();
  let to;
  const open = async () => {
    let head = new Uint8Array(0);
    while (head.length < 2) {
      const { done, value } = await from.read();
      if (done) break;
      const both = new Uint8Array(head.length + value.length);
      both.set(head);
      both.set(value, head.length);
      head = both;
    }
    const all = new ReadableStream({
      start: (c) => c.enqueue(head),
      pull: async (c) => {
        const { done, value } = await from.read();
        done ? c.close() : c.enqueue(value);
      },
      cancel: (e) => from.cancel(e),
    });
    return (head[0] === 31 && head[1] === 139 ? gunzip(all) : all).getReader();
  };
  return new ReadableStream({
    pull: async (c) => {
      to = to || (await open());
      const { done, value } = await to.read();
      done ? c.close() : c.enqueue(value);
    },
    cancel: (e) => (to || from).cancel(e),
  });
  // 浏览器自己会解就让它解；老 Safari（16.4 以前）不会，就收齐了自己解
  function gunzip(body) {
    if (typeof DecompressionStream === 'function')
      return body.pipeThrough(new DecompressionStream('gzip'));
    // 一套码：每种长度有几个，按顺序是哪些
    const code = (lens) => {
      const count = new Uint16Array(16),
        at = new Uint16Array(17),
        sym = new Uint16Array(lens.length);
      for (const l of lens) count[l]++;
      count[0] = 0;
      for (let i = 1; i < 16; i++) at[i + 1] = at[i] + count[i];
      lens.forEach((l, i) => l && (sym[at[l]++] = i));
      return { count, sym };
    };
    const inflate = (z) => {
      let p = 10; // 前十个字节是 gzip 的头，压的时候没写文件名，后面直接就是数据
      const end = z.length,
        out = new Uint8Array(new DataView(z.buffer, z.byteOffset).getUint32(end - 4, true));
      let n = 0,
        hold = 0,
        have = 0;
      const bits = (k) => {
        while (have < k) {
          if (p >= end) throw new Error('unzip');
          hold |= z[p++] << have;
          have += 8;
        }
        const v = hold & ((1 << k) - 1);
        hold >>>= k;
        have -= k;
        return v;
      };
      const read = ({ count, sym }) => {
        for (let l = 1, c = 0, first = 0, i = 0; l < 16; l++) {
          c |= bits(1);
          const m = count[l];
          if (c - first < m) return sym[i + c - first];
          i += m;
          first = (first + m) << 1;
          c <<= 1;
        }
        throw new Error('unzip');
      };
      // 长度和距离：从几起，再读几位
      const steps = (list, base) => list.map((e) => [(base += 1 << e) - (1 << e), e]),
        far = steps(
          [...Array(30).keys()].map((i) => Math.max(0, (i >> 1) - 1)),
          1,
        ),
        long = steps(
          [...Array(28).keys()].map((i) => Math.max(0, (i >> 2) - 1)),
          3,
        );
      long.push([258, 0]);
      const plain = [
        code([...Array(288).keys()].map((i) => (i < 144 ? 8 : i < 256 ? 9 : i < 280 ? 7 : 8))),
        code(Array(30).fill(5)),
      ];
      for (let last = 0; !last;) {
        last = bits(1);
        const kind = bits(2);
        if (kind === 0) {
          hold = have = 0;
          const len = z[p] | (z[p + 1] << 8);
          p += 4;
          out.set(z.subarray(p, p + len), n);
          p += len;
          n += len;
          continue;
        }
        let [a, b] = plain;
        if (kind === 2) {
          const na = bits(5) + 257,
            nb = bits(5) + 1,
            nc = bits(4) + 4,
            l = Array(19).fill(0);
          for (let i = 0; i < nc; i++)
            l[[16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15][i]] = bits(3);
          const c = code(l),
            all = [];
          while (all.length < na + nb) {
            const s = read(c);
            if (s < 16) all.push(s);
            else {
              const v = s === 16 ? all[all.length - 1] : 0;
              let k = s === 16 ? 3 + bits(2) : s === 17 ? 3 + bits(3) : 11 + bits(7);
              while (k--) all.push(v);
            }
          }
          a = code(all.slice(0, na));
          b = code(all.slice(na, na + nb));
        }
        for (;;) {
          const s = read(a);
          if (s < 256) out[n++] = s;
          else if (s === 256) break;
          else {
            const [l, e] = long[s - 257],
              len = l + bits(e),
              [d, g] = far[read(b)],
              back = d + bits(g);
            for (let i = 0; i < len; i++, n++) out[n] = out[n - back];
          }
        }
      }
      if (n !== out.length) throw new Error('unzip');
      return out;
    };
    return new ReadableStream({
      async start(to) {
        try {
          to.enqueue(inflate(new Uint8Array(await new Response(body).arrayBuffer())));
          to.close();
        } catch (e) {
          to.error(e);
        }
      },
    });
  }
};
