class_name Match
extends RefCounted
## 規則核心：不含任何畫面。view 負責演出，agents[i] 負責決策（玩家或電腦），兩者都可 await。

const VALUE := [0, 80, 180, 400, 800, 1500]          # 各等級土地價值
const TOLL := [0.0, 0.45, 0.55, 0.7, 0.85, 1.0]        # 過路費＝價值×比率×連地
const CHAIN := [0.0, 1.0, 1.2, 1.4, 1.6, 1.8]        # 同屬性連地倍率（5 塊以上同 1.8）
const KE_BONUS := 20
const HAND_MAX := 7
const MOVE_COST := 30
const REACH_COST := 20                                 # 攻打「路過」的敵地要多付的墨力
const GATE_GAIN := 40
const LAP_GAIN := 200
const LAP_PER_LAND := 20
const LAP_HEAL := 20

## 關卡長度：目標總值、輪數上限、起始墨力
const LENGTH := {"short": {"name": "短局", "target": 1600, "rounds": 16, "mana": 500}, "std": {"name": "標準", "target": 2600, "rounds": 30, "mana": 500}, "long": {"name": "長局", "target": 4500, "rounds": 50, "mana": 500}}
const EDGE := 0.12                                    # 高手電腦開局多拿的墨力＝目標總值的 12%（畫面上會寫明）
const RESTART := 250                                  # 破產後重新開始的墨力
var target := 2000
var max_round := 25
var start_mana := 500
var rng := RandomNumberGenerator.new()
var tiles: Array = []
var players: Array = []
var round_no := 1
var cur := 0
var over := false
var winner := -1
var view
var agents: Array = []
var stats := {"sold": 0, "broke": 0, "battles": 0, "taken": 0, "tolls": 0, "enemy": 0, "raid": 0, "turns": 0, "reach": 0}

const ROT := ["wood", "fire", "earth", "metal", "water"]
var gates: Array = []                                 # 印門格的編號
var rule := {}                                        # 本章機關，見 Story.CH
var bell_mul := 1.0                                   # 敲鐘累積的過路費倍率

## 由 Story 的字元地圖產生棋盤。畫心固定是 0 號；adj 是可以走的方向，nb 是相鄰（不分方向）
static func make_board(ch: Dictionary) -> Array:
	var KIND := {"C": "castle", "G": "gate", "S": "shrine", "F": "ferry"}; var EL := {"w": "wood", "f": "fire", "e": "earth", "m": "metal", "a": "water", "n": "none"}
	var cells := []; var mp: Array = ch["map"]; var fl: Array = ch.get("flag", [])
	for z in mp.size():
		for x in mp[z].length():
			var c: String = mp[z][x]
			if c == ".": continue
			var f := "."
			if z < fl.size() and x < fl[z].length(): f = fl[z][x]
			var t := {"id": 0, "gx": x, "gz": z, "kind": KIND.get(c, "land"), "elem": EL.get(c, "none"), "owner": -1, "cid": "", "hp": 0, "lv": 0, "adj": [], "nb": [], "x2": f == "x", "wall": f == "b", "stage": f == "s"}
			if c == "G": t["nm"] = _gname(x - (mp[0].length() - 1) / 2.0, z - (mp.size() - 1) / 2.0)
			if c == "C": cells.push_front(t)
			else: cells.append(t)
	var at := {}; var ns := 0
	for i in cells.size():
		cells[i]["id"] = i; at[Vector2i(cells[i]["gx"], cells[i]["gz"])] = i
		if cells[i]["stage"]: cells[i]["rot"] = ns; cells[i]["elem"] = ROT[ns % 5]; ns += 1
	var cut := {}
	for q in ch.get("cut", []): cut[[at[Vector2i(q[0][0], q[0][1])], at[Vector2i(q[1][0], q[1][1])]]] = true
	var link := func(a: int, b: int, one := false) -> void:
		cells[a]["adj"].append(b); cells[a]["nb"].append(b); cells[b]["nb"].append(a)
		if not one: cells[b]["adj"].append(a)
	for i in cells.size():
		for d in [Vector2i(1, 0), Vector2i(0, 1)]:
			var q: Vector2i = Vector2i(cells[i]["gx"], cells[i]["gz"]) + d
			if not at.has(q) or cut.has([i, at[q]]): continue
			# 單向馬道：中央橫列只能由西往東
			link.call(i, at[q], ch["rule"].get("oneway", false) and q.y == 2 and d.x == 1)
	for q in ch.get("link", []): link.call(at[Vector2i(q[0][0], q[0][1])], at[Vector2i(q[1][0], q[1][1])])
	return cells

