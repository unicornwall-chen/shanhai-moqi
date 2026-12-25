class_name Menu
extends CanvasLayer
## 對局以外的畫面：標題、選章、對局準備、里程碑、結算、結局
var g                      # Main
var root: Control
var box: Control           # 以畫面中心為原點的版面，1920×1080 內安全
const LV := ["入門", "普通", "高手"]
const INK := Color("241c20")
const RED := Color("a3291c")
const SOFT := Color("5a4c4a")

func _init(main) -> void:
	g = main; layer = 20
	root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(root); Fit.changed.connect(_refit)

## 螢幕大小變了（轉向、收起網址列、全螢幕）：用新的比例把目前這頁重排一次
var _re := Callable()
var _again := false
func _refit() -> void:
	if not visible or not _re.is_valid(): return
	_again = true; _re.call(); _again = false
func _s(r: Rect2) -> Rect2: return Rect2(r.position * Fit.f, r.size * Fit.f)      # 設計尺寸 → 實際版面
func close() -> void:
	page = ""; _re = Callable()
	visible = false
	for c in root.get_children(): c.queue_free()
var page := ""
func _page(bgpath: String, dim := 0.0, at := Control.PRESET_CENTER) -> void:
	page = ""
	visible = true; root.visible = false; root.queue_free()
	root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(root)
	var bg := TextureRect.new(); bg.texture = load(bgpath); bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; bg.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(bg)
	if bgpath.contains("ground_"): var a := AtlasTexture.new(); a.atlas = bg.texture; var z := bg.texture.get_size(); a.region = Rect2(0, z.y * 0.12, z.x * 0.88, z.y * 0.76); bg.texture = a      # 避開畫卷右上的題字
	if dim > 0.0: var d := ColorRect.new(); d.color = Color(0.07, 0.055, 0.075, dim); d.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(d)
	box = Control.new(); box.set_anchors_preset(at); root.add_child(box); box.position += Fit.mid() if at == Control.PRESET_CENTER else Vector2(-Fit.r, Fit.mid().y)
func _lab(par: Control, t: String, size: int, col: Color, r: Rect2, al := 0, brush := false) -> Label:
	var q := _s(r); var fo: Font = Cards.brush if brush else Cards.body; var z := size * Fit.font; var tw := fo.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(z)).x
	if tw > q.size.x and tw > 1.0: z *= maxf(0.72, q.size.x / tw)      # 太長就縮一點，不要蓋到旁邊
	if Fit.f.y < 1.0: z = minf(z, maxf(q.size.y / 1.27, size * 0.8))      # 版面壓扁時字跟著行高走，上下兩行才不會疊到
	var l := Cards.label(t, int(z), col, fo); l.position = q.position; l.size = q.size; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][al]; par.add_child(l); return l
func _wrap(par: Control, t: String, size: int, col: Color, r: Rect2) -> Label:
	var l := _lab(par, "", size, col, r); l.text = t; l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY; l.vertical_alignment = VERTICAL_ALIGNMENT_TOP; l.size = _s(r).size; l.set_deferred("size", _s(r).size); return l
func _btn(par: Control, t: String, r: Rect2, fn: Callable, red := false, size := 42) -> Button:
	var b: Button = g.hud.button(t, red, int(size * Fit.font), 60, 40); var q := _s(r); b.pressed.connect(fn); par.add_child(b)
	var z := int(size * Fit.font); var room: float = q.size.x - b.get_theme_stylebox("normal").get_minimum_size().x - 8.0      # 字太長就縮到放得下，不撐出版面
	while t != "" and z > 20 and b.get_theme_font("font").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > room: z -= 1
	b.add_theme_font_size_override("font_size", z); b.position = q.position; b.size = q.size; return b
func _pan(r: Rect2, n := "panel_paper") -> Panel:
	var p: Panel = g.hud.panel(n); p.position = _s(r).position; p.size = _s(r).size; p.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(p); return p
## 兩行式選項：標題＋說明，選中時亮起
func _cell(par: Control, r: Rect2, t: String, d: String, on: bool, fn: Callable, off := false) -> Button:
	var b := _btn(par, "", r, fn); b.disabled = off
	b.add_theme_stylebox_override("normal", g.hud.style("btn_hover" if on else "btn", 40, 10)); b.modulate = Color.WHITE if on else Color(0.84, 0.82, 0.80)
	var q := _s(r)
	if d != "" and not d.begins_with("　") and q.size.x > q.size.y * 3.9 and d.length() * 21.0 < q.size.x * 0.49:      # 又寬又扁：標題與說明並排，字才夠大
		_lab(b, t, 36, INK if not off else SOFT, Rect2(r.size.x * 0.05, 0, r.size.x * 0.40, r.size.y), 1, true); _lab(b, d, 27, SOFT, Rect2(r.size.x * 0.46, 0, r.size.x * 0.49, r.size.y), 1); return b
	_lab(b, t, mini(36, int((r.size.x - 40) / maxf(t.length(), 1))), INK if not off else SOFT, Rect2(0, r.size.y * 0.08 if d != "" else 0.0, r.size.x, r.size.y * (0.45 if d != "" else 1.0)), 1, true)
	if d != "": _lab(b, d, 27, SOFT, Rect2(14, r.size.y * 0.49, r.size.x - 28, r.size.y * 0.37), 1)
	return b
