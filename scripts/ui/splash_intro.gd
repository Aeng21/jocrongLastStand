extends Control
## Layar pembuka (boot intro) ala game aksi klasik PC:
## 1) MADE WITH GODOT  ->  2) A GAME BY MAKSHUR (ikon ayam ngoding)  ->  3) JOCRONG: LAST STAND + bar MEMUAT...
## Bisa dilewati kapan saja: [SPASI / ENTER / KLIK] = slide berikutnya, [ESC] = langsung ke Main Menu.

const UI := preload("res://scripts/ui/ui_util.gd")
const SpriteLib := preload("res://scripts/components/sprite_lib.gd")
const MAIN_MENU_PATH := "res://scenes/ui/main_menu.tscn"
const LOGO_TEX := preload("res://assets/visuals/ui/logo.png")
const MAKER_TEX := preload("res://assets/visuals/ui/maker_logo.png")
const GODOT_TEX := preload("res://assets/visuals/ui/godot_logo.png")

enum Stage { GODOT, MAKER, TITLE_LOAD, DONE }

var _stage := Stage.GODOT
var _stage_t := 0.0
var _load_progress := 0.0
var _load_ready := false
var _exiting := false
var _packed_menu: PackedScene = null

var _slide_godot: Control
var _slide_maker: Control
var _slide_title: Control
var _maker_img: TextureRect
var _maker_base_y := 0.0
var _title_logo: TextureRect
var _title_glow: TextureRect
var _bar_fill: ColorRect
var _bar_tip: ColorRect
var _bar_w := 236.0
var _load_lbl: Label
var _fade: ColorRect
var _skip_hint: Label

const DUR_GODOT := 3.00
const DUR_MAKER := 3.50
const DUR_LOAD_MIN := 2.80


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ResourceLoader.load_threaded_request(MAIN_MENU_PATH)

	# Latar hitam sinematik
	var bg := ColorRect.new()
	bg.color = Color(0.014, 0.013, 0.022, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_build_godot_slide()
	_build_maker_slide()
	_build_title_load_slide()

	_skip_hint = UI.label(self, "[SPASI / KLIK] LANJUT   •   [ESC] LEWATI", 8, Color(0.76, 0.73, 0.68, 0.55))
	_skip_hint.add_theme_font_override("font", UI.title_font())
	_skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skip_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_skip_hint.position = Vector2(0.0, 338.0)
	_skip_hint.size = Vector2(640.0, 16.0)

	_fade = ColorRect.new()
	_fade.color = Color(0.01, 0.01, 0.018, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)

	_enter_stage(Stage.GODOT)


func _make_radial_glow(col_in: Color, col_mid: Color, col_out: Color, pos: Vector2, sz: Vector2) -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([col_in, col_mid, col_out])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 96
	gt.height = 96
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var r := TextureRect.new()
	r.texture = gt
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = pos
	r.size = sz
	return r


func _build_godot_slide() -> void:
	_slide_godot = Control.new()
	_slide_godot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_slide_godot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slide_godot.visible = false
	add_child(_slide_godot)

	var glow := _make_radial_glow(
		Color(0.28, 0.55, 0.78, 0.24),
		Color(0.18, 0.36, 0.55, 0.08),
		Color(0.10, 0.20, 0.32, 0.0),
		Vector2(210, 62), Vector2(220, 220)
	)
	_slide_godot.add_child(glow)

	var icon := TextureRect.new()
	icon.texture = GODOT_TEX
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size = Vector2(68, 65)
	icon.position = Vector2(320 - 34, 110)
	_slide_godot.add_child(icon)

	var sub := UI.label(_slide_godot, "MADE WITH", 9, Color("8da8c4"))
	sub.add_theme_font_override("font", UI.title_font())
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 184)
	sub.size = Vector2(640, 16)

	var title := UI.label(_slide_godot, "GODOT ENGINE", 17, Color("edf5ff"))
	title.add_theme_font_override("font", UI.title_font())
	title.add_theme_color_override("font_outline_color", Color(0.02, 0.06, 0.12, 0.95))
	title.add_theme_constant_override("outline_size", 4)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 199)
	title.size = Vector2(640, 26)


