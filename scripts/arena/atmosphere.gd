extends Node2D
## Atmosfer kota besar malam hari berbadai:
## - Latar parallax kota berlapis (langit badai + petir, pencakar langit jauh, gedung neon & jalan layang, gang dekat)
## - Kobaran api tong & puing terbakar (nyala api hidup, bara naik, asap, cahaya api bergetar, pantulan di aspal)
## - Uap ventilasi jalanan kota
## - Hujan deras multi-lapisan + percikan tetesan di aspal & platform
## - Petir berkala dengan kilatan bercabang di langit, kilatan layar utama, pencerahan dunia, dan suara guntur
## - Suara ambien hujan terus-menerus (otomatis berhenti saat keluar arena)

const BACKDROP := preload("res://scripts/arena/backdrop_layer.gd")
const AreaProfile := preload("res://scripts/arena/area_profile.gd")

const BARREL_FIRES: Array[float] = [225.0, 645.0, 1065.0]
const DEBRIS_FIRES: Array[float] = [310.0, 858.0]
const STEAM_VENTS: Array[float] = [305.0, 815.0]

var player: Node2D
var arena_ref: Node = null
var _arena_w := 1280.0
var _floor_y := 320.0
var _lantern: PointLight2D
var _canvas_mod: CanvasModulate
var _base_ambient := Color(0.66, 0.66, 0.78)
var _backdrops: Array = []
var _fire_lights: Array = []
var _flash_rect: ColorRect
var _rain_layer: Node2D
var _t := 0.0

# State hujan & percikan
var _drops: Array = []          # {x, y, len, spd, alpha, fg}
var _splashes: Array = []       # {x, y, life, max_life}
var _embers: Array = []         # {pos, vel, life, max_life, col}

# State petir & guntur
var _lightning_cd := 4.5        # sambaran pertama cukup cepat agar pemain langsung merasakan badai
var _lightning_t := -1.0        # >= 0 saat kilatan petir sedang berlangsung
var _lightning_dur := 0.52
var _lightning_near := true
var _lightning_flash := 0.0
var _thunder_delay := -1.0

# Waktu (berurutan: pagi->siang->sore->malam) & Cuaca (timer terpisah): semua di-lerp mulus ~3 detik!
var _target_ambient := Color(0.66, 0.66, 0.78)
var _lights_k := 1.0        # pengali energi lampu (siang = 0, malam = 0.92)
var _target_lights := 1.0
var rain_k := 0.0           # 0..1, hujan memudar masuk/keluar
var _target_rain := 0.0
var day_k := 0.0            # 0 = malam, 1 = siang
var _target_day := 0.0
var morning_k := 0.0        # 0..1, cahaya pagi segar
var _target_morning := 0.0
var dusk_k := 0.0           # 0..1, cahaya sore/senja
var _target_dusk := 0.0
var fog_k := 0.0            # 0..1, kabut cuaca (mendung/gerimis/hujan/badai)
var _target_fog := 0.0
var _area_id := "kota"
var storm := false          # petir hanya saat badai
var _street_lights: Array[PointLight2D] = []

## Terapkan profil WAKTU (GameConfig.TIME_OF_DAY), CUACA (GameConfig.WEATHERS), & AREA secara terpisah.
func apply_environment(td: Dictionary, wd: Dictionary, area: Dictionary, instant := false) -> void:
	var base_amb: Color = td.ambient
	var w_mul: Color = wd.get("ambient_mul", Color.WHITE)
	_target_ambient = AreaProfile.safe_ambient(Color(base_amb.r * w_mul.r, base_amb.g * w_mul.g, base_amb.b * w_mul.b, 1.0))
	_target_lights = clampf(float(td.lights) + (0.25 if float(wd.get("rain", 0.0)) > 0.4 else 0.0), 0.0, 1.0)
	_target_rain = float(wd.get("rain", 0.0))
	_target_day = float(td.get("day", 0.0))
	_target_morning = float(td.get("morning", 0.0))
	_target_dusk = float(td.get("dusk", 0.0))
	_target_fog = float(wd.get("fog", 0.0))
	_area_id = String(area.id)
	storm = bool(wd.get("storm", false))
	for d in _backdrops:
		d.target_day_k = _target_day
		d.target_morning_k = _target_morning
		d.target_dusk_k = _target_dusk
		d.target_rain_k = _target_rain
		d.target_fog_k = _target_fog
		d.area_sky = area.sky
		d.area_id = _area_id
		if instant:
			d.day_k = _target_day
			d.morning_k = _target_morning
			d.dusk_k = _target_dusk
			d.rain_k = _target_rain
			d.fog_k = _target_fog
		d.queue_redraw()
	var is_kota := _area_id == "kota"
	for f in _fire_lights:
		if is_instance_valid(f.node):
			f.node.visible = is_kota
	if instant:
		_base_ambient = _target_ambient
		_lights_k = _target_lights
		rain_k = _target_rain
		day_k = _target_day
		morning_k = _target_morning
		dusk_k = _target_dusk
		fog_k = _target_fog
		if is_instance_valid(_canvas_mod):
			_canvas_mod.color = _base_ambient
		for l in _street_lights:
			if is_instance_valid(l):
				l.energy = (0.75 if _area_id == "kota" else 0.42) * _lights_k
	Sfx.set_rain(_target_rain > 0.05)

