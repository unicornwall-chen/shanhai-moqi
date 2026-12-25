# 收正式神獸圖：白底置中、統一大小與腳底位置，去背後放進 art/creatures，並重算立體圖
# 用法：python3 tools/intake_beast.py 原圖資料夾 [卡號…]   （檔名用卡號或中文名都可以，例如 M1.png、藤鹿.jpg）
import cv2,numpy as np,sys,os,glob,json,subprocess,tempfile
sys.path.insert(0,'tools'); src=sys.argv[1]; only=[q for q in sys.argv[2:] if q[0]!='-']; T=tempfile.mkdtemp()
CARDS={c['id']:c for c in json.load(open('data/cards.json'))['cards'] if c['type']=='creature'}
# 白色神獸用外框線去背：線條深度門檻,補線半徑
OPT={'H3':['--white','18,10'],'S2':['--white','60,3'],'J4':['--white','40,3','--tone','1.35,8'],'S4':['--white','20,8','--tone','1.3,6','--punch','560:612'],'N1':['--white','40,3','--tone','1.25,8']}
rd=lambda f: cv2.imdecode(np.fromfile(f,np.uint8),cv2.IMREAD_COLOR)
for k,c in CARDS.items():
    if only and k not in only: continue
    F=[f for n in(k,c['name']) for f in glob.glob(f'{src}/**/{n}.*',recursive=True)]
    if not F: continue
    i=rd(F[0]).astype(np.float32); i=i if i.shape[0]==1024 else cv2.resize(i,(1024,1024),interpolation=cv2.INTER_AREA); a=i.min(2)
    bg=a[cv2.erode((a>240).astype(np.uint8),np.ones((9,9)))>0]; w=min(250.5,np.percentile(bg,1)-.5); i=np.clip(i*255/w,0,255)
    m=(i.min(2)<226).astype(np.uint8); m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((3,3))); ys=np.where(m.sum(1)>4)[0]; xs=np.where(m.sum(0)>4)[0]; x0,x1,y0,y1=xs[0],xs[-1],ys[0],ys[-1]
    s=min(910/(x1-x0),840/(y1-y0))*(.86 if c['cost']<=30 else .93 if c['cost']<=50 else 1)          # 便宜的小獸畫小一點
    big=cv2.resize(i.astype(np.uint8),(2048,2048),interpolation=cv2.INTER_LANCZOS4); dx=1024-(x0+x1)
    big=cv2.warpAffine(big,np.float32([[1,0,dx],[0,1,0]]),(2048,2048),borderValue=(255,255,255)); cv2.imwrite(f'{T}/{k}.png',big)
    subprocess.run([sys.executable,'tools/cutout.py',f'{T}/{k}.png',f'art/creatures/{k}.png','--scale',f'{s:.4f}','--foot','0.875']+OPT.get(k,[]),check=True)
if '--norelief' not in sys.argv:
    import relief
    for k in CARDS:
        if not only or k in only: relief.build(f'art/creatures/{k}.png')
