class_name Board3D
extends Node3D
## 2.5D 棋盤：畫卷、地格、立牌、棋子與鏡頭
signal tile_tapped(id: int)
const SX := 2.3
const SZ := 2.6
var m: Match
var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment
var tiles := {}
var tokens: Array = []
var tgt := Vector3.ZERO
var dist := 34.0
var pitch := 58.0
var c_t := Vector3.ZERO
var c_d := 34.0
var c_p := 58.0
var follow: Node3D
var speed := 4.0
var shake := 0.0
var fine := true
var lean := 0.0             # 鏡頭跟著走動方向微微轉角
var c_y := 0.0
var user_free := false
var overview := false:        # 全圖時整格染上主人的顏色，一眼看出地盤
	set(v): overview = v; for k in tiles: tiles[k]["mat"].set_shader_parameter("view", 1.0 if v else 0.0)
var me := 0                  # 這台裝置的玩家是幾號
var ctr := Vector2(4, 2)     # 棋盤中心（格）
var scroll_mat: ShaderMaterial
var rolls: Array = []
var _press := Vector2.ZERO
var _pt := 0
var _down := false
var _touch := {}
var _pinch := 0.0

func _ready() -> void:
	cam = Camera3D.new(); cam.fov = 32; cam.far = 140; add_child(cam)
	sun = DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-56, -32, 0); sun.light_color = Color("fff1da"); sun.light_energy = 0.5; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 60; sun.shadow_opacity = 0.55; add_child(sun)
	var we := WorldEnvironment.new(); var e := Environment.new(); env = e; e.background_mode = Environment.BG_COLOR; e.background_color = Color("1b1a22"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("cdd3e0"); e.ambient_light_energy = 0.4; we.environment = e; add_child(we)
	var desk := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(120, 90); desk.mesh = pm; desk.position.y = -0.6
	var dm := StandardMaterial3D.new(); dm.albedo_texture = load("res://art/ui/desk.jpg"); dm.uv1_scale = Vector3(5, 4, 1); dm.roughness = 0.9; desk.material_override = dm; add_child(desk)
	var g := MeshInstance3D.new(); var gp := PlaneMesh.new(); gp.size = Vector2(27, 18); g.mesh = gp; g.position = Vector3(0, 0, -0.9)
	scroll_mat = ShaderMaterial.new(); scroll_mat.shader = load("res://shaders/scroll.gdshader"); scroll_mat.set_shader_parameter("tex", load("res://art/ui/ground_1.jpg")); g.material_override = scroll_mat; add_child(g)
	for s in [-1, 1]:
		var r := Node3D.new(); var cy := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.42; cm.bottom_radius = 0.42; cm.height = 18.2; cy.mesh = cm; cy.rotation_degrees.x = 90
		var mt := StandardMaterial3D.new(); mt.albedo_color = Color("d9cba8"); mt.roughness = 1; cy.material_override = mt; r.add_child(cy)
		for q in [-1, 1]:
			var cp := MeshInstance3D.new(); var c2 := CylinderMesh.new(); c2.top_radius = 0.3; c2.bottom_radius = 0.36; c2.height = 1.0; cp.mesh = c2; cp.rotation_degrees.x = 90 * q; cp.position.z = 9.5 * q
			var m2 := StandardMaterial3D.new(); m2.albedo_color = Color("6a2a20"); m2.roughness = 0.5; cp.material_override = m2; r.add_child(cp)
		r.position = Vector3(s * 13.2, 0.35, -0.9); add_child(r); rolls.append(r)
	_props()

func _box(sz: Vector3, col: Color, pos: Vector3, par: Node3D, rough := 0.7) -> MeshInstance3D:
	var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz; b.mesh = bm; b.position = pos
	var mt := StandardMaterial3D.new(); mt.albedo_color = col; mt.roughness = rough; b.material_override = mt; par.add_child(b); return b

func _props() -> void:          # 桌上的硯台、墨條與毛筆
	_box(Vector3(4.6, 0.7, 3.2), Color("26262e"), Vector3(-17.5, -0.25, 7.5), self, 0.4); _box(Vector3(2.6, 0.1, 2.2), Color("08080c"), Vector3(-18.2, 0.12, 7.5), self, 0.05); _box(Vector3(0.9, 0.7, 2.6), Color("1a1518"), Vector3(-15.9, 0.45, 7.4), self, 0.3)
	var b := Node3D.new(); b.position = Vector3(17.5, -0.2, 3); b.rotation_degrees = Vector3(0, 14, 0); add_child(b)
	var h := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.2; c.bottom_radius = 0.24; c.height = 9; h.mesh = c; h.rotation_degrees.x = 90; var mt := StandardMaterial3D.new(); mt.albedo_color = Color("a8824a"); h.material_override = mt; b.add_child(h)
	var t := MeshInstance3D.new(); var c3 := CylinderMesh.new(); c3.top_radius = 0.34; c3.bottom_radius = 0.02; c3.height = 1.9; t.mesh = c3; t.rotation_degrees.x = -90; t.position.z = 5.4; var m3 := StandardMaterial3D.new(); m3.albedo_color = Color("17151b"); t.material_override = m3; b.add_child(t)

## 立體書：展卷後山屏、樹、牌坊依序立起來
var pops: Array = []
var trees: Array = []
## 把一組小零件烤成一個模型（頂點色），一座建築只要畫一次
func _bake(node: Node3D) -> void:
	var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray()
	for m_ in node.find_children("*", "MeshInstance3D", true, false):
		var a: Array = m_.mesh.surface_get_arrays(0); var tr := Transform3D(); var q: Node = m_
		while q != node: tr = q.transform * tr; q = q.get_parent()
		var nb := tr.basis.inverse().transposed(); var col: Color = m_.material_override.albedo_color; var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in idx: V.append(tr * a[Mesh.ARRAY_VERTEX][i]); N.append((nb * a[Mesh.ARRAY_NORMAL][i]).normalized()); C.append(col)
		m_.queue_free()
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = V; arr[Mesh.ARRAY_NORMAL] = N; arr[Mesh.ARRAY_COLOR] = C
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); var mi := MeshInstance3D.new(); mi.mesh = am
	var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.vertex_color_is_srgb = true; mt.roughness = 0.75; mi.material_override = mt; node.add_child(mi)