## 印門名稱：依位置取一個字
static func gate_name(t: Dictionary) -> String: return t.get("nm", "")
static func _gname(x: float, z: float) -> String:      # x、z 是離棋盤中心的距離
	if absf(z) < 0.6: return "西" if x < 0 else ("東" if x > 0 else "中")
	if absf(x) < 0.6: return "北" if z < 0 else "南"
	return (("乾" if x < 0 else "艮") if z < 0 else ("坤" if x < 0 else "巽"))

func use_chapter(ch: Dictionary, story := true) -> void:
	chapter = ch; rule = ch["rule"]
	if story: target = ch["target"]; max_round = ch["rounds"]; start_mana = 500
var chapter: Dictionary = Story.CH[0]

func set_length(k: String) -> void:
	target = LENGTH[k]["target"]; max_round = LENGTH[k]["rounds"]; start_mana = LENGTH[k]["mana"]

func setup(view_, agents_: Array, deck_keys: Array, names: Array, chars: Array, seed_ := -1, teams := []) -> void:
	view = view_
	agents = agents_
	if seed_ >= 0: rng.seed = seed_
	else: rng.randomize()
	tiles = make_board(chapter); rule = chapter["rule"]; gates = tiles.filter(func(t): return t["kind"] == "gate").map(func(t): return t["id"]); bell_mul = 1.0
	players = []
	for i in agents.size():
		var deck: Array = []
		var src: Dictionary = Db.decks[deck_keys[i]]["cards"]
		for id in src:
			for k in int(src[id]): deck.append(id)
		_shuffle(deck)
		var p := {"i": i, "team": teams[i] if not teams.is_empty() else i, "name": names[i], "char": chars[i], "deck_key": deck_keys[i], "mana": start_mana + (int(target * float(chapter.get("edge", EDGE))) if agents[i].get("level") == 2 else 0), "hand": [], "deck": deck, "discard": [], "pos": 0, "prev": -1, "seals": {}, "laps": 0, "st": {"taken": 0, "maxtoll": 0, "chain": 0, "ke": 0, "sold": 0, "lv5": 0, "won": {}, "used": {}, "battles": 0}}
		players.append(p)
		for k in 5: _draw(p)
	for a in agents: a.m = self

func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]; a[i] = a[j]; a[j] = t

func _draw(p: Dictionary) -> String:
	if p["deck"].is_empty():
		p["deck"] = p["discard"].duplicate(); p["discard"].clear(); _shuffle(p["deck"])
	if p["deck"].is_empty(): return ""
	var id: String = p["deck"].pop_back()
	p["hand"].append(id)
	return id

func _use(p: Dictionary, idx: int, to_discard := true) -> String:
	var id: String = p["hand"][idx]
	p["st"]["used"][id] = true
	p["hand"].remove_at(idx)
	p["mana"] -= int(Db.cards[id]["cost"])
	if to_discard: p["discard"].append(id)
	return id

# ---------- 查詢 ----------
func lands_of(pi: int) -> Array:
	return tiles.filter(func(t): return t["owner"] == pi)

func chain(pi: int, elem: String) -> float:
	if elem == "none": return 1.0
	var n := 0
	for t in tiles:
		if t["owner"] == pi and t["elem"] == elem: n += 1
	return CHAIN[mini(n, 5)]

