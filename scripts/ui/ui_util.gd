extends RefCounted
## Helper pembuat UI bergaya tactical neo-noir (dipakai menu, pause, merchant, game over).
## Semua signature & struktur node dijaga 100% kompatibel dengan logika dan automated test.

const COL_PANEL := Color(0.055, 0.062, 0.095, 0.94)
const COL_BORDER := Color(0.28, 0.34, 0.46, 0.95)
const COL_ACCENT := Color("ffd36b")
const COL_CRIMSON := Color("e6424c")
const TITLE_FONT_RES := preload("res://assets/fonts/title_serif.ttf")
const SpriteLib := preload("res://scripts/components/sprite_lib.gd")
const SKIN_PORTRAITS := {
	"chicken": "res://assets/visuals/player/chicken_portrait.png",
	"zoro": "res://assets/visuals/player/skins/zoro/zoro_portrait.png",
	"leon": "res://assets/visuals/player/skins/leon/leon_portrait.png",
	"jagoan": "res://assets/visuals/player/skins/jagoan/jagoan_portrait.png",
	"emas": "res://assets/visuals/player/skins/emas/emas_portrait.png",
	"bayangan": "res://assets/visuals/player/skins/bayangan/bayangan_portrait.png",
}

static func boss_portrait_tex(id: String) -> Texture2D:
	var p := "res://assets/visuals/ui/boss_portraits/%s.png" % id
	if ResourceLoader.exists(p):
		return SpriteLib.get_tex(p)
	return SpriteLib.get_tex("res://assets/visuals/enemies/%s.png" % id)

static var _title_font_cache: FontVariation = null

## Font serif pahatan yang selaras dengan logo judul (dengan fallback simbol agar · / — tetap tajam).
static func title_font() -> Font:
	if _title_font_cache == null:
		var fv := FontVariation.new()
		fv.base_font = TITLE_FONT_RES
		fv.fallbacks = [ThemeDB.fallback_font]
		_title_font_cache = fv
	return _title_font_cache

static func _make_box(bg: Color, border: Color, bw := 1, radius := 2, pad_x := 8, pad_y := 4, shadow := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	if shadow > 0:
		sb.shadow_color = Color(0, 0, 0, 0.55)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 2)
	return sb

static func _style_button(b: Button) -> void:
	b.add_theme_stylebox_override("normal", _make_box(Color(0.09, 0.11, 0.16, 0.95), Color(0.28, 0.34, 0.46), 1, 2, 10, 4))
	b.add_theme_stylebox_override("hover", _make_box(Color(0.15, 0.18, 0.26, 0.98), COL_ACCENT, 1, 2, 10, 4))
	b.add_theme_stylebox_override("focus", _make_box(Color(0.14, 0.17, 0.25, 0.98), COL_ACCENT, 1, 2, 10, 4))
	b.add_theme_stylebox_override("pressed", _make_box(Color(0.06, 0.08, 0.12, 1.0), COL_CRIMSON, 1, 2, 10, 4))
	b.add_theme_stylebox_override("disabled", _make_box(Color(0.06, 0.07, 0.10, 0.65), Color(0.18, 0.20, 0.25, 0.6), 1, 2, 10, 4))
	b.add_theme_color_override("font_color", Color("edf1f7"))
	b.add_theme_color_override("font_hover_color", COL_ACCENT)
	b.add_theme_color_override("font_focus_color", COL_ACCENT)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.45, 0.48, 0.55, 0.8))

