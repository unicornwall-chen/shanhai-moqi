extends Node
## 遊戲主控：標題 → 對局。實作 Match 的 view（演出）與 Human（玩家決策）
var m: Match
var board: Board3D
var hud: Hud
var battle: Battle3D
var dbox: Dice3D
var wipe: ColorRect
var auto := false                     # --auto：兩邊都由電腦操作（測試用）
var shots := ""
var seed_ := -1
var playing := false                  # 開場與結局時不接受點棋盤
var menu: Menu
var cid := 1                          # 目前章節
var story := true
var foe := "qinghe"
var level := 1                        # 0 入門 1 普通 2 高手
var fine := true                     # 畫質：true 精細、false 省電
var me := 0                           # 這台裝置的玩家編號（連線時房主 0、好友 1）
var tags: Array = ["", ""]            # 名牌上的小字：難度、你、好友
var _busy := false
var want := 0                         # --ch=N：直接開打第 N 章（測試用）

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--auto": auto = true
		if a.begins_with("--seed="): seed_ = int(a.trim_prefix("--seed="))
		if a == "--monkey": _monkey()
		if a.begins_with("--speed="): _spd = float(a.trim_prefix("--speed=")); Engine.time_scale = _spd; Engine.max_fps = 0
		if a.begins_with("--ch="): want = int(a.trim_prefix("--ch="))
		if a == "--unlock":            # 測試用：全部開放，不寫入存檔
			for i in range(1, 9): Save.ch[str(i)] = {"clear": true, "goals": [true, i % 2 == 0, false], "best": 9}
			Save.decks = Db.decks.keys()
		if a.begins_with("--net="): _net_test.call_deferred(a.trim_prefix("--net=").split(":"))      # --net=h:4821[:聯手][:地圖]
		if a.begins_with("--shots="): shots = a.trim_prefix("--shots=")
	board = Board3D.new(); add_child(board)
	var bl := CanvasLayer.new(); bl.layer = 5; add_child(bl)
	battle = Battle3D.new(); bl.add_child(battle)
	_new_hud()
	board.tile_tapped.connect(func(id):
		if playing and hud.visible and not battle.visible and hud.modal == null: hud.choice.emit({"tile": id}); hud.tile_info(m.tiles[id]))
	var dl := CanvasLayer.new(); dl.layer = 9; add_child(dl)
	dbox = Dice3D.new(); dbox.set_anchors_preset(Control.PRESET_FULL_RECT); dl.add_child(dbox)
	var wl := CanvasLayer.new(); wl.layer = 50; add_child(wl)
	wipe = ColorRect.new(); wipe.set_anchors_preset(Control.PRESET_FULL_RECT); wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE; var wm := ShaderMaterial.new(); wm.shader = load("res://shaders/wipe.gdshader"); wm.set_shader_parameter("noise", load("res://art/fx/noise.png")); wipe.material = wm; wipe.visible = false; wl.add_child(wipe)
	menu = Menu.new(self); add_child(menu); fine = not DisplayServer.is_touchscreen_available() if Save.opt["fine"] == null else Save.opt["fine"]; quality()      # 手機預設省電
	for id in Db.order:
		Cards.tex(id)
		if Db.cards[id]["type"] == "creature": Cards.tex(id, true)
	if shots != "": _shoot()
	if (auto and not Array(OS.get_cmdline_user_args()).any(func(x): return x.begins_with("--net="))) or want > 0: begin(maxi(want, 1), true, -1)
	else: menu.home()

func quality() -> void:
	var k := 1.0 if fine else clampf(1400.0 / maxf(DisplayServer.window_get_size().x, 1.0), 0.55, 1.0)      # 省電：3D 畫面最多算到約 1400 像素寬，文字不受影響
	get_viewport().scaling_3d_scale = k; battle.vp.scaling_3d_scale = 1.0 if fine else 0.65; Engine.max_fps = 60
	get_viewport().msaa_3d = Viewport.MSAA_2X if fine else Viewport.MSAA_DISABLED; battle.vp.msaa_3d = get_viewport().msaa_3d
	board.fine = fine; board.set_fine(fine); board.sun.directional_shadow_max_distance = 60.0 if fine else 36.0
var _slow := 0.0
func _process(dt: float) -> void:      # 真的跑不動時自動降一級，避免手機發燙卡頓
	_net_tick()
	if shots != "" or not playing or not fine: return
	_slow = _slow + dt if Engine.get_frames_per_second() < 24 else 0.0
	if _slow > 5.0: fine = false; quality(); Save.opt["fine"] = false; Save.save(); _slow = 0.0; hud.toast("已自動切換成省電畫質")

func _shoot() -> void:                 # 測試用：定時截圖
	var i := 0
	while true:
		await get_tree().create_timer(0.5, true, false, true).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [shots, i], 0.8); i += 1

func _poke() -> void:
	if hud.btn_box == null or not is_instance_valid(hud.btn_box): return
	var bs := hud.btn_box.get_children() + hud.arrows
	for c in hud.root.get_children(): if c is HBoxContainer and c != hud.top_box: bs += c.get_children()
	bs = bs.filter(func(b): return b is Button and not b.disabled)
	var r := randf()
	if r < 0.45 and not bs.is_empty(): bs.pick_random().pressed.emit()
	elif r < 0.8 and not hud.cards.is_empty(): hud.cards.pick_random().pressed.emit()
	elif r < 0.97 and playing: board.tile_tapped.emit(randi() % m.tiles.size())
	else: hud.choice.emit({"next": true})