func _build_maker_slide() -> void:
	_slide_maker = Control.new()
	_slide_maker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_slide_maker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slide_maker.visible = false
	add_child(_slide_maker)

	# Sorot lampu hangat di belakang ayam ngoding agar siluet laptop & meja hitam tetap jelas di layar gelap
	var glow := _make_radial_glow(
		Color(0.86, 0.80, 0.72, 0.42),
		Color(0.42, 0.34, 0.32, 0.16),
		Color(0.10, 0.08, 0.12, 0.0),
		Vector2(195, 38), Vector2(250, 220)
	)
	_slide_maker.add_child(glow)

	var img := TextureRect.new()
	img.texture = MAKER_TEX
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mw := 152.0
	var mh := roundf(mw * (float(MAKER_TEX.get_height()) / float(MAKER_TEX.get_width())))
	img.size = Vector2(mw, mh)
	img.position = Vector2(roundf(320.0 - mw * 0.5), 76.0)
	_slide_maker.add_child(img)
	_maker_img = img
	_maker_base_y = img.position.y

	var sub := UI.label(_slide_maker, "A GAME BY", 9, Color("d9b87a"))
	sub.add_theme_font_override("font", UI.title_font())
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 212)
	sub.size = Vector2(640, 16)

	# Garis aksen merah kiri-kanan mengapit nama MAKSHUR
	var line_l := ColorRect.new()
	line_l.color = Color("b82c32")
	line_l.position = Vector2(188, 240)
	line_l.size = Vector2(56, 2)
	_slide_maker.add_child(line_l)

	var line_r := ColorRect.new()
	line_r.color = Color("b82c32")
	line_r.position = Vector2(396, 240)
	line_r.size = Vector2(56, 2)
	_slide_maker.add_child(line_r)

	var name_lbl := UI.label(_slide_maker, "MAKSHUR", 21, Color("fff3d6"))
	name_lbl.add_theme_font_override("font", UI.title_font())
	name_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.01, 0.02, 0.98))
	name_lbl.add_theme_constant_override("outline_size", 5)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.position = Vector2(0, 227)
	name_lbl.size = Vector2(640, 32)


func _build_title_load_slide() -> void:
	_slide_title = Control.new()
	_slide_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_slide_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slide_title.visible = false
	add_child(_slide_title)

	var logo_sz := LOGO_TEX.get_size() * 0.285
	var logo_pos := Vector2(roundf(320.0 - logo_sz.x * 0.5), 74.0)

	_title_glow = _make_radial_glow(
		Color(0.95, 0.14, 0.10, 0.56),
		Color(0.72, 0.08, 0.06, 0.20),
		Color(0.40, 0.03, 0.03, 0.0),
		Vector2(logo_pos.x + logo_sz.x * 0.28, logo_pos.y - 16.0),
		Vector2(logo_sz.x * 0.44, logo_sz.y * 1.15)
	)
	_slide_title.add_child(_title_glow)

	_title_logo = TextureRect.new()
	_title_logo.texture = LOGO_TEX
	_title_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_title_logo.stretch_mode = TextureRect.STRETCH_SCALE
	_title_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_title_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_logo.size = logo_sz
	_title_logo.position = logo_pos
	_title_logo.pivot_offset = logo_sz * 0.5
	_slide_title.add_child(_title_logo)

	# Area bar MEMUAT... bergaya batu + crimson
	var bar_x := roundf(320.0 - _bar_w * 0.5)
	var bar_y := 252.0

	_load_lbl = UI.label(_slide_title, "MEMUAT...  0%", 10, Color("e8dfd0"))
	_load_lbl.add_theme_font_override("font", UI.title_font())
	_load_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.01, 0.01, 0.98))
	_load_lbl.add_theme_constant_override("outline_size", 3)
	_load_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_load_lbl.position = Vector2(0, bar_y - 19.0)
	_load_lbl.size = Vector2(640, 18)

	var frame := Panel.new()
	frame.position = Vector2(bar_x - 3.0, bar_y - 3.0)
	frame.size = Vector2(_bar_w + 6.0, 16.0)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", UI._make_box(Color("110f17"), Color("5c5563"), 2, 1, 0, 0))
	_slide_title.add_child(frame)

	var track := ColorRect.new()
	track.color = Color("1b1620")
	track.position = Vector2(bar_x, bar_y)
	track.size = Vector2(_bar_w, 10.0)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slide_title.add_child(track)

	_bar_fill = ColorRect.new()
	_bar_fill.color = Color("d9292e")
	_bar_fill.position = Vector2(bar_x, bar_y)
	_bar_fill.size = Vector2(0.0, 10.0)
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slide_title.add_child(_bar_fill)

	# Kilau bagian atas isi bar agar terasa berdimensi
	var bar_hi := ColorRect.new()
	bar_hi.color = Color(1.0, 0.58, 0.42, 0.45)
	bar_hi.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar_hi.offset_bottom = 3.0
	bar_hi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_fill.add_child(bar_hi)

	_bar_tip = ColorRect.new()
	_bar_tip.color = Color("ffd36b")
	_bar_tip.position = Vector2(bar_x, bar_y)
	_bar_tip.size = Vector2(3.0, 10.0)
	_bar_tip.visible = false
	_bar_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slide_title.add_child(_bar_tip)


