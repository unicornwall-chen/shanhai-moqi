# 從去背插圖自動算出「厚度」：R/G＝表面朝向、B＝鼓起高度。遊戲用它把平面插圖撐成有體積的立體模型
# 用法：python tools/relief.py            → 處理 art/creatures、art/characters 全部圖
import numpy as np, cv2, glob, os
from scipy.sparse import coo_matrix
from scipy.sparse.linalg import spsolve
N=160
def inflate(mask):          # 解 ∇²h=-2、邊界為 0，再開根號：手腳變圓柱、頭變圓球、身體變厚
    idx=-np.ones(mask.shape,int); ys,xs=np.where(mask); idx[ys,xs]=np.arange(len(ys)); n=len(ys)
    r=[np.arange(n)];c=[np.arange(n)];v=[np.full(n,4.)]
    for dy,dx in((1,0),(-1,0),(0,1),(0,-1)):
        q=idx[np.clip(ys+dy,0,N-1),np.clip(xs+dx,0,N-1)]; k=q>=0; r.append(np.arange(n)[k]); c.append(q[k]); v.append(np.full(k.sum(),-1.))
    h=spsolve(coo_matrix((np.concatenate(v),(np.concatenate(r),np.concatenate(c))),shape=(n,n)).tocsc(),np.full(n,2.)); o=np.zeros(mask.shape,np.float32); o[ys,xs]=np.sqrt(np.maximum(h,0)); return o/N
def build(f):
    im=cv2.imread(f,cv2.IMREAD_UNCHANGED).astype(np.float32); a=im[...,3]/255; g=cv2.cvtColor(im[...,:3].astype(np.uint8),cv2.COLOR_BGR2GRAY).astype(np.float32)/255
    m=(cv2.resize(a,(N,N),interpolation=cv2.INTER_AREA)>.86); m[0]=m[-1]=False; m[:,0]=m[:,-1]=False
    n,l,s,_=cv2.connectedComponentsWithStats(m.astype(np.uint8)); m=np.isin(l,[i for i in range(1,n) if s[i,4]>12])
    z=inflate(m); z=np.minimum(z,.16)/.16; z=1-(1-z)**1.25; z*=.16; S=512
    Z=cv2.GaussianBlur(cv2.resize(z,(S,S),interpolation=cv2.INTER_CUBIC),(0,0),4.2)
    G=cv2.resize(g*a+(1-a)*.8,(S,S),interpolation=cv2.INTER_AREA); det=(cv2.GaussianBlur(G,(0,0),1.6)-cv2.GaussianBlur(G,(0,0),9))*(.012 if "/scene/" in f else .005)*cv2.resize(m.astype(np.float32),(S,S))   # 筆觸也帶一點起伏
    if '/bld_' in f: Z=Z*.30                                                      # 建築本來就是平的，只留淡淡的起伏
    if '/kiln' in f: Z=Z*.35                                                     # 土窯是大圓頂，鼓太高會像石頭
    H=Z+det; gx=cv2.Sobel(H,cv2.CV_32F,1,0,ksize=3)/8*S; gy=cv2.Sobel(H,cv2.CV_32F,0,1,ksize=3)/8*S; nz=1/np.sqrt(gx**2+gy**2+1); nx,ny=-gx*nz,gy*nz
    out=np.dstack([np.clip(Z/.2,0,1),ny*.5+.5,nx*.5+.5])*255; o=f.replace('/creatures/','/relief/').replace('/characters/','/relief/').replace('/scene/','/relief/'); os.makedirs('art/relief',exist_ok=True); cv2.imwrite(o,np.clip(out,0,255).astype(np.uint8))
if __name__=="__main__":
    for f in sorted(glob.glob('art/creatures/*.png')+glob.glob('art/characters/*.png')+[q for q in glob.glob('art/scene/*.png') if '/mt' not in q]): build(f)

# 選章畫面的縮圖，由各章畫卷自動產生
for f in sorted(glob.glob('art/ui/ground_*.jpg')): cv2.imwrite(f.replace('ground_','thumb_'),cv2.resize(cv2.imread(f),(600,400),interpolation=cv2.INTER_AREA)[20:350],[cv2.IMWRITE_JPEG_QUALITY,86])