func _monkey() -> void:                # 測試用：隨機亂點，找錯誤與卡死
	Engine.max_fps = 0
	var games := 0; var idle := 0; var last := ""; var hop := 0; var out := 0; var back := 0; var rid: Match = null
	while games < 9:
		await get_tree().create_timer(0.25).timeout
		Engine.time_scale = 20.0
		if menu.visible and hud.visible:                          # 規則或結局對話蓋在選單上
			if hud.modal and is_instance_valid(hud.modal): for b in hud.modal.find_children("*", "Button", true, false): if b.text == "關閉": b.pressed.emit(); break
			else: hud.choice.emit({"next": true})
			continue
		if menu.visible and not _busy and not hud.visible:      # 先在選單裡亂按幾下，再依序開打每一章
			hop += 1
			if hop % 12: var mb := menu.root.find_children("*", "Button", true, false).filter(func(b): return not b.disabled and not b.is_queued_for_deletion() and not b.text in ["展開畫卷", "同樣設定再一局"]); mb.pick_random().pressed.emit(); continue
			games += 1; print("GAME ", games); Save.opt["deck"] = Save.decks.pick_random(); begin((games + want - 1) % 8 + 1 if want else (games - 1) % 8 + 1, games % 4 != 0, games % 3); continue
		if m == null: continue
		if m.resumed and m != rid: rid = m; back += 1
		var key := str(m.round_no, m.cur, m.players.map(func(q): return [q["pos"], q["mana"], q["hand"]]))
		idle = 0 if key != last else idle + 1; last = key
		if idle == 900: print("STUCK ", hud.prompt_l.text, " ", key); get_tree().quit(); return
		if playing and not _busy and randf() < 0.004:             # 隨時暫存離開，之後會從選單按到「接著玩」
			out += 1; hud.keep(); await get_tree().process_frame; leave(); continue
		_poke()
	print("暫存離開 ", out, " 次，接回 ", back, " 次")
	print("MONKEY DONE"); get_tree().quit()

func wait(t: float) -> void: await get_tree().create_timer(t).timeout
func wipe_to(a: float, b: float, d := 0.5) -> void:
	wipe.visible = true; wipe.material.set_shader_parameter("aspect", wipe.size.x / maxf(wipe.size.y, 1))
	var tw := create_tween(); tw.tween_method(func(v: float) -> void: wipe.material.set_shader_parameter("p", v), a, b, d); await tw.finished
	if b >= 2.0: wipe.visible = false

# ---------- 開局 ----------
func rules() -> void: hud.over(true); hud.rules()
func lines(L: Array, mood := "") -> Array:         # 劇本的 [誰, 台詞] → 對話框的 [圖, 名字, 台詞, 左右]
	return L.map(func(q): return [q[0], Story.WHO[q[0]], q[1], 0 if q[0] in ["shenyan", "atuo"] else 1, "" if q[0] in ["shenyan", "atuo"] else mood])
func begin(id: int, story_: bool, lv: int) -> void:
	if _busy: return
	_busy = true; cid = id; story = story_; var S := Story.ch(id)
	level = lv if lv >= 0 else S["level"]; foe = S["foe"] if story else Save.opt["foe"]
	await wipe_to(0.0, 1.0, 0.45)
	menu.close(); hud.over(false)
	m = Match.new(); m.use_chapter(S, story)
	if not story: m.set_length(Save.opt["length"])
	me = 0; board.me = 0; tags = ["", Menu.LV[level]]; var hm = AIAgent.new() if auto else Human.new(self)
	var ai := AIAgent.new(); ai.level = level
	m.setup(self, [hm, ai], [Save.opt["deck"], foe], ["沈硯", Story.WHO[foe]], ["shenyan", foe], 11 if auto else seed_)
	_open_board()
func _open_board() -> void:
	hud.build(); hud.visible = true; board.build(m)
	for p in hud.plates: p["p"].visible = false
	hud.top_box.visible = false
	_busy = false
	if not auto: m.mark = _mark
	m.run()
## 每回合開始自動暫存；關掉網頁或按「暫存」都能接回這一回合
func _mark(q: Match) -> void:
	if q == m: Save.temp_put(Save.temp_key(cid, story), {"at": int(Time.get_unix_time_from_system()), "ch": cid, "level": level, "foe": foe, "deck": m.players[0]["deck_key"], "round": m.round_no, "sum": [m.total(0), m.total(1)], "snap": m.snap()})
func resume(k: String) -> void:
	if _busy or not Save.temps.has(k): return
	_busy = true; var d: Dictionary = Save.temps[k]; cid = d["ch"]; story = k != "f"; level = d["level"]; foe = d["foe"]
	await wipe_to(0.0, 1.0, 0.45)
	menu.close(); hud.over(false)
	m = Match.new(); m.use_chapter(Story.ch(cid), story); me = 0; board.me = 0; tags = ["", Menu.LV[level]]
	var ai := AIAgent.new(); ai.level = level
	m.setup(self, [AIAgent.new() if auto else Human.new(self), ai], [d["deck"], foe], ["沈硯", Story.WHO[foe]], ["shenyan", foe]); m.restore(d["snap"])
	_open_board()

## 作廢目前的對局：舊的流程停在原地，介面整組換新
func _new_hud() -> void:
	if hud: hud.queue_free()
	hud = Hud.new(self); add_child(hud); hud.visible = false
