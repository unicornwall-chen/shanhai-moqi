extends Node
## 暫存相關畫面截圖＋實際接回：-- 輸出資料夾
func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	Save.temps = {}; Save.ch = {}; Save.got = []; Save.decks = ["qinghe", "lumingjin", "lanyin"]
	var g = load("res://scenes/Main.tscn").instantiate(); add_child(g); await get_tree().create_timer(0.8).timeout
	var snap := func(k: String):
		await get_tree().create_timer(0.5).timeout; await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, k], 0.88); print(k)
	var fake := func(ch: int, story: bool, turns: int, at: int):
		var box := {}; var S := Story.ch(ch); var q := Match.new(); q.use_chapter(S, story); q.setup(preload("res://tools/sim.gd").NullView.new(), [AIAgent.new(), AIAgent.new()], ["qinghe", S["deck"]], ["沈硯", Story.WHO[S["foe"]]], ["shenyan", S["foe"]], 77 + ch)
		q.mark = func(z): if z.stats["turns"] == turns: box["d"] = z.snap(); box["r"] = z.round_no; box["s"] = [z.total(0), z.total(1)]
		await q.run(); Save.temp_put(Save.temp_key(ch, story), {"at": at, "ch": ch, "level": 1, "foe": S["foe"], "deck": "qinghe", "round": box["r"], "sum": box["s"], "snap": box["d"]})
	await fake.call(1, true, 12, 100)
	g.menu.home(); await get_tree().create_timer(9.0).timeout; await snap.call("1home")
	g.menu.prep(1); await snap.call("2prep")
	for i in range(1, 6): Save.ch[str(i)] = {"clear": true, "goals": [true, i % 2 == 0, i == 3], "best": 9}
	await fake.call(3, true, 20, 200); await fake.call(6, true, 8, 150); await fake.call(5, false, 14, 90)
	g.menu.chapters(); await snap.call("3ch")
	g.menu.prep(2, false); await snap.call("4free")
	for i in range(6, 9): Save.ch[str(i)] = {"clear": true, "goals": [true, true, true], "best": 9}
	Save.temps["f"]["at"] = 999; g.menu.home(); await get_tree().create_timer(9.0).timeout; await snap.call("5home_fin")
	g.resume("s3"); await get_tree().create_timer(2.6).timeout; await snap.call("6resume")
	await get_tree().create_timer(2.5).timeout; await snap.call("7play")
	g.hud.keep(); await snap.call("8keep")
	g.hud.modal.queue_free(); g.hud.modal = null; await get_tree().process_frame
	g.hud.rules(); await snap.call("9rules"); g.hud.rules(); await get_tree().process_frame
	var before: int = Save.temps["s3"]["round"]; g.leave(); await get_tree().create_timer(1.6).timeout; await snap.call("a_left")
	print("離開後暫存還在：", Save.temps.has("s3"), " 輪 ", before, "→", Save.temps["s3"]["round"]); Save.temps = {}; Save._temp_save(); get_tree().quit()
