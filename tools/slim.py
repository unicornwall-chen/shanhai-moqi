# 控制網頁版大小：換圖後執行一次，再重新匯入。神獸 704、人物側面與背面 640、畫卷壓縮率 0.78；人物加縮圖層，遠看才不閃爍
import glob,re
def st(f,**k):
    s=open(f).read(); o=s
    for a,b in k.items(): s=re.sub(rf'^{a.replace("__","/")}=.*$',f'{a.replace("__","/")}={b}',s,flags=re.M)
    if s!=o: open(f,'w').write(s)
for f in glob.glob('art/creatures/*.import'): st(f,process__size_limit=896 if '/S5.' in f else 704,compress__lossy_quality=.85,mipmaps__generate='true')
for f in glob.glob('art/characters/*.import'): st(f,process__size_limit=640 if '_side.' in f or '_back.' in f else 896,compress__lossy_quality=.86,mipmaps__generate='true')
for f in glob.glob('art/ui/ground_*.import'): st(f,compress__lossy_quality=.78)
for f in glob.glob('art/scene/*.import'): st(f,compress__lossy_quality=.84,mipmaps__generate='true')
for f in ['art/ui/title_bg.jpg.import','art/ui/cg_normal.jpg.import','art/ui/cg_true.jpg.import']+glob.glob('art/cards/*.import'): st(f,compress__lossy_quality=.80)
