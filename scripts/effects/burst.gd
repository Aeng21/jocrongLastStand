extends Node2D
## Efek ledakan / ring blok / flash. Digambar lewat kode.

var radius := 60.0
var tint := Color.WHITE
var style := "blast"
var life := 0.35
var _t := 0.0

var _light: PointLight2D
var _has_fx_light := false

func setup(r: float, c: Color, s: String, l: float) -> void:
	radius = r
	tint = c
	style = s
	life = l
	z_index = 40
	if bool(GameConfig.ATMOSPHERE.enabled) and s != "ring" and Fx.try_acquire_fx_light():
		_has_fx_light = true
		_light = PointLight2D.new()   # ledakan menerangi sekitar sesaat
		_light.texture = Fx.light_texture()
		_light.color = c
		_light.energy = 1.3
		_light.texture_scale = maxf(r / 24.0, 1.0)
		add_child(_light)

func _exit_tree() -> void:
	if _has_fx_light:
		_has_fx_light = false
		Fx.release_fx_light()

func _process(delta: float) -> void:
	_t += delta
	if _light:
		_light.energy = 1.3 * (1.0 - clampf(_t / life, 0.0, 1.0))
	if _t >= life:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var k := clampf(_t / life, 0.0, 1.0)
	var inv := 1.0 - k
	match style:
		"blast":
			var ease_k := 1.0 - pow(1.0 - k, 2.2)
			var rr := radius * (0.28 + 0.72 * ease_k)
			# Gumpalan asap gelap ekspansif di lapisan luar
			for i in 6:
				var a := float(i) * TAU / 6.0 + 0.25
				var off := Vector2.from_angle(a) * (rr * 0.42 * k)
				draw_circle(off, rr * (0.48 - 0.14 * k), Color(0.16, 0.14, 0.18, 0.55 * inv))
			# Bola api berlapis & cincin kejut
			draw_circle(Vector2.ZERO, rr * 0.92, Color(tint.darkened(0.25), 0.78 * inv))
			for i in 5:
				var a := float(i) * TAU / 5.0 + 0.6
				var off := Vector2.from_angle(a) * (rr * 0.32 * ease_k)
				draw_circle(off, rr * 0.46 * inv, Color(tint.lightened(0.12), 0.85 * inv))
			draw_circle(Vector2.ZERO, rr * 0.56 * inv, Color(1.0, 0.92, 0.62, 0.95 * inv))
			if k < 0.35:
				draw_circle(Vector2.ZERO, rr * 0.36 * (1.0 - k / 0.35), Color.WHITE)
			draw_arc(Vector2.ZERO, rr * 1.15, 0.0, TAU, 28, Color(tint.lightened(0.25), 0.85 * inv), 2.0 * inv)
			# Percikan bara menyebar keluar
			for i in 10:
				var a := float(i) * TAU / 10.0 + 0.18
				var p0 := Vector2.from_angle(a) * (rr * (0.55 + 0.52 * k))
				var p1 := Vector2.from_angle(a) * (rr * (0.72 + 0.62 * k))
				draw_line(p0, p1, Color(1.0, 0.88, 0.48, inv), 1.6)
		"ring":
			var r1 := radius * (0.25 + 0.75 * k)
			draw_arc(Vector2.ZERO, r1, 0.0, TAU, 26, Color(tint, inv), 2.5)
			draw_arc(Vector2.ZERO, r1 * 0.72, 0.0, TAU, 20, Color(1.0, 1.0, 1.0, inv), 1.2)
			draw_circle(Vector2.ZERO, r1 * 0.35, Color(tint, 0.25 * inv))
		"flash":
			var rf := radius * (0.45 + 0.55 * k)
			draw_circle(Vector2.ZERO, rf, Color(0.85, 0.96, 1.0, 0.85 * inv))
			draw_arc(Vector2.ZERO, rf * 1.05, 0.0, TAU, 28, Color(0.55, 0.92, 1.0, inv), 2.5)
