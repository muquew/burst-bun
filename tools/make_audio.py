# 全部音效和音乐都由这里合成：python3 tools/make_audio.py
import numpy as np, subprocess, os, wave
SR=32000; out=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','sounds'); songs=os.path.join(out,'..','music'); rng=np.random.default_rng(4)
T=lambda d:np.arange(int(SR*d))/SR
def sweep(f0,f1,d,k=1.0): t=T(d); f=f0*(f1/f0)**((t/d)**k); return np.sin(2*np.pi*np.cumsum(f)/SR)
def env(n,a=.003,p=3.0): t=np.arange(n)/n; e=(1-t)**p; m=max(1,int(a*SR)); e[:m]*=np.linspace(0,1,m); return e
def lp(x,fc):
    a=1-np.exp(-2*np.pi*np.minimum(np.broadcast_to(fc,x.shape),SR*.45)/SR); y=np.zeros_like(x); s=0.0
    for i in range(len(x)): s+=a[i]*(x[i]-s); y[i]=s
    return y
noise=lambda d:rng.uniform(-1,1,int(SR*d))
def mix(*xs):
    n=max(len(x)+int(o*SR) for x,o in xs); y=np.zeros(n)
    for x,o in xs: i=int(o*SR); y[i:i+len(x)]+=x
    return y