static func label(parent: Node, text: String, size := 14, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(l)
	return l

static func divider(parent: Node, color := Color(0.32, 0.38, 0.50, 0.5)) -> ColorRect:
	var d := ColorRect.new()
	d.color = color
	d.custom_minimum_size = Vector2(0, 1)
	parent.add_child(d)
	return d

static func _attach_ui_sfx(ctrl: BaseButton, is_back := false) -> void:
	ctrl.mouse_entered.connect(func():
		if not ctrl.disabled:
			Sfx.play("ui_hover", -14.0, 1.0))
	ctrl.focus_entered.connect(func():
		if not ctrl.disabled:
			Sfx.play("ui_hover", -16.0, 1.0))
	ctrl.pressed.connect(func():
		Sfx.play("ui_back" if is_back else "ui_click", -6.0, 1.0))

static func button(parent: Node, text: String, cb: Callable, size := 14) -> Button:
	var b := Button.new()
	b.text = text
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", size)
	_style_button(b)
	var low := text.to_lower()
	var back_like := low.begins_with("kembali") or low.begins_with("tutup") or low == "tidak" or low == "keluar"
	_attach_ui_sfx(b, back_like)
	if cb.is_valid():
		b.pressed.connect(cb)
	parent.add_child(b)
	return b

## Panel di tengah layar dengan gaya neo-noir gelap & bingkai aksen; mengembalikan VBox isi.
static func panel(parent: Node, min_size: Vector2) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(center)
	var pc := PanelContainer.new()
	pc.custom_minimum_size = min_size
	var sb := _make_box(COL_PANEL, COL_BORDER, 1, 3, 0, 0, 8)
	sb.border_width_top = 2
	pc.add_theme_stylebox_override("panel", sb)
	center.add_child(pc)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	pc.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	margin.add_child(vb)
	return vb

## Dialog Ya/Tidak. Fokus awal di "Tidak" agar tidak terpencet tidak sengaja.
static func confirm(parent: Node, message: String, on_yes: Callable, yes_text := "Ya", no_text := "Tidak") -> Control:
	var overlay := Control.new()
	overlay.name = "Confirm"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.04, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var vb := panel(overlay, Vector2(360, 0))
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	var margin := vb.get_parent() as MarginContainer
	if margin != null:
		margin.add_theme_constant_override("margin_top", 16)
		margin.add_theme_constant_override("margin_bottom", 16)
		margin.add_theme_constant_override("margin_left", 18)
		margin.add_theme_constant_override("margin_right", 18)
	var l := label(vb, message, 13, COL_ACCENT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 324.0
	var div := divider(vb, Color(0.85, 0.25, 0.3, 0.45))
	div.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 18)
	vb.add_child(row)
	var yes := button(row, yes_text, func():
		overlay.queue_free()
		on_yes.call(), 13)
	var no := button(row, no_text, func(): overlay.queue_free(), 13)
	yes.name = "Yes"
	no.name = "No"
	yes.custom_minimum_size.x = 110.0
	no.custom_minimum_size.x = 110.0
	no.grab_focus()
	return overlay

static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()

## Slider volume dengan label persentase untuk sub-menu Pengaturan Suara.
static func volume_slider(parent: Node, title: String, initial: float, setter: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var lbl := label(row, title, 12, Color("c4d0e2"))
	lbl.custom_minimum_size.x = 112.0
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = initial
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.custom_minimum_size.x = 150.0
	row.add_child(sl)
	var pct := label(row, "%d%%" % int(round(initial * 100.0)), 11, COL_ACCENT)
	pct.custom_minimum_size.x = 38.0
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sl.value_changed.connect(func(v: float):
		pct.text = "%d%%" % int(round(v * 100.0))
		setter.call(v))
	return sl

## Kumpulan halaman Pengaturan terstruktur (dipakai menu utama & menu jeda):
## - settings       : "PENGATURAN" (langsung berisi Karakter & Layar Penuh + sub-menu Suara & Tombol/Senjata)
## - settings_audio : Volume Utama, Volume Musik, Volume Efek + Tes Suara
## - keys           : Pengaturan Tombol + Shortcut Senjata 1-4 + Susunan Arah Drag Senjata (satu menu)
static func build_settings_pages(parent: Node, on_back: Callable, on_show: Callable = Callable()) -> Dictionary:
	var nav := func(page: String):
		if on_show.is_valid():
			on_show.call(page)

	# --- 1. Menu PENGATURAN (Umum langsung di sini: Skin + Layar Penuh + sub-menu Suara & Tombol/Senjata) ---
	var settings := VBoxContainer.new()
	settings.add_theme_constant_override("separation", 5)
	parent.add_child(settings)
	var st_title := label(settings, "PENGATURAN", 14, COL_ACCENT)
	st_title.add_theme_font_override("font", title_font())
	st_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	divider(settings, Color(1.0, 0.82, 0.42, 0.45))

	label(settings, "UMUM", 10, Color("9aa8bd"))
	# Pemilih Skin + pratinjau potret pixel-art langsung di dalam Pengaturan
	var skin_row := HBoxContainer.new()
	skin_row.add_theme_constant_override("separation", 8)
	skin_row.alignment = BoxContainer.ALIGNMENT_CENTER
	settings.add_child(skin_row)

	var pcard := PanelContainer.new()
	pcard.custom_minimum_size = Vector2(54.0, 54.0)
	pcard.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.07, 0.11, 0.96), Color(0.95, 0.78, 0.38, 0.72), 1, 2, 3, 3))
	skin_row.add_child(pcard)
	var portrait := TextureRect.new()
	portrait.name = "SkinPortrait"
	portrait.custom_minimum_size = Vector2(46.0, 46.0)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pcard.add_child(portrait)

	var skin_col := VBoxContainer.new()
	skin_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skin_col.alignment = BoxContainer.ALIGNMENT_CENTER
	skin_col.add_theme_constant_override("separation", 3)
	skin_row.add_child(skin_col)
	var skin_ctrl := HBoxContainer.new()
	skin_ctrl.add_theme_constant_override("separation", 4)
	skin_col.add_child(skin_ctrl)
	var b_prev := button(skin_ctrl, "<", func(): Settings.cycle_player_skin(-1), 11)
	b_prev.add_theme_font_override("font", title_font())
	b_prev.custom_minimum_size.x = 30.0
	var b_skin := button(skin_ctrl, "", func(): Settings.cycle_player_skin(1), 11)
	b_skin.name = "SkinSelector"
	b_skin.add_theme_font_override("font", title_font())
	b_skin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b_next := button(skin_ctrl, ">", func(): Settings.cycle_player_skin(1), 11)
	b_next.add_theme_font_override("font", title_font())
	b_next.custom_minimum_size.x = 30.0
	var skin_hint := label(skin_col, "Kostum ayam untuk mode biasa (Mode Murka tetap Ayam Perang)", 9, Color("8a96aa"))
	skin_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var refresh_skin := func():
		if is_instance_valid(b_skin):
			b_skin.text = "Skin: %s" % Settings.skin_label()
		if is_instance_valid(portrait):
			var path := String(SKIN_PORTRAITS.get(Settings.player_skin, SKIN_PORTRAITS["chicken"]))
			portrait.texture = SpriteLib.get_tex(path)
	refresh_skin.call()
	Settings.skin_changed.connect(refresh_skin)
	settings.visibility_changed.connect(func():
		if settings.visible:
			refresh_skin.call())

	var fs_label := func() -> String:
		return "Layar penuh (F11): %s" % ("Aktif" if Settings.is_fullscreen() else "Jendela")
	var fs_btn := button(settings, fs_label.call(), Callable(), 11)
	fs_btn.add_theme_font_override("font", title_font())
	fs_btn.pressed.connect(func():
		Settings.toggle_fullscreen()
		fs_btn.text = fs_label.call())
	settings.visibility_changed.connect(func():
		if settings.visible and is_instance_valid(fs_btn):
			fs_btn.text = fs_label.call())

	var hf_label := func() -> String:
		return "Hit-stop & gerak lambat: %s" % ("Nyala" if Settings.hit_fx else "Mati")
	var hf_btn := button(settings, hf_label.call(), Callable(), 11)
	hf_btn.name = "HitFxToggle"
	hf_btn.add_theme_font_override("font", title_font())
	hf_btn.pressed.connect(func():
		Settings.set_hit_fx(not Settings.hit_fx)
		hf_btn.text = hf_label.call())

	var ac_label := func() -> String:
		return "Bantuan tanda serangan musuh: %s" % ("Nyala" if Settings.attack_cues else "Mati")
	var ac_btn := button(settings, ac_label.call(), Callable(), 11)
	ac_btn.name = "AttackCuesToggle"
	ac_btn.add_theme_font_override("font", title_font())
	ac_btn.pressed.connect(func():
		Settings.set_attack_cues(not Settings.attack_cues)
		ac_btn.text = ac_label.call())
	var ac_desc := label(settings, "    Mati = baca gerakan musuh sendiri. Nyala = tanda pink (bisa diblok), oranye (berat), merah (wajib hindar) di atas kepala", 10, Color("8a96aa"))
	ac_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	divider(settings)
	label(settings, "SUARA & KONTROL", 10, Color("9aa8bd"))
	var b_aud := button(settings, "Pengaturan suara", func(): nav.call("settings_audio"), 11)
	b_aud.add_theme_font_override("font", title_font())
	var aud_desc := label(settings, "    Volume utama, musik latar, lagu Start Game, dan efek suara", 10, Color("8a96aa"))
	aud_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var b_key := button(settings, "Pengaturan tombol", func(): nav.call("keys"), 11)
	b_key.add_theme_font_override("font", title_font())
	var key_desc := label(settings, "    Tombol kontrol, shortcut senjata 1-4, & arah drag senjata", 10, Color("8a96aa"))
	key_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	divider(settings)
	var b_back := button(settings, "Kembali", on_back, 11)
	b_back.add_theme_font_override("font", title_font())

	# --- 2. Sub-menu PENGATURAN SUARA ---
	var audio := VBoxContainer.new()
	audio.add_theme_constant_override("separation", 7)
	parent.add_child(audio)
	var a_title := label(audio, "PENGATURAN SUARA", 13, COL_ACCENT)
	a_title.add_theme_font_override("font", title_font())
	a_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	divider(audio, Color(1.0, 0.82, 0.42, 0.45))
	var sl_master := volume_slider(audio, "Volume Utama", Settings.volume, Settings.set_volume)
	var sl_bgm := volume_slider(audio, "Volume Musik", Settings.bgm_volume, Settings.set_bgm_volume)
	var sl_sfx := volume_slider(audio, "Volume Efek (SFX)", Settings.sfx_volume, Settings.set_sfx_volume)

	# Pemilih musik latar Start Game (start_game / start_game2)
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 4)
	audio.add_child(mrow)
	var mlbl := label(mrow, "Musik Start Game", 11, Color("c4d0e2"))
	mlbl.custom_minimum_size.x = 116.0
	var mb_prev := button(mrow, "<", func(): Settings.cycle_title_music(-1), 10)
	mb_prev.add_theme_font_override("font", title_font())
	mb_prev.custom_minimum_size.x = 28.0
	var mb_cur := button(mrow, "", func(): Settings.cycle_title_music(1), 10)
	mb_cur.name = "TitleMusicSelector"
	mb_cur.add_theme_font_override("font", title_font())
	mb_cur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mb_next := button(mrow, ">", func(): Settings.cycle_title_music(1), 10)
	mb_next.add_theme_font_override("font", title_font())
	mb_next.custom_minimum_size.x = 28.0
	var refresh_tmusic := func():
		if is_instance_valid(mb_cur):
			mb_cur.text = Settings.title_music_label()
	refresh_tmusic.call()
	Settings.title_music_changed.connect(refresh_tmusic)

	audio.visibility_changed.connect(func():
		if audio.visible:
			sl_master.set_value_no_signal(Settings.volume)
			sl_bgm.set_value_no_signal(Settings.bgm_volume)
			sl_sfx.set_value_no_signal(Settings.sfx_volume)
			refresh_tmusic.call())
	divider(audio)
	var a_test := button(audio, "Tes efek suara", func(): Sfx.play("shot_handgun", -4.0), 11)
	a_test.add_theme_font_override("font", title_font())
	# Uji semua suara (F12): pilih id, putar; tanda (file) = sudah memakai file audio asli
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 6)
	audio.add_child(srow)
	var sids: Array = Sfx.sound_ids()
	var sel := {"i": 0}
	var slabel := label(srow, "", 10, Color("c4d0e2"))
	slabel.name = "SoundTestName"
	slabel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var upd := func():
		var sid := String(sids[sel.i]) if not sids.is_empty() else "-"
		slabel.text = "%s %s" % [sid, "(file)" if Sfx.has_file_sfx(sid) else "(sintetis)"]
	upd.call()
	button(srow, "<", func():
		sel.i = (int(sel.i) - 1 + sids.size()) % maxi(sids.size(), 1)
		upd.call(), 10)
	button(srow, ">", func():
		sel.i = (int(sel.i) + 1) % maxi(sids.size(), 1)
		upd.call(), 10)
	button(srow, "Putar", func():
		if not sids.is_empty():
			Sfx.play(String(sids[sel.i]), -4.0), 10)
	divider(audio)
	var a_back := button(audio, "Kembali", func(): nav.call("settings"), 11)
	a_back.add_theme_font_override("font", title_font())

	# --- 3. Sub-menu PENGATURAN TOMBOL & SENJATA (disatukan: Arah Drag + Shortcut 1-4 + Kontrol) ---
	var keys := VBoxContainer.new()
	keys.add_theme_constant_override("separation", 5)
	parent.add_child(keys)
	var k_title := label(keys, "PENGATURAN TOMBOL & SENJATA", 12, COL_ACCENT)
	k_title.add_theme_font_override("font", title_font())
	k_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	divider(keys, Color(1.0, 0.82, 0.42, 0.45))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(388, 224)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	keys.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 10)
	scroll.add_child(pad)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(inner)
	# Bagian atas: Susunan 4 arah drag senjata
	var loadout_holder := VBoxContainer.new()
	loadout_holder.add_theme_constant_override("separation", 4)
	loadout_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_child(loadout_holder)
	build_loadout(loadout_holder)
	divider(inner, Color(0.9, 0.72, 0.35, 0.38))
	# Bagian bawah: Tombol kontrol & shortcut senjata 1-4
	label(inner, "TOMBOL KONTROL & SHORTCUT SENJATA (1-4)", 12, COL_ACCENT)
	var kp: VBoxContainer = load("res://scripts/ui/keybind_panel.gd").new()
	kp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_child(kp)
	kp.bindings_changed.connect(func():
		build_loadout.call_deferred(loadout_holder))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	keys.add_child(row)
	button(row, "Kembalikan ke default", func():
		Settings.reset_bindings()
		kp.refresh()
		build_loadout.call_deferred(loadout_holder), 12)
	button(row, "Kembali", func(): nav.call("settings"), 12)
	return {
		"settings": settings,
		"settings_audio": audio,
		"keys": keys,
		"loadout": keys,
		"key_panel": kp,
	}