func toll(t: Dictionary) -> int:
	if t["owner"] < 0: return 0
	var v: float = VALUE[t["lv"]] * TOLL[t["lv"]] * chain(t["owner"], t["elem"])
	var C: Dictionary = Db.cards[t["cid"]]; var bonus: float = C.get("toll", 1.0) if C.get("toll_elem", t["elem"]) == t["elem"] else 1.0      # 藤鹿只在木地上才多收
	return int(round(v * bonus * (2.0 if t["x2"] else 1.0) * bell_mul / 5.0)) * 5

## 隊伍：一般對局每人一隊；聯手模式兩人同隊，總值與目標合併計算
func foe(a: int, b: int) -> bool: return players[a]["team"] != players[b]["team"]
func mates(pi: int) -> Array: return players.filter(func(q): return q["team"] == players[pi]["team"]).map(func(q): return q["i"])
func score(pi: int) -> int:
	var s := 0
	for k in mates(pi): s += total(k)
	return s
func goal(pi: int) -> int:                            # 聯手時兩人合計，門檻打八五折，不然常常拖到最後一輪
	var n := mates(pi).size(); return target if n == 1 else int(target * n * 0.85 / 50.0) * 50
func rank() -> Array:                                 # 依達成率由高到低
	var r := range(players.size()); r.sort_custom(func(a, b): var x := score(a) * goal(b); var y := score(b) * goal(a); return x > y or (x == y and (total(a) > total(b) or (total(a) == total(b) and a < b)))); return r
func total(pi: int) -> int:
	var s: float = players[pi]["mana"]
	for t in tiles:
		if t["owner"] == pi: s += VALUE[t["lv"]] * chain(pi, t["elem"])
	return int(s)

func up_cost(t: Dictionary, lv: int) -> int:
	var c: int = VALUE[lv] - VALUE[t["lv"]]
	return c / 2 if Db.cards[t["cid"]].get("cheap_up", false) else c

func elem_cost(t: Dictionary) -> int:
	return 40 + 40 * int(t["lv"])

func can_pay(p: Dictionary, id: String) -> bool:
	return p["mana"] >= int(Db.cards[id]["cost"])

func hand_of(p: Dictionary, type: String) -> Array:
	var r := []
	for i in p["hand"].size():
		if Db.cards[p["hand"][i]]["type"] == type and can_pay(p, p["hand"][i]): r.append(i)
	return r

func can_equip(cid: String, item: String) -> bool:
	return not (Db.cards[cid].get("no_weapon", false) and Db.cards[item]["kind"] == "weapon")

func spell_targets(p: Dictionary, id: String) -> Array:
	var f: String = Db.cards[id].get("target", "")
	return tiles.filter(func(t):
		match f:
			"enemy": return t["owner"] >= 0 and foe(p["i"], t["owner"])
			"own": return t["owner"] == p["i"] and t["elem"] != Db.cards[t["cid"]]["elem"] and Db.cards[t["cid"]]["elem"] != "none"
			"enemy_lv": return t["owner"] >= 0 and foe(p["i"], t["owner"]) and t["lv"] >= 2
		return false).map(func(t): return t["id"])

func spell_ok(p: Dictionary, id: String) -> bool:
	if not can_pay(p, id): return false
	if Db.cards[id].has("target"): return not spell_targets(p, id).is_empty()
	if Db.cards[id]["fx"] == "gate": return p["seals"].size() < gates.size()
	return true

# ---------- 暫存 ----------
## 每一回合開始前呼叫 mark；snap() 是這一刻的完整狀態（含牌堆順序與亂數），接回來骰子點數也一樣
var mark := Callable()
var resumed := false
const SNAP := 1                                        # 格式改變時加一，舊的暫存就不會被誤用
func snap() -> Dictionary:
	return {"v": SNAP, "ch": int(chapter["id"]), "target": target, "rounds": max_round, "round": round_no, "cur": cur, "bell": bell_mul, "stats": stats.duplicate(true), "seed": rng.seed, "state": rng.state,
		"tiles": tiles.map(func(t): return [t["owner"], t["cid"], t["hp"], t["lv"], t["elem"]]), "players": players.duplicate(true)}
