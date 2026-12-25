# 產生暫代美術（水墨風）。Gemini／Grok 的正式圖用同檔名覆蓋 art/ 內檔案即可。
import cairocffi as cairo, numpy as np, cv2, json, math, sys, os
rng=np.random.default_rng(7)
S=512
ELEM={"wood":(74,124,62),"fire":(196,62,38),"earth":(176,124,46),"metal":(150,142,118),"water":(38,92,138),"none":(96,92,92)}
def noise(h,w,scale,seed,octv=4):
    r=np.random.default_rng(seed); out=np.zeros((h,w),np.float32); a=1;t=0
    for o in range(octv):
        gh=max(2,int(h/scale*2**o)+2); gw=max(2,int(w/scale*2**o)+2)
        g=r.random((gh,gw)).astype(np.float32); out+=a*cv2.resize(g,(w,h),interpolation=cv2.INTER_CUBIC); t+=a; a*=.5
    return np.clip(out/t,0,1)
N1=noise(S,S,60,1);N2=noise(S,S,14,2);N3=noise(S,S,160,3);DX=(noise(S,S,18,4)-.5)*14;DY=(noise(S,S,18,5)-.5)*14
YY,XX=np.mgrid[0:S,0:S].astype(np.float32)
class Layer:
    def __init__(s):
        s.sf=cairo.ImageSurface(cairo.FORMAT_A8,S,S); s.c=cairo.Context(s.sf); s.c.set_line_cap(cairo.LINE_CAP_ROUND); s.c.set_line_join(cairo.LINE_JOIN_ROUND)
    def arr(s):
        s.sf.flush(); return np.frombuffer(bytes(s.sf.get_data()),np.uint8).reshape(S,s.sf.get_stride())[:,:S].astype(np.float32)/255
def spline(p,n=26):
    p=[p[0]]+list(p)+[p[-1]]; o=[]
    for i in range(1,len(p)-2):
        a,b,c,d=[np.array(q,float) for q in p[i-1:i+3]]
        for k in range(n):
            t=k/n; o.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    o.append(np.array(p[-2],float)); return np.array(o)
def stroke(L,pts,w0,w1=None,wm=None):
    """粗細會變化的一筆"""
    w1=w0 if w1 is None else w1; wm=max(w0,w1) if wm is None else wm
    q=spline(pts); n=len(q)
    for i in range(n-1):
        t=i/(n-1); w=(1-t)**2*w0+2*t*(1-t)*wm+t*t*w1
        L.c.set_line_width(max(1,w)); L.c.move_to(*q[i]); L.c.line_to(*q[i+1]); L.c.stroke()
def blob(L,pts):
    q=spline(list(pts)+[pts[0]]); L.c.move_to(*q[0]); [L.c.line_to(*p) for p in q[1:]]; L.c.close_path(); L.c.fill()
def ell(L,x,y,a,b,r=0):
    L.c.save();L.c.translate(x,y);L.c.rotate(r);L.c.scale(a,b);L.c.arc(0,0,1,0,7);L.c.restore();L.c.fill()
def ink(m,wet=.5,amp=1.):
    m=cv2.remap(m,XX+DX*amp*.6,YY+DY*amp*.6,cv2.INTER_LINEAR)
    b=cv2.GaussianBlur(m,(0,0),9); edge=np.clip(m-b,0,1)
    return np.clip(m*(1-wet+wet*(.35+.9*N1))+edge*.8*m,0,1)*np.clip(.72+.6*N2,0,1)
def comp(wash,line,col,acc=None,acc_col=(196,52,34)):
    """紙色光暈＋色墨身體＋濃墨線條"""
    col=np.array(col,np.float32); W=ink(wash.arr(),.55); K=ink(line.arr(),.25,.6)
    al=np.clip(W*.95,0,1); rgb=np.ones((S,S,3),np.float32)*col*(.75+.6*N3[...,None])
    k=np.array((26,24,28),np.float32); rgb=rgb*(1-K[...,None])+k*K[...,None]; al=np.maximum(al,K)
    if acc is not None:
        A=ink(acc.arr(),.2,.4)[...,None]; rgb=rgb*(1-A)+np.array(acc_col,np.float32)*A; al=np.maximum(al,A[...,0])
    for fx,fy in FACES:
        m=np.clip(46-np.hypot(XX-fx,YY-fy),0,1)*(1-al); f=np.array((244,226,204),np.float32); rgb=rgb*(1-m[...,None])+f*m[...,None]; al=np.maximum(al,m)
    FACES.clear()
    halo=np.clip(cv2.GaussianBlur((al>.15).astype(np.float32),(0,0),7)*2.4,0,1)*.96   # 紙邊，讓立牌在任何底色都清楚
    paper=np.array((243,236,220),np.float32); a=al[...,None]
    out=paper*(1-a)+rgb*a; return np.dstack([np.clip(out,0,255),np.maximum(halo,al)*255]).astype(np.uint8)
def final(p):            # 正式圖一律 1024 px，暫代圖是 512 px；重跑暫代圖時不覆蓋正式圖
    i=cv2.imread(p,-1) if os.path.exists(p) else None; return i is not None and i.shape[0]>=1024
