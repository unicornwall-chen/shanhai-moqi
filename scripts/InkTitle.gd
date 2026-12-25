class_name InkTitle
extends Control
## 標題四個字：墨滴一顆一顆落下，暈開成字。開啟遊戲時演一次，點一下可以略過；之後回到標題直接顯示。
signal done
const FALL := 0.46      # 落下
const GAP := 0.74       # 每個字隔多久
const BLOOM := 1.25     # 暈開
static var shown := false
static var clock := -1.0      # 演到幾秒；螢幕轉向重排時接著演
var t := -1.0
var landed := false           # 最後一滴已經落下
var finished := false
var _q: Array = []      # 每個字：{c, label, blot, hit, spk}
var _swallow := 0.0

func _init(text: String, px: int, step: float) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE; var grain := load("res://art/ui/grain.png"); var rng := RandomNumberGenerator.new(); rng.seed = 5
	for i in text.length():
		var c := Vector2(step * (i + 0.5), 26.0 if i % 2 else 0.0)
		var b := ColorRect.new(); b.size = Vector2.ONE * px * 1.9; b.position = c - b.size * 0.5; b.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.material = _mat("ink_blot", grain, i); add_child(b)
		var l := Cards.label(text[i], px, Color.WHITE, Cards.brush); l.size = Vector2.ONE * px * 1.3; l.position = c - l.size * 0.5; l.pivot_offset = l.size * 0.5
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.material = _mat("ink_glyph", grain, i); l.material.set_shader_parameter("center", l.size * 0.5); l.material.set_shader_parameter("size", float(px)); add_child(l)
		var s: Array = []
		for j in 9: var a := rng.randf_range(-PI, PI); s.append([Vector2(cos(a), sin(a) * 0.75 - 0.35) * rng.randf_range(190, 520), pow(rng.randf(), 2.0) * 6.5 + 1.8, rng.randf_range(0.26, 0.5)])      # 濺起的小墨點：方向、大小、飛多久
		_q.append({"c": c, "label": l, "blot": b, "hit": false, "spk": s})
	t = clock
	if shown: t = 99.0; finished = true
	_step()
func _mat(n: String, grain: Texture2D, i: int) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % n); m.set_shader_parameter("grain", grain); m.set_shader_parameter("seed", 0.17 + i * 0.29); m.set_shader_parameter("k", 0.0); return m

func _process(dt: float) -> void:
	_swallow -= dt
	if finished and _swallow < 0.0 and t > 90.0: set_process(false); set_process_input(false); return
	if not finished:
		t += minf(dt / maxf(Engine.time_scale, 0.01), 0.05); clock = t; _step()
		if t > GAP * (_q.size() - 1) + FALL + BLOOM: _end()
func _step() -> void:
	for i in _q.size():
		var q: Dictionary = _q[i]; var s := t - i * GAP - FALL; var k := clampf(s / BLOOM, 0.0, 1.0)
		q["blot"].visible = s > 0.0 and k < 1.0; q["label"].visible = s > 0.0
		q["blot"].material.set_shader_parameter("k", k); q["label"].material.set_shader_parameter("k", smoothstep(0.02, 1.0, k))
		q["label"].scale = Vector2.ONE * (1.0 + 0.07 * exp(-maxf(s, 0.0) * 7.0))
		if s > 0.0 and not q["hit"]:
			q["hit"] = true
			if not finished and s < 0.2: Sfx.play("drop", 2.0, [0.84, 0.94, 1.06, 1.26][i % 4])
			if i == _q.size() - 1: landed = true; done.emit()      # 最後一滴落下，選單可以出來了
	queue_redraw()
func _end() -> void:
	finished = true; shown = true; t = 99.0; _step()
func _input(e: InputEvent) -> void:      # 還在演的時候點一下：直接顯示全部，這一下不會按到選單
	var press: bool = (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed) or (e is InputEventKey and e.pressed)
	if not press: return
	if not finished: _end(); _swallow = 0.3
	if _swallow > 0.0: get_viewport().set_input_as_handled()
func _draw() -> void:
	var ink := Color(0.075, 0.06, 0.08)
	for i in _q.size():
		var q: Dictionary = _q[i]; var c: Vector2 = q["c"]; var s := t - i * GAP; var top := -global_position.y / scale.y - 80.0
		if s > 0.0 and s < FALL:
			var u := s / FALL; var y := lerpf(top, c.y, u * u); _drop(Vector2(c.x, y), 19.0, 1.3 + 1.9 * u, ink)
			if u > 0.45: draw_circle(Vector2(c.x + 4, y - 120.0 - 60.0 * u), 6.0, ink); draw_circle(Vector2(c.x - 3, y - 165.0 - 90.0 * u), 3.5, ink)
		s -= FALL
		if s <= 0.0: continue
		for p in q["spk"]:
			var life: float = p[2]; var w := minf(s, life); var at: Vector2 = c + p[0] * w + Vector2(0, 620) * w * w; var fly := s < life
			if fly: draw_circle(at, p[1], Color(ink, 0.95))
			else: draw_circle(at, p[1] * 1.25, Color(ink, 0.10)); draw_circle(at + Vector2(p[1] * 0.2, 0), p[1] * 0.75, Color(ink, 0.34)); draw_circle(at + p[0].normalized() * p[1] * 1.7, p[1] * 0.3, Color(ink, 0.3))      # 落定後留下淡淡的墨點
func _drop(at: Vector2, r: float, long: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for j in 25: var a := PI * j / 24.0; pts.append(at + Vector2(cos(a) * r, sin(a) * r))
	for j in range(1, 12): var v := j / 12.0; pts.append(at + Vector2(-r * pow(1.0 - v, 1.7), -r * long * 1.7 * v))
	pts.append(at + Vector2(0, -r * long * 1.7))
	for j in range(11, 0, -1): var v := j / 12.0; pts.append(at + Vector2(r * pow(1.0 - v, 1.7), -r * long * 1.7 * v))
	draw_colored_polygon(pts, col); draw_circle(at + Vector2(-r * 0.35, -r * 0.1), r * 0.16, Color(1, 1, 1, 0.5))
