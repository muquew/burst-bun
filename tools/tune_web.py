# 打包后的收尾：python3 tools/tune_web.py <网页包目录>
# 一是改引擎导出的 index.js 五处、声音脚本一处，找不到就报错停下，免得换了引擎版本悄悄失效；二是把加载页要说的话填进 index.html
import json
import os
import sys

d = sys.argv[1]
p = os.path.join(d, "index.js")
s = open(p).read()


def swap(a, b):
    global s
    if s.count(a) != 1:
        sys.exit("tune_web: 引擎导出的文件变了，找不到：" + a[:60])
    s = s.replace(a, b)


# 默认先画到一块中转画布，每帧结束再整屏拷一遍，还要停下来等显卡回话。直接画到屏幕上就行
swap(
    "if(contextAttributes.explicitSwapControl&&!contextAttributes.renderViaOffscreenBackBuffer){contextAttributes.renderViaOffscreenBackBuffer=true}",
    "contextAttributes.renderViaOffscreenBackBuffer=false;",
)
# 画图的指令先过一遍 shell.html 里的 burstGl，重复的不发
swap(
    "var contextHandle=GL.createContext(canvas,contextAttributes);",
    "var contextHandle=GL.createContext(canvas,contextAttributes);"
    "if(contextHandle)window.burstGl(GL.getContext(contextHandle).GLctx);",
)
# 把声音的出口交给 shell.html 里的 burstSnd，音效不绕引擎
swap("GodotAudio.ctx=ctx;", "GodotAudio.ctx=window.burstCtx=ctx;")
# 每一帧先问过 shell.html 里的 burstRaf：选了 30、60 这些档，就由它按屏幕的节拍挑着放行
swap(
    "MainLoop_scheduler_rAF(){MainLoop.requestAnimationFrame(MainLoop.runner)}",
    "MainLoop_scheduler_rAF(){window.burstRaf(MainLoop.runner)}",
)
# 网页大小没变就不量，见 shell.html 里的 burstMoved
swap(
    "function _godot_js_display_size_update(){",
    "function _godot_js_display_size_update(){if(!window.burstMoved())return 0;",
)
open(p, "w").write(s)

# 放音乐时，声音脚本每秒要叫主线程三四百次。攒够四份再叫一次。project.godot 里的声音缓冲也跟着加长了，免得断
p = os.path.join(d, "index.audio.worklet.js")
s = open(p).read()
swap(
    "this.port.postMessage({ 'cmd': 'read', 'data': chunk });",
    "this.eaten = (this.eaten || 0) + chunk;"
    " if (this.eaten >= chunk * 4) {"
    " this.port.postMessage({ 'cmd': 'read', 'data': this.eaten }); this.eaten = 0; }",
)
open(p, "w").write(s)

p = os.path.join(d, "index.html")
s = open(p).read()
codes, words = None, {}
table = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../lang/text.txt")
for line in open(table, encoding="utf8").read().splitlines():
    if not line or line[0] == "#":
        continue
    k, *a = line.split("|")
    if codes is None:
        codes = a
        words = {c: {} for c in codes}
    elif k.startswith("web."):
        for c, t in zip(codes, a):
            words[c][k[4:]] = t or a[codes.index("en")]  # 没翻的用英文
swap(
    "{/*words*/}",
    json.dumps(words, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/"),
)
open(p, "w").write(s)
