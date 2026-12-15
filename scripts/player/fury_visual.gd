extends Node2D
## Tampilan final Mode Murka (Ayam Perang):
## - Aura api piksel + partikel bara CPUParticles2D di belakang tubuh (berkedip saat sisa < 2 dtk)
## - Animasi aktivasi 0,6 dtk: kumpul amarah -> ledakan kostum -> pedang berantai terbang ke sayap + balon teriakan
## - Dua pedang melengkung pixel-art (fury_blade.png) terikat rantai (fury_chain_link.png), berayun alami saat diam
## - Tebasan rantai 360° sudut bebas PERSIS menutupi kipas hitbox (120°/130px; combo 3: 140°/150px)
## - Hantam tanah (menukik + gelombang kejut 80px kiri-kanan x 40px tinggi + retakan + batu)
## - Dash tebas (dua pedang silang + kilatan tebasan merah)
## - Putaran 360° (radius 105px, dua pedang mengorbit + pusaran api)
## - Tarik rantai (pedang melesat lurus ke target hingga 230px)
## - Kelelahan (uap napas + keringat, tanpa dialog)
## Semua koordinat lokal terhadap kaki pemain (Node ini anak Player, tidak ikut dibalik).

const SpriteLib := preload("res://scripts/components/sprite_lib.gd")
const UI := preload("res://scripts/ui/ui_util.gd")

const TEX_BLADE := "res://assets/visuals/effects/fury/fury_blade.png"
const TEX_CHAIN := "res://assets/visuals/effects/fury/fury_chain_link.png"

const COL_DEEP_RED := Color("8a1018")
const COL_CRIMSON := Color("e6262e")
const COL_ORANGE := Color("ff7824")
const COL_GOLD := Color("ffd65c")
const COL_WHITE_HOT := Color("fff6c8")

var player
var _aura: Node2D
var _fire_aura: ColorRect
var _fire_mat: ShaderMaterial
var _back_layer: Node2D
var _embers: CPUParticles2D
var _font: Font
var _title_font: Font

# Pelacak transisi untuk memicu SFX & efek sekali jalan (read-only terhadap fury.gd)
var _hooked := false
var _prev_slash_t := -1.0
var _prev_spin_t := -1.0
var _prev_chain_t := -1.0
var _prev_slam_t := -1.0
var _prev_chain_cd := 0.0
var _chain_ready_flash := 0.0
var _was_fury_on := false
var _recover_t := -1.0
var _recover_dur := 1.85
var _roar_clink_played := false

func _ready() -> void:
	_font = ThemeDB.fallback_font
	_title_font = UI.title_font()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 2

	_aura = Node2D.new()
	_aura.z_as_relative = false
	_aura.z_index = 1   # di depan Merchant/tiang (z=0), tapi tetap di belakang tubuh ayam (Player z=2)
	_aura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_aura)
	_aura.draw.connect(_draw_aura)

	# Shader kobaran api piksel organik 1:1 (multi-lidah api liar + gradien suhu realistis + arah angin gerak!)
	_fire_aura = ColorRect.new()
	_fire_aura.name = "FuryFireAura"
	_fire_aura.position = Vector2(-42.0, -84.0)
	_fire_aura.size = Vector2(84.0, 96.0)
	_fire_aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fire_aura.visible = false
	var fsh := Shader.new()
	fsh.code = """
shader_type canvas_item;
uniform float u_strength = 1.0;
uniform vec2 u_vel = vec2(0.0, 0.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	v += 0.52 * vnoise(p);
	v += 0.28 * vnoise(p * 2.08 + vec2(11.3, 5.7));
	v += 0.14 * vnoise(p * 4.18 + vec2(3.1, 17.9));
	v += 0.06 * vnoise(p * 8.30 + vec2(19.7, 9.2));
	return v;
}

void fragment() {
	// Resolusi piksel 1:1 tajam (84x96) seukuran piksel sprite ayam
	vec2 grid = vec2(84.0, 96.0);
	vec2 uv = floor(UV * grid) / grid;
	// Pusat tubuh ayam berada di sekitar uv = (0.5, 0.69); rel.y positif ke ATAS
	vec2 rel = vec2((uv.x - 0.5) * 2.0, (0.69 - uv.y) * 2.0);
	float t = TIME;

	// Angin fisik sesuai kecepatan pemain (lari kanan -> api berkibar ke kiri; lompat naik -> sedikit turun; jatuh -> berkibar naik!)
	float rise = max(rel.y + 0.45, 0.0);
	vec2 wind = clamp(vec2(u_vel.x * 0.0015, -u_vel.y * 0.0009), vec2(-0.42, -0.22), vec2(0.42, 0.26)) * pow(rise, 1.15);
	vec2 p = rel + wind;

	// Turbulensi pusaran udara naik (domain warping) agar jilatan api melengkung, terbelah, & meliuk alami
	float sway = sin(p.y * 4.2 - t * 7.2) * 0.075 * rise;
	float wx = (fbm(vec2(p.x * 3.1, p.y * 2.4 - t * 5.8)) - 0.5) * (0.42 + 0.68 * rise) + sway;
	float wy = (fbm(vec2(p.x * 3.8 + 19.4, p.y * 2.8 - t * 6.8)) - 0.5) * 0.34;
	vec2 wp = p + vec2(wx, wy);

	// Dasar kobaran memeluk badan ayam (bulat lembut di kaki, BUKAN segitiga & BUKAN garis potong datar)
	float body_d = length(vec2(wp.x / 0.38, (wp.y + 0.02) / 0.46));

	// Beberapa lidah api ramping naik asimetris (tengah tinggi, kiri & kanan meliuk terpisah)
	float t_mid = length(vec2((wp.x + sin(t * 4.1) * 0.04) / 0.22, (wp.y - 0.32) / 0.68));
	float t_left = length(vec2((wp.x + 0.21) / 0.17, (wp.y - 0.14) / 0.52));
	float t_right = length(vec2((wp.x - 0.21) / 0.17, (wp.y - 0.18) / 0.56));
	float shape_d = min(body_d, min(t_mid, min(t_left, t_right)));

	// Jilatan api berfrekuensi tinggi (menciptakan ujung runcing tipis & lidah terpecah realistis)
	float streaky = fbm(vec2(wp.x * 6.8, wp.y * 3.4 - t * 8.6));
	float detail = fbm(vec2(wp.x * 12.5 + 7.1, wp.y * 8.2 - t * 12.0));
	float flame_tex = streaky * 0.66 + detail * 0.34;

	// Potong halus dekat tepi ColorRect agar tidak pernah terpotong kotak
	float edge_mask = smoothstep(0.0, 0.08, uv.x) * smoothstep(1.0, 0.92, uv.x)
		* smoothstep(0.0, 0.10, uv.y) * smoothstep(1.0, 0.92, uv.y);

	// Intensitas panas: terpanas memeluk badan, makin dingin saat naik ke ujung lidah api (kuning -> oranye -> merah tua!)
	float cool_top = max(p.y - 0.08, 0.0) * 0.42;
	float heat = (1.14 - shape_d * 0.96 - cool_top + (flame_tex - 0.44) * 1.18) * edge_mask * u_strength;

	// Pudar melengkung organik di bawah kaki (tetap terlihat alami saat di udara)
	heat *= smoothstep(-0.56, -0.26, p.y + (streaky - 0.5) * 0.20);

	// Percikan lidah api kecil yang terlepas naik di atas puncak api
	float wisp = vnoise(vec2(wp.x * 10.5, wp.y * 7.5 - t * 11.5));
	float wisp_zone = smoothstep(0.95, 0.35, length(vec2(p.x / 0.52, (p.y - 0.48) / 0.72))) * edge_mask;
	if (wisp > 0.78 && wisp_zone > 0.35 && heat < 0.34) {
		heat = max(heat, 0.36 + (wisp - 0.78) * 1.6 * u_strength);
	}

	// Palet api piksel realistis bertingkat 5 lapis (inti putih-emas di dasar -> kuning -> oranye -> merah menyala -> bara merah gelap)
	vec4 col = vec4(0.0);
	if (heat > 0.96) {
		col = vec4(1.0, 0.98, 0.76, 0.95);
	} else if (heat > 0.76) {
		col = vec4(1.0, 0.78, 0.22, 0.93);
	} else if (heat > 0.56) {
		col = vec4(1.0, 0.42, 0.08, 0.90);
	} else if (heat > 0.40) {
		col = vec4(0.86, 0.15, 0.07, 0.85);
	} else if (heat > 0.30) {
		col = vec4(0.42, 0.05, 0.06, 0.54);
	}
	COLOR = col;
}
"""
	_fire_mat = ShaderMaterial.new()
	_fire_mat.shader = fsh
	_fire_aura.material = _fire_mat
	_aura.add_child(_fire_aura)

	_back_layer = Node2D.new()
	_back_layer.z_as_relative = false
	_back_layer.z_index = 1   # di depan aura & Merchant/tiang (z=0), benar-benar di BELAKANG tubuh ayam (Player z=2)
	_back_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_back_layer)
	_back_layer.draw.connect(_draw_back_layer)

	_embers = CPUParticles2D.new()
	_embers.name = "FuryEmbers"
	_embers.position = Vector2(0.0, -14.0)
	_embers.texture = _make_pixel_tex(2)
	_embers.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_embers.emitting = false
	_embers.amount = 34
	_embers.lifetime = 0.78
	_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_embers.emission_rect_extents = Vector2(15.0, 16.0)
	_embers.direction = Vector2(0.0, -1.0)
	_embers.spread = 34.0
	_embers.gravity = Vector2(0.0, -82.0)
	_embers.initial_velocity_min = 24.0
	_embers.initial_velocity_max = 68.0
	_embers.scale_amount_min = 0.9
	_embers.scale_amount_max = 1.9
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 0.75, 1.0])
	grad.colors = PackedColorArray([
		Color("fff2a0"), Color("ff7a24"), Color("d91e26"), Color(0.4, 0.04, 0.06, 0.0)
	])
	_embers.color_ramp = grad
	_aura.add_child(_embers)