## 省電時樹與地格不投影
func set_fine(on: bool) -> void:
	var md := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for t in trees: t.cast_shadow = md
	for k in tiles: tiles[k]["slab"].cast_shadow = md
## 各章色調：山色、樹種（圖名、數量、染色）、天光、光源色
const THEME := {
	"spring": {"mt": Color(1, 1, 1), "trees": [["tree_peach", 9, Color.WHITE], ["tree_pine", 6, Color.WHITE]], "sky": Color("1b1a22"), "sun": Color("fff1da"), "amb": Color("cdd3e0")},
	"kiln": {"mt": Color(1.0, 0.66, 0.50), "trees": [["tree_dead", 6, Color(0.9, 0.7, 0.6)], ["kiln", 5, Color(0.86, 0.72, 0.66)], ["tree_maple", 4, Color.WHITE]], "sky": Color("2a1512"), "sun": Color("ffd2a6"), "amb": Color("e0b8a8")},
	"wall": {"mt": Color(1.0, 0.88, 0.62), "trees": [["tree_pine", 8, Color(1.0, 0.95, 0.7)], ["tree_dead", 5, Color.WHITE]], "sky": Color("221c12"), "sun": Color("fff0c8"), "amb": Color("ddd2b8")},
	"bell": {"mt": Color(1.0, 0.80, 0.55), "trees": [["tree_maple", 8, Color(1.0, 0.9, 0.55)], ["lantern", 7, Color.WHITE]], "sky": Color("241a12"), "sun": Color("ffdda0"), "amb": Color("d8c4a8")},
	"river": {"mt": Color(0.86, 0.95, 1.08), "trees": [["tree_pine", 8, Color(0.85, 0.98, 1.1)], ["reed", 9, Color.WHITE]], "sky": Color("10202e"), "sun": Color("e6f1ff"), "amb": Color("bcd2ea")},
	"stage": {"mt": Color(0.74, 0.66, 0.98), "trees": [["lantern", 12, Color.WHITE], ["tree_peach", 5, Color(0.85, 0.75, 1.1)]], "sky": Color("1a1228"), "sun": Color("ffe2ec"), "amb": Color("cbb8e4")},
	"ink": {"mt": Color(0.62, 0.62, 0.68), "trees": [["tree_dead", 8, Color(0.7, 0.7, 0.78)], ["tree_pine", 6, Color(0.6, 0.62, 0.7)]], "sky": Color("121216"), "sun": Color("eeeeff"), "amb": Color("bfc0d0")},
	"blank": {"mt": Color(1.35, 1.32, 1.28), "trees": [["tree_line", 12, Color.WHITE]], "sky": Color("3a3836"), "sun": Color("ffffff"), "amb": Color("eeeae4")}}