## 作廢目前的對局。要在畫面蓋住時呼叫：先把還沒播完的動作快轉到停住，舊對局才不會跑進下一局
func _drop_match() -> void:
	playing = false
	if m == null: Engine.time_scale = _spd; return
	var old: Array = m.agents; var halt := Views.Halt.new(); m.mark = Callable(); m.view = halt; m.agents = old.map(func(_a): return halt)
	if not m.over:
		Sfx.hush = true; Engine.time_scale = 25.0; var t := Time.get_ticks_msec()
		while not halt.hit and hud.choice.get_connections().is_empty() and (net == null or net.grew.get_connections().is_empty()) and Time.get_ticks_msec() - t < 1500: await get_tree().process_frame
		Sfx.hush = false
	Engine.time_scale = _spd
	for a in old: a.m = null
	battle.visible = false; get_viewport().disable_3d = false; dbox.visible = false; _new_hud()
func leave() -> void:                  # 中途離開：單人局已經暫存，連線局不列入紀錄
	if _busy or (net == null and m != null and m.over): hud.unmodal(); return      # 剛好分出勝負：看完結算再走
	_busy = true; await wipe_to(0.0, 1.0, 0.4); await _drop_match(); net_close(); menu.home(); _busy = false; await wipe_to(1.0, 2.0, 0.5)

# ---------- 連線 ----------
func _clicks() -> void:                # 測試用：連線時隨機亂點
	while net:
		await get_tree().create_timer(0.3).timeout
		if playing and net and net.in_game(): _poke()
func _net_test(q: PackedStringArray) -> void:      # 測試用：自動開房或加入，湊齊兩人就開打
	await get_tree().create_timer(1.0).timeout
	net_open(q[0], q[1]); net.set_meta("back", true); menu.room()
	if q.size() > 2: net.me["set"]["coop"] = q[2] == "1"; net.me["set"]["map"] = int(q[3]); net.me["set"]["len"] = 0
	if OS.get_cmdline_user_args().has("--clicks"): _clicks()
	while q[0] == "h" and net and not net.in_game():
		await get_tree().create_timer(0.5).timeout
		if net and net.can_start(): net.start(net.make_cfg())
var net: Online
var _quiet := false                    # 重新連回來，正在快轉到目前進度
var _wait_t := -1.0
func net_open(role: String, code: String) -> void:
	net_close(); net = Online.new(role, code, Online.WebLink.new(code, role)); add_child(net)
	net.me["dk"] = Save.opt["deck"]; if Save.opt.get("net_ch", "") != "": net.me["ch"] = Save.opt["net_ch"]
	net.me["set"] = Save.opt.get("net_set", {"map": 11, "coop": false, "ai": 1, "lvl": 1, "len": 1}).duplicate()
	net.begin.connect(func(_c): begin_online()); net.resync.connect(begin_online); net.changed.connect(func(): menu.net_changed())
	Save.opt["room"] = [role, code, int(Time.get_unix_time_from_system())]; Save.save()
func net_close() -> void:
	if net: net.close(); net = null; Save.opt["room"] = []; Save.save()
func net_note() -> void: if net and net.in_game(): net.note(m.stats["turns"], Online.digest(m))
func begin_online() -> void:
	var gid: String = net.cfg["gid"]
	while _busy: await get_tree().process_frame
	if net == null or not net.in_game() or net.cfg["gid"] != gid: return
	_busy = true; var c: Dictionary = net.cfg; story = false; cid = c["map"]; level = c["lvl"]
	await wipe_to(0.0, 1.0, 0.4); menu.close(); await _drop_match(); if m == null: _new_hud()
	me = net.seat(); board.me = me; tags = []
	for i in c["ch"].size(): tags.append("你" if i == me else ("隊友" if i < 2 and not c["teams"].is_empty() else ("好友" if i < 2 else Menu.LV[c["lvl"]])))
	_quiet = net.goal_n > 0; var hm = AIAgent.new() if auto else Human.new(self)
	if auto: hm.own = RandomNumberGenerator.new(); hm.own.randomize()
	m = Online.build(net, Views.Quiet.new(self) if _quiet else self, hm)
	for a in m.agents: a.idle = _net_idle; a.live = _net_live
	hud.build(); hud.visible = true; board.build(m)
	for p in hud.plates: p["p"].visible = false
	hud.top_box.visible = false; _busy = false; m.run()
func _net_live() -> void:
	if not _quiet: return
	_quiet = false; m.view = self; Sfx.fresh("bgm_battle"); Sfx.music(tune(m.chapter["id"])); board.refresh_all(); board.place_tokens(); board.track(m.cur); board.snap()
	for p in hud.plates: p["p"].visible = true
	hud.top_box.visible = true; playing = true; hud.refresh(); await wipe_to(1.0, 2.0, 0.5); hud.toast("已接回對局")
func _net_idle(i: int, on: bool) -> void:
	_wait_t = 0.6 if on and i != me else -1.0
	if not on: hud.prompt("")
var _spd := 1.0
var _flat := OS.get_cmdline_user_args().has("--flat")      # 測試用：不畫 3D，跑得比較快
func _net_tick() -> void:
	if _flat: get_viewport().disable_3d = true
	if net == null or not net.in_game() or m == null or hud.net_bar == null or not is_instance_valid(hud.net_bar): return
	if _wait_t > 0.0:
		_wait_t -= get_process_delta_time()
		if _wait_t <= 0.0: hud.prompt("等待 %s 行動" % m.players[1 - me]["name"])
	var off: bool = playing and not net.alive()
	hud.net_bar.visible = off
	if off: hud.net_l.text = "好友離線，電腦代打中。回來後會自動接手" if net.taken else ("你的連線中斷，正在重新連線" if net.tp.state == "lost" else "好友離線，等待重新連線"); hud.net_b.visible = not net.taken

