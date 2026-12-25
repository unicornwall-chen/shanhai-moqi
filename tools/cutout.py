# 白底圖去背：主體保持不透明，主體外的淡墨（雲氣、鬚、筆觸）換算成半透明墨色，再加一圈細紙邊
# 用法：python tools/cutout.py 原圖 輸出.png [--soft] [--scale 0.93] [--dy 0]
import sys, numpy as np, cv2, argparse
a=argparse.ArgumentParser(); a.add_argument("src"); a.add_argument("out"); a.add_argument("--soft",action="store_true"); a.add_argument("--scale",type=float,default=1); a.add_argument("--white",default="",help="白衣白底：線條深度門檻,補線半徑"); a.add_argument("--gap",type=float,default=0,help="深色長髮：髮絲間的白縫也挖掉，數字是容許的灰度"); a.add_argument("--tone",default="",help="白衣加深：線條倍率,底色壓暗"); a.add_argument("--punch",default="",help="白衣模式：再挖掉這些點所在的純白空隙，x:y;x:y（去背後 1024 圖的座標）"); a.add_argument("--holes",default="",help="樹木：枝葉間的純白空隙全部挖掉；數字是最小面積，可加 :x0,y0,x1,y1 指定不挖的範圍（原圖座標）"); a.add_argument("--foot",type=float,default=0); a.add_argument("--close",default="",help="局部補強：x0,y0,x1,y1,半徑（原圖座標）"); o=a.parse_args()
im=cv2.imread(o.src).astype(np.float32); H,W=im.shape[:2]
mn=im.min(2); mx=im.max(2); chroma=mx-mn; dark=255-mn
if o.soft:      # 有雲氣：先用彩度找出主體，再補洞、取最大塊
    k=lambda r: cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*r+1,2*r+1))
    d=cv2.GaussianBlur(im[...,0]-im[...,2],(0,0),1.6)          # 藍減紅：雲氣約 -17～1，冷色主體 >4，金色與米色 < -21
    m=((d>4.5)|(d<-21)|((mx<70)&(cv2.GaussianBlur(np.abs(d),(0,0),10)>12))).astype(np.uint8)
    m=cv2.morphologyEx(m,cv2.MORPH_OPEN,k(1)); m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,k(8))
    n,l,st,_=cv2.connectedComponentsWithStats(m)
    for c in range(1,n):
        if st[c,4]<2500: m[l==c]=0
    n,l,st,_=cv2.connectedComponentsWithStats(1-m)
    for c in range(1,n):
        g=dark[l==c].mean()                                      # 純白的洞保持透明，有畫到東西的洞補滿
        if l[0,0]!=c and ((st[c,4]<12000 and g>9) or (st[c,4]<60000 and g>45) or st[c,4]<250): m[l==c]=1
    if o.close:
        x0,y0,x1,y1,r=map(int,o.close.split(',')); z=((dark>70)|(m>0)).astype(np.uint8)[y0:y1,x0:x1]; m[y0:y1,x0:x1]|=cv2.morphologyEx(cv2.copyMakeBorder(z,r,r,r,r,cv2.BORDER_CONSTANT,value=0),cv2.MORPH_CLOSE,k(r))[r:-r,r:-r]
    n,l,st,_=cv2.connectedComponentsWithStats(m)
    for c in range(1,n):
        if st[c,4]<9000: m[l==c]=0
    w=((cv2.GaussianBlur(dark,(0,0),1.5)<3)&(m>0)).astype(np.uint8); n,l,st,_=cv2.connectedComponentsWithStats(w)   # 主體裡夾到的純白背景挖掉
    for c in range(1,n):
        if st[c,4]>700: m[cv2.dilate((l==c).astype(np.uint8),k(2))>0]=0
    body=cv2.GaussianBlur(cv2.morphologyEx(m,cv2.MORPH_OPEN,k(2)).astype(np.float32),(0,0),2.5); body=(body>.5).astype(np.float32)
elif o.white:   # 白衣白底：靠外框線圍出主體，斷線先補起來再從四邊灌背景；衣服裡的純白換成淡紙色
    t,r=map(int,o.white.split(',')); k=lambda q: cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*q+1,2*q+1))
    ln=(cv2.GaussianBlur(dark,(0,0),.8)>t).astype(np.uint8); fat=cv2.dilate(ln,k(r)); n,l,s,_=cv2.connectedComponentsWithStats(1-fat,connectivity=4)
    out=np.isin(l,np.setdiff1d(np.unique(np.concatenate([l[0],l[-1],l[:,0],l[:,-1]])),[0])).astype(np.uint8)
    for q in filter(None,o.punch.split(';')): x,y=map(int,q.split(':')); f0=np.where((ln>0).sum(1)>4)[0][-1]; x,y=int(W/2+(x-512)/(o.scale*.5)),int(f0+(y-o.foot*1024)/(o.scale*.5)); out|=(l==l[y,x]).astype(np.uint8)
    out=cv2.dilate(out,k(r))&(1-ln)                                         # 背景長回到線邊
    body=1-out; body=cv2.morphologyEx(body,cv2.MORPH_OPEN,k(1)); body=body.astype(np.float32)
    lum=np.array((236,243,246),np.float32); w=np.clip((cv2.GaussianBlur(mn,(0,0),1.2)-222)/30,0,1)[...,None]*body[...,None]*(cv2.GaussianBlur(chroma,(0,0),2)<26)[...,None]
    im=im*(1-w)+np.minimum(im,lum)*w
    if o.tone: q,b=map(float,o.tone.split(',')); z=body[...,None]; im=im*(1-z)+np.clip(255-(255-im)*np.where(im>150,q,1+(q-1)*.4)-b,0,255)*z
    mn=im.min(2)