func _fig(id: String, r: Rect2, wob := 0.05, par: Control = null, uni := false) -> TextureRect:      # 人物不變形：以框的中心等比例縮放
	var im := TextureRect.new(); im.texture = Db.tex("res://art/%s/%s.png" % ["creatures" if Db.cards.has(id) else "characters", id]); im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; im.mouse_filter = Control.MOUSE_FILTER_IGNORE; Cards.lit(im, id, wob); im.size = r.size * Fit.k; im.position = r.position * Fit.k if uni else r.get_center() * Fit.f - im.size * 0.5; (par if par else box).add_child(im); return im
func _seal(par: Control, pos: Vector2, s: float, t: String, on: bool) -> Panel:
	var q := Panel.new(); var ss := StyleBoxFlat.new(); ss.set_corner_radius_all(int(s * 0.14)); ss.bg_color = Color("b8281c") if on else Color(0.2, 0.16, 0.18, 0.16); q.add_theme_stylebox_override("panel", ss); q.position = (pos + Vector2(s, s) * 0.5) * Fit.f - Vector2(s, s) * 0.5; q.size = Vector2(s, s); q.mouse_filter = Control.MOUSE_FILTER_IGNORE; par.add_child(q)
	_lab(q, t, int(s * 0.62), Color("fbeed6") if on else Color(0.2, 0.16, 0.18, 0.45), Rect2(Vector2.ZERO, Vector2(s, s) / Fit.f), 1, true); return q

# ---------- 標題 ----------
func home() -> void:
	_re = home; var k := minf(Fit.view.y / 1080.0, 1.22)
	Sfx.music("bgm_title"); _page("res://art/ui/title_bg.jpg", 0.0, Control.PRESET_CENTER_RIGHT)
	var sky := ShaderMaterial.new(); sky.shader = load("res://shaders/title_bg.gdshader"); sky.set_shader_parameter("cloud", load("res://art/ui/cloud.png")); sky.set_shader_parameter("mist", load("res://art/ui/title_mist.png")); root.get_child(0).material = sky
	for q in [["S5", -755, -1045, 860], ["shenyan", -385, -745, 790]]:      # 以畫面寬度的 42% 為中心，手機的寬螢幕也不會偏左
		var im := _fig(q[0], Rect2(0, 0, 10, 10), 0.05, root); im.anchor_left = 0.42; im.anchor_right = 0.42; im.anchor_top = 1.0; im.anchor_bottom = 1.0; im.offset_left = q[1] * k; im.offset_right = (q[1] + q[3]) * k; im.offset_top = q[2] * k; im.offset_bottom = (q[2] + q[3]) * k
		if not InkTitle.shown and InkTitle.clock < 0.0: im.modulate.a = 0.0; im.create_tween().tween_property(im, "modulate:a", 1.0, 0.9).set_delay(0.15 if q[0] == "S5" else 0.4)      # 第一次開啟：先看見山水，角色再從霧裡出現
		if q[0] == "S5": _sea(-470 * k, 2100.0 * k, -26.0, 0.30, 0.92, 0.62)      # 應龍腳下的雲，在沈硯後面
	_sea(-366 * k, 2700.0 * k, -40.0, 0.05, 1.0, 1.2, 0.9)
	root.move_child(box, -1)
	var ti := InkTitle.new("山海墨契", 262, 244.0); ti.scale = Vector2.ONE * clampf(Fit.f.y, 0.88, 1.2); ti.position = Vector2(-1046.0 * ti.scale.x, -357.0 * Fit.f.y); box.add_child(ti)
	var ui := Control.new(); ui.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(ui)
	if not InkTitle.shown and not ti.landed:
		ui.modulate.a = 0.0; ui.position.y = 26.0
		ti.done.connect(func() -> void: var tw := ui.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); tw.tween_property(ui, "modulate:a", 1.0, 0.7).set_delay(0.35); tw.tween_property(ui, "position:y", 0.0, 0.7).set_delay(0.35))
	var n := Save.next_ch(); var fin := Save.cleared() == 8; var S := Story.ch(n)
	var tk := Save.temp_last()
	if tk != "": _btn(ui, "接著玩　%s 第 %d 輪" % [Save.temp_name(tk), Save.temps[tk]["round"]], Rect2(-900, -150, 760, 150), func(): g.resume(tk), true, 48)
	elif Save.goals_n() == 24 and fin and Save.ending < 2: _btn(ui, "落下最後一筆", Rect2(-900, -150, 760, 150), func(): ending(true), true, 60)
	elif fin: _btn(ui, "選擇章節", Rect2(-900, -150, 760, 150), chapters, true, 60)
	else: _btn(ui, "%s　第 %d 章 %s" % ["開始故事" if Save.cleared() == 0 else "繼續故事", n, S["name"]], Rect2(-900, -150, 760, 150), func(): prep(n), true, 52)
	var w := 374.0 if tk == "" or fin else 247.0; var x0 := -900.0
	if w < 300.0: _btn(ui, "繼續故事", Rect2(x0, 14, w, 124), func(): prep(n), false, 42); x0 += w + 9.5
	_btn(ui, "選章", Rect2(x0, 14, w, 124), chapters, false, 46 if w > 300.0 else 42); _btn(ui, "自由對局", Rect2(-140 - w, 14, w, 124), func(): prep(Save.opt["map"], false), false, 46 if w > 300.0 else 42)
	_btn(ui, "連線對戰", Rect2(-900, 146, 374, 124), online, false, 46); _btn(ui, "山海契譜", Rect2(-514, 146, 374, 124), album.bind("", home), false, 46)
	_btn(ui, "里程碑 %d/%d" % [Save.got.size(), Save.MS.size()], Rect2(-900, 278, 374, 124), milestones, false, 46); _btn(ui, "規則", Rect2(-514, 278, 374, 124), g.rules, false, 46)
	_lab(ui, "章節 %d/8　題款 %d/24　勝場 %d" % [Save.cleared(), Save.goals_n(), Save.c["wins"]], 32, Color("4a3c3c"), Rect2(-950, 416, 860, 50), 1)