func _scenery() -> void:
	for q in pops: q.queue_free()
	pops.clear(); trees.clear()
	var th: Dictionary = THEME[m.chapter["theme"]]
	env.background_color = th["sky"]; env.ambient_light_color = th["amb"]; sun.light_color = th["sun"]
	scroll_mat.set_shader_parameter("tex", load("res://art/ui/ground_%d.jpg" % m.chapter["id"]))
	# 畫卷太亮會被燈光洗白，依縮圖的平均亮度自動壓暗
	var av: Image = (load("res://art/ui/thumb_%d.jpg" % m.chapter["id"]) as Texture2D).get_image(); av.decompress(); av.resize(1, 1, Image.INTERPOLATE_LANCZOS); scroll_mat.set_shader_parameter("gain", clampf(0.70 / maxf(av.get_pixel(0, 0).get_luminance(), 0.01), 0.70, 1.0))
	for q in [["mt1", -11.6, 34.0, 8.2, 0.0], ["mt2", -10.2, 31.0, 6.6, 2.0], ["mt3", -8.9, 28.0, 4.9, -1.5]]:
		var pv := Node3D.new(); pv.position = Vector3(q[4], -0.1, q[1]); add_child(pv)
		var g := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(q[2], q[3]); qm.center_offset = Vector3(0, q[3] * 0.5, 0); g.mesh = qm
		var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.albedo_texture = load("res://art/scene/%s.png" % q[0]); mt.albedo_color = th["mt"]; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.render_priority = -5 + pops.size(); g.material_override = mt; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; pv.add_child(g); pops.append(pv)
	# 樹與擺設：避開格子，也不站在格子正前方擋住視線
	var r := RandomNumberGenerator.new(); r.seed = 40 + m.chapter["id"]; var put_at := []
	for q in th["trees"]:
		for k in q[1]:
			for tries in 60:
				var pos := Vector3(r.randf_range(-12.2, 12.2), 0, r.randf_range(-6.6, 8.2)); var ok := not (pos.x > 9.0 and pos.z < -1.6)
				for t in m.tiles:
					var d := pos - tpos(t["id"])
					if absf(d.x) < 1.75 and d.z > -1.7 and d.z < 2.5: ok = false; break
				for o in put_at: if ok and pos.distance_to(o) < 1.7: ok = false
				if not ok: continue
				put_at.append(pos)
				var f := Figure.new(snappedf(r.randf_range(1.8, 2.7), 0.3), 0.115, 0, 16); f.back.queue_free(); f.back = null; f.mats.resize(1); f.idle = 0.05; f.position = pos; f.put("tint", q[2]); f.put("tex", load("res://art/scene/%s.png" % q[0])); f.put("relief", load("res://art/relief/%s.png" % q[0])); add_child(f); trees.append(f.front); pops.append(f); break
	_links()

## 渡船航線、單向箭頭
func _links() -> void:
	var b := Node3D.new(); add_child(b); pops.append(b); var any := false
	for t in m.tiles:
		for a in t["adj"]:
			var p := tpos(t["id"]); var q := tpos(a); var d := q - p; var one: bool = not t["id"] in m.tiles[a]["adj"]
			if one: any = true; _arrow(b, (p + q) * 0.5 + Vector3(0, 0.5, 0))
			elif a > t["id"] and d.length() > 3.0:
				any = true; var n := int(d.length() / 0.75)
				for i in range(2, n - 1): _box(Vector3(0.24, 0.07, 0.24), Color("b98a4e"), p.lerp(q, float(i) / n) + Vector3(0, 0.06, 0), b)
				var c := p.lerp(q, 0.5); _box(Vector3(0.95, 0.2, 0.42), Color("6b4128"), c + Vector3(0, 0.16, 0), b); _box(Vector3(0.36, 0.34, 0.36), Color("d8c8a0"), c + Vector3(0.05, 0.4, 0), b)
	if any: _bake(b)
func _arrow(par: Node3D, pos: Vector3) -> void:
	var a := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = Vector3(0.62, 0.5, 0.12); a.mesh = pm; a.rotation = Vector3(-PI / 2, -PI / 2, 0); a.position = pos; var mt := StandardMaterial3D.new(); mt.albedo_color = Color("c23b2a"); a.material_override = mt; par.add_child(a)
## 窯口、城牆、戲台的小擺設，放在格子後緣
func _mark_props(t: Dictionary, root: Node3D) -> Node3D:
	if not (t["x2"] or t["wall"] or t["stage"]): return null
	var b := Node3D.new(); b.position = Vector3(0, 0.34, -0.96); root.add_child(b)
	if t["x2"]:
		for sx in [-0.55, 0.55]: _roof(b, Vector3(sx, 0.32, 0), Vector3(0.62, 0.66, 0.5), Color("a24a2c")); _box(Vector3(0.24, 0.24, 0.06), Color("ffb040"), Vector3(sx, 0.14, 0.24), b)
	elif t["wall"]:
		_box(Vector3(2.1, 0.62, 0.26), Color("b59a68"), Vector3(0, 0.31, 0), b)
		for k in 5: _box(Vector3(0.24, 0.2, 0.28), Color("a68a58"), Vector3(-0.88 + k * 0.44, 0.72, 0), b)
	else:
		for sx in [-0.95, 0.95]: _box(Vector3(0.1, 1.0, 0.1), Color("8c2f4a"), Vector3(sx, 0.5, 0), b)
		_box(Vector3(2.0, 0.24, 0.08), Color("9a4a86"), Vector3(0, 0.9, 0), b); _box(Vector3(2.0, 0.06, 0.1), Color("e6c060"), Vector3(0, 0.76, 0), b)
	_bake(b); return b

