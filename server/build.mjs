// 部署前把测试页并成一个文件，放进 dist/。wrangler deploy 会自己跑这个（见 wrangler.toml），测试也跑
// 为什么要并：更新后有几分钟，Cloudflare 各处的机器新旧不齐，会拿旧网页配新样式，版面就散了。并成一个就不会混搭，也少下好几趟
import { createHash } from 'node:crypto';
import { cpSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';

const from = new URL('page/', import.meta.url);
const to = new URL('dist/', import.meta.url);
const read = (f) => readFileSync(new URL(f, from), 'utf8');

// 一个模块包成一个函数，要什么从 M 里拿。只认得这几个文件里用到的写法，别的写法会报错停下
const seen = [];
function pack(name) {
  if (seen.some((m) => m.name === name)) return;
  const out = [];
  let s = read(name).replace(/^import \{([^}]*)\} from '\.\/([\w.]+)';$/gm, (_, what, file) => {
    pack(file);
    return `const {${what.replace(/ as /g, ': ')}} = M['${file}'];`;
  });
  s = s.replace(/^export ((?:async )?(?:function|class|const)) (\w+)/gm, (_, kind, x) => {
    out.push(x);
    return `${kind} ${x}`;
  });
  if (/^(import|export)\b/m.test(s)) throw new Error(`${name} 里有没认出来的 import 或 export`);
  seen.push({ name, code: `M['${name}'] = (() => {\n${s}\nreturn { ${out.join(', ')} };\n})();\n` });
}
pack('test.js');
const script = `const M = {};\n${seen.map((m) => m.code).join('')}`;

// 只许跑这几段：把每段的指纹写进安全头
const mark = (s) => `'sha256-${createHash('sha256').update(s).digest('base64')}'`;
let html = read('index.html');
const swap = (a, b) => {
  if (html.split(a).length !== 2) throw new Error('index.html 里找不到：' + a);
  html = html.replace(a, () => b);
};
const [style, early] = [read('style.css'), read('early.js')];
swap('<script src="early.js"></script>', `<script>${early}</script>`);
swap('<link rel="stylesheet" href="style.css" />', `<style>${style}</style>`);
swap(
  '<script type="module" src="test.js"></script>',
  `<script type="module">${script}</script>`,
);
let head = read('_headers');
head = head.replace("script-src 'self'", `script-src ${mark(early)} ${mark(script)}`);
head = head.replace("style-src 'self'", `style-src ${mark(style)}`);
if (head.split('sha256-').length !== 4) throw new Error('_headers 里的安全头变了，指纹填不进去');

rmSync(to, { recursive: true, force: true });
mkdirSync(to);
writeFileSync(new URL('index.html', to), html);
writeFileSync(new URL('_headers', to), head);
cpSync(new URL('art/', from), new URL('art/', to), { recursive: true });
cpSync(new URL('link.js', from), new URL('link.js', to)); // 自动测试要单独用它
console.log(`测试页并成一个文件，${(html.length / 1024).toFixed(0)} KB`);
