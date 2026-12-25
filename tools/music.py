"""把 Gemini 下載的配樂做成無縫循環：python3 tools/music.py 來源資料夾 [只做哪幾首…]
來源檔名用編號（bgm_title.mp3、bgm_ch1.mp3、win.mp3…）。輸出 audio/music/*.mp3 與 data/music.json。
需要 numpy、soundfile、ffmpeg（含 libmp3lame）。

做法：曲子播到 end 時，尾音不切掉，疊在 back 之後的音樂上，再跳回 back。
     back、end 都落在小節線上，所以拍子不會斷。沒有列在 PLAN 的曲子整首從頭循環。"""
import sys, os, json, subprocess, numpy as np, soundfile as sf
SR = 44100
# 每小節秒數, 從第幾小節開始播, 循環回到第幾小節, 播到第幾小節, 開頭要跳過的秒數, 壓平程度 0~1, 戰鬥曲的起播點（小節）
PLAN = {
	"bgm_title":  dict(bar=4.0,      back=0,  end=29, level=.45),
	"bgm_ch1":    dict(bar=3.2750,   back=0,  end=34, level=.5),
	"bgm_ch2":    dict(bar=2.727273, back=4,  end=44),
	"bgm_ch3":    dict(bar=3.529412, back=0,  end=29),
	"bgm_ch4":    dict(bar=3.2,      back=0,  end=33),
	"bgm_ch5":    dict(bar=3.0,      back=0,  end=38, level=.5),
	"bgm_ch6":    dict(bar=2.285714, back=8,  end=52),
	"bgm_ch7":    dict(bar=4.0,      back=0,  end=30, level=.3),
	"bgm_ch8":    dict(bar=4.0,      back=0,  end=26, skip=2.0, level=.45),
	"bgm_battle": dict(bar=1.846154, back=8,  end=64, cues=[0, 9, 25, 41]),
	"bgm_final":  dict(bar=2.0,      back=8,  end=52, nudge=-.024, tail=1.9, level=.35, cues=[4, 24, 16, 36]),
	"bgm_end":    dict(bar=4.0,      back=0,  end=29),
	"bgm_true":   dict(bar=2.608696, back=0,  end=39),
	"win":        dict(once=True, skip=1.4, level=.3),
	"lose":       dict(once=True, level=.2),
}
LUFS = -18.0
LEAD = 0.07      # 這批曲子的重拍都比小節線晚約 0.08 秒，從重拍前一點點切

def load(p):
	raw = subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"], capture_output=True, check=True).stdout
	return np.frombuffer(raw, np.float32).reshape(-1, 2).astype(np.float64)

def flat(x, k):
	"""慢慢調音量：大聲的段落收一點，小聲的段落提一點，最多 6 分貝。"""
	if k <= 0: return x
	h = SR // 10; r = np.array([np.sqrt(np.mean(x[i:i + h] ** 2)) for i in range(0, len(x), h)]); db = 20 * np.log10(r + 1e-4)
	w = np.hanning(61); w /= w.sum(); p = np.pad(np.maximum(db, np.median(db) - 14), 30, mode="edge"); s = np.convolve(p, w, "valid")
	g = np.clip(-(s - np.median(s)) * k, -6, 6); g = np.interp(np.arange(len(x)), np.arange(len(g)) * h + h / 2, g)
	return x * (10 ** (g / 20))[:, None]

def loud(x):
	sf.write("/tmp/_m.wav", x.astype(np.float32), SR, subtype="FLOAT")
	o = subprocess.run(["ffmpeg", "-nostats", "-i", "/tmp/_m.wav", "-af", "ebur128=peak=true", "-f", "null", "-"], capture_output=True, text=True).stderr
	g = lambda k: float([l for l in o.split("\n") if l.strip().startswith(k)][-1].split()[1])
	return g("I:"), g("Peak:"), g("LRA:")

def main():
	src = sys.argv[1]; only = sys.argv[2:]; here = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); dst = here + "/audio/music"; jp = here + "/data/music.json"
	meta = json.load(open(jp)) if os.path.exists(jp) else {}
	for f in sorted(os.listdir(src)):
		n = f.rsplit(".", 1)[0]
		if only and n not in only: continue
		p = PLAN.get(n, {}); x = load(src + "/" + f); skip = p.get("skip", 0.0); x = flat(x, p.get("level", 0))
		if p.get("once"):
			y = x[int(skip * SR):].copy(); q = np.sqrt(np.convolve(y.mean(1) ** 2, np.ones(4410) / 4410, "same")); y = y[:np.nonzero(q > 1e-3)[0][-1] + 4410]
			y[-4410:] *= np.linspace(1, 0, 4410)[:, None]; y[:220] *= np.linspace(0, 1, 220)[:, None]; info = {"loop": -1}; note = ""
		else:
			bar = p.get("bar", 0); a = p["back"] * bar + skip if bar else 0.0; lag = (p["end"] - p["back"]) * bar if bar else len(x) / SR - 3.0
			lag += p.get("nudge", 0.0); a += LEAD if a > skip else 0.0; note = ""
			A = int(a * SR); B = A + int(round(lag * SR)); PRE = int(0.012 * SR) if A > int(skip * SR) else 0; A -= PRE; B -= PRE
			T = min(len(x) - B, int(p.get("tail", 4.0) * SR)); tail = x[B:B + T].copy(); fo = min(T, SR); tail[-fo:] *= np.cos(np.linspace(0, np.pi / 2, fo))[:, None]
			head = x[A:A + T].copy()
			if PRE: head[:PRE] *= np.linspace(0, 1, PRE)[:, None]
			S = int(skip * SR); y = np.concatenate([x[S:B], tail + head]); info = {"loop": round((A + T - S) / SR, 4)}
			if "cues" in p: info["cues"] = [round(c * bar + (LEAD - 0.02 if c else 0), 3) for c in p["cues"]]
		I, P, R = loud(y); y = y * 10 ** ((LUFS - I) / 20); I2, P2, R = loud(y)
		if P2 > -1.0: y *= 10 ** ((-1.0 - P2) / 20)
		sf.write("/tmp/_m.wav", y.astype(np.float32), SR, subtype="FLOAT")
		subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", "/tmp/_m.wav", "-map_metadata", "-1", "-c:a", "libmp3lame", "-q:a", "5", dst + "/" + n + ".mp3"], check=True)
		info["len"] = round(len(y) / SR, 4); meta[n] = info
		print("%-11s 長 %6.2f 秒  循環回 %7.3f  起伏 %4.1f  峰值 %5.1f  %4d KB  %s" % (n, info["len"], info["loop"], R, max(P2, -99) if P2 <= -1 else -1.0, os.path.getsize(dst + "/" + n + ".mp3") // 1024, note))
	json.dump(meta, open(jp, "w"), ensure_ascii=False, indent=1)
if __name__ == "__main__": main()