def save(p,img):
    if p.endswith('.png') and final(p): return
    os.makedirs(os.path.dirname(p),exist_ok=True); cv2.imwrite(p,cv2.cvtColor(img,cv2.COLOR_RGBA2BGRA) if img.shape[2]==4 else cv2.cvtColor(img,cv2.COLOR_RGB2BGR))

FACES=[]
def beast(L,K,A,ln=1.,hi=1.,leg=1.,neck=(0,0),head=1.,horn="",tail="short",mark="",ear="point",fat=1.,wing=False,fang=False,mane=False):
    gx=256; by=300-40*(hi-1)*1.5; bl=118*ln; bh=52*fat; gy=440
    hx=gx-bl-28+neck[0]; hy=by-62+neck[1]
    # 腿
    for i,(x,f) in enumerate([(gx-bl*.72,-10),(gx-bl*.42,10),(gx+bl*.5,-6),(gx+bl*.8,14)]):
        w=22*leg*fat**.5; t=L if i%2==0 else L
        stroke(t,[(x,by+18),(x+f,by+(gy-by)*.5),(x+f*.2-4,gy-6),(x-14,gy)],w*1.5,w*.75,w)
        stroke(K,[(x+f*.2-2,gy-8),(x-16,gy)],7,4)
    blob(L,[(gx-bl,by-10),(gx-bl*.5,by-bh*.95),(gx+bl*.3,by-bh*.8),(gx+bl,by-bh*.55),(gx+bl*1.08,by+8),(gx+bl*.5,by+bh*.75),(gx-bl*.4,by+bh*.85),(gx-bl*1.02,by+bh*.5)])
    stroke(L,[(gx-bl*.75,by-6),((gx-bl+hx)/2-4,(by+hy)/2-8),(hx+10,hy)],62*fat,44*head,52*fat)
    r=36*head; blob(L,[(hx+r,hy-r*.6),(hx-2,hy-r*1.02),(hx-r*1.1,hy-r*.2),(hx-r*1.75,hy+r*.42),(hx-r*1.3,hy+r*.82),(hx,hy+r*.8),(hx+r,hy+r*.4)])
    # 背線
    stroke(K,[(hx+r*.8,hy-r*.7),(gx-bl*.7,by-bh*.9),(gx,by-bh*.98),(gx+bl*.95,by-bh*.55),(gx+bl*1.08,by+10)],4,5,12)
    stroke(K,[(gx-bl*.6,by+bh*.8),(gx,by+bh*.9),(gx+bl*.5,by+bh*.72)],3,3,7)
    stroke(K,[(hx-r*1.7,hy+r*.5),(hx-r*1.1,hy+r*.62),(hx-r*.5,hy+r*.5)],3,2,5); ell(K,hx-r*1.68,hy+r*.36,6*head,5*head)
    ell(K,hx-r*.45,hy-r*.12,6.5*head,7.5*head)
    if ear=="point":
        for d in(0,22): blob(L,[(hx+4+d,hy-r*.7),(hx+10+d,hy-r*1.75),(hx+30+d,hy-r*.6)]); stroke(K,[(hx+4+d,hy-r*.75),(hx+10+d,hy-r*1.75),(hx+28+d,hy-r*.7)],3,3,5)
    elif ear=="round":
        for d in(-6,26): ell(L,hx+8+d,hy-r*1.,15*head,16*head); stroke(K,[(hx-6+d,hy-r*.95),(hx+8+d,hy-r*1.42),(hx+22+d,hy-r*.9)],3,3,5)
    if horn=="deer":
        for d,s in((0,-1),(20,1)):
            stroke(K,[(hx+4+d,hy-r*.8),(hx-6*s+d,hy-r*2),(hx+18*s+d,hy-r*3.1)],10,4,8)
            stroke(K,[(hx-3*s+d,hy-r*1.7),(hx-30+d*.6,hy-r*2.6)],7,3); stroke(K,[(hx+6*s+d,hy-r*2.4),(hx+34+d*.5,hy-r*2.9)],6,3)
    if horn=="one": stroke(K,[(hx-r*.7,hy-r*.6),(hx-r*1.1,hy-r*1.6),(hx-r*.9,hy-r*2.5)],16,3)
    if horn=="nose": stroke(K,[(hx-r*1.45,hy-r*.1),(hx-r*2,hy-r*.8),(hx-r*1.9,hy-r*1.6)],18,3)
    if horn=="two":
        for d in(-4,20): stroke(K,[(hx+d,hy-r*.8),(hx+d+20,hy-r*1.7),(hx+d+4,hy-r*2.5)],13,3)
    if fang: stroke(K,[(hx-r*1.3,hy+r*.62),(hx-r*1.45,hy+r*1.5)],9,2); stroke(K,[(hx-r*.9,hy+r*.68),(hx-r*.95,hy+r*1.35)],7,2)
    tx,ty=gx+bl*1.04,by-14
    if tail=="short": stroke(L,[(tx,ty),(tx+26,ty-20),(tx+34,ty-44)],22,8)
    if tail=="long": stroke(L,[(tx,ty),(tx+46,ty+10),(tx+66,ty-50),(tx+40,ty-104)],20,10,16); stroke(K,[(tx+62,ty-66),(tx+40,ty-106)],13,5)
    if tail=="fox":
        for q in(0,1,2): stroke(L,[(tx-6,ty+4),(tx+40+q*14,ty-20-q*30),(tx+34+q*2,ty-90-q*36)],16,8,46); stroke(A,[(tx+36+q*4,ty-76-q*34),(tx+34+q*2,ty-92-q*36)],20,6)
    if tail=="rat": stroke(K,[(tx,ty+10),(tx+50,ty+40),(tx+90,ty-6),(tx+70,ty-54)],11,3,8)
    if tail=="flame":
        for q in(0,1,2): stroke(A,[(tx-4,ty+2),(tx+30+q*12,ty-34-q*10),(tx+12+q*24,ty-96-q*18)],16,3,26)
    if mark=="stripe":
        for i in range(6): x=gx-bl*.7+i*bl*.3; stroke(K,[(x,by-bh*.8),(x+12,by-bh*.2),(x+4,by+bh*.25)],11,3,9)
    if mark=="spot":
        for i in range(9): ell(K,gx-bl*.7+(i*61%int(bl*1.5)),by-bh*.45+(i*37%int(bh*.9)),6,5)
    if mark=="scale":
        for i in range(5):
            for j in range(2): x=gx-bl*.65+i*bl*.32+j*14; y=by-bh*.35+j*bh*.5; stroke(K,[(x-13,y),(x,y+12),(x+13,y)],2,2,4)
    if mark=="moss":
        for i in range(7): x=gx-bl*.9+i*bl*.28; stroke(A,[(x,by-bh*.75),(x+6,by-bh*1.25)],9,3)
    if mane:
        for i in range(7): t=i/6; x=hx+r*.6+t*(gx-bl*.3-hx); y=hy-r*.8+t*(by-bh-hy+r*.4); stroke(K,[(x,y+16),(x+16,y-12),(x+38,y-24)],16,3,13)
    if wing:
        for i in range(5): stroke(L,[(gx-20,by-bh*.6),(gx+20+i*22,by-bh-70-i*4+i*i*6),(gx+60+i*30,by-bh-130+i*26)],26,6,24); stroke(K,[(gx-14,by-bh*.6),(gx+24+i*22,by-bh-74-i*4+i*i*6),(gx+62+i*30,by-bh-132+i*26)],5,2,5)
