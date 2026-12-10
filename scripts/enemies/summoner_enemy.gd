extends "res://scripts/enemies/enemy_base.gd"
## Summoner (wave 41+): menjaga jarak dan membuka PORTAL di dekat pemain. Portal yang tidak
## ditembak dalam 2 detik memanggil drone. Maksimal 2 portal sekaligus. Portal ikut hilang saat ia mati.

signal summon_request(id: String, count: int)

const PORTAL := preload("res://scripts/enemies/portal.gd")

func _init() -> void:
	type_id = "summoner"
	climb_range = 0.0

func _portals() -> Array:
	var mine: Array = []
	for p in get_tree().get_nodes_in_group("portals"):
		if p.owner_enemy == self:
			mine.append(p)
	return mine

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
	if cd <= 0.0 and _portals().size() < 2:
		_begin_windup("portal", float(cfg.windup), false, false)

func _execute(_kind: String) -> float:
	var p: Node2D = PORTAL.new()
	get_parent().add_child(p)
	var x := clampf(player.global_position.x + randf_range(-90.0, 90.0), 60.0, GameConfig.ARENA_W - 60.0)
	p.global_position = Vector2(x, global_position.y)
	p.setup(self, float(cfg.portal_time))
	Fx.ring(p.global_position + Vector2(0.0, -22.0), Color("a58cff"))
	Sfx.play("flash", -10.0, 0.6)
	cd = float(cfg.portal_cd) * aggression
	return float(cfg.recover)

func _die() -> void:
	for p in _portals():
		p.queue_free()
	super._die()

func _draw_sprite() -> void:
	var step := int(_anim * 6.0) % 2 if absf(velocity.x) > 5.0 else 0
	var raise := 0.0
	if state == "windup":
		raise = -10.0 * clampf(1.0 - state_t / (float(cfg.windup) * aggression), 0.0, 1.0)
	draw_rect(Rect2(-8, -12, 6, 12 - step), _col(Color("2a1f3a")))
	draw_rect(Rect2(2, -12, 6, 11 + step), _col(Color("2a1f3a")))
	draw_rect(Rect2(-10, -34, 20, 24), _col(Color("5a3f8a")))
	draw_rect(Rect2(-10, -34, 20, 3), _col(Color("8a6ac0")))
	draw_rect(Rect2(-7, -46, 14, 13), _col(Color("3a2a5a")))
	draw_rect(Rect2(1, -41, 4, 3), _col(Color("e0d0ff")))
	draw_rect(Rect2(8, -32 + raise, 4, 18), _col(Color("8a6a4a")))
	draw_rect(Rect2(6, -36 + raise, 8, 6), _col(Color("c9a8ff")))
