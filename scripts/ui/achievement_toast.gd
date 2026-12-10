extends CanvasLayer
## Toast achievement di pojok kanan atas: antre otomatis, geser masuk halus, ikon achievement 24x24,
## dan efek kilau emas menyapu panel. Juga dipakai show_text() untuk pemberitahuan kostum/mode terbuka.

const UI := preload("res://scripts/ui/ui_util.gd")
const PAGES := preload("res://scripts/ui/menu_pages.gd")
const SpriteLib := preload("res://scripts/components/sprite_lib.gd")
const SHOW_TIME := 3.4
const TARGET_X := 392.0
const START_X := 648.0

var _queue: Array[String] = []
var _box: PanelContainer
var _icon: TextureRect
var _icon_frame: PanelContainer
var _title: Label
var _name: Label
var _sub: Label
var _sheen: ColorRect
var _left := 0.0
var _elapsed := 0.0

func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_box = PanelContainer.new()
	_box.name = "AchievementToast"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.clip_contents = true
	var sb := UI._make_box(Color(0.052, 0.058, 0.095, 0.96), UI.COL_ACCENT, 1, 3, 7, 5, 8)
	sb.border_width_left = 3
	sb.border_width_top = 2
	_box.add_theme_stylebox_override("panel", sb)
	_box.position = Vector2(START_X, 32.0)
	_box.custom_minimum_size = Vector2(240.0, 44.0)
	add_child(_box)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(h)

	_icon_frame = PanelContainer.new()
	_icon_frame.custom_minimum_size = Vector2(38, 38)
	_icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_frame.add_theme_stylebox_override("panel", UI._make_box(Color(0.036, 0.042, 0.072, 0.98), UI.COL_ACCENT, 1, 2, 2, 2))
	h.add_child(_icon_frame)

	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(32, 32)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_frame.add_child(_icon)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 1)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(vb)

	_title = UI.label(vb, "ACHIEVEMENT TERBUKA", 8, UI.COL_ACCENT)
	_title.add_theme_font_override("font", UI.title_font())
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name = UI.label(vb, "", 10, Color("fff6e0"))
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub = UI.label(vb, "", 8, Color("c9a0ff"))
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub.visible = false

	# Kilau emas tipis menyapu toast saat muncul
	_sheen = ColorRect.new()
	_sheen.color = Color(1.0, 0.92, 0.58, 0.24)
	_sheen.custom_minimum_size = Vector2(28, 60)
	_sheen.size = Vector2(28, 60)
	_sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheen.visible = false
	_box.add_child(_sheen)
	_box.visible = false

func show_achievement(id: String) -> void:
	_queue.append(id)

## Pemberitahuan bebas (mis. kostum terbuka, Endless terbuka).
func show_text(text: String) -> void:
	_queue.append("@" + text)

func current_text() -> String:
	return _name.text if _box.visible else ""

func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		_elapsed += delta
		# Geser masuk (0..0.28 dtk)
		if _elapsed < 0.28:
			var k := 1.0 - pow(1.0 - _elapsed / 0.28, 3.0)
			_box.position.x = lerpf(START_X, TARGET_X, k)
			_box.modulate.a = clampf(_elapsed / 0.14, 0.0, 1.0)
		elif _left < 0.34:
			var out_k := 1.0 - clampf(_left / 0.34, 0.0, 1.0)
			_box.position.x = lerpf(TARGET_X, TARGET_X + 26.0, out_k * out_k)
			_box.modulate.a = clampf(_left / 0.34, 0.0, 1.0)
		else:
			_box.position.x = TARGET_X
			_box.modulate.a = 1.0
		# Efek sapuan kilau emas (0.18..0.80 dtk)
		if _elapsed >= 0.18 and _elapsed <= 0.80:
			var sk := (_elapsed - 0.18) / 0.62
			_sheen.visible = true
			_sheen.position = Vector2(lerpf(-36.0, 260.0, sk), -6.0)
			_sheen.color.a = sin(sk * PI) * 0.28
		else:
			_sheen.visible = false
		if _left <= 0.0:
			_box.visible = false
		return

	if _queue.is_empty():
		return
	var id: String = _queue.pop_front()
	_sub.visible = false
	_sub.text = ""
	if id.begins_with("@"):
		_title.text = "TERBUKA!"
		_name.text = id.substr(1)
		_icon.texture = PAGES._px_icon("crown")
	else:
		var a: Dictionary = GameConfig.ACHIEVEMENTS.get(id, {})
		_title.text = "ACHIEVEMENT TERBUKA"
		_name.text = String(a.get("name", id))
		if a.has("reward"):
			_sub.text = "Hadiah: " + String(a.reward)
			_sub.add_theme_color_override("font_color", Color("7fe08a"))
			_sub.visible = true
		elif a.has("title"):
			_sub.text = "Gelar: «%s»" % String(a.title)
			_sub.add_theme_color_override("font_color", Color("d4b2ff"))
			_sub.visible = true
		var atex := SpriteLib.get_tex("res://assets/visuals/ui/achievements/%s.png" % id)
		_icon.texture = atex if atex != null else PAGES._px_icon("trophy")
	_box.position = Vector2(START_X, 32.0)
	_box.visible = true
	_box.modulate.a = 0.0
	_elapsed = 0.0
	_left = SHOW_TIME
