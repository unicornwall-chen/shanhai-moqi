extends Node
## 逐一播放五行攻擊與消逝特效並截圖：godot --path . res://tools/fxtest.tscn -- 輸出資料夾
class Stub:
	pass
func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	for id in Db.order: Cards.tex(id)
	var b3 := Battle3D.new(); add_child(b3)
	var m := Match.new(); m.setup(null, [AIAgent.new(), AIAgent.new()], ["qinghe", "lanyin"], ["沈硯", "瀾音"], ["shenyan", "lanyin"], 3)
	await get_tree().create_timer(0.5).timeout
	for q in [["fire","H5","J5","metal"],["water","S5","H4","fire"],["wood","M5","T3","earth"],["metal","J5","M4","wood"],["earth","T4","S3","water"],["none","N2","J1","none"]]:
		var t: Dictionary = m.tiles[1]; t["owner"] = 1; t["cid"] = q[2]; t["hp"] = 30; t["lv"] = 2; t["elem"] = q[3]
		var b := {"a": 0, "d": 1, "acid": q[1], "ahp": 50, "tile": t, "from": null, "aitem": "", "ditem": ""}
		b3.open(b, m); await b3.enter(b, m)
		var run := func(): await b3._strike("a", "d", q[0], {"d": 0, "a": 50, "dmg": 60, "ke": q[0] != "none"}); await b3.vanish("d", q[0])
		run.call()
		for i in 26:
			await get_tree().create_timer(0.13).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [out, q[0], i], 0.85)
		await get_tree().create_timer(0.6).timeout
	get_tree().quit()