func _make_pixel_tex(sz := 2) -> ImageTexture:
	var im := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	im.fill(Color.WHITE)
	return ImageTexture.create_from_image(im)

func _f():
	return player.fury if player and player.get("fury") else null

func _h() -> float:
	return GameConfig.PLAYER.crouch_height if player.crouching else GameConfig.PLAYER.stand_height

func _is_low_time(f) -> bool:
	if f == null or not f.is_active():
		return false
	if Progress.dev_mode and Progress.dev_fury:
		return false
	return float(f.time_left) < 2.0

func _on_activated() -> void:
	_roar_clink_played = false
	Sfx.play("fury_roar", -3.0)

func _process(_delta: float) -> void:
	var f = _f()
	if f != null and not _hooked:
		_hooked = true
		if f.has_signal("activated") and not f.activated.is_connected(_on_activated):
			f.activated.connect(_on_activated)

	if f != null:
		var alive: bool = player != null and not bool(player.health.dead)
		var want_emit: bool = alive and f.is_on()
		var low_flick: bool = want_emit and _is_low_time(f) and (int(Time.get_ticks_msec() / 85) % 2 == 0)
		_embers.emitting = want_emit and not low_flick
		_embers.position.y = -_h() * 0.42
		if is_instance_valid(_fire_aura):
			_fire_aura.visible = want_emit
			if want_emit:
				var str_val := clampf(f.state_t / maxf(float(GameConfig.FURY.activate_time), 0.1), 0.25, 1.0) if f.is_activating() else 1.0
				if low_flick:
					str_val *= 0.45
				_fire_mat.set_shader_parameter("u_strength", str_val)
				_fire_mat.set_shader_parameter("u_vel", player.velocity if player != null else Vector2.ZERO)
				_fire_aura.position.y = -(_h() + 40.0)

		# Pemicu SFX serangan (membaca state secara read-only)
		if f.is_activating() and not _roar_clink_played and f.state_t >= float(GameConfig.FURY.activate_time) * 0.44:
			_roar_clink_played = true
			Sfx.play("fury_chain", -4.0, 1.05)
		if f.slash_t >= 0.0 and (_prev_slash_t < 0.0 or f.slash_t < _prev_slash_t):
			Sfx.play("fury_heavy" if f.slash_heavy else "fury_slash", -3.0 if f.slash_heavy else -5.0, randf_range(0.92, 1.12))
			if f.slash_heavy:
				Sfx.play("fury_chain", -5.0, 0.85)
		if f.spin_t >= 0.0 and (_prev_spin_t < 0.0 or f.spin_t < _prev_spin_t):
			Sfx.play("fury_spin", -3.0)
			Sfx.play("fury_chain", -5.0, 1.15)
		if f.chain_t >= 0.0 and (_prev_chain_t < 0.0 or f.chain_t < _prev_chain_t):
			Sfx.play("fury_chain", -2.0, 1.0)
		if f.slam_t >= 0.0 and (_prev_slam_t < 0.0 or f.slam_t < _prev_slam_t):
			Sfx.play("fury_slam", -2.0)

		_prev_slash_t = float(f.slash_t)
		_prev_spin_t = float(f.spin_t)
		_prev_chain_t = float(f.chain_t)
		_prev_slam_t = float(f.slam_t)
		var cur_chain_cd := float(f.chain_cd_left()) if f.has_method("chain_cd_left") else 0.0
		if _prev_chain_cd > 0.0 and cur_chain_cd <= 0.0 and f.is_active():
			_chain_ready_flash = 0.30
			Sfx.play("fury_chain", -9.0, 1.35)
		_prev_chain_cd = cur_chain_cd
		var now_on: bool = alive and f.is_on()
		if _was_fury_on and not now_on and alive:
			_recover_t = 0.0
			_recover_dur = 1.90 if f.is_exhausted() else 1.45
			Sfx.play("fury_chain", -8.0, 0.72)
		elif now_on or not alive:
			_recover_t = -1.0
		_was_fury_on = now_on
	if _recover_t >= 0.0:
		_recover_t += _delta
		if _recover_t >= _recover_dur:
			_recover_t = -1.0
	_chain_ready_flash = maxf(_chain_ready_flash - _delta, 0.0)

	queue_redraw()
	_aura.queue_redraw()
	_back_layer.queue_redraw()

# =========================================================================
#  AURA DI BELAKANG TUBUH (z_index = -2): hanya bara tanah tipis saat berdiri (tanpa lingkaran kaku!)
# =========================================================================
func _draw_aura() -> void:
	var f = _f()
	if f == null or not f.is_on() or player.health.dead:
		return
	if not player.is_on_floor():
		return
	var k := 1.0
	if f.is_activating():
		k = clampf(f.state_t / maxf(float(GameConfig.FURY.activate_time), 0.1), 0.0, 1.0)
	var warn_mult := 0.35 if (_is_low_time(f) and int(Time.get_ticks_msec() / 85) % 2 == 0) else 1.0
	var a_scale := k * warn_mult
	# Pantulan cahaya bara tipis di lantai aspal tepat di bawah kaki
	_aura.draw_rect(Rect2(-16.0 * k, -1.0, 32.0 * k, 2.0), Color(1.0, 0.38, 0.10, 0.48 * a_scale))
	_aura.draw_rect(Rect2(-9.0 * k, -1.0, 18.0 * k, 1.0), Color(1.0, 0.82, 0.32, 0.58 * a_scale))

# =========================================================================
#  PEDANG TANGAN BELAKANG (z_index = -1, di belakang tubuh ayam hanya saat diperlukan)
# =========================================================================
func _draw_back_layer() -> void:
	# Kedua pedang digambar di tangan kiri & kanan secara jelas pada layer utama (tidak bertumpuk di 1 sisi)
	return

