extends "res://scripts/enemies/enemy_base.gd"
## Fast: berlari lalu menerjang setelah berjongkok sebentar (telegraph).
## Terjangan bisa diblok atau dihindari dengan dash/lompat.

var _lunge_dir := 1
var _hit_done := false

func _init() -> void:
	type_id = "fast"

func _ai(delta: float) -> void:
	if state == "lunge":
		state_t -= delta
		velocity.x = _lunge_dir * float(cfg.lunge_speed)
		if not _hit_done:
			var res := _melee_hit(18.0, float(cfg.damage), true)
			if res == "hit":
				_hit_done = true
		if state_t <= 0.0 or is_on_wall():
			state = "recover"
			state_t = float(cfg.recover) * aggression
			cd = float(cfg.cooldown) * aggression
		return
	_face_player()
	var d := absf(_dx())
	if d > float(cfg.lunge_range):
		state = "chase"
		velocity.x = facing * spd()
	else:
		velocity.x = 0.0
		if cd <= 0.0:
			_begin_windup("lunge", float(cfg.windup), true)

func _execute(_kind: String) -> float:
	state = "lunge"
	state_t = float(cfg.lunge_time)
	_lunge_dir = facing
	_hit_done = false
	return 0.0

func _draw_sprite() -> void:
	var crouch := 0.0
	if state == "windup":
		crouch = 8.0
	var lunging := state == "lunge"
	var step := int(_anim * 12.0) % 2 if absf(velocity.x) > 5.0 else 0
	var lean := 6.0 if lunging else 2.0
	draw_rect(Rect2(-6, -10, 4, 10 - step * 2), _col(Color("3d2b1f")))
	draw_rect(Rect2(2, -10, 4, 8 + step * 2), _col(Color("3d2b1f")))
	draw_rect(Rect2(-7 + lean * 0.5, -24 + crouch, 14, 15), _col(Color("8a4b2a")))
	draw_rect(Rect2(-4 + lean, -34 + crouch, 10, 10), _col(Color("b88a5a")))
	draw_rect(Rect2(2 + lean, -31 + crouch, 3, 3), _col(Color("ffa030")))
	draw_rect(Rect2(5 + lean, -22 + crouch, 14, 3), _col(Color("b88a5a")))
	if lunging and not _outline:
		for i in 3:
			draw_rect(Rect2(-12 - i * 8, -24 + i * 3, 8, 2), Color(1, 1, 1, 0.35 - i * 0.1))