## Kompatibilitas pemanggil lama.
func apply_time(td: Dictionary, area: Dictionary, _day: float, instant := false) -> void:
	apply_environment(td, GameConfig.WEATHERS["cerah"], area, instant)

func _step_time(delta: float) -> void:
	var k := clampf(delta / 2.8, 0.0, 1.0)   # transisi ~3 detik super halus
	_base_ambient = _base_ambient.lerp(_target_ambient, k)
	_lights_k = lerpf(_lights_k, _target_lights, k)
	rain_k = move_toward(rain_k, _target_rain, delta / 3.2)
	day_k = move_toward(day_k, _target_day, delta / 3.2)
	morning_k = move_toward(morning_k, _target_morning, delta / 3.2)
	dusk_k = move_toward(dusk_k, _target_dusk, delta / 3.2)
	fog_k = move_toward(fog_k, _target_fog, delta / 3.2)
	for d in _backdrops:
		d.day_k = day_k
		d.morning_k = morning_k
		d.dusk_k = dusk_k
		d.rain_k = rain_k
		d.fog_k = fog_k
	for l in _street_lights:
		if is_instance_valid(l):
			l.energy = (0.75 if _area_id == "kota" else 0.42) * _lights_k

func setup(p: Node2D, arena_width: float, floor_y: float, arena_node: Node = null) -> void:
	player = p
	arena_ref = arena_node
	_arena_w = arena_width
	_floor_y = floor_y
	_build_parallax()
	_init_rain()
	_init_embers()

	_rain_layer = _RainOverlay.new()
	_rain_layer.atm = self
	_rain_layer.z_index = 12
	add_child(_rain_layer)

	var cfg: Dictionary = GameConfig.ATMOSPHERE
	if bool(cfg.enabled):
		_base_ambient = cfg.ambient
		_canvas_mod = CanvasModulate.new()
		_canvas_mod.color = _base_ambient
		add_child(_canvas_mod)
		_lantern = _light(Color("ffd9a0"), 0.8, 2.4)
		player.add_child(_lantern)
		_lantern.position = Vector2(0, -30)
		for x in range(100, int(arena_width), 260):
			var l := _light(Color("ffb860"), 0.75, 1.7)
			add_child(l)
			l.position = Vector2(x + 9, 97)
			_street_lights.append(l)
		# Cahaya hangat bergetar dari setiap tong kobaran api & puing terbakar
		for fx in BARREL_FIRES:
			var fl := _light(Color("ff7b2e"), 0.85, 1.55)
			add_child(fl)
			fl.position = Vector2(fx, floor_y - 22.0)
			_fire_lights.append({"node": fl, "base": 0.85, "phase": fx * 0.07})
		for rx in DEBRIS_FIRES:
			var dl := _light(Color("ff6a24"), 0.55, 1.05)
			add_child(dl)
			dl.position = Vector2(rx, floor_y - 10.0)
			_fire_lights.append({"node": dl, "base": 0.55, "phase": rx * 0.11})
		_build_lightning_overlay()
		_build_vignette(float(cfg.vignette))

	Sfx.set_rain(true)

func _exit_tree() -> void:
	Sfx.set_rain(false)

func _light(color: Color, energy: float, tex_scale: float) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = Fx.light_texture()
	l.color = color
	l.energy = energy
	l.texture_scale = tex_scale
	return l

