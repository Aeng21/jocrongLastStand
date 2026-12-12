extends CanvasLayer
## Layar akhir: Game Over kampanye (coba lagi boss / lanjut checkpoint / ulang), akhir run Endless,
## dan hasil Latihan Boss (menang/kalah).

const UI := preload("res://scripts/ui/ui_util.gd")
const PAGES := preload("res://scripts/ui/menu_pages.gd")
const SpriteLib := preload("res://scripts/components/sprite_lib.gd")
const MENU := "res://scenes/ui/main_menu.tscn"

var wave_reached := 0
var hint := ""            # petunjuk boss (muncul setelah kalah 3x dari boss yang sama)
var died_in_boss := false # mati di wave boss -> tombol "Coba lagi boss"
var practice_win := false # mode practice: menang?
var summary := {}         # practice/endless: {time, hits, best, new_best} / {score, new_record}
var _main: VBoxContainer
var _panel_pc: PanelContainer

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "GameOver"
	get_tree().paused = true
	Fx.reset_time()

	var accent := _theme_accent()
	var dim := ColorRect.new()
	if Progress.mode == "practice" and practice_win:
		dim.color = Color(0.015, 0.055, 0.035, 0.84)
	elif Progress.mode == "endless":
		dim.color = Color(0.075, 0.038, 0.014, 0.84)
	else:
		dim.color = Color(0.082, 0.014, 0.022, 0.84)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var has_hint := _has_visible_hint()
	var vb := UI.panel(self, Vector2(492 if has_hint else 436, 224))
	_panel_pc = vb.get_parent().get_parent() as PanelContainer
	if has_hint:
		var pm := vb.get_parent() as MarginContainer
		if pm != null:
			pm.add_theme_constant_override("margin_top", 9)
			pm.add_theme_constant_override("margin_bottom", 9)
	if _panel_pc != null:
		var sb := UI._make_box(Color(0.052, 0.058, 0.092, 0.97), Color(accent.r, accent.g, accent.b, 0.72), 1, 3, 0, 0, 10)
		sb.border_width_top = 3
		_panel_pc.add_theme_stylebox_override("panel", sb)

	_main = VBoxContainer.new()
	_main.add_theme_constant_override("separation", 5 if has_hint else 6)
	vb.add_child(_main)
	match Progress.mode:
		"practice": _build_practice()
		"endless": _build_endless()
		_: _build_campaign()

	# Animasi masuk halus (tetap jalan saat game paused)
	if _panel_pc != null:
		_panel_pc.modulate.a = 0.0
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(_panel_pc, "modulate:a", 1.0, 0.22)

func _has_visible_hint() -> bool:
	if Progress.dev_mode:
		return false
	if Progress.mode == "practice":
		return (not practice_win) and GameConfig.BOSS_HINTS.has(String(Progress.practice_boss))
	return Progress.mode != "endless" and hint != ""

func _style_hint_scrollbar(sb: VScrollBar) -> void:
	if sb == null:
		return
	sb.custom_minimum_size.x = 6.0
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.07, 0.06, 0.04, 0.75)
	track.set_corner_radius_all(2)
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(0.88, 0.70, 0.34, 0.75)
	grab.set_corner_radius_all(2)
	var grab_hi := StyleBoxFlat.new()
	grab_hi.bg_color = Color(1.0, 0.84, 0.46, 0.95)
	grab_hi.set_corner_radius_all(2)
	sb.add_theme_stylebox_override("scroll", track)
	sb.add_theme_stylebox_override("grabber", grab)
	sb.add_theme_stylebox_override("grabber_highlight", grab_hi)
	sb.add_theme_stylebox_override("grabber_pressed", grab_hi)

