extends Node
## 三種長度 × 三種難度對「普通」的勝率。參數：局數
func _ready() -> void:
	var N := int(OS.get_cmdline_user_args()[0]); var NV = load("res://tools/sim.gd").NullView
	for k in ["short", "std", "long"]:
		for lv in 3:
			var w := 0; var rd := 0; var bt := 0; var sold := 0; var bk := 0; var lim := 0
			for g in N:
				var ch: Dictionary = Story.CH[g % 5]; var m := Match.new(); m.use_chapter(ch, false); m.set_length(k)
				var A := AIAgent.new(); A.level = lv; var B := AIAgent.new(); B.level = 1; var D := ["qinghe", "lumingjin", "lanyin", "helian", "yuepan"]
				var me := g % 2; var ag := [A, B] if me == 0 else [B, A]
				m.setup(NV.new(), ag, [D[g % 5], D[(g / 5) % 5]], ["甲", "乙"], ["shenyan", "qinghe"], g * 13 + 3); await m.run()
				if m.winner == me: w += 1
				rd += mini(m.round_no, m.max_round); bt += m.stats["battles"]; sold += m.stats["sold"]; bk += int(m.stats.get("broke", 0)); lim += int(m.round_no > m.max_round)
				A.m = null; B.m = null; m.agents.clear()
			var n := float(N); print("%s %s 對普通 勝率 %d%% 平均 %.1f 輪 到上限 %d%% 戰鬥 %.1f 變賣 %.1f 破產 %.3f" % [k, ["入門", "普通", "高手"][lv], w * 100 / N, rd / n, lim * 100 / N, bt / n, sold / n, bk / n])
	get_tree().quit()
