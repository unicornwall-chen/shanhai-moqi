extends Node
## 連線畫面截圖：開房間頁、大廳（房主）、結算
func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var g = load("res://scenes/Main.tscn").instantiate(); add_child(g); await get_tree().create_timer(0.8).timeout
	var snap := func(k: String):
		await get_tree().create_timer(0.5).timeout; await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, k], 0.9)
	g.menu.home(); await snap.call("home"); Save.opt["room"] = ["h", "4821", int(Time.get_unix_time_from_system())]; g.menu._code = "48"; g.menu.online(); await snap.call("online")
	var bus := []; g.net_open("h", "4821"); g.net.set_process(false); var n = g.net; n.peer = {"ch": "zhiyuan", "dk": "lanyin", "gid": ""}; n._was = true
	n.me["set"] = {"map": 13, "coop": false, "ai": 2, "lvl": 1, "len": 1}; g.menu.room(); await snap.call("room")
	n.me["set"]["coop"] = true; n.peer["ch"] = "shenyan"; g.menu.room(); await snap.call("room2")
	var c = {"gid": "x", "seed": 7, "map": 13, "lvl": 1, "target": 1500, "rounds": 18, "teams": [], "ch": ["shenyan", "zhiyuan", "lanyin", "lumingjin"], "dk": ["qinghe", "lanyin", "lanyin", "lumingjin"]}
	n.cfg = c; var m = Online.build(n, Views.Quiet.new(g), AIAgent.new()); g.m = m; g.me = 0; g.tags = ["你", "好友", "普通", "普通"]
	var L = m.tiles.filter(func(t): return t["kind"] == "land"); var k := 0
	for t in L:
		k += 1
		if k % 3 != 0: m._place(m.players[k % 4], t, ["S5", "M3", "J1", "T3", "H4"][k % 5], 30); t["lv"] = 1 + k % 4
	g.menu.close(); g.hud.build(); g.hud.visible = true; g.board.me = 0; g.board.build(m); g.playing = true
	for i in 4: m.players[i]["pos"] = L[2 + i * 2]["id"]
	g.board.refresh_all(); g.board.place_tokens(); g.hud.refresh(); g.board.see_all(); g.board.snap(); await snap.call("all")
	g.board.track(0); g.board.snap(); g.hud.net_bar.visible = true; g.hud.net_l.text = "好友離線，等待重新連線"; await snap.call("near")
	g.playing = false; m.round_no = 15; m.stats["battles"] = 14; g.hud.over(false); g.menu.online_results(0, {"ms": [["x", "以弱勝強"]]}); await snap.call("end")
	get_tree().quit()