func _build_parallax() -> void:
	var bg := ParallaxBackground.new()
	add_child(bg)
	var specs := [
		{"kind": "sky", "scale": 0.0},
		{"kind": "far_skyline", "scale": 0.10},
		{"kind": "mid_city", "scale": 0.26},
		{"kind": "near_city", "scale": 0.48},
	]
	for s in specs:
		var layer := ParallaxLayer.new()
		layer.motion_scale = Vector2(float(s.scale), 0.0)
		var d: Node2D = BACKDROP.new()
		d.kind = s.kind
		layer.add_child(d)
		bg.add_child(layer)
		_backdrops.append(d)

func _build_lightning_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 7
	add_child(layer)
	_flash_rect = ColorRect.new()
	_flash_rect.color = Color(0.76, 0.88, 1.0, 0.0)
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_flash_rect)

func _build_vignette(strength: float) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.45, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, strength)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 160
	tex.height = 90
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var tr := TextureRect.new()
	tr.texture = tex
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(tr)

func _init_rain() -> void:
	_drops.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9012
	# 300 tetes hujan deras (210 lapis tengah + 90 lapis depan cepat)
	for i in 300:
		var fg := i >= 210
		_drops.append({
			"x": rng.randf_range(0.0, _arena_w + 80.0),
			"y": rng.randf_range(-20.0, _floor_y),
			"len": rng.randf_range(16.0, 25.0) if fg else rng.randf_range(10.0, 17.0),
			"spd": rng.randf_range(440.0, 560.0) if fg else rng.randf_range(310.0, 410.0),
			"alpha": rng.randf_range(0.30, 0.48) if fg else rng.randf_range(0.18, 0.34),
			"fg": fg,
		})

func _init_embers() -> void:
	_embers.clear()
	for i in 28:
		_embers.append(_make_ember(true))

func _make_ember(random_age: bool) -> Dictionary:
	var sources: Array = BARREL_FIRES + DEBRIS_FIRES
	var fx: float = float(sources[randi() % sources.size()])
	var is_barrel := fx in BARREL_FIRES
	var base_y := _floor_y - (20.0 if is_barrel else 7.0)
	var max_l := randf_range(0.85, 1.8)
	var life := randf_range(0.0, max_l) if random_age else max_l
	var age := max_l - life
	return {
		"pos": Vector2(fx + randf_range(-5.0, 5.0), base_y - age * randf_range(18.0, 34.0)),
		"vel": Vector2(randf_range(-14.0, 12.0), -randf_range(22.0, 44.0)),
		"life": life,
		"max_life": max_l,
		"col": Color("ffd86b") if randf() < 0.45 else Color("ff782e"),
	}

func trigger_lightning(near := true) -> void:
	_lightning_t = 0.0
	_lightning_dur = 0.52 if near else 0.38
	_lightning_near = near
	_thunder_delay = randf_range(0.14, 0.28) if near else randf_range(0.32, 0.58)
	var bolt := _generate_bolt()
	for d in _backdrops:
		if d.kind == "sky":
			d.lightning_bolt = bolt

func _generate_bolt() -> Array:
	var segs: Array = []
	var x := randf_range(95.0, 565.0)
	var y := 6.0
	var target_y := randf_range(165.0, 235.0)
	var steps := 10
	var dy := (target_y - y) / float(steps)
	for i in steps:
		var nx := x + randf_range(-24.0, 24.0)
		var ny := y + dy
		segs.append([Vector2(x, y), Vector2(nx, ny), 2.2 - float(i) * 0.12])
		# Cabang petir acak
		if i >= 2 and i <= 7 and randf() < 0.45:
			var bx := nx
			var by := ny
			var dir := -1.0 if randf() < 0.5 else 1.0
			for b_i in 3:
				var nbx := bx + dir * randf_range(10.0, 22.0)
				var nby := by + randf_range(14.0, 24.0)
				segs.append([Vector2(bx, by), Vector2(nbx, nby), 1.1])
				bx = nbx
				by = nby
		x = nx
		y = ny
	return segs

func _process(delta: float) -> void:
	_t += delta
	_step_time(delta)
	_step_lightning(delta)
	_step_rain(delta)
	_step_embers(delta)
	_step_lights()
	queue_redraw()
	if _rain_layer:
		_rain_layer.queue_redraw()

