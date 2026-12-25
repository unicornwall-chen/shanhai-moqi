class_name Hud
extends CanvasLayer
## 介面：玩家資訊、手牌、按鈕、提示、對話、圖鑑。所有輸入都匯到 choice 訊號
signal choice(c: Dictionary)
const CW := 204.0
const CH_ := 286.0
var g                      # Main
var root: Control
var plates: Array = []
var round_l: Label
var hand_box: Control
var cards: Array = []
var ok_fn := Callable()
var sel := -1
var prompt_p: Panel
var prompt_l: Label
var btn_box: VBoxContainer
var top_box: HBoxContainer
var detail: Control
var info: Panel
var info_l: RichTextLabel
var toast_l: Label
var arrows: Array = []
var modal: Control
var hand_shown := false

func style(n: String, mg := 40, pad := 22) -> StyleBoxTexture:
	var s := StyleBoxTexture.new(); s.texture = load("res://art/ui/%s.png" % n); s.set_texture_margin_all(mg); s.set_expand_margin_all(9.0);      # 圖的四周有 14 像素透明邊，補回來才不會白白縮小
	s.content_margin_left = pad + 12; s.content_margin_right = pad + 12; s.content_margin_top = pad; s.content_margin_bottom = pad; return s
func button(t: String, red := false, size := 40, minw := 250, minh := 104) -> Button:
	var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(minw, minh); b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_size_override("font_size", size)
	var n := "btn_red" if red else "btn"
	b.add_theme_stylebox_override("normal", style(n, 40, 10)); b.add_theme_stylebox_override("hover", style(n + "_hover", 40, 10)); b.add_theme_stylebox_override("pressed", style(n + "_hover", 40, 10)); b.add_theme_stylebox_override("disabled", style("btn_off", 40, 10))
	var c := Color("fff3da") if red else Color("241c20")
	for k in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(k, c)
	b.add_theme_color_override("font_disabled_color", Color("8a807a"))
	b.pressed.connect(func(): Sfx.play("click"))
	return b
func panel(n: String) -> Panel:
	var p := Panel.new(); p.add_theme_stylebox_override("panel", style(n)); return p

func _init(main) -> void:
	g = main; layer = 10
	root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root); Fit.changed.connect(_refit); _refit()
func _refit() -> void:      # 介面避開瀏海；規則開著就照新比例重開
	root.offset_left = Fit.l; root.offset_top = Fit.t; root.offset_right = -Fit.r; root.offset_bottom = -Fit.b
	if not modal or not is_instance_valid(modal) or modal.is_queued_for_deletion(): return
	if modal.has_meta("album"): unmodal(); album()
	elif not modal.has_meta("keep"): rules(); rules()

## 清掉對局介面；標題與選單會用到
func clean() -> void:
	for c in root.get_children(): c.queue_free()
	plates.clear(); cards.clear(); arrows.clear(); round_l = null; detail = null; modal = null; hand_shown = false
## 蓋在選單上方，給結局對話與規則用
func over(on: bool) -> void:
	clean(); visible = on; layer = 30 if on else 10
