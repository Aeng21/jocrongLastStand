extends "res://scripts/enemies/enemy_base.gd"
## Hunter (wave 36+): pemburu lincah. Berjongkok sebentar (telegraph pink) lalu menerkam dalam
## lompatan tinggi (sampai ke platform). Terkaman bisa diblok atau dihindari dengan dash.

var _hit_done := false
var _pounce_t := 0.0

func _init() -> void:
	type_id = "hunter"

func _ai(delta: float) -> void:
	if state == "pounce":
		_pounce_t -= delta
		if not _hit_done and _melee_hit(24.0, float(cfg.damage), true) == "hit":
			_hit_done = true
		if is_on_floor() and _pounce_t <= 0.0:
			state = "recover"
			state_t = float(cfg.recover) * aggression
			cd = float(cfg.cooldown) * aggression
		return
	_face_player()
	if absf(_dx()) > float(cfg.pounce_range):
		state = "chase"
		velocity.x = facing * spd()
	else:
		velocity.x = 0.0
		state = "idle"
		# tidak menerkam ke pemain yang jauh lebih tinggi (harus naik lewat tangga dulu)
		if cd <= 0.0 and global_position.y - player.global_position.y < 50.0:
			_begin_windup("pounce", float(cfg.windup), true)

func _execute(_kind: String) -> float:
	state = "pounce"
	_pounce_t = 0.25
	_hit_done = false
	velocity = Vector2(clampf(_dx() / 0.6, -380.0, 380.0), float(GameConfig.PLAYER.jump_velocity))
	return 0.0

func _draw_sprite() -> void:
	var crouch := 9.0 if state == "windup" else 0.0
	var air := state == "pounce"
	var step := int(_anim * 12.0) % 2 if absf(velocity.x) > 5.0 else 0
	var lean := 8.0 if air else 3.0
	draw_rect(Rect2(-6, -10, 4, 10 - step * 2), _col(Color("2a3a30")))
	draw_rect(Rect2(2, -10, 4, 8 + step * 2), _col(Color("2a3a30")))
	draw_rect(Rect2(-7 + lean * 0.4, -26 + crouch, 14, 16), _col(Color("3a6a50")))
	draw_rect(Rect2(-5 + lean, -37 + crouch, 11, 11), _col(Color("5a9a78")))
	draw_rect(Rect2(3 + lean, -33 + crouch, 3, 3), _col(Color("ff5a3a")))
	# cakar panjang
	draw_rect(Rect2(6 + lean, -22 + crouch, 16 if air else 10, 3), _col(Color("c8e8d8")))
	draw_rect(Rect2(-12, -28 + crouch, 8, 3), _col(Color("2a4a38")))
