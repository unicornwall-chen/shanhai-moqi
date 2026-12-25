# 收正式的立體擺設、山屏、標題、卡背、圖示、結局大圖
# 用法：python3 tools/intake_scene.py 擺設資料夾 標題與結局資料夾   （檔名用中文名，見下方對照）
import cv2,numpy as np,sys,glob,subprocess,tempfile,os
from PIL import Image,ImageDraw,ImageFont
T=tempfile.mkdtemp(); S,U=sys.argv[1:3]
rd=lambda f: cv2.imdecode(np.fromfile(f,np.uint8),cv2.IMREAD_COLOR)
def find(d,n): F=[f for f in glob.glob(f'{d}/{n}.*')]; return F[0] if F else None
# ---------- 樹、窯、燈籠、蘆葦 ----------
P={'tree_peach':('桃樹',['--holes','40']),'tree_pine':('松樹',['--holes','40']),'tree_maple':('楓樹',['--holes','40']),'tree_dead':('枯樹',['--holes','60:900,1000,1220,1840']),'lantern':('燈籠',[]),'kiln':('土窯',[]),'reed':('蘆葦',['--holes','30']),'tree_line':('沒畫完的樹',['--white','14,11','--tone','1.7,6'])}
for k,(n,opt) in P.items():
    f=find(S,n)
    if not f: continue
    i=rd(f).astype(np.float32); a=i.min(2); bg=a[cv2.erode((a>240).astype(np.uint8),np.ones((9,9)))>0]; w=min(250.5,np.percentile(bg,1)-.5); i=np.clip(i*255/w,0,255)
    m=cv2.morphologyEx((i.min(2)<(236 if k=='tree_line' else 214)).astype(np.uint8),cv2.MORPH_OPEN,np.ones((2,2))); ys=np.where(m.sum(1)>3)[0]; xs=np.where(m.sum(0)>3)[0]; x0,x1,y0,y1=xs[0],xs[-1],ys[0],ys[-1]
    if k!='lantern': r=m[int(y1-(y1-y0)*.12):y1]; q=np.where(r.sum(0)>1)[0]; cx=(q[0]+q[-1])/2            # 以根部對齊格位中心
    else: cx=(x0+x1)/2
    if k=='kiln': y0=min(y0,96)                                                                 # 把淡淡的窯煙也留在畫面裡
    hw=max(cx-x0,x1-cx); s=min(500/hw,860/(y1-y0))
    big=cv2.resize(i.astype(np.uint8),(2048,2048),interpolation=cv2.INTER_LANCZOS4); big=cv2.warpAffine(big,np.float32([[1,0,1024-2*cx],[0,1,0]]),(2048,2048),borderValue=(255,255,255)); cv2.imwrite(f'{T}/{k}.png',big)
    if '--holes' in opt and ':' in opt[1]: dx=int(1024-2*cx); a0,b0=opt[1].split(':'); v=[int(z) for z in b0.split(',')]; opt=['--holes',f'{a0}:{v[0]+dx},{v[1]},{v[2]+dx},{v[3]}']
    subprocess.run([sys.executable,'tools/cutout.py',f'{T}/{k}.png',f'{T}/{k}_o.png','--scale',f'{s:.4f}','--foot','0.885']+opt,check=True)
    o=cv2.imread(f'{T}/{k}_o.png',-1); cv2.imwrite(f'art/scene/{k}.png',cv2.resize(o,(640,640),interpolation=cv2.INTER_AREA))
