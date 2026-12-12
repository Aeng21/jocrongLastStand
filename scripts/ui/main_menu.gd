extends Control
## Layar judul bergaya parodi game aksi epik: latar kota malam dunia game, logo di kiri atas,
## setengah wajah ayam di kanan, daftar menu teks di bawah logo.
## Seluruh tombol, callback, dan dialog konfirmasi dijaga 100% identik dengan aslinya.

const UI := preload("res://scripts/ui/ui_util.gd")
const PAGES := preload("res://scripts/ui/menu_pages.gd")
## Halaman induk untuk tombol Esc / "Kembali".
const PARENT := {
	"settings_audio": "settings", "keys": "settings", "settings": "main", "difficulty": "main",
	"collection": "main", "endless": "main", "profiles": "main",
	"stats": "collection", "achievements": "collection", "wardrobe": "collection", "practice": "collection",
}
const BACKDROP := preload("res://scripts/arena/backdrop_layer.gd")
const ARENA := "res://scenes/arena/arena.tscn"
const LOGO_TEX := preload("res://assets/visuals/ui/logo.png")
const CHICKEN_TEX := preload("res://assets/visuals/ui/title_chicken.png")
const COL_MENU := Color("d9d2c3")
const COL_MENU_HI := Color("fff3d6")

var _pages := {}
var _panel_root: Control     # panel tengah untuk halaman selain "main"
var _title_root: Control     # logo + daftar menu utama
var _arrow: Label            # penanda pilihan aktif kiri (▶)
var _arrow_r: Label          # penanda pilihan aktif kanan (◀)
var _chicken: TextureRect
var _chicken_base_pos := Vector2.ZERO
var _logo: TextureRect
var _logo_base_pos := Vector2.ZERO
var _omega_glow: TextureRect
var _anim_t := 0.0
var _muts := {}              # mutator yang dicentang di halaman Game Baru
var _mut_tier := "balanced"  # "balanced" (Seimbang) | "chaos" (Seru-seruan)
var _profile_label: Label
var _profile_badge: PanelContainer
var _profile_dot: ColorRect
var _profile_badge_hover := false
var _wardrobe_preview: TextureRect
var _practice_state := {"boss": "warden", "diff": "normal"}

func _ready() -> void:
	Progress.dev_mode = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.play_music("title")
	# Alas gelap penuh agar tidak pernah muncul layar abu-abu saat transisi dari splash/arena
	var base_bg := ColorRect.new()
	base_bg.color = Color(0.014, 0.013, 0.022, 1.0)
	base_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base_bg)
	# Latar: langit & kota malam yang sama dengan arena
	for k in ["sky", "far_skyline", "mid_city", "near_city"]:
		var layer := BACKDROP.new()
		layer.kind = k
		add_child(layer)
	_add_vignette()
	_add_title_fire_behind()

	# Setengah wajah ayam di kanan, terpotong tepi layar
	var chicken := TextureRect.new()
	chicken.texture = CHICKEN_TEX
	chicken.name = "TitleChicken"
	chicken.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chicken.stretch_mode = TextureRect.STRETCH_SCALE
	chicken.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ch_size := CHICKEN_TEX.get_size() * 0.62
	chicken.size = ch_size
	chicken.position = Vector2(640.0 - ch_size.x * 0.52, -46.0)
	chicken.pivot_offset = Vector2(ch_size.x * 0.52, ch_size.y * 0.72)
	chicken.modulate = Color(0.84, 0.78, 0.84)
	chicken.material = _make_chicken_shader()
	add_child(chicken)
	_chicken = chicken
	_chicken_base_pos = chicken.position
	_add_foreground_embers()
	var right_shade := _gradient_rect(Vector2(440, 0), Vector2(200, 360),
		Color(0.02, 0.02, 0.05, 0.0), Color(0.02, 0.02, 0.05, 0.32), false)
	add_child(right_shade)
	# Lapisan kontras lembut di sisi kiri-bawah agar daftar menu & petunjuk tombol tajam di depan api (tanpa garis tepi)
	var menu_scrim := _gradient_rect(Vector2.ZERO, Vector2(340, 360),
		Color(0.03, 0.01, 0.02, 0.36), Color(0.03, 0.01, 0.02, 0.0), false)
	add_child(menu_scrim)
	var hint_scrim := ColorRect.new()
	hint_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	hint_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hsh := Shader.new()
	hsh.code = """
shader_type canvas_item;
void fragment() {
	float vy = smoothstep(0.80, 1.0, UV.y);
	COLOR = vec4(0.02, 0.01, 0.02, vy * 0.56);
}
"""
	var hmat := ShaderMaterial.new()
	hmat.shader = hsh
	hint_scrim.material = hmat
	add_child(hint_scrim)

	_title_root = Control.new()
	_title_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title_root)

	var logo_sz := LOGO_TEX.get_size() * 0.252
	var logo_pos := Vector2(34, 22)
	_omega_glow = _make_omega_glow(logo_pos, logo_sz)
	_title_root.add_child(_omega_glow)

	var logo := TextureRect.new()
	logo.texture = LOGO_TEX
	logo.name = "TitleLogo"
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_SCALE
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.size = logo_sz
	logo.position = logo_pos
	logo.material = _make_logo_shader()
	_title_root.add_child(logo)
	_logo = logo
	_logo_base_pos = logo.position

	var main := VBoxContainer.new()
	main.name = "TitleMenu"
	main.add_theme_constant_override("separation", 5)
	var menu_w := 340.0
	main.custom_minimum_size = Vector2(menu_w, 0)
	main.size = Vector2(menu_w, 0)
	main.position = Vector2(roundf(logo.position.x + (logo_sz.x - menu_w) * 0.5), 146.0)
	_title_root.add_child(main)
	_pages["main"] = main

	main.add_theme_constant_override("separation", 2)
	_build_title_buttons(main)

	_arrow = UI.label(_title_root, "▶", 10, Color("e6424c"))
	_arrow.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_arrow.add_theme_constant_override("outline_size", 3)
	_arrow.visible = false

	_arrow_r = UI.label(_title_root, "◀", 10, Color("e6424c"))
	_arrow_r.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_arrow_r.add_theme_constant_override("outline_size", 3)
	_arrow_r.visible = false

	var ver_credit := UI.label(_title_root, "v 2.0.1\nby : Makshur", 9, Color("d9d2c3"))
	ver_credit.name = "VersionCredit"
	ver_credit.add_theme_font_override("font", UI.title_font())
	ver_credit.add_theme_color_override("font_outline_color", Color(0.03, 0.01, 0.01, 0.98))
	ver_credit.add_theme_constant_override("outline_size", 4)
	ver_credit.add_theme_constant_override("line_spacing", 1)
	ver_credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	ver_credit.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	ver_credit.position = Vector2(14.0, 326.0)
	ver_credit.size = Vector2(160.0, 26.0)

	var hint := UI.label(_title_root, "[SPASI]  =  PILIH      [W / S]  =  GESER", 8, Color("d9d2c3"))
	hint.add_theme_font_override("font", UI.title_font())
	hint.add_theme_color_override("font_outline_color", Color(0.03, 0.01, 0.01, 0.98))
	hint.add_theme_constant_override("outline_size", 3)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	hint.position = Vector2(0.0, 338.0)
	hint.size = Vector2(640.0, 16.0)

	_build_profile_badge()
	_refresh_profile_label()
	if Settings.has_signal("skin_changed") and not Settings.skin_changed.is_connected(_refresh_profile_label):
		Settings.skin_changed.connect(_refresh_profile_label)
	if Profiles.has_signal("profile_changed") and not Profiles.profile_changed.is_connected(_refresh_profile_label):
		Profiles.profile_changed.connect(_refresh_profile_label)

	var vb := UI.panel(self, Vector2(420, 326))
	_panel_root = vb.get_parent().get_parent().get_parent()
	_pages["difficulty"] = _build_difficulty_page(vb)

	var sp := UI.build_settings_pages(vb, func(): _show("main"), _show)
	_pages["settings"] = sp.settings
	_pages["settings_audio"] = sp.settings_audio
	_pages["keys"] = sp.keys
	_pages["collection"] = _build_collection_page(vb)
	_pages["profiles"] = _build_profiles_page(vb)
	_pages["practice"] = _build_practice_page(vb)
	_pages["endless"] = _build_endless_page(vb)
	_pages["stats"] = PAGES.build_stats(vb, func(): _show("collection"))
	_pages["achievements"] = PAGES.build_achievements(vb, func(): _show("collection"))
	_pages["wardrobe"] = _build_wardrobe_page(vb)
	_show("main")
	(main.get_child(0) as Button).grab_focus()
	_add_intro_fade()
	if not Profiles.has_active():   # pertama kali: wajib membuat profil
		_show("profiles")
	elif get_tree().has_meta("menu_page"):   # mis. "Pilih boss lain" dari hasil Latihan Boss
		var pgname := String(get_tree().get_meta("menu_page"))
		get_tree().remove_meta("menu_page")
		if _pages.has(pgname):
			_show(pgname)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var code: Key = event.physical_keycode
	if code == KEY_ESCAPE:
		if get_node_or_null("ContinueChoice") != null:
			get_node("ContinueChoice").queue_free()
			get_viewport().set_input_as_handled()
			return
		if get_node_or_null("Confirm") != null:
			get_node("Confirm").queue_free()
			get_viewport().set_input_as_handled()
			return
		for k in PARENT:
			if _pages.has(k) and _pages[k].visible:
				if k == "profiles" and not Profiles.has_active():
					return   # belum ada profil: tidak bisa kembali
				_show(String(PARENT[k]))
				get_viewport().set_input_as_handled()
				return
		return
	var cur := get_viewport().gui_get_focus_owner()
	if cur is LineEdit:
		return
	if cur is HSlider and (code == KEY_A or code == KEY_D):
		var sl := cur as HSlider
		sl.value = clampf(sl.value + (sl.step if code == KEY_D else -sl.step), sl.min_value, sl.max_value)
		get_viewport().set_input_as_handled()
		return
	var dir := 0
	if code == KEY_W:
		dir = -1
	elif code == KEY_S:
		dir = 1
	elif get_node_or_null("Confirm") != null:
		if code == KEY_A:
			dir = -1
		elif code == KEY_D:
			dir = 1
	if dir != 0:
		if _move_menu_focus(dir):
			get_viewport().set_input_as_handled()

func _collect_focusables(root_box: Node) -> Array[Control]:
	var out: Array[Control] = []
	for n in root_box.find_children("*", "Control", true, false):
		if n is BaseButton:
			var b := n as BaseButton
			if b.is_visible_in_tree() and not b.disabled and b.focus_mode != Control.FOCUS_NONE:
				out.append(b)
		elif n is HSlider:
			var s := n as HSlider
			if s.is_visible_in_tree() and s.editable and s.focus_mode != Control.FOCUS_NONE:
				out.append(s)
	return out