func _roof(par: Node3D, pos: Vector3, sz: Vector3, col: Color) -> void:      # 四角攢尖頂
	var r := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.03; c.bottom_radius = 0.72; c.height = 1.0; c.radial_segments = 4; c.rings = 1; r.mesh = c; r.rotation.y = PI / 4; var pv := Node3D.new(); pv.position = pos; pv.scale = sz; pv.add_child(r)
	var mt := StandardMaterial3D.new(); mt.albedo_color = col; mt.roughness = 0.8; r.material_override = mt; par.add_child(pv)
func _building(t: Dictionary, root: Node3D, y: float) -> void:
	var kind: String = t["kind"]
	var red := Color("a23a2a"); var tile := Color("33525a"); var gold := Color("d9b45e"); var b := Node3D.new(); b.position = Vector3(0, y, -0.66); b.scale = Vector3.ONE * (0.84 if kind == "gate" else 0.70); root.add_child(b)
	if kind == "gate" and m.rule.has("bell") and m.gates.size() > 2:      # 鐘樓
		for sx in [-0.5, 0.5]:
			for sz in [-0.3, 0.3]: _box(Vector3(0.13, 1.5, 0.13), red, Vector3(sx, 0.75, sz), b)
		_box(Vector3(1.3, 0.1, 0.9), Color("cfc4ae"), Vector3(0, 0.05, 0), b); var be := MeshInstance3D.new(); var cb := CylinderMesh.new(); cb.top_radius = 0.16; cb.bottom_radius = 0.3; cb.height = 0.52; be.mesh = cb; var mb := StandardMaterial3D.new(); mb.albedo_color = Color("c8a24a"); be.material_override = mb; be.position = Vector3(0, 1.0, 0); b.add_child(be); _roof(b, Vector3(0, 1.74, 0), Vector3(1.45, 0.56, 1.15), tile)
	elif kind == "ferry":         # 渡口小碼頭與船
		for sx in [-0.7, 0.0, 0.7]: _box(Vector3(0.1, 0.5, 0.1), Color("6b4a30"), Vector3(sx, 0.25, 0.3), b)
		_box(Vector3(1.7, 0.08, 0.5), Color("a57c4e"), Vector3(0, 0.46, 0.2), b); _box(Vector3(1.3, 0.26, 0.5), Color("6b4128"), Vector3(0, 0.2, -0.3), b); _roof(b, Vector3(0, 0.75, -0.3), Vector3(0.8, 0.4, 0.5), Color("d8c8a0"))
	elif kind == "gate":            # 牌坊
		for sx in [-0.86, 0.86]: _box(Vector3(0.17, 1.75, 0.17), red, Vector3(sx, 0.87, 0), b); _box(Vector3(0.3, 0.16, 0.3), Color("cfc4ae"), Vector3(sx, 0.08, 0), b)
		_box(Vector3(2.15, 0.17, 0.2), red, Vector3(0, 1.58, 0), b); _box(Vector3(1.75, 0.12, 0.14), red, Vector3(0, 1.22, 0), b)
		var pr := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = Vector3(0.62, 0.36, 2.5); pr.mesh = pm; pr.rotation.y = PI / 2; pr.position = Vector3(0, 1.86, 0); var mt := StandardMaterial3D.new(); mt.albedo_color = tile; pr.material_override = mt; b.add_child(pr); _box(Vector3(2.56, 0.05, 0.08), gold, Vector3(0, 2.05, 0), b)
		_box(Vector3(0.62, 0.34, 0.07), Color("20303a"), Vector3(0, 1.4, 0.12), b)
		var l := Label3D.new(); l.text = Match.gate_name(t) + "印"; l.font = Cards.brush; l.font_size = 60; l.pixel_size = 0.0042; l.modulate = Color("f2d98f"); l.position = Vector3(0, 1.4, 0.17); b.add_child(l)
	else:
		var k := 1.0 if kind == "castle" else 0.8
		_box(Vector3(1.7, 0.14, 1.1) * k, Color("cfc4ae"), Vector3(0, 0.07, 0), b)
		for sx in [-0.62, 0.62]:
			for sz in [-0.36, 0.36]: _box(Vector3(0.13, 1.05, 0.13) * k, red, Vector3(sx * k, 0.62 * k, sz * k), b)
		if kind == "shrine": _box(Vector3(0.8, 0.7, 0.4), Color("6d3a52"), Vector3(0, 0.45, -0.1), b); _box(Vector3(0.36, 0.44, 0.04), gold, Vector3(0, 0.38, 0.12), b)
		_roof(b, Vector3(0, 1.38 * k, 0), Vector3(1.75, 0.46, 1.25) * k, tile)
		if kind == "castle": _box(Vector3(0.86, 0.34, 0.6), red, Vector3(0, 1.62, 0), b); _roof(b, Vector3(0, 1.98, 0), Vector3(1.2, 0.46, 0.9), tile)
		var tip := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.08; sm.height = 0.18; tip.mesh = sm; var mg := StandardMaterial3D.new(); mg.albedo_color = gold; mg.metallic = 0.3; mg.roughness = 0.3; tip.material_override = mg; tip.position = Vector3(0, (2.24 if kind == "castle" else 1.64 * k), 0); b.add_child(tip)
	_bake(b)