## 能不能用：版本相同、棋盤格數相同、卡片都還在
static func snap_ok(d: Dictionary) -> bool:
	if d.get("v", 0) != SNAP or not d.has("players") or d.get("tiles", []).size() != make_board(Story.ch(d["ch"])).size(): return false
	for p in d["players"]:
		for id in p["hand"] + p["deck"] + p["discard"]: if not Db.cards.has(id): return false
	for q in d["tiles"]: if q[1] != "" and not Db.cards.has(q[1]): return false
	return true
func restore(d: Dictionary) -> void:                   # 在 setup() 之後呼叫
	target = d["target"]; max_round = d["rounds"]; round_no = d["round"]; cur = d["cur"]; bell_mul = d["bell"]; stats = d["stats"].duplicate(true); rng.seed = d["seed"]; rng.state = d["state"]
	for i in tiles.size(): var q: Array = d["tiles"][i]; tiles[i]["owner"] = q[0]; tiles[i]["cid"] = q[1]; tiles[i]["hp"] = q[2]; tiles[i]["lv"] = q[3]; tiles[i]["elem"] = q[4]
	players = d["players"].duplicate(true); resumed = true

# ---------- 主流程 ----------
func run() -> void:
	await view.match_start()
	while not over:
		if mark.is_valid(): mark.call(self)
		await _turn(players[cur])
		if over: break
		cur = (cur + 1) % players.size()
		if cur == 0:
			round_no += 1
			if round_no > max_round:
				over = true
				winner = rank()[0]
			else: await _round_event()
	await view.game_over(winner)

## 每輪開始時的章節機關
func _round_event() -> void:
	if rule.has("bell") and round_no % int(rule["bell"]) == 0:
		bell_mul += 0.25; await view.event("bell", "鐘聲響起，過路費變成 %d%%" % int(bell_mul * 100), gates)
	if rule.get("stage", false):
		var ids := []
		for t in tiles:
			if t["stage"]: t["elem"] = ROT[(int(t["rot"]) + round_no - 1) % 5]; ids.append(t["id"])
		await view.event("stage", "戲台換景", ids)
	if rule.has("fade"):
		var pool := tiles.filter(func(t): return t["kind"] == "land" and ((t["owner"] < 0 and t["elem"] != "none") or (t["owner"] >= 0 and t["lv"] >= 2 and Db.land_bonus(t["cid"], t["elem"], 1) < 10)))
		_shuffle(pool); var ids := []
		for t in pool.slice(0, int(rule["fade"])):
			if t["owner"] < 0: t["elem"] = "none"; t["lv"] = 0
			else: t["lv"] -= 1
			ids.append(t["id"])
		if not ids.is_empty(): await view.event("fade", "墨色正在褪去", ids)

func _turn(p: Dictionary) -> void:
	var me: int = p["i"]; stats["turns"] += 1
	var id := _draw(p)
	await view.turn_start(p, id)
	var mods := {"dice": 1, "fixed": 0}
	var s: Dictionary = await agents[me].choose_spell(p)
	var warped := false
	if s.has("i"): warped = await _cast(p, s, mods)
	var path: Array = []
	if not warped:
		var vals := []
		for k in mods["dice"]: vals.append(mods["fixed"] if mods["fixed"] > 0 else rng.randi_range(1, 6))
		var steps := 0
		for v in vals: steps += v
		await view.dice(p, vals)
		while steps > 0:
			var here: Dictionary = tiles[p["pos"]]
			var opt: Array = here["adj"].filter(func(a): return a != p["prev"])
			if opt.is_empty(): opt = here["adj"].duplicate()
			var to: int = opt[0]
			if opt.size() > 1: to = await agents[me].choose_dir(p, opt, steps)
			p["prev"] = p["pos"]; p["pos"] = to; steps -= 1
			path.append(to)
			await view.step(p, p["prev"], to, steps)
			await _pass(p, tiles[to])
			if over: return
	await _land(p, tiles[p["pos"]], path)
	while p["hand"].size() > HAND_MAX:
		var d: int = await agents[me].choose_discard(p)
		p["discard"].append(p["hand"][d]); p["hand"].remove_at(d)
	await view.turn_end(p)