# ---------- view ----------
static func tune(id: int) -> String: return "bgm_ch%d" % {11: 1, 12: 2, 13: 5, 14: 6}.get(id, id)      # 連線地圖借用同景色的章節曲
func match_start() -> void:
	if m.resumed:
		Sfx.fresh("bgm_final" if cid == 8 and story else "bgm_battle"); Sfx.music(tune(m.chapter["id"])); board.refresh_all(); board.place_tokens(); board.track(m.cur); board.snap()
		for p in hud.plates: p["p"].visible = true
		hud.top_box.visible = true; playing = true; hud.refresh(); await wipe_to(1.0, 2.0, 0.5); hud.toast("接著上次的對局，第 %d 輪" % m.round_no, 1.6); await wait(1.0); return
	Sfx.fresh("bgm_final" if cid == 8 and story else "bgm_battle"); Sfx.music(tune(m.chapter["id"])); wipe_to(1.0, 2.0, 0.6); await board.intro()
	if story: await hud.dialog(lines(m.chapter["open"]))
	for p in hud.plates: p["p"].visible = true
	hud.top_box.visible = true; playing = true
	hud.toast("%s：%s" % [m.chapter["rule_name"], m.chapter["rule_text"]] if m.chapter["rule_text"].length() < 30 else "本章機關：" + m.chapter["rule_name"], 2.4); await wait(1.4)
func event(kind: String, text: String, ids: Array) -> void:      # 敲鐘、換景、褪色
	hud.toast(text, 1.2); hud.refresh()
	if kind == "bell":
		board.see_all(); Sfx.play("bell", 2); board.shake = 0.25
		for i in ids: board.splash(i, Color("d9a441"), 5.0)
		await wait(1.3)
	elif kind == "stage":
		Sfx.play("flip")
		for i in ids: board.splash(i, Db.EC[m.tiles[i]["elem"]], 2.6)
		await wait(0.25); board.refresh_all(); await wait(0.5)
	else:
		board.look(board.tpos(ids[0]), 15.0, 48.0); await wait(0.4); Sfx.play("none", 3)
		for i in ids: board.splash(i, Color("f4f1ea"), 4.0)
		board.refresh_all(); hud.refresh(); await wait(0.8)
func turn_start(p: Dictionary, _id: String) -> void:
	net_note()
	hud.refresh(); board.track(p["i"]); board.place_tokens()
	if p["i"] == me: hud.toast("輪到你了", 0.9); Sfx.play("flip")
	else: hud.toast("%s 的回合" % p["name"], 0.8)
	await wait(0.65)
func turn_end(_p: Dictionary) -> void: hud.refresh(); hud.clear_ui(); hud.hide_hand(); await wait(0.25)
func drew(p: Dictionary, id: String) -> void:
	Sfx.play("flip")
	if p["i"] == me and id != "": hud.toast("抽到 %s" % Db.cards[id]["name"], 0.9)
	else: hud.toast("%s 抽 1 張牌" % p["name"], 0.8)
	await wait(0.5)
func dice(_p: Dictionary, vals: Array) -> void:
	hud.prompt(""); Sfx.play("dice"); await dbox.roll(vals); await wait(0.28)
func step(p: Dictionary, _a: int, to: int, left: int) -> void:
	if dbox.visible and dbox.modulate.a > 0.99: dbox.fade()
	board.track(p["i"]); Sfx.play("step", -2, randf_range(0.92, 1.1)); await board.hop(p["i"], to)
	if left > 0: hud.toast("還有 %d 步" % left, 0.5)
func gate(p: Dictionary, t: Dictionary, g: int) -> void:
	Sfx.play("stamp", 4); board.shake = 0.25; board.splash(t["id"], Color("b8281c")); board.float_text(board.tpos(t["id"]) + Vector3(0, 1.6, 0), "蓋印 +%d" % g, Color("ffd9a0")); hud.refresh(); await wait(0.75)
	hud.toast("%s 蓋上%s印（%d/%d）" % [p["name"], Match.gate_name(t), p["seals"].size(), m.gates.size()])
func lap(p: Dictionary, t: Dictionary, g: int) -> void:
	Sfx.play("levelup"); board.splash(0, Color("d9b45e"), 6.0); board.float_text(board.tpos(t["id"]) + Vector3(0, 1.8, 0), "題款 +%d" % g, Color("ffe08a"), 130); hud.refresh(); hud.toast("%s 走完一圈，召喚獸回復" % p["name"]); await wait(1.0)
func gain(p: Dictionary, g: int, why: String) -> void:
	Sfx.play("coin"); board.float_text(board.tokens[p["i"]].position + Vector3(0, 2.2, 0), "%s +%d" % [why, g], Color("ffe08a")); hud.refresh(); await wait(0.7)
func spell(p: Dictionary, id: String, t) -> void:
	hud.clear_ui(); hud.hide_hand(); Sfx.play("ink"); hud.show_detail(id, p["i"] != me and m.players.size() == 2); hud.toast("%s 使用 %s" % [p["name"], Db.cards[id]["name"]]); hud.refresh()
	if t != null: board.look(board.tpos(t["id"]), 12.0, 46.0)
	board.splash(p["pos"], Color("a8443a")); await wait(1.05); hud.hide_detail()
func tile_hit(t: Dictionary, d: int, _el: String, dead: bool) -> void:
	board.splash(t["id"], Color("d2513a"), 5.0); Sfx.play("fire"); board.shake = 0.3; board.float_text(board.tpos(t["id"]) + Vector3(0, 2.2, 0), "-%d" % d, Color("ffb08a"), 140); await wait(0.4)
	if dead: await board.vanish_fx(t["id"], Color("d2513a"))
	await wait(0.3)
