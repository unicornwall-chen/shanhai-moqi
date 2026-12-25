extends Node
## 存檔：章節進度、題款、里程碑、設定。存在 user://save.cfg（網頁版存在瀏覽器裡）
const PATH := "user://save.cfg"
var ch := {}                   # "1" → {"clear": bool, "goals": [b,b,b], "best": 輪數}
var decks: Array = ["qinghe", "lumingjin", "lanyin"]
var c := {"wins": 0, "games": 0, "taken": 0, "ke": 0, "laps": 0, "lv5": 0, "maxtoll": 0, "chain": 0, "won": {}, "used": {}, "nosell": 0, "pro": 0, "free": 0}
var got: Array = []            # 已達成的里程碑
var dice := "jade"
var ending := 0                # 0 未完 1 一般 2 真結局
var opt := {"deck": "qinghe", "foe": "qinghe", "level": 1, "length": "std", "map": 1, "fine": null}

## 里程碑：[代號, 名稱, 說明, 目標值, 取值]
const MS := [
	["ch1", "初次展卷", "完成第 1 章", 1], ["ch4", "半卷江山", "完成 4 章", 4], ["ch7", "找到師父", "完成 7 章", 7], ["ch8", "走到最後一角", "完成全部 8 章", 8],
	["g8", "題款八枚", "收集 8 個題款", 8], ["g16", "題款十六枚", "收集 16 個題款", 16], ["g24", "長卷圓滿", "收齊 24 個題款", 24], ["true", "最後一筆", "看到真結局", 1],
	["five", "五行俱全", "用五種屬性的神獸各贏一場戰鬥", 5], ["ke10", "相剋之道", "用相剋擊倒 10 隻神獸", 10], ["take15", "開疆拓土", "累計奪下 15 塊地", 15], ["lv5", "五級名山", "把一塊地升到 5 級", 1],
	["toll", "一筆進帳", "單次收到 500 過路費", 500], ["chain5", "連地成片", "同時擁有 5 塊同屬性土地", 5], ["laps20", "行萬里路", "累計繞完 20 圈", 20], ["nosell", "寸土不讓", "沒有變賣土地就贏下 5 局", 5],
	["pro", "棋逢敵手", "贏過「高手」難度", 1], ["cards", "山海圖鑑", "用過全部 45 張卡", 45]]
## 骰子造型：達成幾個里程碑後開放
const DICE := [["jade", "白玉", 0, Color("ffffff")], ["cinnabar", "朱砂", 4, Color("ff9a84")], ["celadon", "青瓷", 8, Color("9fe0cf")], ["gold", "泥金", 12, Color("ffd36b")], ["ink", "墨玉", 16, Color("8f93b8")]]

func _enter_tree() -> void:
	_temp_load()
	var f := ConfigFile.new()
	if f.load(PATH) != OK: return
	ch = f.get_value("s", "ch", ch); got = f.get_value("s", "got", got); dice = f.get_value("s", "dice", dice); ending = f.get_value("s", "ending", ending)
	for d in f.get_value("s", "decks", []): if not d in decks and Db.decks.has(d): decks.append(d)
	var o: Dictionary = f.get_value("s", "c", {}); for k in o: c[k] = o[k]
	o = f.get_value("s", "opt", {}); for k in o: opt[k] = o[k]
	if not opt["deck"] in decks: opt["deck"] = "qinghe"
func save() -> void:
	var f := ConfigFile.new()
	for q in [["ch", ch], ["got", got], ["dice", dice], ["ending", ending], ["decks", decks], ["c", c], ["opt", opt]]: f.set_value("s", q[0], q[1])
	f.save(PATH)
func clear_of(id: int) -> bool: return ch.get(str(id), {}).get("clear", false)
func open_of(id: int) -> bool: return id == 1 or clear_of(id - 1)
func goals_of(id: int) -> Array: return ch.get(str(id), {}).get("goals", [false, false, false])
func cleared() -> int:
	var n := 0
	for i in range(1, 9): n += 1 if clear_of(i) else 0
	return n