# =========================================================================
#  VISUAL DEPAN TUBUH (senjata berantai, serangan, aktivasi, kelelahan)
# =========================================================================
func _draw() -> void:
	var f = _f()
	if f == null or player.health.dead:
		return
	var ms := Time.get_ticks_msec() / 1000.0
	var s := float(player.facing if player.facing != 0 else 1)
	var h := _h()
	var chest := Vector2(0.0, -h * 0.55)
	var cfg: Dictionary = GameConfig.FURY

	# Jangkar genggaman DI MASING-MASING TANGAN/SAYAP (kiri & kanan tubuh!):
	# - Ayam: sayap belakang di (-11 * s, -12.5), sayap depan di (+9.5 * s, -12.5)
	var is_chick := (Settings.is_chicken_based())
	var running: bool = absf(player.velocity.x) > 20.0 and player.is_on_floor() and not player.dashing
	var bob := sin(ms * 4.5) * 0.7 if (not running and player.is_on_floor() and not player.dashing) else 0.0
	var run_swing := sin(ms * 14.0) * 2.0 if running else 0.0
	var grip_y := (-7.0 if player.crouching else -12.5) if is_chick else (-h + (16.0 if player.crouching else 21.0))
	grip_y += roundf(bob)
	var hand_front := Vector2(s * (9.5 if is_chick else 6.5) + run_swing * s, grip_y)
	var hand_back := Vector2(-s * (11.0 if is_chick else 6.5) - run_swing * s, grip_y + 0.5)

	if f.is_activating():
		_draw_activation(f, chest, hand_front, hand_back, s, h, cfg)
	elif f.is_active():
		var heat_flick := 0.35 if (_is_low_time(f) and int(Time.get_ticks_msec() / 85) % 2 == 0) else 1.0
		if f.spin_t >= 0.0:
			_draw_spin(f, chest, s, h, cfg)
		elif f.dash_slash_t >= 0.0:
			_draw_dash_slash(f, chest, hand_front, hand_back, s, h, cfg)
		elif f.slamming:
			_draw_slam_dive(chest, hand_front, hand_back, s, h, ms)
		elif f.slash_t >= 0.0:
			_draw_chain_slash(f, chest, s, h, cfg, ms)
		elif f.chain_t >= 0.0:
			_draw_chain_pull(f, s, h, cfg)
		else:
			var chain_cd_r := float(f.chain_cd_ratio()) if f.has_method("chain_cd_ratio") else 0.0
			_draw_idle_blades(hand_front, hand_back, s, ms, heat_flick, running, chain_cd_r)

		# Dampak hantam tanah tetap tergambar sampai slam_t habis (meski sudah bisa bergerak)
		if f.slam_t >= 0.0:
			_draw_slam_impact(f, cfg)
		# Kilatan siap saat cooldown Tarik Rantai selesai (murni visual, tidak mengganggu aksi lain!)
		if _chain_ready_flash > 0.01:
			var fk := _chain_ready_flash / 0.30
			var arm := 4.0 + 5.0 * fk
			draw_line(hand_front - Vector2(arm, 0), hand_front + Vector2(arm, 0), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, fk), 1.5)
			draw_line(hand_front - Vector2(0, arm), hand_front + Vector2(0, arm), Color(COL_WHITE_HOT.r, COL_WHITE_HOT.g, COL_WHITE_HOT.b, fk), 1.5)
			draw_circle(hand_front, 5.5 * (1.0 - fk * 0.4), Color(COL_ORANGE.r, COL_ORANGE.g, COL_ORANGE.b, 0.45 * fk))
		# Lidah api depan & percikan membara menjilat tepi tubuh & kaki agar ayam benar-benar terasa terbakar!
		_draw_foreground_flames(ms, h, heat_flick)

	if _recover_t >= 0.0 and not f.is_on():
		_draw_fury_recover_fx(ms, s, h, _recover_t, _recover_dur)
	elif f.is_exhausted():
		_draw_exhausted(ms, s, h, f.state_t)

	if f.shout_t >= 0.0:
		_draw_shout_bubble(f.shout_t, h)

# ---------- 1. Animasi aktivasi (0.6 dtk) ----------
func _draw_activation(f, chest: Vector2, hand_front: Vector2, hand_back: Vector2, s: float, h: float, cfg: Dictionary) -> void:
	var k := clampf(f.state_t / maxf(float(cfg.activate_time), 0.1), 0.0, 1.0)
	if k < 0.45:
		var pk := k / 0.45
		for i in 10:
			var a := float(i) * TAU / 10.0 + pk * 2.2
			var rad := lerpf(46.0, 6.0, pk)
			var p := chest + Vector2(cos(a) * rad, sin(a) * rad * 0.72)
			draw_rect(Rect2(roundf(p.x - 1.5), roundf(p.y - 1.5), 3.0, 3.0), COL_GOLD if i % 2 == 0 else COL_CRIMSON)
		draw_arc(chest, lerpf(36.0, 10.0, pk), 0.0, TAU, 24, Color(COL_CRIMSON, 0.75 * pk), 2.0)
	else:
		var rk := clampf((k - 0.45) / 0.55, 0.0, 1.0)
		var ease_r := 1.0 - pow(1.0 - rk, 3.0)
		draw_arc(chest, 10.0 + 54.0 * ease_r, 0.0, TAU, 32, Color(COL_CRIMSON, (1.0 - rk) * 0.92), 3.5)
		draw_arc(chest, 6.0 + 38.0 * ease_r, 0.0, TAU, 24, Color(COL_GOLD, (1.0 - rk) * 0.85), 2.0)
		for i in 8:
			var a := float(i) * TAU / 8.0 + 0.25
			var r0 := 10.0 + 18.0 * ease_r
			var r1 := 24.0 + 36.0 * ease_r
			draw_line(chest + Vector2.RIGHT.rotated(a) * r0, chest + Vector2.RIGHT.rotated(a) * r1,
				Color(COL_ORANGE, (1.0 - rk) * 0.8), 2.0)
		# Kedua pedang terbang masuk ke MASING-MASING TANGAN (kiri & kanan), sama-sama menghadap arah pemain!
		var fly_k := clampf(rk / 0.72, 0.0, 1.0)
		var f_pos := Vector2(s * 44.0, -h - 8.0).lerp(hand_front, ease_r)
		var b_pos := Vector2(-s * 44.0, -h - 8.0).lerp(hand_back, ease_r)
		if fly_k < 0.92:
			_draw_chain(hand_front, f_pos)
			_draw_chain(hand_back, b_pos)
		var f_ang := -0.18 if s > 0.0 else PI + 0.18
		var b_ang := 0.12 if s > 0.0 else PI - 0.12
		_draw_held_blade(b_pos, lerpf(PI * 0.65 * s, b_ang, fly_k), s, 1.2, fly_k >= 0.75)
		_draw_held_blade(f_pos, lerpf(-PI * 0.65 * s, f_ang, fly_k), s, 1.2, fly_k >= 0.75)
		if rk > 0.55 and rk < 0.92:
			var sp := 1.0 - absf(rk - 0.72) / 0.20
			for hp in [hand_front, hand_back]:
				for j in 4:
					var sa := float(j) * PI * 0.5 + 0.4
					draw_line(hp, hp + Vector2.RIGHT.rotated(sa) * (6.0 * sp), Color(COL_WHITE_HOT, sp), 1.5)

# ---------- 2. Pose idle/berlari: 1 PEDANG DI TANGAN KIRI + 1 PEDANG DI TANGAN KANAN, KEDUANYA SEARAH! ----------
func _draw_idle_blades(hand_front: Vector2, hand_back: Vector2, s: float, ms: float, heat: float, running: bool, chain_cd_ratio := 0.0) -> void:
	var breath := sin(ms * 4.5) * 0.04
	var stride := sin(ms * 14.0) * 0.14 if running else 0.0
	# Tangan belakang memegang pedang #1 menghadap SEARAH (s), tangan depan memegang pedang #2 menghadap SEARAH (s)!
	var b_ang := (0.14 + breath - stride) if s > 0.0 else (PI - 0.14 - breath + stride)
	var f_ang := (-0.18 - breath + stride) if s > 0.0 else (PI + 0.18 + breath - stride)
	_draw_held_blade(hand_back, b_ang, s, heat, true)
	# Selama cooldown Tarik Rantai (non-blocking): rantai terlihat menggulung kembali ke pergelangan & mendingin!
	if chain_cd_ratio > 0.01:
		var slack := chain_cd_ratio * 11.0
		var sway := sin(ms * 12.0) * (1.5 + chain_cd_ratio * 2.0)
		var loop_pt := hand_front + Vector2(-s * (3.0 + slack * 0.35) + sway * 0.4, 5.0 + slack)
		_draw_chain(hand_front, loop_pt)
		# Asap pendinginan & percikan kecil di pergelangan rantai
		var smoke_ph := fmod(ms * 3.4, 1.0)
		var sp := hand_front + Vector2(sin(ms * 9.0) * 2.0, -3.0 - smoke_ph * 9.0)
		draw_rect(Rect2(roundf(sp.x - 1.0), roundf(sp.y - 1.0), 2.0, 2.0), Color(0.75, 0.78, 0.85, (1.0 - smoke_ph) * 0.65))
		_draw_held_blade(hand_front, f_ang + s * 0.08 * sin(ms * 10.0) * chain_cd_ratio, s, heat * (1.0 - 0.45 * chain_cd_ratio), true)
	else:
		_draw_held_blade(hand_front, f_ang, s, heat, true)

func _slash_draw_s(f, fallback_s: float) -> float:
	var pose := String(f.slash_pose)
	if pose in ["left", "up_left", "down_left"]:
		return -1.0
	if pose in ["right", "up_right", "down_right"]:
		return 1.0
	return fallback_s

