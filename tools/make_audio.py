# 全部音效和音乐都由这里合成：python3 tools/make_audio.py
import numpy as np, subprocess, os, wave
SR=32000; out=os.path.join(os.path.dirname(__file__),'..','assets'); rng=np.random.default_rng(4)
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
def song(name,bpm,bars,chords,mel,busy):
    b=60/bpm; L=int(bars*4*b*SR); y=np.zeros(L+SR*2)
    def put(x,beat): i=int(beat*b*SR); y[i:i+len(x)]+=x
    for k in range(bars):
        r,th=chords[k%len(chords)]; o=k*4; put(tuba(r-24,.3,.55),o); put(tuba(r-24+(7 if th!='d' else 5),.3,.5),o+2)
        tri=[r,r+(3 if th=='m' else 4),r+7]
        for s in (1,3): [put(pluck(n,.35,.20),o+s) for n in tri]
        if busy: [put(pluck(n,.25,.13),o+s) for s in (1.5,3.5) for n in tri]
        for s in range(8): put(shake(.10 if s%2 else .06),o+s*.5)
        put(kick(.55 if busy else .3),o); put(kick(.5 if busy else .25),o+2)
        if busy: put(clap(.28),o+1); put(clap(.28),o+3); put(kick(.3),o+2.5)
        if k%2: put(block(1500,.16),o+3); put(block(1150,.16),o+3.5)
        for beat,m in mel[k%len(mel)]: put(marimba(m,.55,.42),o+beat); put(pluck(m+(12 if busy and k>=bars//2 else 0),.4,.13),o+beat)
    y[:SR*2]+=y[L:L+SR*2]; y=y[:L]; y=np.tanh(y*.95); y=y/np.max(np.abs(y))*.8
    p=f'{out}/_{name}.wav'; w=wave.open(p,'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y*32767).astype('<i2').tobytes()); w.close()
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i',p,'-c:a','libvorbis','-q:a','3',f'{out}/{name}.ogg'],check=True); os.remove(p); print(name,round(L/SR,1),'s')
C=[(60,'M'),(57,'m'),(65,'M'),(67,'M')]; D=[(65,'M'),(64,'m'),(62,'m'),(67,'M')]
A=[[(0,79),(.5,76),(1,79),(1.5,81),(2.5,79),(3,76)],[(0,72),(.5,74),(1,76),(2,74),(2.5,72),(3,69)],[(0,69),(.5,72),(1,74),(1.5,77),(2.5,76),(3,74)],[(0,74),(.5,76),(1,74),(2,79),(3,79),(3.5,79)]]
B=[[(0,84),(1,81),(1.5,79),(2,81),(3,77)],[(0,79),(.5,76),(1,79),(2,76),(3,74)],[(0,74),(.5,77),(1,81),(1.5,77),(2,74),(3,72)],[(0,74),(1,79),(1.5,81),(2,83),(3,79)]]
song('fight',152,16,C+C+D+C,A+[A[0],A[1],A[2],[(0,74),(.5,76),(1,79),(2,72),(3,72)]]+B+[A[0],A[1],A[2],[(0,79),(.5,76),(1,74),(2,72)]],True)
song('menu',108,8,C+D,A+B,False)