func _move_menu_focus(dir: int) -> bool:
	var root_box: Node = get_node_or_null("Confirm")
	if root_box == null:
		for k in _pages:
			var p: Control = _pages[k]
			if is_instance_valid(p) and p.is_visible_in_tree():
				root_box = p
				break
	if root_box == null:
		return false
	var btns := _collect_focusables(root_box)
	if btns.is_empty():
		return false
	var cur := get_viewport().gui_get_focus_owner()
	var idx := btns.find(cur)
	if idx == -1:
		btns[0 if dir > 0 else btns.size() - 1].grab_focus()
	else:
		btns[(idx + dir + btns.size()) % btns.size()].grab_focus()
	return true

func _process(delta: float) -> void:
	_anim_t += delta
	# 1. Animasi napas, goyang halus, & pantulan cahaya api berkedip pada TitleChicken
	if is_instance_valid(_chicken):
		var breath := sin(_anim_t * 1.85)
		var sway := sin(_anim_t * 1.15 + 0.4)
		var flick := 0.5 + 0.5 * (sin(_anim_t * 7.3) * 0.6 + sin(_anim_t * 13.1 + 1.4) * 0.4)
		_chicken.position = _chicken_base_pos + Vector2(sway * 1.2, breath * 2.8)
		_chicken.scale = Vector2(1.0 - breath * 0.008, 1.0 + breath * 0.013)
		_chicken.rotation = sway * 0.015
		_chicken.modulate = Color(
			0.86 + 0.14 * flick,
			0.74 + 0.09 * flick,
			0.75 + 0.03 * flick,
			1.0
		)
	# 2. Animasi mengambang tipis & denyut pendar Omega pada TitleLogo
	if is_instance_valid(_logo):
		var l_bob := sin(_anim_t * 1.55) * 1.5
		_logo.position = _logo_base_pos + Vector2(0.0, l_bob)
		if is_instance_valid(_omega_glow):
			var gp := 0.5 + 0.5 * sin(_anim_t * 2.4)
			_omega_glow.modulate.a = 0.24 + 0.18 * gp
			_omega_glow.position.y = _logo_base_pos.y - 10.0 + l_bob
	if is_instance_valid(_wardrobe_preview) and _wardrobe_preview.is_visible_in_tree():
		var wbob := sin(_anim_t * 4.5)
		_wardrobe_preview.pivot_offset = _wardrobe_preview.size * 0.5
		_wardrobe_preview.scale = Vector2(1.0 + wbob * 0.03, 1.0 - wbob * 0.04)
		_wardrobe_preview.position.y = roundf(wbob * 2.0)

func _add_intro_fade() -> void:
	var fade := ColorRect.new()
	fade.name = "IntroFade"
	fade.color = Color(0.01, 0.01, 0.02, 1.0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.z_index = 100
	add_child(fade)
	var tw := create_tween()
	tw.tween_property(fade, "modulate:a", 0.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(fade.queue_free)

func _make_pixel_tex(sz := 2) -> ImageTexture:
	var im := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	im.fill(Color.WHITE)
	return ImageTexture.create_from_image(im)

func _add_title_fire_behind() -> void:
	# 1. Pendar cahaya api oranye-merah berkedip pelan menyinari gedung kota (kuat di kanan, hangat di dasar kiri)
	var city_glow := ColorRect.new()
	city_glow.name = "CityFireGlow"
	city_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	city_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gsh := Shader.new()
	gsh.code = """
shader_type canvas_item;
void fragment() {
	vec2 p = floor(UV * vec2(160.0, 90.0)) / vec2(160.0, 90.0);
	float d = length((p - vec2(0.86, 0.78)) * vec2(1.15, 0.82));
	float flick = 0.86 + 0.14 * (sin(TIME * 5.8) * 0.6 + sin(TIME * 12.4 + 1.1) * 0.4);
	float halo = clamp(1.0 - d * 1.35, 0.0, 1.0);
	halo = halo * halo * flick;
	float low_glow = pow(clamp(1.0 - (1.0 - p.y) * 2.9, 0.0, 1.0), 1.8) * 0.42 * flick;
	float total = clamp(max(halo, low_glow), 0.0, 1.0);
	vec3 col = mix(vec3(0.82, 0.16, 0.06), vec3(1.0, 0.48, 0.12), clamp(total * 1.4, 0.0, 1.0));
	COLOR = vec4(col, total * 0.48);
}
"""
	var gmat := ShaderMaterial.new()
	gmat.shader = gsh
	city_glow.material = gmat
	add_child(city_glow)

	# 2. Kobaran api pixel-art penuh selebar layar (tinggi di belakang ayam, melandai rata ke kiri bawah tanpa terpotong)
	var fire_rect := ColorRect.new()
	fire_rect.name = "TitleFire"
	fire_rect.position = Vector2(0.0, 0.0)
	fire_rect.size = Vector2(640.0, 360.0)
	fire_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fsh := Shader.new()
	fsh.code = """
shader_type canvas_item;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i + vec2(0.0, 0.0)), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	v += 0.55 * vnoise(p);
	v += 0.30 * vnoise(p * 2.07 + vec2(13.1, 7.3));
	v += 0.15 * vnoise(p * 4.13 + vec2(5.7, 19.4));
	return v;
}

void fragment() {
	// Grid pixel-art 3px selebar layar 640x360 agar kobaran tajam & konsisten tanpa garis potong
	vec2 uv = floor(UV * vec2(214.0, 120.0)) / vec2(214.0, 120.0);
	float y_up = 1.0 - uv.y;   // 0 di bawah, 1 di atas
	float right_ramp = smoothstep(0.30, 0.78, uv.x);
	float sway = sin(uv.y * 7.5 - TIME * 4.6 + uv.x * 3.0) * 0.028;
	vec2 np = vec2((uv.x + sway) * 9.0, y_up * 4.4 - TIME * 2.4);
	float n = fbm(np);
	float n2 = fbm(vec2(uv.x * 16.5, y_up * 7.6 - TIME * 3.8));
	float tongue = n * 0.70 + n2 * 0.30;

	// Kobaran rendah merata hingga tepi kiri bawah, lalu meninggi besar di belakang jambul ayam
	float wave = 0.045 * sin(TIME * 5.8 + uv.x * 12.0) + 0.025 * sin(TIME * 9.3 - uv.x * 21.0);
	float height_limit = mix(0.21, 0.94, pow(right_ramp, 1.3)) + wave;
	float norm_y = y_up / max(height_limit, 0.01);
	float intensity = (1.0 - norm_y) * (0.64 + 0.16 * right_ramp) + tongue * 0.68 - 0.16 * (1.0 - right_ramp);

	// Palet pixel-art bertingkat tegas: merah gelap -> merah api -> oranye -> kuning terang
	vec4 col = vec4(0.0);
	if (intensity > 0.78) {
		col = vec4(1.0, 0.94, 0.58, 0.96);
	} else if (intensity > 0.60) {
		col = vec4(1.0, 0.54, 0.14, 0.94);
	} else if (intensity > 0.44) {
		col = vec4(0.86, 0.19, 0.11, 0.90);
	} else if (intensity > 0.34) {
		col = vec4(0.46, 0.07, 0.08, 0.68);
	}
	COLOR = col;
}
"""
	var fmat := ShaderMaterial.new()
	fmat.shader = fsh
	fire_rect.material = fmat
	add_child(fire_rect)

	# 3. Percikan bara kotak pixel naik dari kobaran api selebar bawah layar (CPUParticles2D — GL Compatibility)
	var embers := CPUParticles2D.new()
	embers.name = "TitleFireEmbers"
	embers.position = Vector2(360.0, 355.0)
	embers.texture = _make_pixel_tex(2)
	embers.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	embers.amount = 58
	embers.lifetime = 2.4
	embers.preprocess = 2.0
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(280.0, 12.0)
	embers.direction = Vector2(-0.18, -1.0)
	embers.spread = 24.0
	embers.gravity = Vector2(-14.0, -42.0)
	embers.initial_velocity_min = 42.0
	embers.initial_velocity_max = 115.0
	embers.scale_amount_min = 1.0
	embers.scale_amount_max = 2.2
	var eg := Gradient.new()
	eg.offsets = PackedFloat32Array([0.0, 0.32, 0.72, 1.0])
	eg.colors = PackedColorArray([
		Color("fff5a8"), Color("ff8c24"), Color("d92b1a"), Color(0.55, 0.08, 0.08, 0.0)
	])
	embers.color_ramp = eg
	add_child(embers)

func _add_foreground_embers() -> void:
	# Sedikit percikan bara depan yang melintas pelan di depan siluet ayam untuk efek kedalaman
	var fg := CPUParticles2D.new()
	fg.name = "TitleFgEmbers"
	fg.position = Vector2(510.0, 358.0)
	fg.texture = _make_pixel_tex(2)
	fg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fg.amount = 14
	fg.lifetime = 2.8
	fg.preprocess = 1.8
	fg.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fg.emission_rect_extents = Vector2(130.0, 10.0)
	fg.direction = Vector2(-0.35, -1.0)
	fg.spread = 22.0
	fg.gravity = Vector2(-22.0, -32.0)
	fg.initial_velocity_min = 38.0
	fg.initial_velocity_max = 86.0
	fg.scale_amount_min = 0.8
	fg.scale_amount_max = 1.6
	var eg := Gradient.new()
	eg.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	eg.colors = PackedColorArray([Color("ffe885"), Color("ff6a1c"), Color(0.8, 0.15, 0.08, 0.0)])
	fg.color_ramp = eg
	add_child(fg)

func _make_chicken_shader() -> ShaderMaterial:
	# Jambul merah (UV.y < 0.46) bergoyang terkena panas api + pendar tepi oranye berkedip!
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
varying vec4 v_mod;

void vertex() {
	v_mod = COLOR;
}

void fragment() {
	vec2 uv = UV;
	// Goyang halus hanya pada bagian jambul merah di atas (wajah & paruh tetap tajam!)
	float crest_zone = smoothstep(0.46, 0.06, uv.y);
	float sway = (sin(TIME * 4.2 + uv.y * 13.0) * 0.7 + sin(TIME * 7.8 + uv.y * 21.0) * 0.3) * 0.011 * crest_zone;
	uv.x = clamp(uv.x + sway, 0.0, 1.0);
	vec4 tex = texture(TEXTURE, uv);
	if (tex.a < 0.05) {
		discard;
	}
	// Deteksi tepi luar kiri/atas ayam agar tertimpa cahaya tepi oranye dari kobaran api di belakang
	vec2 px = TEXTURE_PIXEL_SIZE * 2.5;
	float edge = (1.0 - texture(TEXTURE, uv + vec2(-px.x, 0.0)).a)
		+ (1.0 - texture(TEXTURE, uv + vec2(0.0, -px.y)).a) * 0.75
		+ (1.0 - texture(TEXTURE, uv + vec2(px.x, 0.0)).a) * 0.45;
	edge = clamp(edge, 0.0, 1.0);
	float flick = 0.62 + 0.38 * (sin(TIME * 6.7) * 0.6 + sin(TIME * 13.9 + 0.8) * 0.4);
	// Terapkan cahaya tepi hangat pada bagian dalam ayam (bukan garis tepi hitam penuh)
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 rim = vec3(1.0, 0.46, 0.14) * edge * flick * (0.22 + 0.48 * step(0.12, lum));
	// Kilau merah hangat lembut pada jambul yang terkena hawa api
	float is_red = clamp((tex.r - max(tex.g, tex.b)) * 2.2, 0.0, 1.0) * crest_zone;
	vec3 crest_heat = vec3(0.24, 0.07, 0.02) * is_red * flick;
	vec3 out_rgb = clamp(tex.rgb + rim + crest_heat, 0.0, 1.0);
	COLOR = vec4(out_rgb, tex.a) * v_mod;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat

func _make_logo_shader() -> ShaderMaterial:
	# Kilau cahaya diagonal sesekali melintas di huruf + pendar merah samar pada simbol Omega di tengah
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
varying vec4 v_mod;

void vertex() {
	v_mod = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.05) {
		discard;
	}
	// 1. Pendar merah samar berdenyut pelan pada simbol Omega (area tengah merah logo)
	float in_omega = smoothstep(0.36, 0.42, UV.x) * smoothstep(0.64, 0.58, UV.x) * smoothstep(0.80, 0.72, UV.y);
	float is_red = clamp((tex.r - max(tex.g, tex.b)) * 2.5, 0.0, 1.0);
	float pulse = 0.5 + 0.5 * sin(TIME * 2.4);
	vec3 omega_glow = vec3(0.32, 0.05, 0.03) * in_omega * is_red * (0.35 + 0.65 * pulse);

	// 2. Kilau cahaya diagonal tipis sesekali (~setiap 5.5 detik) melintas di huruf
	float cycle = fract(TIME / 5.5);
	float sweep_x = -0.35 + cycle * 4.4;   // melintas cepat di awal siklus lalu diam tenang
	float diag = (UV.x + UV.y * 0.28) - sweep_x;
	float sheen = exp(-diag * diag * 180.0) * step(cycle, 0.36);
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 sheen_col = vec3(1.0, 0.94, 0.82) * sheen * 0.34 * smoothstep(0.10, 0.35, lum);

	COLOR = vec4(clamp(tex.rgb + omega_glow + sheen_col, 0.0, 1.0), tex.a) * v_mod;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat

func _make_omega_glow(logo_pos: Vector2, logo_sz: Vector2) -> TextureRect:
	# Pendar merah samar di belakang simbol Omega tengah logo
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(0.95, 0.14, 0.10, 0.72), Color(0.75, 0.08, 0.06, 0.24), Color(0.5, 0.04, 0.04, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 64
	gt.height = 64
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var r := TextureRect.new()
	r.name = "OmegaGlow"
	r.texture = gt
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = Vector2(logo_sz.x * 0.42, logo_sz.y * 1.05)
	r.position = Vector2(logo_pos.x + logo_sz.x * 0.29, logo_pos.y - 10.0)
	r.modulate.a = 0.32
	return r

## Tombol teks polos ala menu judul: font serif pahatan senada logo judul, terang + segitiga saat dipilih.
func _title_button(parent: Node, text: String, cb: Callable) -> Button:
	var b := UI.button(parent, text, cb, 15)
	b.add_theme_font_override("font", UI.title_font())
	var empty := StyleBoxEmpty.new()
	empty.content_margin_top = 1
	empty.content_margin_bottom = 5
	for st in ["normal", "hover", "focus", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, empty)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_color_override("font_color", COL_MENU * Color(1, 1, 1, 0.78))
	b.add_theme_color_override("font_hover_color", COL_MENU_HI)
	b.add_theme_color_override("font_focus_color", COL_MENU_HI)
	b.add_theme_color_override("font_pressed_color", Color("ffd36b"))
	b.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.02, 0.95))
	b.add_theme_constant_override("outline_size", 4)
	b.focus_entered.connect(func(): _point_at(b))
	b.mouse_entered.connect(func(): b.grab_focus())
	return b

func _point_at(b: Button) -> void:
	if not is_instance_valid(_arrow) or not is_instance_valid(_arrow_r):
		return
	await get_tree().process_frame   # tunggu layout container selesai
	if not is_instance_valid(b) or not b.has_focus():
		return
	_arrow.visible = true
	_arrow_r.visible = true
	_arrow.reset_size()
	_arrow_r.reset_size()
	var f: Font = b.get_theme_font("font")
	var fsz: int = b.get_theme_font_size("font_size")
	var tw: float = f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
	var cx: float = b.global_position.x + b.size.x * 0.5
	var cy: float = b.global_position.y + (b.size.y - _arrow.size.y) * 0.5 - 2.0
	var pad := 10.0
	_arrow.global_position = Vector2(roundf(cx - tw * 0.5 - pad - _arrow.size.x), roundf(cy))
	_arrow_r.global_position = Vector2(roundf(cx + tw * 0.5 + pad), roundf(cy))

func _add_vignette() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.05, 0.25)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	# gelap di kiri agar logo & menu terbaca, gelap di bawah seperti layar judul sinematik
	add_child(_gradient_rect(Vector2.ZERO, Vector2(380, 360),
		Color(0.02, 0.01, 0.03, 0.62), Color(0.02, 0.01, 0.03, 0.0), false))
	add_child(_gradient_rect(Vector2(0, 250), Vector2(640, 110),
		Color(0.02, 0.01, 0.03, 0.0), Color(0.02, 0.01, 0.03, 0.7), true))

func _gradient_rect(pos: Vector2, sz: Vector2, from: Color, to: Color, vertical: bool) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, from)
	g.set_color(1, to)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 64
	gt.height = 64
	gt.fill_to = Vector2(0, 1) if vertical else Vector2(1, 0)
	var r := TextureRect.new()
	r.texture = gt
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = pos
	r.size = sz
	return r

