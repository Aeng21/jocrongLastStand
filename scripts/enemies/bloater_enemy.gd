extends "res://scripts/enemies/enemy_base.gd"
## Bloater (muncul setelah boss 1): berlari lalu meledak di dekat pemain.
## Juga meledak saat mati, jadi tembak dari jauh. Ledakan melukai musuh lain (reaksi berantai).

var _exploded := false

func _init() -> void:
	type_id = "bloater"

func _ai(_delta: float) -> void:
	_face_player()
	# Meledak hanya bila sejajar dengan pemain. Jika pemain di platform di atasnya, ia ikut naik
	# lewat tangga (navigasi di basis musuh), tidak diam di bawah lalu meledak.
	var player_above: bool = global_position.y - player.global_position.y > 30.0
	if absf(_dx()) > float(cfg.trigger_range) or player_above or not is_on_floor():
		state = "chase"
		velocity.x = facing * spd()
	else:
		velocity.x = 0.0
		_begin_windup("boom", float(cfg.windup), false)

func _execute(_kind: String) -> float:
	_explode_once()
	if is_dummy and dummy_immortal:
		_exploded = false
		return 1.2
	health.take_damage(99999.0)
	return 0.0

func _die() -> void:
	if is_dummy and dummy_immortal:
		return
	_explode_once()
	super._die()

func _explode_once() -> void:
	if _exploded:
		return
	_exploded = true
	var c := global_position + Vector2(0.0, -height * 0.5)
	var r: float = float(cfg.radius)
	Fx.explosion(c, r, Color("a6d13a"))
	Sfx.play("explosion", -4.0)
	Fx.shake(4.0)
	var p := get_tree().get_first_node_in_group("player")
	if p and not p.health.dead:
		if Rect2(c.x - r, c.y - r, r * 2.0, r * 2.0).intersects(p.get_hurtbox()):
			p.receive_attack(float(cfg.damage), self, false)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and e.global_position.distance_to(c) < r + 10.0:
			e.take_hit(float(cfg.blast_dmg_enemies), Vector2.RIGHT, 120.0, Vector2.ZERO, 1.0, 1.0)

func _draw_sprite() -> void:
	var pulse := sin(_anim * (28.0 if state == "windup" else 8.0)) * 2.0
	var step := int(_anim * 9.0) % 2 if absf(velocity.x) > 5.0 else 0
	var warn := state == "windup" and int(_anim * 16.0) % 2 == 0
	draw_rect(Rect2(-8, -8, 6, 8 - step * 2), _col(Color("3a3a2a")))
	draw_rect(Rect2(3, -8, 6, 6 + step * 2), _col(Color("3a3a2a")))
	var body := Color("ff5a3a") if warn else Color("7aa02e")
	draw_rect(Rect2(-14 - pulse, -32 - pulse, 28 + pulse * 2.0, 26 + pulse), _col(body))
	draw_rect(Rect2(-10, -28, 6, 6), _col(Color("c8e65a")))
	draw_rect(Rect2(3, -22, 7, 7), _col(Color("c8e65a")))
	draw_rect(Rect2(-5, -38, 10, 8), _col(Color("5c7a22")))
	draw_rect(Rect2(1, -36, 3, 3), _col(Color("ffe03a")))
