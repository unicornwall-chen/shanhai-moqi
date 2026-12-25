"""收正式的棋盤建築：python3 tools/intake_building.py 資料夾 [印門 …]（檔名用中文名）
去背、柱子之間挖空、台基對齊同一高度，輸出 art/scene/bld_*.png；之後跑 tools/relief.py。"""
import cv2, numpy as np, sys, glob, os
from scipy import ndimage as nd
N = {'印門': 'bld_gate', '山神祠': 'bld_shrine', '畫心閣': 'bld_castle', '鐘樓': 'bld_bell', '渡口': 'bld_ferry', '城牆': 'bld_wall', '戲台': 'bld_stage'}
OPEN = {'印門': 60, '鐘樓': 60, '山神祠': 60, '畫心閣': 60, '渡口': 9999, '城牆': 9999, '戲台': 60}      # 柱子之間純白的空隙，比這個面積（像素）大就挖掉
def rd(f): return cv2.imdecode(np.fromfile(f, np.uint8), cv2.IMREAD_COLOR)
def main():
	d = sys.argv[1]; only = sys.argv[2:]
	for n, k in N.items():
		F = glob.glob(f'{d}/{n}.*')
		if not F or (only and n not in only): continue
		i = rd(F[0]).astype(np.float32); H, W = i.shape[:2]
		e = np.concatenate([i[:20].reshape(-1, 3), i[-20:].reshape(-1, 3), i[:, :20].reshape(-1, 3), i[:, -20:].reshape(-1, 3)]); bg = np.median(e, 0); i = np.clip(i * (255 / bg), 0, 255)      # 紙白校正
		dist = 255 - i.min(2); white = dist < 9; lab, c = nd.label(white); out = np.zeros((H, W), bool); edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
		size = nd.sum(white, lab, range(c + 1)); out = np.isin(lab, list(edge))
		mean = nd.mean(dist, lab, range(c + 1)); hole = [j for j in range(1, c + 1) if size[j] > OPEN[n] and mean[j] < 2.6 and j not in edge]; out |= np.isin(lab, hole); print(n, '挖空', [(int(size[j]), round(float(mean[j]), 1)) for j in hole])
		if n == '渡口':      # 水紋很淡：照墨色濃淡留成半透明
			solid = nd.binary_fill_holes(nd.binary_opening(dist > 70, iterations=1)); lab2, c2 = nd.label(nd.binary_dilation(solid, iterations=3)); s2 = nd.sum(solid, lab2, range(c2 + 1)); wood = nd.binary_erosion(nd.binary_fill_holes(lab2 == int(np.argmax(s2))), iterations=3)
			al = np.where(wood, 1.0, np.clip((dist - 8) / 70, 0, 1) * 0.9)
		else: al = 1.0 - out.astype(np.float32); al = np.minimum(cv2.GaussianBlur(cv2.erode(al, np.ones((2, 2))), (0, 0), 0.8), 1.0)
		big, m = nd.label(al > .5); s3 = nd.sum(al > .5, big, range(m + 1)); keep = np.isin(big, [j for j in range(1, m + 1) if s3[j] > (60 if n == '渡口' else 1500)]); al = al * cv2.dilate(keep.astype(np.uint8), np.ones((5, 5)))
		A = np.maximum(al, .02)[..., None]; col = np.clip((i - 255 * (1 - A)) / A, 0, 255); col = np.where(al[..., None] > .98, i, col)      # 邊緣去掉混進來的白
		core = al > .9; ix = nd.distance_transform_edt(~core, return_distances=False, return_indices=True)
		if n != '渡口': col = np.where((al > .02)[..., None] & (al < .98)[..., None], col[ix[0], ix[1]] * .6 + col * .4, col)
		ys = np.where((al > .5).sum(1) > 6)[0]; xs = np.where((al > .5).sum(0) > 6)[0]; y0, y1, x0, x1 = ys[0], ys[-1], xs[0], xs[-1]
		cx = (x0 + x1) / 2; s = min(1000 / (x1 - x0), 890 / (y1 - y0)); M = np.float32([[s, 0, 512 - cx * s], [0, s, 906 - y1 * s]])
		o = cv2.warpAffine(np.dstack([col * al[..., None], al * 255]), M, (1024, 1024), flags=cv2.INTER_AREA if s < 1 else cv2.INTER_LANCZOS4); a = np.clip(o[..., 3:], 0, 255); o = np.dstack([np.clip(o[..., :3] / np.maximum(a / 255, .02), 0, 255), a])
		cv2.imwrite(f'art/scene/{k}.png', cv2.resize(o.astype(np.uint8), (896, 896), interpolation=cv2.INTER_AREA)); print(n, k, '寬 %.3f 高 %.3f' % ((x1 - x0) * s / 1024, (y1 - y0) * s / 1024), '匾額', [round(float(v), 3) for v in (M @ np.array([H * .498, H * .455, 1])) / 1024] if n == '印門' else '')