## Menggambar sayap/lengan dinamis dari bahu mengarah langsung ke sudut rantai, mengembalikan koordinat UJUNG TANGAN!
func _draw_aimed_wing(shoulder: Vector2, aim_ang: float, reach_len: float, is_back: bool) -> Vector2:
	var dir := Vector2.RIGHT.rotated(aim_ang)
	var tip := shoulder + dir * reach_len
	var is_chick := (Settings.is_chicken_based())
	var out_c := Color("0c0a10")
	var fill_c := (Color("dad2c6") if is_back else Color("f6f1e8")) if is_chick else (Color("243042") if is_back else Color("4a5f7d"))
	var w_out := 6.0 if is_chick else 5.2
	var w_in := 3.8 if is_chick else 3.2
	draw_line(shoulder, tip, out_c, w_out)
	draw_circle(tip, w_out * 0.48, out_c)
	draw_line(shoulder, tip, fill_c, w_in)
	draw_circle(tip, w_in * 0.48, fill_c)
	# Gelang kulit coklat + borgol rantai perak di pergelangan sayap!
	var bracer := shoulder.lerp(tip, 0.56)
	draw_circle(bracer, 2.6, out_c)
	draw_circle(bracer, 1.7, Color("764226"))
	var cuff := shoulder.lerp(tip, 0.80)
	draw_circle(cuff, 2.5, out_c)
	draw_circle(cuff, 1.5, Color("b0b8c6"))
	return tip

# ---------- 3. Tebas rantai 360° sudut bebas (EXACT hitbox 120°/130px; combo 3: 140°/150px) ----------
func _draw_chain_slash(f, chest: Vector2, s: float, h: float, cfg: Dictionary, ms: float) -> void:
	var heavy: bool = f.slash_heavy
	var life := float(cfg.combo_time if heavy else cfg.slash_time)
	var t := clampf(f.slash_t / maxf(life, 0.05), 0.0, 1.0)
	var reach := float(cfg.combo_reach if heavy else cfg.slash_reach)   # EXACT 130.0 atau 150.0
	var arc := deg_to_rad(float(cfg.combo_arc if heavy else cfg.slash_arc))   # EXACT ±60° atau ±70°
	var mid_ang: float = float(f.slash_angle)
	var a_min := mid_ang - arc
	var a_max := mid_ang + arc
	var ds := _slash_draw_s(f, s)

	# Rantai melesat penuh SANGAT CEPAT (0..12%), tetap penuh sepanjang sapuan (12..84%) agar pedang
	# SELALU menempel di ujung depan pita api pada jarak persis reach, lalu menarik balik (84..100%)!
	var ext := clampf(t / 0.12, 0.0, 1.0) * (1.0 - clampf((t - 0.84) / 0.16, 0.0, 1.0))
	var sweep := _ease_out_cubic(clampf((t - 0.06) / 0.76, 0.0, 1.0))
	var fade := 1.0 - clampf((t - 0.65) / 0.35, 0.0, 1.0)
	var side_sign := float(f.slash_side)
	var whip_bend := sin(sweep * PI) * 10.0 * ext

	# 1) Lapisan dasar kipas hitbox penuh (terbaca jelas jangkauan 120°/130px atau 140°/150px)
	var base_col := Color(0.95, 0.16, 0.10, (0.13 if heavy else 0.08) * fade)
	_draw_fan(chest, reach, a_min, a_max, base_col)

	# 2) Sapuan pita api berlapis — ujung depannya SELALU tepat mengikuti pedang (cur_a & active_r)!
	var start_a := mid_ang - arc * side_sign
	var cur_a := start_a + 2.0 * arc * sweep * side_sign
	var sw0 := minf(start_a, cur_a)
	var sw1 := maxf(start_a, cur_a)
	var fire_r := reach * maxf(ext, 0.25)

	if not heavy:
		_draw_fire_sweep_band(chest, fire_r, sw0, sw1, cur_a, side_sign, fade, false, ms)
	else:
		var start_b := mid_ang + arc * side_sign
		var cur_b := start_b - 2.0 * arc * sweep * side_sign
		_draw_fire_sweep_band(chest, fire_r, sw0, sw1, cur_a, side_sign, fade, true, ms)
		_draw_fire_sweep_band(chest, fire_r, minf(start_b, cur_b), maxf(start_b, cur_b), cur_b, -side_sign, fade, true, ms + 0.3)
		if sweep > 0.35 and sweep < 0.88:
			var xk := 1.0 - absf(sweep - 0.56) / 0.32
			var xc := chest + Vector2.RIGHT.rotated(mid_ang) * (reach * 0.62)
			draw_circle(xc, 16.0 * xk, Color(COL_GOLD, 0.55 * xk))
			for j in 4:
				var xa := mid_ang + (float(j) * PI * 0.5) + 0.35
				var len_x := minf(28.0 * xk, reach * 0.35)
				draw_line(xc - Vector2.RIGHT.rotated(xa) * len_x, xc + Vector2.RIGHT.rotated(xa) * len_x,
					Color(COL_WHITE_HOT, 0.9 * xk), 2.5)

	# 3) Busur tepi luar PERSIS pada r = reach
	var outer_r := reach - 1.5
	var rim_col := Color(COL_GOLD if heavy else COL_ORANGE, 0.88 * fade)
	draw_arc(chest, outer_r, a_min, a_max, 28, Color(COL_CRIMSON, 0.42 * fade), 2.5 if heavy else 1.5)
	if sw1 - sw0 > 0.02 and ext > 0.6:
		draw_arc(chest, outer_r, sw0, sw1, 24, rim_col, 3.0 if heavy else 2.0)
	if heavy and ext > 0.6:
		var b_start := mid_ang + arc * side_sign
		var b_cur := b_start - 2.0 * arc * sweep * side_sign
		if absf(b_cur - b_start) > 0.02:
			draw_arc(chest, outer_r - 2.0, minf(b_start, b_cur), maxf(b_start, b_cur), 24, Color(COL_WHITE_HOT, 0.85 * fade), 2.0)

	for edge_a in [a_min, a_max]:
		draw_line(chest + Vector2.RIGHT.rotated(edge_a) * 18.0, chest + Vector2.RIGHT.rotated(edge_a) * reach,
			Color(COL_ORANGE, 0.30 * fade), 1.0)

	# 4) Sayap dinamis mengarah langsung ke rantai -> rantai keluar PERSIS dari ujung tangan ayam -> pedang di tepi api!
	var sh_y := -13.5 if Settings.is_chicken_based() else -h * 0.52
	var sh_front := Vector2(ds * 6.0, sh_y)
	var sh_back := Vector2(-ds * 6.0, sh_y)
	var handle_r := maxf(reach - 25.0, 18.0) * ext
	var tip1 := chest + Vector2.RIGHT.rotated(cur_a) * handle_r
	var use_front: bool = (f.slash_side > 0 or heavy)
	var sh1 := sh_front if use_front else sh_back
	var wing_tip1 := _draw_aimed_wing(sh1, (tip1 - sh1).angle(), 8.0, not use_front)
	var blade_ang1 := (tip1 - wing_tip1).angle() + side_sign * 0.14 * ext
	_draw_chain_curved(wing_tip1, tip1, -side_sign * whip_bend)
	_draw_blade(tip1, blade_ang1, side_sign, 1.35 if heavy else 1.15)

	if heavy:
		var cur_b2 := (mid_ang + arc * side_sign) - 2.0 * arc * sweep * side_sign
		var tip2 := chest + Vector2.RIGHT.rotated(cur_b2) * handle_r
		var wing_tip2 := _draw_aimed_wing(sh_back, (tip2 - sh_back).angle(), 8.0, true)
		var blade_ang2 := (tip2 - wing_tip2).angle() - side_sign * 0.14 * ext
		_draw_chain_curved(wing_tip2, tip2, side_sign * whip_bend)
		_draw_blade(tip2, blade_ang2, -side_sign, 1.35)
	else:
		# Sayap satunya memegang pedang ke-2 dengan posisi searah ds!
		var sh_rest := sh_back if use_front else sh_front
		var rest_dir := (0.14 if ds > 0.0 else PI - 0.14) if use_front else (-0.18 if ds > 0.0 else PI + 0.18)
		var rest_grip := _draw_aimed_wing(sh_rest, (PI - 0.35 if ds > 0.0 else 0.35) if use_front else (0.15 if ds > 0.0 else PI - 0.15), 5.5, use_front)
		_draw_held_blade(rest_grip, rest_dir, ds, 0.95, true)