var net_bar: Panel
var net_l: Label
var net_b: Button
func build() -> void:
	clean()
	for i in g.m.players.size(): _plate(i)
	round_l = Cards.label("", 34, Color("f6e7c4"), Cards.body, 8, Color("17121a")); round_l.set_anchors_preset(Control.PRESET_CENTER_TOP); round_l.position = Vector2(-224, 14); round_l.size = Vector2(448, 54); round_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; round_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; var rs := StyleBoxFlat.new(); rs.bg_color = Color(0.09, 0.07, 0.10, 0.62); rs.set_corner_radius_all(28); rs.set_content_margin_all(0); round_l.add_theme_stylebox_override("normal", rs); root.add_child(round_l)
	top_box = HBoxContainer.new(); top_box.set_anchors_preset(Control.PRESET_CENTER_TOP); top_box.position = Vector2(-292 if g.net else -324, 74); top_box.add_theme_constant_override("separation", 8); root.add_child(top_box)
	var tb := [["全圖", _on_map], ["規則", func(): rules()], ["加速", _on_speed], ["靜音", _on_mute]]
	if g.net == null: tb.append(["暫存", func(): keep()])
	for q in tb:
		var b := button(q[0], false, 34, 140 if tb.size() < 5 else 124, 84); b.pressed.connect(q[1]); top_box.add_child(b); b.set_meta("k", q[0])
	toast_l = Cards.label("", 42, Color("fff3d6"), Cards.body, 16, Color("17121a")); toast_l.set_anchors_preset(Control.PRESET_TOP_WIDE); toast_l.offset_top = 176; toast_l.offset_bottom = 236; toast_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; toast_l.modulate.a = 0; root.add_child(toast_l)
	hand_box = Control.new(); hand_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); hand_box.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(hand_box)
	prompt_p = panel("panel_dark"); prompt_p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); prompt_p.size = Vector2(1000, 92); prompt_p.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(prompt_p); prompt_p.visible = false
	prompt_l = Cards.label("", 36, Color("f8ecd0")); prompt_l.set_anchors_preset(Control.PRESET_FULL_RECT); prompt_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; prompt_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; prompt_p.add_child(prompt_l)
	btn_box = VBoxContainer.new(); btn_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); btn_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN; btn_box.grow_vertical = Control.GROW_DIRECTION_BEGIN; btn_box.offset_right = -34; btn_box.offset_bottom = -30; btn_box.alignment = BoxContainer.ALIGNMENT_END; btn_box.add_theme_constant_override("separation", 6); root.add_child(btn_box)
	net_bar = panel("panel_dark"); net_bar.set_anchors_preset(Control.PRESET_CENTER_TOP); net_bar.offset_left = -480; net_bar.offset_right = 480; net_bar.offset_top = 250; net_bar.offset_bottom = 366; net_bar.visible = false; root.add_child(net_bar)
	net_l = Cards.label("", 34, Color("f8ecd0")); net_l.position = Vector2(40, 0); net_l.size = Vector2(590, 116); net_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; net_l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY; net_bar.add_child(net_l); net_b = button("電腦代打", true, 36, 280, 92); net_b.position = Vector2(650, 12); net_b.pressed.connect(func(): g.net.takeover()); net_bar.add_child(net_b)
	info = panel("panel_paper"); info.position = Vector2(34, 196); info.size = Vector2(470, 300); info.mouse_filter = Control.MOUSE_FILTER_IGNORE; info.visible = false; root.add_child(info)
	info_l = RichTextLabel.new(); info_l.bbcode_enabled = true; info_l.set_anchors_preset(Control.PRESET_FULL_RECT); info_l.offset_left = 34; info_l.offset_top = 28; info_l.offset_right = -28; info_l.offset_bottom = -20; info_l.scroll_active = false; info_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_l.add_theme_font_override("bold_font", Cards.body); info_l.add_theme_font_size_override("normal_font_size", 34); info_l.add_theme_font_size_override("bold_font_size", 38); info_l.add_theme_color_override("default_color", Color("2a2226")); info.add_child(info_l)
	for c in root.find_children("*", "Control", true, false): if not c is BaseButton: c.mouse_filter = Control.MOUSE_FILTER_IGNORE      # 頭像等圖片會超出外框，不能擋住棋盤的點擊