## 一條飄動的雲海：top 離畫面底部多高、size 圖寬、speed 每秒幾像素、cut 往下多遠淡掉
func _sea(top: float, size: float, speed: float, seed_: float, a: float, cut: float, fog := 0.0) -> void:
	var c := TextureRect.new(); c.texture = load("res://art/ui/cloud.png"); c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED; c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; c.stretch_mode = TextureRect.STRETCH_SCALE; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.modulate.a = a
	c.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); c.offset_top = top; c.offset_bottom = top + size * 0.25
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/cloud.gdshader"); m.set_shader_parameter("size", size); m.set_shader_parameter("speed", speed); m.set_shader_parameter("seed", seed_); m.set_shader_parameter("cut", cut); m.set_shader_parameter("fog", fog); c.material = m; root.add_child(c)

# ---------- 選章 ----------
func chapters() -> void:
	_re = chapters
	Sfx.music("bgm_title"); _page("res://art/ui/desk.jpg", 0.35)
	_lab(box, "八幅長卷", 76, Color("f6e7c4"), Rect2(-900, -530, 500, 100), 0, true); _lab(box, "題款 %d/24　收齊後能看到真正的結局" % Save.goals_n(), 34, Color("e6d6b4"), Rect2(-520, -520, 900, 90))
	_btn(box, "返回", Rect2(660, -524, 250, 100), home, true)
	for i in 8:
		var S := Story.ch(i + 1); var op := Save.open_of(i + 1); var gs := Save.goals_of(i + 1)
		var x := -912.0 + (i % 4) * 460; var y := -404.0 + int(i / 4) * 466
		var p := _pan(Rect2(x, y, 444, 450)); p.mouse_filter = Control.MOUSE_FILTER_STOP
		var th := TextureRect.new(); th.texture = load("res://art/ui/thumb_%d.jpg" % (i + 1)); th.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; th.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; th.position = Vector2(24, 22) * Fit.f; th.size = Vector2(396, 224) * Fit.f; th.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(th)
		if op: _fig(S["foe"], Rect2(222, 34, 214, 214), 0.0, p)
		else: th.modulate = Color(0.35, 0.33, 0.36)
		var tg := ColorRect.new(); tg.color = Color(0.97, 0.94, 0.86, 0.86) if op else Color(0.12, 0.11, 0.15, 0.6); tg.position = Vector2(30, 28) * Fit.f; tg.size = Vector2(112, 42) * Fit.f; tg.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(tg)
		_lab(p, "第%s章" % "一二三四五六七八"[i], 30, Color("fff3d6") if not op else INK, Rect2(30, 28, 112, 42), 1)
		_lab(p, S["name"], 46, INK, Rect2(28, 252, 240, 60), 0, true)
		_lab(p, S["rule_name"] if op else "完成上一章後開放", 28, SOFT, Rect2(30, 312, 300, 38))
		for k in 3: _seal(p, Vector2(266 + k * 52, 258), 46, "題款印"[k], gs[k])
		var b := _btn(p, ("接著玩　第 %d 輪" % Save.temps["s%d" % (i + 1)]["round"] if Save.temps.has("s%d" % (i + 1)) else ("再走一次" if Save.clear_of(i + 1) else "進入")) if op else "未開放", Rect2(24, 352, 396, 84), func(): prep(i + 1), op and (not Save.clear_of(i + 1) or Save.temps.has("s%d" % (i + 1))), 36); b.disabled = not op