def bird(L,K,A,neck=1.,leg=1.,tail=3,crest=1,spread=1.,one=False,flame=False):
    cx,cy=262,280-24*leg; hx,hy=cx-96,cy-96*neck
    for d in([10] if one else [-10,26]):
        stroke(K,[(cx+d,cy+44),(cx+d+8,cy+44+56*leg),(cx+d-6,440)],9,6); [stroke(K,[(cx+d-6,438),(cx+d-6+e,448)],5,2) for e in(-28,-12,18)]
    blob(L,[(cx-70,cy-10),(cx-20,cy-50),(cx+66,cy-16),(cx+96,cy+30),(cx+20,cy+56),(cx-52,cy+36)])
    stroke(L,[(cx-50,cy-4),(cx-92,cy-50*neck),(hx+6,hy)],56,30,38); ell(L,hx,hy,30,27); blob(K,[(hx-22,hy-8),(hx-70,hy+10),(hx-22,hy+12)]); ell(K,hx-6,hy-6,6,7)
    for i in range(tail): stroke(A if flame else L,[(cx+70,cy+20),(cx+130,cy+30+i*22-10*tail),(cx+190,cy-30+i*46-14*tail)],22,5,24); stroke(K,[(cx+80,cy+20),(cx+134,cy+30+i*22-10*tail),(cx+190,cy-30+i*46-14*tail)],3,2,5)
    for i in range(6): x=cx-10+i*14; stroke(L,[(x-10,cy-24),(x+20,cy-90*spread),(x+20+i*20,cy-190*spread+i*22)],30,7,28); stroke(K,[(x-6,cy-24),(x+24,cy-92*spread),(x+22+i*20,cy-192*spread+i*22)],4,3,7)
    for i in range(crest): stroke(A,[(hx+4+i*8,hy-22),(hx+6+i*18,hy-52),(hx+26+i*22,hy-70+i*10)],11,3)
    stroke(K,[(hx+20,hy-20),(cx-60,cy-60*neck),(cx-10,cy-50)],4,4,9); stroke(K,[(cx-60,cy+30),(cx+10,cy+58),(cx+80,cy+38)],3,3,8)