def save(n,x,g=.85):
    x=np.tanh(x*1.1); x=x/np.max(np.abs(x))*g; m=int(.004*SR); x[-m:]*=np.linspace(1,0,m)
    w=wave.open(f'{out}/{n}.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
def pop(f0,f1,d,p=3): x=sweep(f0,f1,d,.6); return x*env(len(x),.002,p)
def wet(d,fc,p=3): x=noise(d); n=len(x); return lp(x,np.linspace(fc,fc*.18,n))*env(n,.002,p)*2.2
save('spit',mix((pop(320,820,.09),0),(wet(.07,3800)*.5,0)),.5)
save('spit_big',mix((pop(150,420,.17),0),(wet(.16,2600)*.9,0),(pop(90,50,.2)*.8,.01)),.75)
save('hit',mix((pop(300,120,.13),0),(wet(.14,3000),0)),.65)
save('hit_big',mix((pop(210,48,.32,2.4)*1.2,0),(wet(.34,2300,2.4)*1.1,0),(pop(520,180,.1)*.5,.015)),.9)
save('eat',mix((pop(240,420,.07),0),(pop(300,560,.08),.085)),.5)
save('wall',mix((pop(900,520,.045),0),(wet(.04,5000)*.4,0)),.4)
t=T(.36); save('boing',np.sin(2*np.pi*np.cumsum(260+150*np.sin(2*np.pi*13*t)*np.exp(-5*t)+180*np.exp(-9*t))/SR)*env(len(t),.003,2.2),.6)
t=T(.75); cr=np.sin(2*np.pi*np.cumsum(170+260*(t/.75)**2+30*np.sin(2*np.pi*24*t))/SR); save('over',mix((np.sign(cr)*.25*np.abs(np.sin(2*np.pi*17*t))+cr*.5,0),(pop(880,860,.09)*.7,.0),(pop(880,860,.09)*.7,.2),(pop(990,970,.09)*.7,.4)),.75)
save('saved',mix((sweep(900,230,.42,.8)*env(int(SR*.42),.02,1.4)*.7,0),(wet(.4,2400,1.4)*.6,0),(pop(523,523,.14),.36),(pop(784,784,.22),.46)),.6)
t=T(1.0); rasp=np.sign(np.sin(2*np.pi*np.cumsum(120*np.exp(-1.6*t)+34)/SR))*np.exp(-3.2*t)*.35
save('burst',mix((pop(130,28,.8,2)*1.6,0),(wet(.9,5200,2.2)*1.7,0),(noise(.03)*1.2,0),(lp(rasp,1200),.05),*[(wet(.08,rng.uniform(1500,3600))*rng.uniform(.3,.7),rng.uniform(.15,.85)) for _ in range(16)]),.98)
def crowd(d): 
    n=int(SR*d); y=np.zeros(n); t=np.arange(n)/SR
    for _ in range(16):
        f=rng.uniform(260,620); g=f*(1+.22*np.exp(-((t-rng.uniform(.15,.4))/.25)**2)); s=2*np.pi*np.cumsum(g*(1+.012*np.sin(2*np.pi*rng.uniform(5,7)*t)))/SR; y+=(np.sin(s)+.5*np.sin(2*s)+.3*np.sin(3*s))*rng.uniform(.4,1)
    return y/16
c=crowd(1.6); e=np.interp(np.arange(len(c))/SR,[0,.18,.7,1.6],[0,1,.75,0]); save('cheer',c*e+lp(noise(1.6),2200)*e*.35,.55)
save('land',mix((pop(180,80,.12),0),(wet(.09,1800)*.6,0)),.5)
save('stomp',mix((pop(95,30,.6,1.8)*1.4,0),(wet(.5,900,2)*1.2,0)),.95)
save('vent',lp(noise(.55),np.linspace(5200,900,int(SR*.55)))*env(int(SR*.55),.03,1.5)*2,.5)
save('empty',mix((pop(200,150,.06),0),(pop(170,120,.08),.08)),.4)
save('click',mix((pop(620,880,.05),0),(pop(880,1100,.05)*.5,.03)),.45)
save('tick',pop(660,655,.12),.5); save('go',mix((pop(988,985,.32,1.8),0),(pop(1318,1314,.3,1.8)*.7,0)),.6)
t=T(.5); save('catch',mix((pop(260,1040,.1)*.9,0),(wet(.07,5200)*.5,0),(pop(1568,1560,.3,2.2)*.45,.05),(pop(2093,2085,.34,2.2)*.35,.09)),.75)
save('back',mix((sweep(1500,240,.26,.6)*env(int(SR*.26),.002,2)*.7,0),(pop(160,60,.22)*1.1,0),(wet(.22,4200)*.8,0)),.85)
save('fire',mix((lp(noise(.9),np.linspace(500,5200,int(SR*.9)))*env(int(SR*.9),.35,1.6)*1.6,0),(pop(392,392,.16,2),.1),(pop(523,523,.16,2),.24),(pop(784,784,.34,1.6),.38)),.7)
save('gift',mix(*[(pop(f,f*.998,.34,1.8)*.7,i*.075) for i,f in enumerate([784,988,1175,1568,2093])]),.6)
save('shell',mix((noise(.012)*1.1,0),*[(pop(rng.uniform(2200,4600),rng.uniform(1800,3000),.05)*rng.uniform(.3,.6),rng.uniform(0,.16)) for _ in range(12)]),.6)
save('full',mix((pop(740,745,.05),0),(pop(990,995,.07)*.8,.03)),.3)
# ---- 乐器 ----
hz=lambda m:440*2**((m-69)/12)
def marimba(m,d=.5,v=1): t=T(d); f=hz(m); return v*(np.sin(2*np.pi*f*t)*np.exp(-6.5*t)+.35*np.sin(2*np.pi*f*3.93*t)*np.exp(-22*t)+.12*np.sin(2*np.pi*f*9.2*t)*np.exp(-60*t))
def pluck(m,d=.6,v=1): # 拨弦
    f=hz(m); n=int(SR/f); b=rng.uniform(-1,1,n); b=np.convolve(np.r_[b,b,b],np.ones(3)/3,'same')[n:2*n]; L=int(SR*d); y=np.zeros(L+n); y[:n]=b
    for i in range(n,L,n): y[i:i+n]=.994*.5*(y[i-n:i]+np.roll(y[i-n:i],1))
    y=y[:L]; y[-400:]*=np.linspace(1,0,400); return v*y*1.3
def tuba(m,d=.32,v=1): t=T(d); f=hz(m); return v*(np.sin(2*np.pi*f*t)+.4*np.sin(4*np.pi*f*t)+.18*np.sin(6*np.pi*f*t))*np.interp(t,[0,.015,d*.6,d],[0,1,.7,0])
def block(f=1500,v=1): return v*pop(f,f*.97,.05,3)
def shake(v=1): x=noise(.05); return v*(x-lp(x,5000))*env(len(x),.004,2)
def kick(v=1): return v*pop(150,45,.2,2.5)
def clap(v=1): x=noise(.12); return v*(lp(x,3400)-lp(x,900))*env(len(x),.001,3)*2.2
save('win',mix(*[(marimba(m,.7)+.5*pluck(m,.7),i*.105) for i,m in enumerate([72,76,79,84,79,84,88])]),.75)
save('lose',mix(*[(marimba(m,.6)+.6*tuba(m-24,.6),i*.2) for i,m in enumerate([67,65,64,60])]),.65)
def er(m,d=.5,v=1): # 二胡似的长音，带点揉弦
    t=T(d); f=hz(m)*(1+.007*np.sin(2*np.pi*5.6*t)*np.minimum(1,t*5)); ph=2*np.pi*np.cumsum(f)/SR; x=sum(np.sin(k*ph)/k**1.25 for k in (1,2,3,4,5,7)); return v*x*np.interp(t,[0,.05,d*.75,d],[0,1,.8,0])*.6
def suona(m,d=.3,v=1): t=T(d); ph=2*np.pi*hz(m)*t+.09*np.sin(2*np.pi*6.5*t); x=np.sin(ph)+.8*np.sin(2*ph)+.65*np.sin(3*ph)+.4*np.sin(4*ph)+.25*np.sin(6*ph); return v*x*np.interp(t,[0,.012,d*.7,d],[0,1,.75,0])*.32
def gong(d=1.4,v=1): t=T(d); return v*sum(np.sin(2*np.pi*f*t*(1-.02*t))*np.exp(-k*t) for f,k in ((196,2),(311,2.6),(437,3.3),(618,4.4),(903,6)))*.35
def cym(v=1): x=noise(.2); return v*(x-lp(x,4200))*env(len(x),.001,3)*1.4
def drum(v=1): return v*mix((pop(170,78,.24,2.6),0),(wet(.05,1500)*.35,0))
def out_song(name,y,L):
    y=y.copy(); y[:SR*2]+=y[L:L+SR*2]; y=y[:L]; y=np.tanh(y*.95); return y
def write(name,y):
    p=f'{out}/_{name}.wav'; w=wave.open(p,'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(y,-1,1)*32767).astype('<i2').tobytes()); w.close()
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i',p,'-c:a','libvorbis','-q:a','2',f'{songs}/{name}.ogg'],check=True); os.remove(p); print(name,round(len(y)/SR,1),'s',os.path.getsize(f'{songs}/{name}.ogg')//1024,'KB')
# 一首曲子分两层：平时只放底下那层；打急了，锣鼓和高音那层跟着响起来。两层一样长，对得上拍
def song(name,bpm,bars,chords,mel,kind):
    b=60/bpm; L=int(bars*4*b*SR); lay=[np.zeros(L+SR*3),np.zeros(L+SR*3)]
    def put(x,beat,h=0): i=int(beat*b*SR); lay[h][i:i+len(x)]+=x
    busy=kind not in('menu','street','story')
    for k in range(bars):
        r,th=chords[k%len(chords)]; o=k*4; tri=[r,r+(3 if th=='m' else 4),r+7]
        if kind=='story': # 只有拨弦和二胡，安安静静
            for s,n in enumerate((r-12,r-5,r,tri[1],r+7,tri[1],r,r-5)): put(pluck(n,.9,.26),o+s*.5)
            for beat,n in mel[k%len(mel)]: put(er(n-12,min(b*1.9,1.4),.24),o+beat); put(marimba(n,.9,.13),o+beat)
            continue
        if kind=='boss':
            for s,v in ((0,.6),(.75,.4),(1.5,.5),(2,.55),(2.75,.4),(3.5,.45)): put(tuba(r-24+(12 if s in(1.5,3.5) else 0),.22,v),o+s)
            for s,v in ((0,.8),(.5,.35),(1,.45),(1.5,.6),(2,.8),(2.75,.45),(3,.6),(3.5,.5)): put(drum(v*.6),o+s)
            for s in (.5,1.5,2.5,3.5): [put(pluck(n,.22,.15),o+s) for n in tri]
        else:
            put(tuba(r-24,.3,.55),o); put(tuba(r-24+7,.3,.5),o+2)
            if kind in('fight2','wave'): put(tuba(r-12,.18,.3),o+1.5); put(tuba(r-12,.18,.3),o+3.5)
            for s in (1,3): [put(pluck(n,.35,.20),o+s) for n in tri]
            if busy: [put(pluck(n,.25,.13),o+s) for s in (1.5,3.5) for n in tri]
            put(kick(.55 if busy else .3),o); put(kick(.5 if busy else .25),o+2)
        for s in range(8): put(shake(.10 if s%2 else .06),o+s*.5)
        if busy: put(clap(.26),o+1); put(clap(.26),o+3); put(kick(.3),o+2.5)
        if k%2: put(block(1500,.16),o+3); put(block(1150,.16),o+3.5)
        m=mel[k%len(mel)]
        for j,(beat,n) in enumerate(m):
            nx=m[j+1][0] if j+1<len(m) else 4
            if kind=='boss': put(er(n-12,min((nx-beat)*b*1.05,1.2),.34),o+beat); put(marimba(n,.4,.2),o+beat)
            elif kind=='street': put(pluck(n,.7,.42),o+beat); put(er(n-12,min((nx-beat)*b,1.1),.2),o+beat); put(marimba(n+12,.4,.08),o+beat)
            elif kind=='wave': put(marimba(n,.4,.36),o+beat); put(suona(n-12,min((nx-beat)*b*.8,.3),.16),o+beat)
            elif kind=='party': put(suona(n,min((nx-beat)*b*.9,.45),.34),o+beat); put(marimba(n-12,.5,.26),o+beat); put(pluck(n,.5,.2),o+beat)
            elif kind=='fight2': put(pluck(n,.6,.5),o+beat); put(marimba(n-12,.4,.18),o+beat)
            else: put(marimba(n,.55,.42),o+beat); put(pluck(n+(12 if busy and k>=bars//2 else 0),.4,.13),o+beat)
            if busy: put(suona(n+(0 if kind=='boss' else 12 if n<77 else 0),min((nx-beat)*b*.9,.5),.30),o+beat,1) # 热闹层：唢呐跟着唱
        if busy:
            for s in range(16):
                a=(.55,.18,.3,.22)[s%4]; put(drum(a*.5),o+s*.25,1)
            put(cym(.4),o,1); put(cym(.3),o+1.5,1); put(cym(.34),o+3,1)
            if k%4==0: put(gong(1.3,.5),o,1)
    a,h=[out_song(name,y,L) for y in lay]; g=.8/np.max(np.abs(a))
    if kind!='party': write(name,a*g)
    if kind=='party': write(name,np.clip((a+h*.75)*g*.8,-1,1))
    elif busy: write(name+'_hot',h*min(g*1.0,.62/np.max(np.abs(h))))
C=[(60,'M'),(57,'m'),(65,'M'),(67,'M')]; D=[(65,'M'),(64,'m'),(62,'m'),(67,'M')]
A=[[(0,79),(.5,76),(1,79),(1.5,81),(2.5,79),(3,76)],[(0,72),(.5,74),(1,76),(2,74),(2.5,72),(3,69)],[(0,69),(.5,72),(1,74),(1.5,77),(2.5,76),(3,74)],[(0,74),(.5,76),(1,74),(2,79),(3,79),(3.5,79)]]
B=[[(0,84),(1,81),(1.5,79),(2,81),(3,77)],[(0,79),(.5,76),(1,79),(2,76),(3,74)],[(0,74),(.5,77),(1,81),(1.5,77),(2,74),(3,72)],[(0,74),(1,79),(1.5,81),(2,83),(3,79)]]
song('fight',152,16,C+C+D+C,A+[A[0],A[1],A[2],[(0,74),(.5,76),(1,79),(2,72),(3,72)]]+B+[A[0],A[1],A[2],[(0,79),(.5,76),(1,74),(2,72)]],'fight')
song('menu',108,8,C+D,A+B,'menu')
# 第二首走小调五声，拨弦主奏
E=[(57,'m'),(57,'m'),(65,'M'),(67,'M')]; F=[(62,'m'),(57,'m'),(65,'M'),(64,'m')]
G=[[(0,81),(.75,79),(1.5,76),(2,79),(3,76)],[(0,74),(.5,76),(1,72),(2,69),(3,72),(3.5,74)],[(0,77),(.75,76),(1.5,74),(2,72),(3,74)],[(0,76),(.5,79),(1,76),(2,74),(3,71)]]
H=[[(0,74),(.5,77),(1,81),(2,79),(3,77)],[(0,76),(1,81),(1.5,79),(2,76),(3,72)],[(0,72),(.5,74),(1,77),(1.5,81),(2,84),(3,81)],[(0,83),(1,80),(2,76),(3,80)]]
song('fight2',164,16,E+E+F+E,G+G[:3]+[[(0,76),(.5,74),(1,72),(2,69),(3,69)]]+H+G[:3]+[[(0,79),(.5,76),(1,74),(2,69)]],'fight2')
# 寿宴：低音鼓打头，二胡拉主旋律
I=[(50,'m'),(50,'m'),(58,'M'),(57,'M'),(50,'m'),(55,'m'),(57,'M'),(50,'m')]
J=[[(0,74),(1,77),(1.5,76),(2,74),(3,81)],[(0,79),(.5,77),(1,76),(2,74)],[(0,74),(.5,77),(1,82),(2,81),(3,77)],[(0,76),(1,73),(2,69),(3,73)],[(0,86),(1,84),(1.5,82),(2,81),(3,77)],[(0,79),(.5,82),(1,79),(2,77),(3,74)],[(0,73),(.5,76),(1,81),(2,79),(3,76)],[(0,74),(2,74),(3,77)]]
song('boss',144,16,I+I,J+J[:4]+[[(0,81),(.5,82),(1,84),(2,86),(3,82)],[(0,82),(1,79),(2,77),(3,79)],[(0,81),(1,85),(2,81),(3,76)],[(0,86),(1,81),(2,74)]],'boss')
# ---- 夜市那一版加的 ----
save('ult',mix((sweep(120,1500,.34,.8)*env(int(SR*.34),.02,.8)*.6,0),(gong(1.1,1.1),.3),(pop(110,34,.6,1.8)*1.5,.3),(wet(.5,5200,2)*.9,.3),*[(suona(m,.32,.5),.34+i*.06) for i,m in enumerate((74,79,86))]),.95)
save('ready',mix(*[(pop(f,f*1.01,.16,1.6)*.6,i*.05) for i,f in enumerate((1175,1568,2349))]),.5)
save('pop',mix((pop(260,900,.05)*.7,0),(pop(420,150,.14,2.4)*1.1,.03),(wet(.16,4200,2.4)*.9,.03),(pop(1300,1290,.09,2)*.25,.04)),.7)
save('bite',mix((pop(620,240,.06),0),(wet(.07,2600),.02),(pop(200,90,.16),.07)),.65)
t=T(.95); save('fuse',(noise(.95)-lp(noise(.95),4200))*(.25+.75*rng.uniform(0,1,len(t)))*np.linspace(.35,1,len(t))*.6+np.sin(2*np.pi*np.cumsum(500+900*(t/.95)**2)/SR)*.12*np.linspace(0,1,len(t)),.4)
t=T(.6); save('clang',mix((sum(np.sin(2*np.pi*f*t)*np.exp(-k*t) for f,k in ((1180,7),(1790,9),(2630,12),(3910,16)))*.4,0),(noise(.01),0)),.55)
save('serve',mix(*[(marimba(m,.5,.7)+pluck(m,.5,.3),i*.07) for i,m in enumerate((79,84,88))],(pop(2093,2085,.4,2)*.3,.2)),.6)
t=T(.5); gr=np.sin(2*np.pi*np.cumsum(330-190*(t/.5)+40*np.sin(2*np.pi*19*t))/SR); save('angry',mix((np.tanh(gr*3)*.5*env(len(t),.01,1.2),0),(pop(140,60,.2),.0),(noise(.02)*.6,.18)),.6)
save('knock',mix((pop(210,96,.16,2.4)*1.2,0),(pop(760,520,.04)*.4,0),(wet(.06,1700)*.5,0)),.65)
save('goal',mix((gong(1.5,1.0),0),*[(suona(m,.26,.8),.02+i*.11) for i,m in enumerate((79,83,86,91))],(cym(.8),0),(cym(.6),.22)),.85)
save('coin',mix((pop(1568,1566,.09,2)*.6,0),(pop(2349,2345,.3,2)*.6,.06)),.4)
save('talk',mix((pop(420,520,.05,1.6),0),(pop(840,900,.04,2)*.25,0)),.35)
save('rocket',mix((sweep(380,1700,.6,.8)*env(int(SR*.6),.04,.9)*.3,0),(noise(.6)*np.linspace(.12,.02,int(SR*.6)),0)),.3)
save('bang',mix((pop(120,40,.5,2)*1.2,0),(wet(.7,4600,2),0),*[(pop(rng.uniform(1800,4200),1500,.04)*.25,rng.uniform(.12,.6)) for _ in range(18)]),.7)
K=[(60,'M'),(64,'m'),(65,'M'),(67,'M'),(57,'m'),(62,'m'),(65,'M'),(67,'M')]
M1=[[(0,76),(1.5,79),(2,81),(3,79)],[(0,76),(1,74),(1.5,72),(2,74)],[(0,72),(1.5,74),(2,77),(3,76)],[(0,74),(2,79),(3,81)],[(0,84),(1.5,81),(2,79),(3,76)],[(0,77),(1,76),(1.5,74),(2,69)],[(0,72),(.5,74),(1,77),(2,81),(3,79)],[(0,79),(1,76),(2,74),(3,71)]]
song('street',96,16,K+K,M1+M1[4:]+M1[:3]+[[(0,74),(1,76),(2,72)]],'street')
N1=[[(0,79),(.5,79),(1,81),(1.5,79),(2,76),(2.5,79),(3,84)],[(0,83),(.5,81),(1,79),(1.5,76),(2,79)],[(0,77),(.5,77),(1,79),(1.5,77),(2,74),(2.5,77),(3,81)],[(0,79),(.5,76),(1,74),(1.5,76),(2,79),(3,79),(3.5,79)]]
N2=[[(0,84),(.75,83),(1.5,81),(2,79),(3,76)],[(0,81),(.75,79),(1.5,76),(2,74),(3,72)],[(0,77),(.5,79),(1,81),(1.5,84),(2,86),(3,84)],[(0,83),(.5,81),(1,79),(1.5,81),(2,83),(3,86)]]
song('wave',172,16,C+C+D+C,N1+N1[:3]+[[(0,79),(.5,76),(1,74),(2,72)]]+N2+N1[:3]+[[(0,79),(.5,81),(1,83),(2,84)]],'wave')
song('story',72,8,[(57,'m'),(65,'M'),(60,'M'),(67,'M'),(57,'m'),(62,'m'),(65,'M'),(67,'M')],[[(0,76),(2,72),(3,74)],[(0,72),(2,69)],[(0,67),(1,72),(2,76)],[(0,74),(3,71)],[(0,72),(2,76),(3,79)],[(0,77),(2,74)],[(0,72),(1,74),(2,69)],[(0,71),(2,74)]],'story')
song('party',132,16,C+D+C+D,[M1[0],M1[1],M1[2],M1[3]]+B+N1+B,'party')
