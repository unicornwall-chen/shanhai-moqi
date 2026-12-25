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
	func match_start(): await never
	func turn_start(_p,_i): await never
	func turn_end(_p): await never
	func dice(_p,_v): await never
	func step(_p,_a,_b,_c): await never
	func gate(_p,_t,_g): await never
	func lap(_p,_t,_g): await never
	func spell(_p,_i,_t): await never
	func drew(_p,_i): await never
	func gain(_p,_g,_w): await never
	func tile_hit(_t,_d,_e,_k): await never
	func tile_changed(_t): await never
	func warp(_p,_t,_f := false): await never
	func event(_k,_t,_i): await never
	func summon(_p,_t): await never
	func level_up(_p,_t): await never
	func moved(_p,_a,_b): await never
	func toll(_p,_o,_f,_t): await never
	func sold(_p,_t,_g,_s): await never
	func bankrupt(_p): await never
	func battle_begin(_b): await never
	func battle_item(_b,_s): await never
	func battle_fight(_b,_r): await never
	func battle_end(_b,_r): await never
	func game_over(_w): await never
