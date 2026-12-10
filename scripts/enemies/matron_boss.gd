extends "res://scripts/enemies/boss.gd"
## Boss 2 "Matron" (udara). Berbeda dari Warden:
## - bombrun: terbang menyapu arena sambil menjatuhkan bom (terus bergerak / dash)
## - dive: menukik ke pemain (PINK = bisa diblok). Mendarat di lantai = terhuyung & terbuka 2 detik
## - fase 2: + volley bulu (pink selang-seling) dan memanggil drone
## - fase 3: bom lebih rapat, lebih sering memanggil drone
## Titik lemah: kepala; saat mendarat damage +25%. Kebal flash.

signal summon_request(id: String, count: int)

const PROJ := preload("res://scripts/projectiles/enemy_projectile.gd")

var _run_dir := 1
var _target_y := 0.0
var _bomb_t := 0.0
var _dive_vec := Vector2.ZERO

func _init() -> void:
	type_id = "matron"
	boss_name = "MATRON"
	is_boss = true
	flying = true

func _ai(delta: float) -> void:
	match state:
		"transition":
			velocity = Vector2.ZERO
			state_t -= delta
			_invuln = maxf(state_t, 0.0)
			if state_t <= 0.0:
				_invuln = 0.0
				state = "idle"
				cd = 0.6
		"bombrun":
			_do_bombrun(delta)
		"dive":
			_do_dive(delta)
		_:
			_choose(delta)

func _drone_count() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.type_id == "flyer":
			n += 1
	return n

func _deck() -> Array[String]:
	match phase:
		1: return ["bombrun", "dive", "dive"]
		2: return ["bombrun", "dive", "volley", "summon"]
	return ["bombrun", "bombrun", "dive", "volley", "summon"]

## Menukik = pembuka celah (mendarat terhuyung 2 detik).
func _opener() -> String:
	return "dive"

func _intro_move(n: int) -> String:
	return "volley" if n == 2 else ""

func _card_ok(card: String, _d: float) -> bool:
	return _drone_count() < 3 if card == "summon" else true

func _card_patience(_card_name: String) -> float:
	return 0.0

func _choose(delta: float) -> void:
	flying = true
	_face_player()
	var target := Vector2(player.global_position.x + sin(_anim * 0.7) * 180.0,
		player.global_position.y - 140.0)
	velocity = ((target - global_position) * 2.0).limit_length(spd())
	if cd > 0.0:
		return
	match _next_attack(delta, 0.0):
		"bombrun": _begin_windup("bombrun", 0.8, false)
		"dive": _begin_windup("dive", 0.7, true)
		"volley": _begin_windup("volley", 0.7, true)            # bulu pink: bisa diblok
		"summon": _begin_windup("summon", 0.9, false, false)

func _execute(kind: String) -> float:
	var cool := (1.6 - 0.3 * (phase - 1)) * aggression
	match kind:
		"bombrun":
			state = "bombrun"
			state_t = 4.0
			_run_dir = 1 if global_position.x < GameConfig.ARENA_W * 0.5 else -1
			_target_y = player.global_position.y - 150.0
			_bomb_t = 0.0
			cd = cool
			return 0.0
		"dive":
			state = "dive"
			state_t = 1.5
			_dive_vec = (player.global_position + Vector2(0.0, -18.0) - global_position).normalized() * 380.0
			_hit_done = false
			cd = cool
			return 0.0
		"volley":
			for i in 6:
				var a := lerpf(PI * 0.2, PI * 0.8, i / 5.0)
				var p: Node2D = PROJ.new()
				get_parent().add_child(p)
				p.global_position = global_position + Vector2(0.0, -10.0)
				p.setup(Vector2.from_angle(a), 190.0, float(cfg.volley_damage), true, "orb")
			Sfx.play("enemy_shot", -4.0, 0.7)
			cd = cool
			return 0.6
		"summon":
			summon_request.emit("flyer", 2 if phase < 3 else 3)
			Sfx.play("roar", -4.0)
			cd = cool + 1.0
			return 0.8
	return 0.4

func _do_bombrun(delta: float) -> void:
	state_t -= delta
	velocity = Vector2(_run_dir * 300.0, clampf((_target_y - global_position.y) * 3.0, -200.0, 200.0))
	_bomb_t -= delta
	if _bomb_t <= 0.0:
		var b: Node2D = PROJ.new()
		get_parent().add_child(b)
		b.global_position = global_position + Vector2(0.0, 6.0)
		b.setup(Vector2.DOWN, 0.0, float(cfg.bomb_damage), false, "bomb")
		b.velocity = Vector2(_run_dir * 80.0, 30.0)
		Sfx.play("throw", -8.0, 0.6)
		_bomb_t = 0.22 - 0.04 * (phase - 1)
	var out := (_run_dir > 0 and global_position.x > GameConfig.ARENA_W - 80.0) or (_run_dir < 0 and global_position.x < 80.0)
	if out or state_t <= 0.0:
		state = "recover"
		state_t = 0.6

func _do_dive(delta: float) -> void:
	state_t -= delta
	velocity = _dive_vec
	if not _hit_done and get_hurtbox().intersects(player.get_hurtbox()):
		if player.receive_attack(float(cfg.dive_damage), self, true) == "hit":
			_hit_done = true
	if state == "stagger":
		return
	if is_on_floor() or is_on_wall():
		flying = false
		Fx.shake(5.0)
		Sfx.play("explosion", -4.0)
		stagger(2.0)   # mendarat -> terbuka
	elif state_t <= 0.0:
		state = "recover"
		state_t = 0.5

func _draw_sprite() -> void:
	var fast := state == "dive" or state == "bombrun"
	var flap := sin(_anim * (26.0 if fast else 12.0)) * (12.0 if flying else 3.0)
	var wing := Color("5a3f7a") if phase < 3 else Color("8a3f5a")
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -26), Vector2(-46, -34 - flap), Vector2(-40, -20 - flap * 0.5), Vector2(-8, -16)]), _col(wing))
	draw_colored_polygon(PackedVector2Array([Vector2(8, -26), Vector2(46, -34 + flap), Vector2(40, -20 + flap * 0.5), Vector2(8, -16)]), _col(wing))
	draw_rect(Rect2(-13, -34, 26, 28), _col(Color("3f2f58")))
	draw_rect(Rect2(-13, -34, 26, 4), _col(Color("6a5090")))
	draw_rect(Rect2(-7, -44, 14, 12), _col(Color("4a3a66")))
	draw_rect(Rect2(6, -39, 9, 4), _col(Color("ffb030")))
	draw_rect(Rect2(1, -40, 4, 3), _col(Color("ff3030")))
	if _outline:
		return
	if state == "windup" and attack_kind == "dive":
		draw_rect(Rect2(-14, -36, 28, 32), Color(1, 0.4, 0.8, 0.25))
	if state == "transition":
		draw_rect(Rect2(-46, -46, 92, 44), Color(1, 0.3, 0.2, 0.25))