func tpos(id: int) -> Vector3:
	return Vector3((m.tiles[id]["gx"] - ctr.x) * SX, 0, (m.tiles[id]["gz"] - ctr.y) * SZ)
func top_h(t: Dictionary) -> float:
	return 0.34 + 0.17 * int(t["lv"]) if t["kind"] == "land" else 0.42

func build(match_: Match) -> void:
	m = match_; ctr = Vector2((m.chapter["map"][0].length() - 1) / 2.0, (m.chapter["map"].size() - 1) / 2.0); _scenery()
	for k in tiles: tiles[k]["root"].queue_free()
	tiles.clear()
	for t in tokens: t.queue_free()
	tokens.clear()
	for t in m.tiles:
		var root := Node3D.new(); root.position = tpos(t["id"]); add_child(root)
		var slab := _box(Vector3(2.08, 1, 2.08), Color("4b4248"), Vector3.ZERO, root)
		var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/slab.gdshader"); slab.material_override = sm
		var topm := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(2.08, 2.08); topm.mesh = pm
		var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/tile_top.gdshader"); topm.material_override = mat; topm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(topm)
		var st := Figure.new(2.55); st.position = Vector3(-0.22, 0, -0.42); st.visible = false; root.add_child(st)
		var lb := Label3D.new(); lb.font = Cards.body; lb.font_size = 72; lb.outline_size = 26; lb.pixel_size = 0.0088; lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lb.no_depth_test = true; lb.render_priority = 3; lb.outline_render_priority = 2; lb.modulate = Color("fff3d2"); lb.outline_modulate = Color("1c171c"); root.add_child(lb)
		if t["kind"] != "land": _building(t, root, 0.42)
		var mk = _mark_props(t, root)
		var fl: MeshInstance3D = null
		if t["kind"] == "land":        # 主人的旗子：顏色加上名字裡的一個字
			fl = MeshInstance3D.new(); var fq := QuadMesh.new(); fq.size = Vector2(0.86, 1.5); fl.mesh = fq; var fm := StandardMaterial3D.new(); fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; fm.billboard_keep_scale = true; fl.material_override = fm; fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; fl.visible = false; root.add_child(fl)
		tiles[t["id"]] = {"fl": fl, "own": -1, "mk": mk, "root": root, "slab": slab, "top": topm, "mat": mat, "st": st, "lb": lb, "cid": ""}
		refresh(t, false)
	for i in m.players.size():
		var tk := Node3D.new(); add_child(tk)
		var st := Figure.new(Db.TALL.get(m.players[i]["char"], 2.1)); st.who = m.players[i]["char"]; st.view = st.who; st.set_art("characters", st.who); tk.add_child(st); tk.set_meta("st", st)
		var ring := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.42; tm.outer_radius = 0.58; tm.rings = 28; tm.ring_segments = 8; ring.mesh = tm; ring.scale.y = 0.5; ring.position.y = 0.05
		var rm := StandardMaterial3D.new(); rm.albedo_color = Db.PC[i]; rm.emission_enabled = true; rm.emission = Db.PC[i]; rm.emission_energy_multiplier = 0.45; ring.material_override = rm; tk.add_child(ring)
		tokens.append(tk)
	place_tokens(); set_fine(fine)

