extends Node
## 把卡片資料即時排版成卡面貼圖，2D 手牌與 3D 戰鬥共用。換插畫只要換 art/ 裡的圖。
const W := 360
const H := 504
var body: Font
var brush: Font
var _vp := {}
func _enter_tree() -> void:
	body = load("res://fonts/body.ttf"); brush = load("res://fonts/brush.ttf")
	brush.fallbacks = [body] as Array[Font]
	var th := Theme.new(); th.default_font = body; th.default_font_size = 30
	get_tree().root.theme = th
## blank=true：戰鬥用卡面，不畫神獸（神獸會以立體模型站在卡前）
func tex(id: String, blank := false) -> Texture2D:
	var key := id + ("#" if blank else "")
	if not _vp.has(key):
		var v := SubViewport.new(); v.size = Vector2i(W, H); v.transparent_bg = true; v.disable_3d = true
		v.render_target_update_mode = SubViewport.UPDATE_ONCE
		v.add_child(_face(id, blank)); add_child(v); _vp[key] = v
	return _vp[key].get_texture()
## 契譜的大卡：兩倍解析度，字才會銳利。只留最近一張
var _big: SubViewport = null
func big(id: String) -> Texture2D:
	if _big != null: _big.queue_free()
	_big = SubViewport.new(); _big.size = Vector2i(W * 2, H * 2); _big.size_2d_override = Vector2i(W, H); _big.size_2d_override_stretch = true; _big.transparent_bg = true; _big.disable_3d = true; _big.render_target_update_mode = SubViewport.UPDATE_ONCE
	_big.add_child(_face(id)); add_child(_big); return _big.get_texture()
## 領地旗：主人的顏色配一個字，自己的旗子加金邊
func flag(i: int, ch: String, mine: bool) -> Texture2D:
	var key := "flag%d%s%s" % [i, ch, mine]
	if not _vp.has(key):
		var v := SubViewport.new(); v.size = Vector2i(172, 300); v.transparent_bg = true; v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ONCE
		var rt := Control.new(); rt.size = Vector2(172, 300); v.add_child(rt)
		var pole := ColorRect.new(); pole.color = Color("2a1d18"); _put(rt, pole, 8, 0, 14, 300); var knob := ColorRect.new(); knob.color = Color("e6c060"); _put(rt, knob, 3, 0, 24, 14)
		var p := Panel.new(); var s := StyleBoxFlat.new(); s.bg_color = Db.PC[i]; s.set_corner_radius_all(10); s.border_color = Color("ffe28a") if mine else Color("1c171c"); s.set_border_width_all(12 if mine else 8); p.add_theme_stylebox_override("panel", s); _put(rt, p, 20, 16, 148, 178)
		var l := label(ch, 116, Color.WHITE, brush, 22, Color("1c171c")); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; _put(rt, l, 20, 14, 148, 178)
		add_child(v); _vp[key] = v
	return _vp[key].get_texture()
func label(t: String, size: int, col: Color, font: Font = null, outline := 0, ocol := Color.BLACK) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col)
	if font: l.add_theme_font_override("font", font)
	if outline > 0: l.add_theme_constant_override("outline_size", outline); l.add_theme_color_override("font_outline_color", ocol)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
func _put(p: Control, c: Control, x: float, y: float, w: float, h: float) -> Control:
	c.position = Vector2(x, y); c.size = Vector2(w, h); p.add_child(c); return c
## 平面插圖加上立體打光；wobble 讓它隨時間微微轉動
func lit(im: CanvasItem, id: String, wobble := 0.0) -> void:
	var r = Db.tex("res://art/relief/%s.png" % id)
	if r == null: im.material = null; return
	var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/relief2d.gdshader"); mt.set_shader_parameter("relief", r); mt.set_shader_parameter("wobble", wobble); im.material = mt
## 卡面說明：去掉句尾句號與多餘空格，太長就在標點後換行，避免句號或數字單獨掉到下一行
func wide(t: String) -> float:
	var w := 0.0
	for ch in t: w += 1.0 if ch.unicode_at(0) > 255 else 0.58
	return w
