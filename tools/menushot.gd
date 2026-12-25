extends Node
## 選單各頁截圖
func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var g = load("res://scenes/Main.tscn").instantiate(); add_child(g)
	await get_tree().create_timer(0.8).timeout
	var snap := func(k: String): 
		await get_tree().create_timer(0.4).timeout; await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, k], 0.88); print(k, "  配樂 ", Sfx.now, " %.1f 秒" % Sfx._deck[0].get_playback_position(), "" if Sfx._deck[0].playing else "（停）")
	Save.ch = {}; Save.got = []; Save.decks = ["qinghe", "lumingjin", "lanyin"]
	g.menu.home(); await snap.call("1home"); g.rules(); await snap.call("1rules"); g.rules(); g.hud.over(false)
	for i in range(1, 5): Save.ch[str(i)] = {"clear": true, "goals": [true, i % 2 == 0, i == 3], "best": 9}
	Save.decks += ["qinghe2", "helian", "yuepan", "lumingjin2"]; Save.c["taken"] = 9; Save.c["laps"] = 22; Save.got = ["ch1", "ch4", "laps20", "ke10"]
	g.menu.chapters(); await snap.call("2ch")
	g.menu.prep(5); await snap.call("3prep")
	g.menu.prep(2, false); await snap.call("4free")
	g.menu.milestones(); await snap.call("5ms")
	var m := Match.new(); m.use_chapter(Story.ch(5)); g.m = m; m.setup(g, [AIAgent.new(), AIAgent.new()], ["qinghe", "lanyin"], ["沈硯", "瀾音"], ["shenyan", "lanyin"], 5); m.winner = 0; m.round_no = 12; m.players[0]["st"]["taken"] = 6; m.players[0]["laps"] = 3
	var rec := Save.record(m, 5, true, 1); g.menu.results(5, true, 1, true, rec, [1870, 1210]); await get_tree().create_timer(2.0).timeout; await snap.call("6res")
	m.winner = 1; g.menu.results(5, true, 1, false, {"goals": [[false, false], [false, false], [false, false]], "new_deck": "", "ms": []}, [870, 1810]); await snap.call("7lose")
	g.menu.ending(true); await get_tree().create_timer(2.0).timeout; await snap.call("8end")
	for i in 9: g.hud.choice.emit({"next": true}); await get_tree().create_timer(0.15).timeout
	await get_tree().create_timer(5.0).timeout; await snap.call("9end")
	for i in 12: g.hud.choice.emit({"next": true}); await get_tree().create_timer(0.15).timeout
	await get_tree().create_timer(4.0).timeout; await snap.call("a_end")
	g.menu.ending(false); await get_tree().create_timer(1.0).timeout
	for i in 24: g.hud.choice.emit({"next": true}); await get_tree().create_timer(0.2).timeout
	await get_tree().create_timer(7.0).timeout; await snap.call("b_end")
	get_tree().quit()
