extends "res://scripts/enemies/boss.gd"
## Boss wave 25 "Furnace": mesin api. Arena jadi medan bahaya.
## - Jalur api di lantai (tertanda dulu), bola api yang meninggalkan genangan.
## - VENT: biasanya damage hanya 35%; saat ventilasi biru terbuka damage x3 (tembak saat itu!).
## - Fase 2: dinding api setinggi 75px melintasi arena -> naik ke platform atas atau dash.
## - Fase 3: MELTDOWN, seluruh lantai terbakar kecuali 3 celah aman.

const PROJ := preload("res://scripts/projectiles/enemy_projectile.gd")

var vent_open := false
var _vent_t := 5.0

func _init() -> void:
	type_id = "furnace"
	boss_name = "FURNACE"
	is_boss = true

func _physics_process(delta: float) -> void:
	if not dead:
		_vent_t -= delta
		if _vent_t <= 0.0:
			vent_open = not vent_open
			_vent_t = 3.0 if vent_open else maxf(8.0 - 2.0 * (phase - 1), 4.0)
			if vent_open:
				Fx.popup(global_position + Vector2(0.0, -height - 14.0), "VENT TERBUKA", Color("7fdcff"))
				Fx.ring(global_position + Vector2(0.0, -height * 0.6), Color("7fdcff"))
	super._physics_process(delta)

## Boss ini membalas ke atas dengan peluru/area, jadi tidak ada hukuman bertengger.
func _perch_limit() -> float:
	return 0.0

func _damage_mult(_dir: Vector2, _hit_pos: Vector2, _ap: float) -> float:
	return 3.0 if vent_open else 0.35

func _choose(delta: float) -> void:
	_slow_face(delta, 1.0)
	velocity.x = facing * spd() if absf(_dx()) > 220.0 else 0.0
	if cd > 0.0:
		return
	match _next_attack(delta, 0.0):
		"lanes": _begin_windup("lanes", 0.6, false)
		"ball": _begin_windup("ball", 0.6, false)
		"wall": _begin_windup("wall", 0.9, false)
		"meltdown": _begin_windup("meltdown", 1.2, false)

func _deck() -> Array[String]:
	match phase:
		1: return ["lanes", "ball", "ball"]
		2: return ["lanes", "ball", "wall"]
	return ["lanes", "ball", "wall", "meltdown"]

func _opener() -> String:
	return ""   # celahnya adalah vent biru yang terbuka berkala

func _intro_move(n: int) -> String:
	match n:
		2: return "wall"
		3: return "meltdown"
	return ""

func _execute(kind: String) -> float:
	var cool := (1.7 - 0.25 * (phase - 1)) * aggression
	var hz := _hazards()
	match kind:
		"lanes":
			if hz:
				for i in 3:
					var x := clampf(player.global_position.x + randf_range(-260.0, 260.0), 80.0, GameConfig.ARENA_W - 80.0)
					hz.add_fire(x, 130.0, 1.0, 4.0, float(cfg.fire_damage))
		"ball":
			var p: Node2D = PROJ.new()
			get_parent().add_child(p)
			var from := global_position + Vector2(facing * 30.0, -80.0)
			p.global_position = from
			p.setup(Vector2.RIGHT, 0.0, float(cfg.ball_damage), false, "lob")
			var dx := player.global_position.x - from.x
			var t := clampf(absf(dx) / 260.0, 0.6, 1.4)
			p.velocity = Vector2(dx / t, -0.5 * 520.0 * t)
			p.pool_w = 70.0
			p.pool_burn = 4.0
			p.pool_dmg = float(cfg.fire_damage)
			p.pool_color = Color("ff6a2a")
			p.tint = Color("ff8a2a")
		"wall":
			var w: Node2D = PROJ.new()
			get_parent().add_child(w)
			w.global_position = global_position + Vector2(facing * 50.0, 0.0)
			w.setup(Vector2(facing, 0.0), 170.0, float(cfg.wall_damage), false, "wave")
			w.size = Vector2(22.0, 75.0)
			w.max_dist = GameConfig.ARENA_W + 150.0
			w.tint = Color("ff5a1a")
			Sfx.play("explosion", -6.0, 0.9)
		"meltdown":
			if hz:
				var gaps: Array[float] = [clampf(player.global_position.x, 120.0, GameConfig.ARENA_W - 120.0)]
				gaps.append(randf_range(150.0, GameConfig.ARENA_W - 150.0))
				gaps.append(randf_range(150.0, GameConfig.ARENA_W - 150.0))
				gaps.sort()
				var cursor := 0.0
				for g in gaps:
					if g - 55.0 > cursor:
						hz.add_fire((cursor + g - 55.0) * 0.5, g - 55.0 - cursor, 1.5, 3.0, float(cfg.fire_damage))
					cursor = g + 55.0
				if cursor < GameConfig.ARENA_W:
					hz.add_fire((cursor + GameConfig.ARENA_W) * 0.5, GameConfig.ARENA_W - cursor, 1.5, 3.0, float(cfg.fire_damage))
			Sfx.play("roar", -4.0, 0.7)
	cd = cool
	return 0.6

func _draw_sprite() -> void:
	var pulse := sin(_anim * 6.0)
	draw_rect(Rect2(-35, -14, 70, 14), _col(Color("2a2a30")))
	draw_rect(Rect2(-32, -80, 64, 68), _col(Color("4a4a54")))
	draw_rect(Rect2(-32, -80, 64, 5), _col(Color("6a6a78")))
	# cerobong + asap
	draw_rect(Rect2(-18, -108, 14, 30), _col(Color("33333c")))
	draw_rect(Rect2(8, -100, 12, 22), _col(Color("33333c")))
	if not _outline:
		for i in 3:
			var py := -112.0 - i * 10.0 - fmod(_anim * 14.0, 10.0)
			draw_rect(Rect2(-16 + i * 3, py, 8, 6), Color(0.4, 0.4, 0.45, 0.35 - i * 0.1))
	# jendela api
	draw_rect(Rect2(-18, -64, 36, 22), _col(Color("2a0a00")))
	draw_rect(Rect2(-14, -60, 28, 14), _col(Color(1.0, 0.45 + 0.2 * pulse, 0.1)))
	# vent: biru saat terbuka (titik lemah)
	var vc := Color("7fdcff") if vent_open else Color("33333c")
	draw_rect(Rect2(22, -50, 14, 24), _col(Color("1a1a20")))
	draw_rect(Rect2(24, -48, 10, 20), _col(vc))
	if vent_open and not _outline:
		draw_rect(Rect2(22, -52, 18, 28), Color(0.5, 0.9, 1.0, 0.25))