main()

def boat():      # 從渡口圖裡取出烏篷船，補掉前面的木樁，給水面航線用
	F = glob.glob(f'{sys.argv[1]}/渡口.*')
	if not F: return
	i = rd(F[0]).astype(np.float32); H, W = i.shape[:2]; yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
	post = np.zeros((H, W), np.uint8); cv2.fillPoly(post, [np.array([[350, 519], [389, 519], [390, 590], [350, 600]])], 255); post = cv2.GaussianBlur(cv2.dilate(post, np.ones((3, 3))), (0, 0), 1.2)[..., None] / 255.
	i = i * (1 - post) + cv2.remap(i, xx - 42, yy + 13, cv2.INTER_LINEAR) * post
	pts = np.array([[124, 543], [250, 503], [289, 492], [296, 445], [312, 420], [335, 407], [400, 385], [465, 362], [490, 364], [518, 382], [531, 398], [575, 377], [585, 381], [582, 391], [626, 404], [635, 397], [634, 412], [622, 432], [600, 463], [585, 488], [550, 505], [520, 520], [480, 538], [450, 553], [420, 568], [386, 588], [350, 608], [318, 624], [290, 632], [262, 634], [235, 622], [190, 594], [165, 575], [147, 563], [138, 564]])
	m = np.zeros((H * 4, W * 4), np.uint8); cv2.fillPoly(m, [pts * 4], 255); m = cv2.resize(m, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32) / 255; ink = np.zeros((H, W), np.uint8); cv2.polylines(ink, [np.array([[634, 404], [622, 432], [600, 463], [585, 488], [550, 505], [520, 520], [480, 538], [450, 553], [420, 568], [386, 588], [350, 608], [318, 624], [290, 632], [262, 634]])], False, 255, 3, cv2.LINE_AA)
	k = ink[..., None] / 255.; i = i * (1 - k) + np.float32([28, 34, 42]) * k; m = np.maximum(m, ink / 255. * (m > 0)); paper = (255 - i.min(2) < 12) & (nd.distance_transform_edt(m > .5) < 9); m[paper] = 0; m = cv2.GaussianBlur(m, (0, 0), .7)
	s = 960 / (635 - 124); M = np.float32([[s, 0, 512 - 379.5 * s], [0, s, 906 - 634 * s]]); o = cv2.warpAffine(np.dstack([i * m[..., None], m * 255]), M, (1024, 1024), flags=cv2.INTER_CUBIC); a = np.clip(o[..., 3:], 0, 255); o = np.dstack([np.clip(o[..., :3] / np.maximum(a / 255, .02), 0, 255), a])
	cv2.imwrite('art/scene/bld_boat.png', cv2.resize(o.astype(np.uint8), (448, 448), interpolation=cv2.INTER_AREA)); print('烏篷船 bld_boat')
boat()
