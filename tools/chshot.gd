extends Node
## 逐章截圖：godot --path . res://tools/chshot.tscn -- 輸出資料夾 [章號…]
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var out: String = a[0]; var ids := []
	for q in a.slice(1): if q.is_valid_int(): ids.append(int(q))
	if ids.is_empty(): ids = range(1, 9)
	var g = load("res://scenes/Main.tscn").instantiate(); add_child(g)
	await get_tree().create_timer(0.8).timeout
	var snap := func(k: String): 
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, k], 0.88)
	g.menu.close()
	for id in ids:
		var S := Story.ch(id); var m := Match.new(); m.use_chapter(S); g.m = m
		m.setup(g, [g.Human.new(g), AIAgent.new()], ["qinghe", S.get("deck", "helian")], ["沈硯", Story.WHO[S.get("foe", "helian")]], ["shenyan", S.get("foe", "helian")], 5)
		g.hud.build(); g.hud.visible = true; g.board.build(m); g.playing = true
		var L := m.tiles.filter(func(t): return t["kind"] == "land"); var k := 0
		for t in L:
			k += 1
			if k % 2 == 0: m._place(m.players[int(k / 2) % 2], t, a[-1].split(",")[(k + id) % a[-1].count(",")] if "," in a[-1] else ["S5", "M3", "J1", "T3", "H4"][k % 5], 30); t["lv"] = 1 + k % 4
		m.players[0]["pos"] = L[6]["id"]; m.players[1]["pos"] = L[1]["id"]; g.board.refresh_all(); g.board.place_tokens(); g.hud.refresh(); g.board.see_all(); g.board.snap()
		await get_tree().create_timer(1.2).timeout; await snap.call("c%d_all" % id)
		g.board.track(0); g.board.snap(); g.hud.tile_info(L[6]); g.hud.show_arrows(m.players[0]["pos"], L[6]["adj"]); await get_tree().create_timer(0.8).timeout; await snap.call("c%d_near" % id)
	# 多面向：同一格上依序看正、左、右、背
	var bd = g.board; var k0 := 0; g.hud.clear_ui()
	for v in [["front", false], ["side", false], ["side", true], ["back", false]]:
		for q in 2: (bd.tokens[q].get_child(0) as Figure).face(v[0], v[1])
		bd.look(bd.tokens[1].position + Vector3(0, 0.6, 0), 7.0, 30.0, 0.0); bd.snap(); await get_tree().create_timer(0.7).timeout; await snap.call("face_%d" % k0); k0 += 1
	get_tree().quit()