def snake(L,K,A,wing=False,legs=True,wide=1.,flame=False):
    body=[(150,150),(250,120),(330,190),(250,260),(160,310),(210,400),(340,400),(420,330),(440,240)]
    stroke(L,body,44*wide,12,78*wide); stroke(K,[(x+4,y-26*wide*(1-i/11)) for i,(x,y) in enumerate(body)],4,3,9)
    q=spline(body)
    for i in range(18,len(q)-14,13): p=q[i]; ell(K,p[0],p[1],5,4)
    for i in range(24,len(q)-20,11): p=q[i]; t=q[i+1]-q[i]; n=np.array([t[1],-t[0]]); n/=np.hypot(*n)+1e-6; b=p+n*28*wide; stroke(A,[tuple(b),tuple(b+n*22+t*3)],11,2)
    if legs:
        for x,y in((300,240),(230,390)): stroke(K,[(x,y),(x+26,y+36),(x+4,y+54)],13,7); [stroke(K,[(x+4,y+54),(x+4+d,y+68)],5,2) for d in(-18,0,18)]
    hx,hy=136,150; blob(L,[(hx+44,hy-34),(hx-6,hy-40),(hx-58,hy-6),(hx-66,hy+18),(hx-20,hy+34),(hx+40,hy+30)]); ell(K,hx-8,hy-12,8,9)
    stroke(K,[(hx-64,hy+12),(hx-30,hy+16),(hx,hy+12)],3,3,6)
    for d in(0,20): stroke(K,[(hx+14+d,hy-34),(hx+40+d,hy-78),(hx+30+d*1.6,hy-108)],13,3)
    for s in(-1,1): stroke(K,[(hx-58,hy+4),(hx-92,hy+18+s*24),(hx-104,hy+56+s*34)],6,2)
    if wing:
        for i in range(6): stroke(L,[(290,170),(350+i*10,90+i*16),(410+i*12,40+i*42)],28,6,26); stroke(K,[(292,168),(352+i*10,88+i*16),(410+i*12,38+i*42)],4,2,6)
def turtle(L,K,A):
    for x in(150,350): stroke(L,[(x,350),(x-14,410),(x-30,436)],54,36)
    blob(L,[(110,360),(140,240),(256,180),(372,236),(410,356),(260,392)]); stroke(L,[(130,330),(84,280),(74,240)],50,40,46); ell(L,66,228,36,28); ell(K,54,222,6,7)
    stroke(K,[(110,360),(140,240),(256,178),(372,236),(412,358)],7,7,17); stroke(K,[(110,362),(260,394),(412,358)],5,5,12)
    for p in([(200,220),(180,290),(210,370)],[(310,210),(330,290),(306,370)],[(140,290),(256,276),(390,290)]): stroke(K,p,6,6,8)
    stroke(A,[(420,350),(470,300),(430,230),(300,140),(200,130)],20,8,24); ell(A,190,128,20,15)
def fish(L,K,A):
    blob(L,[(70,270),(150,210),(280,200),(380,256),(280,320),(150,326)]); 
    for s in(-1,1): stroke(L,[(370,256),(430,256+s*50),(470,256+s*84)],34,6,34); stroke(K,[(376,256),(432,256+s*52),(470,256+s*86)],4,2,7)
    for i in range(6): stroke(L,[(220,210),(230+i*20,130+i*6),(250+i*34,60+i*22)],26,6,24); stroke(K,[(222,208),(232+i*20,128+i*6),(250+i*34,58+i*22)],4,2,6)
    ell(K,112,258,9,10); stroke(K,[(70,272),(150,208),(280,198),(376,254)],4,4,12); stroke(K,[(74,280),(150,328),(280,322),(376,260)],3,3,8); stroke(K,[(160,226),(178,270),(160,314)],3,3,6)
    for i in range(4): stroke(K,[(210+i*38,240),(224+i*38,264),(210+i*38,288)],2,2,5)
    for i in range(3): stroke(A,[(60+i*130,400+i*8),(130+i*130,380+i*8),(190+i*130,404+i*8)],4,3,9)
def person(L,K,A,hat="",wide=1.,tall=1.,hold="",sash=True,hair="bun",face=True,flat=False):
    cx=256; top_=150-70*(tall-1); hy=top_; w=62*wide
    stroke(L,[(cx-w*.6,hy+66),(cx-w*1.5,hy+150),(cx-w*1.7,hy+210)],52*wide,40,48*wide); stroke(L,[(cx+w*.6,hy+66),(cx+w*1.5,hy+150),(cx+w*1.6,hy+205)],52*wide,40,48*wide)
    blob(L,[(cx-w*.8,hy+52),(cx,hy+40),(cx+w*.8,hy+52),(cx+w*1.0,hy+170),(cx+w*1.6,440),(cx,452),(cx-w*1.6,440),(cx-w*1.0,hy+170)])
    stroke(K,[(cx-w*.2,hy+50),(cx+w*.25,hy+120),(cx-w*.1,hy+176)],5,5,9); stroke(K,[(cx-w*.9,hy+180),(cx-w*1.3,330),(cx-w*1.6,440)],4,5,10); stroke(K,[(cx+w*.9,hy+180),(cx+w*1.3,330),(cx+w*1.6,440)],4,5,10); stroke(K,[(cx+8,hy+190),(cx+18,350),(cx+10,444)],4,3,8); stroke(K,[(cx-w*1.6,440),(cx,454),(cx+w*1.6,440)],5,5,10)
    if sash: stroke(A,[(cx-w*.98,hy+168),(cx,hy+180),(cx+w*.98,hy+166)],24,24,28); stroke(A,[(cx+16,hy+180),(cx+34,hy+230),(cx+22,hy+270)],16,6)
    return cx,hy,w