func tile_changed(t: Dictionary) -> void:
	board.look(board.tpos(t["id"]), 12.5, 46.0); await wait(0.3); board.splash(t["id"], Db.EC[t["elem"]]); Sfx.play("ink"); board.refresh_all(); hud.refresh(); await wait(0.7)
func warp(p: Dictionary, t: Dictionary, ferry := false) -> void:
	if ferry: hud.clear_ui(); hud.toast("%s 搭船渡江" % p["name"]); Sfx.play("water"); board.track(p["i"]); await board.sail(p["i"], t["id"]); await wait(0.3); return
	board.splash(p["pos"], Color("2a2630")); board.place_tokens(); board.track(p["i"]); Sfx.play("ink"); await wait(0.6)
	assert(t != null)
func summon(p: Dictionary, t: Dictionary) -> void:
	hud.clear_ui(); hud.hide_hand(); hud.refresh(); hud.toast("%s 請出 %s" % [p["name"], Db.cards[t["cid"]]["name"]]); board.slide_tokens(); board.look(board.tpos(t["id"]) + Vector3(0, 0, -0.6), 10.5, 42.0, 5.0); await wait(0.25); await board.summon_fx(t); board.refresh_all(); hud.refresh(); await wait(0.35)
func level_up(p: Dictionary, t: Dictionary) -> void:
	hud.clear_ui(); hud.hide_hand(); board.look(board.tpos(t["id"]), 11.0, 42.0); await wait(0.35); Sfx.play("levelup"); board.refresh(t); board.splash(t["id"], Color("d9b45e"), 5.0); board.float_text(board.tpos(t["id"]) + Vector3(0, 2.4, 0), "%d 級" % t["lv"], Color("ffe08a"), 150); hud.refresh(); hud.toast("%s 把土地升到 %d 級，過路費 %d" % [p["name"], t["lv"], m.toll(t)]); await wait(1.1); board.refresh_all()
func moved(p: Dictionary, a: Dictionary, b: Dictionary) -> void:
	hud.clear_ui(); hud.hide_hand(); board.refresh(a); board.look(board.tpos(b["id"]), 12.0); hud.toast("%s 移動 %s" % [p["name"], Db.cards[b["cid"]]["name"]]); await wait(0.25); await board.summon_fx(b); board.refresh_all(); hud.refresh(); await wait(0.2)
func toll(p: Dictionary, o: Dictionary, fee: int, _t: Dictionary) -> void:
	hud.clear_ui(); hud.hide_hand(); board.track(p["i"]); var a: Vector3 = board.tokens[p["i"]].position; Sfx.play("coin"); board.float_text(a + Vector3(0, 2.2, 0), "-%d" % fee, Color("ff9a86"), 130); board.coins(a, board.tokens[o["i"]].position, clampi(fee / 12, 4, 26), Color("2a2630")); hud.refresh(); hud.toast("%s 付給 %s 過路費 %d" % [p["name"], o["name"], fee]); await wait(1.2)
func sold(p: Dictionary, t: Dictionary, got := 0, left := 0) -> void:
	board.look(board.tpos(t["id"]), 13.0); hud.toast("%s 變賣土地，得 %d 墨力%s" % [p["name"], got, "，還差 %d" % left if left > 0 else ""], 1.4); await wait(0.35); Sfx.play("coin"); board.float_text(board.tpos(t["id"]) + Vector3(0, 2.4, 0), "+%d" % got, Color("ffe08a"), 130); await board.vanish_fx(t["id"], Color("2a2630")); board.refresh_all(); hud.refresh(); await wait(0.35)
func bankrupt(p: Dictionary) -> void:
	board.place_tokens(); board.track(p["i"]); hud.refresh(); hud.toast("%s 土地賣光也付不清，回畫心用 %d 墨力重來" % [p["name"], Match.RESTART], 2.0); await wait(1.6)

func battle_begin(b: Dictionary) -> void:
	hud.clear_ui(); hud.hide_hand(); board.look(board.tpos(b["tile"]["id"]) + Vector3(0, 0, -0.4), 7.5, 38.0, 6.0); hud.toast("%s 派出 %s 攻地" % [m.players[b["a"]]["name"], Db.cards[b["acid"]]["name"]]); Sfx.play("flip"); await wait(0.55)
	Sfx.play("none", 2); await wipe_to(0.0, 1.0, 0.4)
	for p in hud.plates: p["p"].visible = false
	hud.round_l.visible = false; hud.top_box.visible = false; hud.toast_l.modulate.a = 0
	get_viewport().disable_3d = true; battle.open(b, m); Sfx.fight("bgm_final" if cid == 8 and story else "bgm_battle"); await wipe_to(1.0, 2.0, 0.4); await battle.enter(b, m)
func battle_item(b: Dictionary, s: String) -> void: hud.clear_ui(); hud.hide_hand(); await battle.item(b, s, m)
func battle_fight(b: Dictionary, r: Dictionary) -> void:
	await battle.fight(b, r)
	if r["win"]: await battle.verdict("奪下土地", Color("ffd27a"))
	elif r["d"] <= 0: await battle.verdict("同歸於盡", Color("d8d0c4"))
	elif r["a"] <= 0: await battle.verdict("攻地失敗", Color("9fd0ea"))
	else: await battle.verdict("守住了", Color("9fd0ea"))
