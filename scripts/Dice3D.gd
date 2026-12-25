class_name Dice3D
extends SubViewportContainer
## 真 3D 骰子：圓角立方體、拋物線彈跳、旋轉收斂到結果面
const NORM := {1: Vector3.UP, 6: Vector3.DOWN, 2: Vector3.RIGHT, 5: Vector3.LEFT, 3: Vector3.BACK, 4: Vector3.FORWARD}
var vp: SubViewport
var dice: Array = []
var shadows: Array = []
static var _mesh: ArrayMesh

func _init() -> void:
	stretch = true; mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp = SubViewport.new(); vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE; add_child(vp)
	var cam := Camera3D.new(); cam.fov = 38; cam.position = Vector3(0, 12.6, 12.4); cam.rotation_degrees = Vector3(-47, 0, 0); vp.add_child(cam)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-58, -38, 0); sun.light_energy = 1.15; vp.add_child(sun)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("cfc6d8"); e.ambient_light_energy = 0.55; we.environment = e; vp.add_child(we)
	visible = false

static func mesh() -> ArrayMesh:
	if _mesh: return _mesh
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 10; var h := 0.5; var r := 0.15
	for v in NORM:
		var nz: Vector3 = NORM[v]
		var ux := Vector3.RIGHT if absf(nz.x) < 0.5 else Vector3.BACK
		var uy := nz.cross(ux)
		var pt := func(i: int, j: int) -> void:
			var a := (float(i) / n - 0.5) * 2.0 * h; var b := (float(j) / n - 0.5) * 2.0 * h
			var p: Vector3 = nz * h + ux * a + uy * b
			var inner := p.clamp(Vector3.ONE * -(h - r), Vector3.ONE * (h - r))
			var nn := (p - inner).normalized()
			st.set_normal(nn)
			st.set_uv(Vector2((float((v - 1) % 3) + 0.01 + 0.98 * float(i) / n) / 3.0, (float((v - 1) / 3) + 0.01 + 0.98 * float(j) / n) / 2.0))
			st.add_vertex(inner + nn * r)
		for i in n:
			for j in n:
				pt.call(i, j); pt.call(i + 1, j + 1); pt.call(i + 1, j)
				pt.call(i, j); pt.call(i, j + 1); pt.call(i + 1, j + 1)
	var m := StandardMaterial3D.new(); m.albedo_texture = load("res://art/ui/dice.png"); m.roughness = 0.35; m.metallic_specular = 0.6; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m); _mesh = st.commit(); return _mesh

func roll(vals: Array) -> void:
	for d in dice: d.queue_free()
	for s in shadows: s.queue_free()
	dice.clear(); shadows.clear(); visible = true; modulate.a = 1.0
	(mesh().surface_get_material(0) as StandardMaterial3D).albedo_color = Save.dice_color()
	var tws := []
	for k in vals.size():
		var d := MeshInstance3D.new(); d.mesh = mesh(); d.scale = Vector3.ONE * 1.55; vp.add_child(d); dice.append(d)
		var s := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(3, 3); s.mesh = q
		var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.albedo_texture = load("res://art/fx/shadow.png"); s.material_override = sm; vp.add_child(s); shadows.append(s)
		var to := Vector3((k - (vals.size() - 1) * 0.5) * 2.5, 0, 0.3 * (k % 2))
		var from := to + Vector3(-11.0 + k * 1.2, 0, 2.6)
		var qf := Quaternion(NORM[vals[k]], Vector3.UP) if vals[k] != 6 else Quaternion(Vector3.RIGHT, PI)
		var fin := Basis(Vector3.UP, randf_range(-0.5, 0.5)) * Basis(qf)
		var ax := Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.3), -1).normalized(); var turns := randf_range(11, 15)
		var tw := create_tween()
		tw.tween_method(func(t: float) -> void:
			var e := 1.0 - pow(1.0 - t, 2.4)
			var bounce := absf(cos(pow(t, 0.72) * PI * 3.5)) * pow(1.0 - t, 1.5) * 4.2
			d.position = from.lerp(to, e) + Vector3(0, 0.78 + bounce, 0)
			d.basis = (Basis(ax, turns * (1.0 - e)) * fin).scaled(Vector3.ONE * 1.55)
			s.position = Vector3(d.position.x + bounce * 0.12, 0.01, d.position.z + 0.12); s.scale = Vector3.ONE * (1.0 + bounce * 0.16); sm.albedo_color.a = 0.75 / (1.0 + bounce * 0.55)
		, 0.0, 1.0, 1.25 + k * 0.12)
		tws.append(tw)
	await tws[-1].finished
	for d in dice:
		var tw := create_tween(); tw.tween_property(d, "scale", Vector3.ONE * 1.85, 0.09); tw.tween_property(d, "scale", Vector3.ONE * 1.55, 0.14)

func fade() -> void:
	var tw := create_tween(); tw.tween_property(self, "modulate:a", 0.0, 0.25); await tw.finished; visible = false
