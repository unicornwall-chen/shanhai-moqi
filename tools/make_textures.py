# 產生畫卷地面、地格、骰子、卡背、雜訊等貼圖
import numpy as np, cv2, json, os, sys
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0,'tools'); from make_art import noise
FB="fonts/src/YujiBoku-Regular.ttf"; FK="fonts/src/LXGWWenKaiTC-Bold.ttf"
from fontTools.ttLib import TTFont
CB=set(TTFont(FB).getBestCmap())
def font(ch,s): return ImageFont.truetype(FB if all(ord(c) in CB for c in ch) else FK,s)
os.makedirs('art/ui',exist_ok=True); os.makedirs('art/cards',exist_ok=True); os.makedirs('art/fx',exist_ok=True)
rng=np.random.default_rng(3)
def paper(h,w,seed=1,base=(236,226,203)):
    n=noise(h,w,340,seed,5)-.5; f=noise(h,w,5,seed+1,2)-.5; fib=cv2.GaussianBlur(rng.random((h,w)).astype(np.float32),(0,0),sigmaX=5,sigmaY=.7)-.5
    return np.clip(np.array(base,np.float32)+ (n*34+f*10+fib*46)[...,None],0,255)
def mult(img,mask,col): m=mask[...,None]; return img*(1-m)+img*np.array(col,np.float32)/255*m
# ---- 畫卷 ----
H,W=1365,2048; g=paper(H,W)
xx=np.arange(W,dtype=np.float32); yy=np.arange(H,dtype=np.float32)[:,None]
def ridge(y0,amp,seed,rough=5): 
    r=noise(8,W,420,seed,rough)[4]; pk=np.abs(noise(8,W,230,seed+9,rough)[4]-.5)*2
    return y0-amp*(r*.65+(1-pk)*.55-.3)
def mountain(img,y0,amp,seed,col,al,fade):
    r=ridge(y0,amp,seed)[None,:]; d=yy-r; m=np.clip(d/3,0,1)*np.exp(-np.clip(d,0,None)/fade)
    tex=noise(H,W,60,seed+3); cut=np.clip((noise(H,W,16,seed+4)-.42)*3,0,1)
    m=m*(.45+.75*tex)*al; edge=np.exp(-np.abs(d)/4)*al*.75*(noise(H,W,30,seed+5)>.36)
    cun=np.exp(-np.clip(d,0,None)/(fade*.5))*np.clip(d/6,0,1)*cut*al*.55   # 皴法
    return mult(img,np.clip(m+edge+cun,0,1),col)
g=mountain(g,300,210,11,(120,146,152),.5,120)
g=mountain(g,430,260,21,(84,118,116),.62,150)
g=mountain(g,560,240,31,(60,98,82),.7,150)
g=mountain(g,W and 1480,300,41,(74,84,74),.6,130)
# 江水
c=780+70*np.sin(xx/330)+36*np.sin(xx/140+1); d=np.abs(yy-c[None,:]); wid=70+36*np.sin(xx/260+2)
riv=np.clip((wid[None,:]-d)/26,0,1); g=mult(g,riv*.55*(.7+.6*noise(H,W,90,55)),(96,142,162))
for k in range(46):
    x0=rng.integers(0,W-160); L=rng.integers(60,170); yc=c[x0]+rng.uniform(-.8,.8)*wid[x0]
    p=np.array([[x0+t*L,yc+4*np.sin(t*7+k)+(c[min(W-1,int(x0+t*L))]-c[x0])] for t in np.linspace(0,1,20)],np.int32); cv2.polylines(g,[p],False,(112,134,140),2,cv2.LINE_AA)
# 霧
fog=np.clip((noise(H,W,380,77,4)-.52)*3.2,0,1)*np.exp(-((yy-640)/230)**2); g=g*(1-fog[...,None]*.7)+np.array((240,232,212))*fog[...,None]*.7
# 桃樹與松
def tree(x,y,s,col):
    cv2.line(g,(int(x),int(y)),(int(x+s*.12),int(y-s*.75)),(70,60,56),max(2,int(s*.07)),cv2.LINE_AA)
    for i in range(int(26)):
        a=rng.uniform(0,6.28); r=s*.5*rng.random()**.5; px=int(x+s*.12+np.cos(a)*r); py=int(y-s*.85+np.sin(a)*r*.62); ov=g.copy(); cv2.circle(ov,(px,py),int(s*rng.uniform(.06,.13)),col,-1,cv2.LINE_AA)
        x0,x1,y0,y1=max(0,px-40),px+40,max(0,py-40),py+40; g[y0:y1,x0:x1]=g[y0:y1,x0:x1]*.45+ov[y0:y1,x0:x1]*.55
