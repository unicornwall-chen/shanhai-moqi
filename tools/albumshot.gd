extends Node
## 契譜截圖：-- 輸出資料夾
func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	Save.temps = {}; Save.decks = ["qinghe", "lumingjin", "lanyin", "helian"]; Save.c["used"] = {"M1": true, "M3": true, "H1": true, "I2": true, "P3": true, "P4": true, "S5": true}
	var g = load("res://scenes/Main.tscn").instantiate(); add_child(g); InkTitle.shown = true; await get_tree().create_timer(1.0).timeout
	var snap := func(k: String):
		await get_tree().create_timer(0.6).timeout; await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, k], 0.9); print(k)
	g.menu.home(); await snap.call("1home")
	g.menu.album("", g.menu.home); await snap.call("2wood")
	var A = g.menu.root.get_child(-1)
	for q in [["item", "3item"], ["spell", "4spell"], ["none", "5none"], ["all", "6all"]]: A._turn(q[0]); await snap.call(q[1])
	for q in [["wood", "M1", "7M1"], ["earth", "T3", "8T3"], ["none", "N3", "9N3"], ["item", "I2", "aI2"], ["water", "S5", "bS5"], ["spell", "P4", "cP4"]]: Album.tab = q[0]; Album.cur = q[1]; A.show_page(); await snap.call(q[2])
	g.menu.prep(1); await snap.call("dprep")
	g.menu.album("qinghe", g.menu.home); await snap.call("edeck")
	var small := []                          # 找出字太多、超出版面的卡
	A = g.menu.root.get_child(-1); Album.deck = ""; Album.tab = "all"; Save.decks = Db.decks.keys()
	for id in Db.order:
		Album.cur = id; A.show_page(); await get_tree().process_frame; await get_tree().process_frame
		var p = A.get_children().filter(func(c): return c is Panel and not c.is_queued_for_deletion())[0]; var b := 0.0
		for c in p.get_children(): if c is Label: b = maxf(b, c.position.y + c.size.y)
		if b > p.size.y - 14.0: small.append("%s 超出 %d" % [id, b - p.size.y])
	print("超出版面：", small)
	Album.cur = "H4"; A.show_page(); await snap.call("fH4")
	g.begin(1, true, 0); await get_tree().create_timer(3.5).timeout
	for i in 40: g.hud.choice.emit({"next": true}); await get_tree().create_timer(0.12).timeout
	await get_tree().create_timer(3.0).timeout; g.hud.rules(); await snap.call("grules"); g.hud.unmodal(); Album.cur = ""; Album.tab = "fire"; g.hud.album(); await snap.call("hingame")
	Save.temps = {}; Save._temp_save(); get_tree().quit()
