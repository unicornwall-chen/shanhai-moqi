# 收正式法器與符咒插圖：主體置中、統一大小，紙底往左右延伸成卡片圖框的比例（640×516），放進 art/cards
# 用法：python3 tools/intake_card.py 原圖資料夾 [卡號…]   （檔名用卡號或中文名都可以，例如 I1.jpg、狼毫筆.jpg）
import cv2,numpy as np,sys,glob,json
src=sys.argv[1]; only=sys.argv[2:]; W,H=640,516
for c in json.load(open('data/cards.json'))['cards']:
    k=c['id']
    if c['type']=='creature' or (only and k not in only): continue
    F=[f for n in(k,c['name']) for f in glob.glob(f'{src}/**/{n}.*',recursive=True)]
    if not F: continue
    i=cv2.imdecode(np.fromfile(F[0],np.uint8),cv2.IMREAD_COLOR); i=cv2.resize(i,(1024,1024),interpolation=cv2.INTER_AREA)
    lab=cv2.cvtColor(i,cv2.COLOR_BGR2LAB).astype(np.float32); edge=np.concatenate([lab[:24].reshape(-1,3),lab[-24:].reshape(-1,3)]); d=np.linalg.norm(cv2.GaussianBlur(lab,(0,0),2)-np.median(edge,0),axis=2)
    m=cv2.morphologyEx((d>30).astype(np.uint8),cv2.MORPH_OPEN,np.ones((5,5))); ys=np.where(m.sum(1)>3)[0]; xs=np.where(m.sum(0)>3)[0]; x0,x1,y0,y1=xs[0],xs[-1],ys[0],ys[-1]
    s=min(H*.90/(y1-y0),W*.86/(x1-x0),.72); cx,cy=(x0+x1)/2,(y0+y1)/2
    ty=H/2-cy*s
    if k=='P5': s,cx,ty=.575,512,0                                                             # 天火由畫面頂端落下，貼齊上緣
    o=cv2.warpAffine(i,np.float32([[s,0,W/2-cx*s],[0,s,ty]]),(W,H),flags=cv2.INTER_AREA if s<1 else cv2.INTER_CUBIC,borderMode=cv2.BORDER_REFLECT_101)
    cv2.imwrite(f'art/cards/{k}.jpg',o,[cv2.IMWRITE_JPEG_QUALITY,93]); print(k,c['name'],'縮放',round(s,3),'主體',x1-x0,y1-y0)
