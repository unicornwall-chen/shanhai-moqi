class_name Battle3D
extends SubViewportContainer
## 戰鬥舞台：兩張契卡對峙，五行攻擊特效與卡片消逝
const MODE := {"none": 0, "fire": 1, "water": 2, "wood": 3, "metal": 4, "earth": 5}
const PX := 3.35
const PY := 0.95
var vp: SubViewport
var cam: Camera3D
var bg_mat: ShaderMaterial
var card := {}
var mat := {}
var fig := {}
var base := Vector3(0, 0.15, 11.8)
var shake := 0.0
var push := 0.0
var plates := {}
var ui: Control
var title: Label
var hpv := {}

func _init() -> void:
	stretch = true; set_anchors_preset(Control.PRESET_FULL_RECT); visible = false; mouse_filter = Control.MOUSE_FILTER_STOP
	vp = SubViewport.new(); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_2X; vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE; add_child(vp)
	cam = Camera3D.new(); cam.fov = 36; cam.position = base; vp.add_child(cam)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, -30, 0); vp.add_child(sun)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("08080d"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("a9a3b5"); e.ambient_light_energy = 0.7; we.environment = e; vp.add_child(we)
	var bg := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(52, 22); bg.mesh = q; bg.position = Vector3(0, 1, -12)
	bg_mat = ShaderMaterial.new(); bg_mat.shader = load("res://shaders/battle_bg.gdshader"); bg_mat.set_shader_parameter("tex", load("res://art/ui/ground_1.jpg")); bg_mat.set_shader_parameter("noise", load("res://art/fx/noise.png")); bg_mat.render_priority = -10; bg.material_override = bg_mat; vp.add_child(bg)
	for s in ["a", "d"]:
		var c := MeshInstance3D.new(); var cq := QuadMesh.new(); cq.size = Vector2(6.0, 8.4); c.mesh = cq
		var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/card.gdshader"); mt.set_shader_parameter("noise", load("res://art/fx/noise.png")); mt.set_shader_parameter("back", load("res://art/ui/card_back.jpg")); c.material_override = mt; vp.add_child(c); card[s] = c; mat[s] = mt
		var f := Figure.new(4.2, 0.5, 2, 60); f.rotation.x = 0; f.position = Vector3(0, 0.86, 0.55); f.idle = 0.34; f.scale.x = -1.0 if s == "a" else 1.0; c.add_child(f); fig[s] = f
func _ready() -> void:
	ui = Control.new(); ui.set_anchors_preset(Control.PRESET_FULL_RECT); ui.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child.call_deferred(ui)

static func burst(tx: String, col: Color, amount: int, spd: float, grav: float, spread: float, life: float, size: float, dir := Vector3.UP, box := Vector3.ZERO, spin := 300.0) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.one_shot = true; p.emitting = true; p.explosiveness = 0.88; p.amount = amount; p.lifetime = life; p.direction = dir; p.spread = spread; p.initial_velocity_min = spd * 0.45; p.initial_velocity_max = spd; p.gravity = Vector3(0, grav, 0)
	p.scale_amount_min = size * 0.5; p.scale_amount_max = size * 1.25; p.angle_min = 0; p.angle_max = 360; p.angular_velocity_min = -spin; p.angular_velocity_max = spin
	if box != Vector3.ZERO: p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = box
	var cv := Curve.new(); cv.add_point(Vector2(0, 1)); cv.add_point(Vector2(0.6, 0.8)); cv.add_point(Vector2(1, 0)); p.scale_amount_curve = cv
	var g := Gradient.new(); g.set_color(0, col.lightened(0.25)); g.set_color(1, col.darkened(0.35)); p.color_initial_ramp = g
	var q := QuadMesh.new(); q.size = Vector2.ONE
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.albedo_texture = load("res://art/fx/%s.png" % tx); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true; m.no_depth_test = true; m.render_priority = 8
	q.material = m; p.mesh = q
	p.finished.connect(p.queue_free)
	return p

func _part(pos: Vector3, p: CPUParticles3D) -> void:
	p.position = pos; vp.add_child(p)

func _fx(kind: int, pos: Vector3, sz: Vector2, dur: float, c1: Color, c2: Color, rot := 0.0, flip := false, from = null) -> void:
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = sz; q.mesh = qm; q.position = pos; q.rotation.z = rot
	if flip: q.scale.x = -1
	var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/fx.gdshader"); mt.render_priority = 5; mt.set_shader_parameter("noise", load("res://art/fx/noise.png")); mt.set_shader_parameter("kind", kind); mt.set_shader_parameter("c1", c1); mt.set_shader_parameter("c2", c2); q.material_override = mt; vp.add_child(q)
	var tw := create_tween(); tw.tween_method(func(v: float) -> void: mt.set_shader_parameter("t", v), 0.0, 1.0, dur)
	if from != null: q.position = from; tw.parallel().tween_property(q, "position", pos, dur).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(q.queue_free)

func _wait(t: float) -> void: await get_tree().create_timer(t).timeout
func _sp(s: String, k: String, v) -> void: mat[s].set_shader_parameter(k, v)
func home(s: String) -> Vector3: return Vector3((-PX if s == "a" else PX) * clampf(Fit.a / 1.78, 0.77, 1.24), PY, 0)      # 長螢幕把兩張卡拉開，中間放手牌；方螢幕靠攏，不會超出畫面

func _process(dt: float) -> void:
	if not visible: return
	shake = maxf(0.0, shake - dt * 1.5); push = lerpf(push, 0.0, 1.0 - exp(-dt * 3.0))
	cam.position = base + Vector3(sin(Time.get_ticks_msec() * 0.0006) * 0.12, 0, -push) + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake
	for s in plates: _place(s)

func _place(s: String) -> void:
	var p := cam.unproject_position(Vector3(home(s).x, PY - 2.16, 0))
	plates[s]["root"].position = Vector2(p.x - 260, p.y + 4)

# ---------- 數值牌 ----------
func _plate(s: String, nm: String, pc: Color) -> void:
	var r := Control.new(); r.size = Vector2(520, 110); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(r)
	var bg := Panel.new(); var sb := StyleBoxTexture.new(); sb.texture = load("res://art/ui/panel_dark.png"); sb.set_texture_margin_all(40); bg.add_theme_stylebox_override("panel", sb); bg.size = r.size; r.add_child(bg)
	var tag := ColorRect.new(); tag.color = pc; tag.position = Vector2(26, 27); tag.size = Vector2(10, 56); r.add_child(tag)
	var st := Cards.label("", 58, Color("ff9a7a"), Cards.body, 10, Color("1a1216")); st.position = Vector2(48, 14); st.size = Vector2(170, 80); st.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; r.add_child(st)
	var hp := Cards.label("", 58, Color("9fdcff"), Cards.body, 10, Color("1a1216")); hp.position = Vector2(230, 14); hp.size = Vector2(264, 80); hp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; r.add_child(hp)
	var nt := Cards.label("", 34, Color("ffe6a6"), Cards.body, 10, Color("1a1216")); nt.position = Vector2(0, 100); nt.size = Vector2(520, 50); nt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; r.add_child(nt)
	plates[s] = {"root": r, "st": st, "hp": hp, "nt": nt}; _place(s)
func show_calc(r: Dictionary) -> void:
	plates["a"]["st"].text = "攻 %d" % r["ast"]; plates["d"]["st"].text = "攻 %d" % r["dst"]
	set_hp("a", r["ahp"] + r["aex"], r["aex"]); set_hp("d", r["dhp"] + r["dex"] + r["land"], r["dex"] + r["land"])
	plates["a"]["nt"].text = "　".join(r["an"]); plates["d"]["nt"].text = "　".join(r["dn"])
func set_hp(s: String, v: int, bonus := 0) -> void:
	hpv[s] = v; plates[s]["hp"].text = "命 %d" % v + ("（+%d）" % bonus if bonus > 0 else ""); plates[s]["hp"].add_theme_font_size_override("font_size", (40 if v > 99 else 46) if bonus > 0 else 58)

func pop(pos: Vector3, txt: String, col: Color, size := 130, font: Font = null) -> void:
	var l := Cards.label(txt, size, col, font if font else Cards.body, 28, Color("170f13")); l.size = Vector2(700, 220); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.pivot_offset = Vector2(350, 110); l.position = cam.unproject_position(pos) - Vector2(350, 110); ui.add_child(l)
	l.scale = Vector2.ONE * 2.2; l.modulate.a = 0
	var tw := create_tween(); tw.tween_property(l, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.parallel().tween_property(l, "modulate:a", 1.0, 0.08); tw.tween_interval(0.5); tw.tween_property(l, "position:y", l.position.y - 90, 0.35); tw.parallel().tween_property(l, "modulate:a", 0.0, 0.35); tw.tween_callback(l.queue_free)
func stamp(pos: Vector3, ch: String) -> void:      # 朱印蓋章
	var pn := Panel.new(); var sb := StyleBoxFlat.new(); sb.bg_color = Color("b8281c"); sb.set_corner_radius_all(16); sb.border_color = Color("f3e2c4"); sb.set_border_width_all(7); pn.add_theme_stylebox_override("panel", sb); pn.size = Vector2(210, 210); pn.pivot_offset = Vector2(105, 105); pn.position = cam.unproject_position(pos) - Vector2(105, 105); pn.rotation = -0.14; pn.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(pn)
	var l := Cards.label(ch, 160, Color("f8ead0"), Cards.brush); l.set_anchors_preset(Control.PRESET_FULL_RECT); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; pn.add_child(l)
	pn.scale = Vector2.ONE * 3.0; pn.modulate.a = 0; Sfx.play("stamp", 3)
	var tw := create_tween(); tw.tween_property(pn, "scale", Vector2.ONE, 0.14).set_ease(Tween.EASE_IN); tw.parallel().tween_property(pn, "modulate:a", 1.0, 0.1); tw.tween_interval(0.62); tw.tween_property(pn, "modulate:a", 0.0, 0.25); tw.tween_callback(pn.queue_free)

# ---------- 流程 ----------
func open(b: Dictionary, m: Match) -> void:
	for c in ui.get_children(): c.queue_free()
	plates.clear(); visible = true; shake = 0; push = 0
	var t: Dictionary = b["tile"]
	bg_mat.set_shader_parameter("tex", load("res://art/ui/ground_%d.jpg" % m.chapter["id"])); bg_mat.set_shader_parameter("tint", Db.EC[t["elem"]].darkened(0.12)); bg_mat.set_shader_parameter("heat", 0.0)
	for s in ["a", "d"]:
		var id: String = b["acid"] if s == "a" else t["cid"]
		_sp(s, "face", Cards.tex(id, true)); fig[s].set_art("creatures", id); fig[s].put("p", 0.0); fig[s].put("flash", 0.0); fig[s].visible = false; _sp(s, "p", 0.0); _sp(s, "flash", 0.0); _sp(s, "shade", 1.0); card[s].visible = true; card[s].scale = Vector3.ONE
		card[s].position = home(s) + Vector3(-9 if s == "a" else 9, 2.5, 2); card[s].rotation = Vector3(0, PI, 0.5 if s == "a" else -0.5)
	title = Cards.label("%s 攻地　%s地 %d 級" % [m.players[b["a"]]["name"], Db.EN[t["elem"]] if t["elem"] != "none" else "素", t["lv"]], 44, Color("f6e7c4"), Cards.body, 14, Color("17121a")); title.set_anchors_preset(Control.PRESET_TOP_WIDE); title.offset_top = 22 + Fit.t; title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ui.add_child(title)

func enter(b: Dictionary, m: Match) -> void:
	for s in ["a", "d"]:
		Sfx.play("flip")
		var tw := create_tween().set_parallel(true); tw.tween_property(card[s], "position", home(s), 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); tw.tween_property(card[s], "rotation", Vector3(0, 0.22 if s == "a" else -0.22, 0), 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await _wait(0.22)
	await _wait(0.42)
	for s in ["a", "d"]:             # 神獸由卡面躍出
		var f: Figure = fig[s]; var sg := -1.0 if s == "a" else 1.0; f.visible = true; f.scale = Vector3(sg * 0.2, 0.2, 0.05); f.position = Vector3(0, 0.55, 0.05); f.yaw = 0.0
		var tw := create_tween().set_parallel(true); tw.tween_property(f, "scale", Vector3(sg, 1, 1), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_property(f, "position", Vector3(0, 0.86, 0.55), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_fx(0, home(s) + Vector3(0, 0.4, 0.2), Vector2(5.6, 5.6), 0.6, Db.EC[Db.cards[b["acid"] if s == "a" else b["tile"]["cid"]]["elem"]], Color("141118")); Sfx.play("ink", -3)
	await _wait(0.35)
	_plate("a", "", Db.PC[b["a"]]); _plate("d", "", Db.PC[b["d"]])
	show_calc(m.calc(b))

func item(b: Dictionary, s: String, m: Match) -> void:
	var id: String = b[s + "item"]
	if id == "":
		pop(home(s) + Vector3(0, -0.2, 0), "不用法器", Color("cfc7b8"), 56); await _wait(0.45); return
	var c := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(3.6, 5.04); c.mesh = q; var mt: ShaderMaterial = mat[s].duplicate(); mt.set_shader_parameter("face", Cards.tex(id)); mt.set_shader_parameter("p", 0.0); mt.render_priority = 3; c.material_override = mt; vp.add_child(c)
	c.position = home(s) + Vector3(0, 6, 2.5); c.rotation.y = PI; Sfx.play("flip")
	var tw := create_tween(); tw.tween_property(c, "position", home(s) + Vector3(0, 0.4, 3.0), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.parallel().tween_property(c, "rotation:y", 0.0, 0.45); tw.tween_interval(0.55); tw.tween_property(c, "position", home(s), 0.25).set_ease(Tween.EASE_IN); tw.parallel().tween_property(c, "scale", Vector3.ONE * 0.2, 0.25); await tw.finished
	c.queue_free(); _flash(s, Color("fff1c0")); Sfx.play("levelup", -5); _fx(6, home(s) + Vector3(0, 0, 0.3), Vector2(7, 7), 0.5, Color("ffe39a"), Color("d8a33a")); show_calc(m.calc(b)); await _wait(0.45)

func _flash(s: String, col := Color.WHITE) -> void:
	_sp(s, "fcol", col); fig[s].put("fcol", col); var tw := create_tween(); tw.tween_method(func(v: float) -> void:
		_sp(s, "flash", v); fig[s].put("flash", v)
	, 0.9, 0.0, 0.3)

func fight(b: Dictionary, res: Dictionary) -> void:
	var cid := {"a": b["acid"], "d": b["tile"]["cid"]}
	await _wait(0.25)
	for e in res["ev"]:
		var w: String = e["who"]; var f: String = "d" if w == "a" else "a"
		var el: String = Db.cards[cid[w]]["elem"]
		await _strike(w, f, el, e)
		if e["back"] > 0:
			_fx(6, home(f) + Vector3(0, 0, 0.6), Vector2(6, 6), 0.4, Color("e9f3ff"), Color("8fb6d6")); Sfx.play("metal", -3); await _wait(0.2)
			_flash(w); pop(home(w) + Vector3(0, 0.6, 1), "反彈 -%d" % e["back"], Color("bfe3ff"), 84); shake = 0.14; set_hp(w, e[w]); await _wait(0.45)
		for q in ["a", "d"]:
			if e[q + "_dead"]: await vanish(q, Db.cards[cid["d" if q == "a" else "a"]]["elem"])
		await _wait(0.15)
	if res["ev"].is_empty(): return

func _strike(w: String, f: String, el: String, e: Dictionary) -> void:
	var sg := 1.0 if w == "a" else -1.0
	var c: MeshInstance3D = card[w]; var H := home(f); var r0 := c.rotation
	var tw := create_tween(); tw.tween_property(c, "position", home(w) + Vector3(-0.9 * sg, 0.1, 0.4), 0.22).set_ease(Tween.EASE_OUT); tw.parallel().tween_property(c, "rotation:z", 0.13 * sg, 0.22); tw.tween_property(c, "position", home(w) + Vector3(1.5 * sg, 0.05, 1.3), 0.12).set_ease(Tween.EASE_IN); tw.parallel().tween_property(c, "rotation:z", -0.10 * sg, 0.12); tw.tween_property(c, "position", home(w), 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); tw.parallel().tween_property(c, "rotation", r0, 0.5)
	var fw: Figure = fig[w]; var t3 := create_tween(); t3.tween_property(fw, "position", Vector3(-0.5 * sg, 0.75, 0.4), 0.22).set_ease(Tween.EASE_OUT); t3.tween_property(fw, "position", Vector3(1.5 * sg, 0.5, 1.7), 0.12).set_ease(Tween.EASE_IN); t3.tween_property(fw, "position", Vector3(0, 0.86, 0.55), 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); fw.yaw = 0.7 * sg
	await _wait(0.3)
	var C: Color = Db.EC[el]; var big := 1.3 if e["ke"] else 1.0; push = 1.6
	match el:
		"fire":
			Sfx.play("fire"); _fx(1, H + Vector3(-0.3 * sg, 0, 1.2), Vector2(6.4, 3.6) * big, 0.4, Color("ff8a24"), Color("a81c08"), 0.0, sg < 0, home(w) + Vector3(1.0 * sg, 0, 1.2)); await _wait(0.37)
			_part(H + Vector3(0, -0.4, 1), burst("dot", Color("ff7a1e"), 46, 7.0 * big, 5.5, 180, 0.95, 0.34)); _part(H + Vector3(0, -1.2, 1), burst("spark", Color("ffd25a"), 24, 6.0, 4.0, 70, 1.1, 0.3)); _fx(6, H + Vector3(0, 0, 0.9), Vector2(8, 8) * big, 0.5, Color("ffb13d"), Color("d13a10"))
		"water":
			Sfx.play("water"); _fx(2, Vector3(0.6 * sg, 0.6, 1.4), Vector2(17, 7.6 * big), 1.05, Color("4d95c4"), Color("123a63"), 0.0, sg < 0); await _wait(0.55)
			_part(H + Vector3(0, 0.5, 1), burst("dot", Color("a9daf2"), 54, 7.5 * big, -13.0, 75, 1.0, 0.27))
		"wood":
			Sfx.play("wood")
			for i in 5: _fx(3, H + Vector3(-1.7 + i * 0.85, 0.35 - absf(i - 2) * 0.35, 0.9 + i * 0.05), Vector2(2.7, 6.0 * big), 0.95 + i * 0.05, Color("7fae4e"), Color("22401c"), (i - 2) * -0.13, i % 2 == 0)
			_part(H + Vector3(-3.5 * sg, 0, 1), burst("leaf", Color("86b04a"), 40, 9.0, -1.5, 32, 1.1, 0.42, Vector3(sg, 0.25, 0), Vector3(0.6, 2, 0.4))); await _wait(0.42)
		"metal":
			for i in (4 if e["ke"] else 3):
				Sfx.play("metal", -2 + i, 0.95 + i * 0.08); _fx(4, H + Vector3(0, 0.1, 1.0 + i * 0.05), Vector2(7.4, 7.4) * big, 0.36, Color("ffdf8e"), Color("b98a2e"), [0.6, -2.3, 1.7, 3.6][i], i % 2 == 1); _part(H + Vector3(randf_range(-1, 1), randf_range(-1, 1), 1.2), burst("spark", Color("ffe9a8"), 14, 8.0, -6.0, 180, 0.5, 0.3)); _flash(f, Color("fff4cf")); shake = 0.12; await _wait(0.13)
		"earth":
			Sfx.play("earth", 2); _fx(5, H + Vector3(0, -2.0, 1.2), Vector2(9, 2.6), 0.9, Color("e2b56a"), Color("2a1a10")); shake = 0.1
			for i in 9: _rock(H + Vector3(randf_range(-1.7, 1.7), 0, randf_range(0.4, 1.7)), i * 0.028, big)
			await _wait(0.3); _part(H + Vector3(0, -1.8, 1), burst("dot", Color("b98d55"), 50, 7.0 * big, -8.0, 60, 1.0, 0.5, Vector3.UP, Vector3(1.8, 0.2, 0.3)))
		_:
			Sfx.play("none", 3); _fx(0, H + Vector3(0, 0, 1.0), Vector2(8.5, 8.5) * big, 0.9, Color("55505c"), Color("0c0a10")); await _wait(0.14); _part(H + Vector3(0, 0, 1), burst("dot", Color("2a2630"), 40, 7.0, -10.0, 180, 0.9, 0.32))
	# 命中
	Sfx.play("hit", 2); shake = 0.34 * big; push = 2.2; _flash(f)
	var fc: MeshInstance3D = card[f]; var fr := fc.rotation; var t2 := create_tween(); t2.tween_property(fc, "position", H + Vector3(0.7 * sg, 0, -0.5), 0.07); t2.parallel().tween_property(fc, "rotation:z", -0.12 * sg, 0.07); t2.tween_property(fc, "position", H, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT); t2.parallel().tween_property(fc, "rotation", fr, 0.3)
	var th := create_tween(); th.tween_method(func(v: float) -> void: bg_mat.set_shader_parameter("heat", v), 1.0, 0.0, 0.6)
	fw.yaw = 0.0; fig[f].rotation.y += 0.9 * sg
	set_hp(f, e[f]); pop(H + Vector3(0, 0.9, 1), "-%d" % e["dmg"], Color("ffe9d2") if not e["ke"] else Color("ffce4a"), 150 if not e["ke"] else 190)
	if e["ke"]: await _wait(0.12); stamp(H + Vector3(1.5, 2.0, 1), "剋"); shake = 0.3
	await _wait(0.75)

func _rock(pos: Vector3, delay: float, big: float) -> void:
	var r := MeshInstance3D.new(); var s := SphereMesh.new(); s.radial_segments = 5; s.rings = 3; s.radius = 0.5; s.height = 1.0; r.mesh = s; var mt := StandardMaterial3D.new(); mt.albedo_color = Color("8d6c43").darkened(randf() * 0.35); mt.roughness = 1.0; mt.no_depth_test = false; mt.render_priority = 4; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; r.material_override = mt
	r.scale = Vector3(randf_range(0.7, 1.3), randf_range(1.2, 2.5), randf_range(0.7, 1.2)) * randf_range(0.65, 1.05) * big; r.rotation = Vector3(randf_range(-0.3, 0.3), randf() * 6, randf_range(-0.5, 0.5)); r.position = Vector3(pos.x, -4.4, pos.z); vp.add_child(r)
	var y := randf_range(-1.6, 1.3); var tw := create_tween(); tw.tween_interval(delay); tw.tween_property(r, "position:y", y, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_interval(0.35); tw.tween_property(r, "position:y", -6.0, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.parallel().tween_property(r, "rotation:z", r.rotation.z + 1.5, 0.4); tw.tween_callback(r.queue_free)

## 卡片消逝：依擊敗它的屬性，用不同方式化去
func vanish(s: String, el: String) -> void:
	_sp(s, "mode", MODE[el]); var H := home(s); var d := 1.7
	Sfx.play({"fire": "fire", "water": "water", "wood": "wood", "metal": "metal", "earth": "earth", "none": "none"}[el], -2)
	if plates.has(s): create_tween().tween_property(plates[s]["root"], "modulate:a", 0.0, 0.5)
	match el:
		"fire": _drip(H, "dot", Color("ff7a1e"), 60, Vector3.UP, 2.6, 2.2, 1.5, 0.2, Vector3(1.4, 1.9, 0.1)); _drip(H, "shard", Color("2a1a16"), 26, Vector3.UP, 2.0, 1.2, 1.7, 0.26, Vector3(1.4, 1.6, 0.1))
		"water": _drip(H + Vector3(0, -0.8, 0), "dot", Color("3b6f98"), 70, Vector3.DOWN, 1.6, -9.0, 1.1, 0.24, Vector3(1.4, 1.3, 0.1))
		"wood": _drip(H, "leaf", Color("86a043"), 64, Vector3(1, 0.5, 0), 4.6, -1.0, 1.7, 0.36, Vector3(1.4, 1.9, 0.1))
		"metal": _part(H, burst("shard", Color("ffe6a0"), 36, 7.0, -7.0, 180, 0.9, 0.34)); shake = 0.2
		"earth": _drip(H + Vector3(0, 0.4, 0), "dot", Color("b48a50"), 100, Vector3.DOWN, 1.4, -8.0, 1.2, 0.15, Vector3(1.4, 1.8, 0.1))
		_: _drip(H, "dot", Color("1a171e"), 46, Vector3.UP, 1.6, 0.6, 1.5, 0.28, Vector3(1.2, 1.7, 0.1))
	fig[s].put("ecol", Db.EC[el]); fig[s].tween_p(0.0, 1.0, d * 0.62)
	var tw := create_tween(); tw.tween_method(func(v: float) -> void: _sp(s, "p", v), 0.0, 1.0, d); await tw.finished
	card[s].visible = false; await _wait(0.15)
func _drip(pos: Vector3, tx: String, col: Color, n: int, dir: Vector3, spd: float, grav: float, life: float, size: float, box: Vector3) -> void:
	var p := burst(tx, col, n, spd, grav, 30, life, size, dir, box); p.explosiveness = 0.15; _part(pos + Vector3(0, 0, 0.3), p)
func verdict(txt: String, col: Color) -> void:
	pop(Vector3(0, 1.0, 1), txt, col, 150, Cards.brush); await _wait(0.95)
