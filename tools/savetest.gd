extends Node
## 暫存測試：同一局一口氣打完，和「中途存檔、從檔案讀回來續打」的結果必須完全相同。godot --headless --path . res://tools/savetest.tscn
func play(ch: int, story: bool, sd: int, from := {}, at := -1, box := {}, lv := -1) -> Match:
	var S := Story.ch(ch); var m := Match.new(); m.use_chapter(S, story)
	if not story: m.set_length("std")
	var A := AIAgent.new(); A.level = 1; var B := AIAgent.new(); B.level = lv if lv >= 0 else sd % 3
	m.setup(preload("res://tools/sim.gd").NullView.new(), [A, B], ["qinghe", S["deck"]], ["甲", "乙"], ["shenyan", S["foe"]], sd)
	if not from.is_empty(): m.restore(from)
	m.mark = func(q): if q.stats["turns"] == at: box["d"] = q.snap()
	await m.run(); return m
func _ready() -> void:
	var bad := 0; var n := 0; var size := 0
	for ch in range(1, 9):
		for sd in range(1, 7):
			var story := sd % 3 != 0; var full: Match = await play(ch, story, sd * 31 + ch)
			for f in [0.05, 0.35, 0.65, 0.95]:
				var box := {}; await play(ch, story, sd * 31 + ch, {}, int(full.stats["turns"] * f), box); n += 1
				var c := ConfigFile.new(); c.set_value("m", "all", {"x": {"snap": box["d"]}}); c.save("user://savetest.cfg"); size = maxi(size, FileAccess.get_file_as_bytes("user://savetest.cfg").size())
				var e := ConfigFile.new(); e.load("user://savetest.cfg"); var d: Dictionary = e.get_value("m", "all")["x"]["snap"]
				if not Match.snap_ok(d): bad += 1; print("暫存檔被判定不能用 ", ch, " ", sd); continue
				var m: Match = await play(ch, story, 999, d, -1, {}, (sd * 31 + ch) % 3)
				var same: bool = Online.digest(m) == Online.digest(full) and m.winner == full.winner and m.round_no == full.round_no and m.stats == full.stats and m.players == full.players and m.tiles.map(func(t): return [t["owner"], t["cid"], t["hp"], t["lv"], t["elem"]]) == full.tiles.map(func(t): return [t["owner"], t["cid"], t["hp"], t["lv"], t["elem"]])
				if not same:
					bad += 1; print("不一致：第 %d 章 種子 %d 位置 %.2f" % [ch, sd, f])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://savetest.cfg"))
	var old := {"v": 0, "players": [], "tiles": [], "ch": 1}; if Match.snap_ok(old) or Match.snap_ok({}): bad += 1; print("舊格式沒有擋下來")
	print("暫存測試：%d 次續打，%d 次不一致，單份暫存最大 %.1f KB" % [n, bad, size / 1024.0]); get_tree().quit(1 if bad else 0)
