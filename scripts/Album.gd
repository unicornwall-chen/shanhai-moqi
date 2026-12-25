class_name Album
extends Control
## 《山海契譜》：全部 45 張卡的圖冊。標題、準備畫面和對局中都用這一份
const INK := Color("241c20")
const RED := Color("a3291c")
const SOFT := Color("5a4c4a")
const TABS := [["all", "全部"], ["wood", "木"], ["fire", "火"], ["earth", "土"], ["metal", "金"], ["water", "水"], ["none", "無"], ["item", "法器"], ["spell", "符咒"]]
const KIND := {"weapon": "兵刃", "armor": "護具", "seal": "符印"}
static var tab := "wood"                # 記住上次翻到哪裡
static var deck := ""                   # 不是空字串時，改看這本契書
static var cur := ""                    # 正在看的卡
static var mine := "qinghe"             # 切到「看契書」時先翻開這一本
var hud
var back: Callable
var _drag := Vector2.ZERO

func _init(hud_, back_: Callable) -> void:
	hud = hud_; back = back_; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_STOP
func _ready() -> void: show_page()
func ids() -> Array:
	if deck != "": return Db.order.filter(func(x): return Db.decks[deck]["cards"].has(x))
	return Db.order.filter(func(x): var c: Dictionary = Db.cards[x]; return tab == "all" or (c["type"] == tab if tab in ["item", "spell"] else c["type"] == "creature" and c["elem"] == tab))
func _text(par: Control, t: String, size: float, col: Color, r: Rect2, al := 0, brush := false) -> Label:
	var fo: Font = Cards.brush if brush else Cards.body; var tw := fo.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x
	if tw > r.size.x: size *= maxf(0.6, r.size.x / tw)
	var l := Cards.label(t, int(size), col, fo); l.position = r.position; l.size = r.size; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.horizontal_alignment = al as HorizontalAlignment; par.add_child(l); return l
func _para(par: Control, t: String, size: float, col: Color, x: float, y: float, w: float) -> float:      # 回傳下一段的位置
	var o := _fold(t, int(size), w); var h: float = Cards.body.get_multiline_string_size(o, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).y
	var l := Cards.label(o, int(size), col, Cards.body); l.position = Vector2(x, y); l.add_theme_constant_override("line_spacing", 0); par.add_child(l); return y + h