# ---------- 山屏：天空去掉，山腰的雲霧保留成半透明 ----------
for j,n in enumerate(('山屏_遠','山屏_中','山屏_近'),1):
    f=find(S,n)
    if not f: continue
    i=rd(f).astype(np.float32); H,W=i.shape[:2]; dark=255-cv2.GaussianBlur(i,(0,0),1.0).min(2); t=(9,16,22)[j-1]
    top=np.array([(np.where(dark[:,x]>t)[0][:1].tolist() or [H-1])[0] for x in range(W)],np.float32); top=np.minimum(cv2.erode(top.reshape(1,-1),np.ones((1,3))).ravel(),H*.7); yy=np.arange(H,dtype=np.float32)[:,None]
    ink=np.clip(dark/255*1.9,0,1); body=np.clip((yy-top[None,:])/3,0,1); mist=np.clip((yy-top[None,:])/90,0,1)*(.62,.72,.80)[j-1]; al=np.maximum(ink*body,mist*body)
    ys=np.where((dark>t).sum(1)>W*.05)[0][-1]; al*=1-np.clip((yy-(ys-70))/70,0,1)*.55                       # 山腳往下淡掉
    ex=np.minimum(np.arange(W),W-1-np.arange(W))/70.; al*=np.clip(ex,0,1)[None,:]
    A=np.maximum(al,1e-3)[...,None]; c=np.clip((i-255*(1-A))/A,0,255)*.0+i; o=np.dstack([c,al*255]); y0=max(0,int(top.min())-6); o=o[y0:ys]; cv2.imwrite(f'art/scene/mt{j}.png',cv2.resize(np.clip(o,0,255).astype(np.uint8),(1536,int(o.shape[0]*1536/W)),interpolation=cv2.INTER_AREA)); print(n,o.shape)
# ---------- 標題、卡背、圖示、結局 ----------
def cover(f,w,h,sharp=.5):
    i=rd(f); H,W=i.shape[:2]; k=max(w/W,h/H); i=cv2.resize(i,(round(W*k),round(H*k)),interpolation=cv2.INTER_LANCZOS4 if k>1 else cv2.INTER_AREA).astype(np.float32); y,x=(i.shape[0]-h)//2,(i.shape[1]-w)//2; i=i[y:y+h,x:x+w]
    return np.clip(i+(i-cv2.GaussianBlur(i,(0,0),1.5))*sharp,0,255).astype(np.uint8)
def crop(f,m): i=rd(f); h,w=i.shape[:2]; q=int(min(h,w)*m); g=f'{T}/{os.path.basename(f)}.png'; cv2.imencode('.png',i[q:h-q,q:w-q])[1].tofile(g); return g
for n,o,w,h in(('標題背景','art/ui/title_bg.jpg',1920,1080),('修_留白','art/ui/cg_normal.jpg',1920,1080),('修_沈白','art/ui/cg_true.jpg',1920,1080),('卡背','art/ui/card_back.jpg',500,700)):
    f=find(U,n)
    if not f: continue
    g=cover(crop(f,.012),w,h)
    if n=='標題背景':                                                                          # 標題與副標後面鋪一層霧，字才清楚
        yy,xx=np.mgrid[0:h,0:w].astype(np.float32); z=np.exp(-(((xx-1410)/520)**2+((yy-235)/175)**2)**1.3)*.74; pap=np.array((226,240,247),np.float32); g=(g*(1-z[...,None])+pap*z[...,None]).astype(np.uint8)
    cv2.imwrite(o,g,[cv2.IMWRITE_JPEG_QUALITY,90])
f=find(U,'遊戲圖示')
if f:      # 水滴放大，右下角換成遊戲自己的印
    i=rd(f)[176:926,137:887]; im=Image.fromarray(cv2.resize(i,(512,512),interpolation=cv2.INTER_AREA)[...,::-1]); d=ImageDraw.Draw(im); x,y,s=396,396,84; d.rounded_rectangle((x,y,x+s,y+s),9,fill=(184,44,32)); F=ImageFont.truetype('fonts/src/LXGWWenKaiTC-Bold.ttf',36)
    for k,c in enumerate('山海墨契'): d.text((x+s*(.72 if k<2 else .28),y+s*(.29+.43*(k%2))),c,font=F,fill=(248,236,214),anchor='mm')
    im.save('icon.png')
