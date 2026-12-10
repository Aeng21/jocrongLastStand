extends Node2D
## Roket bazoka. Meledak saat kena musuh pertama, lantai, atau dinding (raycast, sama seperti peluru).
## Kena LANGSUNG = mati seketika (termasuk boss: menembus armor, perisai, KEBAL, dan gerbang fase),
## kecuali boss GameConfig.BAZOOKA.exempt_boss (Architect): 1 fase langsung habis.
## Kena ledakan saja: kroco mati, boss kehilangan blast_boss_frac x HP satu fase.
## Tampilan dasar (placeholder); final: Antigravity V5.

const HIT_MASK := 5   # dunia (1) + hurtbox musuh (4)
const SpriteLib := preload("res://scripts/components/sprite_lib.gd")
const ROCKET_TEX := "res://assets/visuals/weapons/rocket.png"
const SMOKE_TEX := "res://assets/visuals/effects/bazooka/smoke_puff.png"
const BLAST_TEX := "res://assets/visuals/effects/bazooka/blast_ring.png"

var velocity := Vector2.ZERO
var _travelled := 0.0
var _excluded: Array[RID] = []
var _done := false
var _trail: Array = []   # jejak asap & api piksel (dunia -> digambar lokal)
var _trail_t := 0.0

func _ready() -> void:
	z_index = 6
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func setup(dir: Vector2) -> void:
	velocity = dir.normalized() * float(GameConfig.BAZOOKA.rocket_speed)
	rotation = dir.angle()

func _physics_process(delta: float) -> void:
	if _done:
		return
	var step := velocity * delta
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + step, HIT_MASK)
	q.collide_with_areas = true
	q.hit_from_inside = true
	q.exclude = _excluded
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		var target: Object = hit.collider
		if target is Area2D and not target.has_method("take_hit"):
			target = target.get_parent()
		if target != null and target.has_method("take_hit") and bool(target.get("dead")):
			_excluded.append(hit.rid)   # musuh yang sedang mati: lewati
		else:
			explode(hit.position, target if (target != null and target.has_method("take_hit")) else null)
			return
	global_position += step
	_travelled += step.length()
	_trail_t += delta
	if _trail_t >= 0.018:
		_trail_t = 0.0
		var back := -velocity.normalized()
		_trail.append({
			"pos": global_position + back * 10.0 + Vector2(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5)),
			"life": 0.26, "max_life": 0.26, "size": randf_range(7.0, 12.0),
		})
	for i in range(_trail.size() - 1, -1, -1):
		_trail[i].life = float(_trail[i].life) - delta
		if float(_trail[i].life) <= 0.0:
			_trail.remove_at(i)
	if _travelled > 1600.0:
		explode(global_position, null)
		return
	queue_redraw()

func explode(pos: Vector2, direct: Node) -> void:
	if _done:
		return
	_done = true
	var cfg: Dictionary = GameConfig.BAZOOKA
	var r := float(cfg.radius)
	if direct != null:
		direct_hit(direct)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == direct or bool(e.get("dead")):
			continue
		var c: Vector2 = e.global_position + Vector2(0.0, -float(e.height) * 0.5)
		if c.distance_to(pos) > r + float(e.width) * 0.5:
			continue
		if bool(e.get("is_boss")):
			var phase_hp: float = e.health.max_health / float(maxi(int(e.get("max_phase")), 1))
			e.take_hit(phase_hp * float(cfg.blast_boss_frac), (c - pos).normalized(), 200.0, Vector2.ZERO, 1.0, 1.0)
		else:
			kill(e)
	Fx.explosion(pos, r, Color("ffb040"), true)
	Fx.ring(pos, Color("fff0a0"))
	_spawn_mega_blast(pos, r)
	Sfx.play("bazooka_explode", 2.0, 0.7)
	Fx.shake(9.0)
	Fx.hitstop(float(GameConfig.HIT_FX.bazooka))
	queue_free()

func _spawn_mega_blast(pos: Vector2, radius: float) -> void:
	var host := get_parent()
	if host == null:
		return
	var fx := _BlastFx.new()
	fx.global_position = pos
	fx.radius = radius
	host.add_child(fx)

## Kena langsung: mati seketika. Boss pengecualian (Architect): satu fase habis.
static func direct_hit(e: Node) -> void:
	if bool(e.get("dead")):
		return
	if bool(e.get("is_boss")):
		if String(e.get("type_id")) == String(GameConfig.BAZOOKA.exempt_boss) and e.has_method("bazooka_phase_skip"):
			e.bazooka_phase_skip()
			return
		e.set_meta("bazooka_kill", true)
		if e.has_method("bazooka_kill"):
			e.bazooka_kill()
			return
	kill(e)

