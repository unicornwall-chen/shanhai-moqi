extends Node
## 點選測試：在有人物、有神獸的盤面上，對每塊點亮的地實際點下去，看點不點得到。-- 輸出資料夾（可省略）
var g
var got := -99
func _tap(p: Vector2) -> void:
	for d in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = p; e.global_position = p; get_viewport().push_input(e, true)
func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""
	Save.temps = {}; g = load("res://scenes/Main.tscn").instantiate(); add_child(g); await get_tree().create_timer(0.6).timeout
	var tot := {}; var ok := {}
	for ch in range(1, 9):
		var box := {}; var S := Story.ch(ch); var q := Match.new(); q.use_chapter(S, true); q.setup(preload("res://tools/sim.gd").NullView.new(), [AIAgent.new(), AIAgent.new()], ["qinghe", S["deck"]], ["沈硯", Story.WHO[S["foe"]]], ["shenyan", S["foe"]], 40 + ch)
		q.mark = func(z): if z.cur == 0 and z.round_no >= 9 and box.is_empty(): box["d"] = z.snap(); box["r"] = z.round_no
		await q.run()
		if box.is_empty(): continue
		Save.temps["s%d" % ch] = {"at": 1, "ch": ch, "level": 1, "foe": S["foe"], "deck": "qinghe", "round": box["r"], "sum": [0, 0], "snap": box["d"]}
		g._busy = false; await g.resume("s%d" % ch); await get_tree().create_timer(2.2).timeout
		var M: Match = g.m; var h = M.agents[0]; var me: Dictionary = M.players[0]; var mine: Array = M.tiles.filter(func(t): return t["owner"] == 0).map(func(t): return t["id"])
		if not me["pos"] in mine and M.tiles[me["pos"]]["kind"] == "land": M.tiles[me["pos"]].merge({"owner": 0, "cid": "w01", "hp": 40}, true); mine.append(me["pos"]); g.board.refresh_all()
		var near: Array = M.tiles[me["pos"]]["nb"].filter(func(a): return M.tiles[a]["kind"] == "land")
		for set_ in [["領地令", mine], ["相鄰", near]]:
			for id in set_[1]:
				for kind in ["地面", "立牌", "人物"]:
					if kind == "立牌" and M.tiles[id]["cid"] == "" or kind == "人物" and me["pos"] != id: continue
					var res := [-99]; var run := func(): res[0] = await h._pick(set_[1], "測試")
					run.call(); g.board.snap(); for w in 3: await get_tree().process_frame
					var up: float = {"地面": 0.0, "立牌": 0.9, "人物": 1.2}[kind]; var at: Vector3 = g.board.tpos(id) + Vector3(0, g.board.top_h(M.tiles[id]) + up, 0)
					if kind == "人物": at = g.board.tokens[0].position + Vector3(0, up, 0)
					var p: Vector2 = g.board.cam.unproject_position(at); _tap(p); await get_tree().process_frame
					var k := "%s／%s" % [set_[0], kind]; tot[k] = tot.get(k, 0) + 1
					if res[0] != id:
						var who := []
						for c in get_tree().root.find_children("*", "Control", true, false):
							if c.is_visible_in_tree() and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and c.get_global_rect().has_point(p): who.append("%s<%s %s" % [c.get_class(), c.get_parent().get_class(), c.get_global_rect()])
						print("沒點到 第%d章 格%d %s 選到%s 擋住：%s playing=%s modal=%s battle=%s _down=%s near=%.2f lit=%s" % [ch, id, kind, res[0], who, g.playing, g.hud.modal, g.battle.visible, g.board._down, g.board._near(id, p), g.board.lit])
					if res[0] == id: ok[k] = ok.get(k, 0) + 1
					elif out != "" and tot[k] - ok.get(k, 0) == 1: await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); var pz: Vector2 = p * Vector2(im.get_size()) / get_viewport().get_visible_rect().size; for a in range(-9, 10): for b in range(-9, 10): im.set_pixelv((pz + Vector2(a, b)).clamp(Vector2.ZERO, Vector2(im.get_size()) - Vector2.ONE), Color.CYAN) ; im.save_jpg("%s/%d_%s.jpg" % [out, ch, k.replace("／", "_")], 0.85)
					if res[0] == -99: g.hud.choice.emit({"b": "no"}); await get_tree().process_frame
		g.leave(); await get_tree().create_timer(1.4).timeout
	for k in tot: print("%s：%d / %d 點得到" % [k, ok.get(k, 0), tot[k]])
	Save.temps = {}; Save._temp_save(); get_tree().quit()