func _mut_icon(id: String) -> Texture2D:
	match id:
		"bazooka_unlimited":
			return UI.SpriteLib.get_tex("res://assets/visuals/weapons/bazooka.png")
		"blade_fury":
			return UI.SpriteLib.get_tex("res://assets/visuals/effects/fury/fury_blade.png")
		"god_shield":
			return UI.SpriteLib.get_tex("res://assets/visuals/weapons/player_shield.png")
		"sultan_arsenal":
			return UI.SpriteLib.get_tex("res://assets/visuals/currency/100000.png")
		"baby_chick":
			return UI.SpriteLib.get_tex("res://assets/visuals/player/skins/pitik/pitik_portrait.png")
		_:
			return UI.SpriteLib.get_tex("res://assets/visuals/player/chicken_portrait.png")

## Halaman pilih tingkat kesulitan (muncul setelah "Game baru").
## Aturan tetap: tepat 4 tombol bila belum ada mutator terbuka (3 kesulitan + Kembali); tombol mutator "Mut_<id>".
func _build_difficulty_page(parent: Node) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 2)
	parent.add_child(page)
	var t := UI.label(page, "PILIH TINGKAT KESULITAN", 12, Color("ffd36b"))
	t.add_theme_font_override("font", UI.title_font())
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.divider(page, Color(0.9, 0.28, 0.34, 0.55))
	var colors := {"easy": Color("7fe08a"), "normal": Color("ffd36b"), "hard": Color("ff5a5a")}
	for id in GameConfig.DIFFICULTY_ORDER:
		var dd: Dictionary = GameConfig.DIFFICULTY[id]
		var b := UI.button(page, "%s  —  %s" % [dd.short, dd.name], func(): _new_game(id), 10)
		b.add_theme_font_override("font", UI.title_font())
		b.add_theme_color_override("font_color", colors[id])
		b.name = "Diff_" + id
		var l := UI.label(page, "    " + String(dd.desc), 8, Color("9aa3ad"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 380.0

	# Wadah mutator bergambar (diperbarui saat halaman dibuka; 0 tombol bila semua masih terkunci!)
	var mut_wrap := VBoxContainer.new()
	mut_wrap.add_theme_constant_override("separation", 4)
	page.add_child(mut_wrap)

	var mut_ref := {"fn": Callable()}
	var rebuild_muts := func():
		if (mut_ref["fn"] as Callable).is_valid():
			(mut_ref["fn"] as Callable).call()
	mut_ref["fn"] = func():
		UI.clear(mut_wrap)
		var any_locked := false
		var open_muts: Array = []
		for m in GameConfig.MUTATORS:
			if Stats.mutator_unlocked(m):
				open_muts.append(m)
			else:
				any_locked = true
		if open_muts.is_empty():
			if any_locked:
				var ml := UI.label(mut_wrap, "★ Mutator terbuka lewat achievement tertentu.", 8, Color("727f96"))
				ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			return

		var is_chaos := (_mut_tier == "chaos")
		UI.divider(mut_wrap, Color(0.96, 0.42, 0.24, 0.55) if is_chaos else Color(0.62, 0.42, 0.90, 0.45))
		var mhdr := HBoxContainer.new()
		mhdr.alignment = BoxContainer.ALIGNMENT_CENTER
		mhdr.add_theme_constant_override("separation", 6)
		mut_wrap.add_child(mhdr)
		var mt := UI.label(mhdr, "★ MUTATOR", 10, Color("ff9e5a") if is_chaos else Color("d4b2ff"))
		mt.add_theme_font_override("font", UI.title_font())

		# Pengalih tingkat mutator: SEIMBANG vs SERU-SERUAN
		for tk in ["balanced", "chaos"]:
			var act: bool = (_mut_tier == tk)
			var tlbl: String = "SEIMBANG" if tk == "balanced" else "SERU-SERUAN"
			var tb := UI.button(mhdr, tlbl, func():
				if _mut_tier != tk:
					_mut_tier = tk
					Sfx.play("ui_click", -5.0, 1.2 if tk == "chaos" else 0.95)
					rebuild_muts.call(), 9)
			tb.name = "MutTier_" + tk
			tb.add_theme_font_override("font", UI.title_font())
			tb.custom_minimum_size = Vector2(96, 20)
			if act:
				var abg := Color(0.28, 0.10, 0.08, 0.98) if tk == "chaos" else Color(0.14, 0.12, 0.26, 0.98)
				var abd := Color("ff6e42") if tk == "chaos" else UI.COL_ACCENT
				tb.add_theme_stylebox_override("normal", UI._make_box(abg, abd, 1, 2, 6, 1))
				tb.add_theme_stylebox_override("hover", UI._make_box(abg.lightened(0.08), abd, 1, 2, 6, 1))
				tb.add_theme_color_override("font_color", Color("ffd36b") if tk == "chaos" else Color("f2e8ff"))
			else:
				tb.add_theme_color_override("font_color", Color("8a96aa"))

		var note := UI.label(mut_wrap,
			"Mode Seru-seruan: pelampiasan OP! (tidak mencatat rekor / achievement)" if is_chaos else "Mode Seimbang: seru & menguntungkan, tetap butuh gocek & skill.",
			8, Color("ff9e78") if is_chaos else Color("98a4be"))
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

		var sc := ScrollContainer.new()
		sc.custom_minimum_size = Vector2(396, 86)
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		mut_wrap.add_child(sc)
		var sp := MarginContainer.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp.add_theme_constant_override("margin_right", 8)
		sc.add_child(sp)
		var mlist := VBoxContainer.new()
		mlist.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mlist.add_theme_constant_override("separation", 4)
		sp.add_child(mlist)

		for m_v in open_muts:
			var m := String(m_v)
			var md: Dictionary = GameConfig.MUTATORS[m]
			var desc_txt := String(md.get("desc_chaos" if is_chaos else "desc_balanced", md.desc))
			var mb := Button.new()
			mb.name = "Mut_" + m
			mb.text = ""
			mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			mb.custom_minimum_size = Vector2(380, 56)
			mlist.add_child(mb)

			var pad := MarginContainer.new()
			pad.set_anchors_preset(Control.PRESET_FULL_RECT)
			pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pad.add_theme_constant_override("margin_left", 6)
			pad.add_theme_constant_override("margin_right", 6)
			pad.add_theme_constant_override("margin_top", 4)
			pad.add_theme_constant_override("margin_bottom", 4)
			mb.add_child(pad)

			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 8)
			h.alignment = BoxContainer.ALIGNMENT_CENTER
			h.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pad.add_child(h)

			var icf := PanelContainer.new()
			icf.custom_minimum_size = Vector2(32, 32)
			icf.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icf.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_child(icf)
			var ic := TextureRect.new()
			ic.texture = _mut_icon(m)
			ic.custom_minimum_size = Vector2(26, 26)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icf.add_child(ic)

			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_theme_constant_override("separation", 1)
			col.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_child(col)

			var top := HBoxContainer.new()
			top.add_theme_constant_override("separation", 5)
			top.alignment = BoxContainer.ALIGNMENT_CENTER
			top.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(top)
			var star := UI.label(top, "★", 11, Color("ffd36b"))
			star.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var nm_l := UI.label(top, String(md.name), 10, Color("eef3fb"))
			nm_l.add_theme_font_override("font", UI.title_font())
			nm_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nm_l.clip_text = true
			nm_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			nm_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var state_l := UI.label(top, "", 9, Color("8a96aa"))
			state_l.mouse_filter = Control.MOUSE_FILTER_IGNORE

			var desc_l := UI.label(col, desc_txt, 9, Color("b4c0d4"))
			desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			desc_l.add_theme_constant_override("line_spacing", 0)
			desc_l.mouse_filter = Control.MOUSE_FILTER_IGNORE

			var upd := func():
				var on := bool(_muts.get(m, false))
				var on_bg := Color(0.22, 0.09, 0.08, 0.98) if is_chaos else Color(0.16, 0.10, 0.24, 0.98)
				var on_bd := Color("ff7846") if is_chaos else Color("d4b2ff")
				var sb := UI._make_box(
					on_bg if on else Color(0.062, 0.070, 0.108, 0.94),
					on_bd if on else Color(0.24, 0.28, 0.40, 0.85), 1, 2, 0, 0)
				if on:
					sb.border_width_left = 3
				var sbh := UI._make_box(on_bg.lightened(0.05), UI.COL_ACCENT, 1, 2, 0, 0)
				sbh.border_width_left = 3 if on else 1
				mb.add_theme_stylebox_override("normal", sb)
				mb.add_theme_stylebox_override("hover", sbh)
				mb.add_theme_stylebox_override("focus", sbh)
				icf.add_theme_stylebox_override("panel", UI._make_box(
					Color(0.10, 0.04, 0.05, 0.98) if (on and is_chaos) else (Color(0.08, 0.05, 0.14, 0.98) if on else Color(0.035, 0.040, 0.068, 0.96)),
					UI.COL_ACCENT if on else Color(0.28, 0.32, 0.44, 0.8), 1, 2, 2, 2))
				star.text = "★" if on else "☆"
				star.add_theme_color_override("font_color", UI.COL_ACCENT if on else Color("636f85"))
				nm_l.add_theme_color_override("font_color", UI.COL_ACCENT if on else Color("dce4f2"))
				state_l.text = "AKTIF" if on else "MATI"
				state_l.add_theme_color_override("font_color", Color("ff9e5a") if (on and is_chaos) else (Color("7fe08a") if on else Color("6f7c92")))
				desc_l.add_theme_color_override("font_color", Color("ffece0") if (on and is_chaos) else (Color("ece4fa") if on else Color("98a6bc")))
			upd.call()
			mb.pressed.connect(func():
				Sfx.play("ui_click", -6.0, 1.1)
				_muts[m] = not bool(_muts.get(m, false))
				upd.call())

	rebuild_muts.call()
	page.visibility_changed.connect(func():
		if page.visible:
			rebuild_muts.call())

	UI.divider(page)
	var b_back := UI.button(page, "Kembali", func(): _show("main"), 11)
	b_back.add_theme_font_override("font", UI.title_font())
	return page

func _show(page: String) -> void:
	var target: Control = _pages.get(page, null)
	for k in _pages:
		_pages[k].visible = (_pages[k] == target)
	if _title_root:
		_title_root.visible = (page == "main")
		_panel_root.visible = (page != "main")
	if target != null:
		var focusables := _collect_focusables(target)
		if not focusables.is_empty():
			focusables[0].grab_focus()

func _continue() -> void:
	if Progress.has_suspend():
		_ask_continue_choice()
		return
	if Progress.continue_game():
		get_tree().change_scene_to_file(ARENA)

func _ask_continue_choice() -> void:
	var old := get_node_or_null("ContinueChoice")
	if old != null:
		old.queue_free()
	var info := Progress.suspend_info()
	var sw := int(info.get("wave", 1))
	var sp := String(info.get("phase", "intermission"))
	var phase_txt := "tengah pertarungan — mulai dalam kondisi jeda" if sp == "fighting" else "jeda antar-wave"
	var has_ckpt := Progress.has_checkpoint()
	var cw := Progress.checkpoint_wave()

	var overlay := Control.new()
	overlay.name = "ContinueChoice"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.04, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var vb := UI.panel(overlay, Vector2(396, 0))
	vb.add_theme_constant_override("separation", 8)
	var margin := vb.get_parent() as MarginContainer
	if margin != null:
		margin.add_theme_constant_override("margin_top", 14)
		margin.add_theme_constant_override("margin_bottom", 14)
		margin.add_theme_constant_override("margin_left", 16)
		margin.add_theme_constant_override("margin_right", 16)

	var title := UI.label(vb, "LANJUTKAN KAMPANYE", 14, UI.COL_ACCENT)
	title.add_theme_font_override("font", UI.title_font())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var desc := UI.label(vb, "Progres terakhir tersimpan di Wave %d (%s).\nPilih titik mulai yang kamu inginkan:" % [sw, phase_txt], 10, Color("d4deee"))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc.custom_minimum_size.x = 360.0

	UI.divider(vb, Color(1.0, 0.82, 0.42, 0.45))

	var b_last := UI.button(vb, "Lanjutkan progres terakhir (Wave %d)" % sw, func():
		overlay.queue_free()
		if Progress.resume_suspend():
			get_tree().change_scene_to_file(ARENA), 11)
	b_last.name = "ResumeSuspend"
	b_last.add_theme_font_override("font", UI.title_font())
	var lsb := UI._make_box(Color(0.22, 0.16, 0.05, 0.98), UI.COL_ACCENT, 1, 2, 10, 5)
	lsb.border_width_left = 3
	b_last.add_theme_stylebox_override("normal", lsb)
	b_last.add_theme_color_override("font_color", Color("fff4d6"))

	if has_ckpt:
		var b_ckpt := UI.button(vb, "Mulai dari checkpoint terdekat (Wave %d)" % cw, func():
			overlay.queue_free()
			if Progress.continue_game():
				get_tree().change_scene_to_file(ARENA), 11)
		b_ckpt.name = "ResumeCheckpoint"
		b_ckpt.add_theme_font_override("font", UI.title_font())
		var csb := UI._make_box(Color(0.08, 0.14, 0.22, 0.96), Color("5eb8ff"), 1, 2, 10, 5)
		csb.border_width_left = 3
		b_ckpt.add_theme_stylebox_override("normal", csb)
		b_ckpt.add_theme_color_override("font_color", Color("dff2ff"))

	var b_cancel := UI.button(vb, "Batal", func(): overlay.queue_free(), 10)
	b_cancel.name = "Cancel"
	b_cancel.add_theme_font_override("font", UI.title_font())
	b_last.grab_focus()

func _ask_new_game() -> void:
	if Progress.has_checkpoint() or Progress.has_suspend():
		var w := int(Progress.suspend_info().get("wave", 0)) if Progress.has_suspend() else Progress.checkpoint_wave()
		UI.confirm(self, "Game baru akan MENGHAPUS progres/checkpoint yang tersimpan (wave %d) dan tidak bisa dilanjutkan lagi. Yakin?" % w,
			_pick_difficulty, "Ya, game baru", "Tidak")
	else:
		_pick_difficulty()

func _pick_difficulty() -> void:
	_show("difficulty")
	var nb := find_child("Diff_normal", true, false)
	if nb:
		nb.grab_focus()

## Mode develop: sesi terpisah total tanpa menyentuh checkpoint mode normal. Panel = F3.
func _dev_game() -> void:
	Progress.start_dev_mode()
	get_tree().change_scene_to_file(ARENA)

func _chosen_mutators() -> Array:
	var out: Array = []
	for m in _muts:
		if bool(_muts[m]):
			out.append(m)
	return out

## Setelah memilih kesulitan: tawarkan tutorial dulu (default "Lewati" bila sudah pernah selesai).
func _new_game(diff := "normal") -> void:
	var done := bool(Profiles.data.get("tutorial_done", false)) if Profiles.has_active() else false
	_choice("Mainkan tutorial dulu? (disarankan untuk pemain baru, 8-10 menit)",
		"Mainkan", func(): _start_new_game(diff, true),
		"Lewati", func(): _start_new_game(diff, false), not done)

func _start_new_game(diff: String, with_tutorial: bool) -> void:
	Progress.new_game(diff, _chosen_mutators(), _mut_tier)
	Progress.delete_checkpoint()
	if with_tutorial:
		Progress.start_tutorial(true, diff)
	get_tree().change_scene_to_file(ARENA)

## Dialog dua pilihan dengan aksi masing-masing (nama node "Confirm" supaya Esc/W/S ikut berlaku).
func _choice(message: String, a_text: String, a_cb: Callable, b_text: String, b_cb: Callable, focus_a := true) -> void:
	var overlay := Control.new()
	overlay.name = "Confirm"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.04, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var vb := UI.panel(overlay, Vector2(360, 0))
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	var margin := vb.get_parent() as MarginContainer
	if margin != null:
		margin.add_theme_constant_override("margin_top", 16)
		margin.add_theme_constant_override("margin_bottom", 16)
		margin.add_theme_constant_override("margin_left", 18)
		margin.add_theme_constant_override("margin_right", 18)
	var l := UI.label(vb, message, 13, UI.COL_ACCENT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 324.0
	var div := UI.divider(vb, Color(0.85, 0.25, 0.3, 0.45))
	div.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 18)
	vb.add_child(row)
	var a := UI.button(row, a_text, func():
		overlay.queue_free()
		a_cb.call(), 13)
	var b := UI.button(row, b_text, func():
		overlay.queue_free()
		b_cb.call(), 13)
	a.name = "Yes"
	b.name = "No"
	a.custom_minimum_size.x = 110.0
	b.custom_minimum_size.x = 110.0
	(a if focus_a else b).grab_focus()

# =============================== MENU UTAMA ===============================
func _build_title_buttons(main: VBoxContainer) -> void:
	UI.clear(main)
	if Progress.has_suspend():
		var si := Progress.suspend_info()
		var sdiff: String = GameConfig.DIFFICULTY.get(String(si.get("difficulty", "normal")), GameConfig.DIFFICULTY["normal"]).short
		_title_button(main, "Lanjutkan (wave %d · %s)" % [int(si.get("wave", 1)), sdiff], _continue)
	elif Progress.has_checkpoint():
		var cdiff: String = GameConfig.DIFFICULTY.get(Progress.checkpoint_difficulty(), GameConfig.DIFFICULTY["normal"]).short
		_title_button(main, "Lanjutkan (wave %d · %s)" % [Progress.checkpoint_wave(), cdiff], _continue)
	_title_button(main, "Game baru", _ask_new_game)
	if Profiles.is_dev_profile():
		_title_button(main, "Mode Develop (uji coba)", _dev_game)
	var eb := _title_button(main, "Endless" if Profiles.endless_unlocked() else "Endless (terkunci)", func(): _show("endless"))
	eb.name = "EndlessButton"
	_title_button(main, "Profil & Koleksi", func(): _show("collection"))
	_title_button(main, "Pengaturan", func(): _show("settings"))
	_title_button(main, "Keluar", _ask_quit)
	var n := main.get_child_count()
	main.add_theme_constant_override("separation", 0 if n >= 7 else 2)
	main.position.y = 132.0 if n >= 8 else (136.0 if n >= 7 else 140.0)

func _ask_quit() -> void:
	UI.confirm(self, "Yakin ingin keluar dari game?", func(): get_tree().quit(), "Ya, keluar", "Tidak")

func _skin_portrait_tex(skin: String) -> Texture2D:
	var path := String(UI.SKIN_PORTRAITS.get(skin, UI.SKIN_PORTRAITS["chicken"]))
	return UI.SpriteLib.get_tex(path)

func _skin_portrait_tint(skin: String) -> Color:
	return Color(1.18, 0.96, 0.36, 1.0) if skin == "emas" else Color.WHITE

func _style_line_edit(le: LineEdit, accent := UI.COL_ACCENT) -> void:
	var norm := UI._make_box(Color(0.04, 0.048, 0.078, 0.96), Color(0.28, 0.34, 0.46, 0.92), 1, 2, 7, 3)
	var foc := UI._make_box(Color(0.06, 0.072, 0.115, 0.98), accent, 1, 2, 7, 3)
	le.add_theme_stylebox_override("normal", norm)
	le.add_theme_stylebox_override("focus", foc)
	le.add_theme_color_override("font_color", Color("f2f5fa"))
	le.add_theme_color_override("font_placeholder_color", Color("6f7c92"))
	le.add_theme_color_override("caret_color", accent)

func _build_profile_badge() -> void:
	_profile_badge = PanelContainer.new()
	_profile_badge.name = "ProfileBadge"
	_profile_badge.position = Vector2(10, 8)
	_profile_badge.mouse_filter = Control.MOUSE_FILTER_STOP
	_profile_badge.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_profile_badge.tooltip_text = "Klik untuk ganti / kelola profil"
	var sb := UI._make_box(Color(0.045, 0.052, 0.088, 0.86), Color(0.95, 0.78, 0.38, 0.62), 1, 2, 6, 2, 3)
	sb.border_width_left = 2
	_profile_badge.add_theme_stylebox_override("panel", sb)
	_profile_badge.mouse_entered.connect(func():
		_profile_badge_hover = true
		Sfx.play("ui_hover", -14.0, 1.05)
		_refresh_profile_label())
	_profile_badge.mouse_exited.connect(func():
		_profile_badge_hover = false
		_refresh_profile_label())
	_profile_badge.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			Sfx.play("ui_click", -6.0, 1.05)
			_profile_badge_hover = false
			_show("profiles")
			get_viewport().set_input_as_handled())
	_title_root.add_child(_profile_badge)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_profile_badge.add_child(row)

	_profile_dot = ColorRect.new()
	_profile_dot.custom_minimum_size = Vector2(4, 4)
	_profile_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_profile_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_profile_dot)

	_profile_label = UI.label(row, "", 9, Color("fff3d6"))
	_profile_label.add_theme_font_override("font", UI.title_font())
	_profile_label.add_theme_color_override("font_outline_color", Color(0.03, 0.01, 0.01, 0.95))
	_profile_label.add_theme_constant_override("outline_size", 3)
	_profile_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var caret := UI.label(row, "▾", 8, Color(1.0, 0.86, 0.52, 0.88))
	caret.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _refresh_profile_label() -> void:
	var has := Profiles.has_active()
	var is_dev := has and Profiles.is_dev_profile()
	if is_instance_valid(_profile_label):
		var suffix := "  [DEV]" if is_dev else ""
		_profile_label.text = ("%s%s" % [Profiles.active_name().to_upper(), suffix]) if has else "BELUM ADA PROFIL"
		_profile_label.add_theme_color_override("font_color", Color("86f7a8") if is_dev else (Color("fff3d6") if has else Color("ff8a90")))
	if is_instance_valid(_profile_dot):
		_profile_dot.color = Color("7fe08a") if has else UI.COL_CRIMSON
	if is_instance_valid(_profile_badge):
		var bg := Color(0.11, 0.125, 0.19, 0.95) if _profile_badge_hover else Color(0.045, 0.052, 0.088, 0.86)
		var bd := UI.COL_ACCENT if _profile_badge_hover else (Color("65e88c") if is_dev else (Color(0.95, 0.78, 0.38, 0.65) if has else Color(0.90, 0.26, 0.30, 0.72)))
		var sb := UI._make_box(bg, bd, 1, 2, 6, 2, 3)
		sb.border_width_left = 2
		_profile_badge.add_theme_stylebox_override("panel", sb)

