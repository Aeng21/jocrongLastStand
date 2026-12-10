extends "res://scripts/enemies/enemy_base.gd"
## Phantom (muncul setelah boss 2): setengah transparan, berkedip ke belakang pemain
## lalu menebas cepat. Tebasan bisa diblok atau dihindari dengan dash.

func _init() -> void:
	type_id = "phantom"

func _col(c: Color) -> Color:
	var base := super._col(c)
	var a := 0.4 if (state == "chase" or state == "idle") else 1.0
	return Color(base.r, base.g, base.b, a)

func _ai(_delta: float) -> void:
	_face_player()
	var d := absf(_dx())
	if d > float(cfg.blink_range):
		state = "chase"
		velocity.x = facing * spd()
	else:
		velocity.x = 0.0
		state = "idle"
		if cd <= 0.0:
			_begin_windup("blink", float(cfg.blink_windup), false, false)

func _execute(kind: String) -> float:
	if kind == "blink":
		Fx.ring(global_position + Vector2(0.0, -height * 0.5), Color("a58cff"))
		var behind: float = player.global_position.x - player.facing * 46.0
		global_position.x = clampf(behind, 40.0, GameConfig.ARENA_W - 40.0)
		Fx.ring(global_position + Vector2(0.0, -height * 0.5), Color("a58cff"))
		_face_player()
		_begin_windup("slash", float(cfg.slash_windup), true)
		return 0.0
	_melee_hit(float(cfg.reach), float(cfg.damage), true)
	cd = float(cfg.cooldown) * aggression
	return float(cfg.recover)

func _draw_sprite() -> void:
	var sway := sin(_anim * 6.0) * 2.0
	var raise := 0.0
	if state == "windup" and attack_kind == "slash":
		raise = -16.0 * clampf(1.0 - state_t / (float(cfg.slash_windup) * aggression), 0.0, 1.0)
	draw_rect(Rect2(-9 + sway, -12, 18, 12), _col(Color("3a2f55")))
	draw_rect(Rect2(-8, -34, 16, 24), _col(Color("52407a")))
	draw_rect(Rect2(-10 + sway, -22, 4, 14), _col(Color("3a2f55")))
	draw_rect(Rect2(-6, -46, 12, 12), _col(Color("2a2040")))
	draw_rect(Rect2(1, -42, 4, 3), _col(Color("c9b8ff")))
	draw_rect(Rect2(6, -32 + raise, 18, 3), _col(Color("c9b8ff")))
