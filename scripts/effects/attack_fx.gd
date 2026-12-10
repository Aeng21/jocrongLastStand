extends Node2D
## Efek visual serangan musuh & boss di titik asal serangan (tebasan, tusukan, hantaman tanah,
## cambuk, kilat tembakan, teriakan sonik, hantaman perisai, dan kilat teleportasi).

var style := "slash"
var facing := 1
var reach := 48.0
var tint := Color("ff6ad5")
var life := 0.24
var _t := 0.0
var _light: PointLight2D
var _has_fx_light := false

func setup(st: String, f: int, r: float, col: Color, dur := 0.24) -> void:
	style = st
	facing = f if f != 0 else 1
	reach = maxf(r, 12.0)
	tint = col
	life = maxf(dur, 0.08)
	z_index = 42
	if bool(GameConfig.ATMOSPHERE.enabled) and st in ["slam", "muzzle", "scream", "slash"] and Fx.try_acquire_fx_light():
		_has_fx_light = true
		_light = PointLight2D.new()
		_light.texture = Fx.light_texture()
		_light.color = col
		_light.energy = 0.95
		_light.texture_scale = clampf(reach / 45.0, 0.7, 2.2)
		add_child(_light)

func _exit_tree() -> void:
	if _has_fx_light:
		_has_fx_light = false
		Fx.release_fx_light()

func _process(delta: float) -> void:
	_t += delta
	if _light:
		_light.energy = 0.95 * (1.0 - clampf(_t / life, 0.0, 1.0))
	if _t >= life:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var k := clampf(_t / life, 0.0, 1.0)
	var inv := 1.0 - k
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(float(facing), 1.0))
	match style:
		"slash":
			_draw_slash(k, inv)
		"thrust":
			_draw_thrust(k, inv)
		"slam":
			_draw_slam(k, inv)
		"whip":
			_draw_whip(k, inv)
		"muzzle":
			_draw_muzzle(k, inv)
		"scream":
			_draw_scream(k, inv)
		"bash":
			_draw_bash(k, inv)
		"blink":
			_draw_blink(k, inv)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_slash(k: float, inv: float) -> void:
	var sweep := clampf(k / 0.55, 0.0, 1.0)
	var a0 := deg_to_rad(-110.0)
	var a1 := deg_to_rad(68.0)
	var cur := lerpf(a0, a1, 1.0 - pow(1.0 - sweep, 2.5))
	var fade := clampf(inv * 1.4, 0.0, 1.0)
	# Lapisan tebasan melengkung tajam (luar berwarna, inti putih menyala)
	for i in 4:
		var start := lerpf(a0, cur, 0.22 * float(i))
		var rr := reach - float(i) * (reach * 0.11)
		var col := tint if i < 2 else Color.WHITE
		var al := (0.92 - 0.18 * float(i)) * fade
		draw_arc(Vector2.ZERO, rr, start, cur, 16, Color(col, al), maxf(4.8 - float(i) * 1.0, 1.2))
	# Kilatan ujung bilah & percikan energi
	var tip := Vector2.from_angle(cur) * reach
	draw_circle(tip, 4.5 * fade, Color(tint, 0.45 * fade))
	draw_circle(tip, 2.2 * fade, Color(1, 1, 1, fade))
	for j in 3:
		var sa := cur - float(j + 1) * 0.24
		var sp := Vector2.from_angle(sa) * (reach * (0.95 + 0.18 * k))
		draw_rect(Rect2(sp - Vector2(1.5, 1.5), Vector2(3, 3)), Color(tint.lightened(0.4), fade))

func _draw_thrust(k: float, inv: float) -> void:
	var ext := 1.0 - pow(1.0 - clampf(k / 0.4, 0.0, 1.0), 3.0)
	var l := reach * ext
	var fade := clampf(inv * 1.35, 0.0, 1.0)
	# Tombak cahaya tusukan menusuk lurus ke depan
	var outer := PackedVector2Array([
		Vector2(-6, -4.5 * fade), Vector2(l, 0.0), Vector2(-6, 4.5 * fade), Vector2(4, 0.0)
	])
	draw_colored_polygon(outer, Color(tint, 0.72 * fade))
	var core := PackedVector2Array([
		Vector2(0, -2.0 * fade), Vector2(l + 4.0, 0.0), Vector2(0, 2.0 * fade)
	])
	draw_colored_polygon(core, Color(1, 1, 1, 0.95 * fade))
	# Cincin kejut kecil di pangkal tusukan
	var rx := l * 0.35
	draw_line(Vector2(rx, -9.0 * (0.4 + k)), Vector2(rx - 3.0, 9.0 * (0.4 + k)), Color(tint.lightened(0.35), 0.75 * fade), 1.6)

