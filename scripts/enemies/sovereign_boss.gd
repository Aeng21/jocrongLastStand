extends "res://scripts/enemies/boss.gd"
## Boss wave 40 "Sovereign": penembak runduk dengan LASER bertanda.
## - Garis merah mengikuti pemain lalu terkunci: "head" (setinggi kepala -> CROUCH),
##   "low" (setinggi kaki -> LOMPAT), "vert" (garis tegak -> PINDAH). Dash menghindari semuanya.
## - snipe: peluru pink cepat -> bisa diblok perisai.
## - Berkedip ke posisi lain. Fase 2: dua laser berurutan. Fase 3: tiga laser.
## - OVERCHARGE (fase 3): mengisi 1.8 detik dan RENTAN (x2.5); beri 150 damage untuk membatalkannya,
##   kalau tidak ia menembakkan head + low sekaligus (hanya dash yang menghindarinya).

var _oc := 0.0

func _init() -> void:
	type_id = "sovereign"
	boss_name = "SOVEREIGN"
	is_boss = true

## Boss ini membalas ke atas dengan peluru/area, jadi tidak ada hukuman bertengger.
func _perch_limit() -> float:
	return 0.0

func _damage_mult(_dir: Vector2, _hit_pos: Vector2, _ap: float) -> float:
	return 2.5 if (state == "windup" and attack_kind == "overcharge") else 1.0

func take_hit(damage: float, dir: Vector2, knockback := 0.0, hit_pos := Vector2.ZERO,
		armor_pierce := 0.0, crit_mult := 1.5, interrupt_t := 0.0) -> void:
	var hp0 := health.current
	super.take_hit(damage, dir, knockback, hit_pos, armor_pierce, crit_mult, interrupt_t)
	if not dead and state == "windup" and attack_kind == "overcharge":
		_oc += hp0 - health.current
		if _oc >= float(cfg.cancel_damage) * hp_mult:
			_oc = 0.0
			Fx.popup(global_position + Vector2(0.0, -height - 20.0), "DIBATALKAN!", Color("7fdcff"))
			stagger(2.5)

func _deck() -> Array[String]:
	match phase:
		1: return ["laser", "snipe", "blink"]
		2: return ["laser", "snipe", "laser", "blink"]
	return ["laser", "snipe", "overcharge", "blink", "laser"]

## Overcharge = rentan x2.5, batalkan untuk membuatnya terhuyung.
func _opener() -> String:
	return "overcharge" if phase >= 3 else ""

func _intro_move(n: int) -> String:
	return "overcharge" if n == 3 else ""

func _choose(delta: float) -> void:
	_face_player()
	velocity.x = 0.0
	if cd > 0.0:
		return
	match _next_attack(delta, 0.0):
		"blink": _begin_windup("blink", 0.4, false, false)
		"laser": _begin_windup("laser", 0.6, false)          # merah: crouch / lompat / pindah
		"snipe": _begin_windup("snipe", 0.6, true)           # pink: bisa diblok
		"overcharge":
			_oc = 0.0
			_begin_windup("overcharge", 1.8, false)

func _execute(kind: String) -> float:
	var hz := _hazards()
	var dmg: float = float(cfg.laser_damage)
	var cool := (1.5 - 0.2 * (phase - 1)) * aggression
	match kind:
		"blink":
			Fx.ring(global_position + Vector2(0.0, -height * 0.5), Color("ff5a5a"))
			var nx := randf_range(80.0, GameConfig.ARENA_W - 80.0)
			var tries := 0
			while absf(nx - player.global_position.x) < 260.0 and tries < 8:
				nx = randf_range(80.0, GameConfig.ARENA_W - 80.0)
				tries += 1
			global_position.x = nx
			Fx.ring(global_position + Vector2(0.0, -height * 0.5), Color("ff5a5a"))
			cd = 0.4
			return 0.3
		"laser":
			if hz:
				var kinds := ["head", "low", "vert"]
				var count := phase
				for i in count:
					hz.add_laser(kinds.pick_random(), player.global_position.x, 1.1 + 0.5 * i, dmg)
		"snipe":
			var a := (player.global_position + Vector2(0.0, -22.0) - (global_position + Vector2(facing * 12.0, -30.0))).angle()
			shoot(-30.0, Vector2.from_angle(a), 420.0, float(cfg.snipe_damage), true)
		"overcharge":
			if hz:
				hz.add_laser("head", player.global_position.x, 0.5, dmg)
				hz.add_laser("low", player.global_position.x, 0.5, dmg)
			Sfx.play("roar", -4.0, 1.4)
	cd = cool
	return 0.5

func _draw_sprite() -> void:
	var charging := state == "windup" and attack_kind == "overcharge"
	draw_rect(Rect2(-8, -24, 6, 24), _col(Color("1a1d24")))
	draw_rect(Rect2(2, -24, 6, 24), _col(Color("1a1d24")))
	draw_rect(Rect2(-10, -44, 20, 24), _col(Color("2a3040")))
	draw_rect(Rect2(-10, -44, 20, 4), _col(Color("4a5470")))
	draw_rect(Rect2(-6, -58, 12, 14), _col(Color("1a1d24")))
	draw_rect(Rect2(1, -52, 5, 3), _col(Color("ff3030")))
	# senapan panjang + lensa
	draw_rect(Rect2(4, -38, 44, 3), _col(Color("33333c")))
	draw_rect(Rect2(12, -42, 8, 4), _col(Color("55555f")))
	draw_rect(Rect2(46, -39, 3, 5), _col(Color("ff5a5a") if not charging else Color("ffffff")))
	if charging and not _outline:
		var k := 1.0 - state_t / 1.8
		draw_circle(Vector2(48, -37), 4.0 + 10.0 * k, Color(1, 0.3, 0.3, 0.25 + 0.3 * k))