func _draw_fire_sweep_band(c: Vector2, reach: float, a0: float, a1: float, lead_a: float,
		dir_sign: float, fade: float, heavy: bool, ms: float) -> void:
	if a1 - a0 < 0.02 or fade <= 0.01:
		return
	# Pita merah tua + merah api mengisi kipas yang sudah tersapu (r_in..reach)
	_draw_ring_sector(c, reach * 0.22, reach - 1.0, a0, a1, Color(COL_CRIMSON, (0.36 if heavy else 0.26) * fade))
	# Pita oranye membara dekat tepi luar
	var trail_span := minf(a1 - a0, deg_to_rad(72.0 if heavy else 56.0))
	var t_a0 := minf(lead_a, lead_a - trail_span * dir_sign)
	var t_a1 := maxf(lead_a, lead_a - trail_span * dir_sign)
	_draw_ring_sector(c, reach - (38.0 if heavy else 28.0), reach - 1.0, t_a0, t_a1, Color(COL_ORANGE, (0.58 if heavy else 0.46) * fade))
	# Pita kuning-putih panas tepat di belakang bilah pedang
	var hot_span := minf(a1 - a0, deg_to_rad(32.0 if heavy else 24.0))
	var h_a0 := minf(lead_a, lead_a - hot_span * dir_sign)
	var h_a1 := maxf(lead_a, lead_a - hot_span * dir_sign)
	_draw_ring_sector(c, reach - (16.0 if heavy else 12.0), reach - 1.0, h_a0, h_a1, Color(COL_GOLD, (0.82 if heavy else 0.72) * fade))
	# Percikan api piksel di sepanjang sapuan (selalu di dalam r <= reach - 3)
	var n_sparks := 12 if heavy else 8
	for i in n_sparks:
		var frac := float(i + 1) / float(n_sparks + 1)
		var sa := lerpf(a0, a1, frac)
		var sr := clampf(reach - 6.0 - float((i * 19) % 34), 22.0, reach - 3.0)
		var sp := c + Vector2.RIGHT.rotated(sa) * sr
		var sz := 3.0 if (heavy and i % 2 == 0) else 2.0
		var scol := COL_WHITE_HOT if i % 3 == 0 else (COL_GOLD if i % 2 == 0 else COL_ORANGE)
		scol.a = fade * (0.65 + 0.35 * sin(ms * 22.0 + float(i)))
		draw_rect(Rect2(roundf(sp.x - sz * 0.5), roundf(sp.y - sz * 0.5), sz, sz), scol)

# ---------- 4. Hantam tanah (menukik + dampak 80px kiri-kanan x 40px tinggi) ----------
func _draw_slam_dive(_chest: Vector2, hand_front: Vector2, hand_back: Vector2, s: float, h: float, ms: float) -> void:
	# Kerucut api menghunjam ke bawah
	var cone := PackedVector2Array([
		Vector2(-15.0, -h * 0.65), Vector2(15.0, -h * 0.65),
		Vector2(6.0, 12.0), Vector2(-6.0, 12.0),
	])
	draw_colored_polygon(cone, Color(COL_ORANGE, 0.28))
	# Garis kecepatan vertikal tajam
	for i in 6:
		var x := -14.0 + float(i) * 5.6
		var y0 := -h - 6.0 - fmod(ms * 120.0 + float(i) * 11.0, 16.0)
		var ln := 14.0 + float(i % 2) * 8.0
		draw_line(Vector2(x, y0), Vector2(x, y0 - ln), Color(COL_GOLD if i % 2 == 0 else COL_ORANGE, 0.78), 1.5)
	# Dua pedang dipegang erat menghunjam ke bawah
	_draw_held_blade(hand_back + Vector2(0.0, 4.0), PI * 0.5 + 0.14 * s, s, 1.35, true)
	_draw_held_blade(hand_front + Vector2(0.0, 4.0), PI * 0.5 - 0.14 * s, s, 1.35, true)

func _draw_slam_impact(f, cfg: Dictionary) -> void:
	var t := clampf(f.slam_t / maxf(float(cfg.slam_time), 0.05), 0.0, 1.0)
	var max_r := float(cfg.slam_radius)   # EXACT 80.0 px ke kiri & kanan
	var max_h := float(cfg.slam_height)   # EXACT 40.0 px tinggi
	var cur_r := max_r * _ease_out_cubic(minf(t * 1.45, 1.0))
	var fade := 1.0 - clampf((t - 0.35) / 0.65, 0.0, 1.0)
	var o: Vector2 = player.to_local(f.slam_point)

	# 1) Retakan lava di lantai selebar ±80px
	draw_rect(Rect2(o.x - cur_r, o.y - 3.0, cur_r * 2.0, 4.0), Color(0.12, 0.04, 0.04, 0.85 * fade))
	draw_line(o + Vector2(-cur_r, -1.5), o + Vector2(cur_r, -1.5), Color(COL_GOLD, 0.95 * fade), 2.0)
	# Garis retak zig-zag piksel
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		for i in 4:
			var rx: float = o.x + side * cur_r * (0.22 + float(i) * 0.22)
			draw_line(Vector2(rx, o.y - 1.0), Vector2(rx + side * 4.0, o.y + 3.0), Color(COL_ORANGE, 0.75 * fade), 1.5)

	# 2) Gelombang api & debu organik meruncing menyapu ke kiri dan kanan tepat hingga ±80px (tinggi <= 40px)
	var wave_h := max_h * (0.40 + 0.60 * sin(minf(t * 1.55, 1.0) * PI)) * (1.0 - t * 0.30)
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		var wx: float = o.x + side * cur_r
		var p_h := clampf(wave_h, 5.0, max_h)
		# Lidah gelombang api meruncing melengkung ke luar (bukan kotak kaku!)
		var outer_flame := PackedVector2Array([
			Vector2(wx - side * 18.0, o.y),
			Vector2(wx - side * 6.0, o.y - p_h * 0.72),
			Vector2(wx + side * 2.0, o.y - p_h),
			Vector2(wx + side * 6.0, o.y - p_h * 0.45),
			Vector2(wx + side * 3.0, o.y),
		])
		draw_colored_polygon(outer_flame, Color(COL_CRIMSON, 0.72 * fade))
		var mid_flame := PackedVector2Array([
			Vector2(wx - side * 12.0, o.y),
			Vector2(wx - side * 3.0, o.y - p_h * 0.62),
			Vector2(wx + side * 1.0, o.y - p_h * 0.80),
			Vector2(wx + side * 3.0, o.y),
		])
		draw_colored_polygon(mid_flame, Color(COL_ORANGE, 0.88 * fade))
		var core_flame := PackedVector2Array([
			Vector2(wx - side * 6.0, o.y),
			Vector2(wx - side * 1.0, o.y - p_h * 0.48),
			Vector2(wx + side * 2.0, o.y),
		])
		draw_colored_polygon(core_flame, Color(COL_GOLD, 0.94 * fade))
		# Gelombang api sekunder & gumpalan debu di tengah lintasan
		var mx: float = o.x + side * cur_r * 0.52
		var mh := p_h * 0.56
		var sub_flame := PackedVector2Array([
			Vector2(mx - side * 10.0, o.y),
			Vector2(mx, o.y - mh),
			Vector2(mx + side * 7.0, o.y),
		])
		draw_colored_polygon(sub_flame, Color(COL_ORANGE, 0.58 * fade))
		draw_circle(Vector2(mx - side * 4.0, o.y - 4.0), 6.0 * (1.0 - t * 0.3), Color(0.68, 0.56, 0.48, 0.36 * fade))
		# Bongkahan batu & bara melesat naik lalu jatuh di dalam ±80px
		for j in 3:
			var frac := 0.25 + float(j) * 0.28
			var dx: float = side * max_r * frac * clampf(t * 1.3, 0.0, 1.0)
			var dy := -(26.0 + float(j) * 7.0) * sin(t * PI)
			var rp := o + Vector2(dx, dy - 3.0)
			var rsz := 4.0 if j == 1 else 3.0
			draw_rect(Rect2(roundf(rp.x - rsz * 0.5), roundf(rp.y - rsz * 0.5), rsz, rsz), Color(0.18, 0.14, 0.16, fade))
			draw_rect(Rect2(roundf(rp.x - 1.0), roundf(rp.y - 1.0), 2.0, 2.0), Color(COL_GOLD if j == 0 else COL_ORANGE, fade))

