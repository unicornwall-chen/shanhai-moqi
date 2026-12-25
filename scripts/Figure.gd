class_name Figure
extends Node3D
## 立體人物／神獸：正反兩片曲面組成有厚度的模型，會呼吸、會轉身
var h := 2.4
var front: MeshInstance3D
var back: MeshInstance3D
var mats: Array = []
var yaw := 0.0            # 目標朝向（弧度，正值朝右）
var idle := 0.17
var who := ""             # 角色代號；有側面、背面圖時會依行走方向切換
var view := "front"
var _ph := randf() * TAU
static var _meshes := {}

func _init(hh := 2.4, foot := 0.125, prio := 0, seg := 34) -> void:
	h = hh
	var key := "%.2f_%.3f_%d" % [hh, foot, seg]
	if not _meshes.has(key):
		var q := QuadMesh.new(); q.size = Vector2(h, h); q.subdivide_width = seg; q.subdivide_depth = seg; q.center_offset = Vector3(0, h * 0.5 - h * foot, 0); _meshes[key] = q
	for s in [1.0, -1.0]:
		var m := MeshInstance3D.new(); m.mesh = _meshes[key]
		var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/figure.gdshader"); mt.set_shader_parameter("noise", load("res://art/fx/noise.png")); mt.set_shader_parameter("side", s); mt.set_shader_parameter("size", h); mt.set_shader_parameter("depth", 1.0 if s > 0 else 0.3);      # 背面收薄，俯視時才不會從背上露出暗殼
		mt.render_priority = prio if s > 0 else prio - 1
		m.material_override = mt; m.extra_cull_margin = 1.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if s > 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m); mats.append(mt)
		if s > 0: front = m
		else: back = m
	rotation.x = deg_to_rad(-9)

func set_art(folder: String, id: String) -> void:
	put("tex", Db.tex("res://art/%s/%s.png" % [folder, id])); put("relief", Db.tex("res://art/relief/%s.png" % id))
## 換面向：front 正面、side 側面（圖朝左，往右走時鏡像）、back 背面。缺圖就用正面加轉身代替
func face(v: String, right := false) -> void:
	if who == "": return
	var has: bool = v != "front" and Db.tex("res://art/characters/%s_%s.png" % [who, v]) != null
	var id := who + ("_" + v if has else "")
	if view != id: view = id; set_art("characters", id)
	var mirror := has and v == "side" and right
	front.scale.x = -1.0 if mirror else 1.0; if back: back.scale.x = front.scale.x
	if has: yaw = 0.0
	else: yaw = (0.72 if right else -0.72) if v == "side" else (0.0 if v == "front" else 0.3)

func put(k: String, v) -> void:
	for m in mats: m.set_shader_parameter(k, v)
func tween_p(a: float, b: float, d: float) -> Tween:
	var tw := create_tween(); tw.tween_method(func(v: float) -> void: put("p", v), a, b, d); return tw
func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	var t := Time.get_ticks_msec() * 0.001
	rotation.y = lerp_angle(rotation.y, yaw + sin(t * 0.8 + _ph) * idle, 1.0 - exp(-dt * 9.0))