func _draw_slam(k: float, inv: float) -> void:
	var r_x := reach * (0.35 + 0.75 * (1.0 - pow(1.0 - k, 2.0)))
	var fade := clampf(inv * 1.25, 0.0, 1.0)
	# Ledakan kawah hentaman di permukaan tanah + pilar energi singkat
	draw_rect(Rect2(-r_x, -5.0 * fade, r_x * 2.0, 6.0 * fade), Color(tint, 0.38 * fade))
	draw_line(Vector2(-r_x, -1.0), Vector2(r_x, -1.0), Color(1.0, 0.92, 0.72, 0.95 * fade), 2.5 * fade)
	if k < 0.45:
		var pk := 1.0 - k / 0.45
		draw_rect(Rect2(-8.0 * pk, -reach * 0.9 * pk, 16.0 * pk, reach * 0.9 * pk), Color(tint, 0.42 * pk))
		draw_rect(Rect2(-3.0 * pk, -reach * 0.7 * pk, 6.0 * pk, reach * 0.7 * pk), Color(1, 1, 1, 0.8 * pk))
	# Serpihan batu/aspal & debu memuncrat ke kiri & kanan
	for i in 8:
		var side := -1.0 if i % 2 == 0 else 1.0
		var idx := float(i / 2)
		var sx := side * (8.0 + (12.0 + idx * 9.0) * k)
		var sy := -sin(k * PI) * (14.0 + idx * 5.0) - 2.0
		draw_rect(Rect2(sx - 2.0, sy - 2.0, 3.5, 3.0), Color(0.55, 0.50, 0.48, 0.9 * fade))
		draw_circle(Vector2(sx * 0.75, -3.0 - k * 8.0), 4.0 + k * 5.0, Color(tint, 0.18 * fade))

func _draw_whip(k: float, inv: float) -> void:
	var ext := sin(minf(k * 1.35, 1.0) * PI)
	var l := reach * clampf(ext * 1.15, 0.0, 1.05)
	if l < 4.0:
		return
	var pts := PackedVector2Array()
	var segs := 10
	for i in range(segs + 1):
		var u := float(i) / float(segs)
		var wx := u * l
		var wy := sin(u * 8.0 - k * 14.0) * (7.0 * u * inv) - u * 6.0
		pts.append(Vector2(wx, wy))
	draw_polyline(pts, Color(tint.darkened(0.35), 0.92 * inv), 5.5)
	draw_polyline(pts, Color(tint, 0.95 * inv), 3.0)
	draw_polyline(pts, Color(1.0, 0.85, 0.90, 0.85 * inv), 1.2)
	var tip := pts[pts.size() - 1]
	draw_circle(tip, 5.0 * inv, Color(tint.lightened(0.3), 0.65 * inv))
	draw_circle(tip, 2.2 * inv, Color(1, 1, 1, inv))

func _draw_muzzle(k: float, inv: float) -> void:
	var rr := reach * (0.4 + 0.6 * k)
	var fade := clampf(inv * 1.3, 0.0, 1.0)
	draw_circle(Vector2.ZERO, rr * 0.75, Color(tint, 0.35 * fade))
	# Bintang kilat tembakan 4 sudut + cincin energi
	var star := PackedVector2Array([
		Vector2(rr * 1.35, 0), Vector2(rr * 0.25, -rr * 0.25),
		Vector2(0, -rr * 0.8), Vector2(-rr * 0.2, -rr * 0.2),
		Vector2(-rr * 0.55, 0), Vector2(-rr * 0.2, rr * 0.2),
		Vector2(0, rr * 0.8), Vector2(rr * 0.25, rr * 0.25),
	])
	draw_colored_polygon(star, Color(tint.lightened(0.25), 0.9 * fade))
	draw_circle(Vector2(2.0, 0.0), rr * 0.28, Color(1, 1, 1, fade))
	draw_arc(Vector2.ZERO, rr * 0.95, -0.9, 0.9, 10, Color(tint, 0.75 * fade), 1.5)

func _draw_scream(k: float, inv: float) -> void:
	for i in 3:
		var rk := clampf(k * 1.25 - float(i) * 0.16, 0.0, 1.0)
		if rk <= 0.0:
			continue
		var rr := reach * (0.18 + 0.92 * rk)
		var al := (1.0 - rk) * (0.85 - 0.18 * float(i))
		draw_arc(Vector2.ZERO, rr, 0.0, TAU, 32, Color(tint, al), 3.0 - float(i) * 0.6)
		draw_arc(Vector2.ZERO, rr * 0.88, 0.0, TAU, 24, Color(1, 1, 1, al * 0.55), 1.0)

func _draw_bash(k: float, inv: float) -> void:
	var dx := reach * (0.2 + 0.8 * k)
	var h := 22.0 + 14.0 * k
	draw_arc(Vector2(dx * 0.35, 0), h * 0.55, -1.1, 1.1, 14, Color(tint, 0.9 * inv), 3.2)
	draw_arc(Vector2(dx * 0.2, 0), h * 0.42, -0.95, 0.95, 12, Color(1, 1, 1, 0.85 * inv), 1.6)

func _draw_blink(k: float, inv: float) -> void:
	var h := reach * (0.8 + 0.5 * k)
	var w := 14.0 * inv
	draw_rect(Rect2(-w * 0.5, -h * 0.5, w, h), Color(tint, 0.55 * inv))
	draw_rect(Rect2(-w * 0.2, -h * 0.6, w * 0.4, h * 1.2), Color(1, 1, 1, 0.85 * inv))
	for i in 5:
		var py := lerpf(-h * 0.45, h * 0.45, float(i) / 4.0)
		draw_line(Vector2(-12.0 * k, py), Vector2(12.0 * k, py), Color(tint.lightened(0.35), 0.7 * inv), 1.2)