func _enter_stage(next: Stage) -> void:
	_stage = next
	_stage_t = 0.0
	_slide_godot.visible = (next == Stage.GODOT)
	_slide_maker.visible = (next == Stage.MAKER)
	_slide_title.visible = (next == Stage.TITLE_LOAD)
	if is_instance_valid(_skip_hint):
		_skip_hint.visible = (next == Stage.GODOT or next == Stage.MAKER)

	if next == Stage.GODOT:
		_slide_godot.modulate.a = 0.0
	elif next == Stage.MAKER:
		_slide_maker.modulate.a = 0.0
		Sfx.play("parry", -18.0, 0.65)
	elif next == Stage.TITLE_LOAD:
		_slide_title.modulate.a = 0.0
		_load_progress = 0.0
		_title_logo.scale = Vector2(1.06, 1.06)
		Sfx.play("wave", -14.0, 0.78)
	elif next == Stage.DONE:
		_finish_to_menu()


func _poll_main_menu_load() -> float:
	if _load_ready:
		return 1.0
	var prog := []
	var st := ResourceLoader.load_threaded_get_status(MAIN_MENU_PATH, prog)
	if st == ResourceLoader.THREAD_LOAD_LOADED:
		_packed_menu = ResourceLoader.load_threaded_get(MAIN_MENU_PATH) as PackedScene
		_load_ready = true
		return 1.0
	if st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_load_ready = true
		return 1.0
	return float(prog[0]) if prog.size() > 0 else 0.3


func _process(delta: float) -> void:
	if _exiting:
		return
	_stage_t += delta
	var real_p := _poll_main_menu_load()
	var tex_p := SpriteLib.warmup_step(3 if _stage != Stage.TITLE_LOAD else 6)

	match _stage:
		Stage.GODOT:
			var a := _slide_alpha(_stage_t, 0.50, DUR_GODOT - 1.00, 0.50)
			_slide_godot.modulate.a = a
			if _stage_t >= DUR_GODOT:
				_enter_stage(Stage.MAKER)

		Stage.MAKER:
			var a := _slide_alpha(_stage_t, 0.55, DUR_MAKER - 1.10, 0.55)
			_slide_maker.modulate.a = a
			if is_instance_valid(_maker_img):
				# Gerakan mengetik halus pada ikon ayam di depan laptop
				_maker_img.position.y = _maker_base_y + sin(_stage_t * 7.5) * 1.6
			if _stage_t >= DUR_MAKER:
				_enter_stage(Stage.TITLE_LOAD)

		Stage.TITLE_LOAD:
			_slide_title.modulate.a = clampf(_stage_t / 0.45, 0.0, 1.0)
			var sc := lerpf(1.06, 1.0, clampf(_stage_t / 0.55, 0.0, 1.0))
			_title_logo.scale = Vector2(sc, sc)
			if is_instance_valid(_title_glow):
				_title_glow.modulate.a = 0.45 + 0.30 * (0.5 + 0.5 * sin(_stage_t * 3.8))

			# Gabungkan progres loader asli & warmup tekstur agar bar mengisi rapi dan tanpa stutter di arena
			var time_p := clampf(_stage_t / DUR_LOAD_MIN, 0.0, 1.0)
			var asset_p := minf(real_p, tex_p)
			var target_p := minf(asset_p, ease(time_p, 0.65))
			_load_progress = maxf(_load_progress, target_p)
			var fill_w := roundf(_bar_w * _load_progress)
			_bar_fill.size.x = fill_w
			_bar_tip.visible = fill_w > 3.0 and fill_w < _bar_w
			_bar_tip.position.x = _bar_fill.position.x + fill_w - 3.0
			var pct := int(roundf(_load_progress * 100.0))
			_load_lbl.text = "SIAP!" if pct >= 100 else ("MEMUAT...  %d%%" % pct)

			if _load_ready and tex_p >= 1.0 and _stage_t >= DUR_LOAD_MIN + 0.35:
				_enter_stage(Stage.DONE)


func _slide_alpha(t: float, fade_in: float, hold: float, fade_out: float) -> float:
	if t < fade_in:
		return clampf(t / maxf(fade_in, 0.01), 0.0, 1.0)
	if t < fade_in + hold:
		return 1.0
	return clampf(1.0 - (t - fade_in - hold) / maxf(fade_out, 0.01), 0.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if _exiting or _stage == Stage.TITLE_LOAD or _stage == Stage.DONE:
		return
	var advance := false
	var skip_intro := false
	if event is InputEventKey and event.pressed and not event.echo:
		var code: Key = event.physical_keycode
		if code == KEY_ESCAPE:
			skip_intro = true
		elif code == KEY_SPACE or code == KEY_ENTER or code == KEY_KP_ENTER:
			advance = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance = true

	if skip_intro:
		get_viewport().set_input_as_handled()
		_enter_stage(Stage.TITLE_LOAD)
	elif advance:
		get_viewport().set_input_as_handled()
		match _stage:
			Stage.GODOT:
				_enter_stage(Stage.MAKER)
			Stage.MAKER:
				_enter_stage(Stage.TITLE_LOAD)


func _finish_to_menu() -> void:
	if _exiting:
		return
	_exiting = true
	_skip_hint.visible = false
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.28).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if _packed_menu != null:
			get_tree().change_scene_to_packed(_packed_menu)
		else:
			get_tree().change_scene_to_file(MAIN_MENU_PATH)
	)