func _pass(p: Dictionary, t: Dictionary) -> void:
	if t["kind"] == "gate" and not p["seals"].has(t["id"]):
		p["seals"][t["id"]] = true; p["mana"] += GATE_GAIN
		await view.gate(p, t, GATE_GAIN)
	elif t["kind"] == "castle":
		if p["seals"].size() >= gates.size():
			p["seals"].clear(); p["laps"] += 1
			var mine := lands_of(p["i"])
			var g: int = int(rule.get("lap", LAP_GAIN)) + LAP_PER_LAND * mine.size()
			p["mana"] += g
			for q in mine: q["hp"] = mini(int(Db.cards[q["cid"]]["hp"]), q["hp"] + LAP_HEAL)
			await view.lap(p, t, g)
		if score(p["i"]) >= goal(p["i"]):
			over = true; winner = p["i"]

func _cast(p: Dictionary, s: Dictionary, mods: Dictionary) -> bool:
	var id := _use(p, s["i"])
	var t = tiles[s["t"]] if s.has("t") else null
	await view.spell(p, id, t)
	match Db.cards[id]["fx"]:
		"double_dice": mods["dice"] = 2
		"choose_dice": mods["fixed"] = await agents[p["i"]].choose_dice(p)
		"draw2":
			for k in 2:
				var got := _draw(p)
				await view.drew(p, got)
		"gain":
			var g := 60 + round_no * 5
			p["mana"] += g; await view.gain(p, g, "納財")
		"bolt":
			t["hp"] -= 30
			await view.tile_hit(t, 30, "fire", t["hp"] <= 0)
			if t["hp"] <= 0: _clear(t)
			await view.tile_changed(t)
		"align": t["elem"] = Db.cards[t["cid"]]["elem"]; await view.tile_changed(t)
		"fade": t["lv"] -= 1; await view.tile_changed(t)
		"heal":
			for q in lands_of(p["i"]): q["hp"] = int(Db.cards[q["cid"]]["hp"])
			p["mana"] += 30; await view.gain(p, 30, "回春")
		"gate":
			var best := -1
			for g in gates:
				if not p["seals"].has(g): best = g if best < 0 else best
			p["prev"] = -1; p["pos"] = best
			await view.warp(p, tiles[best]); await _pass(p, tiles[best])
			return true
	return false

func _clear(t: Dictionary) -> void:
	if t["cid"] != "" and t["owner"] >= 0: players[t["owner"]]["discard"].append(t["cid"])
	t["owner"] = -1; t["cid"] = ""; t["hp"] = 0; t["lv"] = 0

func _place(p: Dictionary, t: Dictionary, id: String, hp: int) -> void:
	t["owner"] = p["i"]; t["cid"] = id; t["hp"] = hp; t["lv"] = maxi(1, t["lv"]); _note_chain(p)

func _note_chain(p: Dictionary) -> void:
	for e in ROT: p["st"]["chain"] = maxi(p["st"]["chain"], tiles.filter(func(t): return t["owner"] == p["i"] and t["elem"] == e).size())

func cmd_tiles(p: Dictionary, t: Dictionary, path: Array) -> Array:
	var all: bool = t["kind"] != "land"
	return tiles.filter(func(q): return q["owner"] == p["i"] and (all or q["id"] in path or q["id"] == t["id"])).map(func(q): return q["id"])

## 這回合路過的敵地：停下來之後可以派手上的神獸去攻打
func reach_tiles(p: Dictionary, t: Dictionary, path: Array) -> Array:
	return tiles.filter(func(q): return q["owner"] >= 0 and q["id"] in path and q["id"] != t["id"] and foe(p["i"], q["owner"])).map(func(q): return q["id"])
func can_reach(p: Dictionary, id: String) -> bool: return p["mana"] >= int(Db.cards[id]["cost"]) + REACH_COST

