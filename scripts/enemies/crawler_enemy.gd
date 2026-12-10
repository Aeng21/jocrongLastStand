extends "res://scripts/enemies/enemy_base.gd"
## Crawler kecil dan cepat: anak buah Swarm Queen. Hilang saat boss mati.

func _init() -> void:
	type_id = "crawler"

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
			_begin_windup("bite", float(cfg.windup), true)

func _execute(_kind: String) -> float:
	_melee_hit(float(cfg.attack_range) + 8.0, float(cfg.damage), true)
	cd = float(cfg.cooldown)
	return float(cfg.recover)

func _draw_sprite() -> void:
	var s := int(_anim * 16.0) % 2
	draw_rect(Rect2(-9, -6 + s, 18, 6 - s), _col(Color("5a3a4a")))
	draw_rect(Rect2(-7, -12, 14, 8), _col(Color("8a4a5a")))
	draw_rect(Rect2(4, -10, 5, 5), _col(Color("b86a7a")))
	draw_rect(Rect2(6, -9, 2, 2), _col(Color("ffe03a")))
	draw_rect(Rect2(-10, -3, 3, 3 + s), _col(Color("3a2530")))
	draw_rect(Rect2(8, -3, 3, 3 + (1 - s)), _col(Color("3a2530")))
