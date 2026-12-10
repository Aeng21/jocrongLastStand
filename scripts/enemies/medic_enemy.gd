extends "res://scripts/enemies/enemy_base.gd"
## Medic (muncul setelah boss 3): menjaga jarak dan menyembuhkan musuh lain yang terluka.
## Tidak menyerang -> prioritaskan membunuhnya.

func _init() -> void:
	type_id = "medic"
	climb_range = 0.0

func _wounded() -> Array:
	var out: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or e.is_boss or e.dead:
			continue
		if e.global_position.distance_to(global_position) <= float(cfg.heal_range) \
				and e.health.current < e.health.max_health * 0.85:
			out.append(e)
	return out

func _ai(_delta: float) -> void:
	_face_player()
	var d := absf(_dx())
	var keep: float = float(cfg.keep_dist)
	if d < keep - 40.0:
		velocity.x = -facing * spd()
		state = "retreat"
	elif d > keep + 80.0:
		velocity.x = facing * spd()
		state = "chase"
	else:
		velocity.x = 0.0
		state = "idle"
	if cd <= 0.0 and not _wounded().is_empty():
		_begin_windup("heal", float(cfg.windup), false, false)

func _execute(_kind: String) -> float:
	for e in _wounded().slice(0, 3):
		e.health.heal(float(cfg.heal_amount))
		var c: Vector2 = e.global_position + Vector2(0.0, -e.height * 0.5)
		Fx.ring(c, Color("5fe08a"))
		Fx.popup(c + Vector2(0.0, -24.0), "+HP", Color("5fe08a"))
	Sfx.play("pickup", -4.0, 1.4)
	cd = float(cfg.cooldown) * aggression
	return float(cfg.recover)

func _draw_sprite() -> void:
	var step := int(_anim * 6.0) % 2 if absf(velocity.x) > 5.0 else 0
	if state == "windup" and not _outline:
		var k := 1.0 - state_t / (float(cfg.windup) * aggression)
		draw_circle(Vector2(0, -24), 18.0 * k, Color(0.4, 1.0, 0.55, 0.3))
	draw_rect(Rect2(-7, -10, 5, 10 - step), _col(Color("cfd8d0")))
	draw_rect(Rect2(2, -10, 5, 9 + step), _col(Color("cfd8d0")))
	draw_rect(Rect2(-9, -32, 18, 24), _col(Color("e8f0e8")))
	draw_rect(Rect2(-2, -28, 4, 12), _col(Color("2fb35a")))
	draw_rect(Rect2(-6, -22, 12, 4), _col(Color("2fb35a")))
	draw_rect(Rect2(-6, -44, 12, 12), _col(Color("d9c0a0")))
	draw_rect(Rect2(-7, -46, 14, 4), _col(Color("e8f0e8")))
	draw_rect(Rect2(2, -39, 3, 3), _col(Color("2a2a2a")))