# ---------- 對局準備 ----------
func prep(id: int, story := true, lv := -1) -> void:
	var o: Dictionary = Save.opt; var S := Story.ch(id); var foe: String = S["foe"] if story else o["foe"]
	if lv < 0: lv = S["level"] if story else int(o["level"])
	_re = prep.bind(id, story, lv); Sfx.music("bgm_ch%d" % id); _page("res://art/ui/ground_%d.jpg" % id, 0.30)
	_fig(Db.portrait(foe), Rect2(-1010, -420, 960, 960)); var pp := _pan(Rect2(-920, -524, 610, 130), "panel_dark")
	_lab(pp, Story.WHO[foe], 58, Color("fbeed6"), Rect2(36, 10, 240, 104), 0, true); _lab(pp, Story.JOB[foe], 32, Color("e6d6b4"), Rect2(290, 14, 290, 100), 2)
	var p := _pan(Rect2(-250, -524, 1170, 900))
	_lab(p, ("第%s章　%s" % ["一二三四五六七八"[id - 1], S["name"]]) if story else "自由對局", 56, INK, Rect2(44, 26, 700, 76), 0, true)
	var again := func(): Save.save(); prep(id, story, lv)
	if story:
		_lab(p, "目標 %d 墨力．%d 輪" % [S["target"], S["rounds"]], 34, SOFT, Rect2(620, 30, 506, 70), 2)
		_lab(p, S["rule_name"], 38, RED, Rect2(46, 108, 300, 50), 0, true); _wrap(p, S["rule_text"], 32, INK, Rect2(46, 160, 1080, 90))
		var gs := Save.goals_of(id)
		for k in 3: _seal(p, Vector2(46, 262 + k * 60), 48, "題款印"[k], gs[k]); _lab(p, Story.goal_text(S["goals"][k]), 34, INK, Rect2(112, 260 + k * 60, 1000, 52))
	else:
		_lab(p, "對手", 34, RED, Rect2(46, 108, 90, 60), 0, true); _lab(p, "棋盤", 34, RED, Rect2(46, 238, 90, 60), 0, true); _lab(p, "長度", 34, RED, Rect2(46, 368, 90, 60), 0, true)
		for i in 8:
			var C := Story.ch(i + 1); var op := Save.open_of(i + 1)
			_cell(p, Rect2(140 + i * 124, 104, 120, 118), Story.WHO[C["foe"]] if op else "？", "", o["foe"] == C["foe"], func(): o["foe"] = C["foe"]; Save.save(); prep(id, false, lv), not op)
			_cell(p, Rect2(140 + i * 124, 234, 120, 118), C["name"].left(2) if op else "？", "", id == i + 1, func(): o["map"] = i + 1; Save.save(); prep(i + 1, false, lv), not op)
		for i in 3:
			var lk: String = ["short", "std", "long"][i]; var L: Dictionary = Match.LENGTH[lk]
			_cell(p, Rect2(140 + i * 331, 364, 324, 108), L["name"], "目標 %d．%d 輪" % [L["target"], L["rounds"]], o["length"] == lk, func(): o["length"] = lk; again.call())
	_lab(p, "難度", 38, RED, Rect2(46, 484, 90, 100), 0, true)
	for i in 3: _cell(p, Rect2(140 + i * 331, 480, 324, 112), LV[i] + ("（建議）" if story and i == S["level"] else ""), ["常失誤，適合新手", "會算戰鬥與守地", "會佈局、開局多拿墨力" if float(S.get("edge", 1.0)) > 0.0 else "會佈局與路過搶地"][i], lv == i, func(): o["level"] = i; Save.save(); prep(id, story, i))
	_lab(p, "契書", 38, RED, Rect2(46, 604, 90, 100), 0, true)
	var ks: Array = Db.decks.keys(); var per := 4
	for i in ks.size():
		var k: String = ks[i]; var has: bool = k in Save.decks; var w := 992.0 / per
		_cell(p, Rect2(140 + (i % per) * w, 602 + int(i / per) * 92, w - 7, 88), Db.decks[k]["name"] if has else "未取得", "", o["deck"] == k, func(): o["deck"] = k; again.call(), not has)
	var tk := Save.temp_key(id, story)
	if Save.temps.has(tk):      # 有暫存：先給「接著玩」，要重來再按重新開始
		var d: Dictionary = Save.temps[tk]
		if story: _lab(p, "暫存的對局", 34, RED, Rect2(640, 262, 486, 50), 2, true); _lab(p, "第 %d 輪．%s．%s" % [d["round"], LV[d["level"]], Db.decks[d["deck"]]["name"]], 32, INK, Rect2(560, 318, 566, 46), 2); _lab(p, "總值 %d 比 %d" % d["sum"], 32, SOFT, Rect2(560, 366, 566, 46), 2)
		_btn(box, "返回", Rect2(-250, 386, 200, 124), chapters if story else home); _btn(box, "重新開始", Rect2(-38, 386, 330, 124), func(): g.begin(id, story, lv)); _btn(box, "接著玩　第 %d 輪" % d["round"] if story else "接著玩　%s 第 %d 輪" % [Story.ch(d["ch"])["name"], d["round"]], Rect2(304, 386, 616, 124), func(): g.resume(tk), true, 50); return
	var pt := _pan(Rect2(-250, 384, 404, 130), "panel_dark"); _lab(pt, Db.decks[o["deck"]]["tip"], 32, Color("f6e7c4"), Rect2(20, 0, 364, 130), 1); _btn(box, "看牌", Rect2(164, 386, 152, 124), album.bind(o["deck"], prep.bind(id, story, lv)), false, 40)
	_btn(box, "返回", Rect2(326, 386, 200, 124), chapters if story else home); _btn(box, "展開畫卷", Rect2(540, 386, 380, 124), func(): g.begin(id, story, lv), true, 50)

# ---------- 契譜 ----------
func album(deck: String, back: Callable) -> void:
	if not _again: Album.deck = deck; Album.cur = ""; Album.mine = Save.opt["deck"]; Sfx.play("flip")
	_re = album.bind(deck, back); _page("res://art/ui/desk.jpg", 0.45); root.add_child(Album.new(g.hud, back))