## 中文換行：標點不放在行首，數字和前面的 + - × 不拆開
func _fold(t: String, size: int, w: float) -> String:
	var parts := []
	for ch in t:
		if ch == "\n": parts.append(ch); continue
		var glue: bool = not parts.is_empty() and parts[-1] != "\n" and (ch in "。，、；：？！）」" or (ch.unicode_at(0) < 256 and ch != " " and parts[-1].unicode_at(parts[-1].length() - 1) < 256 and not parts[-1].ends_with(" ")) or (ch in "0123456789" and parts[-1] == "×"))
		if glue: parts[-1] += ch
		else: parts.append(ch)
	var out := ""; var line := ""
	for q in parts:
		if q == "\n": out += line + "\n"; line = ""; continue
		if line != "" and Cards.body.get_string_size((line + q).strip_edges(), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w: out += line.strip_edges() + "\n"; line = ""
		line += q
	return out + line.strip_edges()
func _button(par: Control, t: String, size: int, r: Rect2, fn: Callable, on := false, off := false) -> Button:
	var b: Button = hud.button(t, false, size, 40, 40); b.add_theme_stylebox_override("normal", hud.style("btn_red" if on else "btn", 40, 10)); b.disabled = off
	if on: for k in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(k, Color("fff3d6"))
	b.pressed.connect(fn); par.add_child(b)
	while size > 18 and b.get_theme_font("font").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > r.size.x - 26.0: size -= 1
	b.add_theme_font_size_override("font_size", size); b.position = r.position; b.size = r.size; return b

func show_page() -> void:
	for c in get_children(): c.queue_free()
	if cur != "": _card()
	else: _grid()

func _turn(k: String) -> void:
	if deck == "": tab = k
	else: deck = k
	Sfx.play("flip"); show_page()

# ---------- 目錄 ----------
func _grid() -> void:
	var x0 := Fit.l + 34.0; var w := Fit.view.x - Fit.l - Fit.r - 68.0; var y0 := Fit.t + 18.0; var bot := Fit.view.y - Fit.b - 14.0
	_text(self, "山海契譜", 74, Color("f6e7c4"), Rect2(x0, y0, 330, 96), 0, true)
	var used: int = Db.order.filter(func(x): return Save.c["used"].has(x)).size()
	_text(self, "共 %d 張，用過 %d 張。點一張看說明。" % [Db.order.size(), used] if deck == "" else "%s。共 %d 張，點一張看說明。" % [Db.decks[deck]["tip"], Db.decks[deck]["cards"].values().reduce(func(a, b): return a + b, 0)], 34, Color("e6d6b4"), Rect2(x0 + 350, y0 + 6, w - 350 - 560, 88))
	_button(self, "看種類" if deck != "" else "看契書", 38, Rect2(x0 + w - 540, y0, 256, 96), func(): deck = "" if deck != "" else mine; Sfx.play("flip"); show_page())
	_button(self, "關上", 38, Rect2(x0 + w - 270, y0, 270, 96), func(): back.call(), true)
	var ks: Array = TABS if deck == "" else Db.decks.keys().map(func(k): return [k, Db.decks[k]["name"] if k in Save.decks else "未取得"]); var per := ks.size() if ks.size() < 10 else 6; var tw := (w + 8.0) / per; var th := 84.0 if per == ks.size() else 70.0
	for i in ks.size():
		var k: String = ks[i][0]
		_button(self, ks[i][1], 38 if deck == "" else 32, Rect2(x0 + (i % per) * tw, y0 + 110 + int(i / per) * (th + 6), tw - 8, th), _turn.bind(k), k == (tab if deck == "" else deck), deck != "" and not k in Save.decks)
	var y := y0 + 110 + ceili(ks.size() / float(per)) * (th + 6) + 10
	var sc := ScrollContainer.new(); sc.position = Vector2(x0, y); sc.size = Vector2(w, bot - y); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.mouse_filter = Control.MOUSE_FILTER_PASS; add_child(sc)
	var L := ids(); var n := L.size(); var gap := 18.0; var cols := 0; var cw := 0.0
	for c in range(3, 10):                                 # 卡片盡量大：十張以內一頁放完，更多就往下捲
		var rows := ceili(n / float(c)); var q := (w - 24.0 - gap * (c - 1)) / c
		if n <= 10: q = minf(q, (sc.size.y - 6.0 - gap * (rows - 1)) / rows / 1.4)
		elif c != (7 if w > 1500.0 else 6): continue
		if q > cw: cw = q; cols = c
	cw = minf(cw, 460.0); var ch := cw * 1.4; var rn := ceili(n / float(cols)); var wide := cols * (cw + gap) - gap
	var area := Control.new(); var tall := rn * (ch + gap) - gap; var dy := maxf(0.0, (sc.size.y - 6.0 - tall) * 0.5); area.custom_minimum_size = Vector2(w - 24.0, tall + dy); area.mouse_filter = Control.MOUSE_FILTER_PASS; sc.add_child(area)
	for i in n:
		var id: String = L[i]; var row := int(i / cols); var here := mini(cols, n - row * cols); var b := TextureButton.new(); b.texture_normal = Cards.tex(id); b.ignore_texture_size = true; b.stretch_mode = TextureButton.STRETCH_SCALE; b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; b.mouse_filter = Control.MOUSE_FILTER_PASS
		var off := (w - 24.0 - (here * (cw + gap) - gap if n <= 10 else wide)) * 0.5
		b.position = Vector2(off + (i % cols) * (cw + gap), dy + row * (ch + gap)); b.size = Vector2(cw, ch); b.pivot_offset = b.size * 0.5; area.add_child(b); b.set_meta("id", id)
		b.pressed.connect(func(): cur = id; Sfx.play("flip"); show_page()); b.button_down.connect(func(): b.scale = Vector2.ONE * 0.96); b.button_up.connect(func(): b.scale = Vector2.ONE)
		var badge := "用過" if deck == "" else "×%d" % int(Db.decks[deck]["cards"][id])
		if deck != "" or Save.c["used"].has(id): _stamp(b, badge, Vector2(cw - 86 * cw / 300.0 - 14, ch * 0.545), cw / 300.0, deck != "")
	sc.set_deferred("scroll_vertical", get_meta("sv", 0) if get_meta("sk", "") == tab + deck else 0); sc.get_v_scroll_bar().value_changed.connect(func(v): set_meta("sv", int(v)); set_meta("sk", tab + deck))
func _stamp(par: Control, t: String, pos: Vector2, k: float, dark := false) -> void:
	var q := Panel.new(); var s := StyleBoxFlat.new(); s.bg_color = Color("241c20") if dark else Color("b8281c"); s.set_corner_radius_all(int(9 * k)); s.border_color = Color("fbeed6"); s.set_border_width_all(maxi(2, int(3 * k))); q.add_theme_stylebox_override("panel", s); q.position = pos; q.size = Vector2(86, 54) * k; q.mouse_filter = Control.MOUSE_FILTER_IGNORE; if not dark: q.rotation = -0.07
	par.add_child(q); _text(q, t, 32 * k, Color("fbeed6"), Rect2(Vector2.ZERO, q.size), 1, not dark)

# ---------- 單張 ----------
func _step(d: int) -> void:
	var L := ids(); if L.is_empty(): return
	cur = L[posmod(L.find(cur) + d, L.size())]; Sfx.play("flip"); show_page()
func _gui_input(e: InputEvent) -> void:              # 單張時左右滑動換卡
	if cur == "" or not e is InputEventMouseButton or e.button_index != MOUSE_BUTTON_LEFT: return
	if e.pressed: _drag = e.position
	elif absf(e.position.x - _drag.x) > 110.0 and absf(e.position.x - _drag.x) > absf(e.position.y - _drag.y) * 1.5: _step(-1 if e.position.x > _drag.x else 1)
func _card() -> void:
	var id := cur
	var x0 := Fit.l + 40.0; var y0 := Fit.t + 26.0; var w := Fit.view.x - Fit.l - Fit.r - 80.0; var h := Fit.view.y - Fit.t - Fit.b - 52.0
	var ch := minf(h, w * 0.36 * 1.4); var cw := ch / 1.4
	var im := TextureRect.new(); im.texture = Cards.big(id); im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; im.position = Vector2(x0, y0 + (h - ch) * 0.5); im.size = Vector2(cw, ch); im.mouse_filter = Control.MOUSE_FILTER_IGNORE; im.pivot_offset = im.size * 0.5; add_child(im)
	im.scale = Vector2(0.86, 0.97); im.modulate.a = 0.0; var tw := im.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); tw.tween_property(im, "scale", Vector2.ONE, 0.22); tw.tween_property(im, "modulate:a", 1.0, 0.14)
	var px := x0 + cw + 34.0; var pw := w - cw - 34.0; var bh := 104.0; var ph := h - bh - 18.0
	for z in [1.5, 1.42, 1.34, 1.26, 1.18, 1.1, 1.02, 0.94, 0.86, 0.78]:      # 字盡量大，剛好放得下為止
		var p: Panel = hud.panel("panel_paper"); p.position = Vector2(px, y0); p.size = Vector2(pw, ph); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(p)
		if _info(p, id, z) <= ph - 26.0: break
		remove_child(p); p.queue_free()
	var by := y0 + h - bh; var q3 := (pw - 32.0) / 3.0
	_button(self, "上一張", 40, Rect2(px, by, q3, bh), func(): _step(-1)); _button(self, "下一張", 40, Rect2(px + q3 + 16, by, q3, bh), func(): _step(1))
	_button(self, "回目錄", 40, Rect2(px + (q3 + 16) * 2, by, q3, bh), func(): cur = ""; Sfx.play("flip"); show_page(), true)
