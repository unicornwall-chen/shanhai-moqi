extends Node
## 音效是 audio/*.ogg；配樂是 audio/music/*.mp3，循環點寫在 data/music.json（兩者都由 tools/music.py 產生）。
## 網頁版不把配樂包進 index.pck，由 web/music.js 播到哪首才下載哪首；其他平台用這裡的兩個播放器交叉淡入淡出。
const VOL := {"bgm_title": -6.0, "bgm_battle": -7.0, "bgm_final": -6.0, "bgm_end": -6.0, "bgm_true": -6.0, "win": -4.0, "lose": -5.0}      # 沒列的是 -9
var pool: Array = []
var now := ""
var muted := false
var music_on := true
var js = null
var _info := {}
var _deck: Array = []          # 兩個配樂播放器，_deck[0] 是正在播的
var _pos := {}                 # 被打斷的曲子播到第幾秒，回來接著播
var _cue := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10:
		var a := AudioStreamPlayer.new(); add_child(a); pool.append(a)
	for i in 2:
		var b := AudioStreamPlayer.new(); add_child(b); _deck.append(b)
	var f := FileAccess.open("res://data/music.json", FileAccess.READ)
	if f: _info = JSON.parse_string(f.get_as_text())
	if OS.has_feature("web"): js = JavaScriptBridge.get_interface("shMusic")
	music_on = Save.opt.get("music", true); _apply()

var hush := false                       # 換頁快轉時不出聲
func play(n: String, vol := 0.0, pitch := 1.0) -> void:
	if hush: return
	var s = _s(n)
	if s == null: return
	for a in pool:
		if not a.playing:
			a.stream = s; a.volume_db = vol; a.pitch_scale = pitch; a.play(); return
var _c := {}
func _s(n: String) -> AudioStream:
	if not _c.has(n): _c[n] = load("res://audio/%s.ogg" % n) if ResourceLoader.exists("res://audio/%s.ogg" % n) else null
	return _c[n]

## 換曲。from 不給：同一首就繼續，被戰鬥打斷過的從斷點接回；有給：從那一秒開始
func music(n: String, from := -1.0) -> void:
	if now == n and from < 0.0: return
	var o: Dictionary = _info.get(n, {}); var v := db_to_linear(VOL.get(n, -9.0)); var was := now; now = n
	if js:
		js.play(n, float(o.get("loop", 0.0)), float(o.get("len", 0.0)), from, v); return
	var old: AudioStreamPlayer = _deck[0]
	if old.playing: _pos[was] = old.get_playback_position()
	_deck.reverse(); var p: AudioStreamPlayer = _deck[0]; var t := create_tween().set_parallel().set_ignore_time_scale(true)
	t.tween_property(old, "volume_linear", 0.0, 0.7); t.chain().tween_callback(func() -> void:
		if old != _deck[0]: old.stop())
	var path := "res://audio/music/%s.mp3" % n
	if not ResourceLoader.exists(path): p.stop(); return
	var s: AudioStreamMP3 = load(path); s.loop = float(o.get("loop", 0.0)) >= 0.0; s.loop_offset = maxf(0.0, o.get("loop", 0.0)); p.stream = s
	p.volume_linear = 0.0; p.play(from if from >= 0.0 else float(_pos.get(n, 0.0))); p.stream_paused = not music_on
	create_tween().set_ignore_time_scale(true).tween_property(p, "volume_linear", v, 0.25 if from >= 0.0 else 0.8)
## 戰鬥曲：每一場從不同段落開始，短短的戰鬥也聽得到整首
func fight(n: String) -> void:
	var c: Array = _info.get(n, {}).get("cues", [0.0]); music(n, c[_cue % c.size()]); _cue += 1
## 新的一局：章節曲和戰鬥曲都從頭算，並先把戰鬥曲準備好
func fresh(battle: String) -> void:
	_pos.clear(); _cue = 0
	if js: js.fresh(); js.warm(battle)

func toggle() -> bool:
	muted = not muted; AudioServer.set_bus_mute(0, muted); _apply()
	return muted
func toggle_music() -> bool:
	music_on = not music_on; Save.opt["music"] = music_on; Save.save(); _apply()
	return music_on
func _apply() -> void:
	if js: js.on(music_on and not muted)
	_deck[0].stream_paused = not music_on