def head(K,cx,hy,hair="bun",hat="",A=None,L=None):
    # 臉留紙色：先擦掉再補一張紙臉
    FACES.append((cx,hy+4))
    for q in(L,K):
        q.c.save(); q.c.set_operator(cairo.OPERATOR_CLEAR); q.c.arc(cx,hy+4,44,0,7); q.c.fill(); q.c.restore()
    stroke(K,[(cx-40,hy-8),(cx-38,hy+30),(cx,hy+50),(cx+38,hy+30),(cx+40,hy-8)],3,3,6)
    if hair!="none":
        blob(K,[(cx-48,hy+10),(cx-50,hy-26),(cx-10,hy-54),(cx+34,hy-48),(cx+50,hy-14),(cx+48,hy+14),(cx+36,hy-12),(cx+4,hy-24),(cx-32,hy-14)])
        if hair=="bun": ell(K,cx+8,hy-62,20,18)
        if hair=="long": stroke(K,[(cx+40,hy-14),(cx+62,hy+60),(cx+54,hy+190)],26,8,38); stroke(K,[(cx-42,hy-10),(cx-60,hy+60),(cx-58,hy+150)],22,6,28)
        if hair=="tail": stroke(K,[(cx+30,hy-46),(cx+92,hy-40),(cx+104,hy+40)],22,5,28)
        ell(K,cx-16,hy+10,4.5,6); ell(K,cx+16,hy+10,4.5,6); stroke(K,[(cx-7,hy+28),(cx,hy+31),(cx+7,hy+28)],2,2,3)
        for s in(-1,1): stroke(K,[(cx+s*24,hy-2),(cx+s*10,hy-3)],3,2,4)
    if hat=="straw": blob(A,[(cx-104,hy-14),(cx-50,hy-46),(cx,hy-92),(cx+50,hy-46),(cx+104,hy-14),(cx,hy-26)]); stroke(K,[(cx-104,hy-14),(cx,hy-26),(cx+104,hy-14)],4,4,7); stroke(K,[(cx-104,hy-14),(cx,hy-94),(cx+104,hy-14)],4,4,5)
    if hat=="cap": blob(K,[(cx-50,hy-14),(cx-44,hy-74),(cx+44,hy-74),(cx+50,hy-14)]); stroke(A,[(cx-48,hy-20),(cx,hy-26),(cx+48,hy-20)],10,10)
    if hat=="band": stroke(A,[(cx-47,hy-16),(cx,hy-28),(cx+47,hy-16)],13,13)
    if hat=="leaf":
        for d in(-46,-20,8,36): stroke(A,[(cx+d*.5,hy-40),(cx+d,hy-88),(cx+d*1.7,hy-112)],16,3,20)
def build_creature(cid):
    L,K,A=Layer(),Layer(),Layer(); acc=(196,52,34); g=(58,110,58)
    if cid=="M1": beast(L,K,A,ln=.86,hi=1.5,leg=.7,neck=(18,-44),head=.82,horn="deer",mark="spot",fat=.9)
    elif cid=="M2": bird(L,K,A,neck=.9,crest=3); acc=(214,150,60)
    elif cid=="M3": beast(L,K,A,ln=1.12,tail="long",mark="stripe",ear="round",head=1.12)
    elif cid=="M4":
        stroke(L,[(256,412),(240,320),(262,230)],96,70,84); [stroke(K,[(230+i*18,430),(226+i*14,330),(248+i*8,240)],4,3,7) for i in range(4)]
        for a,b,r in((150,170,62),(256,120,78),(362,170,64),(200,220,50),(320,226,50)): ell(L,a,b,r,r*.72)
        for i in range(34): stroke(K,[(130+(i*73)%250,96+(i*47)%150),(146+(i*73)%250,92+(i*47)%150)],8,3)
        ell(K,226,320,8,10);ell(K,268,320,8,10); stroke(K,[(228,356),(248,364),(268,356)],4,4,7); [stroke(K,[(256+s*30,436),(256+s*90,440),(256+s*130,452)],26,5) for s in(-1,1)]
    elif cid=="M5": c=person(L,K,A,wide=1.05); head(K,c[0],c[1],"long","leaf",A,L); acc=g; [stroke(L,[(200,220),(110+i*8,150+i*26),(50+i*10,110+i*52)],24,5,24) for i in range(5)]; [stroke(L,[(312,220),(402-i*8,150+i*26),(462-i*10,110+i*52)],24,5,24) for i in range(5)]
    elif cid=="H1": beast(L,K,A,ln=.72,hi=.9,leg=.6,head=.92,tail="rat",ear="round",fat=.92,neck=(6,22)); stroke(A,[(230,250),(260,196),(250,160)],20,3,26); stroke(A,[(286,256),(310,210),(306,176)],18,3,22); acc=(236,140,40)
    elif cid=="H2": bird(L,K,A,neck=1.25,leg=1.5,one=True,crest=2,flame=True,tail=4); acc=(236,140,40)
    elif cid=="H3": beast(L,K,A,ln=.9,leg=.72,tail="fox",head=.92,fat=.86); acc=(246,232,206)
    elif cid=="H4": beast(L,K,A,ln=1.,leg=.95,tail="flame",ear="point",head=1.08,fang=True); acc=(240,140,36)
    elif cid=="H5": snake(L,K,A,wide=1.12,legs=False); acc=(240,150,40)
    elif cid=="T1": beast(L,K,A,ln=.8,hi=.85,leg=.8,ear="round",tail="long",fat=1.15,head=.95,mark="moss",neck=(6,22)); acc=(96,124,66)
    elif cid=="T2": beast(L,K,A,ln=.98,leg=1.,fang=True,fat=1.3,ear="point",neck=(-6,34),mark="spot")
    elif cid=="T3": turtle(L,K,A); acc=(70,96,70)
    elif cid=="T4": beast(L,K,A,ln=1.02,leg=1.35,horn="nose",fat=1.35,ear="point",neck=(26,40),head=1.16,tail="short",mark="scale")
    elif cid=="T5": c=person(L,K,A,wide=1.5,tall=1.05); head(K,c[0],c[1],"none","cap",A,L); ell(K,240,152,5,8);ell(K,272,152,5,8); stroke(K,[(240,176),(256,178),(272,176)],4,4); acc=(150,96,40); [stroke(K,[(180+i*40,300+(i%2)*40),(196+i*40,330),(184+i*40,372)],3,3,6) for i in range(5)]
    elif cid=="J1": bird(L,K,A,neck=.7,leg=.6,tail=4,crest=2); acc=(200,160,60)
    elif cid=="J2": beast(L,K,A,ln=1.02,fang=True,tail="long",mark="stripe",head=1.05); acc=(200,160,60)
    elif cid=="J3": beast(L,K,A,ln=1.,leg=1.15,mane=True,tail="long",head=1.25,ear="round",fat=1.12)
    elif cid=="J4": beast(L,K,A,ln=1.,hi=1.2,leg=.95,horn="two",mane=True,tail="long",mark="scale",neck=(6,-16)); acc=(200,160,60)
    elif cid=="J5": beast(L,K,A,ln=1.1,wing=True,fang=True,tail="long",mark="stripe",head=1.16,horn="two")
    elif cid=="S1": fish(L,K,A); acc=(120,170,200)
    elif cid=="S2": c=person(L,K,A,wide=.82,tall=.8); head(K,c[0],c[1],"bun","leaf",A,L); acc=(70,140,110)
    elif cid=="S3": snake(L,K,A,wide=.92); acc=(130,180,205)
    elif cid=="S4": bird(L,K,A,neck=1.45,leg=1.7,crest=1,tail=2)
    elif cid=="S5": snake(L,K,A,wing=True,wide=1.08); acc=(200,160,60)
    elif cid=="N1": c=person(L,K,A,wide=.9,tall=.92); head(K,c[0],c[1],"none","",A,L); ell(K,240,166,5,5);ell(K,272,166,5,5); ell(A,232,180,8,6); ell(A,280,180,8,6)
    elif cid=="N2": c=person(L,K,A,wide=1.2); head(K,c[0],c[1],"bun","cap",A,L); [stroke(K,[(256+s*70,40),(256+s*110,220),(256+s*104,350)],3,3) for s in(-1,1)]; stroke(K,[(120,420),(60,120)],7,7); blob(A,[(60,120),(30,60),(100,90)]); [stroke(A,[(190+s*132,190),(190+s*160,110)],12,3) for s in(0,1)]
    elif cid=="N3": beast(L,K,A,ln=1.02,hi=1.3,leg=.95,horn="two",mane=True,tail="flame",mark="scale",neck=(8,-24),head=1.05); acc=(60,60,70)
    return L,K,A,acc
