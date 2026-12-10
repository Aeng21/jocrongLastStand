extends "res://scripts/enemies/enemy_base.gd"
## Ranged: menjaga jarak dan menembak. Tembakan tinggi (hindari dengan crouch),
## rendah (lompat/dash), dan tiap tembakan ke-3 berwarna pink (bisa diblok).

var _shots := 0
var _next_high := true

func _init() -> void:
	type_id = "ranged"
	climb_range = 0.0

func _ai(_delta: float) -> void:
	_face_player()
	var d := absf(_dx())
	var away := -facing
	if d < float(cfg.min_dist):
		velocity.x = away * spd()
		state = "retreat"
	elif d > float(cfg.max_dist):
		velocity.x = facing * spd()
		state = "chase"
	else:
		velocity.x = 0.0
		state = "idle"
	if cd <= 0.0 and d < float(cfg.detect):
		_begin_windup("high" if _next_high else "low", float(cfg.windup), false, false)

func _execute(kind: String) -> float:
	_shots += 1
	var pink := true   # semua tembakan bisa diblok perisai
	var y := -34.0 if kind == "high" else -6.0
	var dir := Vector2(facing, 0.0)
	if absf(player.global_position.y - global_position.y) > 30.0:   # pemain di platform: bidik ke atas
		var from := global_position + Vector2(facing * width * 0.5, y)
		dir = (player.global_position + Vector2(0.0, -22.0) - from).normalized()
	shoot(y, dir, float(cfg.proj_speed), float(cfg.damage), pink)
	_next_high = not _next_high
	cd = float(cfg.cooldown) * aggression
	return float(cfg.recover)

func _draw_sprite() -> void:
	var moving := absf(velocity.x) > 5.0
	var step := int(_anim * 7.0) % 2 if moving else 0
	draw_rect(Rect2(-7, -12, 5, 12 - step), _col(Color("2a2036")))
	draw_rect(Rect2(2, -12, 5, 11 + step), _col(Color("2a2036")))
	draw_rect(Rect2(-9, -32, 18, 21), _col(Color("4b2f66")))
	draw_rect(Rect2(-7, -44, 14, 13), _col(Color("33214a")))
	draw_rect(Rect2(1, -39, 4, 3), _col(Color("d6a8ff")))
	draw_rect(Rect2(6, -28, 8, 5), _col(Color("4b2f66")))
	# orb di tangan, membesar saat bersiap menembak
	var charge := 0.0
	if state == "windup":
		charge = 1.0 - state_t / (float(cfg.windup) * aggression)
	var r := 2.0 + charge * 3.0
	draw_rect(Rect2(14 - r, -26 - r, r * 2.0, r * 2.0), _col(Color("ff6ad5") if _shots % 3 == 2 else Color("ff4040")))
