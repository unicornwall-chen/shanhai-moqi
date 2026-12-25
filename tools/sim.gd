extends Node
## 電腦對電腦批次對局，檢查規則與數值：godot --headless --path . res://tools/sim.tscn
class NullView:
	func match_start(): pass
	func turn_start(_p, _i): pass
	func turn_end(_p): pass
	func dice(_p, _v): pass
	func step(_p, _a, _b, _c): pass
	func gate(_p, _t, _g): pass
	func lap(_p, _t, _g): pass
	func spell(_p, _i, _t): pass
	func drew(_p, _i): pass
	func gain(_p, _g, _w): pass
	func tile_hit(_t, _d, _e, _k): pass
	func tile_changed(_t): pass
	func warp(_p, _t, _f := false): pass
	func event(_k, _t, _i): pass
	func summon(_p, _t): pass
	func level_up(_p, _t): pass
	func moved(_p, _a, _b): pass
	func toll(_p, _o, _f, _t): pass
	func sold(_p, _t, _g, _s): pass
	func bankrupt(_p): pass
	func battle_begin(_b): pass
	func battle_item(_b, _s): pass
	func battle_fight(_b, _r): pass
	func battle_end(_b, _r): pass
	func game_over(_w): pass
## 逐章：玩家＝普通電腦拿春山契書，對上本章對手。印出勝率、輪數與題款達成率
func _ready() -> void:
	var N := 160; var only := OS.get_cmdline_user_args()
	for ch in Story.CH:
		if not only.is_empty() and not str(ch["id"]) in only: continue
		for q in [[1, "qinghe", ch["level"]], [2, "qinghe2" if ch["id"] > 1 else "qinghe", ch["level"]]]:
			var w := 0; var rounds := 0; var lim := 0; var sold := 0; var bat := 0; var g3 := 0; var en := 0; var ra := 0
			for g in N:
				var m := Match.new(); m.use_chapter(ch)
				var A := AIAgent.new(); A.level = q[0]; var B := AIAgent.new(); B.level = q[2]
				m.setup(NullView.new(), [A, B], [q[1], ch["deck"]], ["甲", "乙"], ["shenyan", "qinghe"], g * 7 + 5)
				if q[0] == 2: m.players[0]["mana"] = m.start_mana
				await m.run()
				for p in m.players:
					assert(p["mana"] >= 0); assert(p["hand"].size() + p["deck"].size() + p["discard"].size() + m.lands_of(p["i"]).size() == 40, "牌數不守恆")
				if m.winner == 0: w += 1
				if Story.goal_ok(ch["goals"][2], m, 1): g3 += 1
				if m.round_no > m.max_round: lim += 1
				rounds += m.round_no; sold += m.stats["sold"]; bat += m.stats["battles"]; en += m.stats["enemy"]; ra += m.stats["reach"]
				A.m = null; B.m = null; m.agents.clear()
			var n := float(N)
			print("第%d章 %s｜%s玩家｜勝率 %d%%｜平均 %.1f／%d 輪｜到上限 %d%%｜戰鬥 %.1f（路過攻打 %.1f）｜踩到敵地 %.1f｜變賣 %.1f｜第三題款 %d%%" % [ch["id"], ch["name"], ["", "一般", "熟練"][q[0]], w * 100 / n, rounds / n, ch["rounds"], lim * 100 / n, bat / n, ra / n, en / n, sold / n, g3 * 100 / n])
	get_tree().quit()
