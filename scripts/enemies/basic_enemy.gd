extends "res://scripts/enemies/enemy_base.gd"
## Basic: mengejar dan memukul jarak dekat. Pukulannya bisa diblok perisai.

func _init() -> void:
	type_id = "basic"

func _ai(_delta: float) -> void:
	_face_player()
	if absf(_dx()) > float(cfg.attack_range):
		state = "chase"
		velocity.x = facing * spd()
	else:
		state = "idle"
		velocity.x = 0.0
		if cd <= 0.0:
			_begin_windup("swing", float(cfg.windup), true)

func _execute(_kind: String) -> float:
	_melee_hit(float(cfg.attack_range) + 10.0, float(cfg.damage), true)
	cd = float(cfg.cooldown) * aggression
	return float(cfg.recover)

func _draw_sprite() -> void:
	var moving := absf(velocity.x) > 5.0
	var step := int(_anim * 8.0) % 2 if moving else 0
	var raise := 0.0
	if state == "windup":
		raise = -12.0 * clampf(1.0 - state_t / (float(cfg.windup) * aggression), 0.0, 1.0)
	draw_rect(Rect2(-8, -14, 6, 14 - step * 2), _col(Color("2d3340")))
	draw_rect(Rect2(2, -14, 6, 12 + step * 2), _col(Color("2d3340")))
	draw_rect(Rect2(-9, -32, 18, 19), _col(Color("6b3b3b")))
	draw_rect(Rect2(-9, -20, 18, 3), _col(Color("4a2626")))
	draw_rect(Rect2(-6, -44, 12, 12), _col(Color("7d9a6a")))
	draw_rect(Rect2(2, -40, 3, 3), _col(Color("e03030")))
	draw_rect(Rect2(5, -30 + raise, 14, 5), _col(Color("7d9a6a")))