func _step_lightning(delta: float) -> void:
	if _thunder_delay >= 0.0:
		_thunder_delay -= delta
		if _thunder_delay <= 0.0:
			_thunder_delay = -1.0
			Sfx.play("thunder_near" if _lightning_near else "thunder_far", -3.0 if _lightning_near else -7.5)
			if _lightning_near:
				Fx.shake(1.8)

	if _lightning_t >= 0.0:
		_lightning_t += delta
		var k := _lightning_t / maxf(_lightning_dur, 0.01)
		if k >= 1.0:
			_lightning_t = -1.0
			_lightning_flash = 0.0
			for d in _backdrops:
				d.lightning_flash = 0.0
				d.lightning_bolt = []
		else:
			# Kurva kilat ganda realistis: kilas awal tajam -> redup singkat -> puncak terang -> pudar
			var peak := 1.0 if _lightning_near else 0.62
			if k < 0.14:
				_lightning_flash = peak * 0.85 * (k / 0.14)
			elif k < 0.26:
				_lightning_flash = peak * lerpf(0.85, 0.18, (k - 0.14) / 0.12)
			elif k < 0.40:
				_lightning_flash = peak * lerpf(0.18, 1.0, (k - 0.26) / 0.14)
			else:
				var fade := (k - 0.40) / 0.60
				_lightning_flash = peak * pow(1.0 - fade, 2.2)
			for d in _backdrops:
				d.lightning_flash = _lightning_flash
	elif storm:
		_lightning_cd -= delta
		if _lightning_cd <= 0.0:
			_lightning_cd = randf_range(7.5, 14.5)
			trigger_lightning(randf() < 0.62)

	if _flash_rect:
		_flash_rect.color.a = clampf(_lightning_flash * 0.34, 0.0, 0.36)
	if _canvas_mod:
		_canvas_mod.color = _base_ambient.lerp(Color(0.95, 0.98, 1.08), clampf(_lightning_flash * 0.72, 0.0, 0.75))

func _step_lights() -> void:
	if _lantern and is_instance_valid(player):
		var boost := 0.9 if player.weapons.flash_left > 0.0 else 0.0
		_lantern.energy = 0.8 + sin(_t * 7.0) * 0.05 + boost
	for f in _fire_lights:
		var node: PointLight2D = f["node"]
		var ph: float = float(f["phase"])
		var flick := sin(_t * 14.0 + ph) * 0.10 + sin(_t * 23.0 + ph * 1.7) * 0.06
		node.energy = maxf(0.2, float(f["base"]) + flick)

func _step_rain(delta: float) -> void:
	var wind_x := -95.0
	var plats: Array = arena_ref.PLATFORMS if (arena_ref != null and "PLATFORMS" in arena_ref) else []
	var pdown: Array = arena_ref.plat_down if (arena_ref != null and "plat_down" in arena_ref) else []

	for dr in _drops:
		var prev_y: float = float(dr["y"])
		var spd: float = float(dr["spd"])
		var nx: float = float(dr["x"]) + wind_x * (spd / 380.0) * delta
		var ny: float = prev_y + spd * delta
		var hit_y := -1.0

		# Cek percikan di atas platform baja yang masih utuh
		if not bool(dr["fg"]) and ny >= 190.0 and ny <= 285.0:
			for pi in plats.size():
				if pdown.size() > pi and float(pdown[pi]) > 0.0:
					continue
				var r: Rect2 = plats[pi]
				if nx >= r.position.x and nx <= r.end.x and prev_y <= r.position.y and ny >= r.position.y:
					hit_y = r.position.y
					break

		if hit_y < 0.0 and ny >= _floor_y:
			hit_y = _floor_y + randf_range(0.0, 3.0)

		if hit_y >= 0.0:
			if _splashes.size() < 48 and randf() < 0.42:
				_splashes.append({"x": nx, "y": hit_y, "life": 0.16, "max_life": 0.16})
			ny = randf_range(-28.0, -4.0)
			nx = randf_range(0.0, _arena_w + 110.0)
		elif nx < -30.0:
			nx += _arena_w + 110.0

		dr["x"] = nx
		dr["y"] = ny

	var i := _splashes.size() - 1
	while i >= 0:
		var sp: Dictionary = _splashes[i]
		sp["life"] = float(sp["life"]) - delta
		if float(sp["life"]) <= 0.0:
			_splashes.remove_at(i)
		i -= 1

func _step_embers(delta: float) -> void:
	for i in _embers.size():
		var e: Dictionary = _embers[i]
		e["life"] = float(e["life"]) - delta
		if float(e["life"]) <= 0.0:
			_embers[i] = _make_ember(false)
			continue
		var vel: Vector2 = e["vel"]
		vel.x += sin(_t * 6.0 + float(i) * 1.3) * 28.0 * delta
		e["pos"] = Vector2(e["pos"]) + vel * delta
		e["vel"] = vel