func _plate(i: int) -> void:
	var w := 590.0
	var p := panel("panel_paper"); p.size = Vector2(w, 158); p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if i == g.me: p.position = Vector2(26, 18)
	elif g.m.players.size() == 2: p.set_anchors_preset(Control.PRESET_TOP_RIGHT); p.offset_left = -w - 26; p.offset_right = -26; p.offset_top = 18; p.offset_bottom = 176
	else:                                      # 三、四人：其他玩家縮小，排在右側
		var k: int = i if i < g.me else i - 1; p.set_anchors_preset(Control.PRESET_TOP_RIGHT); p.scale = Vector2.ONE * 0.70; p.offset_left = -w * 0.70 - 20; p.offset_right = p.offset_left + w; p.offset_top = 14 + k * 116; p.offset_bottom = p.offset_top + 158
	root.add_child(p)
	var pl: Dictionary = g.m.players[i]
	var fr := Panel.new(); var sb := StyleBoxFlat.new(); sb.bg_color = Db.PC[i].lerp(Color("efe4cb"), 0.5); sb.border_color = Db.PC[i]; sb.set_border_width_all(6); sb.set_corner_radius_all(60); fr.add_theme_stylebox_override("panel", sb); fr.position = Vector2(22, 20); fr.size = Vector2(118, 118); fr.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW; p.add_child(fr)
	var im := TextureRect.new(); im.texture = Db.tex("res://art/characters/%s.png" % pl["char"]); im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; Cards.lit(im, pl["char"]); var fc: Vector3 = Db.FACE.get(pl["char"], Vector3(0.5, 0.33, 258)); im.size = Vector2(fc.z, fc.z); im.position = Vector2(59, 59) - Vector2(fc.x, fc.y) * fc.z; fr.add_child(im)
	var nm := Cards.label(pl["name"], 38, Color("241c20"), Cards.brush); nm.position = Vector2(156, 18); p.add_child(nm)
	if g.tags[i] != "": var lv := Cards.label(g.tags[i], 28, Color("a3291c")); lv.position = Vector2(156 + pl["name"].length() * 40 + 12, 24); p.add_child(lv)
	var mana := Cards.label("", 48, Color("241c20")); mana.position = Vector2(156, 58); p.add_child(mana)
	var tot := Cards.label("", 27, Color("5a4c4a")); tot.position = Vector2(292, 80); tot.size = Vector2(270, 36); tot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; p.add_child(tot)
	var bar := ColorRect.new(); bar.color = Color(0.2, 0.16, 0.18, 0.22); bar.position = Vector2(158, 122); bar.size = Vector2(402, 12); p.add_child(bar)
	var fill := ColorRect.new(); fill.color = Db.PC[i]; fill.position = bar.position; fill.size = Vector2(0, 12); p.add_child(fill)
	var seals := []
	var gn: int = g.m.gates.size(); var sz := 48 if gn < 3 else 40
	for k in gn:
		var s := Panel.new(); var ss := StyleBoxFlat.new(); ss.set_corner_radius_all(7); s.add_theme_stylebox_override("panel", ss); s.position = Vector2(558 - (gn - k) * (sz + 5), 22); s.size = Vector2(sz, sz); s.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(s)
		var l := Cards.label(Match.gate_name(g.m.tiles[g.m.gates[k]]), 30 if gn < 3 else 26, Color.WHITE, Cards.brush); l.set_anchors_preset(Control.PRESET_FULL_RECT); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; s.add_child(l); seals.append([s, ss, l])
	plates.append({"p": p, "mana": mana, "tot": tot, "fill": fill, "seals": seals, "shown": float(pl["mana"])}); refresh()

func refresh() -> void:
	for i in plates.size():
		var pl: Dictionary = g.m.players[i]; var q: Dictionary = plates[i]
		if absf(q["shown"] - pl["mana"]) > 0.5:
			var tw := create_tween(); tw.tween_method(func(v: float) -> void: q["shown"] = v; q["mana"].text = "墨 %d" % int(v), q["shown"], float(pl["mana"]), 0.5)
		else: q["mana"].text = "墨 %d" % pl["mana"]
		var t: int = g.m.score(i); var gl: int = g.m.goal(i); q["tot"].text = "地 %d　%d/%d" % [g.m.lands_of(i).size(), t, gl]
		create_tween().tween_property(q["fill"], "size:x", 402.0 * clampf(t / float(gl), 0, 1), 0.5)
		for k in q["seals"].size():
			var on: bool = pl["seals"].has(g.m.gates[k]); q["seals"][k][1].bg_color = Color("b8281c") if on else Color(0.2, 0.16, 0.18, 0.12); q["seals"][k][2].add_theme_color_override("font_color", Color("fbeed6") if on else Color(0.2, 0.16, 0.18, 0.4))
		q["p"].modulate = Color.WHITE if g.m.cur == i else Color(0.74, 0.72, 0.75)
	if round_l: round_l.text = "%s　第 %d 輪 / %d" % [g.m.chapter["name"], mini(g.m.round_no, g.m.max_round), g.m.max_round]

func toast(t: String, dur := 1.3) -> void:
	if toast_l == null or not is_instance_valid(toast_l): return
	toast_l.text = t; toast_l.modulate.a = 1
	var tw := toast_l.create_tween()
	tw.tween_interval(dur); tw.tween_callback(func(): if toast_l and toast_l.text == t: toast_l.modulate.a = 0)
func prompt(t: String) -> void:
	prompt_p.visible = t != ""; prompt_l.text = t
	var up := (330.0 if cards.is_empty() or cards[0].size.y >= CH_ else 266.0) if hand_shown else 34.0
	var w := clampf(t.length() * 38.0 + 120, 520, 1240)
	prompt_p.offset_left = -w / 2; prompt_p.offset_right = w / 2; prompt_p.offset_top = -up - 92; prompt_p.offset_bottom = -up
