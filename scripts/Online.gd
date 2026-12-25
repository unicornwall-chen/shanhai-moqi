class_name Online
extends Node
## 連線對戰。兩邊用同一顆亂數種子跑同一份規則，只交換「每一個決定」：
## 每位真人的決定由自己的裝置送出，電腦對手的決定由房主算好後送出。
## 每則訊息都是完整狀態（我收到第幾個決定、從那裡開始的後續決定…），掉包、重複、重新連線都能自己對齊。
signal changed                          # 名單、設定或連線狀態有變
signal grew                             # 收到新的決定
signal begin(cfg: Dictionary)           # 開局
signal resync                           # 兩邊的紀錄對不起來，要從頭重播對齊

const OFFLINE_MS := 11000
var role := "h"                         # h 房主、g 好友
var code := ""
var sid := ""                           # 這個分頁的代號
var tp                                  # 傳輸：WebLink 或測試用的 Loop
var me := {"ch": "shenyan", "dk": "qinghe", "set": {}, "rdy": false}
var peer := {}
var seen := -999999
var log: Array = []
var cursor := 0
var cfg := {}
var ctl := 0                            # 我替對方代打到第幾個決定為止
var taken := false                      # 正在替離線的對方代打
var goal_n := 0                         # 重新連回來時，要先重播到第幾個決定
var last_gid := ""
var sums := {}                          # 每一手的局面摘要，用來檢查兩邊是否一致
var bad := 0
var _dirty := 0.0
var _beat := 0.0
var _hb := 0
var full := false                       # 房間已有兩個人

func _init(r: String, c: String, link) -> void:
	role = r; code = c; tp = link; sid = "%08x" % (randi() ^ Time.get_ticks_usec())
	me["ch"] = "shenyan" if r == "h" else "qinghe"
func now() -> int: return Time.get_ticks_msec()
func alive() -> bool: return not peer.is_empty() and now() - seen < OFFLINE_MS
func seat() -> int: return 0 if role == "h" else 1
func in_game() -> bool: return not cfg.is_empty()

## 整數經過 JSON 會變成小數，統一轉回來，兩邊的紀錄才會一模一樣
static func norm(v):
	if v is float and v == floorf(v): return int(v)
	if v is Array: return v.map(func(x): return norm(x))
	if v is Dictionary:
		var r := {}
		for k in v: r[k] = norm(v[k])
		return r
	return v
static func dig(v) -> int: return JSON.stringify(v).hash()

func start(c: Dictionary, upto := 0) -> void:                       # 房主按下開始，或收到對方的開局設定
	cfg = norm(c); log = []; cursor = 0; ctl = 0; taken = false; sums = {}; goal_n = upto; bad = 0; touch(); begin.emit(cfg)
func quit_game() -> void:
	if in_game(): last_gid = cfg["gid"]
	cfg = {}; log = []; cursor = 0; taken = false; me["rdy"] = false; touch(); changed.emit()
func close() -> void:
	tp.shut(); queue_free()
func touch() -> void: _dirty = maxf(_dirty, 0.001)

func _process(dt: float) -> void:
	var real := dt / maxf(Engine.time_scale, 0.01)
	for t in tp.take(): _got(t)
	_beat += real
	if _dirty > 0.0: _dirty += real
	if _dirty > 0.05 or _beat > 2.5: _send()
	if tp.state != _st: _st = tp.state; changed.emit()
	var a := alive()
	if a != _was: _was = a; changed.emit(); grew.emit()
var _was := false
var _st := ""

## 電腦對手：依地圖排出場順序，避開兩位玩家選的角色
const FOES := {11: ["yuepan", "helian", "lumingjin", "zhiyuan"], 12: ["helian", "yuepan", "zhiyuan", "guimo"], 13: ["lanyin", "lumingjin", "helian", "guimo"], 14: ["zhiyuan", "guimo", "wumian", "lumingjin"]}
const LEN := [["短局", 0.7, 12], ["標準", 1.0, 18], ["長局", 1.4, 26]]
static func foes(set_: Dictionary, a: String, b: String) -> Array:
	var r: Array = FOES[int(set_["map"])].filter(func(x): return x != a and x != b); return r.slice(0, 2 if set_["coop"] else int(set_["ai"]))
func make_cfg() -> Dictionary:
	var s: Dictionary = me["set"]; var f := foes(s, me["ch"], peer["ch"]); var C := Story.ch(s["map"]); var L: Array = LEN[s["len"]]
	return {"gid": "%08x" % randi(), "seed": randi() % 1000000000, "map": s["map"], "lvl": s["lvl"], "target": int(round(C["target"] * L[1] / 50.0)) * 50, "rounds": L[2], "teams": [0, 0, 1, 1] if s["coop"] else [], "ch": [me["ch"], peer["ch"]] + f, "dk": [me["dk"], peer["dk"]] + f}