func _land(p: Dictionary, t: Dictionary, path: Array) -> void:
	var me: int = p["i"]
	if t["kind"] == "shrine":
		var g := 20 + 10 * round_no
		p["mana"] += g; await view.gain(p, g, "祠")
	if t["kind"] == "ferry":
		var docks := tiles.filter(func(q): return q["kind"] == "ferry" and q["id"] != t["id"]).map(func(q): return q["id"])
		var to: int = await agents[me].choose_ferry(p, docks) if not docks.is_empty() else -1
		if to >= 0:
			p["prev"] = -1; p["pos"] = to; t = tiles[to]; await view.warp(p, t, true)
	var mode := "special"
	if t["kind"] == "land": mode = "empty" if t["owner"] < 0 else ("own" if t["owner"] == me else ("enemy" if foe(me, t["owner"]) else "ally")); stats["enemy"] += 1 if mode == "enemy" else 0
	var c: Dictionary = await agents[me].choose_land(p, {"tile": t, "mode": mode, "cmd": [] if mode == "enemy" else cmd_tiles(p, t, path), "atk": [] if mode == "enemy" else reach_tiles(p, t, path)})
	match c["act"]:
		"summon":
			var id := _use(p, c["i"], false)
			_place(p, t, id, int(Db.cards[id]["hp"]))
			await view.summon(p, t)
			await _on_summon(p, id)
		"battle":
			var id := _use(p, c["i"], false)
			var far: bool = c.has("t") and c["t"] != t["id"]; var q: Dictionary = tiles[c["t"]] if far else t
			if far: p["mana"] -= REACH_COST; stats["reach"] += 1
			var won := await battle({"a": me, "d": q["owner"], "acid": id, "ahp": int(Db.cards[id]["hp"]), "tile": q, "from": null})
			if won: await _on_summon(p, id)
			elif not far and t["owner"] >= 0: await _pay(p, t)
		"pay": await _pay(p, t)
		"up", "elem", "swap", "move": await _command(p, c)

func _on_summon(p: Dictionary, id: String) -> void:
	var c: Dictionary = Db.cards[id]
	if c.has("gain"): p["mana"] += int(c["gain"]); await view.gain(p, int(c["gain"]), c["name"])
	if c.has("draw"): await view.drew(p, _draw(p))

func _command(p: Dictionary, c: Dictionary) -> void:
	var t: Dictionary = tiles[c["t"]]
	match c["act"]:
		"up":
			p["mana"] -= up_cost(t, c["lv"]); t["lv"] = c["lv"]; p["st"]["lv5"] = maxi(p["st"]["lv5"], c["lv"]); _note_chain(p); await view.level_up(p, t)
		"elem":
			p["mana"] -= elem_cost(t); t["elem"] = c["e"]; await view.tile_changed(t)
		"swap":
			var old: String = t["cid"]
			var id := _use(p, c["i"], false)
			p["hand"].append(old); t["cid"] = id; t["hp"] = int(Db.cards[id]["hp"])
			await view.summon(p, t); await _on_summon(p, id)
		"move":
			var to: Dictionary = tiles[c["to"]]
			if not Db.cards[t["cid"]].get("free_move", false): p["mana"] -= MOVE_COST
			var cid: String = t["cid"]; var hp: int = t["hp"]
			if to["owner"] < 0:
				t["owner"] = -1; t["cid"] = ""; t["hp"] = 0; t["lv"] = 0
				_place(p, to, cid, hp)
				await view.moved(p, t, to)
			else:
				stats["raid"] += 1; await battle({"a": p["i"], "d": to["owner"], "acid": cid, "ahp": hp, "tile": to, "from": t})

