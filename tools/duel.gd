extends Node
## 普通對高手，掃描高手的攻打傾向：參數 章號 局數
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var N := int(a[1])
	for k in [[1.0, 20.0, 0.6], [1.6, 5.0, 0.6], [1.6, 5.0, 0.9], [3.0, 0.0, 0.9], [3.0, 0.0, 1.2]]:
		AIAgent.K["reach"] = k[0]; AIAgent.K["min"] = k[1]; AIAgent.K["foe"] = k[2]; var w := 0; var bt := 0; var rd := 0
		for g in N:
			var m := Match.new(); m.use_chapter(Story.ch(int(a[0]))); var A := AIAgent.new(); var B := AIAgent.new(); A.level = 1; B.level = 2
			m.setup(load("res://tools/sim.gd").NullView.new(), [A, B], ["qinghe", "lumingjin"] if g % 2 else ["lumingjin", "qinghe"], ["甲", "乙"], ["shenyan", "qinghe"], g * 11 + 3); m.players[1]["mana"] = m.start_mana
			await m.run(); w += 1 if m.winner == 1 else 0; bt += m.stats["battles"]; rd += m.round_no; A.m = null; B.m = null; m.agents.clear()
		print("第%s章 %s　高手勝率 %d%%（不讓分）　戰鬥 %.1f　輪 %.1f" % [a[0], k, w * 100 / N, bt / float(N), rd / float(N)])
	get_tree().quit()
