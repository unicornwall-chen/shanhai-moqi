class_name AIAgent
extends RefCounted
## 電腦對手。level：0 入門、1 普通、2 高手。都不偷看手牌、不改骰子；高手另有公開的開局優勢（見 Match.EDGE）
var level := 1
static var K := {"keep": 0.77, "base": 79.0, "toll": 0.05, "risk": 1.71, "foe": 0.83, "reach": 2.8, "min": 6.5}
var m: Match
var reserve := 60
var own: RandomNumberGenerator            # 連線時電腦用自己的亂數，避免兩邊的骰子順序跑掉
func _r() -> RandomNumberGenerator: return own if own else m.rng

func choose_spell(p: Dictionary) -> Dictionary:
	if level == 0 and _r().randf() < 0.6: return {}
	for i in p["hand"].size():
		var id: String = p["hand"][i]
		if Db.cards[id]["type"] != "spell" or not m.spell_ok(p, id): continue
		var rest: int = p["mana"] - int(Db.cards[id]["cost"])
		var ts := m.spell_targets(p, id)
		match Db.cards[id]["fx"]:
			"gain": return {"i": i}
			"draw2":
				if p["hand"].size() <= 5 and rest >= 60: return {"i": i}
			"heal":
				if rest >= 40: return {"i": i}
			"double_dice":
				if rest >= 100 and _r().randf() < 0.45: return {"i": i}
			"choose_dice":
				if rest >= 100 and (_worst_ahead(p) > 90 or (level == 2 and _home(p) and _dist(p["pos"], 0, p["prev"]) <= 6)): return {"i": i}
			"gate":
				if rest >= 120 and p["seals"].size() == m.gates.size() - 1: return {"i": i}
			"bolt":
				ts = ts.filter(func(t): return m.tiles[t]["hp"] <= 30 and m.tiles[t]["lv"] >= 1)
				if not ts.is_empty() and rest >= 60: return {"i": i, "t": _top(ts)}
			"align":
				if level == 2:
					var bt := -1; var bv := 20.0
					for t in ts:
						var v := _try(p, m.tiles[t], {"elem": Db.cards[m.tiles[t]["cid"]]["elem"]}, 60)
						if v > bv: bv = v; bt = t
					if bt >= 0 and rest >= 30: return {"i": i, "t": bt}
					continue
				ts = ts.filter(func(t): return m.tiles[t]["lv"] >= 2 or m.chain(p["i"], Db.cards[m.tiles[t]["cid"]]["elem"]) >= 1.2)
				if not ts.is_empty() and rest >= 80: return {"i": i, "t": _top(ts)}
			"fade":
				ts = ts.filter(func(t): return m.tiles[t]["lv"] >= (2 if level == 2 else 3))
				if not ts.is_empty() and rest >= 80: return {"i": i, "t": _top(ts)}
	return {}

## 總值已達標、該回畫心收官
func _home(p: Dictionary) -> bool: return level > 0 and m.score(p["i"]) >= m.goal(p["i"])

func _top(ts: Array) -> int:
	ts.sort_custom(func(a, b): return m.tiles[a]["lv"] > m.tiles[b]["lv"])
	return ts[0]

func _ends(pos: int, prev: int, steps: int) -> Array:
	if steps == 0: return [pos]
	var r := []
	for a in m.tiles[pos]["adj"]:
		if a != prev: r.append_array(_ends(a, pos, steps - 1))
	return r

func _score(p: Dictionary, t: Dictionary) -> float:
	if _home(p) and t["id"] == 0: return 900.0
	if t["kind"] != "land": return 25.0
	if t["owner"] < 0: return 40.0 if not m.hand_of(p, "creature").is_empty() else 5.0
	if t["owner"] == p["i"]: return 30.0
	if not m.foe(p["i"], t["owner"]): return 20.0
	return -float(m.toll(t))

func _worst_ahead(p: Dictionary) -> float:
	var w := 0.0
	for s in range(1, 7):
		for e in _ends(p["pos"], p["prev"], s): w = maxf(w, -_score(p, m.tiles[e]))
	return w

func choose_dice(p: Dictionary) -> int:
	var best := 1; var bs := -1e9
	for s in range(1, 7):
		for e in _ends(p["pos"], p["prev"], s):
			var v := _score(p, m.tiles[e])
			if v > bs: bs = v; best = s
	return best

func choose_dir(p: Dictionary, opts: Array, steps: int) -> int:
	if level == 0 and _r().randf() < 0.5: return opts[_r().randi_range(0, opts.size() - 1)]
	var best: int = opts[0]; var bs := -1e9
	for o in opts:
		var v := 0.0; var es := _ends(o, p["pos"], steps - 1)
		for e in es: v += _score(p, m.tiles[e]) / es.size()
		# 還缺的印門方向加分
		for g in m.gates:
			if not p["seals"].has(g): v += 120.0 / (4.0 + _dist(o, g, p["pos"]))
		if _home(p): v += 2500.0 / (2.0 + _dist(o, 0, p["pos"]))
		if p["seals"].size() >= m.gates.size(): v += 200.0 / (3.0 + _dist(o, 0, p["pos"]))
		if v > bs: bs = v; best = o
	return best

