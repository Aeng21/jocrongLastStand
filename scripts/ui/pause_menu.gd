extends CanvasLayer
## Menu jeda (Esc): lanjut, susunan senjata, pengaturan tombol, layar penuh, volume, menu utama.

const UI := preload("res://scripts/ui/ui_util.gd")

var _pages := {}
var _info: Label
var _save_quit: Button
var _tut_redo: Button
var _tut_skip: Button

func _tutorial() -> Node:
	var a := get_tree().get_first_node_in_group("arena")
	return a.get_node_or_null("Tutorial") if a else null

## Ringkasan perk & mutator run ini (deskripsi lengkap; HUD hanya menampilkan ikon).
func _refresh_info() -> void:
	var lines: Array = []
	if not Progress.perks.is_empty():
		lines.append("PERK:")
		for id in Progress.perks:
			lines.append("· %s — %s" % [GameConfig.PERKS[id].name, GameConfig.PERKS[id].desc])
	if not Progress.mutators.is_empty():
		var ms: Array = []
		for m in Progress.mutators:
			ms.append(String(GameConfig.MUTATORS[m].name))
		var tname := String(Progress.mutator_cfg().label).to_upper()
		lines.append("MUTATOR ★ [%s]: %s" % [tname, ", ".join(ms)])
	if Progress.mode == "endless":
		lines.append("ENDLESS · skor %d" % Progress.endless_score)
	_info.text = "\n".join(lines)
	_info.visible = not lines.is_empty()
	var a := get_tree().get_first_node_in_group("arena")
	var between: bool = a != null and a.get("waves") != null and a.waves.phase == "intermission"
	_save_quit.visible = Progress.mode == "endless" and between
	_tut_redo.visible = Progress.mode == "tutorial"
	_tut_skip.visible = Progress.mode == "tutorial"

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.05, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var vb := UI.panel(self, Vector2(420, 326))
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 6)
	vb.add_child(main)
	_pages["main"] = main
	var title := UI.label(main, "JEDA", 18, Color("ffd36b"))
	title.add_theme_font_override("font", UI.title_font())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.divider(main, Color(1.0, 0.82, 0.42, 0.45))
	var b_cont := UI.button(main, "Lanjut", close, 11)
	b_cont.add_theme_font_override("font", UI.title_font())
	var b_set := UI.button(main, "Pengaturan", func(): _show("settings"), 11)
	b_set.add_theme_font_override("font", UI.title_font())
	_info = UI.label(main, "", 9, Color("9aa8bd"))
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size.x = 390.0
	UI.divider(main)
	_save_quit = UI.button(main, "Simpan & keluar (Endless)", _endless_save_quit, 11)
	_save_quit.add_theme_font_override("font", UI.title_font())
	_tut_redo = UI.button(main, "Ulangi langkah tutorial ini", func():
		close()
		var t := _tutorial()
		if t:
			t.restart_step(), 11)
	_tut_redo.add_theme_font_override("font", UI.title_font())
	_tut_skip = UI.button(main, "Lewati tutorial", func():
		var t := _tutorial()
		if t:
			close()
			t.finish(true), 11)
	_tut_skip.add_theme_font_override("font", UI.title_font())
	var b_menu := UI.button(main, "Menu utama", _to_menu, 11)
	b_menu.add_theme_font_override("font", UI.title_font())
	var b_quit := UI.button(main, "Keluar", _quit_game, 11)
	b_quit.add_theme_font_override("font", UI.title_font())
	b_quit.add_theme_color_override("font_color", Color("ff8c92"))
	var sp := UI.build_settings_pages(vb, func(): _show("main"), _show)
	_pages["settings"] = sp.settings
	_pages["settings_audio"] = sp.settings_audio
	_pages["keys"] = sp.keys
	_show("main")

func _show(page: String) -> void:
	var target: Control = _pages.get(page, null)
	for k in _pages:
		_pages[k].visible = (_pages[k] == target)

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	if visible:
		for sub in ["settings_audio", "keys"]:
			if _pages.has(sub) and _pages[sub].visible:
				_show("settings")
				get_viewport().set_input_as_handled()
				return
		if _pages.has("settings") and _pages["settings"].visible:
			_show("main")
			get_viewport().set_input_as_handled()
			return
		close()
		get_viewport().set_input_as_handled()
	elif not get_tree().paused:
		open()
		get_viewport().set_input_as_handled()

func open() -> void:
	_refresh_info()
	_show("main")
	visible = true
	get_tree().paused = true
	Sfx.set_menu_music(true)

func close() -> void:
	visible = false
	get_tree().paused = false
	Sfx.set_menu_music(false)

## Endless: simpan di jeda antar-wave lalu keluar ke menu (lanjutkan dari menu Endless).
func _endless_save_quit() -> void:
	var a := get_tree().get_first_node_in_group("arena")
	if a and a.waves.phase == "intermission":
		Progress.save_endless(a.waves.wave + 1, a.player)
	_go_menu()

func _to_menu() -> void:
	var a := get_tree().get_first_node_in_group("arena")
	if Progress.mode == "endless" and a and not a.player.health.dead:
		var between: bool = a.waves.phase == "intermission"
		UI.confirm(self, "Keluar tanpa menyimpan mengakhiri run Endless ini (skor tetap dicatat). %s" %
			("Pakai 'Simpan & keluar' untuk melanjutkan nanti." if between else "Simpan & keluar hanya bisa di jeda antar-wave."),
			func():
				Progress.delete_endless()
				Stats.on_endless_over(a.waves.wave)
				_go_menu(), "Ya, akhiri", "Batal")
		return
	if Progress.is_campaign() and not Progress.dev_mode and a != null and a.has_method("save_suspend_if_eligible"):
		a.save_suspend_if_eligible()
		Stats.flush()
	_go_menu()

func _go_menu() -> void:
	Progress.dev_mode = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _quit_game() -> void:
	var a := get_tree().get_first_node_in_group("arena")
	if a != null and a.has_method("save_suspend_if_eligible"):
		a.save_suspend_if_eligible()
	Stats.flush()
	get_tree().quit()
