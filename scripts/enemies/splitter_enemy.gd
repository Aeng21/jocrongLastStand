extends "res://scripts/enemies/enemy_base.gd"
## Splitter (wave 21+): kroco gemuk; saat mati pecah jadi 2 crawler cepat
## (WaveManager yang melahirkan crawler dan menghitungnya agar wave tidak selesai dini).

func _init() -> void:
	type_id = "splitter"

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
	var wob := sin(_anim * 5.0) * 1.5
	var step := int(_anim * 6.0) % 2 if absf(velocity.x) > 5.0 else 0
	var hurt := 1.0 - health.current / health.max_health if health else 0.0
	draw_rect(Rect2(-9, -10, 7, 10 - step * 2), _col(Color("4a2a3a")))
	draw_rect(Rect2(2, -10, 7, 8 + step * 2), _col(Color("4a2a3a")))
	draw_rect(Rect2(-13 - wob, -34, 26 + wob * 2.0, 26), _col(Color("9a4a6a")))
	draw_rect(Rect2(-13, -34, 26, 4), _col(Color("c06a8a")))
	# garis belah di tengah, makin lebar saat terluka
	draw_rect(Rect2(-1, -32, 2 + hurt * 3.0, 22), _col(Color("3a1a2a")))
	draw_rect(Rect2(-8, -46, 16, 14), _col(Color("b0607a")))
	draw_rect(Rect2(1, -42, 4, 4), _col(Color("ffe03a")))
	draw_rect(Rect2(-6, -42, 4, 4), _col(Color("ffe03a")))
	draw_rect(Rect2(8, -28, 12, 5), _col(Color("9a4a6a")))