# ---------- 5. Dash tebas ----------
func _draw_dash_slash(f, chest: Vector2, hand_front: Vector2, hand_back: Vector2, s: float, h: float, cfg: Dictionary) -> void:
	var t := clampf(f.dash_slash_t / maxf(float(cfg.dash_slash_duration), 0.05), 0.0, 1.0)
	var fade := 1.0 - t * 0.55
	# Garis tebasan kecepatan merah membara di belakang
	for i in 5:
		var y := -h * (0.18 + float(i) * 0.17)
		var x0 := -s * (6.0 + float((i * 7) % 14))
		var ln := 18.0 + float(i % 2) * 12.0
		draw_line(Vector2(x0, y), Vector2(x0 - s * ln, y), Color(COL_ORANGE if i % 2 == 0 else COL_CRIMSON, 0.78 * fade), 2.0)
	# Gelombang tebasan X di depan dada
	var nose := chest + Vector2(s * 14.0, 0.0)
	var chev := PackedVector2Array([
		nose + Vector2(s * 16.0, 0.0),
		nose + Vector2(-s * 4.0, -18.0),
		nose + Vector2(s * 3.0, 0.0),
		nose + Vector2(-s * 4.0, 18.0),
	])
	draw_colored_polygon(chev, Color(COL_ORANGE, 0.52 * fade))
	draw_line(nose + Vector2(-s * 4.0, -18.0), nose + Vector2(s * 16.0, 0.0), Color(COL_GOLD, 0.92 * fade), 2.0)
	draw_line(nose + Vector2(-s * 4.0, 18.0), nose + Vector2(s * 16.0, 0.0), Color(COL_GOLD, 0.92 * fade), 2.0)
	# Dua pedang dipegang erat bersilang agresif di depan
	var p1 := chest + Vector2(s * 8.0, -3.0)
	var p2 := chest + Vector2(s * 8.0, 3.0)
	_draw_held_blade(p1, (0.38 if s > 0.0 else PI - 0.38), s, 1.3, true)
	_draw_held_blade(p2, (-0.38 if s > 0.0 else PI + 0.38), -s, 1.3, true)

# ---------- 6. Putaran 360° (EXACT radius 105px) ----------
func _draw_spin(f, chest: Vector2, s: float, h: float, cfg: Dictionary) -> void:
	var t := clampf(f.spin_t / maxf(float(cfg.spin_time), 0.05), 0.0, 1.0)
	var ext := sin(PI * clampf(t, 0.0, 1.0))
	var max_r := float(cfg.spin_radius)   # EXACT 105.0 px
	var r := max_r * (0.38 + 0.62 * ext)
	var fade := 1.0 - clampf((t - 0.72) / 0.28, 0.0, 1.0)

	var rx := r
	var ry := r * 0.56
	_draw_ellipse_ring(chest, rx, ry, Color(COL_CRIMSON, 0.42 * fade), 6.0)
	_draw_ellipse_ring(chest, rx - 3.0, ry - 2.0, Color(COL_ORANGE, 0.65 * fade), 3.0)
	draw_arc(chest, max_r, 0.0, TAU, 36, Color(COL_CRIMSON, 0.22 * fade * ext), 1.5)

	var sh_y := -13.5 if Settings.is_chicken_based() else -h * 0.52
	for i in 2:
		var a := t * TAU * 2.2 + float(i) * PI
		var handle_r := maxf(r - 24.0, 14.0)
		var tip := chest + Vector2(cos(a) * handle_r, sin(a) * handle_r * 0.56)
		var prev_p := chest + Vector2(cos(a) * rx, sin(a) * ry)
		for step in range(1, 10):
			var pa := a - float(step) * 0.16
			var cur_p := chest + Vector2(cos(pa) * rx, sin(pa) * ry)
			var tf := (1.0 - float(step) / 10.0) * fade
			draw_line(prev_p, cur_p, Color(COL_GOLD if step < 4 else COL_ORANGE, 0.85 * tf), 4.0 * tf + 1.0)
			prev_p = cur_p
		var sh := Vector2((6.0 if i == 0 else -6.0) * s, sh_y)
		var chain_ang := (tip - sh).angle()
		var wt := _draw_aimed_wing(sh, chain_ang, 7.5, i == 1)
		_draw_chain(wt, tip)
		# Pedang sejajar lurus searah garis rantai ke luar (tidak bengkok/menjorok ke dalam!)
		_draw_blade(tip, (tip - wt).angle(), 1.0, 1.35)

	for j in 6:
		var da := t * TAU * 2.5 + float(j) * TAU / 6.0
		var dp := Vector2(cos(da) * rx * 0.72, -3.0 + sin(da) * 4.0)
		draw_rect(Rect2(roundf(dp.x - 2.0), roundf(dp.y - 1.5), 4.0, 3.0), Color(0.85, 0.55, 0.35, 0.55 * fade))

# ---------- 7. Tarik rantai (sudut bebas hingga 230px) ----------
func _draw_chain_pull(f, s: float, h: float, cfg: Dictionary) -> void:
	var t := clampf(f.chain_t / maxf(float(cfg.chain_time), 0.05), 0.0, 1.0)
	var ext: float
	if t < 0.32:
		ext = _ease_out_cubic(t / 0.32)
	elif t < 0.52:
		ext = 1.0
	else:
		ext = 1.0 - _ease_out_cubic((t - 0.52) / 0.48)
	var target: Vector2 = player.to_local(f.chain_point)
	var sh_y := -13.5 if Settings.is_chicken_based() else -h * 0.52
	var sh_front := Vector2(s * 6.0, sh_y)
	var sh_back := Vector2(-s * 6.0, sh_y)
	var ang := (target - sh_front).angle()
	var origin := _draw_aimed_wing(sh_front, ang, 8.0, false)
	var tip := origin.lerp(target, ext)

	draw_line(origin, tip, Color(COL_ORANGE, 0.35 * (1.0 - t * 0.5)), 2.0)
	_draw_chain(origin, tip)
	_draw_blade(tip, ang, s, 1.25)

	if t >= 0.25 and t <= 0.65:
		var bk := 1.0 - absf(t - 0.42) / 0.23
		draw_circle(tip, 7.0 * bk, Color(COL_GOLD, 0.7 * bk))
		for j in 6:
			var sa := float(j) * TAU / 6.0 + t * 5.0
			draw_line(tip, tip + Vector2.RIGHT.rotated(sa) * (12.0 * bk), Color(COL_WHITE_HOT, bk), 1.5)

	# Sayap satunya memegang pedang ke-2 searah menghadap pemain!
	var rest_grip := _draw_aimed_wing(sh_back, PI - 0.35 if s > 0.0 else 0.35, 5.5, true)
	_draw_held_blade(rest_grip, 0.14 if s > 0.0 else PI - 0.14, s, 0.95, true)