func brief(t: String) -> String:
	t = t.trim_suffix("。").replace(" +", "+").replace(" -", "-")
	if wide(t) <= 10.4: return t
	for q in ["。", "，", "：", "、"]:
		var i := t.find(q)
		if i > 0 and wide(t.left(i + 1)) <= 10.6 and wide(t.substr(i + 1)) <= 10.6: return t.left(i + 1) + "\n" + t.substr(i + 1)
	return t
func _face(id: String, blank := false) -> Control:
	var c: Dictionary = Db.cards[id]
	var col: Color = Db.EC[c["elem"]]
	if c["type"] == "item": col = Color("8a6b4c")
	if c["type"] == "spell": col = Color("a8443a")
	var root := Panel.new(); root.size = Vector2(W, H)
	var sb := StyleBoxFlat.new(); sb.bg_color = col.darkened(0.42); sb.set_corner_radius_all(16); sb.border_color = Color("211c22"); sb.set_border_width_all(5)
	root.add_theme_stylebox_override("panel", sb)
	var ins := Panel.new(); var s2 := StyleBoxFlat.new(); s2.bg_color = Color("efe4cb"); s2.set_corner_radius_all(9); ins.add_theme_stylebox_override("panel", s2)
	_put(root, ins, 14, 14, W - 28, H - 28)
	var bar := Panel.new(); var s3 := StyleBoxFlat.new(); s3.bg_color = col; s3.set_corner_radius_all(6); bar.add_theme_stylebox_override("panel", s3); _put(root, bar, 20, 20, W - 40, 60)
	var nm := label(c["name"], 38 if c["name"].length() < 5 else 34, Color("1d181c"), brush); nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; _put(root, nm, 34, 18, 230, 60)
	var cost := label(str(int(c["cost"])), 40, Color("fff6df"), body, 12, Color("241c20")); cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; cost.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; _put(root, cost, 220, 18, 112, 60)
	var wash := ColorRect.new(); wash.color = Color(col.r, col.g, col.b, 0.24); _put(root, wash, 20, 86, W - 40, 258)
	var im := TextureRect.new(); im.texture = Db.art(id); im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; im.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; var clip := Control.new(); clip.clip_contents = true; _put(root, clip, 20, 86, W - 40, 258); _put(clip, im, 14, -12, 292, 292); lit(im, id); im.visible = not (blank and c["type"] == "creature")
	if c["type"] != "creature": im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; im.position = Vector2.ZERO; im.size = Vector2(W - 40, 258)      # 法器與符咒鋪滿圖框
	var kind: String = {"creature": Db.EN[c["elem"]], "item": {"weapon": "刃", "armor": "甲", "seal": "印"}.get(c.get("kind", ""), ""), "spell": "符"}[c["type"]]
	var tag := Panel.new(); var s4 := StyleBoxFlat.new(); s4.bg_color = col.darkened(0.2); s4.set_corner_radius_all(26); s4.border_color = Color("f6ead0"); s4.set_border_width_all(3); tag.add_theme_stylebox_override("panel", s4); _put(root, tag, 26, 92, 52, 52)
	var tl := label(kind, 30, Color("fff6df"), brush); tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; _put(root, tl, 26, 90, 52, 52)
	var dy := 352.0
	if c["type"] == "creature":
		var st := label("攻 %d" % int(c["st"]), 38, Color("9c2c1e"), body); _put(root, st, 34, 344, 140, 48)
		var hp := label("命 %d" % int(c["hp"]), 38, Color("1f5a78"), body); hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; _put(root, hp, 186, 344, 140, 48)
		dy = 396.0
	var ds := brief(c["desc"]); var d := label(ds, 27 if wide(ds) > 10.4 and not "\n" in ds else 29, Color("2a2226"), body); d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY; d.add_theme_constant_override("line_spacing", -4); d.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; _put(root, d, 28, dy, W - 56, H - 22 - dy)
	return root
