extends CanvasLayer
## Layar pilih perk setelah boss: 3 kartu bergambar, pilih 1 (game dijeda). Kartu yang ditawarkan
## sudah disimpan di checkpoint, jadi keluar-masuk game tidak bisa mengacak ulang.

signal chosen(id: String)

const UI := preload("res://scripts/ui/ui_util.gd")
const SpriteLib := preload("res://scripts/components/sprite_lib.gd")

const PERK_CAT_COL := {
	"parry_reload": Color("6ee8ff"), "riposte": Color("6ee8ff"), "steel_shield": Color("7bb8ff"),
	"ember_dash": Color("ff8c3a"), "swift_dash": Color("6ee8ff"),
	"vampire_knife": Color("ff5c6a"), "fury_stack": Color("ff5a3a"), "fury_long": Color("ff5a3a"),
	"demolition": Color("ff9e44"), "eagle_eye": Color("ffd36b"), "executioner": Color("ff5c6a"),
	"quick_hands": Color("ffd36b"), "deep_pockets": Color("7fe08a"), "second_wind": Color("ff7a88"),
	"scavenger": Color("7fe08a"), "discount": Color("ffd36b"),
}

var _cards: Array[Button] = []
var _picking := false

func _ready() -> void:
	layer = 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "PerkSelect"
	add_to_group("perk_select")
	get_tree().paused = true

	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.05, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var vb := UI.panel(self, Vector2(580, 276))
	var pc := vb.get_parent().get_parent() as PanelContainer
	if pc != null:
		var psb := UI._make_box(Color(0.052, 0.058, 0.094, 0.97), Color(0.95, 0.78, 0.38, 0.75), 1, 3, 0, 0, 10)
		psb.border_width_top = 3
		pc.add_theme_stylebox_override("panel", psb)

	var t := UI.label(vb, "PILIH SATU PERK", 16, UI.COL_ACCENT)
	t.add_theme_font_override("font", UI.title_font())
	t.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.02, 0.95))
	t.add_theme_constant_override("outline_size", 3)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := UI.label(vb, "Efek pasif aktif hingga run selesai · Pilihan tidak dapat diubah", 9, Color("9aa8bd"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.divider(vb, Color(1.0, 0.82, 0.42, 0.48))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row)

	for idx in Progress.perk_offer.size():
		var id := String(Progress.perk_offer[idx])
		var card := _make_perk_card(row, id)
		_cards.append(card)
		# Animasi masuk bertahap per kartu (tetap jalan saat paused)
		card.modulate.a = 0.0
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_interval(float(idx) * 0.07)
		tw.tween_property(card, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if not Progress.perks.is_empty():
		var own_row := HBoxContainer.new()
		own_row.alignment = BoxContainer.ALIGNMENT_CENTER
		own_row.add_theme_constant_override("separation", 4)
		vb.add_child(own_row)
		UI.label(own_row, "Dimiliki:", 8, Color("8a96aa"))
		for pid in Progress.perks:
			var ptex := SpriteLib.get_tex("res://assets/visuals/ui/perks/%s.png" % String(pid))
			var pf := PanelContainer.new()
			pf.custom_minimum_size = Vector2(18, 18)
			pf.add_theme_stylebox_override("panel", UI._make_box(Color(0.04, 0.05, 0.08, 0.96), Color(0.85, 0.70, 0.34, 0.7), 1, 2, 1, 1))
			own_row.add_child(pf)
			var pi := TextureRect.new()
			pi.texture = ptex
			pi.custom_minimum_size = Vector2(14, 14)
			pi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pf.add_child(pi)

	var left_k := Settings.action_text("move_left")
	var right_k := Settings.action_text("move_right")
	var hint := UI.label(vb, "[%s / %s] = GESER     [SPASI / ENTER / KLIK] = PILIH" % [left_k, right_k], 8, Color("8c9bb3"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	if not _cards.is_empty():
		_cards[0].grab_focus()

func _make_perk_card(parent: Node, id: String) -> Button:
	var p: Dictionary = GameConfig.PERKS[id]
	var accent: Color = PERK_CAT_COL.get(id, UI.COL_ACCENT)

	var b := Button.new()
	b.name = "Perk_" + id
	b.text = ""
	b.custom_minimum_size = Vector2(174, 174)
	var sb_n := UI._make_box(Color(0.070, 0.080, 0.124, 0.96), Color(0.28, 0.34, 0.48, 0.92), 1, 3, 0, 0, 4)
	sb_n.border_width_top = 3
	var sb_hi := UI._make_box(Color(0.135, 0.120, 0.085, 0.98), UI.COL_ACCENT, 2, 3, 0, 0, 8)
	sb_hi.border_width_top = 3
	var sb_pr := UI._make_box(Color(0.18, 0.15, 0.06, 1.0), Color("fff4c4"), 2, 3, 0, 0)
	b.add_theme_stylebox_override("normal", sb_n)
	b.add_theme_stylebox_override("hover", sb_hi)
	b.add_theme_stylebox_override("focus", sb_hi)
	b.add_theme_stylebox_override("pressed", sb_pr)
	parent.add_child(b)

	var pad := MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 8)
	b.add_child(pad)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(v)

	# Medali ikon perk 32x32 diperbesar tajam (44x44)
	var ic_center := CenterContainer.new()
	ic_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ic_center)
	var ic_frame := PanelContainer.new()
	ic_frame.custom_minimum_size = Vector2(54, 54)
	ic_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fsb := UI._make_box(Color(0.036, 0.042, 0.072, 0.98), Color(accent.r, accent.g, accent.b, 0.85), 1, 3, 4, 4)
	ic_frame.add_theme_stylebox_override("panel", fsb)
	ic_center.add_child(ic_frame)
	var ic := TextureRect.new()
	ic.texture = SpriteLib.get_tex("res://assets/visuals/ui/perks/%s.png" % id)
	ic.custom_minimum_size = Vector2(44, 44)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic_frame.add_child(ic)

	# Nama perk
	var nm := UI.label(v, String(p.name).to_upper(), 11, UI.COL_ACCENT)
	nm.add_theme_font_override("font", UI.title_font())
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var div := UI.divider(v, Color(accent.r, accent.g, accent.b, 0.45))
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Deskripsi efek
	var desc := UI.label(v, String(p.desc), 9, Color("d4deee"))
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Label aksi bawah (menyala emas saat dipilih/hover)
	var cta := PanelContainer.new()
	cta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cta.add_theme_stylebox_override("panel", UI._make_box(Color(0.06, 0.07, 0.11, 0.9), Color(0.26, 0.32, 0.45, 0.8), 1, 2, 4, 2))
	v.add_child(cta)
	var cta_l := UI.label(cta, "PILIH", 8, Color("9aa8bd"))
	cta_l.add_theme_font_override("font", UI.title_font())
	cta_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cta_l.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var set_hi := func(on: bool):
		cta.add_theme_stylebox_override("panel", UI._make_box(
			Color(0.24, 0.18, 0.05, 0.98) if on else Color(0.06, 0.07, 0.11, 0.9),
			UI.COL_ACCENT if on else Color(0.26, 0.32, 0.45, 0.8), 1, 2, 4, 2))
		cta_l.add_theme_color_override("font_color", UI.COL_ACCENT if on else Color("9aa8bd"))
		ic_frame.add_theme_stylebox_override("panel", UI._make_box(
			Color(0.055, 0.050, 0.085, 0.98) if on else Color(0.036, 0.042, 0.072, 0.98),
			UI.COL_ACCENT if on else Color(accent.r, accent.g, accent.b, 0.78), 2 if on else 1, 3, 4, 4))

	b.focus_entered.connect(func():
		Sfx.play("ui_hover", -15.0, 1.05)
		set_hi.call(true))
	b.focus_exited.connect(func():
		if not b.is_hovered():
			set_hi.call(false))
	b.mouse_entered.connect(func():
		Sfx.play("ui_hover", -14.0, 1.05)
		set_hi.call(true))
	b.mouse_exited.connect(func():
		if not b.has_focus():
			set_hi.call(false))
	b.pressed.connect(func():
		_animate_and_pick(b, id))
	return b

func _animate_and_pick(card: Button, id: String) -> void:
	if _picking:
		return
	_picking = true
	for c in _cards:
		c.disabled = true
		if c != card:
			var ft := create_tween()
			ft.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			ft.tween_property(c, "modulate:a", 0.18, 0.14)
	Sfx.play("ui_click", -5.0, 1.15)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(card, "modulate", Color(1.35, 1.25, 0.95, 1.0), 0.12)
	tw.tween_callback(func(): _pick(id))

func _unhandled_input(event: InputEvent) -> void:
	if _picking or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var code: Key = event.physical_keycode
	var cur := get_viewport().gui_get_focus_owner()
	var i := _cards.find(cur)
	if code == KEY_A or code == KEY_D or code == KEY_LEFT or code == KEY_RIGHT:
		var dir := 1 if (code == KEY_D or code == KEY_RIGHT) else -1
		var nxt := (maxi(i, 0) + dir + _cards.size()) % _cards.size()
		_cards[nxt].grab_focus()
		get_viewport().set_input_as_handled()
	elif (code == KEY_SPACE or code == KEY_ENTER or code == KEY_KP_ENTER) and i >= 0:
		_cards[i].pressed.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()   # wajib memilih

func _pick(id: String) -> void:
	if not Progress.choose_perk(id):
		return
	Progress.save_perks()
	Stats.on_perk_chosen()
	Sfx.play("perk_pick", -4.0, 1.2)
	get_tree().paused = false
	chosen.emit(id)
	queue_free()
