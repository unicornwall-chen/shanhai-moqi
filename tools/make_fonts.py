# 從原始字型抽出需要的字，縮小下載量。改了文案或卡名後重跑一次。
import glob,subprocess
txt=set("".join(open(f,encoding="utf-8").read() for f in glob.glob("scripts/*.gd")+["data/cards.json"]))
common=set()
for hi in range(0xA4,0xC7):
    for lo in list(range(0x40,0x7F))+list(range(0xA1,0xFF)):
        try: common.add(bytes([hi,lo]).decode("big5"))
        except UnicodeDecodeError: pass
asc=set(map(chr,range(32,127)))|set("，。、：；！？「」『』（）…—　～・＋－×％→")
def sub(src,out,chars):
    open("/tmp/chars.txt","w",encoding="utf-8").write("".join(sorted(chars)))
    subprocess.run(["pyftsubset",src,"--text-file=/tmp/chars.txt",f"--output-file={out}","--layout-features=","--no-hinting"],check=True)
sub("fonts/src/LXGWWenKaiTC-Bold.ttf","fonts/body.ttf",txt|common|asc); sub("fonts/src/YujiBoku-Regular.ttf","fonts/brush.ttf",txt|asc)