CH={"shenyan":dict(col=(58,78,118),hat="",hair="tail",acc=(196,62,38)),"qinghe":dict(col=(86,136,78),hat="straw",hair="long",acc=(206,168,98)),"lumingjin":dict(col=(206,198,176),hat="cap",hair="bun",acc=(196,152,52)),"lanyin":dict(col=(58,104,140),hat="",hair="long",acc=(226,232,236)),
"helian":dict(col=(176,66,44),hat="band",hair="tail",acc=(236,158,60),w=1.12),"yuepan":dict(col=(176,138,82),hat="cap",hair="bun",acc=(120,84,50),w=1.4),"zhiyuan":dict(col=(148,92,156),hat="",hair="bun",acc=(240,200,90)),"guimo":dict(col=(168,166,162),hat="",hair="bun",acc=(110,110,118)),"wumian":dict(col=(236,233,226),hat="",hair="blank",acc=(196,192,186)),"wumian_face":dict(col=(232,226,214),hat="",hair="long",acc=(178,60,46))}
def chara(k,v,view="front"):
    L,K,A=Layer(),Layer(),Layer(); w=v.get("w",.98)*(.72 if view=="side" else 1); cx,hy,w2=person(L,K,A,wide=w); hr=v["hair"]
    if view=="front":
        if hr=="blank":
            for q in(L,K): q.c.save(); q.c.set_operator(cairo.OPERATOR_CLEAR); q.c.arc(cx,hy+4,44,0,7); q.c.fill(); q.c.restore()
            FACES.append((cx,hy+4)); stroke(K,[(cx-42,hy-12),(cx-40,hy+30),(cx,hy+52),(cx+40,hy+30),(cx+42,hy-12),(cx,hy-46),(cx-42,hy-12)],2,2,4)
        else: head(K,cx,hy,hr,v["hat"],A,L)
    else:                                   # 背面、側面的暫代畫法
        FACES.append((cx+(-8 if view=="side" else 0),hy+4)); s=-6 if view=="side" else 0
        if hr=="blank": stroke(K,[(cx-42,hy-12),(cx-40,hy+30),(cx,hy+52),(cx+40,hy+30),(cx+42,hy-12),(cx,hy-46),(cx-42,hy-12)],2,2,4)
        elif view=="back": blob(K,[(cx-48,hy-10),(cx-36,hy-46),(cx,hy-58),(cx+38,hy-46),(cx+50,hy-8),(cx+42,hy+40),(cx,hy+54),(cx-42,hy+40)])
        else:
            blob(K,[(cx-26,hy-40),(cx+10,hy-56),(cx+42,hy-40),(cx+50,hy),(cx+40,hy+42),(cx+12,hy+34),(cx+6,hy-6),(cx-18,hy-16)]); ell(K,cx-34,hy+8,4.5,6); stroke(K,[(cx-52,hy+16),(cx-56,hy+22),(cx-48,hy+26)],2,2,4); stroke(K,[(cx-46,hy+34),(cx-36,hy+36)],2,2,3)
        if hr in("bun","tail"): ell(K,cx+(20 if view=="side" else 0),hy-62,20,18)
        if hr=="long": stroke(K,[(cx+18-s,hy+10),(cx+20,hy+90),(cx+10,hy+190)],60,24,64) if view=="back" else stroke(K,[(cx+36,hy+10),(cx+54,hy+90),(cx+46,hy+180)],34,10,40)
        if hr=="tail": stroke(K,[(cx+10,hy-50),(cx+46,hy-10),(cx+40,hy+80)],24,6,30)
        if v["hat"]=="straw": blob(A,[(cx-104,hy-14),(cx-50,hy-46),(cx,hy-92),(cx+50,hy-46),(cx+104,hy-14),(cx,hy+2)]); stroke(K,[(cx-104,hy-14),(cx,hy+4),(cx+104,hy-14)],4,4,7)
        if v["hat"]=="cap": blob(K,[(cx-50,hy-10),(cx-44,hy-74),(cx+44,hy-74),(cx+50,hy-10)]); stroke(A,[(cx-48,hy-16),(cx,hy-12),(cx+48,hy-16)],10,10)
        if v["hat"]=="band": stroke(A,[(cx-47,hy-16),(cx,hy-12),(cx+47,hy-16)],13,13)
    f=view=="front"
    if k=="qinghe": stroke(A,[(150,350),(130,420)],60,50) if f else blob(A,[(cx-50,hy+70),(cx+50,hy+70),(cx+60,hy+190),(cx-60,hy+190)])
    if k=="lanyin" and f: blob(K,[(130,330),(390,280),(396,310),(136,362)])
    if k=="lumingjin" and f: [ell(K,cc,154,13,12) for cc in(238,274)]
    if k=="helian": stroke(K,[(390,430),(376,250),(384,130)],12,8); stroke(A,[(384,140),(392,80),(376,40)],22,4,28)
    if k=="yuepan": stroke(K,[(120,430),(112,260)],14,12); blob(K,[(66,200),(158,192),(160,262),(70,268)])
    if k=="zhiyuan":
        if f: blob(A,[(cx,hy-44),(cx+44,hy-20),(cx+42,hy+30),(cx,hy+50)]); ell(K,cx+18,hy+8,5,8)
        for sx in(-1,1): stroke(K,[(cx+sx*110,hy+200),(cx+sx*140,hy+90)],3,3); stroke(A,[(cx+sx*60,hy+60),(cx+sx*120,hy+20),(cx+sx*150,hy+80)],16,4,24)
    if k=="guimo" and f: stroke(L,[(cx,hy+44),(cx-4,hy+90),(cx+4,hy+130)],30,4,26); stroke(K,[(cx-12,hy+48),(cx-6,hy+90),(cx+2,hy+124)],3,2,4)
    return comp(L,K,v["col"],A,v["acc"])
