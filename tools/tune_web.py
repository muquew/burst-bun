# 打包后的收尾：python3 tools/tune_web.py <网页包目录>
# 一是改引擎导出的 index.js 十来处、声音脚本一处，找不到就报错停下，免得换了引擎版本悄悄失效；二是把加载页要说的话填进 index.html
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
# 画面能自己转九十度（见 shell.html 里的 burstTurn）：量大小、算手指在哪，都照转过以后的来
swap(
    "width=Math.floor(window.innerWidth*scale);height=Math.floor(window.innerHeight*scale)}"
    "const csw=`${Math.floor(width/scale)}px`;const csh=`${Math.floor(height/scale)}px`;",
    "const box=window.burstBox();"
    "width=Math.floor(box[0]*scale);height=Math.floor(box[1]*scale);dress=box}"
    # 原来是拿像素数倒推，会少一个点，手机上右边和下边就露出一条缝
    "const csw=`${dress?dress[0]:Math.floor(width/scale)}px`;"
    "const csh=`${dress?dress[1]:Math.floor(height/scale)}px`;",
)
swap(
    "let width=dWidth;let height=dHeight;if(noResize)",
    "let width=dWidth;let height=dHeight;let dress=null;if(noResize)",
)
swap(
    "computePosition:function(evt,rect){const canvas=GodotConfig.canvas;",
    "computePosition:function(evt,rect){const canvas=GodotConfig.canvas;"
    "if(window.burstSpun()){const box=window.burstBox();"
    "return[evt.clientY*canvas.width/box[0],(innerWidth-evt.clientX)*canvas.height/box[1]]}",
)
# 全屏的是整个网页，不是画布：浏览器不许全屏的那个元素自己转
swap(
    "return 1}const canvas=GodotConfig.canvas;try{const promise=(canvas.requestFullscreen",
    "return 1}const canvas=document.documentElement;try{const promise=(canvas.requestFullscreen",
)
swap(
    "if(elem){return elem===GodotConfig.canvas}", "if(elem){return elem===document.documentElement}"
)
swap("function change_cb(evt){if(evt.target===canvas){", "function change_cb(evt){{")
# 显卡里的东西被系统收走时，原来弹一句英文
swap('alert("WebGL context lost, please reload the page")', "window.burstLost()")
open(p, "w").write(s)

# 联机怎么直连，和测试页用的是同一份（server/page/link.js），后半截只有测试页用得着
link = os.path.join(os.path.dirname(__file__), "../server/page/link.js")
s = open(link, encoding="utf8").read()
link = s.split("// 一个 STUN 问一问")[0].replace("export class", "class")
if "export" in link:
    sys.exit("tune_web: link.js 里还有没去掉的 export")
p = os.path.join(d, "index.html")
s = open(p, encoding="utf8").read()
swap("/* LINK */", link)
open(p, "w", encoding="utf8").write(s)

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
