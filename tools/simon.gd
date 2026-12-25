extends Node
## 連線地圖模擬：三人混戰、四人混戰、二對二（全部用普通電腦）。參數：局數 [地圖編號…]
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var N := int(a[0]); var NV = load("res://tools/sim.gd").NullView
	for ch in Story.ON:
		if a.size() > 1 and not str(ch["id"]) in a.slice(1): continue
		for md in [[3, []], [4, []], [4, [0, 0, 1, 1]]]:
			var wins := [0, 0, 0, 0]; var rd := 0; var bt := 0; var lim := 0; var tn := 0; var laps := 0
			for g in N:
				var m := Match.new(); m.use_chapter(ch); var ag := []
				for k in md[0]: var A := AIAgent.new(); A.level = 1; ag.append(A)
				var dk := ["qinghe", "lumingjin", "lanyin", "helian", "yuepan", "guimo"]; var rot := g % 6; var ds := []
				for k in md[0]: ds.append(dk[(k * 2 + rot + k / 3) % 6])
				m.setup(NV.new(), ag, ds, ["甲", "乙", "丙", "丁"], ["shenyan", "qinghe", "helian", "yuepan"], g * 7 + 5, md[1]); await m.run()
				for p in m.players: assert(p["mana"] >= 0); assert(p["hand"].size() + p["deck"].size() + p["discard"].size() + m.lands_of(p["i"]).size() == 40, "牌數不守恆"); laps += p["laps"]
				wins[m.winner] += 1; rd += mini(m.round_no, m.max_round); bt += m.stats["battles"]; tn += m.stats["turns"]; lim += 1 if m.round_no > m.max_round else 0
				for x in ag: x.m = null
				m.agents.clear()
			print("%s（%d 格）%s　各家勝場 %s　平均 %.1f 輪（%.0f 手）　到上限 %d%%　戰鬥 %.1f　每人繞 %.1f 圈" % [ch["name"], Match.make_board(ch).size(), "%d 人混戰" % md[0] if md[1].is_empty() else "二對二", str(wins.slice(0, md[0])), rd / float(N), tn / float(N), lim * 100 / N, bt / float(N), laps / float(N * md[0])])
	get_tree().quit()
