extends "res://scripts/enemies/enemy_base.gd"
## Spitter (wave 31+): menjaga jarak dan meludahkan asam melengkung. Asam meninggalkan
## genangan 5 detik di lantai/platform tempat ia mendarat -> jangan berdiri di situ.

const PROJ := preload("res://scripts/projectiles/enemy_projectile.gd")

func _init() -> void:
	type_id = "spitter"
	climb_range = 0.0

func _ai(_delta: float) -> void:
	_face_player()
	var d := absf(_dx())
	if d < float(cfg.min_dist):
		velocity.x = -facing * spd()
		state = "retreat"
	elif d > float(cfg.max_dist):
		velocity.x = facing * spd()
		state = "chase"
	else:
		velocity.x = 0.0
		state = "idle"
	if cd <= 0.0 and d < float(cfg.detect):
		_begin_windup("spit", float(cfg.windup), false, false)

func _execute(_kind: String) -> float:
	var p: Node2D = PROJ.new()
	get_parent().add_child(p)
	var from := global_position + Vector2(facing * 12.0, -34.0)
	p.global_position = from
	p.setup(Vector2.RIGHT, 0.0, float(cfg.damage), false, "lob")
	var dx := player.global_position.x - from.x
	var t := clampf(absf(dx) / 240.0, 0.6, 1.3)
	var dy := player.global_position.y - from.y
	p.velocity = Vector2(dx / t, (dy - 0.5 * 520.0 * t * t) / t)
	p.pool_w = float(cfg.pool_w)
	p.pool_burn = float(cfg.pool_burn)
	p.pool_dmg = float(cfg.damage)
	p.pool_color = Color("9be03a")
	Sfx.play("enemy_shot", -6.0, 0.6)
	cd = float(cfg.cooldown) * aggression
	return float(cfg.recover)

func _draw_sprite() -> void:
	var step := int(_anim * 6.0) % 2 if absf(velocity.x) > 5.0 else 0
	var swell := 0.0
	if state == "windup":
		swell = 5.0 * clampf(1.0 - state_t / (float(cfg.windup) * aggression), 0.0, 1.0)
	draw_rect(Rect2(-7, -12, 5, 12 - step), _col(Color("3a4a2a")))
	draw_rect(Rect2(2, -12, 5, 11 + step), _col(Color("3a4a2a")))
	draw_rect(Rect2(-9, -32, 18, 21), _col(Color("5a7a3a")))
	draw_rect(Rect2(-9, -32, 18, 3), _col(Color("7aa04a")))
	draw_rect(Rect2(-6, -44, 12, 12), _col(Color("6a8a46")))
	draw_rect(Rect2(1, -40, 4, 3), _col(Color("e8ff5a")))
	# kantung asam di leher yang menggembung sebelum meludah
	draw_rect(Rect2(-4 - swell * 0.5, -30, 8 + swell, 8 + swell), _col(Color("b6ff4a")))
	draw_rect(Rect2(5, -40, 8 + swell, 4), _col(Color("4a6a2a")))