for i in range(34):
    x=rng.uniform(40,W-40); y=rng.choice([rng.uniform(560,690),rng.uniform(930,1330)]); tree(x,y,rng.uniform(46,92),(222,140,142) if i%3 else (92,122,92))
vig=np.minimum(np.minimum(xx/90,(W-1-xx)/90)[None,:],np.minimum(yy/70,(H-1-yy)/70)); g=g*(.86+.14*np.clip(vig,0,1))[...,None]
gi=Image.fromarray(np.clip(g,0,255).astype(np.uint8)); dr=ImageDraw.Draw(gi)
def seal(img,xy,txt,s,col=(178,40,30)):
    d=ImageDraw.Draw(img); x,y=xy; d.rounded_rectangle((x,y,x+s,y+s),s*.08,fill=col); n=2; cs=s*.44
    for i,ch in enumerate(txt): d.text((x+s*.5+(cs*.52 if i<2 else -cs*.52),y+s*.27+(i%2)*cs*1.03),ch,font=font(ch,int(cs)),fill=(244,232,212),anchor="mm")
for i,ch in enumerate("桃溪卷"): dr.text((1920,96+i*104),ch,font=font(ch,96),fill=(38,34,36),anchor="mm")
seal(gi,(1880,372),"山海墨契",84); gi.save('/tmp/ground_base.jpg',quality=88)
# ---- 地格 ----
T=256
COL={"wood":(116,152,92),"fire":(205,88,62),"earth":(198,152,82),"metal":(214,208,190),"water":(84,130,166),"none":(190,182,168),"castle":(236,214,160),"gate":(222,196,186),"shrine":(196,180,206),"ferry":(150,186,204),"bell":(224,190,122)}
GL={"wood":"木","fire":"火","earth":"土","metal":"金","water":"水","none":"素","castle":"心","gate":"印","shrine":"祠","ferry":"渡","bell":"鐘"}
for i,(k,cx) in enumerate(COL.items()):
    b=paper(T,T,100+i,cx); w=noise(T,T,70,200+i); b=b*(.80+.34*w)[...,None]
    e=np.minimum.reduce([np.arange(T)[None,:].repeat(T,0),np.arange(T)[:,None].repeat(T,1),T-1-np.arange(T)[None,:].repeat(T,0),T-1-np.arange(T)[:,None].repeat(T,1)]).astype(np.float32)
    ln=np.exp(-((e-15)/2.2)**2)*.75; b=mult(b,ln,(60,50,48)); b=mult(b,np.exp(-e/9)*.5,(90,76,66))
    im=Image.fromarray(np.clip(b,0,255).astype(np.uint8)); d=ImageDraw.Draw(im,"RGBA"); d.text((T/2,T/2+2),GL[k],font=font(GL[k],150),fill=(34,28,30,190 if k!="metal" else 165),anchor="mm")
    im.save(f'art/ui/tile_{k}.jpg',quality=88)