func buttons(list: Array) -> void:
	for c in btn_box.get_children(): c.visible = false; c.queue_free()
	for q in list:
		var b := button(q[1], q.size() > 2 and q[2], 40, 270, 104); b.disabled = q.size() > 3 and q[3]; b.pressed.connect(func(): choice.emit({"b": q[0]})); btn_box.add_child(b)
func clear_ui() -> void:
	prompt(""); buttons([]); hide_detail(); clear_arrows(); g.board.highlight([]); info.visible = false; sel = -1

# ---------- 手牌 ----------
func show_hand(p: Dictionary, fn := Callable(), only := false) -> void:
	for c in cards: c.queue_free()
	cards.clear(); ok_fn = fn; sel = -1; hand_shown = true
	var idx := []
	for i in p["hand"].size():
		if not only or fn.call(p["hand"][i]): idx.append(i)
	var n := idx.size(); var sc := 0.86 if only else 1.0; var W := root.size.x; var gap := minf((CW + 8) * sc, (minf(1240.0, W * 0.34) if only else W - 780.0 - CW * 0.1) / maxf(n, 1)); var mid_x := 0.0 if only else 60.0      # 手牌讓出左邊的大卡與右邊的按鈕      # 戰鬥中縮小一點，不蓋住攻命欄
	for k in n:
		var i: int = idx[k]; var id: String = p["hand"][i]
		var t := TextureButton.new(); t.texture_normal = Cards.tex(id); t.ignore_texture_size = true; t.stretch_mode = TextureButton.STRETCH_SCALE; t.size = Vector2(CW, CH_) * sc; t.focus_mode = Control.FOCUS_NONE
		var x := (k - (n - 1) / 2.0) * gap - CW * sc / 2 + mid_x; t.position = Vector2(x, 60); t.set_meta("i", i); t.set_meta("ok", not fn.is_valid() or fn.call(id))
		t.modulate = Color.WHITE if t.get_meta("ok") else Color(0.55, 0.52, 0.55)
		t.pressed.connect(func(): Sfx.play("click"); choice.emit({"card": i})); hand_box.add_child(t); cards.append(t)
		var tw := create_tween(); tw.tween_interval(k * 0.03); tw.tween_property(t, "position:y", _cy(t), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func _cy(t) -> float: return -t.size.y + (24.0 if t.get_meta("ok") else 64.0) - ((46.0 if t.size.y >= CH_ else 28.0) if t.get_meta("i") == sel else 0.0)
func hide_hand() -> void:
	hand_shown = false
	for t in cards:
		var tw := create_tween(); tw.tween_property(t, "position:y", 60.0, 0.18); tw.tween_callback(t.queue_free)
	cards.clear()
func select(i: int, id := "") -> void:
	sel = i
	for t in cards: create_tween().tween_property(t, "position:y", _cy(t), 0.12); t.z_index = 5 if t.get_meta("i") == i else 0
	if id != "": show_detail(id)
	elif i < 0: hide_detail()
func show_detail(id: String, right := false) -> void:
	hide_detail(); info.visible = false
	detail = TextureRect.new(); detail.texture = Cards.tex(id); detail.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; detail.size = Vector2(394, 552); detail.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(detail)
	detail.position = Vector2(root.size.x - 430, 196) if right else Vector2(36, 196); detail.modulate.a = 0; create_tween().tween_property(detail, "modulate:a", 1.0, 0.12)
func hide_detail() -> void:
	if detail and is_instance_valid(detail): detail.queue_free()
	detail = null

func tile_info(t: Dictionary) -> void:
	hide_detail()
	var s := ""
	match t["kind"]:
		"castle": s = "[b]畫心[/b]\n蓋滿 %d 座印門再回到這裡，得 %d 墨力加每塊土地 %d，召喚獸也會回復。" % [g.m.gates.size(), int(g.m.rule.get("lap", Match.LAP_GAIN)), Match.LAP_PER_LAND]
		"gate": s = "[b]%s印門[/b]\n第一次經過蓋印並得 %d 墨力。蓋滿 %d 座再回畫心。" % [Match.gate_name(t), Match.GATE_GAIN, g.m.gates.size()]
		"ferry": s = "[b]渡口[/b]\n停在這裡時，可以免費搭船到另一座渡口。"
		"shrine": s = "[b]山神祠[/b]\n停在這裡得到墨力，輪數越後面越多。"
		_:
			s = "[b]%s地[/b]" % (Db.EN[t["elem"]] if t["elem"] != "none" else "素")
			if t["owner"] >= 0: s = "[b][color=#%s]%s[/color][/b]\n" % [Db.PC[t["owner"]].darkened(0.3).to_html(false), "我的土地" if t["owner"] == g.me else ("%s 的土地" % g.m.players[t["owner"]]["name"])] + s
			if t["owner"] >= 0:
				var c: Dictionary = Db.cards[t["cid"]]; var lb := Db.land_bonus(t["cid"], t["elem"], t["lv"])
				s += "　%d 級\n%s（%s）\n攻 %d　命 %d / %d\n地脈 命 +%d\n過路費 %d" % [t["lv"], c["name"], Db.EN[c["elem"]], c["st"], t["hp"], c["hp"], lb, g.m.toll(t)]
			else: s += "\n還沒有主人" + ("，前任留下 %d 級" % t["lv"] if t["lv"] > 1 else "")
			if t["x2"]: s += "\n窯口：過路費兩倍"
			if t["wall"]: s += "\n城牆：守地命 +%d" % int(g.m.rule.get("wall", 20))
			if t["stage"]: s += "\n戲台：每輪換屬性"
	info_l.text = s; info.visible = true; var ln := 0
	var rx := RegEx.create_from_string("\\[.*?\\]")
	for q in rx.sub(s, "", true).split("\n"): ln += maxi(1, ceili(q.length() / 11.8))
	info.size.y = 62 + ln * 48; return

# ---------- 岔路箭頭 ----------
func show_arrows(from: int, opts: Array) -> void:
	clear_arrows()
	for o in opts:
		var b := button("", true, 60, 124, 124); b.size = Vector2(124, 124); root.add_child(b); b.position = g.board.screen_of(o) - root.position - Vector2(62, 62)
		var d: Vector3 = g.board.tpos(o) - g.board.tpos(from)
		b.text = ("" if absf(d.z) < 0.1 else ("上" if d.z < 0 else "下")); b.text = ("右" if d.x > 0.1 else ("左" if d.x < -0.1 else "")) + b.text
		if b.text.length() > 1: b.add_theme_font_size_override("font_size", 42)
		b.pressed.connect(func(): choice.emit({"tile": o})); b.set_meta("o", o); arrows.append(b)
func clear_arrows() -> void:
	for a in arrows: a.queue_free()
	arrows.clear()
func _process(_dt: float) -> void:
	for a in arrows: a.position = g.board.screen_of(a.get_meta("o")) - root.position - Vector2(62, 62)

# ---------- 對話、規則、結算 ----------
func _dim() -> Control:
	var c := ColorRect.new(); c.color = Color(0.05, 0.045, 0.07, 0.72); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.offset_left = -Fit.l; c.offset_top = -Fit.t; c.offset_right = Fit.r; c.offset_bottom = Fit.b; root.add_child(c); return c
func dialog(lines: Array, dim := 0.45) -> void:   # lines: [[角色圖, 名字, 台詞, 0左/1右]]
	var bg := _dim(); bg.color.a = dim
	var im := TextureRect.new(); im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; im.size = Vector2(760, 760); bg.add_child(im)
	var p := panel("panel_paper"); p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); p.offset_left = 60 + Fit.l; p.offset_right = -60 - Fit.r; p.offset_top = -330; p.offset_bottom = -36 - Fit.b * 0.5; p.mouse_filter = Control.MOUSE_FILTER_IGNORE; bg.add_child(p)
	var nm := Cards.label("", 46, Color("a3291c"), Cards.brush); nm.position = Vector2(60, 34); p.add_child(nm)
	var tx := Cards.label("", 42, Color("2a2226")); tx.position = Vector2(60, 104); tx.size = Vector2(1500, 160); tx.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY; p.add_child(tx)
	var hint := Cards.label("點一下繼續", 28, Color("8a7a70")); hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); hint.offset_left = -230; hint.offset_top = -72; p.add_child(hint)
	bg.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: choice.emit({"next": true}))
	for l in lines:
		var pid := Db.portrait(l[0], l[4] if l.size() > 4 else ""); im.flip_h = l[3] == 0 and pid.ends_with("_34"); im.texture = Db.tex("res://art/characters/%s.png" % pid); im.size = Vector2(760, 760) if l[0] != "atuo" else Vector2(430, 430)
		Cards.lit(im, pid, 0.045)
		im.size *= clampf(Fit.view.y / 1080.0, 0.84, 1.25); var py := Fit.view.y - 330 - im.size.y + (110 if l[0] != "atuo" else 50)
		im.position = Vector2(90 + Fit.l if l[3] == 0 else Fit.view.x - 90 - Fit.r - im.size.x, py); im.modulate.a = 0; create_tween().tween_property(im, "modulate:a", 1.0, 0.2)
		nm.text = l[1]; tx.text = l[2]; tx.size.x = p.size.x - 120; tx.visible_ratio = 0
		var tw := create_tween(); tw.tween_property(tx, "visible_ratio", 1.0, l[2].length() * 0.03)
		if g.auto: await g.get_tree().create_timer(0.8).timeout
		else:
			await choice
			if tx.visible_ratio < 1.0: tw.kill(); tx.visible_ratio = 1.0; await choice
		Sfx.play("click")
	bg.queue_free()

