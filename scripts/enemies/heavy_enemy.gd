extends "res://scripts/enemies/enemy_base.gd"
## Heavy: health besar, hampir tidak terpental. Dua serangan:
## - swing (pink telegraph): bisa diblok.
## - slam (merah telegraph): gelombang tanah, tidak bisa diblok -> lompat / dash.

var _slam_cd := 2.5

func _init() -> void:
	type_id = "heavy"

func _ai(delta: float) -> void:
	_slam_cd = maxf(_slam_cd - delta, 0.0)
	_face_player()
	var d := absf(_dx())
	if d > float(cfg.attack_range):
		state = "chase"
		velocity.x = facing * spd()
	else:
		state = "idle"
		velocity.x = 0.0
	if cd > 0.0:
		return
	if _slam_cd <= 0.0 and d < 260.0:
		_begin_windup("slam", float(cfg.slam_windup), false)
	elif d <= float(cfg.attack_range):
		_begin_windup("swing", float(cfg.windup), true)

func _execute(kind: String) -> float:
	if kind == "slam":
		var w: Node2D = preload("res://scripts/projectiles/enemy_projectile.gd").new()
		get_parent().add_child(w)
		w.global_position = global_position + Vector2(facing * 24.0, 0.0)
		w.setup(Vector2(facing, 0.0), float(cfg.wave_speed), float(cfg.damage), false, "wave")
		Fx.shake(3.0)
		Sfx.play("explosion", -8.0, 1.3)
		_slam_cd = float(cfg.slam_cd) * aggression
		cd = 0.8 * aggression
		return float(cfg.recover)
	_melee_hit(float(cfg.attack_range) + 14.0, float(cfg.damage), true)
	cd = float(cfg.cooldown) * aggression
	return float(cfg.recover)

func _draw_sprite() -> void:
	var step := int(_anim * 4.0) % 2 if absf(velocity.x) > 5.0 else 0
	var t := 0.0
	if state == "windup":
		var total: float = float(cfg.slam_windup) if attack_kind == "slam" else float(cfg.windup)
		t = clampf(1.0 - state_t / (total * aggression), 0.0, 1.0)
	var raise := -22.0 * t
	draw_rect(Rect2(-13, -18, 11, 18 - step * 2), _col(Color("2b2430")))
	draw_rect(Rect2(2, -18, 11, 16 + step * 2), _col(Color("2b2430")))
	draw_rect(Rect2(-18, -46, 36, 30), _col(Color("5c3a3a")))
	draw_rect(Rect2(-18, -30, 36, 4), _col(Color("3a2424")))
	draw_rect(Rect2(-8, -60, 16, 14), _col(Color("8a6a5a")))
	draw_rect(Rect2(2, -55, 5, 4), _col(Color("ff4040")))
	draw_rect(Rect2(10, -44 + raise, 22, 10), _col(Color("8a6a5a")))
	draw_rect(Rect2(26, -50 + raise, 10, 22), _col(Color("4a4a52")))