func can_start() -> bool: return role == "h" and alive() and not in_game() and peer.get("gid", "") == "" and peer.get("ch", "") != me["ch"]
## 離開結算前，先確定對方已經收到最後幾個決定
func drain() -> void:
	var t := now()
	while alive() and in_game() and peer.get("gid", "") == cfg["gid"] and int(peer.get("n", 0)) < log.size() and now() - t < 6000: await get_tree().process_frame

func _send() -> void:
	_dirty = 0.0; _beat = 0.0; _hb += 1
	var from: int = clampi(int(peer.get("n", 0)), 0, log.size()) if peer.get("gid", "") == cfg.get("gid", "-") else 0
	var s := {"r": role, "id": sid, "ch": me["ch"], "dk": me["dk"], "rdy": me["rdy"], "hb": _hb, "gid": cfg.get("gid", ""), "to": peer.get("id", "")}
	if role == "h": s["set"] = me["set"]
	if in_game():
		s["cfg"] = cfg; s["n"] = log.size(); s["f"] = from; s["ctl"] = ctl; s["ck"] = [from, dig(log.slice(0, from))]
		if not sums.is_empty(): var k: int = sums.keys()[-1]; s["st"] = [k, sums[k]]
		var e := []; var size := JSON.stringify(s).length()
		for i in range(from, log.size()):
			size += JSON.stringify(log[i]).length() + 1
			if size > 3300: break
			e.append(log[i])
		s["e"] = e
		if from + e.size() < log.size(): _dirty = 0.001 if tp.quick else 0.0          # 一次塞不完，對方確認後再送下一段
	tp.send(s)

func _got(d) -> void:
	if not d is Dictionary or not d.has("r"): return
	d = norm(d)
	if d["r"] == role:
		if d.get("id", "") != sid and role == "g" and alive() and peer.get("to", "") != sid and peer.get("to", "") != "": full = true; changed.emit()
		return
	if not peer.is_empty() and now() - seen < 5000 and peer.get("id", "") != d.get("id", ""): return          # 已經和別人配對
	var was_dead := not alive(); var old := peer; peer = d; seen = now()
	if d.get("to", "") != "" and d["to"] != sid and role == "g": full = true; changed.emit(); return
	full = false
	if was_dead and taken: taken = false; ctl = log.size(); touch()              # 對方回來了：之後的決定交還
	if d.has("cfg") and not in_game() and d["cfg"].get("gid", "") != last_gid and d["gid"] != "":
		if role == "g" or d["n"] > 0:                                               # 好友收到開局；或房主重新整理後從好友那裡接回來
			start(d["cfg"], d["n"])
	if in_game() and d["gid"] == cfg["gid"]:
		var ck: Array = d["ck"]
		if ck[0] <= log.size() and ck[0] > 0 and dig(log.slice(0, ck[0])) != ck[1]: _clash(); return
		var f: int = d["f"]; var add := false
		for i in d["e"].size():
			var k: int = f + i
			if k == log.size(): log.append(d["e"][i]); add = true
			elif k < log.size() and dig(log[k]) != dig(d["e"][i]): _clash(); return
		if add: touch(); grew.emit()
		if d.has("st") and sums.has(d["st"][0]) and sums[d["st"][0]] != d["st"][1]: _clash(); return
		if d["n"] < log.size() or old.get("n", 0) != d["n"]: touch()
	if was_dead or JSON.stringify([old.get("ch"), old.get("dk"), old.get("set"), old.get("gid"), old.get("rdy")]) != JSON.stringify([d.get("ch"), d.get("dk"), d.get("set"), d.get("gid"), d.get("rdy")]): touch(); changed.emit()
	if was_dead: grew.emit()

## 兩邊紀錄不同（例如斷線時兩邊都讓電腦代打）：以房主為準，好友從頭重播
func _clash() -> void:
	if role == "h" or bad >= 3: return
	bad += 1; log = []; cursor = 0; ctl = 0; taken = false; sums = {}; goal_n = int(peer.get("n", 0)); touch(); resync.emit()

func drives(s: int, k: int) -> bool:                       # 第 k 個決定是不是由我這台產生
	if in_game() and peer.get("gid", "") == cfg["gid"] and k < int(peer.get("ctl", 0)): return false
	return taken or s == seat() or (s >= 2 and role == "h")
func put(v):
	v = norm(v)
	if v is Dictionary: v.erase("v")            # 電腦估分用的小數，傳輸後會有誤差，不記錄
	log.append(v); cursor += 1; touch(); return v
func takeover() -> void:
	if alive(): return
	taken = true; grew.emit()
func note(turn: int, h: int) -> void: sums[turn] = h; if sums.size() > 6: sums.erase(sums.keys()[0])