func refresh(t: Dictionary, anim := true) -> void:
	var n: Dictionary = tiles[t["id"]]
	var h := top_h(t)
	var apply := func(hh: float) -> void:
		n["slab"].scale.y = hh; n["slab"].position.y = hh * 0.5; n["top"].position.y = hh + 0.004; n["st"].position.y = hh; if n["mk"]: n["mk"].position.y = hh
		n["lb"].position = Vector3(0.12, hh + 0.1, 1.0); if n["fl"]: n["fl"].position = Vector3(-0.86, hh + 0.72, 0.62)
		n["h"] = hh
	if anim and absf(n.get("h", h) - h) > 0.01:
		var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_method(apply, n["h"], h, 0.55)
	else: apply.call(h)
	n["mat"].set_shader_parameter("tex", Db.tex("res://art/ui/tile_%s.jpg" % (t["elem"] if t["kind"] == "land" else ("bell" if t["kind"] == "gate" and m.gates.size() > 2 else t["kind"]))))
	n["mat"].set_shader_parameter("owner", Color(Db.PC[t["owner"]], 1.0) if t["owner"] >= 0 else Color(0, 0, 0, 0))
	n["slab"].material_override.set_shader_parameter("col", Color("4b4248") if t["owner"] < 0 else Db.PC[t["owner"]].darkened(0.22)); n["slab"].material_override.set_shader_parameter("lv", float(t["lv"]) if t["kind"] == "land" else 0.0)
	if t["cid"] != n["cid"]:
		n["cid"] = t["cid"]
		if t["cid"] != "":
			n["st"].set_art("creatures", t["cid"]); n["st"].put("p", 0.0); n["st"].visible = true
		else: n["st"].visible = false
	# 過路費：自己的地寫「+」，對手的地寫「-」，外框用主人的顏色
	var o: int = t["owner"]
	n["lb"].text = "" if o < 0 else (("+%d" if o == me else ("-%d" if m.foe(me, o) else "友 %d")) % m.toll(t))
	if o >= 0: n["lb"].outline_modulate = Db.PC[o].darkened(0.45)
	if n["fl"]:
		if o != n["own"]:
			n["fl"].visible = o >= 0
			if o >= 0:
				n["fl"].material_override.albedo_texture = Cards.flag(o, Db.mark(m.players[o]["char"]), o == me)
				if anim: n["fl"].scale = Vector3(1, 0.05, 1); create_tween().tween_property(n["fl"], "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var s := -1.0 if o == me else 1.0            # 自己的神獸面向右，對手的面向左
		n["st"].front.scale.x = s; n["st"].back.scale.x = s
	n["own"] = o

func refresh_all() -> void:
	for t in m.tiles: refresh(t, false)

func token_pos(i: int, id: int) -> Vector3:
	var here := []; for q in m.players: if q["pos"] == id or q["i"] == i: here.append(q["i"])
	var full: bool = m.tiles[id]["cid"] != ""          # 格上有神獸時，棋子站到右前方
	var n := here.size(); var k := here.find(i); var x := 0.62 if full else 0.0
	if n > 1: x = lerpf(-0.5 if not full else 0.15, 0.5 if not full else 0.9, k / float(n - 1))
	return tpos(id) + Vector3(x, top_h(m.tiles[id]), 0.62 - (0.3 if n > 2 and k % 2 else 0.0))
func place_tokens() -> void:
	for i in tokens.size(): tokens[i].position = token_pos(i, m.players[i]["pos"]); (tokens[i].get_meta("st") as Figure).face("front")

func slide_tokens() -> void:
	for i in tokens.size(): create_tween().tween_property(tokens[i], "position", token_pos(i, m.players[i]["pos"]), 0.25)

## 搭船：貼著水面滑到另一座渡口
func sail(i: int, to: int) -> void:
	var tk: Node3D = tokens[i]; var a := tk.position; var b := tpos(to); b.y = a.y; var fg: Figure = tk.get_meta("st")
	fg.face("side", b.x > a.x)
	var bt := Node3D.new(); tk.add_child(bt); _box(Vector3(1.5, 0.2, 0.6), Color("6b4128"), Vector3(0, 0.05, 0), bt)
	var tw := create_tween(); tw.tween_property(tk, "position", b, clampf(a.distance_to(b) * 0.13, 0.8, 1.6)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); await tw.finished
	bt.queue_free(); place_tokens()
func hop(i: int, id: int) -> void:
	var tk: Node3D = tokens[i]; var a := tk.position; var b := token_pos(i, id)
	var fg: Figure = tk.get_meta("st")
	if absf(b.x - a.x) > absf(b.z - a.z) * 0.8: fg.face("side", b.x > a.x); lean = signf(b.x - a.x)
	else: fg.face("back" if b.z < a.z - 0.3 else "front"); lean *= 0.4
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		tk.position = a.lerp(b, t) + Vector3(0, sin(t * PI) * 0.95, 0)
		fg.rotation.z = sin(t * TAU) * -0.10 * signf(b.x - a.x); fg.scale = Vector3(1.0 - 0.06 * sin(t * PI), 1.0 + 0.08 * sin(t * PI), 1.0)
	, 0.0, 1.0, 0.3)
	await tw.finished
	for o in tokens.size():
		if o == i: continue
		var oh := token_pos(o, m.players[o]["pos"])
		if tokens[o].position.distance_to(oh) > 0.05: create_tween().tween_property(tokens[o], "position", oh, 0.2)

func highlight(ids: Array, dim := true) -> void:
	for k in tiles:
		tiles[k]["mat"].set_shader_parameter("pulse", 1.0 if k in ids else 0.0)
		tiles[k]["mat"].set_shader_parameter("dim", 1.0 if (dim and not ids.is_empty() and not k in ids) else 0.0)