func _dist(from: int, to: int, ban: int) -> int:
	var q := [from]; var d := {from: 0}
	while not q.is_empty():
		var x: int = q.pop_front()
		if x == to: return d[x]
		for a in m.tiles[x]["adj"]:
			if not d.has(a) and not (x == from and a == ban): d[a] = d[x] + 1; q.append(a)
	return 30

func choose_land(p: Dictionary, c: Dictionary) -> Dictionary:
	var t: Dictionary = c["tile"]
	if c["mode"] == "enemy": return _attack(p, t)
	var far := _reach(p, c.get("atk", []))
	if c["mode"] == "empty":
		var best := -1; var bs := -1e9
		for i in m.hand_of(p, "creature"):
			var cd: Dictionary = Db.cards[p["hand"][i]]
			var v := float(Db.land_bonus(cd["id"], t["elem"], 2)) * 2.0 + float(cd["hp"]) * 0.5 - float(cd["cost"]) * 0.35
			if p["mana"] - int(cd["cost"]) < 40: v -= 60
			if level == 0: v = _r().randf() * 100.0 - 20.0
			if level == 2: v = _try(p, t, {"owner": p["i"], "cid": cd["id"], "hp": int(cd["hp"]), "lv": maxi(1, t["lv"])}, int(cd["cost"])) - (30.0 if p["mana"] - int(cd["cost"]) < 20 else 0.0)
			if v > bs: bs = v; best = i
		if not far.is_empty() and far["v"] > (bs if level == 2 else 55.0): return far
		if best >= 0 and bs > (0.0 if level == 2 else -40.0): return {"act": "summon", "i": best}
	var dev := _develop(p, c["cmd"])
	if not far.is_empty() and (level < 2 or far["v"] * K["reach"] > dev.get("v", 0.0)): return far
	return dev

## 路過的敵地裡，挑最划算、打得下來的一塊
func _reach(p: Dictionary, ids: Array) -> Dictionary:
	if level == 0 and _r().randf() < 0.55: return {}
	var best := {}; var bs: float = K["min"] if level == 2 else 20.0
	for id in ids:
		var r := _plan(p, m.tiles[id], 0, Match.REACH_COST)
		if r["i"] >= 0 and r["v"] > bs: bs = r["v"]; best = {"act": "battle", "i": r["i"], "t": id, "v": r["v"]}
	return best

func _develop(p: Dictionary, ts: Array) -> Dictionary:
	if level == 2: return _pro_develop(p, ts)
	if level == 0 and _r().randf() < 0.4: return {"act": "pass"}
	if level == 1:
		var rd := _raid(p, ts)
		if rd.get("v", 0.0) > 60.0: return rd
	var best := {}; var bs := 0.0
	var keep := reserve + int(_worst_ahead(p) * 0.6)
	for id in ts:
		var t: Dictionary = m.tiles[id]
		for lv in range(t["lv"] + 1, 6 if level > 0 else 4):
			var cost := m.up_cost(t, lv)
			if p["mana"] - cost < keep: break
			var match_: bool = Db.land_bonus(t["cid"], t["elem"], 1) > 0
			var v: float = (Match.VALUE[lv] - Match.VALUE[t["lv"]]) * m.chain(p["i"], t["elem"]) * (1.0 if match_ else 0.45) / float(maxi(cost, 1)) * 100.0 + lv * 8.0
			if v > bs: bs = v; best = {"act": "up", "t": id, "lv": lv}
		var ce: String = Db.cards[t["cid"]]["elem"]
		if ce != "none" and ce != t["elem"] and p["mana"] - m.elem_cost(t) >= keep + 60 and m.chain(p["i"], ce) >= 1.2 and bs < 70:
			bs = 70; best = {"act": "elem", "t": id, "e": ce}
	return best if not best.is_empty() else {"act": "pass"}

## 盤面評價：自己的總值＋預期過路費收入－土地被搶的風險，減去對手的同一套
func _eval(pi: int) -> float:
	var s := float(m.total(pi)) * 1.0
	for t in m.tiles:
		if t["owner"] != pi: continue
		s += m.toll(t) * K["toll"] + 14.0
		s -= Match.VALUE[t["lv"]] * m.chain(pi, t["elem"]) * (1.0 - _hold(m.players[pi], t, t["lv"])) * (0.10 + 0.06 * t["lv"]) * K["risk"]
	return s
