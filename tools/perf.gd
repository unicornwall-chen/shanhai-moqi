extends Node
## 量測繪製負擔：三角形數、繪製次數、各畫面一格要多久
func _ready() -> void:
	var g = load("res://scenes/Main.tscn").instantiate(); add_child(g); await get_tree().create_timer(0.5).timeout
	Engine.max_fps = 0; g.title_ui.queue_free(); g.title_ui = null
	var m := Match.new(); g.m = m; m.setup(g, [g.Human.new(g), AIAgent.new()], ["qinghe", "lumingjin"], ["沈硯", "陸鳴金"], ["shenyan", "lumingjin"], 5)
	g.hud.build(); g.hud.visible = true; g.board.build(m)
	for i in 27: if m.tiles[i]["kind"] == "land": m._place(m.players[i % 2], m.tiles[i], ["S5", "M3", "H4", "J2"][i % 4], 30); m.tiles[i]["lv"] = 1 + i % 5
	g.board.refresh_all(); g.board.see_all()
	for q in ["全圖", "跟隨", "戰鬥"]:
		if q == "跟隨": g.board.track(0)
		if q == "戰鬥": var b := {"a": 0, "d": 1, "acid": "S5", "ahp": 60, "tile": m.tiles[3], "from": null, "aitem": "", "ditem": ""}; get_viewport().disable_3d = true; g.battle.open(b, m); g.battle.enter(b, m)
		await get_tree().create_timer(2.5).timeout
		var t := Time.get_ticks_msec(); for i in 6: await RenderingServer.frame_post_draw
		print(q, "　一格 ", (Time.get_ticks_msec() - t) / 6, " ms（軟體繪圖）　三角形 ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), "　繪製次數 ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