## Muat ulang daftar tombol menu utama (profil berganti / Endless terbuka).
func _refresh_main() -> void:
	_refresh_profile_label()
	var main: VBoxContainer = _pages["main"]
	_build_title_buttons(main)

func _page(parent: Node, title: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 4)
	parent.add_child(page)
	var t := UI.label(page, title, 13, UI.COL_ACCENT)
	t.add_theme_font_override("font", UI.title_font())
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.divider(page, Color(1.0, 0.82, 0.42, 0.45))
	return page

func _btn(parent: Node, text: String, cb: Callable, size := 11) -> Button:
	var b := UI.button(parent, text, cb, size)
	b.add_theme_font_override("font", UI.title_font())
	return b

# =============================== PROFIL & KOLEKSI ===============================
func _build_collection_page(parent: Node) -> VBoxContainer:
	var page := _page(parent, "PROFIL & KOLEKSI")
	var who := UI.label(page, "", 11, Color("9aa8bd"))
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.visibility_changed.connect(func():
		if page.visible:
			who.text = "Profil aktif: %s" % Profiles.active_name())
	_btn(page, "Statistik", func(): _show("stats"))
	_btn(page, "Achievement", func(): _show("achievements"))
	_btn(page, "Lemari (kostum)", func(): _show("wardrobe"))
	_btn(page, "Latihan Boss", func(): _show("practice"))
	_btn(page, "Tutorial", func():
		Progress.start_tutorial(false)
		get_tree().change_scene_to_file(ARENA))
	UI.divider(page)
	_btn(page, "Kembali", func(): _show("main"))
	return page