else:           # 乾淨白底：從四邊灌滿背景，再清掉被圍住的純白小區
    bg=(dark<9).astype(np.uint8); n,l,s,_=cv2.connectedComponentsWithStats(bg,connectivity=4)
    keep=np.zeros(n,bool); edge=np.unique(np.concatenate([l[0],l[-1],l[:,0],l[:,-1]])); keep[edge]=True; keep[0]=False
    for i in range(1,n):
        if not keep[i] and s[i,4]>350 and dark[l==i].mean()<max(1.6,o.gap): keep[i]=True
    for i in range(1,n):                                                   # 枝葉之間的小縫：四周是綠色才挖掉，避免誤挖眼白、牙齒
        if not keep[i] and 24<s[i,4]<=4000 and dark[l==i].mean()<5:
            x,y,w,h=s[i,:4]; x0,y0,x1,y1=max(0,x-7),max(0,y-7),x+w+7,y+h+7; q=(l[y0:y1,x0:x1]==i).astype(np.uint8); ring=(cv2.dilate(q,np.ones((13,13)))>0)&(dark[y0:y1,x0:x1]>25)
            if ring.sum()>10: c=im[y0:y1,x0:x1][ring].mean(0); keep[i]=(c[1]>c[2]+6 and c[1]>c[0]+6) or (o.gap>0 and c[0]>c[2]-2 and c.mean()<190)
    if o.holes:
        mn0,_,ex=o.holes.partition(':'); ex=[int(v) for v in ex.split(',')] if ex else [0,0,-1,-1]
        cen=cv2.connectedComponentsWithStats(bg,connectivity=4)[3]
        for i in range(1,n):
            if not keep[i] and s[i,4]>=int(mn0) and dark[l==i].mean()<4.5 and not(ex[0]<=cen[i][0]<=ex[2] and ex[1]<=cen[i][1]<=ex[3]): keep[i]=True
    b=keep[l].astype(np.uint8); body=1-b.astype(np.float32); body=cv2.erode(body,np.ones((3,3)))
body=cv2.GaussianBlur(body,(0,0),1.1)
al=np.clip(dark/255*1.06-.012,0,1)                                         # 白底轉透明
if not o.soft: al=al*(cv2.GaussianBlur(cv2.dilate((body>.5).astype(np.float32),np.ones((5,5))),(0,0),1.2))
ink=np.where(al[...,None]>.004,(im-255*(1-al[...,None]))/np.maximum(al[...,None],.004),im); ink=np.clip(ink,0,255)
A=np.maximum(body,al); C=(im*body[...,None]+ink*(1-body[...,None]))
core=(body>.5).astype(np.uint8) if o.soft else cv2.morphologyEx((body>.5).astype(np.uint8),cv2.MORPH_OPEN,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(41,41)))   # 細枝、髮絲不加紙邊
rim=cv2.GaussianBlur(cv2.dilate(core.astype(np.float32),cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(17,17))),(0,0),2.2)*.95   # 紙邊
paper=np.array((222,238,246),np.float32); oa=A+rim*(1-A); C=(C*A[...,None]+paper*(rim*(1-A))[...,None])/np.maximum(oa[...,None],1e-4)
pm=np.dstack([C*oa[...,None],oa*255]); ys=np.where((body>.5).any(1))[0]; foot=ys[-1]; s=o.scale*.5; cx=W/2; 
ty=(o.foot*1024-foot*s) if o.foot else (512-H/2*s); pm=cv2.warpAffine(cv2.GaussianBlur(pm,(0,0),.6),np.float32([[s,0,512-cx*s],[0,s,ty]]),(1024,1024),flags=cv2.INTER_AREA)
al2=pm[...,3:]; rgb=np.where(al2>1,pm[...,:3]*255/np.maximum(al2,1),240); cv2.imwrite(o.out,np.clip(np.dstack([rgb,al2]),0,255).astype(np.uint8))
print(o.out,"主體底",round((foot*s+ty)/1024,3),"主體頂",round((ys[0]*s+ty)/1024,3))
