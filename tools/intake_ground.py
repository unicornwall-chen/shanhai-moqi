# 收正式棋盤畫卷：放大到 2048×1365、補紙紋、四周微暗、右上角加卷名與印章，並產生選章縮圖
# 用法：python3 tools/intake_ground.py 原圖資料夾 [章號…]   （檔名要有卷名，例如 第一章_桃溪卷.jpg、連線地圖_四象卷.jpg）
import cv2,numpy as np,sys,glob
from PIL import Image,ImageDraw,ImageFont
from fontTools.ttLib import TTFont
FB="fonts/src/YujiBoku-Regular.ttf"; FK="fonts/src/LXGWWenKaiTC-Bold.ttf"; CB=set(TTFont(FB).getBestCmap())
font=lambda ch,s: ImageFont.truetype(FB if all(ord(c) in CB for c in ch) else FK,s)
N={1:"桃溪卷",2:"赤窯卷",3:"長城卷",4:"鐘樓卷",5:"寒江卷",6:"百戲卷",7:"歸墨卷",8:"留白卷",11:"四象卷",12:"雙龍卷",13:"群島卷",14:"八陣卷"}
# 棋盤打光偏亮，畫卷先壓深一點：濃度倍率（1 為原圖）、飽和度
TONE={8:(2.6,1.0),14:(1.0,1.15)}
W,H=2048,1365; src=sys.argv[1]; only=[int(q) for q in sys.argv[2:]]; xx=np.arange(W,dtype=np.float32); yy=np.arange(H,dtype=np.float32)[:,None]
for cid,name in N.items():
    F=glob.glob(f'{src}/*{name}*')
    if not F or (only and cid not in only): continue
    i=cv2.imdecode(np.fromfile(F[0],np.uint8),cv2.IMREAD_COLOR); h,w=i.shape[:2]; k=max(W/w,H/h); i=cv2.resize(i,(round(w*k),round(h*k)),interpolation=cv2.INTER_LANCZOS4); y0,x0=(i.shape[0]-H)//2,(i.shape[1]-W)//2; g=i[y0:y0+H,x0:x0+W].astype(np.float32)
    g=np.clip(g+(g-cv2.GaussianBlur(g,(0,0),1.6))*.55,0,255)                                   # 放大後補一點銳利
    q,sat=TONE.get(cid,(1.32,1.22)); wh=np.percentile(g.reshape(-1,3),97,axis=0); g=np.clip(wh-(wh-g)*q,0,255); m=g.mean(2,keepdims=True); g=m+(g-m)*sat
    rng=np.random.default_rng(cid); fib=cv2.GaussianBlur(rng.random((H,W)).astype(np.float32),(0,0),sigmaX=5,sigmaY=.7)-.5; g=g+(fib*30)[...,None]
    v=np.minimum(np.minimum(xx/90,(W-1-xx)/90)[None,:],np.minimum(yy/70,(H-1-yy)/70)); g=np.clip(g*(.88+.12*np.clip(v,0,1))[...,None],0,255)
    c0=g[60:480,1840:2000]; dark=c0.mean()<150
    if c0.std()>16:                                                                          # 卷名底下有景物就先刷一層淡霧
        z=np.exp(-(((xx-1920)/120)**2)[None,:]-((yy-250)/250)**2)**.6; g=g*(1-z[...,None]*.72)+(np.percentile(c0.reshape(-1,3),88,axis=0))*z[...,None]*.72
    im=Image.fromarray(g.astype(np.uint8)[...,::-1]); d=ImageDraw.Draw(im); ink=(238,228,206) if dark else (38,34,36)
    for j,c in enumerate(name): d.text((1920,96+j*104),c,font=font(c,96),fill=ink,anchor="mm")
    x,y,s=1880,372,84; d.rounded_rectangle((x,y,x+s,y+s),s*.08,fill=(178,40,30)); cs=s*.44
    for j,c in enumerate("山海墨契"): d.text((x+s*.5+(cs*.52 if j<2 else -cs*.52),y+s*.27+(j%2)*cs*1.03),c,font=font(c,int(cs)),fill=(244,232,212),anchor="mm")
    im.save(f'art/ui/ground_{cid}.jpg',quality=88); t=im.resize((600,400),Image.LANCZOS).crop((0,20,600,350)); t.save(f'art/ui/thumb_{cid}.jpg',quality=86); print(cid,name,'深色' if dark else '',round(float(c0.std()),1))