# ---------- 里程碑 ----------
func milestones() -> void:
	_re = milestones
	_page("res://art/ui/desk.jpg", 0.35)
	_lab(box, "里程碑", 76, Color("f6e7c4"), Rect2(-900, -530, 400, 100), 0, true); _lab(box, "已達成 %d/%d，累積越多，開放的骰子越多" % [Save.got.size(), Save.MS.size()], 34, Color("e6d6b4"), Rect2(-560, -520, 900, 90)); _btn(box, "返回", Rect2(660, -524, 250, 100), home, true)
	for i in Save.MS.size():
		var q: Array = Save.MS[i]; var on: bool = q[0] in Save.got; var v := mini(Save.value(q[0]), q[3]); var p := _pan(Rect2(-912 + (i % 3) * 613, -410 + int(i / 3) * 124, 602, 118))
		p.modulate = Color.WHITE if on else Color(0.86, 0.84, 0.82); _seal(p, Vector2(24, 24), 70, "成", on); _lab(p, q[1], 36, INK, Rect2(112, 14, 330, 46), 0, true); _lab(p, q[2], 27, SOFT, Rect2(112, 58, 470, 40)); _lab(p, "%d/%d" % [v, q[3]], 28, RED if on else SOFT, Rect2(410, 16, 166, 42), 2)
	var d := _pan(Rect2(-912, 342, 1828, 176)); _lab(d, "骰子", 44, RED, Rect2(40, 0, 120, 176), 0, true)
	for i in Save.DICE.size():
		var q: Array = Save.DICE[i]; var op: bool = Save.got.size() >= q[2]
		var b := _cell(d, Rect2(170 + i * 324, 22, 312, 132), "　　" + q[1], "　　" + ("使用中" if Save.dice == q[0] else ("點一下換上" if op else "達成 %d 個開放" % q[2])), Save.dice == q[0], func(): Save.dice = q[0]; Save.save(); milestones(), not op)
		var c := Panel.new(); var s := StyleBoxFlat.new(); s.bg_color = q[3]; s.set_corner_radius_all(12); s.border_color = Color(0.2, 0.16, 0.18, 0.5); s.set_border_width_all(3); c.add_theme_stylebox_override("panel", s); c.size = Vector2(64, 64); c.position = Vector2(58, 66) * Fit.f - c.size * 0.5; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(c)
		var pip := Panel.new(); var s2 := StyleBoxFlat.new(); s2.bg_color = Color("b8281c") if q[0] != "cinnabar" else Color("5a120c"); s2.set_corner_radius_all(12); pip.add_theme_stylebox_override("panel", s2); pip.position = Vector2(20, 20); pip.size = Vector2(24, 24); pip.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(pip)