func rules() -> void:
	if modal and is_instance_valid(modal): modal.queue_free(); modal = null; return
	modal = _dim(); var M: Match = g.m if g.playing else null; var lp: int = int(M.rule.get("lap", Match.LAP_GAIN)) if M else Match.LAP_GAIN; var cn := "" if M == null else "\n[b][color=#a3291c]本章機關．%s[/color][/b]　%s" % [M.chapter["rule_name"], M.chapter["rule_text"]]
	var p := panel("panel_paper"); p.set_anchors_preset(Control.PRESET_FULL_RECT); p.offset_left = Fit.l + 30; p.offset_right = -Fit.r - 30; p.offset_top = Fit.t + 24; p.offset_bottom = -Fit.b - 24; modal.add_child(p)
	var r := RichTextLabel.new(); r.bbcode_enabled = true; r.set_anchors_preset(Control.PRESET_FULL_RECT); r.offset_left = 62; r.offset_right = -62; r.offset_top = 40; r.offset_bottom = -140; r.add_theme_font_override("bold_font", Cards.body); r.add_theme_color_override("default_color", Color("2a2226")); r.add_theme_constant_override("line_separation", 6)
	r.text = "[b][color=#a3291c]怎麼贏[/color][/b]　墨力加土地總值達到 %d，並回到畫心。滿 %d 輪就比總值。%s\n[b][color=#a3291c]一回合[/color][/b]　抽 1 張 → 可用 1 張符咒 → 擲骰前進 → 在停下的格子行動。\n[b][color=#a3291c]空地[/color][/b]　付墨力召喚神獸，土地就是你的，也可以改下領地令。\n[b][color=#a3291c]對手的地[/color][/b]　付過路費，或派手上的神獸攻地。打輸仍要付費。這回合路過的敵地也能攻打，多付 20 墨力。\n[b][color=#a3291c]領地令[/color][/b]　這回合路過或停留的己方土地，可升級、改屬性、換獸或移動。停在畫心、印門、山神祠時，全部己方土地都能選。\n[b][color=#a3291c]相剋[/color][/b]　木剋土、土剋水、水剋火、火剋金、金剋木。剋到對方時攻 +20。\n[b][color=#a3291c]地脈[/color][/b]　守地時，屬性相同每級命 +10；土地生神獸每級命 +5。\n　　　（木生火、火生土、土生金、金生水、水生木）\n[b][color=#a3291c]連地[/color][/b]　同屬性土地越多，過路費與地價越高，最高 1.8 倍。\n[b][color=#a3291c]繞圈[/color][/b]　每座印門都蓋印後回畫心，得 %d 加每塊土地 %d 墨力。\n[b][color=#a3291c]沒錢了[/color][/b]　付不出過路費時，自己選土地變賣，賣價就是地價。全賣光還不夠，就回畫心用 250 墨力重來，不會直接判輸。" % [M.target if M else 2000, M.max_round if M else 25, "" if M else "（各章不同）", lp, Match.LAP_PER_LAND] + cn
	p.add_child(r)
	var plain := RegEx.create_from_string("\\[.*?\\]").sub(r.text, "", true); var room := Vector2(Fit.view.x - Fit.l - Fit.r - 60 - 124, Fit.view.y - Fit.t - Fit.b - 48 - 180); var z := 58      # 字盡量大，剛好放得下為止
	while z > 28 and Cards.body.get_multiline_string_size(plain, HORIZONTAL_ALIGNMENT_LEFT, room.x, z, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_GRAPHEME_BOUND).y > room.y * 0.90: z -= 1
	r.add_theme_font_size_override("normal_font_size", z); r.add_theme_font_size_override("bold_font_size", z + 2)
	var row := HBoxContainer.new(); row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); row.offset_top = -128; row.offset_bottom = -30; row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 26); p.add_child(row)
	var mu := button("音樂：開" if Sfx.music_on else "音樂：關", false, 38, 270, 96); row.add_child(mu); mu.pressed.connect(func(): mu.text = "音樂：開" if Sfx.toggle_music() else "音樂：關")
	var q := button("畫質：精細" if g.fine else "畫質：省電", false, 38, 290, 96); row.add_child(q); q.pressed.connect(func(): g.fine = not g.fine; g.quality(); Save.opt["fine"] = g.fine; Save.save(); q.text = "畫質：精細" if g.fine else "畫質：省電")
	if g.playing: var al := button("山海契譜", false, 38, 250, 96); row.add_child(al); al.pressed.connect(func(): unmodal(); album())
	if Fit.js and Fit.js.can(): var fu := button("全螢幕", false, 38, 230, 96); row.add_child(fu); fu.pressed.connect(func(): Fit.js.full())
	if g.playing:
		var lv := button("離開對局" if g.net else "暫存離開", false, 38, 260, 96); row.add_child(lv)
		lv.pressed.connect(func():
			if g.net == null: g.leave()
			elif lv.text == "離開對局": lv.text = "確定離開？"
			else: g.leave())
	var b := button("關閉", true, 38, 260, 96); row.add_child(b); b.pressed.connect(func(): modal.queue_free(); modal = null; if layer == 30: over(false))

