extends "res://scripts/enemies/boss.gd"
## Boss FINAL wave 50 "The Architect": 5 fase, arena berubah tiap fase.
## Tiap fase punya TITIK LEMAH berbeda yang bersinar: kepala -> inti dada -> orb kiri -> dasar -> orb berputar.
## Di luar titik lemah damage hanya 40%. Pola baru tiap fase:
## F1: hujan bom + cincin peluru | F2: platform hancur, MELTDOWN lantai | F3: laser |
## F4: deretan ledakan tanah + memanggil musuh | F5: semuanya lebih cepat, platform dihancurkan berulang.

signal summon_request(id: String, count: int)

const PROJ := preload("res://scripts/projectiles/enemy_projectile.gd")

var _t := 0.0

func _init() -> void:
	type_id = "architect"
	boss_name = "THE ARCHITECT"
	is_boss = true
	flying = true

func _weak_rect() -> Rect2:
	match phase:
		1: return Rect2(-12, -102, 24, 24)
		2: return Rect2(-16, -64, 32, 28)
		3: return Rect2(-52, -76, 24, 24)
		4: return Rect2(-22, -26, 44, 26)
	var a := _t * 1.5
	return Rect2(cos(a) * 34.0 - 12.0, -55.0 + sin(a) * 34.0 - 12.0, 24.0, 24.0)

func _damage_mult(_dir: Vector2, hit_pos: Vector2, _ap: float) -> float:
	if hit_pos == Vector2.ZERO:
		return 0.5
	return 3.0 if _weak_rect().grow(4.0).has_point(hit_pos - global_position) else 0.4

func _enter_phase(n: int) -> void:
	super._enter_phase(n)
	var arena := get_parent()
	if arena.has_method("break_all_platforms"):
		match n:
			2: arena.break_all_platforms(25.0)
			4: arena.break_all_platforms(25.0)
			5: arena.break_all_platforms(40.0)

func _physics_process(delta: float) -> void:
	_t += delta
	super._physics_process(delta)

func _cool() -> float:
	var c := 1.5 - 0.15 * (phase - 1)
	if phase >= 5:
		c *= 0.7
	return c * aggression

func _ai(delta: float) -> void:
	if state == "transition":
		velocity = Vector2.ZERO
		state_t -= delta
		_invuln = maxf(state_t, 0.0)
		if state_t <= 0.0:
			_invuln = 0.0
			state = "idle"
			cd = 0.6
		return
	_choose(delta)

func _deck() -> Array[String]:
	match phase:
		1: return ["rain", "ring"]
		2: return ["rain", "ring", "meltdown"]
		3: return ["ring", "meltdown", "lasers", "rain"]
		4: return ["quakes", "summon", "lasers", "ring", "rain"]
	return ["rain", "ring", "meltdown", "lasers", "quakes", "summon"]

func _opener() -> String:
	return ""   # celahnya titik lemah yang bersinar

func _intro_move(n: int) -> String:
	match n:
		2: return "meltdown"
		3: return "lasers"
		4: return "quakes"
	return ""

func _choose(delta: float) -> void:
	_face_player()
	var target := Vector2(player.global_position.x + sin(_t * 0.6) * 220.0, player.global_position.y - 95.0)
	velocity = ((target - global_position) * 1.5).limit_length(spd())
	if cd > 0.0:
		return
	match _next_attack(delta, 0.0):
		"rain": _begin_windup("rain", 0.7, false)
		"ring": _begin_windup("ring", 0.8, true)              # cincin peluru pink: bisa diblok
		"meltdown": _begin_windup("meltdown", 1.0, false)
		"lasers": _begin_windup("lasers", 0.7, false)
		"quakes": _begin_windup("quakes", 0.9, false)
		"summon": _begin_windup("summon", 0.9, false, false)

func _execute(kind: String) -> float:
	var hz := _hazards()
	match kind:
		"rain":
			if hz:
				for i in 5 + phase:
					hz.add_rain(randf_range(80.0, GameConfig.ARENA_W - 80.0) if i % 2 == 0 else player.global_position.x + randf_range(-150.0, 150.0),
						0.8 + 0.15 * i, float(cfg.bomb_damage))
		"ring":
			var n := 12
			for i in n:
				var p: Node2D = PROJ.new()
				get_parent().add_child(p)
				p.global_position = global_position + Vector2(0.0, -50.0)
				p.setup(Vector2.from_angle(TAU * i / n + _t), 170.0, float(cfg.orb_damage), true, "orb")
			Sfx.play("enemy_shot", -4.0, 0.7)
		"meltdown":
			if hz:
				var gaps: Array[float] = [clampf(player.global_position.x, 120.0, GameConfig.ARENA_W - 120.0), randf_range(150.0, GameConfig.ARENA_W - 150.0), randf_range(150.0, GameConfig.ARENA_W - 150.0)]
				gaps.sort()
				var cursor := 0.0
				for g in gaps:
					if g - 55.0 > cursor:
						hz.add_fire((cursor + g - 55.0) * 0.5, g - 55.0 - cursor, 1.4, 3.0, float(cfg.fire_damage))
					cursor = g + 55.0
				if cursor < GameConfig.ARENA_W:
					hz.add_fire((cursor + GameConfig.ARENA_W) * 0.5, GameConfig.ARENA_W - cursor, 1.4, 3.0, float(cfg.fire_damage))
		"lasers":
			if hz:
				var kinds := ["head", "low", "vert"]
				for i in 2 + int(phase >= 5):
					hz.add_laser(kinds.pick_random(), player.global_position.x, 1.2 + 0.5 * i, float(cfg.laser_damage))
		"quakes":
			if hz:
				var x := 100.0
				var i := 0
				while x < GameConfig.ARENA_W - 60.0:
					if absf(x - player.global_position.x) > 70.0:
						hz.add_blast(x, 1.2 + i * 0.02, float(cfg.blast_damage))
					x += 100.0
					i += 1
		"summon":
			summon_request.emit("bloater", 2)
			Sfx.play("roar", -4.0)
	cd = _cool()
	return 0.5

func _draw_sprite() -> void:
	var bob := sin(_t * 2.0) * 3.0
	# tubuh monolit melayang + blok pengorbit
	draw_rect(Rect2(-22, -92 + bob, 44, 76), _col(Color("2a2a3a")))
	draw_rect(Rect2(-22, -92 + bob, 44, 5), _col(Color("5a5a7a")))
	draw_rect(Rect2(-12, -100 + bob, 24, 22), _col(Color("3a3a50")))
	draw_rect(Rect2(-4, -92 + bob, 8, 6), _col(Color("ff5aff")))
	for i in 4:
		var a := _t * 1.2 + i * TAU / 4.0
		draw_rect(Rect2(cos(a) * 40.0 - 5.0, -55.0 + sin(a) * 18.0 - 5.0 + bob, 10, 10), _col(Color("4a4a6a")))
	# titik lemah yang sedang aktif bersinar
	if not _outline:
		var r := _weak_rect()
		var pulse := 0.5 + 0.5 * sin(_t * 6.0)
		draw_rect(r, Color(1.0, 0.3 + 0.4 * pulse, 0.2, 0.55))
		draw_rect(r.grow(-6.0), Color(1.0, 0.9, 0.6, 0.8))