## 暫時改動一塊地，算出評價差，再還原
func _rival(pi: int) -> float:             # 威脅最大的對手
	var b := 0.0
	for q in m.players: if m.foe(pi, q["i"]): b = maxf(b, _eval(q["i"]))
	return b
func _try(p: Dictionary, t: Dictionary, chg: Dictionary, cost: int) -> float:
	var pi: int = p["i"]; var a: float = _eval(pi) - _rival(pi) * K["foe"]; var old := t.duplicate()
	for k in chg: t[k] = chg[k]
	p["mana"] -= cost
	var b: float = _eval(pi) - _rival(pi) * K["foe"]
	p["mana"] += cost
	for k in chg: t[k] = old[k]
	return b - a

func _pro_develop(p: Dictionary, ts: Array) -> Dictionary:
	var best := {"act": "pass"}; var bs := 4.0; var keep := int(K["base"] + _mean_ahead(p) * K["keep"])
	var need: int = m.goal(p["i"]) - m.score(p["i"])
	for id in ts:
		var t: Dictionary = m.tiles[id]
		for lv in range(t["lv"] + 1, 6):
			var c := m.up_cost(t, lv)
			if p["mana"] - c < keep: break
			var v := _try(p, t, {"lv": lv}, c)
			if v > bs: bs = v; best = {"act": "up", "t": id, "lv": lv}
		for e in Db.ELEMS:
			if e == t["elem"] or p["mana"] - m.elem_cost(t) < keep: continue
			var v := _try(p, t, {"elem": e}, m.elem_cost(t))
			if v > bs: bs = v; best = {"act": "elem", "t": id, "e": e}
		for i in m.hand_of(p, "creature"):                 # 換上更會守這塊地的神獸
			var cd: Dictionary = Db.cards[p["hand"][i]]
			if p["mana"] - int(cd["cost"]) < keep or t["lv"] < 2: continue
			var v := _try(p, t, {"cid": cd["id"], "hp": int(cd["hp"])}, int(cd["cost"]))
			if v > bs: bs = v; best = {"act": "swap", "t": id, "i": i}
	var r := _raid(p, ts)
	best["v"] = bs if best["act"] != "pass" else 0.0
	if r.get("v", 0.0) * 1.2 > bs: best = r
	if need < 0: return best if best["act"] == "move" else {"act": "pass"}
	return best

func _mean_ahead(p: Dictionary) -> float:
	var s := 0.0; var n := 0
	for k in range(1, 7):
		for e in _ends(p["pos"], p["prev"], k): s += maxf(0.0, -_score(p, m.tiles[e])); n += 1
	return s / maxi(n, 1)

## 這塊地守得住的把握（0～1）：拿常見攻擊力去試
func _hold(p: Dictionary, t: Dictionary, lv: int) -> float:
	var c: Dictionary = Db.cards[t["cid"]]
	var hp: int = t["hp"] + Db.land_bonus(t["cid"], t["elem"], lv) + int(c.get("def_hp", 0)) + (int(m.rule.get("wall", 0)) if t["wall"] else 0)
	if not m.hand_of(p, "item").is_empty(): hp += 20
	return clampf((hp - 30) / 70.0, 0.0, 1.0)

## 勝算：對手可能拿出 +20 或 +40 的護具
func _odds(b: Dictionary) -> float:
	var foe: Dictionary = m.players[b["tile"]["owner"]]
	if not m.resolve(b)["win"]: return 0.0
	var w := 0.6
	for q in [["I5", 0.22], ["I6", 0.18]]:
		var c := b.duplicate(); c["ditem"] = q[0]
		if foe["mana"] < 40 or m.resolve(c)["win"]: w += q[1]
	return w

## 高手專用：用場上的神獸去打相鄰的敵地
func _raid(p: Dictionary, ts: Array) -> Dictionary:
	var best := {}; var bs := 0.0
	for id in ts:
		var t: Dictionary = m.tiles[id]; var c: Dictionary = Db.cards[t["cid"]]
		var cost := 0 if c.get("free_move", false) else Match.MOVE_COST
		if c.get("immobile", false) or p["mana"] < cost + 40: continue
		for n in t["nb"]:
			var q: Dictionary = m.tiles[n]
			if q["kind"] != "land" or q["owner"] < 0 or not m.foe(p["i"], q["owner"]) or Match.VALUE[q["lv"]] <= Match.VALUE[t["lv"]]: continue
			var w := _odds({"acid": t["cid"], "ahp": t["hp"], "tile": q, "aitem": "", "ditem": ""})
			var v: float = w * (Match.VALUE[q["lv"]] * 2.0) - Match.VALUE[t["lv"]] - cost
			if w >= 0.6 and v > bs: bs = v; best = {"act": "move", "t": id, "to": n, "v": v}
	return best