## 對局中翻契譜：蓋在棋盤上，關掉就回到原本的操作
func album() -> void:
	modal = _dim(); modal.set_meta("keep", true); modal.set_meta("album", true); modal.color.a = 0.9; Album.mine = g.m.players[g.me]["deck_key"]; modal.add_child(Album.new(self, unmodal))
func unmodal() -> void:
	if modal and is_instance_valid(modal): modal.queue_free()
	modal = null
## 暫存：說明存到哪裡，讓玩家選繼續或回標題
func keep() -> void:
	if modal and is_instance_valid(modal): return
	modal = _dim(); modal.set_meta("keep", true); var p := panel("panel_paper"); p.set_anchors_preset(Control.PRESET_CENTER); p.offset_left = -560 + Fit.mid().x; p.offset_right = 560 + Fit.mid().x; p.offset_top = -250; p.offset_bottom = 250; modal.add_child(p); Sfx.play("stamp", 2)
	var a := Cards.label("已經暫存", 76, Color("a3291c"), Cards.brush); a.set_anchors_preset(Control.PRESET_TOP_WIDE); a.offset_top = 44; a.offset_bottom = 150; a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; p.add_child(a)
	var t := Cards.label("已存到第 %d 輪，會從%s回合的開頭接回來。\n之後每一回合都會自動存，直接關掉網頁也沒關係。" % [g.m.round_no, "你這" if g.m.cur == g.me else "對手這"], 36, Color("2a2226")); t.set_anchors_preset(Control.PRESET_TOP_WIDE); t.offset_top = 176; t.offset_bottom = 320; t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; p.add_child(t)
	var row := HBoxContainer.new(); row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); row.offset_top = -160; row.offset_bottom = -44; row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 40); p.add_child(row)
	var x := button("回標題", false, 44, 340, 112); row.add_child(x); x.pressed.connect(func(): g.leave())
	var y := button("繼續玩", true, 44, 340, 112); row.add_child(y); y.pressed.connect(func(): modal.queue_free(); modal = null)

func _on_map() -> void:
	if g.board.overview: g.board.track(g.m.cur)
	else: g.board.see_all()
func _on_speed() -> void:
	Engine.time_scale = 1.0 if Engine.time_scale > 1.5 else 2.0
	for b in top_box.get_children(): if b.get_meta("k") == "加速": b.text = "常速" if Engine.time_scale > 1.5 else "加速"
func _on_mute() -> void:
	var m_: bool = Sfx.toggle()
	for b in top_box.get_children(): if b.get_meta("k") == "靜音": b.text = "開聲" if m_ else "靜音"