func _build_hint_box(text: String, scroll_h: float) -> void:
	var hbox := PanelContainer.new()
	hbox.name = "BossHintBox"
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hsb := UI._make_box(Color(0.14, 0.11, 0.05, 0.95), Color(0.95, 0.78, 0.38, 0.72), 1, 2, 8, 5)
	hsb.border_width_left = 3
	hbox.add_theme_stylebox_override("panel", hsb)
	_main.add_child(hbox)

	var hcol := VBoxContainer.new()
	hcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hcol.add_theme_constant_override("separation", 3)
	hbox.add_child(hcol)

	var hrow := HBoxContainer.new()
	hrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hcol.add_child(hrow)
	var ht := UI.label(hrow, "PETUNJUK BOSS", 8, UI.COL_ACCENT)
	ht.add_theme_font_override("font", UI.title_font())
	ht.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sc_cue := UI.label(hrow, "▲▼ Scroll untuk baca lengkap", 7, Color(0.92, 0.80, 0.52, 0.85))
	sc_cue.name = "HintScrollCue"
	sc_cue.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	UI.divider(hcol, Color(0.95, 0.78, 0.38, 0.32))

	var scroll := ScrollContainer.new()
	scroll.name = "HintScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(448.0, scroll_h)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.clip_contents = true
	scroll.follow_focus = false
	hcol.add_child(scroll)
	_style_hint_scrollbar(scroll.get_v_scroll_bar())

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 6)
	pad.add_theme_constant_override("margin_top", 1)
	pad.add_theme_constant_override("margin_bottom", 2)
	scroll.add_child(pad)

	var content := VBoxContainer.new()
	content.name = "HintContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 2)
	pad.add_child(content)

	var section_colors := {
		"CARA MENGALAHKAN:": Color("7fe08a"),
		"KEBAL & CATATAN:": Color("ffae5a"),
		"POLA SERANGAN:": Color("ff8ad8"),
	}
	var lines := text.split("\n")
	var first_section := true
	for raw in lines:
		var ln := raw.strip_edges()
		if ln == "":
			continue
		if section_colors.has(ln):
			if not first_section:
				var sp := Control.new()
				sp.custom_minimum_size = Vector2(0.0, 3.0)
				content.add_child(sp)
			first_section = false
			var sh := UI.label(content, ln, 8, section_colors[ln])
			sh.add_theme_font_override("font", UI.title_font())
			sh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			first_section = false
			var hl := UI.label(content, ln, 9, Color("f4ead0"))
			hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hl.custom_minimum_size.x = 418.0

	# Sembunyikan petunjuk scroll jika seluruh isi sudah muat tanpa perlu scroll.
	var update_cue := func():
		if not is_instance_valid(scroll) or not is_instance_valid(sc_cue):
			return
		var vsb := scroll.get_v_scroll_bar()
		sc_cue.visible = vsb != null and vsb.max_value > vsb.page + 1.0
	call_deferred("_deferred_call", update_cue)

func _deferred_call(fn: Callable) -> void:
	if fn.is_valid():
		fn.call()

func _theme_accent() -> Color:
	if Progress.mode == "practice" and practice_win:
		return Color("65e88c")
	if Progress.mode == "endless":
		return Color("ff9340")
	return UI.COL_CRIMSON

func _header(title_txt: String, col: Color, sub_txt: String, icon_tex: Texture2D, icon_border: Color) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	_main.add_child(row)
	if icon_tex != null:
		var f := PanelContainer.new()
		f.custom_minimum_size = Vector2(40, 40)
		f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		f.add_theme_stylebox_override("panel", UI._make_box(Color(0.035, 0.040, 0.068, 0.98), icon_border, 1, 2, 3, 3))
		row.add_child(f)
		var tr := TextureRect.new()
		tr.texture = icon_tex
		tr.custom_minimum_size = Vector2(34, 34)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		f.add_child(tr)
	var col_box := VBoxContainer.new()
	col_box.alignment = BoxContainer.ALIGNMENT_CENTER
	col_box.add_theme_constant_override("separation", 2)
	row.add_child(col_box)
	var t := UI.label(col_box, title_txt, 21, col)
	t.add_theme_font_override("font", UI.title_font())
	t.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.02, 0.98))
	t.add_theme_constant_override("outline_size", 4)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if icon_tex != null else HORIZONTAL_ALIGNMENT_CENTER
	var s := UI.label(col_box, sub_txt, 10, Color("c4d0e3"))
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if icon_tex != null else HORIZONTAL_ALIGNMENT_CENTER

