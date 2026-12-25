class_name Views
extends RefCounted
## 不演出的兩種 view：Quiet 直接略過（重新連線時快轉用）、Halt 讓作廢的對局停在原地
class Quiet:
	var g
	func _init(main) -> void: g = main
	func match_start(): pass
	func turn_start(_p,_i): g.net_note()
	func turn_end(_p): pass
	func dice(_p,_v): pass
	func step(_p,_a,_b,_c): pass
	func gate(_p,_t,_g): pass
	func lap(_p,_t,_g): pass
	func spell(_p,_i,_t): pass
	func drew(_p,_i): pass
	func gain(_p,_g,_w): pass
	func tile_hit(_t,_d,_e,_k): pass
	func tile_changed(_t): pass
	func warp(_p,_t,_f := false): pass
	func event(_k,_t,_i): pass
	func summon(_p,_t): pass
	func level_up(_p,_t): pass
	func moved(_p,_a,_b): pass
	func toll(_p,_o,_f,_t): pass
	func sold(_p,_t,_g,_s): pass
	func bankrupt(_p): pass
	func battle_begin(_b): pass
	func battle_item(_b,_s): pass
	func battle_fight(_b,_r): pass
	func battle_end(_b,_r): pass
	func game_over(w): await g.game_over(w)
class Halt:
	signal never
	var hit := false                     # 舊對局已經停住
	func _x(): hit = true; await never
	func match_start(): await _x()
	func turn_start(_p,_i): await _x()
	func turn_end(_p): await _x()
	func dice(_p,_v): await _x()
	func step(_p,_a,_b,_c): await _x()
	func gate(_p,_t,_g): await _x()
	func lap(_p,_t,_g): await _x()
	func spell(_p,_i,_t): await _x()
	func drew(_p,_i): await _x()
	func gain(_p,_g,_w): await _x()
	func tile_hit(_t,_d,_e,_k): await _x()
	func tile_changed(_t): await _x()
	func warp(_p,_t,_f := false): await _x()
	func event(_k,_t,_i): await _x()
	func summon(_p,_t): await _x()
	func level_up(_p,_t): await _x()
	func moved(_p,_a,_b): await _x()
	func toll(_p,_o,_f,_t): await _x()
	func sold(_p,_t,_g,_s): await _x()
	func bankrupt(_p): await _x()
	func battle_begin(_b): await _x()
	func battle_item(_b,_s): await _x()
	func battle_fight(_b,_r): await _x()
	func battle_end(_b,_r): await _x()
	func game_over(_w): await _x()
	func choose_spell(_p): await _x()
	func choose_dice(_p): await _x()
	func choose_dir(_p, _o, _s): await _x()
	func choose_land(_p, _c): await _x()
	func choose_item(_p, _b, _s): await _x()
	func choose_sell(_p, _s): await _x()
	func choose_ferry(_p, _d): await _x()
	func choose_discard(_p): await _x()
