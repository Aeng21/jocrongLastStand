extends "res://scripts/enemies/boss.gd"
## Boss wave 35 "Warden Prime": rematch dengan gerakan Warden + hal baru. 4 fase.
## - ARMOR BERGANTIAN: tiap 7 detik sisi berarmor berpindah (depan <-> belakang).
##   Sisi berarmor menahan 80% damage, sisi terbuka +30%. Perhatikan pelat emas!
## - leap: melompat ke posisi pemain, gelombang tanah saat mendarat (dash/lompat).
## - Memakai ulang swipe/slam/charge/volley/quake milik Warden.

const PROJ := preload("res://scripts/projectiles/enemy_projectile.gd")

var armor_front := true
var _armor_t := 7.0
var _leap_t := 0.0

func _init() -> void:
	type_id = "primewarden"
	boss_name = "WARDEN PRIME"
	is_boss = true

func _physics_process(delta: float) -> void:
	if not dead:
		_armor_t -= delta
		if _armor_t <= 0.0:
			armor_front = not armor_front
			_armor_t = 7.0 - 1.0 * (phase - 1)
			Fx.ring(global_position + Vector2(0.0, -height * 0.5), Color("ffd36b"))
			Fx.popup(global_position + Vector2(0.0, -height - 14.0), "ARMOR BERPINDAH", Color("ffd36b"))
	super._physics_process(delta)

func _damage_mult(dir: Vector2, _hit_pos: Vector2, armor_pierce: float) -> float:
	var from_behind := dir.x * facing > 0.0
	var armored := (not from_behind) == armor_front
	if armored:
		return 0.2 + 0.8 * armor_pierce * 0.5
	return 1.3

func _deck() -> Array[String]:
	match phase:
		1: return ["slam", "leap", "swipe", "swipe"]
		2: return ["slam", "leap", "swipe", "charge", "volley"]
		3: return ["slam", "leap", "swipe", "charge", "volley", "quake"]
	return ["quake", "charge", "leap", "swipe", "slam", "volley"]

func _intro_move(n: int) -> String:
	match n:
		2: return "charge"
		3: return "quake"
	return ""

func _card_ok(card: String, d: float) -> bool:
	return d < 100.0 if card == "swipe" else true

func _choose(delta: float) -> void:
	_face_player()
	var d := absf(_dx())
	var pick := _next_attack(delta, d) if cd <= 0.0 else ""
	if pick == "":
		velocity.x = facing * spd() if d > 70.0 else 0.0
		return
	velocity.x = 0.0
	match pick:
		"swipe": _begin_windup("swipe", 0.7, true)
		"slam": _begin_windup("slam", 0.9, false)
		"charge": _begin_windup("charge", 0.9, true, true, true)
		"volley": _begin_windup("volley", 0.6, true)
		"quake": _begin_windup("quake", 0.6, false)
		"leap": _begin_windup("leap", 0.6, false)

func _execute(kind: String) -> float:
	if kind == "leap":
		state = "leap"
		_leap_t = 0.25
		velocity = Vector2(clampf(_dx() / 0.75, -380.0, 380.0), -520.0)
		cd = (1.3 - 0.2 * (phase - 1)) * aggression
		return 0.0
	return super._execute(kind)

func _ai(delta: float) -> void:
	if state != "leap":
		super._ai(delta)
		return
	_leap_t -= delta
	if _leap_t <= 0.0 and is_on_floor():
		velocity.x = 0.0
		Fx.shake(6.0)
		Sfx.play("explosion", -4.0, 0.8)
		var area := Rect2(global_position.x - 55.0, global_position.y - 24.0, 110.0, 24.0)
		if area.intersects(player.get_hurtbox()):
			player.receive_attack(float(cfg.leap_damage), self, false)
		for dir in [1, -1]:
			var w: Node2D = PROJ.new()
			get_parent().add_child(w)
			w.global_position = global_position + Vector2(dir * 30.0, 0.0)
			w.setup(Vector2(dir, 0.0), 220.0, float(cfg.leap_damage) * 0.7, false, "wave")
		state = "recover"
		state_t = 0.6

func _draw_sprite() -> void:
	var step := int(_anim * 4.0) % 2 if absf(velocity.x) > 5.0 else 0
	var t := 0.0
	if state == "windup":
		var total := 0.7 if attack_kind == "swipe" else 0.9
		t = clampf(1.0 - state_t / total, 0.0, 1.0)
	var raise := -30.0 * t
	var gold := Color("d4af37")
	var steel := Color("5a5f6e")
	draw_rect(Rect2(-18, -28, 14, 28 - step * 3), _col(Color("22252d")))
	draw_rect(Rect2(4, -28, 14, 26 + step * 3), _col(Color("22252d")))
	draw_rect(Rect2(-24, -66, 48, 42), _col(steel))
	draw_rect(Rect2(-24, -66, 48, 5), _col(Color("7a8090")))
	draw_rect(Rect2(-11, -84, 22, 18), _col(Color("353945")))
	draw_rect(Rect2(-2, -78, 12, 5), _col(Color("ff3030")))
	# pelat emas di sisi berarmor, inti oranye di sisi terbuka
	var plate_x := 10.0 if armor_front else -30.0
	var core_x := -30.0 if armor_front else 10.0
	draw_rect(Rect2(plate_x, -64, 20, 38), _col(gold))
	draw_rect(Rect2(plate_x + 2, -62, 16, 3), _col(Color("f0d870")))
	draw_rect(Rect2(core_x, -58, 20, 26), _col(Color("5a1a10")))
	draw_rect(Rect2(core_x + 4, -54, 12, 18), _col(Color("ff7a2a")))
	draw_rect(Rect2(14, -60 + raise, 28, 10), _col(steel))
	draw_rect(Rect2(36, -74 + raise, 14, 34), _col(Color("2d3038")))