## 召喚：墨滴落下、濺開、神獸由墨中顯形
func summon_fx(t: Dictionary) -> void:
	var n: Dictionary = tiles[t["id"]]; var col: Color = Db.EC[Db.cards[t["cid"]]["elem"]]
	refresh(t); n["st"].put("p", 1.0); n["st"].put("ecol", col)
	var drop := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.24; sm.height = 0.62; drop.mesh = sm; var dm := StandardMaterial3D.new(); dm.albedo_color = col.darkened(0.72); dm.roughness = 0.1; drop.material_override = dm; n["root"].add_child(drop)
	drop.position = Vector3(-0.2, 6.5, -0.3)
	var tw := create_tween(); tw.tween_property(drop, "position:y", top_h(t), 0.36).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); await tw.finished
	drop.queue_free(); Sfx.play("ink"); splash(t["id"], col); shake = 0.12
	var t2 := create_tween(); t2.tween_method(func(v: float) -> void: n["st"].put("p", v), 1.0, 0.0, 0.75); await t2.finished

func splash(id: int, col: Color, sz := 4.2) -> void:
	var q := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(sz, sz); q.mesh = pm; q.position = tpos(id) + Vector3(0, top_h(m.tiles[id]) + 0.03, 0)
	var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/fx.gdshader"); mt.render_priority = 2; mt.set_shader_parameter("noise", load("res://art/fx/noise.png")); mt.set_shader_parameter("kind", 0); mt.set_shader_parameter("c1", col); mt.set_shader_parameter("c2", col.darkened(0.7)); q.material_override = mt; add_child(q)
	var tw := create_tween(); tw.tween_method(func(v: float) -> void: mt.set_shader_parameter("t", v), 0.0, 1.0, 0.9); tw.tween_callback(q.queue_free)
	var p := Battle3D.burst("dot", col.darkened(0.45), 16, 3.6, -9.0, 60, 0.7, 0.2); p.position = q.position; add_child(p)

func vanish_fx(id: int, col: Color) -> void:
	var n: Dictionary = tiles[id]; n["st"].put("ecol", col)
	splash(id, col); Sfx.play("fire", -4)
	var t2 := create_tween(); t2.tween_method(func(v: float) -> void: n["st"].put("p", v), 0.0, 1.0, 0.8); await t2.finished

func float_text(pos: Vector3, txt: String, col: Color, size := 110) -> void:
	var l := Label3D.new(); l.text = txt; l.font = Cards.body; l.font_size = size; l.outline_size = 36; l.pixel_size = 0.0088; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.render_priority = 6; l.outline_render_priority = 5; l.modulate = col; l.outline_modulate = Color("1c171c"); l.position = pos; add_child(l)
	var tw := create_tween(); tw.tween_property(l, "position:y", pos.y + 1.5, 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); tw.parallel().tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.75); tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.4).set_delay(0.75); tw.tween_callback(l.queue_free)

## 墨力流動：墨珠沿拋物線飛向對方
func coins(a: Vector3, b: Vector3, n: int, col: Color) -> void:
	for i in n:
		var s := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.16; sm.height = 0.32; sm.radial_segments = 10; sm.rings = 6; s.mesh = sm; var mt := StandardMaterial3D.new(); mt.albedo_color = col; mt.roughness = 0.15; mt.emission_enabled = true; mt.emission = col; mt.emission_energy_multiplier = 0.4; s.material_override = mt; add_child(s); s.position = a
		var off := Vector3(randf_range(-1, 1), 0, randf_range(-0.6, 0.6))
		var tw := create_tween(); tw.tween_interval(i * 0.05); tw.tween_method(func(t: float) -> void: s.position = a.lerp(b, t) + off * sin(t * PI) + Vector3(0, 1.0 + sin(t * PI) * 2.6, 0), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE); tw.tween_callback(s.queue_free)

# ---------- 鏡頭 ----------
func look(pos: Vector3, d := 15.5, p := 48.0, spd := 4.0) -> void:
	follow = null; tgt = pos; dist = d; pitch = p - 8.0 if p < 60.0 else p; speed = spd; user_free = false; overview = false
func track(i: int, d := 14.5) -> void:
	follow = tokens[i]; dist = d; pitch = 37.0; speed = 5.0; user_free = false; overview = false
func see_all() -> void:
	look(Vector3(0, 0, -0.5), 30.5, 57.0, 4.5); overview = true
func snap() -> void:
	c_t = tgt; c_d = dist; c_p = pitch

