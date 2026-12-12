extends "res://scripts/enemies/boss.gd"
## Boss wave 20 "Colossus": raksasa batu lambat yang MENGUBAH ARENA.
## - Armor depan menahan 75% damage. Ia menoleh lambat -> lompat/dash ke belakang, tembak INTI di punggung (x1.5).
## - sweep: sapuan lengan di tanah (lompat). stomp: gelombang tanah + MENGHANCURKAN platform terdekat pemain.
## - Fase 2: slam kepalan ke posisi pemain (tertanda); kepalan tersangkut = terhuyung 3 detik, damage x1.25.
## - Fase 3: hujan batu dari langit. Semua serangannya tidak bisa diblok.

const PROJ := preload("res://scripts/projectiles/enemy_projectile.gd")

func _init() -> void:
	type_id = "colossus"
	boss_name = "COLOSSUS"
	is_boss = true

func _damage_mult(dir: Vector2, _hit_pos: Vector2, armor_pierce: float) -> float:
	var behind := dir.x * facing > 0.0
	if behind:
		return 1.5
	if stagger_left > 0.0:
		return 1.0
	return 1.0 - float(cfg.front_reduce) * (1.0 - armor_pierce)

func _choose(delta: float) -> void:
	_slow_face(delta, 1.3)
	var d := absf(_dx())
	velocity.x = facing * spd() if d > 120.0 else 0.0
	if cd > 0.0:
		return
	match _next_attack(delta, d):
		"sweep": _begin_windup("sweep", 1.0, true, true, true)
		"stomp": _begin_windup("stomp", 0.9, false)
		"slam":
			_begin_windup("slam", 1.1, false)
			var hz := _hazards()
			if hz:   # tanda ledakan di lantai sama panjangnya dengan windup
				hz.add_blast(player.global_position.x, state_t, float(cfg.slam_damage), 76.0, 170.0)
		"rubble": _begin_windup("rubble", 0.8, false)

func _deck() -> Array[String]:
	match phase:
		1: return ["stomp", "sweep", "sweep"]
		2: return ["stomp", "sweep", "slam"]
	return ["stomp", "sweep", "slam", "rubble"]

## Slam kepalan = kepalan tersangkut 3 detik (celah).
func _opener() -> String:
	return "slam" if phase >= 2 else ""

func _intro_move(n: int) -> String:
	match n:
		2: return "slam"
		3: return "rubble"
	return ""

func _card_ok(card: String, d: float) -> bool:
	return d < 200.0 if card == "sweep" else true

func _card_patience(_card_name: String) -> float:
	return 1.0

func _execute(kind: String) -> float:
	var cool := (1.9 - 0.3 * (phase - 1)) * aggression
	match kind:
		"sweep":
			var x0 := global_position.x + facing * width * 0.5
			var r := Rect2(x0 if facing > 0 else x0 - 170.0, global_position.y - 40.0, 170.0, 40.0)
			if r.intersects(player.get_hurtbox()):
				player.receive_attack(float(cfg.sweep_damage), self, true, true)
			Fx.explosion(Vector2(x0 + facing * 85.0, global_position.y - 10.0), 26.0, Color("8a7a6a"))
			Fx.shake(4.0)
			Sfx.play("explosion", -6.0, 0.8)
		"stomp":
			for dir in [facing, -facing]:
				var w: Node2D = PROJ.new()
				get_parent().add_child(w)
				w.global_position = global_position + Vector2(dir * (width * 0.5 + 8.0), 0.0)
				w.setup(Vector2(dir, 0.0), 200.0, float(cfg.stomp_damage), false, "wave")
			var arena := get_parent()
			if arena.has_method("break_platform_near"):
				arena.break_platform_near(player.global_position.x, 9.0)
			Fx.shake(7.0)
			Sfx.play("explosion", -2.0, 0.7)
		"slam":
			Fx.shake(6.0)
			stagger(3.0)   # kepalan tersangkut -> terbuka
			cd = cool
			return 0.0
		"rubble":
			var hz := _hazards()
			if hz:
				for i in 6:
					hz.add_rain(player.global_position.x + randf_range(-300.0, 300.0), 0.6 + 0.2 * i, float(cfg.rock_damage))
			Sfx.play("roar", -4.0, 0.6)
	cd = cool
	return 0.8

func _draw_sprite() -> void:
	var t := 0.0
	if state == "windup":
		var total := 1.0 if attack_kind == "sweep" else 0.9
		t = clampf(1.0 - state_t / total, 0.0, 1.0)
	var raise := -50.0 * t
	var stuck := state == "stagger"
	draw_rect(Rect2(-32, -50, 26, 50), _col(Color("4a4540")))
	draw_rect(Rect2(6, -50, 26, 50), _col(Color("4a4540")))
	draw_rect(Rect2(-42, -128, 84, 82), _col(Color("6a645c")))
	draw_rect(Rect2(-42, -128, 84, 8), _col(Color("8a8478")))
	# pelat depan (+x)
	draw_rect(Rect2(14, -120, 26, 68), _col(Color("858074")))
	draw_rect(Rect2(14, -120, 26, 5), _col(Color("a8a294")))
	# kepala batu
	draw_rect(Rect2(-18, -156, 36, 30), _col(Color("5a544c")))
	draw_rect(Rect2(6, -146, 8, 5), _col(Color("ff6a2a")))
	# inti di punggung (-x): titik lemah
	var glow := 0.55 + 0.45 * sin(_anim * 5.0)
	draw_rect(Rect2(-46, -108, 8, 30), _col(Color("5a1a10")))
	draw_rect(Rect2(-45, -104, 6, 22), _col(Color(1.0, 0.35 + 0.3 * glow, 0.1)))
	# lengan besar
	draw_rect(Rect2(30, -112 + raise * 0.6, 54, 18), _col(Color("6a645c")))
	draw_rect(Rect2(74, -122 + raise, 28, 40 if not stuck else 52), _col(Color("55504a")))