def atuo():
    L,K,A=Layer(),Layer(),Layer(); blob(K,[(150,300),(180,190),(256,150),(336,190),(366,300),(340,400),(256,430),(170,400)]); stroke(K,[(330,220),(390,170),(400,120)],40,6,36); stroke(K,[(170,400),(120,430)],30,8)
    for x in(214,300): FACES.append((x,280))
    o=comp(L,K,(40,36,44),A); im=cv2.cvtColor(o,cv2.COLOR_RGBA2BGRA); 
    for x in(214,300): cv2.circle(im,(x,284),34,(226,240,246,255),-1,cv2.LINE_AA); cv2.circle(im,(x+4,290),15,(34,26,30,255),-1,cv2.LINE_AA); cv2.circle(im,(x+9,283),5,(255,255,255,255),-1,cv2.LINE_AA)
    cv2.rectangle(im,(226,166),(290,226),(30,40,184,255),-1,cv2.LINE_AA); cv2.putText(im,"",(0,0),0,1,(0,0,0,255)); cv2.ellipse(im,(257,350),(22,12),0,0,180,(226,240,246,255),5,cv2.LINE_AA); return cv2.cvtColor(im,cv2.COLOR_BGRA2RGBA)
def main():
    cards=json.load(open("data/cards.json"))["cards"]
    for c in cards:
        if c["type"]!="creature": continue
        L,K,A,acc=build_creature(c["id"]); save(f"art/creatures/{c['id']}.png",comp(L,K,ELEM[c["elem"]],A,acc))
    for k,v in CH.items():
        for vw in("front","side","back") if k not in("wumian_face","shenyan") else ("front",): save(f"art/characters/{k}{'' if vw=='front' else '_'+vw}.png",chara(k,v,vw))
    save("art/characters/atuo.png",atuo())
    ims=[cv2.imread(f"art/creatures/{c['id']}.png",-1) for c in cards if c["type"]=="creature"]+[cv2.imread(f"art/characters/{k}.png",-1) for k in CH]
    t=[]
    for im in ims:
        a=im[...,3:]/255.; t.append(cv2.resize((im[...,:3]*a+np.array((120,120,110))*(1-a)).astype(np.uint8),(230,230),interpolation=cv2.INTER_AREA))
    while len(t)%9: t.append(np.zeros_like(t[0]))
    cv2.imwrite("/tmp/sheet.jpg",np.vstack([np.hstack(t[i:i+9]) for i in range(0,len(t),9)]))
