extends "res://scripts/enemies/boss.gd"
## Boss wave 15 "Swarm Queen": raksasa statis dengan 3 KANTUNG (titik lemah).
## - Tembak kantung hijau: pecah = Queen terluka besar, terhuyung, dan melahirkan crawler.
## - Tembakan ke badan hanya 12% damage. Kantung tumbuh lagi setelah 9 detik.
## - Serangan: lontar asam (genangan di lantai), cambuk ekor jarak dekat, melahirkan crawler.
## - Fase 2: asam menyebar 5 titik. Fase 3: jeritan memanggil gelombang crawler.

const PROJ := preload("res://scripts/projectiles/enemy_projectile.gd")
const CRAWLER := preload("res://scripts/enemies/crawler_enemy.gd")
const SAC_OFFSETS := [Vector2(-34, -62), Vector2(6, -80), Vector2(42, -56)]

var sac_hp := [0.0, 0.0, 0.0]
var sac_regrow := [0.0, 0.0, 0.0]

func _init() -> void:
	type_id = "queen"
	boss_name = "SWARM QUEEN"
	is_boss = true

func _ready() -> void:
	super._ready()
	for i in 3:
		sac_hp[i] = float(cfg.sac_hp)

func _sac_pos(i: int) -> Vector2:
	return global_position + Vector2(SAC_OFFSETS[i].x * facing, SAC_OFFSETS[i].y)

func take_hit(damage: float, dir: Vector2, knockback := 0.0, hit_pos := Vector2.ZERO,
		armor_pierce := 0.0, crit_mult := 1.5, interrupt_t := 0.0) -> void:
	if dead or _invuln > 0.0:
		return
	for i in 3:
		if sac_hp[i] > 0.0 and hit_pos != Vector2.ZERO and hit_pos.distance_to(_sac_pos(i)) < 22.0:
			sac_hp[i] -= damage
			_flash = 0.07
			Fx.popup(_sac_pos(i) + Vector2(0.0, -14.0), str(int(damage)), Color("b6ff6a"))
			Sfx.play("hit", -6.0)
			if sac_hp[i] <= 0.0:
				_burst_sac(i)
			return
	super.take_hit(damage * 0.12, dir, knockback, hit_pos, armor_pierce, 1.0, interrupt_t)

func _burst_sac(i: int) -> void:
	sac_regrow[i] = 9.0
	var at := _sac_pos(i)
	Fx.explosion(at, 26.0, Color("8fd13a"))
	Fx.popup(at + Vector2(0.0, -26.0), "KANTUNG PECAH", Color("b6ff6a"))
	Sfx.play("explosion", -4.0)
	Fx.shake(3.0)
	health.take_damage(_clamp_damage(float(cfg.sac_burst_damage)))
	_check_phase()
	_spawn_crawlers(2, at)
	stagger(1.2)

func _physics_process(delta: float) -> void:
	if not dead:
		for i in 3:
			if sac_hp[i] <= 0.0:
				sac_regrow[i] -= delta
				if sac_regrow[i] <= 0.0:
					sac_hp[i] = float(cfg.sac_hp) * 0.8
	super._physics_process(delta)

func _minions() -> int:
	return get_tree().get_nodes_in_group("boss_minions").size()

func _spawn_crawlers(n: int, at := Vector2.ZERO) -> void:
	for k in n:
		if _minions() >= 12:
			return
		var c: Node2D = CRAWLER.new()
		get_parent().add_child(c)
		var origin := at if at != Vector2.ZERO else global_position + Vector2(facing * 40.0, -30.0)
		c.global_position = Vector2(origin.x + randf_range(-10.0, 10.0), minf(origin.y, global_position.y - 4.0))

## Boss ini membalas ke atas dengan peluru/area, jadi tidak ada hukuman bertengger.
func _perch_limit() -> float:
	return 0.0