func _attack(p: Dictionary, t: Dictionary) -> Dictionary:
	if level == 0 and _r().randf() < 0.45 and m.toll(t) <= p["mana"]: return {"act": "pay"}
	var r := _plan(p, t, m.toll(t), 0)
	return {"act": "battle", "i": r["i"]} if r["i"] >= 0 else {"act": "pay"}

## 用手牌攻打一塊地的最佳打法：i 是手牌位置（-1 表示不划算），v 是估計獲利
func _plan(p: Dictionary, t: Dictionary, fee: int, extra: int) -> Dictionary:
	var best := -1; var bs := 0.0
	var foe: Dictionary = m.players[t["owner"]]
	for i in m.hand_of(p, "creature"):
		var id: String = p["hand"][i]
		if p["mana"] < int(Db.cards[id]["cost"]) + extra: continue
		var plan := _best_item(p, {"acid": id, "ahp": int(Db.cards[id]["hp"]), "tile": t, "aitem": "", "ditem": ""}, "a", int(Db.cards[id]["cost"]) + extra)
		if not plan["win"]: continue
		var cost := int(Db.cards[id]["cost"]) + int(plan["cost"]) + extra
		var gain: float = Match.VALUE[t["lv"]] * 1.4 + fee * 1.0 - cost
		if foe["mana"] >= 40: gain *= 0.75
		if level == 2:
			var b := {"acid": id, "ahp": int(Db.cards[id]["hp"]), "tile": t, "aitem": p["hand"][plan["i"]] if plan["i"] >= 0 else "", "ditem": ""}
			var w := _odds(b); gain = w * (_try(p, t, {"owner": p["i"], "cid": id, "hp": int(Db.cards[id]["hp"])}, 0) + fee) - cost - (1.0 - w) * 25.0
		if gain > bs: bs = gain; best = i
	return {"i": best, "v": bs}

func _best_item(p: Dictionary, b: Dictionary, side: String, spent := 0) -> Dictionary:
	var base := m.resolve(b)
	var ok := func(r): return r["win"] if side == "a" else (r["d"] > 0)
	if ok.call(base): return {"win": true, "i": -1, "cost": 0}
	var best := {"win": false, "i": -1, "cost": 0}
	var cid: String = b["acid"] if side == "a" else b["tile"]["cid"]
	for i in m.hand_of(p, "item"):
		var id: String = p["hand"][i]; var cost := int(Db.cards[id]["cost"])
		if cost + spent > p["mana"] or not m.can_equip(cid, id): continue
		var c := b.duplicate(); c[side + "item"] = id
		if ok.call(m.resolve(c)) and (not best["win"] or cost < best["cost"]): best = {"win": true, "i": i, "cost": cost}
	return best

func choose_item(p: Dictionary, b: Dictionary, side: String) -> int:
	if level == 0 and side == "d" and _r().randf() < 0.6: return -1
	if level == 2 and side == "a":        # 對手下一手才出法器：先挑能扛住護具的打法
		var bw := _odds(b); var bi := -1
		for i in m.hand_of(p, "item"):
			if not m.can_equip(b["acid"], p["hand"][i]): continue
			var c := b.duplicate(); c["aitem"] = p["hand"][i]
			var w := _odds(c) - int(Db.cards[p["hand"][i]]["cost"]) / 400.0
			if w > bw + 0.05: bw = w; bi = i
		return bi
	return _best_item(p, b, side)["i"]

func choose_discard(p: Dictionary) -> int:
	var w := 0; var ws := -1e9
	for i in p["hand"].size():
		var v := float(Db.cards[p["hand"][i]]["cost"]) + (30.0 if p["hand"].count(p["hand"][i]) > 1 else 0.0)
		if v > ws: ws = v; w = i
	return w

## 付不出錢時賣哪一塊：剛好補得上缺口、損失最小的那塊
func choose_sell(p: Dictionary, short: int) -> int:
	var l := m.lands_of(p["i"]); l.sort_custom(func(a, b): return Match.VALUE[a["lv"]] < Match.VALUE[b["lv"]])
	if level > 0:
		for t in l: if Match.VALUE[t["lv"]] >= short: return t["id"]
		return l[-1]["id"]
	return l[0]["id"]

## 渡口：往還沒蓋印的印門（或該回的畫心）最近的那座渡口去
func choose_ferry(p: Dictionary, docks: Array) -> int:
	var goals: Array = m.gates.filter(func(g): return not p["seals"].has(g))
	if goals.is_empty() or _home(p): goals = [0]
	var near := func(a: int) -> int: return goals.map(func(g): return _dist(a, g, -1)).min()
	var best := -1; var bd: int = near.call(p["pos"]) - 1
	for d in docks:
		if near.call(d) < bd: bd = near.call(d); best = d
	return best