func intro() -> void:           # 開場：畫卷展開 → 掃過全景 → 落到畫心
	for r in rolls: r.position.x = signf(r.position.x) * 1.1
	scroll_mat.set_shader_parameter("reveal", 1.1)
	for k in tiles: tiles[k]["root"].scale = Vector3.ONE * 0.001
	for q in pops: q.visible = false; q.rotation.x = -1.5 if q is Figure or q.get_child_count() == 1 and pops.find(q) < 3 else 0.0
	for t in tokens: t.visible = false
	look(Vector3(0, 0, -1.5), 24.0, 68.0, 2.2); snap()
	dist = 33.0; pitch = 60.0
	Sfx.play("none", 2)
	var tw := create_tween(); tw.tween_method(func(v: float) -> void:
		scroll_mat.set_shader_parameter("reveal", v)
		for r in rolls: r.position.x = signf(r.position.x) * v
	, 1.1, 13.2, 1.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT); await tw.finished
	for i in m.tiles.size():
		var n: Node3D = tiles[i]["root"]; var t := create_tween(); t.tween_interval(i * 0.035); t.tween_property(n, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in pops.size():
		var q: Node3D = pops[i]; q.visible = true; var t := create_tween(); t.tween_interval(0.15 + i * 0.06); t.tween_property(q, "rotation:x", deg_to_rad(-9) if q is Figure else 0.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(1.0).timeout
	for g in m.gates.slice(0, 4):
		look(tpos(g), 13.0, 46.0, 2.6); await get_tree().create_timer(1.15 if m.gates.size() < 3 else 0.85).timeout
	look(tpos(0), 14.0, 47.0, 2.8); await get_tree().create_timer(0.9).timeout
	for t in tokens: t.visible = true
	splash(0, Color("2a2630"), 5.0); Sfx.play("ink")

func _process(dt: float) -> void:
	if m == null: return
	if follow and not user_free: tgt = Vector3(follow.position.x, 0, follow.position.z - 1.3)
	var k := 1.0 - exp(-dt * speed)
	c_t = c_t.lerp(tgt, k); c_d = lerpf(c_d, dist, k); c_p = lerpf(c_p, pitch, k)
	var a := deg_to_rad(c_p)
	shake = maxf(0.0, shake - dt * 0.6)
	lean *= exp(-dt * 0.5)
	c_y = lerpf(c_y, 0.0 if overview or user_free else lean * -0.15 + sin(Time.get_ticks_msec() * 0.00022) * 0.05, 1.0 - exp(-dt * 1.8))
	cam.position = c_t + Basis(Vector3.UP, c_y) * Vector3(0, sin(a), cos(a)) * c_d + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake
	cam.rotation = Vector3(-a, c_y, 0)

func pan_by(px: Vector2) -> void:
	var s := c_d * 0.00062
	if not user_free: tgt = c_t
	user_free = true; overview = false; speed = 14.0
	tgt += Vector3(-px.x * s, 0, -px.y * s * 1.25); tgt = tgt.clamp(Vector3(-12, 0, -8), Vector3(12, 0, 8))
func zoom_by(f: float) -> void:
	dist = clampf(dist * f, 9.0, 36.0); speed = 10.0

func _unhandled_input(e: InputEvent) -> void:
	if m == null: return
	if e is InputEventScreenTouch:
		if e.pressed: _touch[e.index] = e.position
		else: _touch.erase(e.index)
		_pinch = 0.0
	elif e is InputEventScreenDrag:
		_touch[e.index] = e.position
		if _touch.size() == 2:
			var v: Array = _touch.values(); var d: float = v[0].distance_to(v[1])
			if _pinch > 0: zoom_by(_pinch / maxf(d, 1.0))
			_pinch = d
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: zoom_by(0.92)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: zoom_by(1.08)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: _down = true; _press = e.position; _pt = Time.get_ticks_msec()
			else:
				if _down and e.position.distance_to(_press) < 22 and Time.get_ticks_msec() - _pt < 500: _tap(e.position)
				_down = false
	elif e is InputEventMouseMotion and _down and _touch.size() < 2 and e.position.distance_to(_press) > 22:
		pan_by(e.relative)

func _tap(p: Vector2) -> void:
	var o := cam.project_ray_origin(p); var d := cam.project_ray_normal(p)
	var best := -1; var bd := 1.35
	for id in tiles:
		var h: float = tiles[id].get("h", 0.4)
		for y in [h, h + 0.9]:                       # 點到立牌也算
			if y > h and m.tiles[id]["cid"] == "": continue
			var hit: Vector3 = o + d * ((y - o.y) / d.y)
			var c := tpos(id) + Vector3(0, 0, -0.42 if y > h else 0.0)
			var q := Vector2(hit.x - c.x, hit.z - c.z).length() + (0.3 if y > h else 0.0)
			if q < bd: bd = q; best = id
	if best >= 0: tile_tapped.emit(best)
func screen_of(id: int) -> Vector2:
	return cam.unproject_position(tpos(id) + Vector3(0, top_h(m.tiles[id]) + 0.2, 0))