# ---- 骰子圖集 3x2 ----
D=256; at=Image.new("RGB",(D*3,D*2)); P={1:[(0,0)],2:[(-1,-1),(1,1)],3:[(-1,-1),(0,0),(1,1)],4:[(-1,-1),(1,-1),(-1,1),(1,1)],5:[(-1,-1),(1,-1),(0,0),(-1,1),(1,1)],6:[(-1,-1),(1,-1),(-1,0),(1,0),(-1,1),(1,1)]}
for n in range(1,7):
    b=paper(D,D,300+n,(238,232,214)); f=Image.fromarray(np.clip(b,0,255).astype(np.uint8)); d=ImageDraw.Draw(f); r=34 if n==1 else 21
    for x,y in P[n]:
        cx,cy=D/2+x*56,D/2+y*56; col=(186,40,30) if n in(1,4) else (32,30,38); d.ellipse((cx-r-3,cy-r-3,cx+r+3,cy+r+3),fill=(206,196,172)); d.ellipse((cx-r,cy-r,cx+r,cy+r),fill=col)
    at.paste(f,(((n-1)%3)*D,((n-1)//3)*D))
at.save('art/ui/dice.png')
# ---- 卡背 ----
cw,chh=360,504; b=paper(chh,cw,400,(38,46,70)); im=Image.fromarray(np.clip(b,0,255).astype(np.uint8)); d=ImageDraw.Draw(im)
d.rectangle((16,16,cw-17,chh-17),outline=(204,170,98),width=3); d.rectangle((26,26,cw-27,chh-27),outline=(204,170,98),width=1)
for r in range(6): d.ellipse((180-150+r*12,252-150+r*12,180+150-r*12,252+150-r*12),outline=(110,116,140),width=1)
import math
for i,(k,ch) in enumerate((("wood","木"),("fire","火"),("earth","土"),("metal","金"),("water","水"))):
    a=-math.pi/2+i*2*math.pi/5; x,y=180+112*math.cos(a),252+112*math.sin(a); d.ellipse((x-28,y-28,x+28,y+28),fill=COL[k],outline=(24,26,40),width=2); d.text((x,y),ch,font=font(ch,36),fill=(30,26,30),anchor="mm")
seal(im,(138,210),"山海墨契",84); im.save('art/ui/card_back.jpg',quality=90)
# ---- 法器／符咒暫代圖 ----
for c in json.load(open('data/cards.json'))['cards']:
    if c['type']=='creature': continue
    base=(222,206,176) if c['type']=='item' else (228,214,190); b=paper(384,384,500+hash(c['id'])%90,base)
    yy2,xx2=np.mgrid[0:384,0:384]; rr=np.hypot(xx2-192,yy2-192)+ (noise(384,384,50,600+ord(c['id'][1]))-.5)*70
    tint=(150,120,84) if c['type']=='item' else (176,64,52); b=mult(b,np.clip((150-rr)/26,0,1)*.55*(.6+.7*noise(384,384,60,7)),tint)
    im=Image.fromarray(np.clip(b,0,255).astype(np.uint8)); ImageDraw.Draw(im).text((192,192),c['glyph'],font=font(c['glyph'],230),fill=(30,24,28),anchor="mm"); im.save(f"art/cards/{c['id']}.jpg",quality=88)
# ---- 雜訊（R 粗、G 細、B 方向纖維）----
def tile_noise(n,s,seed):
    r=np.random.default_rng(seed); o=np.zeros((n,n),np.float32); a=1;t=0
    for k in range(4):
        q=s*2**k; gg=r.random((q,q)).astype(np.float32); gg=np.pad(gg,2,mode='wrap'); big=cv2.resize(gg,None,fx=n/q,fy=n/q,interpolation=cv2.INTER_CUBIC); m=int(2*n/q); o+=a*big[m:m+n,m:m+n]; t+=a; a*=.55
    o/=t; return (o-o.min())/(o.max()-o.min())
nz=np.dstack([tile_noise(256,4,1),tile_noise(256,16,2),tile_noise(256,8,3)]); cv2.imwrite('art/fx/noise.png',(nz[...,::-1]*255).astype(np.uint8))
# 粒子：葉、墨點、火星
def part(name,fn):
    im=Image.new("RGBA",(128,128),(0,0,0,0)); fn(ImageDraw.Draw(im)); a=np.array(im).astype(np.float32); a[...,3]=cv2.GaussianBlur(a[...,3],(0,0),1.6); a[...,:3]=255; Image.fromarray(a.astype(np.uint8)).resize((64,64),Image.LANCZOS).save(f'art/fx/{name}.png')
part('leaf',lambda d:d.polygon([(64+30*math.sin(math.pi*t),6+116*t) for t in np.linspace(0,1,30)]+[(64-30*math.sin(math.pi*t),6+116*t) for t in np.linspace(1,0,30)],fill=(255,)*4))
part('dot',lambda d:d.ellipse((18,18,110,110),fill=(255,)*4)); part('shard',lambda d:d.polygon([(20,96),(70,10),(112,52)],fill=(255,)*4))
part('spark',lambda d:d.polygon([(64,2),(72,56),(126,64),(72,72),(64,126),(56,72),(2,64),(56,56)],fill=(255,)*4))
# 圖示與標題底
Image.open('/tmp/ground_base.jpg').crop((300,120,1580,840)).resize((1920,1080),Image.LANCZOS).save('art/ui/title_bg.jpg',quality=86)
ic=Image.new("RGB",(256,256),(240,230,208)); seal(ic,(28,28),"山海墨契",200); ic.save('icon.png')
# ---- UI 九宮格面板（毛筆邊框）----
def panel(name,base,ink,a=1.,bw=5,rough=5,S=192,bshade=0.):
    b=paper(S,S,700+len(name),base); yy3,xx3=np.mgrid[0:S,0:S].astype(np.float32); n=(noise(S,S,22,710+len(name))-.5)*rough*2; m=14
    e=np.minimum.reduce([xx3,yy3,S-1-xx3,S-1-yy3])-m; cr=np.hypot(np.clip(m+14-np.minimum(xx3,S-1-xx3),0,None),np.clip(m+14-np.minimum(yy3,S-1-yy3),0,None)); e=np.where(cr>0,np.minimum(e,14-cr),e)+n*.5
    al=np.clip(e+1.5,0,1)*a; ln=np.clip(1-np.abs(e-bw)/ (bw*.62),0,1)*(.55+.7*noise(S,S,26,720+len(name))); b=mult(b,np.clip(ln,0,1),ink) if sum(base)>300 else b*(1-ln[...,None])+np.array(ink,np.float32)*ln[...,None]
    if bshade: b=b*(1-bshade*(yy3/S))[...,None]
    Image.fromarray(np.dstack([np.clip(b,0,255),al*255]).astype(np.uint8)).save(f'art/ui/{name}.png')
panel('panel_paper',(240,231,209),(46,38,40)); panel('panel_dark',(34,36,48),(196,164,98),.94,3.5)
panel('btn',(247,238,214),(46,38,40),1.,4.5,4,bshade=.1); panel('btn_hover',(255,248,226),(178,40,30),1.,5,4); panel('btn_off',(206,198,182),(130,122,118),1.,4,4)
panel('btn_red',(184,48,36),(250,232,196),1.,3.5,4,bshade=.18); panel('btn_red_hover',(206,62,46),(255,244,214),1.,3.5,4)
# 圓形墨暈（影子、擴散）
yy4,xx4=np.mgrid[0:128,0:128].astype(np.float32); r4=np.hypot(xx4-63.5,yy4-63.5)/64
Image.fromarray(np.dstack([np.zeros((128,128,3)),np.clip(1-r4,0,1)**1.4*255]).astype(np.uint8)).save('art/fx/shadow.png')
# 桌面木紋
h,w=512,512; wn=noise(h,w,300,900); g2=np.zeros((h,w),np.float32); yy5=np.arange(h,dtype=np.float32)[:,None]
g2=.5+.5*np.sin((yy5/11+wn*9)*1.0); fine=cv2.GaussianBlur(rng.random((h,w)).astype(np.float32),(0,0),sigmaX=26,sigmaY=.6); fine=(fine-fine.min())/(fine.max()-fine.min())
v=.72+.16*g2+.28*(fine-.5); Image.fromarray(np.clip(np.array((78,54,44),np.float32)*v[...,None],0,255).astype(np.uint8)).save('art/ui/desk.jpg',quality=88)
# ---- 立體書場景：山屏與樹 ----
os.makedirs('art/scene',exist_ok=True)
def mt(name,seed,col,amp,base,w=1536,h=448,fade=150,al=.95):
    r=ridge(base,amp,seed)[:w]; yy6=np.arange(h,dtype=np.float32)[:,None]; d=yy6-r[None,:]; ins=np.clip(d/2.5,0,1)
    tex=noise(h,w,70,seed+3); cut=np.clip((noise(h,w,15,seed+4)-.40)*3,0,1); shade=noise(h,w,120,seed+7)
    v=.55+.55*tex-.42*cut*np.exp(-np.clip(d,0,None)/90)-.35*np.exp(-np.abs(d-4)/5); lit=np.clip((np.gradient(cv2.GaussianBlur(shade,(0,0),7),axis=1)*26)+.5,0,1)
    pap=paper(h,w,seed+9); k=(v*(.72+.5*lit))[...,None]; c=np.array(col,np.float32)*k; mist=np.clip(d/ (h-r.min())*1.15,0,1)[...,None]**1.6; c=c*(1-mist)+pap*mist
    a=ins*al*np.clip((h-yy6)/60,0,1); Image.fromarray(np.dstack([np.clip(c,0,255),a*255]).astype(np.uint8)).save(f'art/scene/{name}.png')
mt('mt1',131,(150,172,178),420,250); mt('mt2',142,(104,140,136),430,290); mt('mt3',157,(70,108,88),360,320)