# Gambar kobaran api, asap, bara, uap ventilasi (khusus Jalan Kota) + kabut cuaca / kunang-kunang desa
func _draw() -> void:
	if fog_k > 0.04:
		for i in 4:
			var fx := fmod(_t * (10.0 + i * 3.0) + i * 330.0, _arena_w + 420.0) - 210.0
			draw_rect(Rect2(fx, _floor_y - 36.0 + i * 7.0, 340.0, 26.0), Color(0.76, 0.82, 0.90, 0.065 * fog_k))
	if _area_id == "pedesaan" and day_k < 0.65:
		# Kunang-kunang kuning hangat berterbangan pelan di halaman desa Mbah Mulyono
		var fa := clampf((0.65 - day_k) / 0.45, 0.0, 1.0)
		for i in 16:
			var px := fmod(float(i) * 83.0 + sin(_t * 0.7 + float(i) * 1.9) * 26.0, _arena_w)
			var py := _floor_y - 24.0 - fmod(float(i) * 29.0, 110.0) + cos(_t * 1.2 + float(i) * 2.3) * 10.0
			var tw := 0.35 + 0.65 * absf(sin(_t * 2.8 + float(i) * 1.7))
			draw_circle(Vector2(px, py), 4.0, Color(1.0, 0.90, 0.38, 0.14 * fa * tw))
			draw_rect(Rect2(px - 1.0, py - 1.0, 2.0, 2.0), Color(1.0, 0.96, 0.62, 0.85 * fa * tw))
	if _area_id != "kota":
		return
	# 1. Uap putih tipis naik dari lubang ventilasi jalanan kota
	for vx in STEAM_VENTS:
		draw_rect(Rect2(vx - 8, _floor_y + 1, 16, 3), Color("0a0c14"))
		for k in 5:
			var prog := fmod(_t * 0.48 + float(k) * 0.2 + vx * 0.01, 1.0)
			var sy := _floor_y - 3.0 - prog * 34.0
			var sx := vx + sin(_t * 2.2 + float(k) * 1.5) * (3.0 + prog * 7.0)
			var rad := 3.0 + prog * 8.0
			var a := sin(prog * PI) * 0.14
			draw_circle(Vector2(sx, sy), rad, Color(0.75, 0.82, 0.94, a))

	# 2. Kobaran api di 3 tong besi (multi-lapis: asap -> halo oranye -> lidah merah -> jingga -> inti kuning-putih)
	for fx in BARREL_FIRES:
		_draw_fire_plume(fx, _floor_y - 18.0, 1.0)
		# Pantulan api bergetar di aspal basah
		var fw := 36.0 + sin(_t * 15.0 + fx) * 6.0
		draw_rect(Rect2(fx - fw * 0.5, _floor_y + 3.0, fw, 4.0), Color(1.0, 0.45, 0.14, 0.20))
		draw_rect(Rect2(fx - fw * 0.28, _floor_y + 5.0, fw * 0.56, 2.0), Color(1.0, 0.78, 0.30, 0.18))

	# 3. Kobaran api lebih kecil di puing jalanan
	for rx in DEBRIS_FIRES:
		_draw_fire_plume(rx, _floor_y - 6.0, 0.68)
		var fw := 24.0 + sin(_t * 17.0 + rx) * 4.0
		draw_rect(Rect2(rx - fw * 0.5, _floor_y + 2.0, fw, 3.0), Color(1.0, 0.42, 0.12, 0.16))

	# 4. Bara api (embers) melayang naik terbawa angin malam
	for e in _embers:
		var a := clampf(float(e["life"]) / float(e["max_life"]), 0.0, 1.0)
		var p: Vector2 = e["pos"]
		var c: Color = e["col"]
		draw_rect(Rect2(p, Vector2(2, 2)), Color(c.r, c.g, c.b, a * 0.9))