func _record_banner(text: String) -> void:
	var wrap := PanelContainer.new()
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := UI._make_box(Color(0.24, 0.17, 0.04, 0.96), UI.COL_ACCENT, 1, 2, 8, 3)
	sb.border_width_left = 3
	sb.border_width_right = 3
	wrap.add_theme_stylebox_override("panel", sb)
	_main.add_child(wrap)
	var lbl := UI.label(wrap, "★  %s  ★" % text, 11, UI.COL_ACCENT)
	lbl.add_theme_font_override("font", UI.title_font())
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.0, 0.95))
	lbl.add_theme_constant_override("outline_size", 3)
	var tw := create_tween().set_loops()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(wrap, "modulate", Color(1.16, 1.08, 0.88, 1.0), 0.55)
	tw.tween_property(wrap, "modulate", Color(0.92, 0.92, 0.92, 1.0), 0.55)

func _stat_strip(items: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	_main.add_child(row)
	for it in items:
		var lbl_txt := String(it[0])
		var val_txt := String(it[1])
		var col: Color = it[2]
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sb := UI._make_box(Color(0.075, 0.086, 0.130, 0.96), Color(col.r, col.g, col.b, 0.45), 1, 2, 5, 4)
		sb.border_width_top = 2
		tile.add_theme_stylebox_override("panel", sb)
		row.add_child(tile)
		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 1)
		tile.add_child(vb)
		var k := UI.label(vb, lbl_txt, 8, Color("8d9bb2"))
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var v := UI.label(vb, val_txt, 11, col)
		v.add_theme_font_override("font", UI.title_font())
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _btn(parent: Node, text: String, cb: Callable, accent := Color.TRANSPARENT) -> Button:
	var b := UI.button(parent, text, cb, 11)
	b.add_theme_font_override("font", UI.title_font())
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if accent != Color.TRANSPARENT:
		var nsb := UI._make_box(Color(accent.r * 0.22, accent.g * 0.22, accent.b * 0.22, 0.96), accent, 1, 2, 10, 4)
		nsb.border_width_left = 2
		b.add_theme_stylebox_override("normal", nsb)
		b.add_theme_color_override("font_color", Color("fff4d6"))
	return b