if __name__=="__main__": main()
# ---- 場景用立體樹 ----
def tree_art():
    def out(n,L,K,A,col,acc): os.makedirs('art/scene',exist_ok=True); cv2.imwrite(f'art/scene/{n}.png',cv2.cvtColor(comp(L,K,col,A,acc),cv2.COLOR_RGBA2BGRA))
    def crown(n,col,acc,sd):
        r2=np.random.default_rng(sd); L,K,A=Layer(),Layer(),Layer(); stroke(K,[(250,448),(268,360),(236,290),(262,220)],34,14,24); stroke(K,[(256,320),(330,260),(360,200)],16,6); stroke(K,[(246,300),(180,250),(150,200)],15,6)
        for x,y,r in((256,150,86),(160,190,66),(350,190,70),(210,110,60),(310,110,62),(256,220,60)): ell(L,x,y,r,r*.82)
        for i in range(90): a,q=r2.uniform(0,6.28),r2.uniform(0,1)**.5; ell(A,256+np.cos(a)*q*150,168+np.sin(a)*q*92,r2.uniform(3,8),r2.uniform(3,7))
        out(n,L,K,A,col,acc)
    crown("tree_peach",(222,138,146),(196,70,90),9); crown("tree_maple",(206,104,52),(168,48,30),12)
    L,K,A=Layer(),Layer(),Layer(); stroke(K,[(262,448),(250,400),(258,345)],32,20,26)
    for y,w in((330,150),(250,126),(176,98),(112,66)): blob(L,[(256-w,y+26),(256-w*.5,y-14),(256,y-44),(256+w*.5,y-12),(256+w,y+28),(256,y+38)]); [stroke(K,[(256-w*.8+i*w*.27,y+20),(256-w*.7+i*w*.27,y-4)],5,2) for i in range(7)]
    out("tree_pine",L,K,A,(84,122,86),(50,84,60))
    L,K,A=Layer(),Layer(),Layer(); stroke(L,[(250,448),(270,340),(232,240),(262,110)],52,12,36)
    for p,w in(([(262,330),(350,270),(400,180)],24),([(244,280),(160,220),(120,130)],22),([(240,220),(310,160),(330,80)],16),([(160,220),(110,210),(70,170)],12),([(350,270),(420,260),(450,220)],12)): stroke(L,p,w,4)
    stroke(K,[(238,440),(256,340),(222,244),(252,120)],5,3,9); out("tree_dead",L,K,A,(108,92,84),(80,60,50))
    L,K,A=Layer(),Layer(),Layer(); stroke(K,[(256,448),(256,150)],12,9); stroke(K,[(256,150),(320,130)],9,6); ell(A,320,220,58,70); [stroke(K,[(320+d,154),(320+d*2.2,220),(320+d,286)],3,3,4) for d in(-26,0,26)]; stroke(K,[(290,152),(350,152)],12,12); stroke(K,[(290,288),(350,288)],12,12); stroke(A,[(320,294),(318,340)],10,4); out("lantern",L,K,A,(200,150,80),(216,66,48))
    L,K,A=Layer(),Layer(),Layer(); blob(L,[(110,440),(120,300),(190,190),(256,160),(322,190),(392,300),(402,440)]); stroke(K,[(110,440),(120,300),(190,190),(256,160),(322,190),(392,300),(402,440)],6,6,12); blob(K,[(206,440),(206,360),(256,320),(306,360),(306,440)]); blob(A,[(222,440),(224,376),(256,346),(288,376),(290,440)]); stroke(K,[(256,160),(250,110),(270,70)],26,8,24); out("kiln",L,K,A,(176,104,70),(255,150,50))
    L,K,A=Layer(),Layer(),Layer()
    for i in range(11): x=150+i*21; h=230+(i*47)%130; stroke(L,[(x,448),(x-6,448-h*.6),(x+18*((i%3)-1),448-h)],9,3); ell(A,x+18*((i%3)-1),448-h,8,26,.15*((i%3)-1))
    out("reed",L,K,A,(132,140,104),(196,168,120))
    L,K,A=Layer(),Layer(),Layer(); stroke(K,[(256,448),(256,250)],3,3); stroke(K,[(256,330),(330,270)],2,2); stroke(K,[(256,300),(190,250)],2,2)
    for x,y,r in((256,180,90),(170,220,60),(342,220,62)): q=[(x+math.cos(a)*r,y+math.sin(a)*r*.85) for a in np.linspace(0,6.28,14)]; blob(L,q); stroke(K,q,2,2,3)
    out("tree_line",L,K,A,(244,242,236),(200,196,190))
if __name__=="__main__": tree_art()
