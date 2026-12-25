extends Node
## 連線邏輯測試：同一個程式裡開兩邊，延遲＋掉包＋中途斷線重連，最後兩邊局面必須完全相同
class V:
	extends "res://tools/sim.gd".NullView
	var net; var m
	func turn_start(_p, _i): net.note(m.stats["turns"], Online.digest(m))
func side(net: Online, res: Dictionary) -> void:
	net.begin.connect(func(_c): go(net, res)); net.resync.connect(func(): res["resync"] = res.get("resync", 0) + 1; go(net, res))
func go(net: Online, res: Dictionary) -> void:
	var h := AIAgent.new(); h.level = 1; h.own = RandomNumberGenerator.new(); h.own.randomize()
	var v := V.new(); v.net = net; var m := Online.build(net, v, h); v.m = m; res["m"] = m; res["done"] = false
	await m.run(); if res["m"] == m: res["done"] = true
func _ready() -> void:
	OS.low_processor_usage_mode = false; Engine.max_fps = 0
	var N := int(OS.get_cmdline_user_args()[0]); var fail := 0
	var g0 := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 0
	for g in range(g0, g0 + N):
		var A := Online.Loop.new(); var B := Online.Loop.new(); A.other = B; B.other = A; A.drop = 0.25; B.drop = 0.25
		var h := Online.new("h", "1", A); var c := Online.new("g", "1", B); add_child(h); add_child(c); var ra := {}; var rb := {}; side(h, ra); side(c, rb)
		while not (h.alive() and c.alive()): await get_tree().process_frame
		var teams: Array = [[], [0, 0, 1, 1], []][g % 3]; var n: int = [3, 4, 4][g % 3]
		h.start({"gid": "g%d" % g, "seed": g * 13 + 1, "map": 11 + g % 4, "lvl": g % 3, "target": 1500, "rounds": 14, "teams": teams, "ch": ["shenyan", "qinghe", "helian", "yuepan"].slice(0, n), "dk": ["qinghe", "lanyin", "helian", "yuepan"].slice(0, n)})
		var t0 := Time.get_ticks_msec(); var mode: int = 2 if OS.get_cmdline_user_args().size() > 2 else g % 4; var did := false; var note: String = ["一般", "好友重新整理", "房主重新整理", "好友離線由電腦代打再回來"][mode]
		while not (ra.get("done", false) and rb.get("done", false)):
			await get_tree().process_frame
			if not did and h.log.size() > 60 and mode > 0:
				did = true
				if mode == 3:
					B.cut = true; A.q.clear(); c.queue_free(); rb = {"done": false}; h.seen = -999999; h.takeover(); var k0 := h.log.size(); var tk := Time.get_ticks_msec()
					while h.log.size() < k0 + 40 and Time.get_ticks_msec() - tk < 20000 and not ra.get("done", false): await get_tree().process_frame
				elif mode == 1: c.queue_free(); rb = {"done": false}
				else: h.queue_free(); ra = {"done": false}
				var L := Online.Loop.new(); L.drop = 0.25
				if mode == 2: A = L; L.other = B; B.other = L; h = Online.new("h", "1", L); c.seen = -999999; add_child(h); side(h, ra)
				else: B = L; L.other = A; A.other = L; c = Online.new("g", "1", L); h.seen = -999999; add_child(c); side(c, rb)
			if Time.get_ticks_msec() - t0 > 60000: break
		var ok: bool = ra.get("done", false) and rb.get("done", false) and Online.digest(ra["m"]) == Online.digest(rb["m"]) and ra["m"].winner == rb["m"].winner
		if not ok: fail += 1
		print("%s 第 %d 局（%s，%d 人%s）決定 %d/%d 個　輪 %d　重播對齊 %d 次　%d 毫秒" % ["通過" if ok else "失敗", g + 1, note, n, "聯手" if not teams.is_empty() else "", h.log.size(), c.log.size(), ra["m"].round_no if ra.has("m") else -1, ra.get("resync", 0) + rb.get("resync", 0), Time.get_ticks_msec() - t0])
		h.queue_free(); c.queue_free(); await get_tree().process_frame
	print("失敗 ", fail, " / ", N); get_tree().quit()