func battle_end(b: Dictionary, r: Dictionary) -> void:
	await wipe_to(0.0, 1.0, 0.4); battle.visible = false; get_viewport().disable_3d = false; Sfx.music(tune(m.chapter["id"])); board.refresh_all(); board.place_tokens(); board.look(board.tpos(b["tile"]["id"]), 11.0, 44.0); board.snap()
	for p in hud.plates: p["p"].visible = true
	hud.round_l.visible = true; hud.top_box.visible = true; hud.refresh(); await wipe_to(1.0, 2.0, 0.4)
	if r["win"]: Sfx.play("levelup"); board.splash(b["tile"]["id"], Db.PC[b["a"]], 5.5); hud.toast("%s 奪下這塊地" % m.players[b["a"]]["name"])
	await wait(0.6)
func game_over(w: int) -> void:
	if _quiet: await _net_live()
	playing = false; hud.clear_ui(); hud.hide_hand(); hud.refresh(); board.see_all(); Sfx.play("bell", 1); Sfx.music("win" if not m.foe(w, me) else "lose", 0.0)
	for i in 6: board.splash((i * 5) % m.tiles.size(), Db.PC[w], 6.0); await wait(0.15)
	hud.toast("%s，%s 勝" % ["總值 " + " 比 ".join(m.players.map(func(q): return str(m.total(q["i"])))), "、".join(m.mates(w).map(func(k): return m.players[k]["name"]))], 3.0); await wait(1.6)
	var rec := Save.record(m, cid, story, level, me)
	if net == null: Save.temp_del(Save.temp_key(cid, story))      # 記下結果之後才刪暫存
	if story: await hud.dialog(lines(m.chapter["win" if w == 0 else "lose"], "yield" if w == 0 else "proud"))
	if net and net.in_game():
		if auto or OS.get_cmdline_user_args().has("--clicks"): print("END online seat ", me, " winner ", w, " round ", m.round_no, " digest ", Online.digest(m))
		_busy = true; await wipe_to(0.0, 1.0, 0.4); Engine.time_scale = 1.0; hud.over(false); menu.online_results(w, rec); _busy = false; await wipe_to(1.0, 2.0, 0.5); return
	for a in m.agents: a.m = null
	if auto: print("END ch", cid, " winner ", w, " round ", m.round_no); get_tree().quit()
	_busy = true; await wipe_to(0.0, 1.0, 0.4); Engine.time_scale = 1.0; hud.over(false)
	menu.results(cid, story, level, w == 0, rec, [m.total(0), m.total(1)]); _busy = false; await wipe_to(1.0, 2.0, 0.5)

