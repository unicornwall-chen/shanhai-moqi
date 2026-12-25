"""畫標題用的水墨雲：art/ui/cloud.png（左右可接續）、art/ui/title_mist.png（哪裡有霧，雲在霧裡濃、過山時被擋住）、
art/ui/grain.png（標題墨暈的紙紋）。換了 title_bg.jpg 之後要重跑。"""
import numpy as np, cv2
rng = np.random.default_rng(11); W, H, S = 2048, 512, 1
def noise(w, h, cx, cy, sd):            # 左右可接續的平滑雜訊
	r = np.random.default_rng(sd).random((cy + 1, cx)); r = np.concatenate([r, r[:, :1], ], 1)
	x = np.arange(w) / w * cx; y = np.arange(h) / h * cy; x0 = x.astype(int); y0 = y.astype(int); f = lambda t: t * t * (3 - 2 * t); u = f(x - x0)[None]; v = f(y - y0)[:, None]
	g = lambda a, b: r[np.ix_(np.minimum(a, cy), b % cx)]
	return (g(y0, x0) * (1 - u) + g(y0, x0 + 1) * u) * (1 - v) + (g(y0 + 1, x0) * (1 - u) + g(y0 + 1, x0 + 1) * u) * v
def fbm(sd, cx=8, cy=2, o=5): return sum(noise(W, H, cx << i, cy << i, sd + i) * .5 ** i for i in range(o)) / sum(.5 ** i for i in range(o))
sm = lambda e0, e1, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - e0) / (e1 - e0), 0, 1))
billow = lambda sd, cx, cy, o: sum(np.sqrt(np.abs(noise(W, H, cx << i, cy << i, sd + i) * 2 - 1) + 1e-4) * .5 ** i for i in range(o)) / sum(.5 ** i for i in range(o))
Y, X = np.mgrid[0:H, 0:W].astype(np.float64); warp = (fbm(1, 5, 2, 4) - .5) * 150; soft = fbm(30, 14, 5, 5); stroke = fbm(80, 12, 3, 4)
hi = np.array([.995, .982, .945]); lo = np.array([.885, .915, .895]); ink = np.array([.40, .48, .46])
A = np.zeros((H, W)); col = np.ones((H, W, 3)) * hi
bank = [(rng.uniform(0, W), 90 + i * 27 + rng.uniform(-16, 16), rng.uniform(250, 520), rng.uniform(34, 62)) for i in range(13)]      # 由遠到近十三道扁長的雲氣
for i, (cx, cy, rx, ry) in enumerate(bank):
	ex = ((X - cx + W / 2) % W - W / 2) / rx; prof = np.sqrt(np.clip(1 - np.abs(ex) ** 2.4, 0, 1))      # 兩端收尖
	puff = billow(100 + i * 9, 16, 1, 3)[H // 2][None]; top = cy + warp * .5 - ry * prof * (.35 + 1.25 * puff)      # 上緣一球一球，但很扁
	h = Y - top + (soft - .5) * 16; thick = ry * 2.6 * prof + 1
	a = sm(-1.5, 9, h) * (1 - sm(thick * .15, thick, h)) * sm(0, .30, prof) * (.62 + .38 * soft) * (.72 + .28 * i / 12)
	shade = sm(0, thick * .8, h)[..., None]; c = hi * (1 - shade) + lo * shade
	line = np.exp(-((h - 5) / 1.7) ** 2) * sm(.50, .66, stroke) * sm(.35, .8, prof) * .34; c = c * (1 - line[..., None]) + ink * line[..., None]
	na = a + A * (1 - a); col = np.where(na[..., None] > 1e-3, (c * a[..., None] + col * (A * (1 - a))[..., None]) / np.maximum(na, 1e-3)[..., None], col); A = na
A *= sm(0, 30, Y) * (1 - sm(H - 60, H - 2, Y)); col = np.clip(col, 0, 1)
cv2.imwrite("art/ui/cloud.png", (np.dstack([col[..., ::-1], np.clip(A, 0, 1)]) * 255 + .5).astype(np.uint8))
# 霧的範圍：亮而且幾乎沒有顏色的地方；河面不算
b = cv2.imread("art/ui/title_bg.jpg"); lab = cv2.cvtColor(b, cv2.COLOR_BGR2LAB).astype(np.float32); L = cv2.GaussianBlur(lab[..., 0], (0, 0), 5) / 255; g = cv2.GaussianBlur(np.abs(lab[..., 1] - 128), (0, 0), 5)
m = np.clip((L - .84) / .09, 0, 1) * np.clip(1 - (g - 3.5) / 5, 0, 1); k = 1920 / 1500; river = np.zeros(m.shape, np.uint8)
cv2.fillPoly(river, [(np.array([[380, 350], [560, 340], [600, 440], [700, 640], [900, 650], [1150, 720], [1100, 843], [0, 843], [0, 330], [160, 330], [300, 480]]) * k).astype(np.int32)], 255)
m = m * (1 - cv2.GaussianBlur(river, (0, 0), 14) / 255.); m = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 6); cv2.imwrite("art/ui/title_mist.png", cv2.resize((m * 255).astype(np.uint8), (480, 270), interpolation=cv2.INTER_AREA))
# 墨暈用的紙紋雜訊，四邊可接續
def tile(n, c, sd):
	r = np.random.default_rng(sd).random((c, c)); x = np.arange(n) / n * c; i = x.astype(int); f = x - i; f = f * f * (3 - 2 * f); g = lambda a, b: r[np.ix_(a % c, b % c)]; u = f[None]; v = f[:, None]
	return (g(i, i) * (1 - u) + g(i, i + 1) * u) * (1 - v) + (g(i + 1, i) * (1 - u) + g(i + 1, i + 1) * u) * v
a = sum(tile(256, 4 << k, 7 + k) * .55 ** k for k in range(6)); a = (a - a.min()) / (a.max() - a.min()); a = np.interp(a, np.quantile(a, np.linspace(0, 1, 64)), np.linspace(0, 1, 64)); cv2.imwrite("art/ui/grain.png", (a * 255).astype(np.uint8))
