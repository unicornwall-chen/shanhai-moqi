extends Node
## 畫面自適應：依螢幕比例決定虛擬畫面大小，讓介面在任何螢幕都盡量放大、填滿。
## 長螢幕（手機）把虛擬高度縮短，字和按鈕就會變大；方螢幕（平板）把版面往上下拉開。瀏海與圓角用 safe 避開，背景照樣鋪滿。
signal changed
var view := Vector2(1920, 1080)      # 虛擬畫面大小
var l := 0.0                         # 四邊要避開的寬度（虛擬像素）
var t := 0.0
var r := 0.0
var b := 0.0
var f := Vector2.ONE                 # 選單版面以 1920×1080 設計，橫向與直向各展開幾倍
var k := 1.0                         # 圖片等比例縮放用
var font := 1.0
var a := 16.0 / 9.0                  # 螢幕寬高比
var js = null
var _key := ""
var _wait := -1.0
var _poll := 0.0

func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"): js = JavaScriptBridge.get_interface("shFit")
	get_tree().root.size_changed.connect(update); update(); _wait = -1.0
func _process(dt: float) -> void:
	_poll += dt / maxf(Engine.time_scale, 0.01)
	if _poll > 0.5: _poll = 0.0; update()
	if _wait > 0.0:
		_wait -= dt / maxf(Engine.time_scale, 0.01)
		if _wait <= 0.0: changed.emit()
func update() -> void:
	var w := get_tree().root; var px := Vector2(w.size)
	if px.x < 2 or px.y < 2: return
	var q: Array[float] = [0.0, 0.0, 0.0, 0.0]      # 先以佔畫面的比例記：左、上、右、下
	for x in OS.get_cmdline_user_args(): if x.begins_with("--inset="): var p: PackedStringArray = x.trim_prefix("--inset=").split(","); for i in 4: q[i] = float(p[i])      # 測試用：左,上,右,下，佔畫面的比例
	if js:
		var s := str(js.get()).split(",")      # 左,上,右,下,畫布寬（CSS 像素）
		if s.size() == 5 and float(s[4]) > 1.0: for i in 4: q[i] = float(s[i]) / float(s[4]) * (1.0 if i % 2 == 0 else px.x / px.y)
	q[3] *= 0.45      # 下緣只有一條細細的手勢列，讓一點就好
	a = px.x / px.y; var sa := a * (1.0 - q[0] - q[2]) / (1.0 - q[1] - q[3])      # 內容區的比例
	var h := lerpf(1080.0, 945.0, clampf((sa - 16.0 / 9.0) / 0.45, 0.0, 1.0)) / (1.0 - q[1] - q[3]); var base := Vector2i(roundi(minf(1920.0, h * a)) if a > 16.0 / 9.0 else 1920, roundi(h) if a > 16.0 / 9.0 else 1080)
	if w.content_scale_size != base: w.content_scale_size = base
	view = px / minf(px.x / base.x, px.y / base.y)
	l = q[0] * view.x; t = q[1] * view.y; r = q[2] * view.x; b = q[3] * view.y
	f = Vector2(clampf((view.x - l - r) / 1920.0, 0.86, 1.36), clampf((view.y - t - b) / 1080.0, 0.80, 1.36)); k = minf(f.x, f.y); font = 1.0 + clampf(minf(f.y - 1.0, 0.33), 0.0, 0.33) * 0.36
	var key := "%d %d %d %d %d %d" % [view.x, view.y, l, t, r, b]
	if key != _key: _key = key; _wait = 0.12
## 內容區（避開瀏海）的中心，相對於畫面中心
func mid() -> Vector2: return Vector2(l - r, t - b) * 0.5
