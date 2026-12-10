extends "res://scripts/enemies/enemy_base.gd"
## Armored: armor depan menahan sebagian besar damage (handgun hampir tidak berguna).
## Titik lemah: punggung (vent merah) dan peluru berdaya tembus tinggi (sniper).

func _init() -> void:
	type_id = "armored"

func _damage_mult(dir: Vector2, _hit_pos: Vector2, armor_pierce: float) -> float:
	var from_behind := dir.x * facing > 0.0   # peluru melaju searah hadap musuh
	if from_behind:
		return 1.0
	return 1.0 - float(cfg.armor_front) * (1.0 - armor_pierce)

func _ai(_delta: float) -> void:
	_face_player()
	if absf(_dx()) > float(cfg.attack_range):
		state = "chase"
		velocity.x = facing * spd()
	else:
		state = "idle"
		velocity.x = 0.0
		if cd <= 0.0:
			_begin_windup("slash", float(cfg.windup), true)

func _execute(_kind: String) -> float:
	_melee_hit(float(cfg.attack_range) + 12.0, float(cfg.damage), true)
	cd = float(cfg.cooldown) * aggression
	return float(cfg.recover)

func _draw_sprite() -> void:
	var moving := absf(velocity.x) > 5.0
	var step := int(_anim * 5.0) % 2 if moving else 0
	var raise := 0.0
	if state == "windup":
		raise = -14.0 * clampf(1.0 - state_t / (float(cfg.windup) * aggression), 0.0, 1.0)
	draw_rect(Rect2(-9, -14, 8, 14 - step * 2), _col(Color("3a3f48")))
	draw_rect(Rect2(1, -14, 8, 12 + step * 2), _col(Color("3a3f48")))
	draw_rect(Rect2(-13, -34, 26, 21), _col(Color("6c7480")))
	draw_rect(Rect2(-13, -34, 26, 3), _col(Color("8d96a3")))
	draw_rect(Rect2(-7, -46, 14, 12), _col(Color("59616d")))
	draw_rect(Rect2(1, -42, 5, 3), _col(Color("ffcf5a")))
	# pelat depan tebal
	draw_rect(Rect2(6, -36, 8, 24), _col(Color("9aa3b0")))
	# titik lemah di punggung
	draw_rect(Rect2(-15, -30, 3, 10), _col(Color("ff3a3a")))
	draw_rect(Rect2(8, -30 + raise, 14, 5), _col(Color("6c7480")))