func _pay(p: Dictionary, t: Dictionary) -> void:
	var fee := toll(t)
	var o: Dictionary = players[t["owner"]]
	stats["tolls"] += fee
	# 1. 付得出來就直接付
	# 2. 付不出來：一塊一塊變賣土地（自己選），賣價＝土地價值，土地變回無主、神獸進棄牌堆
	while p["mana"] < fee:
		if lands_of(p["i"]).is_empty(): break
		var id: int = await agents[p["i"]].choose_sell(p, fee - p["mana"])
		var got: int = VALUE[tiles[id]["lv"]]
		p["mana"] += got; _clear(tiles[id]); stats["sold"] += 1; p["st"]["sold"] += 1
		await view.sold(p, tiles[id], got, maxi(0, fee - p["mana"]))
	var paid: int = mini(fee, p["mana"])
	p["mana"] -= paid; o["mana"] += paid; o["st"]["maxtoll"] = maxi(o["st"]["maxtoll"], paid)
	await view.toll(p, o, paid, t)
	if paid < fee:                # 3. 全賣光還不夠：有多少付多少，回畫心用 250 墨力重來，印章清空，不判輸
		p["mana"] = RESTART; p["seals"].clear(); p["pos"] = 0; p["prev"] = -1; stats["broke"] += 1
		await view.bankrupt(p)

# ---------- 戰鬥 ----------
## 依雙方卡片與法器算出戰鬥數值與加成說明
func calc(b: Dictionary) -> Dictionary:
	var t: Dictionary = b["tile"]
	var A: Dictionary = Db.cards[b["acid"]]; var D: Dictionary = Db.cards[t["cid"]]
	var ai: Dictionary = Db.cards.get(b.get("aitem", ""), {}); var di: Dictionary = Db.cards.get(b.get("ditem", ""), {})
	var r := {"an": [], "dn": []}
	r["ast"] = int(A["st"]) + int(A.get("atk_st", 0)) + int(ai.get("st", 0)); r["dst"] = int(D["st"]) + int(D.get("def_st", 0)) + int(di.get("st", 0))
	if ai.get("kind", "") == "weapon": r["ast"] += int(A.get("weapon_st", 0))
	if di.get("kind", "") == "weapon": r["dst"] += int(D.get("weapon_st", 0))
	r["ake"] = Db.KE.get(A["elem"], "") == D["elem"] or ai.get("force_ke", false); r["dke"] = Db.KE.get(D["elem"], "") == A["elem"] or di.get("force_ke", false)
	if r["ake"]: r["ast"] += KE_BONUS; r["an"].append("相剋 攻+%d" % KE_BONUS)
	if r["dke"]: r["dst"] += KE_BONUS; r["dn"].append("相剋 攻+%d" % KE_BONUS)
	r["ahp"] = int(b["ahp"]); r["dhp"] = int(t["hp"])
	r["aex"] = int(ai.get("hp", 0)) + (int(A.get("item_hp", 0)) if not ai.is_empty() else 0)
	r["dex"] = int(di.get("hp", 0)) + (int(D.get("item_hp", 0)) if not di.is_empty() else 0)
	r["land"] = Db.land_bonus(t["cid"], t["elem"], t["lv"]) + int(D.get("def_hp", 0)) + (int(rule.get("wall", 0)) if t["wall"] else 0)
	r["pierce"] = A.get("pierce", false) or ai.get("pierce", false)
	if r["land"] > 0: r["dn"].append("破防" if r["pierce"] else "地脈 命+%d" % r["land"])
	if r["pierce"]: r["land"] = 0
	r["aref"] = int(ai.get("reflect", 0)); r["dref"] = int(D.get("reflect", 0)) + int(di.get("reflect", 0))
	var af: bool = A.get("first", false) or ai.get("first", false)
	var df: bool = D.get("first", false) or D.get("def_first", false) or di.get("first", false)
	r["a_first"] = af or not df
	if af: r["an"].append("先手")
	if df and not af: r["dn"].append("先手")
	return r