func _draw_fire_plume(x: float, base_y: float, scale: float) -> void:
	var ph := x * 0.13
	# Kepulan asap gelap naik dari atas api
	for si in 4:
		var prog := fmod(_t * 0.65 + float(si) * 0.25 + ph, 1.0)
		var sy := base_y - (10.0 + prog * 34.0) * scale
		var sx := x - prog * 10.0 + sin(_t * 3.0 + float(si) * 2.0) * 3.5
		var sr := (3.5 + prog * 6.5) * scale
		draw_circle(Vector2(sx, sy), sr, Color(0.08, 0.08, 0.12, sin(prog * PI) * 0.28))

	# Pendar hangat berlapis lembut di sekitar api (tanpa tepi lingkaran keras)
	var glow_r := (19.0 + sin(_t * 16.0 + ph) * 2.5) * scale
	var gc := Vector2(x, base_y - 6.0 * scale)
	draw_circle(gc, glow_r * 1.35, Color(1.0, 0.38, 0.08, 0.055))
	draw_circle(gc, glow_r * 0.92, Color(1.0, 0.46, 0.12, 0.085))
	draw_circle(gc, glow_r * 0.56, Color(1.0, 0.66, 0.22, 0.12))

	# Lidah api luar (merah-oranye menari)
	var h1 := (17.0 + sin(_t * 15.0 + ph) * 3.5) * scale
	var h2 := (13.0 + cos(_t * 19.0 + ph * 1.4) * 2.8) * scale
	var sway := sin(_t * 11.0 + ph) * 2.5 * scale
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - 7.0 * scale, base_y + 1.0),
		Vector2(x - 5.0 * scale, base_y - h2 * 0.65),
		Vector2(x + sway, base_y - h1),
		Vector2(x + 5.0 * scale, base_y - h2 * 0.72),
		Vector2(x + 7.0 * scale, base_y + 1.0),
	]), Color("d9381e"))

	# Lidah api tengah (oranye terang)
	var hm := (12.5 + sin(_t * 21.0 + ph * 0.8) * 2.5) * scale
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - 5.0 * scale, base_y + 1.0),
		Vector2(x - 2.5 * scale + sway * 0.5, base_y - hm),
		Vector2(x + 1.0 * scale - sway * 0.4, base_y - hm * 0.88),
		Vector2(x + 5.0 * scale, base_y + 1.0),
	]), Color("ff7f24"))

	# Inti api panas (kuning terang -> putih-kuning)
	var hc := (7.0 + cos(_t * 26.0 + ph) * 1.8) * scale
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - 3.0 * scale, base_y + 1.0),
		Vector2(x + sway * 0.3, base_y - hc),
		Vector2(x + 3.0 * scale, base_y + 1.0),
	]), Color("ffe36e"))
	draw_rect(Rect2(x - 1.5 * scale, base_y - 2.5 * scale, 3.0 * scale, 2.5 * scale), Color("fff7cc"))

func _draw_rain_overlay(canvas: Node2D) -> void:
	if rain_k <= 0.01:
		return
	var lf := clampf(_lightning_flash, 0.0, 1.0)
	for dr in _drops:
		var x: float = float(dr["x"])
		var y: float = float(dr["y"])
		var l: float = float(dr["len"])
		var fg: bool = bool(dr["fg"])
		var a: float = clampf(float(dr["alpha"]) + lf * 0.28, 0.0, 0.85) * rain_k
		var dx := -l * 0.24
		var col := Color(0.76, 0.87, 1.0, a) if not fg else Color(0.84, 0.93, 1.0, a)
		canvas.draw_line(Vector2(x, y), Vector2(x + dx, y + l), col, 1.3 if fg else 1.0)

	# Percikan tetes air hujan memantul di aspal basah & platform baja
	for sp in _splashes:
		var k := 1.0 - clampf(float(sp["life"]) / float(sp["max_life"]), 0.0, 1.0)
		var sx: float = float(sp["x"])
		var sy: float = float(sp["y"])
		var spread := 1.5 + k * 4.5
		var hop := sin(k * PI) * 3.0
		var a := (1.0 - k) * (0.55 + 0.3 * lf) * rain_k
		var col := Color(0.76, 0.88, 1.0, a)
		canvas.draw_rect(Rect2(sx - spread, sy - hop, 1.5, 1.5), col)
		canvas.draw_rect(Rect2(sx + spread - 1.0, sy - hop * 0.85, 1.5, 1.5), col)
		canvas.draw_line(Vector2(sx - spread * 0.8, sy), Vector2(sx + spread * 0.8, sy), Color(0.68, 0.82, 0.98, a * 0.65), 1.0)

class _RainOverlay extends Node2D:
	var atm
	func _draw() -> void:
		if atm != null:
			atm._draw_rain_overlay(self)