# ---------- kampanye ----------
func _build_campaign() -> void:
	var ko_tex := SpriteLib.get_tex("res://assets/visuals/player/chicken_ko.png")
	var sub := ("Mode Develop  ·  Wave %d" % wave_reached) if Progress.dev_mode else ("Bertahan sampai Wave %d  ·  %s" % [wave_reached, PAGES.diff_short(Progress.difficulty)])
	_header("GAME OVER", Color("ff4c56"), sub, ko_tex, UI.COL_CRIMSON)

	if not Progress.dev_mode:
		var r: Dictionary = Progress.run
		var best := int(Profiles.data.get("wave_best", {}).get(Progress.difficulty, 0)) if Profiles.has_active() else 0
		if bool(summary.get("new_record", false)):
			_record_banner("REKOR WAVE BARU!")
		_stat_strip([
			["WAKTU", PAGES.fmt_time(float(r.get("time", 0.0))), Color("eef3fb")],
			["KILL", str(int(r.get("kills", 0))), Color("ff8088")],
			["LANJUT", "%dx" % int(r.get("continues", 0)), Color("6ee8ff")],
			["REKOR", "W%d" % best, UI.COL_ACCENT],
		])
		if not Progress.mutators.is_empty():
			var mut := UI.label(_main, "★ Run bermutator aktif", 9, Color("c9a0ff"))
			mut.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	if hint != "" and not Progress.dev_mode:
		var scroll_h := 96.0
		if bool(summary.get("new_record", false)):
			scroll_h -= 14.0
		if not Progress.mutators.is_empty():
			scroll_h -= 12.0
		_build_hint_box(hint, scroll_h)

	UI.divider(_main, Color(0.9, 0.25, 0.3, 0.48))

	if Progress.dev_mode:
		var r0 := HBoxContainer.new()
		r0.add_theme_constant_override("separation", 6)
		_main.add_child(r0)
		_btn(r0, "Ulangi Mode Develop", _restart_dev, UI.COL_ACCENT)
		_btn(r0, "Menu utama", _menu)
	else:
		if died_in_boss and Progress.has_boss_checkpoint():
			var rb := _btn(_main, "Coba lagi boss (Wave %d)" % Progress.boss_checkpoint_wave(), _retry_boss, UI.COL_ACCENT)
			rb.name = "RetryBoss"
		var r1 := HBoxContainer.new()
		r1.add_theme_constant_override("separation", 6)
		_main.add_child(r1)
		var retry_same := died_in_boss and Progress.has_boss_checkpoint() and Progress.boss_checkpoint_wave() == Progress.checkpoint_wave()
		if Progress.has_checkpoint() and not retry_same:   # sudah diwakili tombol "Coba lagi boss"
			_btn(r1, "Lanjut checkpoint (W%d)" % Progress.checkpoint_wave(), _continue, Color("5eb8ff"))
		# Mundur hanya ke checkpoint sebelum boss terdekat (mis. kalah di boss W10 -> W6), bukan Wave 1.
		# Wave 1 hanya ditawarkan bila tidak ada checkpoint sebelumnya (belum ada checkpoint / boss pertama).
		var back_w := Progress.base_checkpoint_wave() if Progress.has_base_checkpoint() else 0
		var top_w := maxi(Progress.checkpoint_wave(), Progress.boss_checkpoint_wave())
		if back_w > 0 and back_w < top_w:
			var bb := _btn(r1, "Ulang dari checkpoint (W%d)" % back_w, _ask_back)
			bb.name = "BackCheckpoint"
		elif not Progress.has_checkpoint() or died_in_boss:
			_btn(r1, "Ulangi dari Wave 1", _ask_restart)
		_btn(_main, "Menu utama", _menu)
	_focus_first()

# ---------- Endless ----------
func _build_endless() -> void:
	var sub := "Mode Endless  ·  Tingkat: %s" % PAGES.diff_short(Progress.difficulty)
	_header("RUN ENDLESS SELESAI", Color("ff9340"), sub, PAGES._px_icon("endless"), Color("ff9340"))
	if bool(summary.get("new_record", false)):
		_record_banner("REKOR PRIBADI BARU!")
	var r: Dictionary = Progress.run
	var best_s := int(Profiles.stat("endless_best_score")) if Profiles.has_active() else Progress.endless_score
	_stat_strip([
		["WAVE", "W%d" % wave_reached, Color("ff9340")],
		["SKOR", str(Progress.endless_score), UI.COL_ACCENT],
		["KILL", str(int(r.get("kills", 0))), Color("eef3fb")],
		["REKOR SKOR", str(best_s), Color("6ee8ff")],
	])
	var t_lbl := UI.label(_main, "Waktu bertahan: %s" % PAGES.fmt_time(float(r.get("time", 0.0))), 9, Color("9aa8bd"))
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.divider(_main, Color(0.9, 0.5, 0.2, 0.50))
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 6)
	_main.add_child(r2)
	_btn(r2, "Main lagi", func():
		Progress.new_endless(Progress.difficulty)
		_reload(), Color("ff9340"))
	_btn(r2, "Menu utama", _menu)
	_focus_first()