func _info(p: Panel, id: String, fs: float) -> float:      # 右邊的說明；回傳最後一行的位置
	var c: Dictionary = Db.cards[id]; var cr: bool = c["type"] == "creature"; var pw := p.size.x; var m := 48.0; var iw := pw - m * 2.0
	if cr:      # 右上角站著會呼吸的神獸
		var f := TextureRect.new(); f.texture = Db.art(id); f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; f.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; f.size = Vector2.ONE * 270.0 * fs; f.position = Vector2(pw - f.size.x - 26.0, 14.0); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; Cards.lit(f, id, 0.07); p.add_child(f)
	var ty := iw - (270.0 * fs if cr else 0.0)
	_text(p, c["name"], 78 * fs, INK, Rect2(m, 26, ty, 100 * fs), 0, true)
	var kind: String = "神獸．%s屬性" % Db.EN[c["elem"]] if cr else ("法器．" + KIND[c["kind"]] if c["type"] == "item" else "符咒")
	if cr and c["elem"] == "none": kind = "神獸．無屬性"
	_text(p, kind, 36 * fs, RED, Rect2(m, 26 + 100 * fs, ty, 50 * fs))
	_text(p, "費用 %d%s" % [int(c["cost"]), "　攻 %d　命 %d" % [int(c["st"]), int(c["hp"])] if cr else ""], 40 * fs, INK, Rect2(m, 26 + 152 * fs, ty, 56 * fs))
	var y := 26 + 226 * fs
	for q in [["效果", c["desc"], INK], ["用法", Db.lore[id]["use"], INK], ["來歷", Db.lore[id]["lore"], SOFT]]:
		_text(p, q[0], 36 * fs, RED, Rect2(m, y, 92 * fs, 46 * fs), 0, true); y = _para(p, q[1], 35 * fs, q[2], m + 100 * fs, y + 1, iw - 100 * fs) + 14 * fs
	if cr:
		_text(p, "地脈", 36 * fs, RED, Rect2(m, y, 92 * fs, 56 * fs), 0, true); var ew := (iw - 100 * fs) / 5.0
		for i in 5:
			var e: String = Db.ELEMS[i]; var v := Db.land_bonus(id, e, 1); var bx := Panel.new(); var s := StyleBoxFlat.new(); s.bg_color = Db.EC[e] if v > 0 else Color(0.2, 0.16, 0.18, 0.10); s.set_corner_radius_all(10); bx.add_theme_stylebox_override("panel", s); bx.position = Vector2(m + 100 * fs + i * ew, y); bx.size = Vector2(ew - 10, 56 * fs); bx.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(bx)
			_text(bx, "%s地　%s" % [Db.EN[e], "命 +%d" % v if v > 0 else "—"], 29 * fs, (INK if e == "metal" else Color("fff8e6")) if v > 0 else SOFT, Rect2(6, 0, ew - 22, 56 * fs), 1)
		y += 62 * fs
		var foe: String = Db.KE.get(c["elem"], ""); var bad: String = Db.KE.find_key(c["elem"]) if foe != "" else ""
		_text(p, ("加的命乘上土地等級。剋%s：打%s系神獸攻 +20。被%s剋：對方攻 +20。" % [Db.EN[foe], Db.EN[foe], Db.EN[bad]]) if foe != "" else ("加的命乘上土地等級。沒有相剋關係。" if c.get("any_land", false) else "站哪種地都不加命，也沒有相剋關係。"), 29 * fs, SOFT, Rect2(m + 100 * fs, y, iw - 100 * fs, 42 * fs)); y += 54 * fs
	var own := []; var more := 0
	for k in Db.decks:
		if not Db.decks[k]["cards"].has(id): continue
		if k in Save.decks: own.append("%s ×%d" % [Db.decks[k]["name"], int(Db.decks[k]["cards"][id])])
		else: more += 1
	_text(p, "收在", 36 * fs, RED, Rect2(m, y, 92 * fs, 46 * fs), 0, true)
	if more > 0: own.append("還有 %d 本未取得" % more)
	var line := ""; var out := ""                          # 以契書為單位換行，書名和張數不拆開
	for i in own.size():
		var q: String = own[i] + ("、" if i < own.size() - 1 else "")
		if line != "" and Cards.body.get_string_size(line + q, HORIZONTAL_ALIGNMENT_LEFT, -1, int(31 * fs)).x > iw - 104 * fs: out += line + "\n"; line = ""
		line += q
	return _para(p, out + line, 31 * fs, INK, m + 100 * fs, y + 4, iw - 100 * fs)