func _best_campaign_wave(pdata: Dictionary) -> int:
	var best := 0
	var wb: Dictionary = pdata.get("wave_best", {})
	for k in wb:
		best = maxi(best, int(wb[k]))
	return best

func _build_profiles_page(parent: Node) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 4)
	parent.add_child(page)

	# Header: judul + counter slot profil (maks 8)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	page.add_child(head)
	var spacer_l := Control.new()
	spacer_l.custom_minimum_size.x = 64.0
	head.add_child(spacer_l)
	var title := UI.label(head, "PROFIL PEMAIN", 13, UI.COL_ACCENT)
	title.add_theme_font_override("font", UI.title_font())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var slot_lbl := UI.label(head, "", 9, Color("9aa8bd"))
	slot_lbl.custom_minimum_size.x = 64.0
	slot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UI.divider(page, Color(1.0, 0.82, 0.42, 0.48))

	# Daftar kartu profil (scroll halus, muat nyaman hingga 8 profil)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(396, 150)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 8)
	scroll.add_child(pad)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	pad.add_child(list)

	UI.divider(page, Color(0.32, 0.38, 0.50, 0.45))

	# Form buat / ganti nama profil
	var form := HBoxContainer.new()
	form.add_theme_constant_override("separation", 4)
	page.add_child(form)
	var edit := LineEdit.new()
	edit.name = "ProfileName"
	edit.placeholder_text = "Nama profil baru / ganti nama (maks %d)" % Profiles.NAME_MAX
	edit.max_length = Profiles.NAME_MAX
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.add_theme_font_size_override("font_size", 10)
	_style_line_edit(edit, UI.COL_ACCENT)
	form.add_child(edit)
	var b_create := _btn(form, "Buat baru", Callable(), 10)
	var b_rename := _btn(form, "Ganti nama", Callable(), 10)

	# Pesan validasi / status
	var err := UI.label(page, "", 9, Color("ff8a8a"))
	err.custom_minimum_size.y = 12.0

	# Bar tombol bawah (Hapus profil aktif + Kembali)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 8)
	page.add_child(actions)
	var b_del := _btn(actions, "Hapus profil aktif", Callable(), 10)
	b_del.add_theme_color_override("font_color", Color("ff9aa0"))
	b_del.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b_back := _btn(actions, "Kembali", Callable(), 10)
	b_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var total_ach: int = GameConfig.ACHIEVEMENTS.size()
	var flash_id := {"v": ""}
	var ref := {"fn": Callable()}
	var refresh := func():
		if (ref["fn"] as Callable).is_valid():
			(ref["fn"] as Callable).call()
	ref["fn"] = func():
		UI.clear(list)
		err.text = ""
		var count: int = Profiles.profiles.size()
		var full := count >= Profiles.MAX_PROFILES
		slot_lbl.text = "%d / %d SLOT" % [count, Profiles.MAX_PROFILES]
		slot_lbl.add_theme_color_override("font_color", UI.COL_CRIMSON if full else UI.COL_ACCENT)

		if Profiles.profiles.is_empty():
			# Kartu sambutan pertama kali main (wajib buat profil)
			var wcard := PanelContainer.new()
			var wsb := UI._make_box(Color(0.08, 0.085, 0.13, 0.95), Color(0.95, 0.78, 0.38, 0.75), 1, 3, 10, 10)
			wsb.border_width_top = 2
			wcard.add_theme_stylebox_override("panel", wsb)
			list.add_child(wcard)
			var wcol := VBoxContainer.new()
			wcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			wcol.add_theme_constant_override("separation", 3)
			wcard.add_child(wcol)
			var wt := UI.label(wcol, "SELAMAT DATANG, PEJUANG!", 11, UI.COL_ACCENT)
			wt.add_theme_font_override("font", UI.title_font())
			var wd := UI.label(wcol, "Buat profil pertamamu di bawah untuk mulai bermain.\nCheckpoint, statistik, achievement, & kostum disimpan terpisah per profil.", 9, Color("cfd8e6"))
			wd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

		var active_btn: Button = null
		for p in Profiles.profiles:
			var id := String(p.id)
			var active := (id == Profiles.active_id)
			var pdata: Dictionary = Profiles.peek(id)
			var sk := String(pdata.get("skin", "chicken"))
			var cp_wave := Profiles.peek_campaign_wave(id)
			var best_w := _best_campaign_wave(pdata)
			var ach_n: int = (pdata.get("achievements", {}) as Dictionary).size()
			var ptitle := String(pdata.get("title", ""))

			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var csb := UI._make_box(
				Color(0.115, 0.105, 0.085, 0.96) if active else Color(0.072, 0.084, 0.125, 0.94),
				UI.COL_ACCENT if active else Color(0.26, 0.32, 0.44, 0.92),
				1, 2, 7, 5)
			if active:
				csb.border_width_left = 3
			card.add_theme_stylebox_override("panel", csb)
			list.add_child(card)

			var crow := HBoxContainer.new()
			crow.add_theme_constant_override("separation", 8)
			crow.alignment = BoxContainer.ALIGNMENT_CENTER
			card.add_child(crow)

			# Kolom info: nama + badge aktif/gelar + baris meta (checkpoint, achievement, kostum)
			var icol := VBoxContainer.new()
			icol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			icol.add_theme_constant_override("separation", 2)
			crow.add_child(icol)

			var top_r := HBoxContainer.new()
			top_r.add_theme_constant_override("separation", 6)
			icol.add_child(top_r)
			var nm_lbl := UI.label(top_r, String(p.name), 11, UI.COL_ACCENT if active else Color("eef2f8"))
			nm_lbl.add_theme_font_override("font", UI.title_font())
			if ptitle != "":
				var pt_lbl := UI.label(top_r, "«%s»" % ptitle, 8, Color("c9a0ff"))
				pt_lbl.clip_text = true
				pt_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				pt_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if active:
				var tag := PanelContainer.new()
				tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				tag.add_theme_stylebox_override("panel", UI._make_box(Color(0.24, 0.19, 0.06, 0.96), UI.COL_ACCENT, 1, 2, 4, 0))
				top_r.add_child(tag)
				UI.label(tag, "AKTIF", 7, UI.COL_ACCENT)
			if Profiles.is_dev_profile(id):
				var dtag := PanelContainer.new()
				dtag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				dtag.add_theme_stylebox_override("panel", UI._make_box(Color(0.06, 0.20, 0.12, 0.96), Color("65e88c"), 1, 2, 4, 0))
				top_r.add_child(dtag)
				UI.label(dtag, "DEV · FULL", 7, Color("7fe08a"))

			var meta_r := HBoxContainer.new()
			meta_r.add_theme_constant_override("separation", 8)
			icol.add_child(meta_r)
			var cp_txt := ("Checkpoint: W%d" % cp_wave) if cp_wave > 0 else "Belum ada simpanan"
			UI.label(meta_r, cp_txt, 8, Color("6ee8ff") if cp_wave > 0 else Color("78859a"))
			if best_w > 0:
				UI.label(meta_r, "Rekor: W%d" % best_w, 8, Color("7fe08a"))
			UI.label(meta_r, "★ %d/%d" % [ach_n, total_ach], 8, UI.COL_ACCENT if ach_n > 0 else Color("78859a"))
			UI.label(meta_r, Settings.skin_label(sk), 8, Color("9aa8bd"))

			# Tombol pilih (nama tetap: "Profile_<id>")
			var b := _btn(crow, "Dipakai" if active else "Pilih", func():
				var switched := (id != Profiles.active_id)
				if switched:
					flash_id["v"] = id
					Sfx.play("ui_click", -4.0, 1.18)
				Profiles.select(id)
				_refresh_main()
				refresh.call()
				if switched:
					err.add_theme_color_override("font_color", Color("7fe08a"))
					err.text = "✓ Profil aktif berganti ke \"%s\"." % Profiles.active_name(), 9)
			b.name = "Profile_" + id
			b.custom_minimum_size = Vector2(62, 26)
			if active:
				b.add_theme_color_override("font_color", UI.COL_ACCENT)
				active_btn = b

			# Animasi kilau emas singkat pada kartu profil yang baru dipilih
			if active and String(flash_id["v"]) == id:
				flash_id["v"] = ""
				card.modulate = Color(1.55, 1.38, 0.90, 1.0)
				var tw := create_tween()
				tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				tw.tween_property(card, "modulate", Color.WHITE, 0.42)

		var has_act := Profiles.has_active()
		var is_dev := has_act and Profiles.is_dev_profile()
		b_rename.disabled = (not has_act) or is_dev
		b_rename.tooltip_text = "Nama akun PERINTIS tidak dapat diubah." if is_dev else ""
		b_del.disabled = (not has_act) or is_dev
		b_del.text = "PERINTIS (permanen)" if is_dev else "Hapus profil aktif"
		b_del.tooltip_text = "Akun PERINTIS tidak dapat dihapus." if is_dev else ""
		b_back.text = "Kembali" if has_act else "Buat profil dulu"
		_refresh_main()
		if active_btn != null and page.visible:
			active_btn.grab_focus()

	var do_create := func():
		var e := Profiles.name_error(edit.text)
		if Profiles.profiles.size() >= Profiles.MAX_PROFILES:
			e = "Maksimal %d profil." % Profiles.MAX_PROFILES
		if e != "":
			err.add_theme_color_override("font_color", Color("ff8a8a"))
			err.text = e
			return
		Profiles.create(edit.text)
		edit.text = ""
		refresh.call()
		err.add_theme_color_override("font_color", Color("7fe08a"))
		err.text = "Profil \"%s\" dibuat & langsung aktif." % Profiles.active_name()

	b_create.pressed.connect(do_create)
	edit.text_submitted.connect(func(_t: String): do_create.call())
	b_rename.pressed.connect(func():
		if Profiles.is_dev_profile():
			err.add_theme_color_override("font_color", Color("ff8a8a"))
			err.text = "Nama akun PERINTIS tidak dapat diubah."
			return
		var e := Profiles.name_error(edit.text, Profiles.active_id)
		if not Profiles.has_active():
			e = "Belum ada profil aktif."
		if e != "":
			err.add_theme_color_override("font_color", Color("ff8a8a"))
			err.text = e
			return
		Profiles.rename(Profiles.active_id, edit.text)
		edit.text = ""
		refresh.call()
		err.add_theme_color_override("font_color", Color("7fe08a"))
		err.text = "Nama profil diubah menjadi \"%s\"." % Profiles.active_name())
	b_del.pressed.connect(func():
		if Profiles.is_dev_profile():
			err.add_theme_color_override("font_color", Color("ff8a8a"))
			err.text = "Akun PERINTIS tidak dapat dihapus."
			return
		if Profiles.has_active():
			_ask_delete_profile(refresh))
	b_back.pressed.connect(func():
		if Profiles.has_active():
			_show("main")
		else:
			err.add_theme_color_override("font_color", Color("ff8a8a"))
			err.text = "Buat profil dulu.")
	page.visibility_changed.connect(func():
		if page.visible:
			refresh.call())
	refresh.call()
	return page

