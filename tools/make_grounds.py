# 八章畫卷地面的暫代圖。正式圖以同檔名 art/ui/ground_1.jpg～ground_8.jpg 覆蓋
import numpy as np, cv2, sys, math
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0,'tools'); from make_art import noise
from fontTools.ttLib import TTFont
FB="fonts/src/YujiBoku-Regular.ttf"; FK="fonts/src/LXGWWenKaiTC-Bold.ttf"; CB=set(TTFont(FB).getBestCmap())
def font(ch,s): return ImageFont.truetype(FB if all(ord(c) in CB for c in ch) else FK,s)
H,W=1365,2048; xx=np.arange(W,dtype=np.float32); yy=np.arange(H,dtype=np.float32)[:,None]
def mult(img,mask,col): m=mask[...,None]; return img*(1-m)+img*np.array(col,np.float32)/255*m
def over(img,mask,col): m=mask[...,None]; return img*(1-m)+np.array(col,np.float32)*m
def build(cid,name,base,mts,river=None,fog=.7,dots=(),line=False,feature=None):
    rng=np.random.default_rng(cid*7); n=noise(H,W,340,cid,5)-.5; f=noise(H,W,5,cid+1,2)-.5; fib=cv2.GaussianBlur(rng.random((H,W)).astype(np.float32),(0,0),sigmaX=5,sigmaY=.7)-.5
    g=np.clip(np.array(base,np.float32)+(n*34+f*10+fib*46)[...,None],0,255)
    for k,(y0,amp,col,al,fade) in enumerate(mts):
        sd=cid*100+k*13; r=noise(8,W,420,sd,5)[4]; pk=np.abs(noise(8,W,230,sd+9,5)[4]-.5)*2; rd=(y0-amp*(r*.65+(1-pk)*.55-.3))[None,:]; d=yy-rd
        if line: g=mult(g,np.exp(-np.abs(d)/1.6)*al*(noise(H,W,22,sd+5)>.34),col); continue
        m=np.clip(d/3,0,1)*np.exp(-np.clip(d,0,None)/fade); cut=np.clip((noise(H,W,16,sd+4)-.42)*3,0,1); m=m*(.45+.75*noise(H,W,60,sd+3))*al
        g=mult(g,np.clip(m+np.exp(-np.abs(d)/4)*al*.75*(noise(H,W,30,sd+5)>.36)+np.exp(-np.clip(d,0,None)/(fade*.5))*np.clip(d/6,0,1)*cut*al*.55,0,1),col)
    if river:
        for (yc,wd,col,al) in river:
            c=yc+70*np.sin(xx/330+cid)+36*np.sin(xx/140+cid*2); rv=np.clip((wd+wd*.5*np.sin(xx/260+cid)[None,:]-np.abs(yy-c[None,:]))/26,0,1); g=mult(g,rv*al*(.7+.6*noise(H,W,90,cid+55)),col)
            for k in range(int(wd*.55)):
                x0=rng.integers(0,W-160); L=rng.integers(60,170); o=rng.uniform(-.8,.8)*wd; p=np.array([[x0+t*L,c[min(W-1,int(x0+t*L))]+o+4*np.sin(t*7+k)] for t in np.linspace(0,1,20)],np.int32); cv2.polylines(g,[p],False,tuple(float(v*.86) for v in col),2,cv2.LINE_AA)
    fg=np.clip((noise(H,W,380,cid+77,4)-.52)*3.2,0,1)*np.exp(-((yy-640)/260)**2)*fog; g=over(g,fg,[min(255,v+8) for v in base])
    for col,num,lo,hi,al in dots:
        for i in range(num):
            x,y=int(rng.uniform(20,W-20)),int(rng.uniform(420,H-20)); r=int(rng.uniform(lo,hi)); x0,x1,y0,y1=max(0,x-r-2),x+r+3,max(0,y-r-2),y+r+3; ov=g[y0:y1,x0:x1].copy(); cv2.circle(ov,(x-x0,y-y0),r,col,-1,cv2.LINE_AA); g[y0:y1,x0:x1]=g[y0:y1,x0:x1]*(1-al)+ov*al
    if feature: g=feature(g,rng)
    v=np.minimum(np.minimum(xx/90,(W-1-xx)/90)[None,:],np.minimum(yy/70,(H-1-yy)/70)); g=g*(.86+.14*np.clip(v,0,1))[...,None]
    im=Image.fromarray(np.clip(g,0,255).astype(np.uint8)); d=ImageDraw.Draw(im); dk=(38,34,36) if sum(base)>380 else (236,226,206)
    for i,c in enumerate(name): d.text((1920,96+i*104),c,font=font(c,96),fill=dk,anchor="mm")
    x,y,s=1880,372,84; d.rounded_rectangle((x,y,x+s,y+s),s*.08,fill=(178,40,30)); cs=s*.44
    for i,c in enumerate("山海墨契"): d.text((x+s*.5+(cs*.52 if i<2 else -cs*.52),y+s*.27+(i%2)*cs*1.03),c,font=font(c,int(cs)),fill=(244,232,212),anchor="mm")
    im.save(f'art/ui/ground_{cid}.jpg',quality=86)