# ---------- 結算 ----------
func results(id: int, story: bool, lv: int, win: bool, rec: Dictionary, sums: Array) -> void:
	_re = results.bind(id, story, lv, win, rec, sums); _page("res://art/ui/ground_%d.jpg" % id, 0.38); var S := Story.ch(id)
	var left := _pan(Rect2(-920, -500, 500, 800)); _lab(left, "勝" if win else "再會", 230 if win else 150, RED if win else INK, Rect2(0, 60, 500, 300), 1, true)
	_lab(left, S["name"], 44, INK, Rect2(0, 400, 500, 60), 1, true); _lab(left, "總值　%d 比 %d" % sums, 36, INK, Rect2(0, 480, 500, 50), 1); _lab(left, "第 %d 輪結束．%s" % [g.m.round_no if g.m.round_no <= g.m.max_round else g.m.max_round, LV[lv]], 32, SOFT, Rect2(0, 536, 500, 50), 1)
	var st: Dictionary = g.m.players[g.me]["st"]; _lab(left, "奪地 %d．相剋 %d．最高過路費 %d" % [st["taken"], st["ke"], st["maxtoll"]], 27, SOFT, Rect2(0, 590, 500, 46), 1)
	var y := -500.0
	if story:
		var p := _pan(Rect2(-396, y, 1316, 330)); _lab(p, "本章題款", 42, RED, Rect2(44, 18, 400, 60), 0, true); y += 346
		for k in 3:
			_lab(p, Story.goal_text(S["goals"][k]), 38, INK, Rect2(140, 88 + k * 74, 900, 64)); var ok: bool = rec["goals"][k][0]; var had: bool = Save.goals_of(id)[k]
			var s := _seal(p, Vector2(52, 90 + k * 74), 60, "題款印"[k], had); _lab(p, "新取得" if rec["goals"][k][1] else ("達成" if ok else ("先前已取得" if had else "未達成")), 32, RED if rec["goals"][k][1] else SOFT, Rect2(1040, 88 + k * 74, 230, 64), 2)
			if rec["goals"][k][1] and not _again: s.pivot_offset = Vector2(30, 30); s.scale = Vector2(3, 3); s.modulate.a = 0; var tw := create_tween(); tw.tween_interval(0.6 + k * 0.45); tw.tween_callback(func(): Sfx.play("stamp", 4)); tw.tween_property(s, "modulate:a", 1.0, 0.06); tw.parallel().tween_property(s, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var news := []
	if rec["new_deck"] != "": news.append(["新契書", Db.decks[rec["new_deck"]]["name"], Db.decks[rec["new_deck"]]["tip"]])
	for q in rec["ms"]: news.append(["里程碑", q[1], q[2]])
	for q in Save.DICE: if q[2] > 0 and Save.got.size() >= q[2] and Save.got.size() - rec["ms"].size() < q[2]: news.append(["新骰子", q[1], "到「里程碑」換上"])
	var h := 300.0 - y; var p2 := _pan(Rect2(-396, y, 1316, h)); _lab(p2, "這一局的收穫", 42, RED, Rect2(44, 18, 500, 60), 0, true)
	var rows := int((h - 100) / 70); var cols := 1 if news.size() <= rows else 2
	if news.is_empty(): _lab(p2, "這次沒有新的收穫。換一副契書，或試試更高的難度。" if win else "沒有收回題款也沒關係，累積數字都有記下來。", 34, SOFT, Rect2(52, 90, 1200, 60))
	for i in mini(news.size(), rows * cols):
		var x := 52.0 + int(i / rows) * 620; var yy := 86.0 + (i % rows) * 70
		_lab(p2, news[i][0], 28, SOFT, Rect2(x, yy, 110, 60)); _lab(p2, news[i][1], 38, INK, Rect2(x + 112, yy, 300, 60), 0, true); if cols == 1: _lab(p2, news[i][2], 30, SOFT, Rect2(x + 440, yy, 760, 60))
	var last := story and win and id == 8
	var tru := Save.goals_n() == 24 and Save.cleared() == 8 and Save.ending < 2
	var nx := func(): home()
	var nt := "回標題"
	if tru:
		nt = "落下最後一筆"; nx = func(): ending(true)
	elif last:
		nt = "看結局"; nx = func(): ending(false)
	elif story and win and id < 8:
		nt = "前往第%s章" % "一二三四五六七八"[id]; nx = func(): prep(id + 1)
	elif story:
		nt = "回到準備畫面"; nx = func(): prep(id, true, lv)
	_btn(box, "選章" if story else "回標題", Rect2(-920, 330, 300, 124), chapters if story else home); _btn(box, "同樣設定再一局", Rect2(-604, 330, 480, 124), func(): g.begin(id, story, lv)); _btn(box, nt, Rect2(400, 330, 520, 124), nx, true, 48)

# ---------- 結局 ----------
func ending(tru: bool) -> void:
	_re = Callable()
	Sfx.music("bgm_true" if tru else "bgm_end"); _page("res://art/ui/ground_8.jpg")
	var col := TextureRect.new(); col.texture = load("res://art/ui/ground_1.jpg"); col.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; col.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; col.set_anchors_preset(Control.PRESET_FULL_RECT); col.modulate.a = 0; col.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(col); root.move_child(col, 1)
	var a := _fig("wumian", Rect2(-430, -560, 860, 860)); var b := _fig("wumian_face", Rect2(-430, -560, 860, 860)); b.modulate.a = 0
	g.hud.over(true)
	var L: Array = Story.END_T if tru else Story.END_N; var cut := 4 if tru else 2
	await g.hud.dialog(g.lines(L.slice(0, cut)), 0.12)
	if tru:
		Sfx.play("ink"); var tw := create_tween(); tw.tween_property(b, "modulate:a", 1.0, 2.0); tw.parallel().tween_property(a, "modulate:a", 0.0, 2.0); tw.tween_property(col, "modulate:a", 1.0, 2.2); await tw.finished; Sfx.play("stamp", 4)
	else: Sfx.play("stamp", 4); create_tween().tween_property(a, "modulate:a", 0.45, 1.4)
	await g.hud.dialog(g.lines(L.slice(cut)), 0.12); g.hud.over(false)
	Save.ending = maxi(Save.ending, 2 if tru else 1); var n := Save.check(); Save.save()
	var cg = Db.tex("res://art/ui/cg_%s.jpg" % ("true" if tru else "normal"))      # 結局大圖，還沒放進來就略過
	if cg: col.texture = cg; a.visible = false; b.visible = false; create_tween().tween_property(col, "modulate:a", 1.0, 1.2); await get_tree().create_timer(3.0).timeout
	var p := _pan(Rect2(-930, -330, 790, 620)); p.modulate.a = 0; create_tween().tween_property(p, "modulate:a", 1.0, 0.8); Sfx.play("stamp", 4)
	_lab(p, "沈白" if tru else "留白", 170, INK, Rect2(0, 50, 790, 220), 1, true)
	_lab(p, "最後一角，終於畫完了。" if tru else "最後一角，還空著。", 42, INK, Rect2(0, 290, 790, 60), 1)
	_lab(p, "真結局　長卷圓滿" if tru else "題款 %d/24，收齊後再回來落筆" % Save.goals_n(), 36, RED, Rect2(0, 360, 790, 50), 1)
	if not n.is_empty(): _lab(p, "達成里程碑：" + "、".join(n.map(func(q): return q[1])), 30, SOFT, Rect2(0, 420, 790, 50), 1)
	_btn(p, "選章", Rect2(50, 486, 330, 110), chapters); _btn(p, "回標題", Rect2(410, 486, 330, 110), home, true)

# ---------- 連線 ----------
var _code := ""
func online() -> void:
	_re = online
	Sfx.music("bgm_title"); _page("res://art/ui/desk.jpg", 0.35); page = "online"
	_lab(box, "連線對戰", 76, Color("f6e7c4"), Rect2(-900, -530, 500, 100), 0, true); _lab(box, "兩位玩家加上 1 到 2 位電腦對手", 34, Color("e6d6b4"), Rect2(-520, -520, 900, 90)); _btn(box, "返回", Rect2(660, -524, 250, 100), home, true)
	var a := _pan(Rect2(-912, -400, 880, 900)); _lab(a, "開房間", 60, RED, Rect2(60, 40, 600, 90), 0, true)
	_wrap(a, "你當房主，決定地圖、玩法和電腦難度。開好後把四位數房號告訴好友。", 38, INK, Rect2(60, 150, 760, 160)); _btn(a, "開房間", Rect2(60, 330, 760, 150), func(): host(), true, 60)
	var rm: Array = Save.opt.get("room", [])
	if rm.size() == 3 and Time.get_unix_time_from_system() - rm[2] < 7200: _btn(a, "回到房間 %s" % rm[1], Rect2(60, 500, 760, 130), func(): _code = rm[1]; g.net_open(rm[0], rm[1]); g.net.set_meta("back", true); room(), false, 50)
	_wrap(a, "兩邊都要開著同一個遊戲網址。中途斷線或重新整理，按「回到房間」就會接回原本的進度。", 32, SOFT, Rect2(60, 690, 760, 160))
	var b := _pan(Rect2(-8, -400, 920, 900)); _lab(b, "加入好友的房間", 60, RED, Rect2(60, 40, 700, 90), 0, true)
	for i in 4:
		var d := _pan(Rect2(0, 0, 10, 10)); d.get_parent().remove_child(d); d.position = Vector2(60 + i * 200, 150) * Fit.f; d.size = Vector2(184, 170) * Fit.f; b.add_child(d); _lab(d, _code[i] if i < _code.length() else "", 110, INK, Rect2(0, 0, 184, 170), 1)
	for k in 10:
		var n := (k + 1) % 10; _btn(b, str(n), Rect2(60 + (k % 5) * 160, 350 + int(k / 5) * 142, 152, 132), func(): if _code.length() < 4: _code += str(n); online(), false, 64)
	_btn(b, "清除", Rect2(60, 660, 250, 140), func(): _code = ""; online(), false, 48); var j := _btn(b, "加入", Rect2(330, 660, 522, 140), func(): g.net_open("g", _code); room(), true, 60); j.disabled = _code.length() < 4
func host() -> void: g.net_open("h", "%04d" % (1000 + randi() % 9000)); room()
func net_changed() -> void:
	if page != "room" or g.net == null or g.net.in_game(): return
	if g.net.tp.state == "taken" and g.net.peer.is_empty() and g.net.role == "h" and not g.net.get_meta("back", false): host(); return
	room()
func _net_state() -> Array:
	var n: Online = g.net
	if n.full: return ["這個房間已經有兩個人了", RED]
	if n.alive(): return ["已連上好友" if n.peer.get("gid", "") == "" else "好友還在看結算", Color("2c6b3f")]
	return {"connecting": ["連線中", SOFT], "noroom": ["找不到這個房號，請確認好友已經開房", RED], "lost": ["連線不穩，重試中", RED], "none": ["目前連不上，請先登入 Claude 再試一次", RED], "taken": ["房號重複，重試中", SOFT]}.get(n.tp.state, ["等好友加入，把房號告訴他", SOFT])
func room() -> void:
	var n: Online = g.net; if n == null: online(); return
	_re = room
	var hostme := n.role == "h"; var S: Dictionary = n.me["set"] if hostme else n.peer.get("set", {})
	Sfx.music("bgm_title"); _page("res://art/ui/desk.jpg", 0.35); page = "room"
	_lab(box, "房號 %s" % n.code, 84, Color("f6e7c4"), Rect2(-900, -536, 560, 110), 0, true); _btn(box, "離開房間", Rect2(620, -524, 290, 100), func(): g.net_close(); home(), true)
	var st := _net_state(); var sp := _pan(Rect2(-330, -524, 930, 100)); _lab(sp, st[0], 36, st[1], Rect2(24, 0, 882, 100), 1)
	var a := _pan(Rect2(-912, -408, 1060, 916))
	if S.is_empty(): _lab(a, "等房主的設定", 44, SOFT, Rect2(0, 380, 1060, 80), 1)
	else:
		var put := func(k: String, v) -> void: S[k] = v; Save.opt["net_set"] = S; Save.save(); n.touch(); room()
		for i in 4:
			var C: Dictionary = Story.ON[i]; var on: bool = S["map"] == C["id"]; var c := _cell(a, Rect2(30 + i * 251, 26, 246, 286), "", "", on, put.bind("map", C["id"]), not hostme and not on)
			var th := TextureRect.new(); th.texture = load("res://art/ui/thumb_%d.jpg" % C["id"]); th.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; th.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; th.position = Vector2(22, 20) * Fit.f; th.size = Vector2(202, 134) * Fit.f; th.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(th)
			_lab(c, C["name"], 42, INK, Rect2(0, 158, 246, 60), 1, true); _lab(c, C["rule_name"], 28, RED if on else SOFT, Rect2(0, 214, 246, 44), 1)
		_wrap(a, Story.ch(S["map"])["rule_text"], 31, INK, Rect2(44, 326, 980, 90))
		var row := func(y: float, t: String, k: String, L: Array) -> void:
			_lab(a, t, 38, RED, Rect2(44, y, 100, 104), 0, true); var w := 880.0 / L.size()
			for q in L.size(): var on: bool = S[k] == L[q][0]; _cell(a, Rect2(144 + q * w, y, w - 8, 104), L[q][1], L[q][2], on, put.bind(k, L[q][0]), (not hostme and not on) or L[q].size() > 3)
		row.call(424, "玩法", "coop", [[false, "各自爭勝", "三到四人，誰先達標誰贏"], [true, "兩人聯手", "你和好友對兩位電腦，墨力合算"]])
		if S["coop"]: _lab(a, "電腦", 38, RED, Rect2(44, 536, 100, 104), 0, true); _cell(a, Rect2(144, 536, 872, 104), "2 位", "聯手時固定二對二", true, func(): pass)
		else: row.call(536, "電腦", "ai", [[1, "1 位", "三人局，節奏快"], [2, "2 位", "四人局，戰鬥多"]])
		row.call(648, "難度", "lvl", [[0, "入門", "常失誤"], [1, "普通", "會算戰鬥"], [2, "高手", "開局多拿墨力"]])
		row.call(760, "長度", "len", Online.LEN.map(func(q): return [Online.LEN.find(q), q[0], "目標 %d．%d 輪" % [int(round(Story.ch(S["map"])["target"] * q[1] / 50.0)) * 50, q[2]]]))
	for k in 2:
		var mine := k == 0; var d: Dictionary = n.me if mine else n.peer; var p := _pan(Rect2(160 + k * 380, -408, 372, 640)); var on := mine or n.alive()
		_lab(p, "你" if mine else "好友", 36, RED, Rect2(0, 18, 372, 48), 1, true)
		if on: _fig(Db.portrait(d["ch"]), Rect2(26, 60, 320, 320), 0.05, p); _lab(p, Story.WHO[d["ch"]], 44, INK, Rect2(0, 380, 372, 56), 1, true); _lab(p, Db.decks[d["dk"]]["name"], 30, SOFT, Rect2(0, 434, 372, 44), 1)
		else: _lab(p, "還沒進來", 38, SOFT, Rect2(0, 200, 372, 60), 1)
		if mine: _btn(p, "換角色", Rect2(20, 490, 162, 110), func(): _next_ch(1), false, 36); _btn(p, "換契書", Rect2(190, 490, 162, 110), func(): var D: Array = Save.decks; n.me["dk"] = D[(D.find(n.me["dk"]) + 1) % D.size()]; Save.opt["deck"] = n.me["dk"]; Save.save(); n.touch(); room(), false, 36)
	var q := _pan(Rect2(160, 240, 752, 100), "panel_dark")
	if not S.is_empty(): _lab(q, "電腦對手：" + "、".join(Online.foes(S, n.me["ch"], n.peer.get("ch", "")).map(func(x): return Story.WHO[x])), 34, Color("f6e7c4"), Rect2(20, 0, 712, 100), 1)
	var same: bool = n.alive() and n.peer["ch"] == n.me["ch"]
	if hostme: var b := _btn(box, "兩人選了同一位角色，請換一個" if same else ("開始對局" if n.can_start() else "等好友加入"), Rect2(160, 356, 752, 152), func(): if n.can_start(): n.start(n.make_cfg()), true, 40 if same else 58); b.disabled = not n.can_start()
	else: var b := _btn(box, "兩人選了同一位角色，請換一個" if same else "等房主開始", Rect2(160, 356, 752, 152), func(): pass, false, 40 if same else 54); b.disabled = true
func _next_ch(d: int) -> void:
	var n: Online = g.net; var L: Array = Db.MARK.keys(); var i := L.find(n.me["ch"])
	i = (i + d + L.size()) % L.size(); if n.alive() and L[i] == n.peer["ch"]: i = (i + d + L.size()) % L.size()
	n.me["ch"] = L[i]; Save.opt["net_ch"] = L[i]; Save.save(); n.touch(); room()
func online_results(w: int, rec: Dictionary) -> void:
	_re = online_results.bind(w, rec)
	var m: Match = g.m; var C: Dictionary = m.chapter; _page("res://art/ui/ground_%d.jpg" % C["id"], 0.38); page = "online_end"; var win: bool = not m.foe(w, g.me); var coop: bool = not g.net.cfg["teams"].is_empty()
	var left := _pan(Rect2(-920, -500, 500, 800)); _lab(left, "勝" if win else "再會", 230 if win else 150, RED if win else INK, Rect2(0, 60, 500, 300), 1, true)
	_lab(left, C["name"], 44, INK, Rect2(0, 400, 500, 60), 1, true); _lab(left, "第 %d 輪結束．%s" % [mini(m.round_no, m.max_round), "兩人聯手" if coop else "各自爭勝"], 32, SOFT, Rect2(0, 470, 500, 50), 1); _lab(left, "全場共打了 %d 場戰鬥" % m.stats["battles"], 32, SOFT, Rect2(0, 520, 500, 50), 1)
	if not rec["ms"].is_empty(): _wrap(left, "達成里程碑：" + "、".join(rec["ms"].map(func(x): return x[1])), 30, RED, Rect2(50, 590, 400, 170))
	var r := m.rank()
	for i in r.size():
		var p: Dictionary = m.players[r[i]]; var q := _pan(Rect2(-396, -500 + i * 202, 1316, 192)); var bar := ColorRect.new(); bar.color = Db.PC[r[i]]; bar.position = Vector2(24, 24) * Fit.f; bar.size = Vector2(12, 144.0 * Fit.f.y); q.add_child(bar)
		_lab(q, str(i + 1 if not coop else int(i / 2) + 1), 90, INK, Rect2(50, 0, 90, 192), 1, true); var clip := Control.new(); clip.clip_contents = true; clip.size = Vector2(160, 160) * Fit.k; clip.position = Vector2(230, 96) * Fit.f - clip.size * 0.5; q.add_child(clip)
		var fc: Vector3 = Db.FACE.get(p["char"], Vector3(0.5, 0.33, 258)); var z := fc.z * 1.15; _fig(p["char"], Rect2(Vector2(80, 84) - Vector2(fc.x, fc.y) * z, Vector2(z, z)), 0.0, clip, true)
		_lab(q, p["name"], 50, INK, Rect2(334, 24, 280, 70), 0, true); _lab(q, g.tags[r[i]], 32, RED, Rect2(336, 96, 260, 50)); _lab(q, "總值 %d" % m.total(r[i]), 46, INK, Rect2(620, 24, 640, 70), 2); _lab(q, "土地 %d．奪地 %d．繞 %d 圈" % [m.lands_of(r[i]).size(), p["st"]["taken"], p["laps"]], 32, SOFT, Rect2(620, 96, 640, 50), 2)
	_btn(box, "離開房間", Rect2(-920, 330, 380, 124), func(): await g.net.drain(); g._drop_match(); g.net_close(); home()); _btn(box, "回到房間，再來一局", Rect2(200, 330, 720, 124), func(): await g.net.drain(); g._drop_match(); g.net.quit_game(); room(), true, 48)
