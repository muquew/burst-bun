# 改引擎导出的 index.js 两处。找不到就报错停下，免得换了引擎版本悄悄失效
import sys
p = sys.argv[1]; s = open(p).read()
def swap(a, b):
    global s
    if s.count(a) != 1: sys.exit('tune_web: 引擎的 index.js 变了，找不到：' + a[:60])
    s = s.replace(a, b)
# 默认先画到一块中转画布，每帧结束再整屏拷一遍，还要停下来等显卡回话。直接画到屏幕上就行
swap('if(contextAttributes.explicitSwapControl&&!contextAttributes.renderViaOffscreenBackBuffer){contextAttributes.renderViaOffscreenBackBuffer=true}', 'contextAttributes.renderViaOffscreenBackBuffer=false;')
# 把声音的出口交给 shell.html 里的 burstSnd，音效不绕引擎
swap('GodotAudio.ctx=ctx;', 'GodotAudio.ctx=window.burstCtx=ctx;')
open(p, 'w').write(s)