def wall(g,rng):          # 蜿蜒的城牆
    c=(470+60*np.sin(xx/210)+34*np.sin(xx/90)).astype(np.int32)
    for x in range(0,W-14,14):
        y=int(c[x]); cv2.rectangle(g,(x,y-(20 if (x//14)%2 else 12)),(x+14,y+14),(150,122,82),-1); cv2.line(g,(x,y+14),(x+14,int(c[x+14])+14),(92,72,48),3,cv2.LINE_AA)
    for x in range(160,W,390): y=int(c[x]); cv2.rectangle(g,(x-28,y-58),(x+28,y+16),(138,110,72),-1); cv2.rectangle(g,(x-34,y-68),(x+34,y-56),(84,66,46),-1)
    return g
def kiln(g,rng):          # 只畫煙，窯是立體擺設
    for x,y,s in((330,560,90),(860,640,70),(1500,570,100),(1240,900,64)):
        sm=np.zeros((H,W),np.float32); [cv2.circle(sm,(int(x+s*.5+k*14+22*math.sin(k)),int(y-s*.8-k*26)),12+k*5,.5,-1) for k in range(8)]; g=mult(g,cv2.GaussianBlur(sm,(0,0),18)*.6,(130,108,104))
    return g
def lamps(g,rng):
    for i in range(46): x,y=int(rng.uniform(20,W-20)),int(rng.uniform(300,H-30)); gl=np.exp(-((xx-x)**2+(yy-y)**2)/(2*30**2))*.55; g=over(g,gl,(255,196,110)); cv2.ellipse(g,(x,y),(9,12),0,0,360,(214,70,58),-1,cv2.LINE_AA)
    return g
def pencil(g,rng):        # 鉛筆構圖線
    for i in range(9): cv2.line(g,(0,int(150*i+rng.uniform(-20,20))),(W,int(150*i+rng.uniform(-20,20))),(206,202,196),1,cv2.LINE_AA)
    for i in range(12): cv2.line(g,(int(180*i),0),(int(180*i+rng.uniform(-90,90)),H),(210,206,200),1,cv2.LINE_AA)
    cv2.ellipse(g,(1024,660),(250,330),0,0,360,(176,172,168),2,cv2.LINE_AA); cv2.ellipse(g,(1024,660),(262,344),6,0,360,(196,192,188),1,cv2.LINE_AA); cv2.line(g,(1024,300),(1024,1020),(200,196,190),1,cv2.LINE_AA); cv2.line(g,(760,640),(1290,640),(200,196,190),1,cv2.LINE_AA); return g
P=(236,226,203)
build(1,"桃溪卷",P,[(300,210,(120,146,152),.5,120),(430,260,(84,118,116),.62,150),(560,240,(60,98,82),.7,150),(1480,300,(74,84,74),.6,130)],[(780,70,(96,142,162),.55)],dots=(((222,140,142),260,5,14,.5),((92,122,92),70,8,18,.5)))
build(2,"赤窯卷",(236,212,184),[(300,210,(170,120,104),.55,120),(430,260,(150,84,66),.62,150),(560,240,(120,62,48),.66,150),(1480,300,(96,60,50),.62,130)],None,.5,dots=(((226,110,60),150,2,6,.6),((120,70,54),50,8,20,.35)),feature=kiln)
build(3,"長城卷",(238,222,184),[(280,240,(164,148,112),.5,130),(440,280,(146,120,74),.6,150),(620,240,(120,104,62),.6,150),(1480,300,(104,88,56),.6,130)],None,.6,dots=(((150,130,80),120,5,15,.35),),feature=wall)
build(4,"鐘樓卷",(240,216,170),[(300,200,(176,138,96),.5,120),(430,240,(168,112,58),.58,150),(580,220,(136,84,44),.62,150),(1480,300,(110,74,46),.6,130)],[(860,46,(170,140,100),.5)],.7,dots=(((222,150,50),230,4,12,.5),((190,80,40),120,4,10,.5)))
build(5,"寒江卷",(224,230,232),[(290,220,(140,158,176),.5,120),(430,250,(104,130,154),.6,140),(1500,300,(92,112,132),.55,130)],[(640,120,(112,150,180),.6),(980,170,(92,134,170),.65)],.9,dots=(((255,255,255),420,2,6,.8),))
build(6,"百戲卷",(150,132,168),[(300,200,(110,96,140),.6,120),(430,250,(84,68,116),.66,150),(580,220,(66,52,96),.7,150),(1480,300,(60,48,84),.6,130)],None,.5,feature=lamps)
build(7,"歸墨卷",(198,194,190),[(290,240,(96,96,104),.6,130),(430,280,(64,64,74),.7,150),(600,260,(44,44,54),.76,160),(1480,320,(40,40,48),.7,140)],[(800,60,(84,88,98),.6)],.8,dots=(((40,40,50),90,4,22,.3),))
build(8,"留白卷",(246,244,238),[(320,220,(150,148,146),.5,100),(470,250,(138,136,134),.5,100),(620,230,(130,128,126),.5,100)],None,0,line=True,feature=pencil)
# ---- 連線地圖 ----
build(11,"四象卷",(236,226,203),[(290,210,(128,150,150),.5,120),(420,250,(96,124,112),.6,150),(560,230,(74,104,84),.66,150),(1480,300,(74,84,74),.6,130)],[(900,54,(120,158,164),.45)],dots=(((92,122,92),160,6,16,.45),((214,176,92),120,4,10,.5)))
build(12,"雙龍卷",(238,210,178),[(300,230,(176,116,96),.55,120),(430,270,(146,78,60),.62,150),(570,230,(112,56,46),.66,150),(1480,300,(92,56,48),.62,130)],[(700,46,(206,142,96),.4),(1010,46,(206,142,96),.4)],.55,dots=(((226,110,60),180,2,6,.6),))
build(13,"群島卷",(222,232,234),[(280,200,(132,156,172),.5,120),(420,230,(96,126,148),.6,140),(1500,300,(88,112,130),.55,130)],[(700,190,(108,156,182),.6),(1060,190,(96,146,176),.62)],.9,dots=(((255,255,255),320,2,6,.8),))
build(14,"八陣卷",(168,156,184),[(300,220,(112,100,144),.6,120),(430,250,(84,70,118),.66,150),(580,220,(64,52,96),.7,150),(1480,300,(58,48,84),.6,130)],None,.5,dots=(((226,200,120),160,2,5,.7),),feature=lamps)
