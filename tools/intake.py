# 收正式人物圖：統一白底、身高與腳底位置，去背後放進 art/characters，最後重算立體圖
# 用法：python3 tools/intake.py 代號 原圖資料夾   （資料夾裡放 代號.png、代號_34.png、代號_side.png、代號_back.png、代號_proud.png、代號_yield.png）
import cv2,numpy as np,sys,os,glob,subprocess,tempfile
who,src=sys.argv[1:3]; T=tempfile.mkdtemp()
WHITE={'guimo':'14,9','guimo_34':'14,7','wumian':'46,4','wumian_side':'34,11'}; FIT={'helian_proud':1.05,'atuo':.7}      # 白衣角色用外框線去背；FIT 是個別縮放
for f in sorted(glob.glob(f'{src}/{who}.png')+[p for k in('34','side','back','proud','yield','face') for p in glob.glob(f'{src}/{who}_{k}.png')]):
    i=cv2.imread(f)[:,:,:3].astype(np.float32); i=i if i.shape[0]==1024 else cv2.resize(i,(1024,1024),interpolation=cv2.INTER_AREA); a=i.min(2)
    bg=a[cv2.erode((a>240).astype(np.uint8),np.ones((9,9)))>0]; w=min(250.5,np.percentile(bg,1)-.5); ys=np.where((a<232).sum(1)>2)[0]; h=ys.max()-ys.min()
    n=os.path.basename(f); cv2.imwrite(f'{T}/{n}',cv2.resize(np.clip(i*255/w,0,255).astype(np.uint8),(2048,2048),interpolation=cv2.INTER_LANCZOS4))
    subprocess.run([sys.executable,'tools/cutout.py',f'{T}/{n}',f'art/characters/{n}','--scale',f'{850/h*FIT.get(n[:-4],1):.4f}','--foot','0.875']+(['--gap','4.5'] if who=='lanyin' else [])+(['--white',WHITE.get(n[:-4],WHITE[who]),'--tone','1.1,6' if who=='guimo' else ('1.35,14' if 'face' in n else '1.9,20')] if who in WHITE else []),check=True)
if '--norelief' not in sys.argv: subprocess.run([sys.executable,'tools/relief.py'],check=True)