## Hapus profil wajib mengetik ulang namanya (dialog konfirmasi berbingkai merah bahaya).
func _ask_delete_profile(on_done: Callable) -> void:
	if Profiles.is_dev_profile():
		return
	var nm := Profiles.active_name()
	var pid := Profiles.active_id
	var pdata: Dictionary = Profiles.peek(pid)
	var sk := String(pdata.get("skin", "chicken"))
	var cp_wave := Profiles.peek_campaign_wave(pid)
	var ach_n: int = (pdata.get("achievements", {}) as Dictionary).size()

	var overlay := Control.new()
	overlay.name = "Confirm"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.03, 0.84)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var vb := UI.panel(overlay, Vector2(396, 186))
	var pc := vb.get_parent().get_parent() as PanelContainer
	if pc != null:
		var dsb := UI._make_box(Color(0.065, 0.045, 0.062, 0.97), UI.COL_CRIMSON, 1, 3, 0, 0, 10)
		dsb.border_width_top = 2
		pc.add_theme_stylebox_override("panel", dsb)

	var hdr := UI.label(vb, "HAPUS PROFIL PERMANEN", 12, Color("ff6e76"))
	hdr.add_theme_font_override("font", UI.title_font())
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.divider(vb, Color(0.90, 0.26, 0.30, 0.55))

	# Pratinjau profil yang akan dihapus
	var pbox := PanelContainer.new()
	pbox.add_theme_stylebox_override("panel", UI._make_box(Color(0.11, 0.05, 0.065, 0.92), Color(0.65, 0.24, 0.28, 0.85), 1, 2, 7, 4))
	vb.add_child(pbox)
	var pinfo := VBoxContainer.new()
	pinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pinfo.add_theme_constant_override("separation", 1)
	pbox.add_child(pinfo)
	var pnm := UI.label(pinfo, nm, 11, UI.COL_ACCENT)
	pnm.add_theme_font_override("font", UI.title_font())
	var cp_str := ("Checkpoint Wave %d" % cp_wave) if cp_wave > 0 else "Belum ada simpanan"
	UI.label(pinfo, "%s  ·  ★ %d/%d Achievement  ·  %s" % [cp_str, ach_n, GameConfig.ACHIEVEMENTS.size(), Settings.skin_label(sk)], 8, Color("c8b4bc"))

	var l := UI.label(vb, "Checkpoint, statistik, & achievement akan hilang selamanya. Ketik ulang nama \"%s\" untuk memastikan:" % nm, 10, Color("e6dce0"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 368.0

	var edit := LineEdit.new()
	edit.name = "DeleteConfirmName"
	edit.placeholder_text = "Ketik: %s" % nm
	edit.max_length = Profiles.NAME_MAX
	edit.add_theme_font_size_override("font_size", 11)
	_style_line_edit(edit, UI.COL_CRIMSON)
	vb.add_child(edit)

	var status := UI.label(vb, "", 9, Color("ff8a8a"))
	status.custom_minimum_size.y = 11.0
	edit.text_changed.connect(func(txt: String):
		if txt.strip_edges().is_empty():
			status.text = ""
		elif txt.strip_edges().to_lower() == nm.to_lower():
			status.add_theme_color_override("font_color", Color("7fe08a"))
			status.text = "Nama cocok — klik Hapus untuk melanjutkan."
		else:
			status.add_theme_color_override("font_color", Color("ff8a8a"))
			status.text = "Nama belum cocok.")

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	vb.add_child(row)
	var do_del := func():
		if edit.text.strip_edges().to_lower() != nm.to_lower():
			status.add_theme_color_override("font_color", Color("ff6e76"))
			status.text = "Nama tidak cocok. Ketik persis: %s" % nm
			return
		Profiles.delete(Profiles.active_id)
		overlay.queue_free()
		on_done.call()
	var yes := UI.button(row, "Hapus", do_del, 12)
	yes.name = "Yes"
	yes.add_theme_font_override("font", UI.title_font())
	yes.add_theme_color_override("font_color", Color("ff8a90"))
	yes.custom_minimum_size.x = 120.0
	var no := UI.button(row, "Batal", func(): overlay.queue_free(), 12)
	no.name = "No"
	no.add_theme_font_override("font", UI.title_font())
	no.custom_minimum_size.x = 120.0
	edit.text_submitted.connect(func(_t: String): do_del.call())
	no.grab_focus()

# =============================== LEMARI ===============================
func _build_wardrobe_page(parent: Node) -> VBoxContainer:
	var page := _page(parent, "LEMARI (KOSTUM)")

	# Panggung pratinjau kostum aktif (animasi bernapas/idle halus)
	var stage := PanelContainer.new()
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ssb := UI._make_box(Color(0.075, 0.082, 0.125, 0.96), Color(0.95, 0.78, 0.38, 0.65), 1, 3, 8, 5)
	ssb.border_width_left = 3
	stage.add_theme_stylebox_override("panel", ssb)
	page.add_child(stage)
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 10)
	srow.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.add_child(srow)
	var pwrap := PanelContainer.new()
	pwrap.custom_minimum_size = Vector2(54, 54)
	pwrap.add_theme_stylebox_override("panel", UI._make_box(Color(0.036, 0.042, 0.072, 0.98), UI.COL_ACCENT, 1, 2, 4, 4))
	srow.add_child(pwrap)
	var pclip := Control.new()
	pclip.custom_minimum_size = Vector2(44, 44)
	pwrap.add_child(pclip)
	_wardrobe_preview = TextureRect.new()
	_wardrobe_preview.size = Vector2(44, 44)
	_wardrobe_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wardrobe_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_wardrobe_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pclip.add_child(_wardrobe_preview)
	var sinfo := VBoxContainer.new()
	sinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sinfo.add_theme_constant_override("separation", 2)
	srow.add_child(sinfo)
	var cur_hdr := UI.label(sinfo, "KOSTUM AKTIF", 8, Color("9aa8bd"))
	cur_hdr.add_theme_font_override("font", UI.title_font())
	var cur_nm := UI.label(sinfo, "", 13, UI.COL_ACCENT)
	cur_nm.add_theme_font_override("font", UI.title_font())
	var cur_note := UI.label(sinfo, "Murni tampilan (Mode Murka tetap Ayam Perang).", 8, Color("8a96aa"))
	cur_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# Galeri kartu kostum (2 kolom, scroll halus)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(396, 152)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(sc)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 8)
	sc.add_child(pad)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	pad.add_child(grid)

	var wref := {"fn": Callable()}
	var refresh := func():
		if (wref["fn"] as Callable).is_valid():
			(wref["fn"] as Callable).call()
	wref["fn"] = func():
		UI.clear(grid)
		var cur_sk := String(Settings.player_skin)
		_wardrobe_preview.texture = _skin_portrait_tex(cur_sk)
		_wardrobe_preview.modulate = Color.WHITE
		cur_nm.text = Settings.skin_label(cur_sk).to_upper()
		for sk_v in Settings.SKINS:
			var sk := String(sk_v)
			var open := Settings.skin_unlocked(sk)
			var active := (cur_sk == sk)
			var req := String(GameConfig.SKIN_UNLOCKS.get(sk, ""))
			var how := ""
			if req.begins_with("boss:"):
				how = "Kalahkan %s" % GameConfig.BOSS_NAMES.get(req.substr(5), req)
			elif req != "":
				how = "Ach: %s" % GameConfig.ACHIEVEMENTS[req].name

			var b := Button.new()
			b.name = "Skin_" + sk
			b.text = ""
			b.disabled = not open
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size = Vector2(186, 46)
			var sb_n := UI._make_box(
				Color(0.12, 0.105, 0.068, 0.96) if active else (Color(0.068, 0.078, 0.118, 0.94) if open else Color(0.048, 0.052, 0.080, 0.85)),
				UI.COL_ACCENT if active else (Color(0.28, 0.34, 0.48, 0.9) if open else Color(0.18, 0.20, 0.28, 0.7)),
				1, 2, 0, 0)
			if active:
				sb_n.border_width_left = 3
			var sb_hi := UI._make_box(Color(0.15, 0.14, 0.10, 0.98), UI.COL_ACCENT, 1, 2, 0, 0)
			sb_hi.border_width_left = 3
			b.add_theme_stylebox_override("normal", sb_n)
			b.add_theme_stylebox_override("hover", sb_hi)
			b.add_theme_stylebox_override("focus", sb_hi)
			b.add_theme_stylebox_override("disabled", sb_n)
			b.pressed.connect(func():
				Sfx.play("ui_click", -6.0, 1.05)
				Settings.set_player_skin(sk)
				refresh.call())
			grid.add_child(b)

			var m := MarginContainer.new()
			m.set_anchors_preset(Control.PRESET_FULL_RECT)
			m.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for side in ["left", "right", "top", "bottom"]:
				m.add_theme_constant_override("margin_" + side, 5)
			b.add_child(m)
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 6)
			h.alignment = BoxContainer.ALIGNMENT_CENTER
			h.mouse_filter = Control.MOUSE_FILTER_IGNORE
			m.add_child(h)

			var icf := PanelContainer.new()
			icf.custom_minimum_size = Vector2(34, 34)
			icf.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icf.add_theme_stylebox_override("panel", UI._make_box(Color(0.032, 0.036, 0.064, 0.98), UI.COL_ACCENT if active else Color(0.26, 0.30, 0.42, 0.8), 1, 2, 2, 2))
			h.add_child(icf)
			var ic := TextureRect.new()
			ic.texture = _skin_portrait_tex(sk)
			ic.modulate = Color.WHITE if open else Color(0.06, 0.07, 0.10, 0.92)
			ic.custom_minimum_size = Vector2(28, 28)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icf.add_child(ic)

			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_theme_constant_override("separation", 1)
			col.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_child(col)
			var nl := UI.label(col, Settings.skin_label(sk) if open else "??? (Terkunci)", 9, UI.COL_ACCENT if active else (Color("eef3fb") if open else Color("778399")))
			nl.add_theme_font_override("font", UI.title_font())
			nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sl := UI.label(col, "DIPAKAI" if active else ("Klik untuk pakai" if open else how), 7, Color("7fe08a") if active else (Color("8a98ae") if open else Color("d48890")))
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.divider(page)
	_btn(page, "Kembali", func(): _show("collection"))
	page.visibility_changed.connect(func():
		if page.visible:
			refresh.call())
	refresh.call()
	return page

