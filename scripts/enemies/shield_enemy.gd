extends "res://scripts/enemies/enemy_base.gd"
## Shield Bearer (wave 26+): perisai depan menahan tembakan (handgun/TMP 0%, shotgun 30%,
## sniper 85%, pisau 60%). Dari belakang damage penuh. 3 tebasan pisau = perisai pecah 4 detik.

var shield_t := 0.0

func _init() -> void:
	type_id = "shield"

func _physics_process(delta: float) -> void:
	shield_t = maxf(shield_t - delta, 0.0)
	super._physics_process(delta)

func _damage_mult(dir: Vector2, _hit_pos: Vector2, armor_pierce: float) -> float:
	if shield_t > 0.0 or dir.x * facing > 0.0:
		return 1.0
	return armor_pierce

var _knife_hits := 0

func on_knife_hit() -> void:
	_knife_hits += 1
	if _knife_hits >= 3 and shield_t <= 0.0:
		_knife_hits = 0
		shield_t = float(cfg.shield_break)
		Fx.popup(global_position + Vector2(0.0, -height - 16.0), "PERISAI PECAH", Color("7fdcff"))

func _ai(_delta: float) -> void:
	_face_player()
	if absf(_dx()) > float(cfg.attack_range):
		state = "chase"
		velocity.x = facing * spd()
	else:
		state = "idle"
		velocity.x = 0.0
		if cd <= 0.0:
			_begin_windup("bash", float(cfg.windup), true)

func _execute(_kind: String) -> float:
	_melee_hit(float(cfg.attack_range) + 12.0, float(cfg.damage), true)
	cd = float(cfg.cooldown) * aggression
	return float(cfg.recover)

func _draw_sprite() -> void:
	var step := int(_anim * 5.0) % 2 if absf(velocity.x) > 5.0 else 0
	var bash := 0.0
	if state == "windup":
		bash = 8.0 * clampf(1.0 - state_t / (float(cfg.windup) * aggression), 0.0, 1.0)
	draw_rect(Rect2(-8, -14, 7, 14 - step * 2), _col(Color("2a3040")))
	draw_rect(Rect2(1, -14, 7, 12 + step * 2), _col(Color("2a3040")))
	draw_rect(Rect2(-10, -34, 20, 22), _col(Color("5a6a8a")))
	draw_rect(Rect2(-7, -46, 14, 12), _col(Color("46526a")))
	draw_rect(Rect2(2, -42, 4, 3), _col(Color("ffcf5a")))
	if shield_t > 0.0:
		# perisai pecah: serpihan di tanah
		draw_rect(Rect2(10, -6, 10, 4), _col(Color("6a7a9a")))
	else:
		draw_rect(Rect2(10 + bash, -42, 10, 34), _col(Color("8a9ac0")))
		draw_rect(Rect2(10 + bash, -42, 10, 4), _col(Color("b0c0e0")))
		draw_rect(Rect2(13 + bash, -30, 4, 10), _col(Color("d4af37")))