## 純計算：回傳逐擊事件與結果（電腦思考時也用這個試算）
func resolve(b: Dictionary) -> Dictionary:
	var r := calc(b)
	var hp := {"a": r["ahp"], "d": r["dhp"]}
	var ex := {"a": r["aex"], "d": r["dex"] + r["land"]}
	var st := {"a": r["ast"], "d": r["dst"]}
	var rf := {"a": r["aref"], "d": r["dref"]}
	var cid := {"a": b["acid"], "d": b["tile"]["cid"]}
	var ev := []
	for who in (["a", "d"] if r["a_first"] else ["d", "a"]):
		if hp["a"] <= 0 or hp["d"] <= 0: break
		var foe: String = "d" if who == "a" else "a"
		var dmg: int = st[who]
		var soak: int = mini(ex[foe], dmg)
		ex[foe] -= soak; hp[foe] -= dmg - soak
		var back := 0
		if rf[foe] > 0:
			back = rf[foe]
			var s2: int = mini(ex[who], back)
			ex[who] -= s2; hp[who] -= back - s2
		if Db.cards[cid[who]].has("weaken"): st[foe] = maxi(0, st[foe] - int(Db.cards[cid[who]]["weaken"]))
		ev.append({"who": who, "dmg": dmg, "back": back, "a": maxi(0, hp["a"]) + ex["a"], "d": maxi(0, hp["d"]) + ex["d"], "a_dead": hp["a"] <= 0, "d_dead": hp["d"] <= 0, "ke": r["ake"] if who == "a" else r["dke"]})
	return {"r": r, "ev": ev, "a": hp["a"], "d": hp["d"], "win": hp["d"] <= 0 and hp["a"] > 0}

func battle(b: Dictionary) -> bool:
	stats["battles"] += 1
	var t: Dictionary = b["tile"]
	var P: Dictionary = players[b["a"]]; var Q: Dictionary = players[b["d"]]
	b["aitem"] = ""; b["ditem"] = ""
	await view.battle_begin(b)
	for side in ["a", "d"]:
		var q: Dictionary = P if side == "a" else Q
		var i: int = await agents[q["i"]].choose_item(q, b, side)
		if i >= 0: b[side + "item"] = _use(q, i)
		await view.battle_item(b, side)
	var res := resolve(b)
	await view.battle_fight(b, res)
	var acid: String = b["acid"]; var dcid: String = t["cid"]
	var full_a := int(Db.cards[acid]["hp"])
	if res["a"] > 0 and Db.cards[acid].get("regen", false): res["a"] = full_a
	if res["d"] > 0 and Db.cards[dcid].get("regen", false): res["d"] = int(Db.cards[dcid]["hp"])
	t["hp"] = maxi(0, res["d"]); P["st"]["battles"] += 1; Q["st"]["battles"] += 1
	for e in res["ev"]:
		if e["who"] == "a" and e["d_dead"]: P["st"]["won"][Db.cards[acid]["elem"]] = true; P["st"]["ke"] += 1 if e["ke"] else 0
		if e["who"] == "d" and e["a_dead"]: Q["st"]["won"][Db.cards[dcid]["elem"]] = true; Q["st"]["ke"] += 1 if e["ke"] else 0
	if res["d"] <= 0 and Db.cards[acid].has("steal") and res["a"] > 0:
		var g := mini(int(Db.cards[acid]["steal"]), maxi(0, Q["mana"])); Q["mana"] -= g; P["mana"] += g
	if res["a"] <= 0 and Db.cards[dcid].has("steal") and res["d"] > 0:
		var g := mini(int(Db.cards[dcid]["steal"]), maxi(0, P["mana"])); P["mana"] -= g; Q["mana"] += g
	var src = b["from"]
	if res["a"] <= 0:
		P["discard"].append(acid)
		if src != null: src["owner"] = -1; src["cid"] = ""; src["hp"] = 0; src["lv"] = 0
	elif not res["win"]:
		if src != null: src["hp"] = res["a"]
		else: P["hand"].append(acid)
	if res["d"] <= 0:
		var lv: int = t["lv"]
		_clear(t)
		if res["win"]:
			stats["taken"] += 1; P["st"]["taken"] += 1
			t["lv"] = lv; _place(P, t, acid, res["a"])
			if src != null: src["owner"] = -1; src["cid"] = ""; src["hp"] = 0; src["lv"] = 0
			if Db.cards[acid].has("splash"):
				for n in t["nb"]:
					var q: Dictionary = tiles[n]
					if q["owner"] == b["d"]:
						q["hp"] -= int(Db.cards[acid]["splash"])
						if q["hp"] <= 0: _clear(q)
	await view.battle_end(b, res)
	return res["win"]
