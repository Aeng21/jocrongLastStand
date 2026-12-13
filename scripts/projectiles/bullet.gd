extends Node2D
## Peluru: bergerak lurus, deteksi tabrakan dengan raycast (tidak tembus dinding
## walau cepat). Mask 5 = layer 1 (dunia) + layer 3 (hurtbox musuh, berupa Area2D).

const SPARK := preload("res://scripts/effects/hit_spark.gd")
const HIT_MASK := 5

var velocity := Vector2.ZERO
var damage := 0.0
var max_dist := 500.0
var knockback := 0.0
var pierce := 0
var tint := Color.WHITE
var armor_pierce := 0.0
var crit_mult := 1.5
var interrupt := 0.0   # >0: memutus windup pink musuh (detik terhuyung)
var weapon_id := ""    # senjata penembak (statistik achievement + kelemahan musuh)
var knock_cap := 0.0   # >0: batas dorongan khusus senjata ini (shotgun), 0 = batas bawaan musuh
var pierce_boss := true   # false: peluru berhenti saat mengenai boss walau masih bisa tembus
var _hits := 0
var _travelled := 0.0
var _excluded: Array[RID] = []

func setup(dir: Vector2, speed: float, dmg: float, dist: float, kb: float, pierce_count: int,
		col: Color, ap := 0.0, crit := 1.5, interrupt_t := 0.0) -> void:
	interrupt = interrupt_t
	armor_pierce = ap
	crit_mult = crit
	velocity = dir * speed
	damage = dmg
	max_dist = dist
	knockback = kb
	pierce = pierce_count
	tint = col
	rotation = dir.angle()

func _physics_process(delta: float) -> void:
	var step := velocity * delta
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + step, HIT_MASK)
	q.exclude = _excluded
	q.collide_with_areas = true    # hurtbox musuh berupa Area2D
	q.hit_from_inside = true       # musuh menempel di badan pemain tetap kena (dulu tembus tanpa damage)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		var target: Object = hit.collider
		if target is Area2D and not target.has_method("take_hit"):
			target = target.get_parent()
		if hit.position == global_position and hit.normal == Vector2.ZERO:
			hit.normal = -velocity.normalized()
		var damageable := target.has_method("take_hit")
		var is_boss_target: bool = damageable and bool(target.get("is_boss"))
		if damageable:
			var dmg := damage
			if target.has_method("prepare_bullet_hit"):
				dmg *= target.prepare_bullet_hit(weapon_id, knock_cap)
			target.take_hit(dmg, velocity.normalized(), knockback, hit.position, armor_pierce, crit_mult, interrupt)
			_hits += 1
			Stats.tutorial("shot_hits")
			if _hits >= 2:
				Stats.on_bullet_hits(weapon_id, _hits)
		_spawn_spark(hit.position, hit.normal)
		if damageable and pierce > 0 and (pierce_boss or not is_boss_target):
			pierce -= 1
			_excluded.append(hit.rid)
		else:
			queue_free()
			return
	global_position += step
	_travelled += step.length()
	if _travelled >= max_dist:
		queue_free()

func _spawn_spark(pos: Vector2, normal: Vector2) -> void:
	var s: Node2D = SPARK.new()
	get_parent().add_child(s)
	s.global_position = pos
	s.setup(normal, tint)

func _draw() -> void:
	var tail := 18.0 if pierce > 0 else 12.0
	draw_line(Vector2(-tail, 0), Vector2(2, 0), Color(tint, 0.35), 4.0)
	draw_line(Vector2(-tail * 0.7, 0), Vector2(2, 0), tint, 2.0)
	draw_rect(Rect2(-2, -1, 5, 2), Color.WHITE)
