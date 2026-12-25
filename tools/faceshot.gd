extends Node
## 看某位角色的四個面向與對話立繪：godot --path . res://tools/faceshot.tscn -- 輸出資料夾 [章號]
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var out: String = a[0]; var id := int(a[1]) if a.size() > 1 else 1
	var g = load("res://scenes/Main.tscn").instantiate(); add_child(g); await get_tree().create_timer(0.8).timeout
	var snap := func(k: String):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, k], 0.9)
	await snap.call("home"); g.menu.close()
	var S := Story.ch(id); var m := Match.new(); m.use_chapter(S); g.m = m
	m.setup(g, [g.Human.new(g), AIAgent.new()], ["qinghe", S["deck"]], ["沈硯", Story.WHO[S["foe"]]], ["shenyan", S["foe"]], 5)
	g.hud.build(); g.hud.visible = true; g.board.build(m); g.playing = true; m.players[0]["pos"] = 2; m.players[1]["pos"] = 3
	g.board.refresh_all(); g.board.place_tokens(); g.hud.refresh(); var bd = g.board; var n := 0
	for v in [["front", false], ["side", false], ["side", true], ["back", false]]:
		for q in 2: (bd.tokens[q].get_meta("st") as Figure).face(v[0], v[1])
		bd.look((bd.tokens[0].position + bd.tokens[1].position) * 0.5 + Vector3(0, 0.9, 0), 7.6, 30.0, 0.0); bd.snap(); await get_tree().create_timer(0.7).timeout; await snap.call("v%d" % n); n += 1
	g.hud.dialog([["shenyan", "沈硯", "師父把畫筒交給我，說山海都在裡面。", 0]]); await get_tree().create_timer(0.9).timeout; await snap.call("talk")
	var foe: String = S["foe"]; var k := 0
	for md in ["", "proud", "yield"]:
		for c in g.hud.root.get_children(): if c is ColorRect: c.queue_free()
		g.hud.choice.emit({"next": true}); await get_tree().create_timer(0.3).timeout
		g.hud.dialog([[foe, Story.WHO[foe], S["open"][1][1] if md == "" else S["win" if md == "yield" else "lose"][0][1], 1, md]]); await get_tree().create_timer(0.9).timeout; await snap.call("foe%d" % k); k += 1
	g.menu.prep(id); await get_tree().create_timer(0.5).timeout; await snap.call("prep")
	get_tree().quit()
