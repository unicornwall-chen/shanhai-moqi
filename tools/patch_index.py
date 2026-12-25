"""匯出後把「直拿時轉 90 度」接進 Godot 的 index.js：畫布尺寸、觸控座標。引擎改版而找不到呼叫點時會停下來。"""
import sys
p = sys.argv[1]; s = open(p, encoding="utf-8").read()
for a, b in [
	("width=Math.floor(window.innerWidth*scale);height=Math.floor(window.innerHeight*scale)}", "const turn=window.shRot&&window.shRot();width=Math.floor((turn?window.innerHeight:window.innerWidth)*scale);height=Math.floor((turn?window.innerWidth:window.innerHeight)*scale);if(window.shTurn)window.shTurn(canvas)}"),
	("computePosition:function(evt,rect){const canvas=GodotConfig.canvas;", "computePosition:function(evt,rect){const canvas=GodotConfig.canvas;if(window.shRot&&window.shRot())return window.shPos(evt,rect,canvas);"),
]:
	if b in s: continue
	if s.count(a) != 1: sys.exit("index.js 的內容和預期不同，請檢查 tools/patch_index.py：" + a[:60])
	s = s.replace(a, b)
open(p, "w", encoding="utf-8").write(s)