# ---------- Latihan Boss ----------
func _build_practice() -> void:
	var bid := String(Progress.practice_boss)
	var nm := String(GameConfig.BOSS_NAMES.get(bid, bid))
	var btex := UI.boss_portrait_tex(bid)
	var col := Color("65e88c") if practice_win else Color("ff4c56")
	_header("MENANG!" if practice_win else "KALAH", col, "Latihan Boss: %s  (%s)" % [nm, PAGES.diff_short(Progress.difficulty)], btex, col)

	if practice_win and bool(summary.get("new_best", false)):
		_record_banner("REKOR WAKTU BARU!")

	var best := float(Profiles.boss_record(bid).get("best_time", 0.0)) if Profiles.has_active() else 0.0
	var best_txt := PAGES.fmt_time(best) if best > 0.0 else "—"
	if practice_win:
		var hits := int(summary.get("hits", 0))
		var hit_txt := "0x TANPA HIT" if hits == 0 else "%dx" % hits
		var hit_col := Color("65e88c") if hits == 0 else Color("ff9340")
		_stat_strip([
			["WAKTU", PAGES.fmt_time(float(summary.get("time", 0.0))), Color("eef3fb")],
			["KENA HIT", hit_txt, hit_col],
			["REKOR TERBAIK", best_txt, UI.COL_ACCENT],
		])
	else:
		_stat_strip([
			["BOSS", nm, Color("ff8088")],
			["REKOR TERBAIK", best_txt, UI.COL_ACCENT],
		])
		if GameConfig.BOSS_HINTS.has(bid):
			_build_hint_box(String(GameConfig.BOSS_HINTS[bid]), 112.0)

	UI.divider(_main, Color(col.r, col.g, col.b, 0.45))
	_btn(_main, "Ulangi", func():
		Progress.start_practice(Progress.practice_boss, Progress.difficulty)
		_reload(), UI.COL_ACCENT if practice_win else UI.COL_CRIMSON)
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 6)
	_main.add_child(r2)
	_btn(r2, "Pilih boss lain", func():
		Progress.mode = "campaign"
		get_tree().set_meta("menu_page", "practice")
		_menu())
	_btn(r2, "Menu utama", _menu)
	_focus_first()

func _focus_first() -> void:
	var btns := _main.find_children("*", "Button", true, false)
	if not btns.is_empty():
		(btns[0] as Button).grab_focus()

# ---------- aksi ----------
func _restart_dev() -> void:
	Progress.start_dev_mode()
	_reload()

func _retry_boss() -> void:
	if Progress.load_boss_checkpoint():
		_reload()

func _continue() -> void:
	Progress.continue_game()
	_reload()

func _ask_restart() -> void:
	UI.confirm(self, "Yakin mulai lagi dari Wave 1? Progres sampai Wave %d, uang, upgrade, perk, dan checkpoint tersimpan akan dihapus dan tidak bisa dilanjutkan lagi." % wave_reached,
		_restart, "Ya, mulai ulang", "Tidak")

func _ask_back() -> void:
	UI.confirm(self, "Yakin ulang dari checkpoint Wave %d? Progres Wave %d sampai sekarang (termasuk checkpoint boss) akan dihapus." % [Progress.base_checkpoint_wave(), wave_reached],
		_go_back, "Ya, ulang", "Tidak")

func _go_back() -> void:
	if Progress.load_base_checkpoint():
		_reload()

func _restart() -> void:
	var muts := Progress.mutators.duplicate()
	var tier := Progress.mutator_tier
	Progress.new_game(Progress.difficulty, muts, tier)
	Progress.delete_checkpoint()
	_reload()

func _reload() -> void:
	get_tree().paused = false
	Fx.reset_time()
	if get_tree().current_scene != null:
		get_tree().reload_current_scene()

func _menu() -> void:
	Progress.dev_mode = false
	get_tree().paused = false
	Fx.reset_time()
	get_tree().change_scene_to_file(MENU)
