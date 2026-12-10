extends "res://scripts/enemies/enemy_base.gd"
## Drone: terbang, melayang di atas pemain lalu menjatuhkan bom (merah = tidak bisa diblok).
## Hindari dengan bergerak/dash, atau tembak ke atas (HP kecil).

const PROJ := preload("res://scripts/projectiles/enemy_projectile.gd")

func _init() -> void:
	type_id = "flyer"
	flying = true

func _ai(_delta: float) -> void:
	_face_player()
	var target := Vector2(player.global_position.x + sin(_anim * 0.9) * 140.0,
		player.global_position.y - float(cfg.hover_height))
	velocity = ((target - global_position) * 2.0).limit_length(spd())
	state = "chase"
	if cd <= 0.0 and absf(player.global_position.x - global_position.x) < 70.0:
		_begin_windup("bomb", float(cfg.windup), false)

func _execute(_kind: String) -> float:
	var b: Node2D = PROJ.new()
	get_parent().add_child(b)
	b.global_position = global_position + Vector2(0.0, -2.0)
	b.setup(Vector2.DOWN, 0.0, float(cfg.damage), false, "bomb")
	b.velocity = Vector2(velocity.x * 0.3, 40.0)
	Sfx.play("throw", -6.0, 0.7)
	cd = float(cfg.cooldown) * aggression
	return float(cfg.recover)

func _draw_sprite() -> void:
	var flap := sin(_anim * 22.0) * 5.0
	# sayap
	draw_rect(Rect2(-22, -17 + flap * 0.4, 13, 3), _col(Color("2a2330")))
	draw_rect(Rect2(9, -17 - flap * 0.4, 13, 3), _col(Color("2a2330")))
	draw_rect(Rect2(-19, -17 - flap, 9, 4), _col(Color("43384f")))
	draw_rect(Rect2(10, -17 + flap, 9, 4), _col(Color("43384f")))
	# badan
	draw_rect(Rect2(-8, -18, 16, 12), _col(Color("585066")))
	draw_rect(Rect2(-8, -18, 16, 3), _col(Color("7a7090")))
	draw_rect(Rect2(2, -14, 4, 3), _col(Color("ff3a3a")))
	# bom di perut saat bersiap menjatuhkan
	if state == "windup":
		var blink := int(_anim * 14.0) % 2 == 0
		draw_rect(Rect2(-4, -6, 8, 7), _col(Color("1f1f24")))
		if blink and not _outline:
			draw_rect(Rect2(-1, -4, 2, 2), Color("ff4040"))