func _choose(delta: float) -> void:
	_slow_face(delta, 2.0)
	var d := absf(_dx())
	velocity.x = facing * spd() if d > 150.0 else 0.0
	if cd > 0.0:
		return
	match _next_attack(delta, d):
		"acid": _begin_windup("acid", 0.7, false)
		"acid_fan": _begin_windup("acid_fan", 0.9, false)
		"spawn": _begin_windup("spawn", 0.6, false, false)
		"whip": _begin_windup("whip", 0.7, true, true, true)
		"scream": _begin_windup("scream", 1.0, false, false)

func _deck() -> Array[String]:
	match phase:
		1: return ["acid", "spawn", "whip", "acid"]
		2: return ["acid", "acid_fan", "spawn", "whip"]
	return ["acid_fan", "spawn", "whip", "scream", "acid"]

func _intro_move(n: int) -> String:
	match n:
		2: return "acid_fan"
		3: return "scream"
	return ""

func _opener() -> String:
	return ""   # titik lemah (kantung) selalu tersedia

func _card_ok(card: String, d: float) -> bool:
	return d < 120.0 if card == "whip" else true

func _card_patience(_card_name: String) -> float:
	return 0.0   # Queen hampir tidak bergerak: cambuk diganti serangan lain bila pemain jauh

func _lob(target_x: float) -> void:
	var p: Node2D = PROJ.new()
	get_parent().add_child(p)
	var from := global_position + Vector2(facing * 30.0, -60.0)
	p.global_position = from
	p.setup(Vector2.RIGHT, 0.0, float(cfg.acid_damage), false, "lob")
	var dx := target_x - from.x
	var t := clampf(absf(dx) / 260.0, 0.6, 1.4)
	p.velocity = Vector2(dx / t, -0.5 * 520.0 * t)
	p.pool_w = 60.0 + 20.0 * (phase - 1)
	p.pool_burn = 4.0
	p.pool_dmg = float(cfg.pool_damage)
	p.pool_color = Color("8fd13a")

func _execute(kind: String) -> float:
	var cool := (1.6 - 0.25 * (phase - 1)) * aggression
	match kind:
		"acid":
			_lob(player.global_position.x + randf_range(-40.0, 40.0))
		"acid_fan":
			for off in [-160.0, -80.0, 0.0, 80.0, 160.0]:
				_lob(player.global_position.x + off)
		"spawn":
			_spawn_crawlers(3 + phase)
		"whip":
			_melee_hit(130.0, float(cfg.whip_damage), true, true)
			Fx.shake(2.0)
		"scream":
			_spawn_crawlers(6)
			Sfx.play("roar")
			Fx.shake(5.0)
	cd = cool
	return 0.6

func _draw_sprite() -> void:
	var wob := sin(_anim * 3.0) * 2.0
	var open := state == "windup"
	draw_rect(Rect2(-55, -18, 110, 18), _col(Color("3a1f2a")))
	draw_rect(Rect2(-48 - wob, -64, 96 + wob * 2.0, 50), _col(Color("5a2f3f")))
	draw_rect(Rect2(-40, -84, 80, 24), _col(Color("6a3a4a")))
	draw_rect(Rect2(-48, -64, 96, 4), _col(Color("8a4a5a")))
	# kepala menghadap +x dengan mulut
	draw_rect(Rect2(28, -56, 26, 24), _col(Color("7a3f50")))
	draw_rect(Rect2(40, -46 if not open else -42, 14, 6 if not open else 12), _col(Color("1a0a10")))
	draw_rect(Rect2(36, -52, 5, 5), _col(Color("ffe03a")))
	# kantung (titik lemah)
	for i in 3:
		var pos: Vector2 = SAC_OFFSETS[i]
		if sac_hp[i] > 0.0:
			var glow := 0.5 + 0.5 * sin(_anim * 4.0 + i)
			draw_rect(Rect2(pos.x - 11, pos.y - 11, 22, 22), _col(Color("2f6a2a")))
			draw_rect(Rect2(pos.x - 8, pos.y - 8, 16, 16), _col(Color(0.45 + 0.2 * glow, 0.9, 0.3)))
			draw_rect(Rect2(pos.x - 3, pos.y - 3, 6, 6), _col(Color("e8ffc0")))
		else:
			draw_rect(Rect2(pos.x - 8, pos.y - 8, 16, 16), _col(Color("2a1018")))
