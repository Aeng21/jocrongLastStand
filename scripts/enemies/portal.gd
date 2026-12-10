extends StaticBody2D
## Portal pemanggil milik Summoner. Setelah beberapa detik memanggil drone, kecuali ditembak dulu.

var hp := 30.0
var owner_enemy: Node = null
var _t := 2.0
var _life := 2.0

func setup(o: Node, time_left: float) -> void:
	owner_enemy = o
	_t = time_left
	_life = time_left

func _ready() -> void:
	collision_layer = 4   # kena peluru pemain
	collision_mask = 0
	add_to_group("portals")
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(26, 44)
	cs.shape = sh
	cs.position = Vector2(0, -22)
	add_child(cs)

func take_hit(damage: float, _dir: Vector2, _kb := 0.0, _hit_pos := Vector2.ZERO,
		_ap := 0.0, _crit := 1.0, _interrupt := 0.0) -> void:
	hp -= damage
	Sfx.play("hit", -6.0)
	if hp <= 0.0:
		Fx.explosion(global_position + Vector2(0.0, -22.0), 18.0, Color("a58cff"))
		Fx.popup(global_position + Vector2(0.0, -52.0), "PORTAL DITUTUP", Color("c9b8ff"))
		queue_free()

func _physics_process(delta: float) -> void:
	_t -= delta
	queue_redraw()
	if _t <= 0.0:
		if is_instance_valid(owner_enemy) and owner_enemy.has_signal("summon_request"):
			owner_enemy.summon_request.emit("flyer", 1)
		Fx.ring(global_position + Vector2(0.0, -22.0), Color("a58cff"))
		Sfx.play("roar", -8.0, 1.6)
		queue_free()

func _draw() -> void:
	var k := 1.0 - clampf(_t / _life, 0.0, 1.0)
	var spin := Time.get_ticks_msec() / 1000.0 * 5.2
	var center := Vector2(0, -24.0)
	# Retakan portal void oval vertikal dengan pusaran energi & serpihan mengorbit
	draw_circle(center, 24.0 + 4.0 * k, Color(0.45, 0.18, 0.88, 0.16 + 0.16 * k))
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 16:
		var a := float(i) * TAU / 16.0
		var wob := 1.0 + 0.08 * sin(spin * 2.0 + float(i) * 1.7)
		outer.append(center + Vector2(cos(a) * 14.0 * wob, sin(a) * 23.0 * wob))
		inner.append(center + Vector2(cos(a) * (8.0 + 3.0 * k), sin(a) * (15.0 + 4.0 * k)))
	draw_colored_polygon(outer, Color(0.55, 0.24, 0.96, 0.55))
	draw_polyline(outer, Color("c48aff"), 1.6)
	draw_colored_polygon(inner, Color(0.08, 0.03, 0.18, 0.94))
	draw_circle(center, 4.5 + 3.0 * k, Color(0.85, 0.68, 1.0, 0.82))
	draw_circle(center, 2.2, Color.WHITE)
	for i in 6:
		var a := spin + float(i) * TAU / 6.0
		var p := center + Vector2(cos(a) * 15.0, sin(a) * 22.0)
		draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), Color("f0dcff"))
	# Bar sisa waktu penutupan
	draw_rect(Rect2(-15, -53, 30, 5), Color(0.06, 0.05, 0.1, 0.92))
	draw_rect(Rect2(-14, -52, 28.0 * (1.0 - k), 3), Color("ff6ad5"))
