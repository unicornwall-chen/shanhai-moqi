extends Node
## 測試玩家在戰鬥中的操作：godot --path . res://tools/battletest.tscn -- 輸出資料夾
func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var g = load("res://scenes/Main.tscn").instantiate(); add_child(g)
	await get_tree().create_timer(0.6).timeout
	var n := [0]
	var snap := func(k: String): 
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, k], 0.88); n[0] += 1
	g.menu.close()
	var m := Match.new(); g.m = m; m.setup(g, [g.Human.new(g), AIAgent.new()], ["qinghe", "lumingjin"], ["沈硯", "陸鳴金"], ["shenyan", "lumingjin"], 5)
	g.hud.build(); g.hud.visible = true; g.board.build(m); g.playing = true; g.board.track(0)
	var t: Dictionary = m.tiles[3]; m._place(m.players[1], t, "H4", 40); t["lv"] = 3
	for i in [8, 9, 20]: m._place(m.players[1], m.tiles[i], ["J1", "J2", "T3"][i % 3], 30)
	for i in [1, 2, 23]: m._place(m.players[0], m.tiles[i], ["S5", "M3", "S5"][i % 3], 30); m.tiles[i]["lv"] = 1 + i % 3
	m.players[0]["pos"] = 3; m.players[0]["hand"] = ["S5", "I1", "I3", "I6", "P1", "M2"]; m.players[0]["mana"] = 400
	g.board.refresh_all(); g.board.place_tokens(); g.hud.refresh()
	await get_tree().create_timer(1.6).timeout
	m._land(m.players[0], t, [1, 2, 3])
	await get_tree().create_timer(1.6).timeout
	g.hud.choice.emit({"card": 0}); await get_tree().create_timer(0.5).timeout; await snap.call("1")
	g.hud.choice.emit({"b": "do"}); await get_tree().create_timer(5.4).timeout; await snap.call("2")
	g.hud.choice.emit({"card": 2}); await get_tree().create_timer(0.5).timeout; await snap.call("3")
	g.hud.choice.emit({"b": "ok"}); await get_tree().create_timer(15.0).timeout; await snap.call("4")
	g.board.see_all(); await get_tree().create_timer(2.0).timeout; await snap.call("5")
	m._land(m.players[0], m.tiles[0], [1, 2, 0]); await get_tree().create_timer(1.0).timeout; g.hud.choice.emit({"b": "cmd"}); await get_tree().create_timer(1.6).timeout; await snap.call("6")
	g.hud.choice.emit({"tile": 2}); await get_tree().create_timer(1.6).timeout; await snap.call("7")
	# 變賣流程
	g.hud.clear_ui(); m.players[0]["mana"] = 40; m.players[0]["pos"] = 3
	var done := func(): await m._pay(m.players[0], t)
	if t["owner"] != 1: m._clear(t); m._place(m.players[1], t, "H4", 40); t["lv"] = 3; g.board.refresh_all()
	done.call(); await get_tree().create_timer(1.6).timeout; g.hud.choice.emit({"tile": m.lands_of(0)[-1]["id"]}); await get_tree().create_timer(0.6).timeout; await snap.call("8")
	g.hud.choice.emit({"b": "ok"}); await get_tree().create_timer(0.9).timeout; await snap.call("9")
	get_tree().quit()