## Pilihan senjata untuk 4 arah drag (Atas, Bawah, Kanan, Kiri). Memilih senjata yang sudah di arah lain = bertukar.
static func build_loadout(parent: Node) -> void:
	clear(parent)
	var title := label(parent, "ARAH DRAG SENJATA (Tahan %s + Geser Mouse)" % Settings.action_text("weapon_wheel"), 12, COL_ACCENT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var hint := label(parent, "Atur senjata untuk arah Atas, Bawah, Kanan, dan Kiri. Memilih senjata sama akan otomatis bertukar. Ketuk %s (tanpa geser) = kembali ke senjata sebelumnya." % Settings.action_text("weapon_wheel"), 10, Color("9aa8bd"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var dir_labels := ["^  Atas", "v  Bawah", ">  Kanan", "<  Kiri"]
	var ids: Array = GameConfig.WEAPONS.keys()
	for slot in 4:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		parent.add_child(row)
		var l := label(row, dir_labels[slot], 12, Color("ffd36b"))
		l.custom_minimum_size.x = 80.0
		var ob := OptionButton.new()
		ob.add_theme_font_size_override("font_size", 12)
		ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_button(ob)
		_attach_ui_sfx(ob, false)
		for i in ids.size():
			ob.add_item(String(GameConfig.WEAPONS[ids[i]].name), i)
		ob.select(ids.find(Settings.slots[slot]))
		ob.item_selected.connect(func(idx: int):
			Sfx.play("ui_click", -6.0, 1.08)
			Settings.assign(slot, ids[idx])
			build_loadout.call_deferred(parent))
		row.add_child(ob)
