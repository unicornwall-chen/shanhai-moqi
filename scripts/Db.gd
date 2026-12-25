extends Node
## 全域資料：卡片、五行、貼圖載入
const ELEMS := ["wood", "fire", "earth", "metal", "water"]
const EN := {"wood": "木", "fire": "火", "earth": "土", "metal": "金", "water": "水", "none": "無"}
const EC := {"wood": Color("6f9a55"), "fire": Color("d2513a"), "earth": Color("c0904a"), "metal": Color("d8c48c"), "water": Color("4f86b0"), "none": Color("8d8790")}
const KE := {"wood": "earth", "earth": "water", "water": "fire", "fire": "metal", "metal": "wood"}      # 相剋
const SHENG := {"wood": "fire", "fire": "earth", "earth": "metal", "metal": "water", "water": "wood"}   # 相生
const PC := [Color("14b8d4"), Color("e0207e"), Color("ff8a12"), Color("7a4fe0")]      # 四位玩家：青、桃紅、橙、紫
const MARK := {"shenyan": "硯", "qinghe": "禾", "helian": "燼", "yuepan": "磐", "lumingjin": "鳴", "lanyin": "瀾", "zhiyuan": "鳶", "guimo": "墨", "wumian": "無"}
func mark(who: String) -> String: return MARK.get(who, "？")
## 頭像取景：臉部中心（0～1）與放大尺寸，換上正式立繪時調這裡
const FACE := {"shenyan": Vector3(0.489, 0.166, 520), "qinghe": Vector3(0.493, 0.126, 600), "helian": Vector3(0.532, 0.140, 600), "yuepan": Vector3(0.519, 0.125, 600), "lumingjin": Vector3(0.493, 0.116, 620), "lanyin": Vector3(0.470, 0.124, 620), "zhiyuan": Vector3(0.490, 0.124, 600), "guimo": Vector3(0.488, 0.126, 620), "wumian": Vector3(0.493, 0.112, 640), "wumian_face": Vector3(0.492, 0.114, 640)}
## 棋子高度：正式立繪身形較修長，放大一點才看得清楚
const TALL := {"shenyan": 2.65, "qinghe": 2.85, "helian": 2.95, "yuepan": 3.0, "lumingjin": 2.95, "lanyin": 2.85, "zhiyuan": 2.85, "guimo": 2.85, "wumian": 3.0}
var cards := {}
var decks := {}
var order: Array = []
var lore := {}             # 契譜用：每張卡的用法與來歷
var _tex := {}

func _enter_tree() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cards.json"))
	for c in d["cards"]:
		cards[c["id"]] = c
		order.append(c["id"])
	decks = d["decks"]
	lore = JSON.parse_string(FileAccess.get_file_as_string("res://data/lore.json"))

func tex(path: String) -> Texture2D:
	if not _tex.has(path):
		_tex[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex[path]

## 對話與準備畫面用的立繪：表情圖 → 四分之三側面 → 正面，有哪張用哪張
func portrait(who: String, mood := "") -> String:
	for k in ["_" + mood, "_34"]:
		if k != "_" and tex("res://art/characters/%s%s.png" % [who, k]) != null: return who + k
	return who
func art(id: String) -> Texture2D:
	if cards[id]["type"] == "creature":
		return tex("res://art/creatures/%s.png" % id)
	return tex("res://art/cards/%s.jpg" % id)

## 地脈：同屬性每級 +10，土地「生」召喚獸每級 +5
func land_bonus(cid: String, elem: String, lv: int) -> int:
	var c: Dictionary = cards[cid]
	if elem == "none":
		return 0
	if c.get("any_land", false) or c["elem"] == elem:
		return 10 * lv
	if SHENG[elem] == c["elem"]:
		return 5 * lv
	return 0