## 一個座位：真人、電腦或遠端玩家都用同一種介面，差別只在決定由誰產生
class Seat:
	extends RefCounted
	var net: Online
	var i := 0
	var level := -1                     # 只給電腦座位用（高手開局多拿墨力）
	var inner                           # Human 或 AIAgent
	var sub: AIAgent                    # 對方離線時代打
	var idle := Callable()              # 等待對方時通知畫面
	var live := Callable()              # 重播追上進度、要切回正常畫面時呼叫
	var gone := false
	var m: Match:
		set(v):
			m = v; gone = v == null; sub.m = v
			if inner: inner.m = v
	func _init(n: Online, k: int, inn, lv := -1) -> void:
		net = n; i = k; inner = inn; level = lv; sub = AIAgent.new(); sub.level = 1; sub.own = RandomNumberGenerator.new(); sub.own.randomize()
	func ask(fn: String, args: Array):
		var tick := net.log          # 重新對齊會換一份紀錄，舊的對局就此停下
		while true:
			if gone or not is_same(tick, net.log): await Signal(net, "never"); return null
			if net.cursor < net.log.size():
				var v = net.log[net.cursor]; net.cursor += 1
				if v is Dictionary or v is Array: return v.duplicate(true)
				return v
			if net.log.size() >= net.goal_n:
				if live.is_valid(): await live.call()
				if net.drives(i, net.cursor):
					var who = inner if inner and (inner is AIAgent or not net.taken or i == net.seat()) else sub
					var k := net.cursor; var v = await who.callv(fn, args)
					if gone or not is_same(tick, net.log): await Signal(net, "never"); return null
					if net.log.size() > k: continue          # 這段時間已經收到這個決定
					v = net.put(v); return v.duplicate(true) if v is Dictionary or v is Array else v
				if idle.is_valid(): idle.call(i, true)
			await net.grew
			if idle.is_valid(): idle.call(i, false)
	func choose_spell(p): return await ask("choose_spell", [p])
	func choose_dice(p): return await ask("choose_dice", [p])
	func choose_dir(p, o, s): return await ask("choose_dir", [p, o, s])
	func choose_land(p, c): return await ask("choose_land", [p, c])
	func choose_item(p, b, s): return await ask("choose_item", [p, b, s])
	func choose_sell(p, s): return await ask("choose_sell", [p, s])
	func choose_ferry(p, d): return await ask("choose_ferry", [p, d])
	func choose_discard(p): return await ask("choose_discard", [p])
signal never                            # 永遠不會發出：讓作廢的對局停在原地

## 建立兩邊完全相同的對局。human 是這台裝置的真人（或測試用的電腦）
static func build(net: Online, view, human) -> Match:
	var c: Dictionary = net.cfg; var m := Match.new(); m.use_chapter(Story.ch(c["map"])); m.target = c["target"]; m.max_round = c["rounds"]
	var ag := []
	for i in c["ch"].size():
		var inn = human if i == net.seat() else null; var lv := -1
		if i >= 2: inn = AIAgent.new(); inn.level = c["lvl"]; inn.own = RandomNumberGenerator.new(); inn.own.randomize(); lv = c["lvl"]
		ag.append(Seat.new(net, i, inn, lv))
	m.setup(view, ag, c["dk"], c["ch"].map(func(x): return Story.WHO[x]), c["ch"], c["seed"], c["teams"])
	return m
static func digest(m: Match) -> int:
	return dig([m.round_no, m.cur, m.players.map(func(p): return [p["mana"], p["pos"], p["hand"], p["laps"]]), m.tiles.map(func(t): return [t["owner"], t["cid"], t["lv"], t["hp"], t["elem"]])])

## 網頁傳輸：實際連線在 web/net.js（在 Claude 頁面用房間功能，其他網站用 WebRTC）
class WebLink:
	var quick := false
	var state := "idle"                 # connecting、open、lost、taken、none
	var kind := ""
	func _init(c: String, r: String) -> void:
		if OS.has_feature("web"): JavaScriptBridge.eval("window.shNet&&shNet.open(%s,%s)" % [JSON.stringify(c), JSON.stringify(r)])
		else: state = "none"
	func send(d: Dictionary) -> void:
		if OS.has_feature("web"): JavaScriptBridge.eval("window.shNet&&shNet.send(%s)" % JSON.stringify(JSON.stringify(d)))
	func take() -> Array:
		if not OS.has_feature("web"): return []
		var r = JavaScriptBridge.eval("window.shNet?shNet.poll():''")
		if not r is String or r == "": return []
		var d = JSON.parse_string(r)
		if not d is Dictionary: return []
		state = d["s"]; kind = d["k"]; return d["m"]
	func shut() -> void: if OS.has_feature("web"): JavaScriptBridge.eval("window.shNet&&shNet.close()")
## 測試傳輸：同一個程式裡兩邊互傳，會延遲、會掉包、可以拔線
class Loop:
	var quick := true
	var state := "open"
	var kind := "loop"
	var other: Loop
	var q: Array = []
	var cut := false
	var drop := 0.0
	func send(d: Dictionary) -> void:
		if cut or other == null or other.cut or randf() < drop: return
		other.q.append([Time.get_ticks_msec() + randi_range(0, 12), JSON.stringify(d)])
	func take() -> Array:
		var r := []; var t := Time.get_ticks_msec()
		while not q.is_empty() and q[0][0] <= t: r.append(JSON.parse_string(q.pop_front()[1]))
		return r
	func shut() -> void: cut = true
