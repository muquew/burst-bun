# 字体瘦身：只留游戏里真用到的字。改了文案就重跑一次。
import re,glob,os
from fontTools import subset
from fontTools.ttLib import TTFont
d=os.path.dirname(os.path.abspath(__file__)); txt=''.join(open(f,encoding='utf8').read() for f in glob.glob(d+'/../scripts/*.gd'))
txt=''.join(re.sub(r'(?m)#(?![0-9a-fA-F]{6}).*$','',l) for l in txt.splitlines(True))
need=set(c for c in txt if 126<ord(c)<0x10000)|set(map(chr,range(32,127)))
have=set(map(chr,TTFont(d+'/kuaile-full.ttf').getBestCmap())); miss=need-have
print('字数',len(need),'缺字',''.join(sorted(miss)) or '无')
o=subset.Options(); o.layout_features=[]; o.hinting=False; f=subset.load_font(d+'/kuaile-full.ttf',o); s=subset.Subsetter(o); s.populate(text=''.join(need&have)); s.subset(f); subset.save_font(f,d+'/../assets/kuaile.ttf',o); print(os.path.getsize(d+'/../assets/kuaile.ttf'),'字节')