# ---------- 8. Efek transisi Mode Murka -> Normal (abu pudar -> bintang pusing -> geleng -> kilau bangkit) ----------
func _draw_fury_recover_fx(ms: float, s: float, h: float, t: float, dur: float) -> void:
	var k := clampf(t / maxf(dur, 0.1), 0.0, 1.0)
	var head_top := Vector2(0.0, -h - 4.0)

	# Fase 1 (0.00..0.24): aura & abu bara merah pudar menyebar dari tubuh
	if k < 0.24:
		var dk := k / 0.24
		var a := (1.0 - dk)
		draw_arc(Vector2(0.0, -h * 0.5), 10.0 + 26.0 * dk, 0.0, TAU, 24, Color(COL_CRIMSON.r, COL_CRIMSON.g, COL_CRIMSON.b, 0.72 * a), 2.0)
		for i in 8:
			var ang := float(i) * TAU / 8.0 + 0.35
			var dist := 8.0 + dk * 22.0
			var ep := Vector2(cos(ang) * dist, -h * 0.55 + sin(ang) * dist * 0.65 - dk * 14.0)
			draw_rect(Rect2(roundf(ep.x - 1.0), roundf(ep.y - 1.0), 2.0, 2.0), Color(COL_ORANGE.r, COL_ORANGE.g, COL_ORANGE.b, 0.85 * a))

	# Fase 2 (0.14..0.64): bintang pusing berputar di atas kepala + uap napas + tetes keringat
	if k >= 0.14 and k < 0.64:
		var fade := clampf((k - 0.14) / 0.08, 0.0, 1.0) * clampf((0.64 - k) / 0.10, 0.0, 1.0)
		var spread := 11.5 + (6.0 * clampf((k - 0.54) / 0.10, 0.0, 1.0))
		for i in 3:
			var ang := t * 7.2 + float(i) * TAU / 3.0
			var sp := head_top + Vector2(cos(ang) * spread, sin(ang) * 3.4)
			var col := COL_GOLD if i % 2 == 0 else Color("8ce8ff")
			draw_rect(Rect2(roundf(sp.x - 2.0), roundf(sp.y - 2.0), 4.0, 4.0), Color(0.05, 0.04, 0.08, 0.9 * fade))
			draw_rect(Rect2(roundf(sp.x - 1.0), roundf(sp.y - 1.0), 2.0, 2.0), Color(col.r, col.g, col.b, fade))
			# Titik kilau silang mungil pada bintang
			draw_rect(Rect2(roundf(sp.x), roundf(sp.y - 2.0), 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.85 * fade))
		# Uap napas & tetes keringat saat pegang kepala
		for i in 3:
			var ph := fmod(ms * 1.6 + float(i) * 0.33, 1.0)
			var vp := Vector2(s * (8.0 + ph * 11.0), -h + 15.0 - ph * 8.0)
			draw_rect(Rect2(roundf(vp.x - 1.0), roundf(vp.y - 1.0), 2.0, 2.0), Color(0.92, 0.94, 0.98, 0.58 * (1.0 - ph) * fade))
		var drop := fmod(t * 1.8, 1.0)
		var dx := -s * 8.0
		var dy := -h + 12.0 + drop * 10.0
		var da := (1.0 - drop) * 0.92 * fade
		draw_rect(Rect2(roundf(dx - 1.0), roundf(dy - 1.0), 4.0, 5.0), Color(0.05, 0.06, 0.12, da * 0.8))
		draw_rect(Rect2(roundf(dx), roundf(dy), 2.0, 3.0), Color(0.55, 0.88, 1.0, da))

	# Fase 3 (0.56..0.84): percikan keringat & bulu terlempar ke kiri-kanan saat menggelengkan kepala!
	if k >= 0.56 and k < 0.84:
		var sk := (k - 0.56) / 0.28
		var sa := sin(sk * PI)
		for i in 4:
			var side := -1.0 if i % 2 == 0 else 1.0
			var ph := fmod(sk * 2.2 + float(i) * 0.25, 1.0)
			var fp := Vector2(side * (9.0 + ph * 16.0), -25.0 - sin(ph * PI) * 7.0 + float(i / 2) * 3.0)
			var fc := Color(0.60, 0.90, 1.0, (1.0 - ph) * sa) if i < 2 else Color(0.98, 0.96, 0.92, (1.0 - ph) * sa)
			draw_rect(Rect2(roundf(fp.x - 1.0), roundf(fp.y - 1.0), 3.0, 2.0), fc)

	# Fase 4 (0.82..1.00): kilau segar (+ sparkle) di dekat kepala saat bangkit tegap kembali!
	if k >= 0.82:
		var rk := (k - 0.82) / 0.18
		var ga := sin(rk * PI)
		var gp := Vector2(s * 11.0, -h + 5.0)
		var arm := 2.5 + 4.5 * ga
		draw_line(gp - Vector2(arm, 0.0), gp + Vector2(arm, 0.0), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, ga), 1.5)
		draw_line(gp - Vector2(0.0, arm), gp + Vector2(0.0, arm), Color(COL_WHITE_HOT.r, COL_WHITE_HOT.g, COL_WHITE_HOT.b, ga), 1.5)
		draw_rect(Rect2(gp - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), Color(1.0, 1.0, 1.0, ga))

# ---------- 8b. Kelelahan (fallback uap napas + keringat, tanpa dialog) ----------
func _draw_exhausted(ms: float, s: float, h: float, state_t: float) -> void:
	var fade := clampf((float(GameConfig.FURY.exhaust_time) - state_t) / 0.45, 0.0, 1.0)
	# Uap napas terengah keluar dari paruh
	for i in 4:
		var ph := fmod(ms * 1.45 + float(i) * 0.25, 1.0)
		var p := Vector2(s * (9.0 + ph * 14.0), -h + 15.0 - ph * 9.0 + sin(ph * 5.0) * 1.5)
		var sz := 3.0 if ph < 0.5 else 2.0
		draw_rect(Rect2(roundf(p.x - sz * 0.5), roundf(p.y - sz * 0.5), sz, sz), Color(0.92, 0.94, 0.98, 0.62 * (1.0 - ph) * fade))
	# Tetes keringat biru jatuh di sisi pelipis
	var drop := fmod(ms * 1.25, 1.0)
	var dx := -s * 7.0
	var dy := -h + 11.0 + drop * 11.0
	var da := (1.0 - drop) * 0.9 * fade
	draw_rect(Rect2(roundf(dx - 1.0), roundf(dy - 1.0), 4.0, 5.0), Color(0.05, 0.06, 0.12, da * 0.8))
	draw_rect(Rect2(roundf(dx), roundf(dy), 2.0, 3.0), Color(0.55, 0.88, 1.0, da))
	draw_rect(Rect2(roundf(dx), roundf(dy), 1.0, 1.0), Color(1.0, 1.0, 1.0, da))

# ---------- 9. Balon teriakan aktivasi bergetar ----------
func _draw_shout_bubble(t: float, h: float) -> void:
	var text := String(GameConfig.FURY.shout)
	var shown := text.substr(0, int(t * 36.0))
	if shown.is_empty():
		return
	var fnt := _title_font if _title_font != null else _font
	var sz := 9
	var w := fnt.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var alpha := clampf((2.2 - t) / 0.35, 0.0, 1.0)
	var intense := (t >= 0.65 and t <= 1.65)
	var jitter := Vector2(randf_range(-1.4, 1.4), randf_range(-1.2, 1.2)) if intense else (
		Vector2(randf_range(-0.6, 0.6), randf_range(-0.5, 0.5)) if t < 1.8 else Vector2.ZERO
	)
	var box_pos := Vector2(roundf(-w * 0.5 - 6.0), roundf(-h - 30.0)) + jitter
	var box_sz := Vector2(roundf(w + 12.0), 16.0)
	var box := Rect2(box_pos, box_sz)

	# Bayangan + badan balon gelap + bingkai merah-emas piksel + ekor penunjuk ke paruh
	draw_rect(Rect2(box.position + Vector2(1.0, 2.0), box.size), Color(0.0, 0.0, 0.0, 0.55 * alpha))
	draw_rect(box, Color(0.07, 0.02, 0.03, 0.92 * alpha))
	draw_rect(box, Color(COL_CRIMSON, alpha), false, 1.5)
	draw_rect(box.grow(-1.0), Color(COL_GOLD, 0.45 * alpha), false, 1.0)
	# Ekor balon lancip di bawah tengah
	var tail := PackedVector2Array([
		Vector2(-3.0, box.end.y), Vector2(3.0, box.end.y), Vector2(0.0, box.end.y + 5.0)
	])
	draw_colored_polygon(tail, Color(0.07, 0.02, 0.03, 0.92 * alpha))
	draw_line(tail[0], tail[2], Color(COL_CRIMSON, alpha), 1.0)
	draw_line(tail[1], tail[2], Color(COL_CRIMSON, alpha), 1.0)

	# Teks teriakan dengan warna membara pada bagian "AYAM GORENG!"
	var text_pos := Vector2(box.position.x + 6.0, box.position.y + 12.0)
	var split_idx := text.find("AYAM GORENG")
	if split_idx > 0 and shown.length() > split_idx:
		var part1 := shown.substr(0, split_idx)
		var part2 := shown.substr(split_idx)
		var p1_w := fnt.get_string_size(part1, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		draw_string(fnt, text_pos + Vector2(1, 1), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0, 0, 0, 0.95 * alpha))
		draw_string(fnt, text_pos, part1, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(1.0, 0.92, 0.80, alpha))
		draw_string(fnt, text_pos + Vector2(p1_w, 0.0), part2, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(COL_GOLD, alpha))
	else:
		draw_string(fnt, text_pos + Vector2(1, 1), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0, 0, 0, 0.95 * alpha))
		draw_string(fnt, text_pos, shown, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(1.0, 0.92, 0.80, alpha))

# =========================================================================
#  HELPER GAMBAR PIXEL-ART (rantai, borgol, pedang, kipas, cincin)
# =========================================================================
func _draw_shackle_ring(pos: Vector2) -> void:
	draw_circle(pos, 3.0, Color("0c0a10"))
	draw_circle(pos, 2.0, Color("98a3b8"))
	draw_rect(Rect2(roundf(pos.x - 0.5), roundf(pos.y - 0.5), 1.0, 1.0), Color("fff6c8"))

func _draw_chain(a: Vector2, b: Vector2) -> void:
	_draw_chain_on(self, a, b)

func _draw_chain_on(canvas: CanvasItem, a: Vector2, b: Vector2) -> void:
	var d := b - a
	var dist := d.length()
	if dist < 2.0:
		return
	var ang := d.angle()
	var ctex := SpriteLib.get_tex(TEX_CHAIN)
	if ctex == null:
		canvas.draw_line(a, b, Color(0.1, 0.1, 0.14, 0.9), 2.5)
		canvas.draw_line(a, b, Color("8b95a8"), 1.0)
		return
	var step := 6.5
	var n := maxi(1, int(ceil(dist / step)))
	var csz := ctex.get_size()
	for i in n:
		var frac := (float(i) + 0.5) / float(n)
		var p := a.lerp(b, frac)
		var tint := Color.WHITE if i % 2 == 0 else Color(0.76, 0.78, 0.86)
		canvas.draw_set_transform(p, ang, Vector2(1.0, 1.0 if i % 2 == 0 else 0.78))
		canvas.draw_texture_rect(ctex, Rect2(-csz.x * 0.5, -csz.y * 0.5, csz.x, csz.y), false, tint)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Rantai melengkung dinamis (efek cambuk) dari ujung sayap a menuju pangkal pedang b.