# =============================== LATIHAN BOSS ===============================
func _build_practice_page(parent: Node) -> VBoxContainer:
	var page := _page(parent, "LATIHAN BOSS")
	var sub := UI.label(page, "Tantang ulang boss yang sudah dikalahkan · Perlengkapan penuh · Catat waktu terbaik.", 8, Color("9aa8bd"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# Pemilih tingkat kesulitan bergaya tab warna
	var diffs := HBoxContainer.new()
	diffs.alignment = BoxContainer.ALIGNMENT_CENTER
	diffs.add_theme_constant_override("separation", 6)
	page.add_child(diffs)
	var diff_btns := {}

	# Galeri 5x2 potret semua 10 boss (terlihat sekaligus tanpa scroll!)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	page.add_child(grid)

	var refresh := func(): pass
	refresh = func():
		for dk in diff_btns:
			PAGES._style_diff_btn(diff_btns[dk], String(dk), String(dk) == String(_practice_state.diff))
		UI.clear(grid)
		for id_v in GameConfig.BOSS_ORDER + [GameConfig.FINAL_BOSS.id]:
			var id := String(id_v)
			var open := Profiles.boss_defeated(id)
			var rec: Dictionary = Profiles.boss_record(id) if open else {}
			var best := float(rec.get("best_time", 0.0))
			var nohit := bool(rec.get("nohit", false))
			var wnum := Progress.practice_wave(id)

			var b := Button.new()
			b.name = "Practice_" + id
			b.text = ""
			b.disabled = not open
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size = Vector2(74, 82)
			var sb_n := UI._make_box(
				Color(0.088, 0.095, 0.138, 0.96) if open else Color(0.048, 0.052, 0.082, 0.86),
				Color("65e88c") if nohit else (Color(0.95, 0.78, 0.38, 0.58) if open else Color(0.18, 0.20, 0.28, 0.72)),
				1, 2, 0, 0)
			if open:
				sb_n.border_width_top = 2
			var sb_hi := UI._make_box(Color(0.16, 0.14, 0.09, 0.98), UI.COL_ACCENT, 1, 2, 0, 0)
			sb_hi.border_width_top = 2
			b.add_theme_stylebox_override("normal", sb_n)
			b.add_theme_stylebox_override("hover", sb_hi)
			b.add_theme_stylebox_override("focus", sb_hi)
			b.add_theme_stylebox_override("disabled", sb_n)
			b.pressed.connect(func():
				Sfx.play("ui_click", -5.0, 1.0)
				Progress.start_practice(id, String(_practice_state.diff))
				get_tree().change_scene_to_file(ARENA))
			grid.add_child(b)

			var m := MarginContainer.new()
			m.set_anchors_preset(Control.PRESET_FULL_RECT)
			m.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for side in ["left", "right", "top", "bottom"]:
				m.add_theme_constant_override("margin_" + side, 3)
			b.add_child(m)

			var v := VBoxContainer.new()
			v.alignment = BoxContainer.ALIGNMENT_CENTER
			v.add_theme_constant_override("separation", 2)
			v.mouse_filter = Control.MOUSE_FILTER_IGNORE
			m.add_child(v)

			# Baris atas mini: nomor wave + centang tanpa hit
			var top := HBoxContainer.new()
			top.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(top)
			var wl := UI.label(top, "FINAL" if id == String(GameConfig.FINAL_BOSS.id) else "W%d" % wnum, 7, Color("9aa8bd") if open else Color("586278"))
			wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			wl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if nohit:
				var ck := TextureRect.new()
				ck.texture = PAGES._px_icon("check")
				ck.custom_minimum_size = Vector2(8, 8)
				ck.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ck.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				ck.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				ck.mouse_filter = Control.MOUSE_FILTER_IGNORE
				top.add_child(ck)

			# Potret boss (siluet gelap bila belum dikalahkan)
			var cc := CenterContainer.new()
			cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(cc)
			var pf := PanelContainer.new()
			pf.custom_minimum_size = Vector2(40, 40)
			pf.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pf.add_theme_stylebox_override("panel", UI._make_box(
				Color(0.032, 0.036, 0.062, 0.98),
				UI.COL_ACCENT if open else Color(0.22, 0.26, 0.36, 0.7), 1, 2, 2, 2))
			cc.add_child(pf)
			var pic := TextureRect.new()
			pic.texture = UI.boss_portrait_tex(id)
			pic.modulate = Color.WHITE if open else Color(0.05, 0.06, 0.10, 0.94)
			pic.custom_minimum_size = Vector2(36, 36)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pf.add_child(pic)

			# Nama boss
			var nm := UI.label(v, String(GameConfig.BOSS_NAMES[id]) if open else "???", 8, UI.COL_ACCENT if open else Color("667288"))
			nm.add_theme_font_override("font", UI.title_font())
			nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nm.clip_text = true
			nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			nm.mouse_filter = Control.MOUSE_FILTER_IGNORE

			# Waktu terbaik di bawah potret
			var bt_txt := (PAGES.fmt_time(best) if best > 0.0 else "Siap!") if open else "Terkunci"
			var bt_col := Color("6ee8ff") if (open and best > 0.0) else (Color("7fe08a") if open else Color("586278"))
			var bl := UI.label(v, bt_txt, 7, bt_col)
			bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			bl.mouse_filter = Control.MOUSE_FILTER_IGNORE

	for d in GameConfig.DIFFICULTY_ORDER:
		var dd := String(d)
		var db := UI.button(diffs, PAGES.diff_short(dd), func():
			_practice_state.diff = dd
			refresh.call(), 9)
		db.add_theme_font_override("font", UI.title_font())
		db.custom_minimum_size.x = 84.0
		diff_btns[dd] = db
	UI.divider(page)
	_btn(page, "Kembali", func(): _show("collection"))
	page.visibility_changed.connect(func():
		if page.visible:
			refresh.call())
	refresh.call()
	return page

# =============================== ENDLESS ===============================
func _make_lock_tex() -> ImageTexture:
	var rows := [
		"....xxxxxx....",
		"...xssssssx...",
		"..xsxx..xxsx..",
		"..xsx....xsx..",
		"..xsx....xsx..",
		".xxxxxxxxxxxx.",
		".xGGggggggggx.",
		".xGggxxxxggyx.",
		".xgggxrrxggyx.",
		".xggggxxggyyx.",
		".xgggxrrxgyyx.",
		".xgggggggyyyx.",
		".xyyyyyyyyyyx.",
		"..xxxxxxxxxx..",
	]
	var pal := {
		"x": Color("0b0c12"), "s": Color("b8c4d8"),
		"G": Color("fff4c4"), "g": Color("ffd36b"), "y": Color("b87b22"), "r": Color("e6424c"),
	}
	return PAGES._build_px(rows, pal)

func _build_endless_page(parent: Node) -> VBoxContainer:
	var page := _page(parent, "MODE ENDLESS")
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	page.add_child(body)
	var lock_tex := _make_lock_tex()
	var refresh := func(): pass
	refresh = func():
		UI.clear(body)
		if not Profiles.endless_unlocked():
			var lcard := PanelContainer.new()
			lcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var lsb := UI._make_box(Color(0.082, 0.045, 0.056, 0.96), UI.COL_CRIMSON, 1, 3, 12, 12)
			lsb.border_width_top = 3
			lcard.add_theme_stylebox_override("panel", lsb)
			body.add_child(lcard)
			var lv := VBoxContainer.new()
			lv.alignment = BoxContainer.ALIGNMENT_CENTER
			lv.add_theme_constant_override("separation", 6)
			lcard.add_child(lv)
			var ic_row := HBoxContainer.new()
			ic_row.alignment = BoxContainer.ALIGNMENT_CENTER
			ic_row.add_theme_constant_override("separation", 12)
			lv.add_child(ic_row)
			PAGES._icon_frame(ic_row, lock_tex, 46.0, UI.COL_ACCENT)
			PAGES._icon_frame(ic_row, UI.boss_portrait_tex("queen"), 46.0, UI.COL_CRIMSON, Color(0.72, 0.68, 0.78))
			var lt := UI.label(lv, "MODE ENDLESS TERKUNCI", 13, Color("ff767e"))
			lt.add_theme_font_override("font", UI.title_font())
			lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var ld := UI.label(lv, "Kalahkan boss Wave %d (%s) di Mode Kampanye untuk membuka arena bertahan hidup tanpa akhir." % [int(GameConfig.ENDLESS.unlock_boss_wave), String(GameConfig.BOSS_NAMES.get(GameConfig.BOSS_ORDER[int(float(GameConfig.ENDLESS.unlock_boss_wave) / 5.0) - 1], "boss"))], 10, Color("dce4f2"))
			ld.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ld.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			ld.custom_minimum_size.x = 360.0
			return

		# Banner atas Endless (aturan singkat + rekor pribadi)
		var hero := PanelContainer.new()
		hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var hsb := UI._make_box(Color(0.11, 0.072, 0.045, 0.96), Color("ff9340"), 1, 3, 8, 6)
		hsb.border_width_left = 3
		hero.add_theme_stylebox_override("panel", hsb)
		body.add_child(hero)
		var hrow := HBoxContainer.new()
		hrow.add_theme_constant_override("separation", 8)
		hrow.alignment = BoxContainer.ALIGNMENT_CENTER
		hero.add_child(hrow)
		PAGES._icon_frame(hrow, PAGES._px_icon("endless"), 32.0, Color("ff9340"))
		var hcol := VBoxContainer.new()
		hcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hcol.add_theme_constant_override("separation", 2)
		hrow.add_child(hcol)
		var pills := HBoxContainer.new()
		pills.add_theme_constant_override("separation", 4)
		hcol.add_child(pills)
		PAGES._pill(pills, "1 NYAWA", Color("ff7a82"), Color(0.18, 0.06, 0.08, 0.95), Color("e6424c"), 7)
		PAGES._pill(pills, "BOSS ACAK / 5W", Color("ff9340"), Color(0.18, 0.10, 0.04, 0.95), Color("ff9340"), 7)
		PAGES._pill(pills, "MERCHANT BUKA", Color("7fe08a"), Color(0.06, 0.14, 0.09, 0.95), Color("57d67a"), 7)
		var best_w := int(Profiles.stat("endless_best_wave"))
		var best_s := int(Profiles.stat("endless_best_score"))
		UI.label(hcol, "Rekor pribadi: Wave %d  ·  Skor %d" % [best_w, best_s], 9, Color("ffe5b4"))

		if Progress.has_endless_save():
			var d := Progress.endless_save_info()
			var cont := _btn(body, "LANJUTKAN RUN  (Wave %d · Skor %d · %s)" % [int(d.get("next_wave", 1)), int(d.get("score", 0)),
				PAGES.diff_short(String(d.get("difficulty", "normal")))], func():
				if Progress.continue_endless():
					get_tree().change_scene_to_file(ARENA), 10)
			var csb := UI._make_box(Color(0.20, 0.13, 0.04, 0.98), UI.COL_ACCENT, 1, 2, 10, 5)
			csb.border_width_left = 3
			cont.add_theme_stylebox_override("normal", csb)
			cont.add_theme_color_override("font_color", UI.COL_ACCENT)

		var nh := UI.label(body, "MULAI RUN BARU" + ("  (run tersimpan akan dihapus)" if Progress.has_endless_save() else ""), 9, UI.COL_ACCENT)
		nh.add_theme_font_override("font", UI.title_font())
		for d in GameConfig.DIFFICULTY_ORDER:
			var diff_id := String(d)
			var dcol := Color("7fe08a") if diff_id == "easy" else (Color("ff7a82") if diff_id == "hard" else UI.COL_ACCENT)
			var b := _btn(body, "%s  —  %s" % [PAGES.diff_short(diff_id), GameConfig.DIFFICULTY[diff_id].name], func():
				Progress.delete_endless()
				Progress.new_endless(diff_id)
				get_tree().change_scene_to_file(ARENA), 10)
			b.name = "Endless_" + diff_id
			b.add_theme_color_override("font_color", dcol)
	UI.divider(page)
	_btn(page, "Kembali", func(): _show("main"))
	page.visibility_changed.connect(func():
		if page.visible:
			refresh.call())
	refresh.call()
	return page