# ---------- 玩家 ----------
class Human:
	var g
	var m: Match
	var h: Hud
	func _init(main) -> void: g = main; h = main.hud
	func choose_spell(p: Dictionary) -> Dictionary:
		var ok := func(id): return Db.cards[id]["type"] == "spell" and m.spell_ok(p, id)
		h.show_hand(p, ok); h.prompt("擲骰前進，或先用一張符咒"); h.buttons([["go", "擲骰", true]])
		while true:
			var c: Dictionary = await h.choice
			if c.get("b", "") == "go": h.clear_ui(); h.hide_hand(); return {}
			if c.has("card"):
				var id: String = p["hand"][c["card"]]; h.select(c["card"], id)
				if ok.call(id): h.buttons([["use", "使用符咒"], ["go", "擲骰", true]])
				else: h.buttons([["go", "擲骰", true]])
			if c.get("b", "") == "use":
				var i := h.sel; var id: String = p["hand"][i]
				if not Db.cards[id].has("target"): h.clear_ui(); h.hide_hand(); return {"i": i}
				var t := await _pick(m.spell_targets(p, id), "選擇 %s 的目標" % Db.cards[id]["name"])
				if t >= 0: h.clear_ui(); return {"i": i, "t": t}
				h.show_hand(p, ok); h.prompt("擲骰前進，或先用一張符咒"); h.buttons([["go", "擲骰", true]])
		return {}
	func _pick(ts: Array, msg: String, no := "這格現在不能選，請點亮起的格子") -> int:
		h.hide_hand(); h.hide_detail(); g.board.frame(ts); g.board.highlight(ts); h.prompt(msg + "，點亮起的格子"); h.buttons([["no", "返回"]])
		var r := -1
		while true:
			var c: Dictionary = await h.choice
			if c.get("b", "") == "no": break
			if c.get("tile", -1) in ts: r = c["tile"]; break
			if c.has("tile"): h.toast(no, 1.4)
		g.board.highlight([]); h.info.visible = false; g.board.track(g.me)
		return r
	func choose_dice(_p: Dictionary) -> int:
		h.prompt("自選點數"); h.buttons([])
		var row := HBoxContainer.new(); row.set_anchors_preset(Control.PRESET_CENTER); row.position = Vector2(-520, -60); row.add_theme_constant_override("separation", 12); h.root.add_child(row)
		for n in 6: var b := h.button(str(n + 1), n % 3 == 0, 64, 160, 150); b.pressed.connect(func(): h.choice.emit({"n": n + 1})); row.add_child(b)
		var c := {}
		while not c.has("n"): c = await h.choice
		row.queue_free(); h.prompt(""); return c["n"]
	func choose_dir(p: Dictionary, opts: Array, steps: int) -> int:
		g.dbox.fade(); g.board.look(g.board.tokens[p["i"]].position, 17.0, 50.0); g.board.highlight(opts, false); h.prompt("還有 %d 步，選擇方向" % steps); await g.wait(0.35); h.show_arrows(p["pos"], opts)
		var c := {}
		while not c.get("tile", -1) in opts: c = await h.choice
		h.clear_ui(); return c["tile"]
	func _btns(c: Dictionary, more := []) -> Array:
		var p_mana: int = m.players[g.me]["mana"]
		var r := more.duplicate()
		if not c["atk"].is_empty(): r.append(["atk", "攻打路過的地"])
		if not c["cmd"].is_empty(): r.append(["cmd", "領地令"])
		r.append(["pay", ("付 %d" if p_mana >= m.toll(c["tile"]) else "付 %d（要賣地）") % m.toll(c["tile"]), true] if c["mode"] == "enemy" else ["end", "結束回合", true]); return r
	func choose_land(p: Dictionary, c: Dictionary) -> Dictionary:
		var t: Dictionary = c["tile"]; var act: bool = c["mode"] in ["empty", "enemy"]
		var ok := func(id): return act and Db.cards[id]["type"] == "creature" and m.can_pay(p, id)
		if not act and c["cmd"].is_empty() and c["atk"].is_empty(): return {"act": "pass"}
		var open := func():
			g.board.look(g.board.tpos(t["id"]) + Vector3(0, 0, 0.1), 14.5, 46.0); h.show_hand(p, ok); h.buttons(_btns(c))
			h.prompt({"empty": "空地：選一張神獸召喚", "enemy": "%s 的 %s，攻地或付過路費" % [m.players[t["owner"]]["name"] if t["owner"] >= 0 else "", Db.cards[t["cid"]]["name"] if t["cid"] != "" else ""], "own": "自己的土地：可下一道領地令", "ally": "隊友的土地，不用付過路費", "special": "可對自己的土地下一道領地令"}[c["mode"]] + ("，也能攻打剛才路過的敵地" if not c["atk"].is_empty() else ""))
			if t["cid"] != "": h.tile_info(t)
		open.call()
		while true:
			var q: Dictionary = await h.choice
			match q.get("b", ""):
				"end": h.clear_ui(); h.hide_hand(); return {"act": "pass"}
				"pay": h.clear_ui(); h.hide_hand(); return {"act": "pay"}
				"do": var i := h.sel; h.clear_ui(); h.hide_hand(); return {"act": "summon" if c["mode"] == "empty" else "battle", "i": i}
				"atk":
					var r := await _reach(p, c["atk"])
					if not r.is_empty(): h.clear_ui(); h.hide_hand(); return r
					open.call()
				"cmd":
					var r := await _command(p, c["cmd"])
					if not r.is_empty(): h.clear_ui(); h.hide_hand(); return r
					open.call()
			if q.has("card"):
				var id: String = p["hand"][q["card"]]; h.select(q["card"], id)
				if not ok.call(id): h.buttons(_btns(c)); continue
				if c["mode"] == "empty":
					var lb := Db.land_bonus(id, t["elem"], 1); h.prompt("召喚 %s，守地時命 +%d" % [Db.cards[id]["name"], lb] if lb > 0 else "召喚 %s，這塊地沒有地脈加成" % Db.cards[id]["name"]); h.buttons(_btns(c, [["do", "召喚"]]))
				else:
					var r := m.resolve({"acid": id, "ahp": int(Db.cards[id]["hp"]), "tile": t, "aitem": "", "ditem": ""})
					h.prompt("試算（雙方不用法器）：" + ("打得下來" if r["win"] else ("會被擊敗" if r["a"] <= 0 else "打不下來"))); h.buttons(_btns(c, [["do", "攻地"]]))
		return {}
	## 攻打路過的敵地：先選地，再選神獸
	func _reach(p: Dictionary, ts: Array) -> Dictionary:
		var id: int = ts[0]
		if ts.size() > 1:
			id = await _pick(ts, "選擇要攻打的敵地")
			if id < 0: return {}
		var t: Dictionary = m.tiles[id]; var ok := func(x): return Db.cards[x]["type"] == "creature" and m.can_reach(p, x)
		g.board.look(g.board.tpos(id) + Vector3(0, 0, 0.1), 13.5, 46.0); h.show_hand(p, ok); h.tile_info(t); h.buttons([["no", "返回", true]])
		h.prompt("攻打 %s 的 %s：選一張神獸，另付 %d 墨力" % [m.players[t["owner"]]["name"], Db.cards[t["cid"]]["name"], Match.REACH_COST])
		while true:
			var c: Dictionary = await h.choice
			if c.get("b", "") == "no": h.info.visible = false; return {}
			if c.has("card"):
				var x: String = p["hand"][c["card"]]; h.select(c["card"], x)
				if not ok.call(x): h.buttons([["no", "返回", true]]); continue
				var r := m.resolve({"acid": x, "ahp": int(Db.cards[x]["hp"]), "tile": t, "aitem": "", "ditem": ""})
				h.prompt("試算（雙方不用法器）：" + ("打得下來" if r["win"] else ("會被擊敗" if r["a"] <= 0 else "打不下來"))); h.buttons([["do", "攻地"], ["no", "返回", true]])
			if c.get("b", "") == "do" and h.sel >= 0: return {"act": "battle", "i": h.sel, "t": id}
		return {}
	func _command(p: Dictionary, ts: Array) -> Dictionary:
		var id: int = ts[0]
		if ts.size() > 1:
			id = await _pick(ts, "選擇要下令的土地", "只能對這回合經過或停下的自己土地下令")
			if id < 0: return {}
		var t: Dictionary = m.tiles[id]; var cr: Dictionary = Db.cards[t["cid"]]
		while true:
			h.hide_hand(); g.board.look(g.board.tpos(id), 12.0, 46.0); h.tile_info(t); h.prompt("要對 %s 的土地做什麼？" % cr["name"])
			var nb: Array = t["nb"].filter(func(a): return m.tiles[a]["kind"] == "land" and m.tiles[a]["owner"] != p["i"] and (m.tiles[a]["owner"] < 0 or m.foe(p["i"], m.tiles[a]["owner"])))
			var mv := 0 if cr.get("free_move", false) else Match.MOVE_COST
			h.buttons([["up", "升級", false, t["lv"] >= 5 or p["mana"] < m.up_cost(t, t["lv"] + 1)], ["el", "改屬性 %d" % m.elem_cost(t), false, p["mana"] < m.elem_cost(t)], ["sw", "換神獸", false, m.hand_of(p, "creature").is_empty()], ["mv", "移動 %d" % mv, false, cr.get("immobile", false) or nb.is_empty() or p["mana"] < mv], ["no", "返回", true]])
			var c: Dictionary = await h.choice
			match c.get("b", ""):
				"no": h.info.visible = false; return {}
				"up":
					var l := []
					for lv in range(t["lv"] + 1, 6): l.append([lv, "%d 級　%d" % [lv, m.up_cost(t, lv)], false, p["mana"] < m.up_cost(t, lv)])
					h.buttons(l + [["no", "返回", true]]); h.prompt("升到幾級？")
					var q := {}
					while not q.has("b"): q = await h.choice
					if q["b"] is int: return {"act": "up", "t": id, "lv": q["b"]}
				"el":
					var l := []
					for e in Db.ELEMS: l.append([e, Db.EN[e] + "地", false, e == t["elem"]])
					h.buttons(l + [["no", "返回", true]]); h.prompt("改成哪種屬性？")
					var q := {}
					while not q.has("b"): q = await h.choice
					if q["b"] in Db.ELEMS: return {"act": "elem", "t": id, "e": q["b"]}
				"sw":
					var ok := func(x): return Db.cards[x]["type"] == "creature" and m.can_pay(p, x)
					h.show_hand(p, ok); h.prompt("選一張神獸換上，原本的回到手牌"); h.buttons([["no", "返回", true]])
					while true:
						var q: Dictionary = await h.choice
						if q.get("b", "") == "no": break
						if q.has("card"): h.select(q["card"], p["hand"][q["card"]]); h.buttons([["ok", "換上", false, not ok.call(p["hand"][q["card"]])], ["no", "返回", true]])
						if q.get("b", "") == "ok": return {"act": "swap", "t": id, "i": h.sel}
				"mv":
					var to := await _pick(nb, "移動到相鄰的格子")
					if to >= 0: return {"act": "move", "t": id, "to": to}
		return {}
	func choose_item(p: Dictionary, b: Dictionary, side: String) -> int:
		var cid: String = b["acid"] if side == "a" else b["tile"]["cid"]
		var ok := func(id): return Db.cards[id]["type"] == "item" and m.can_pay(p, id) and m.can_equip(cid, id)
		if not p["hand"].any(ok): return -1
		h.show_hand(p, ok, true); h.prompt("可用一張法器"); h.buttons([["no", "不用", true]])
		while true:
			var c: Dictionary = await h.choice
			if c.get("b", "") == "no": h.clear_ui(); return -1
			if c.has("card"):
				var id: String = p["hand"][c["card"]]; h.sel = c["card"]; h.select(c["card"]); h.prompt("%s：%s" % [Db.cards[id]["name"], Db.cards[id]["desc"]]); h.buttons([["ok", "使用"], ["no", "不用", true]])
				var q: Dictionary = b.duplicate(); q[side + "item"] = id; g.battle.show_calc(m.calc(q))
			if c.get("b", "") == "ok": return h.sel
		return -1
	func choose_sell(p: Dictionary, short: int) -> int:
		var ts: Array = m.lands_of(p["i"]).map(func(t): return t["id"]); var pick := -1
		h.hide_hand(); g.board.frame(ts); g.board.highlight(ts); h.prompt("墨力還差 %d，選一塊土地變賣" % short); h.buttons([])
		while true:
			var c: Dictionary = await h.choice
			if c.get("tile", -1) in ts:
				pick = c["tile"]; var v: int = Match.VALUE[m.tiles[pick]["lv"]]
				h.prompt("賣掉 %s 的 %d 級地，得 %d%s" % [Db.cards[m.tiles[pick]["cid"]]["name"], m.tiles[pick]["lv"], v, "，夠付了" if v >= short else "，還差 %d" % (short - v)]); h.buttons([["ok", "變賣 +%d" % v, true]])
			if c.get("b", "") == "ok" and pick >= 0: h.clear_ui(); return pick
		return ts[0]
	func choose_ferry(_p: Dictionary, docks: Array) -> int:
		h.hide_hand(); g.board.frame(docks); g.board.highlight(docks); h.prompt("渡口：點亮起的渡口，免費搭船過去"); h.buttons([["no", "不搭船", true]])
		var r := -1
		while true:
			var c: Dictionary = await h.choice
			if c.get("b", "") == "no": break
			if c.get("tile", -1) in docks: r = c["tile"]; break
		h.clear_ui(); g.board.track(g.me); return r
	func choose_discard(p: Dictionary) -> int:
		h.show_hand(p); h.prompt("手牌超過 %d 張，選一張棄掉" % Match.HAND_MAX); h.buttons([])
		while true:
			var c: Dictionary = await h.choice
			if c.has("card"): h.select(c["card"], p["hand"][c["card"]]); h.buttons([["ok", "棄掉", true]])
			if c.get("b", "") == "ok": var i := h.sel; h.clear_ui(); return i
		return 0
