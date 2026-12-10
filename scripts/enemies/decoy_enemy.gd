extends "res://scripts/enemies/enemy_base.gd"
## Klon palsu Duelist: HP 1, menyerang lemah (bisa diblok). Hilang saat boss mati.

func _init() -> void:
	type_id = "decoy"

func _ready() -> void:
	super._ready()
	add_to_group("boss_minions")

func _ai(_delta: float) -> void:
	_face_player()
	if absf(_dx()) > float(cfg.attack_range):
		state = "chase"
		velocity.x = facing * spd()
	else:
		velocity.x = 0.0
		if cd <= 0.0:
			_begin_windup("swing", float(cfg.windup), true)

func _execute(_kind: String) -> float:
	_melee_hit(float(cfg.attack_range) + 12.0, float(cfg.damage), true)
	cd = float(cfg.cooldown)
	return float(cfg.recover)

func _col(c: Color) -> Color:
	var base := super._col(c)
	return Color(base.r * 0.7, base.g * 0.8, base.b, 0.6)

func _draw_sprite() -> void:
	var step := int(_anim * 9.0) % 2 if absf(velocity.x) > 5.0 else 0
	draw_rect(Rect2(-6, -16, 5, 16 - step * 2), _col(Color("2a2f45")))
	draw_rect(Rect2(1, -16, 5, 14 + step * 2), _col(Color("2a2f45")))
	draw_rect(Rect2(-8, -34, 16, 20), _col(Color("5a6aa0")))
	draw_rect(Rect2(-5, -46, 10, 12), _col(Color("b8c0e0")))
	draw_rect(Rect2(8, -28, 26, 2), _col(Color("c8d0ff")))
