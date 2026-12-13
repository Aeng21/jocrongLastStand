extends Node2D
## Granat: dilempar melengkung, memantul, meledak setelah fuse.
## frag = damage area; flash = stun musuh di area (boss kebal).

const SpriteLib := preload("res://scripts/components/sprite_lib.gd")

var kind := "frag"
var hostile := false   # true = granat musuh (melukai pemain, bukan musuh)
var vel := Vector2.ZERO
var fuse := 1.3
var _spin := 0.0
var _landed := false   # granat pemain: diam di titik jatuh pertama (tidak memantul / menggelinding)

func setup(k: String, v: Vector2) -> void:
	kind = k
	vel = v
	fuse = float(GameConfig.ENEMIES.mirror.grenade_fuse) if hostile else float(GameConfig.ITEMS[k].fuse)

func _physics_process(delta: float) -> void:
	fuse -= delta
	if _landed:
		queue_redraw()   # kedip sumbu tetap jalan
		if fuse <= 0.0:
			_explode()
		return
	vel.y += 900.0 * delta
	var step := vel * delta
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + step, 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		global_position += step
	else:
		global_position = hit.position + hit.normal * 1.5
		if not hostile and hit.normal.y < -0.5:   # granat pemain menyentuh lantai: langsung diam
			_landed = true
			vel = Vector2.ZERO
		else:
			vel = vel.bounce(hit.normal) * 0.3
			if hit.normal.y < -0.5:
				vel.x *= 0.5
	_spin += vel.x * delta * 0.05
	queue_redraw()
	if fuse <= 0.0:
		_explode()

func _explode() -> void:
	var data: Dictionary = GameConfig.ITEMS[kind]
	var r: float = data.radius
	var stun_t := float(data.get("stun", 0.0))
	if not hostile and Progress.has_perk("demolition"):   # perk Ahli Ledakan
		if kind == "frag":
			r *= 1.0 + float(GameConfig.PERKS.demolition.value)
		else:
			stun_t += float(GameConfig.PERKS.demolition.stun_bonus)
	var killed := 0
	var center := global_position
	if hostile:
		var p := get_tree().get_first_node_in_group("player")
		if p and p.global_position.distance_to(center + Vector2(0.0, 20.0)) < r:
			p.receive_attack(float(GameConfig.ENEMIES.mirror.grenade_damage), self, false)
		Fx.explosion(center, r, Color("ff9a3c"))
		Sfx.play("explosion")
		Fx.shake(5.0)
		queue_free()
		return
	for e in get_tree().get_nodes_in_group("enemies"):
		var c: Vector2 = e.global_position + Vector2(0.0, -e.height * 0.5)
		var d := c.distance_to(center)
		if d > r + e.width * 0.5:
			continue
		if kind == "frag":
			var base: float = Balance.frag_damage(Balance.current_wave())
			var dmg := lerpf(base, base * 0.6, clampf(d / r, 0.0, 1.0))
			var dx := c.x - center.x
			e.take_hit(dmg, Vector2(signf(dx) if dx != 0.0 else 1.0, 0.0), 220.0, Vector2.ZERO, 1.0, 1.0)
			if bool(e.get("dead")):
				killed += 1
		else:
			e.stun(stun_t)
	if kind == "frag":
		Stats.on_frag_kills(killed)
		Fx.explosion(center, r, Color("ff9a3c"))
		Sfx.play("explosion")
		Fx.shake(6.0)
	else:
		Fx.explosion(center, r, Color.WHITE, true)
		Sfx.play("flash")
		Fx.shake(2.0)
	queue_free()

func _draw() -> void:
	var tex_path := "res://assets/visuals/items/pickup_frag.png" if kind == "frag" else "res://assets/visuals/items/pickup_flash.png"
	var tex := SpriteLib.get_tex(tex_path)
	var blink := int(fuse * 14.0) % 2 == 0
	var glow := Color(1.0, 0.35, 0.2, 0.4) if kind == "frag" else Color(0.45, 0.92, 1.0, 0.45)
	if blink:
		draw_circle(Vector2.ZERO, 8.0, glow)
	draw_set_transform(Vector2.ZERO, _spin)
	if tex != null:
		draw_texture_rect(tex, Rect2(-6, -6, 12, 12), false, Color.WHITE)
	else:
		var c := Color("4c6b3a") if kind == "frag" else Color("e8e8f0")
		draw_rect(Rect2(-3, -4, 6, 8), c)
	if blink:
		draw_circle(Vector2(0, -5), 2.0, Color("ffe880"))
	draw_set_transform(Vector2.ZERO, 0.0)