## Bunuh tanpa peduli armor / perisai / KEBAL / dummy.
static func kill(e: Node) -> void:
	if e.get("health") == null or bool(e.get("dead")):
		return
	if bool(e.get("is_dummy")) and bool(e.get("dummy_immortal")):
		e.take_hit(e.health.current, Vector2.ZERO, 0.0, Vector2.ZERO, 1.0, 1.0)
		return
	e.health._invuln_left = 0.0
	e.health.take_damage(e.health.current + 1.0)

func _draw() -> void:
	# 1. Jejak kepulan asap piksel di belakang roket
	var smk := SpriteLib.get_tex(SMOKE_TEX)
	for pt in _trail:
		var local_p := to_local(Vector2(pt.pos))
		var a := clampf(float(pt.life) / maxf(float(pt.max_life), 0.01), 0.0, 1.0)
		var sz := float(pt.size) * (1.45 - 0.45 * a)
		var col := Color(1.0, 0.72, 0.32, a * 0.85) if a > 0.65 else Color(0.82, 0.84, 0.90, a * 0.72)
		if smk != null:
			draw_texture_rect(smk, Rect2(local_p - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, col)
		else:
			draw_circle(local_p, sz * 0.4, col)

	# 2. Semburan api roket piksel yang berkedip cepat di belakang sirip ekor
	var f := fmod(Time.get_ticks_msec() / 28.0, 4.0)
	draw_rect(Rect2(-19.0 - f, -3.0, 9.0 + f, 6.0), Color(0.95, 0.30, 0.12, 0.90))
	draw_rect(Rect2(-16.0 - f * 0.6, -2.0, 7.0 + f * 0.6, 4.0), Color(1.0, 0.72, 0.18, 0.95))
	draw_rect(Rect2(-13.0, -1.0, 4.0, 2.0), Color(1.0, 0.96, 0.72, 1.0))

	# 3. Sprite roket militer piksel (22x10)
	var rtex := SpriteLib.get_tex(ROCKET_TEX)
	if rtex != null:
		draw_texture_rect(rtex, Rect2(-11.0, -5.0, 22.0, 10.0), false, Color.WHITE)
	else:
		draw_rect(Rect2(-8, -3, 14, 6), Color("4c6b3a"))
		draw_rect(Rect2(6, -2, 4, 4), Color("d94c1a"))

## Efek ledakan besar khusus bazoka (gelombang kejut piksel + bola api + kepulan asap).
class _BlastFx extends Node2D:
	var radius := 90.0
	var _t := 0.0
	var _dur := 0.58
	var _puffs: Array = []

	func _ready() -> void:
		z_index = 12
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for i in 12:
			var ang := TAU * float(i) / 12.0 + randf_range(-0.22, 0.22)
			var spd := randf_range(radius * 0.9, radius * 2.0)
			_puffs.append({
				"pos": Vector2.ZERO,
				"vel": Vector2.from_angle(ang) * spd + Vector2(0.0, randf_range(-42.0, -8.0)),
				"size": randf_range(14.0, 24.0),
				"hot": i % 2 == 0,
			})

	func _process(delta: float) -> void:
		_t += delta
		for pf in _puffs:
			pf.pos = Vector2(pf.pos) + Vector2(pf.vel) * delta
			pf.vel = Vector2(pf.vel) * (1.0 - 4.0 * delta)
		if _t >= _dur:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := clampf(_t / _dur, 0.0, 1.0)
		var inv := 1.0 - k
		# Kilat putih-kuning singkat di pusat ledakan
		if k < 0.22:
			var fk := 1.0 - k / 0.22
			draw_circle(Vector2.ZERO, radius * 0.65 * (0.4 + 0.6 * (1.0 - fk)), Color(1.0, 0.96, 0.78, fk * 0.85))
		# Gelombang kejut piksel (blast_ring.png)
		var btex := SpriteLib.get_tex(BLAST_TEX)
		if btex != null:
			var bsz := radius * 2.1 * (0.28 + 0.82 * (1.0 - pow(inv, 2.2)))
			draw_texture_rect(btex, Rect2(-bsz * 0.5, -bsz * 0.5, bsz, bsz), false, Color(1.0, 1.0, 1.0, clampf(inv * 1.35, 0.0, 1.0)))
		# Kepulan asap & bola api piksel menyebar keluar
		var smk := SpriteLib.get_tex(SMOKE_TEX)
		for pf in _puffs:
			var sz := float(pf.size) * (0.7 + 0.7 * k)
			var c := Color(1.0, 0.58, 0.16, inv * 0.92) if (bool(pf.hot) and k < 0.45) else Color(0.55, 0.56, 0.64, inv * 0.82)
			if smk != null:
				draw_texture_rect(smk, Rect2(Vector2(pf.pos) - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, c)
			else:
				draw_circle(Vector2(pf.pos), sz * 0.42, c)