func goals_n() -> int:
	var n := 0
	for i in range(1, 9): n += goals_of(i).count(true)
	return n
func next_ch() -> int:
	for i in range(1, 9): if not clear_of(i): return i
	return 8
func value(k: String) -> int:
	match k:
		"ch1", "ch4", "ch7", "ch8": return cleared()
		"g8", "g16", "g24": return goals_n()
		"true": return 1 if ending == 2 else 0
		"five": return c["won"].size()
		"ke10": return c["ke"]
		"take15": return c["taken"]
		"lv5": return 1 if c["lv5"] >= 5 else 0
		"toll": return c["maxtoll"]
		"chain5": return c["chain"]
		"laps20": return c["laps"]
		"nosell": return c["nosell"]
		"pro": return c["pro"]
		"cards": return c["used"].size()
	return 0

## 對局結束時記錄；回傳這局新得到的東西，給結算畫面用
func record(m: Match, cid: int, story: bool, level: int, me := 0) -> Dictionary:
	var st: Dictionary = m.players[me]["st"]; var win: bool = not m.foe(m.winner, me)
	c["games"] += 1; c["wins"] += 1 if win else 0; c["taken"] += st["taken"]; c["ke"] += st["ke"]; c["laps"] += m.players[me]["laps"]
	c["lv5"] = maxi(c["lv5"], st["lv5"]); c["maxtoll"] = maxi(c["maxtoll"], st["maxtoll"]); c["chain"] = maxi(c["chain"], st["chain"])
	for e in st["won"]: if e != "none": c["won"][e] = true
	for e in st["used"]: c["used"][e] = true
	if win and st["sold"] == 0: c["nosell"] += 1
	if win and level == 2: c["pro"] += 1
	var r := {"goals": [], "new_deck": "", "first": false}
	if story:
		var q: Dictionary = ch.get(str(cid), {"clear": false, "goals": [false, false, false], "best": 0}); var S := Story.ch(cid)
		for i in 3:
			var ok := Story.goal_ok(S["goals"][i], m, level); r["goals"].append([ok, ok and not q["goals"][i]])
			if ok: q["goals"][i] = true
		if win:
			r["first"] = not q["clear"]; q["clear"] = true; q["best"] = m.round_no if q["best"] == 0 else mini(q["best"], m.round_no)
			if not S["reward"] in decks: decks.append(S["reward"]); r["new_deck"] = S["reward"]
		ch[str(cid)] = q
	r["ms"] = check(); save(); return r
func check() -> Array:
	var n := []
	for q in MS: if not q[0] in got and value(q[0]) >= q[3]: got.append(q[0]); n.append(q)
	return n
func dice_color() -> Color:
	for d in DICE: if d[0] == dice: return d[3]
	return Color.WHITE

# ---------- 對局暫存 ----------
## 每章一份（"s1"～"s8"）加自由對局一份（"f"），另存一個檔，不會影響章節進度
const TEMP := "user://match.cfg"
var temps := {}
func temp_key(id: int, story: bool) -> String: return "s%d" % id if story else "f"
func _temp_load() -> void:
	var f := ConfigFile.new()
	if f.load(TEMP) != OK: return
	var o = f.get_value("m", "all", {})
	if o is Dictionary: for k in o: if o[k] is Dictionary and Match.snap_ok(o[k].get("snap", {})): temps[k] = o[k]
func _temp_save() -> void: var f := ConfigFile.new(); f.set_value("m", "all", temps); f.save(TEMP)
func temp_put(k: String, d: Dictionary) -> void: temps[k] = d; _temp_save()
func temp_del(k: String) -> void: if temps.has(k): temps.erase(k); _temp_save()
func temp_last() -> String:                            # 最近一次玩的是哪一局
	var b := ""
	for k in temps: if b == "" or temps[k]["at"] > temps[b]["at"]: b = k
	return b
func temp_name(k: String) -> String: var S := Story.ch(temps[k]["ch"]); return ("第%s章 %s" % ["一二三四五六七八"[temps[k]["ch"] - 1], S["name"]]) if k != "f" else "自由對局 " + S["name"]
