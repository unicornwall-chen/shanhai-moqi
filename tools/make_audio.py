# 產生音效 audio/*.ogg（配樂另外由 tools/music.py 處理）
import numpy as np, subprocess, os
SR=44100; rng=np.random.default_rng(5)
def T(d): return np.arange(int(SR*d))/SR
def nz(d): return rng.standard_normal(int(SR*d))
def lp(x,f):
    a=np.exp(-2*np.pi*f/SR); from_=np.zeros_like(x); y=0.
    try:
        from scipy.signal import lfilter; return lfilter([1-a],[1,-a],x)
    except ImportError: return x
def bp(x,lo,hi): return lp(x,hi)-lp(x,lo)
def env(n,a,d): t=np.arange(n)/SR; return np.minimum(1,t/a)*np.exp(-np.maximum(0,t-a)/d)
def pluck(f,d,br=.5,dec=.996):
    from scipy.signal import lfilter
    N=int(SR/f); n=int(SR*d); e=np.zeros(n); b=rng.uniform(-1,1,N); b=np.convolve(b,np.ones(4)/4,'same')*(1-br)+b*br; e[:N]=b
    a=np.zeros(N+2); a[0]=1; a[N]=-dec*.5; a[N+1]=-dec*.5; y=lfilter([1.],a,e); return y*np.minimum(1,np.arange(n)/60)*np.minimum(1,(n-np.arange(n))/2000)
def mix(n,parts):
    o=np.zeros(int(SR*n))
    for at,x,g in parts: i=int(at*SR); x=x[:max(0,len(o)-i)]; o[i:i+len(x)]+=x*g
    return o
def save(name,x,q=4,peak=.85):
    x=x/(np.abs(x).max()+1e-9)*peak; os.makedirs('audio',exist_ok=True)
    p=subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a',str(q),f'audio/{name}.ogg'],input=x.astype(np.float32).tobytes()); assert p.returncode==0
def knock(f,d=.09): t=T(.2); return (np.sin(2*np.pi*f*t*(1-.4*t))*np.exp(-t/d*3)+.5*bp(nz(.2),800,4000)*np.exp(-t/.008))
save('click',knock(900,.05),2,.5); save('step',knock(420,.09),2,.6)
save('dice',mix(1.3,[(a,knock(f,.05),g) for a,f,g in((0,1100,1),(.17,950,.8),(.31,1200,.7),(.43,1000,.55),(.53,1150,.45),(.61,980,.35),(.67,1080,.25))]),3)
save('stamp',mix(.6,[(0,knock(130,.3),1.2),(.0,bp(nz(.2),200,1500)*env(int(SR*.2),.002,.04),1)]),3)
save('flip',bp(nz(.28),1500,7000)*np.sin(np.pi*T(.28)/.28)**2,3,.45)
save('ink',mix(.9,[(0,lp(nz(.9),700)*env(int(SR*.9),.05,.2),2),(.05,np.sin(2*np.pi*(220-120*T(.5))*T(.5))*np.exp(-T(.5)/.12),.6)]),3,.7)
save('hit',mix(.7,[(0,np.sin(2*np.pi*(95-50*T(.6))*T(.6))*np.exp(-T(.6)/.14),1.3),(0,bp(nz(.3),300,3500)*env(int(SR*.3),.001,.05),1.1)]),4)
save('fire',bp(nz(1.1),120,1900)*env(int(SR*1.1),.12,.3)*(1+.6*lp(nz(1.1),30)*9),4)
save('water',bp(nz(1.3),250,2600)*np.sin(np.pi*T(1.3)/1.3)**1.5*(1+.3*np.sin(2*np.pi*7*T(1.3))),4)
save('metal',mix(1.4,[(0,sum(np.sin(2*np.pi*f*T(1.4))*np.exp(-T(1.4)/k) for f,k in((1830,.3),(2744,.22),(4120,.15),(5380,.09))),.5),(0,bp(nz(.25),2500,9000)*env(int(SR*.25),.01,.05),1)]),4)
save('earth',mix(1.2,[(a,lp(nz(.4),420)*env(int(SR*.4),.004,.09),g) for a,g in((0,2),(.12,1.6),(.2,2.3),(.33,1.4),(.46,1.),(.6,.7))]),4)
save('wood',mix(1.,[(a,bp(nz(.35),700,3800)*np.sin(np.pi*T(.35)/.35)**2,g) for a,g in((0,.8),(.14,1),(.3,.9))]+[(.36,knock(300,.12),1.1)]),4)
save('none',lp(nz(.9),900)*env(int(SR*.9),.2,.2),3,.6)
P=[293.66,329.63,392.,440.,493.88,587.33,659.26,783.99,880.]
save('bell',mix(3.2,[(0,sum(a*np.sin(2*np.pi*f*T(3.2))*np.exp(-T(3.2)/k) for f,k,a in((196,1.6,1),(392,1.1,.5),(470,.9,.45),(588,.7,.35),(784,.5,.25),(1060,.3,.15))),.7),(0,bp(nz(.1),300,3000)*env(int(SR*.1),.001,.03),.8)]),4,.8)
save('coin',mix(.8,[(0,pluck(P[6],.6,.9),1),(.08,pluck(P[8],.6,.9),1)]),3,.6)
save('levelup',mix(1.8,[(i*.09,pluck(f,1.4,.7),1) for i,f in enumerate((P[0],P[2],P[3],P[5],P[7]))]),4,.7)
def drum(f=70,d=.3): t=T(.7); return np.sin(2*np.pi*(f*t+18*np.exp(-t/.03)*.03))*np.exp(-t/d)+.25*lp(nz(.7),900)*np.exp(-t/.03)
def drop():      # 墨滴落在紙上：短促上滑的水滴聲，加一點悶響與回音
    t=T(.9); f=430+520*(1-np.exp(-t/.030)); x=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/.075)*np.minimum(1,t/.002); y=x.copy()
    for d,g in((.085,.34),(.17,.17),(.27,.09)): i=int(d*SR); y[i:]+=x[:-i]*g
    return y*.8+lp(nz(.9),420)*env(int(SR*.9),.003,.06)*2.2
save('drop',drop(),4,.6)