func _draw_chain_curved(a: Vector2, b: Vector2, bend: float) -> void:
	var d := b - a
	var dist := d.length()
	if dist < 2.0:
		return
	var perp := Vector2(-d.y, d.x) / dist
	var ctrl := a.lerp(b, 0.5) + perp * bend
	var ctex := SpriteLib.get_tex(TEX_CHAIN)
	var step := 6.5
	var n := maxi(2, int(ceil(dist / step)))
	if ctex == null:
		var prev := a
		for i in range(1, n + 1):
			var u := float(i) / float(n)
			var p := a.lerp(ctrl, u).lerp(ctrl.lerp(b, u), u)
			draw_line(prev, p, Color("8b95a8"), 2.0)
			prev = p
		return
	var csz := ctex.get_size()
	for i in n:
		var u := (float(i) + 0.5) / float(n)
		var p0 := a.lerp(ctrl, maxf(u - 0.04, 0.0)).lerp(ctrl.lerp(b, maxf(u - 0.04, 0.0)), maxf(u - 0.04, 0.0))
		var p1 := a.lerp(ctrl, minf(u + 0.04, 1.0)).lerp(ctrl.lerp(b, minf(u + 0.04, 1.0)), minf(u + 0.04, 1.0))
		var p := a.lerp(ctrl, u).lerp(ctrl.lerp(b, u), u)
		var ang := (p1 - p0).angle()
		var tint := Color.WHITE if i % 2 == 0 else Color(0.76, 0.78, 0.86)
		draw_set_transform(p, ang, Vector2(1.0, 1.0 if i % 2 == 0 else 0.78))
		draw_texture_rect(ctex, Rect2(-csz.x * 0.5, -csz.y * 0.5, csz.x, csz.y), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Pedang yang dipegang langsung di genggaman tangan/sayap (dengan borgol rantai + ujung genggaman di atas gagang).
func _draw_held_blade(grip_pos: Vector2, ang: float, flip_sign: float, heat := 1.0, draw_grip := true) -> void:
	_draw_held_blade_on(self, grip_pos, ang, flip_sign, heat, draw_grip, false)

func _draw_held_blade_on(canvas: CanvasItem, grip_pos: Vector2, ang: float, flip_sign: float,
		heat := 1.0, draw_grip := true, is_back := false) -> void:
	var handle_origin := grip_pos - Vector2.RIGHT.rotated(ang) * 4.0
	_draw_blade_on(canvas, handle_origin, ang, flip_sign, heat, is_back)
	if draw_grip:
		var is_chick := (Settings.is_chicken_based())
		var out_c := Color("0c0a10")
		var cuff_c := Color("562e1a") if is_back else Color("764226")
		var hand_c := (Color("dad2c6") if is_back else Color("f6f1e8")) if is_chick else (Color("1e1a20") if is_back else Color("2b2429"))
		var wrist := grip_pos - Vector2.RIGHT.rotated(ang) * 2.5
		canvas.draw_rect(Rect2(roundf(wrist.x - 2.0), roundf(wrist.y - 2.0), 4.0, 4.0), out_c)
		canvas.draw_rect(Rect2(roundf(wrist.x - 1.0), roundf(wrist.y - 1.0), 2.0, 2.0), cuff_c)
		canvas.draw_circle(grip_pos, 3.0, out_c)
		canvas.draw_circle(grip_pos, 2.0, hand_c)

func _draw_blade(handle_pos: Vector2, ang: float, flip_sign: float, heat := 1.0) -> void:
	_draw_blade_on(self, handle_pos, ang, flip_sign, heat, false)

func _draw_foreground_flames(ms: float, h: float, intensity: float) -> void:
	# Jilatan api tipis organik 1px/2px menjilat tepi kaki & bahu (di depan sprite agar menyatu dengan kobaran)
	for i in 5:
		var ph := fmod(ms * (3.1 + float(i % 2) * 0.8) + float(i) * 0.41, 1.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var fx := side * (9.0 + float(i / 2) * 2.5) + sin(ms * 12.0 + float(i) * 2.5) * 2.5
		var fy := -3.0 - ph * (h * 0.75)
		var col := COL_WHITE_HOT if ph < 0.2 else (COL_GOLD if ph < 0.48 else (COL_ORANGE if ph < 0.78 else COL_CRIMSON))
		col.a = (1.0 - ph) * 0.85 * intensity
		draw_rect(Rect2(roundf(fx), roundf(fy), 2.0, 2.0 if ph < 0.5 else 1.0), col)

func _draw_blade_on(canvas: CanvasItem, handle_pos: Vector2, ang: float, flip_sign: float, heat := 1.0, is_back := false) -> void:
	var btex := SpriteLib.get_tex(TEX_BLADE)
	var fy := 1.0 if flip_sign >= 0.0 else -1.0
	if btex != null:
		var sz := btex.get_size()
		var sc := 0.88
		canvas.draw_set_transform(handle_pos, ang, Vector2(sc, sc * fy))
		var base_t := Color(0.84, 0.82, 0.86, 1.0) if is_back else Color.WHITE
		var tint := Color(base_t.r + 0.18 * maxf(heat - 1.0, 0.0), base_t.g, base_t.b, 1.0)
		# Pivot pada ujung gagang kiri (x=1, y=6.5 pada sprite 30x15) agar sejajar lurus dengan garis rantai!
		canvas.draw_texture_rect(btex, Rect2(-1.0, -6.5, sz.x, sz.y), false, tint)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Lidah api piksel menjilat tepi bilah pedang saat Mode Murka membara!
		if heat > 0.55 and not is_back:
			var ms := Time.get_ticks_msec() / 1000.0
			var dir := Vector2.RIGHT.rotated(ang)
			var nrm := dir.orthogonal() * fy
			for i in 3:
				var ph := fmod(ms * 4.5 + float(i) * 0.33, 1.0)
				var bp := handle_pos + dir * (10.0 + float(i) * 6.0) + nrm * (-2.0 - ph * 5.0) + Vector2(0.0, -ph * 4.0)
				var bsz := 2.0
				var bcol := COL_GOLD if ph < 0.45 else COL_ORANGE
				bcol.a = (1.0 - ph) * 0.9 * minf(heat, 1.0)
				canvas.draw_rect(Rect2(roundf(bp.x - 1.0), roundf(bp.y - 1.0), bsz, bsz), bcol)
	else:
		canvas.draw_line(handle_pos, handle_pos + Vector2.RIGHT.rotated(ang) * 18.0, COL_GOLD, 3.0)

func _draw_fan(c: Vector2, r: float, a0: float, a1: float, col: Color) -> void:
	if a1 - a0 < 0.01 or col.a <= 0.005:
		return
	var pts := PackedVector2Array([c])
	var n := maxi(4, int((a1 - a0) / 0.10))
	for i in n + 1:
		pts.append(c + Vector2.RIGHT.rotated(lerpf(a0, a1, float(i) / float(n))) * r)
	draw_colored_polygon(pts, col)

func _draw_ring_sector(c: Vector2, r_in: float, r_out: float, a0: float, a1: float, col: Color) -> void:
	if a1 - a0 < 0.01 or col.a <= 0.005 or r_out <= r_in:
		return
	var n := maxi(4, int((a1 - a0) / 0.10))
	var pts := PackedVector2Array()
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / float(n))
		pts.append(c + Vector2.RIGHT.rotated(a) * r_out)
	for i in range(n, -1, -1):
		var a := lerpf(a0, a1, float(i) / float(n))
		pts.append(c + Vector2.RIGHT.rotated(a) * r_in)
	draw_colored_polygon(pts, col)

func _draw_ellipse_ring(c: Vector2, rx: float, ry: float, col: Color, width: float) -> void:
	var n := 28
	var prev := c + Vector2(rx, 0.0)
	for i in range(1, n + 1):
		var a := float(i) * TAU / float(n)
		var cur := c + Vector2(cos(a) * rx, sin(a) * ry)
		draw_line(prev, cur, col, width)
		prev = cur

func _ease_out_cubic(x: float) -> float:
	var u := 1.0 - clampf(x, 0.0, 1.0)
	return 1.0 - u * u * u
