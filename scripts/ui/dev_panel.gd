extends CanvasLayer
## Panel Mode Develop (F3) — khusus sesi Mode Develop (terpisah total dari mode normal):
## uang/granat/amunisi/Murka tak terbatas, anti-mati (kena damage tapi HP tak habis), spawn/despawn dummy kroco kebal mati,
## lompat wave, lawan boss, upgrade instan, ganti kesulitan. Checkpoint asli tidak pernah tersentuh.

const UI := preload("res://scripts/ui/ui_util.gd")
const BIG_MONEY := 999999
const MAX_DUMMIES := 100

const DUMMY_TYPES := [
	["basic", "Basic (Kroco Biasa)"],
	["ranged", "Ranged (Penembak)"],
	["fast", "Fast (Pelari Cepat)"],
	["armored", "Armored (Berbaju Zirah)"],
	["heavy", "Heavy (Brute Berat)"],
	["flyer", "Flyer (Drone Terbang)"],
	["bloater", "Bloater (Peledak)"],
	["phantom", "Phantom (Hantu Blink)"],
	["medic", "Medic (Penyembuh)"],
	["crawler", "Crawler (Perayap)"],
	["splitter", "Splitter (Pembelah)"],
	["shield", "Shield (Perisai)"],
	["spitter", "Spitter (Peludah Asam)"],
	["hunter", "Hunter (Pemburu)"],
	["summoner", "Summoner (Pemanggil)"],
	["berserker", "Berserker (Amuk)"],
]

var _body: VBoxContainer
var _wave_box: SpinBox
var _hint: Label
var _hint_layer: CanvasLayer
var _dummy_sel := 0
var _dummy_qty := 1
var _dummy_immortal := true
var _dummy_passive := true

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.05, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var vb := UI.panel(self, Vector2(468, 312))
	var head := HBoxContainer.new()
	vb.add_child(head)
	var t := UI.label(head, "MODE DEVELOP (UJI COBA)", 15, Color("7fe08a"))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.button(head, "Tutup (F3)", close, 12)
	UI.divider(vb, Color(0.5, 0.9, 0.55, 0.45))
	_hint = Label.new()
	_hint.text = "MODE DEVELOP  •  [F3] Panel & Dummy"
	_hint.add_theme_font_size_override("font_size", 9)
	_hint.add_theme_color_override("font_color", Color("7fe08a"))
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.position.y = -22
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_layer = CanvasLayer.new()
	_hint_layer.layer = 5
	add_child(_hint_layer)
	_hint_layer.add_child(_hint)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(438, 252)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 4)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)

func _arena() -> Node:
	return get_tree().get_first_node_in_group("arena")

func _player() -> Node:
	return get_tree().get_first_node_in_group("player")

func _unhandled_input(event: InputEvent) -> void:
	if not Progress.dev_mode:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		if visible:
			close()
		elif not get_tree().paused:   # jangan menimpa toko / menu jeda
			open()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()

func open() -> void:
	if not Progress.dev_mode:
		return
	_rebuild()
	visible = true
	get_tree().paused = true
	Sfx.set_menu_music(true)

func close() -> void:
	visible = false
	get_tree().paused = false
	Sfx.set_menu_music(false)

# Isi ulang tiap frame selama mode aktif (juga saat toko terbuka).
func _process(_delta: float) -> void:
	_hint.visible = Progress.dev_mode and not visible
	if not Progress.dev_mode:
		return
	if Progress.dev_money and Progress.money < BIG_MONEY:
		Progress.money = BIG_MONEY * 1000
		Progress.changed.emit()
	var p := _player()
	if p == null:
		return
	# Kebal mati: tetap kena damage (bisa uji parry/blok sempurna), tapi HP tidak pernah habis.
	# Saat HP tinggal 1 diisi penuh lagi supaya pengujian bisa lanjut.
	p.health.floor_hp = 1.0 if Progress.dev_god else 0.0
	if Progress.dev_god and p.health.current <= 1.01:
		p.health.heal(p.health.max_health)
	if Progress.dev_grenades:
		_fill_grenades(p)
	if Progress.dev_ammo:
		_fill_ammo(p)

func _fill_grenades(p: Node) -> void:
	for type in ["frag", "flash"]:
		if p.inventory.count(type) < p.inventory.capacity(type):
			p.inventory.add(type, p.inventory.capacity(type))

func _fill_ammo(p: Node) -> void:
	var w = p.weapons
	for id in w.ids:
		var s := Progress.effective(id)
		if int(w.reserves[id]) < int(s.max_reserve) or int(w.mags[id]) < int(s.mag_size):
			w.mags[id] = int(s.mag_size)
			w.reserves[id] = int(s.max_reserve)
			w.changed.emit()

func _toggle(label: String, get_v: Callable, set_v: Callable) -> void:
	var b := UI.button(_body, "", Callable(), 12)
	var upd := func(): b.text = "%s: %s" % [label, "AKTIF" if get_v.call() else "MATI"]
	upd.call()
	b.pressed.connect(func():
		set_v.call(not get_v.call())
		_rebuild())

func _row_buttons(items: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	_body.add_child(h)
	for it in items:
		var b := UI.button(h, it[0], it[1], 11)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return h

func _dummy_summary() -> String:
	var dummies := get_tree().get_nodes_in_group("dev_dummies")
	if dummies.is_empty():
		return "Dummy aktif di arena: 0 / %d" % MAX_DUMMIES
	var counts := {}
	for d in dummies:
		var tid: String = String(d.get("type_id"))
		counts[tid] = int(counts.get(tid, 0)) + 1
	var parts: Array[String] = []
	for k in counts:
		parts.append("%s x%d" % [String(k).capitalize(), int(counts[k])])
	return "Dummy aktif (%d/%d): %s" % [dummies.size(), MAX_DUMMIES, ", ".join(parts)]

func _rebuild() -> void:
	UI.clear(_body)
	if not Progress.dev_mode:
		return

	# --- 1. DUMMY KROCO LATIHAN (Bisa pilih Kebal Mati / Bisa Dibunuh, maks 100) ---
	UI.label(_body, "DUMMY LATIHAN (KROCO — MAKS %d)" % MAX_DUMMIES, 12, Color("7fe08a"))
	var dsum := UI.label(_body, _dummy_summary(), 10, Color("a8d8b0"))
	dsum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var dr := HBoxContainer.new()
	dr.add_theme_constant_override("separation", 4)
	_body.add_child(dr)
	var dob := OptionButton.new()
	dob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dob.add_theme_font_size_override("font_size", 11)
	for i in DUMMY_TYPES.size():
		dob.add_item(String(DUMMY_TYPES[i][1]), i)
	dob.select(clampi(_dummy_sel, 0, DUMMY_TYPES.size() - 1))
	dob.item_selected.connect(func(idx: int): _dummy_sel = idx)
	dr.add_child(dob)
	var qbox := SpinBox.new()
	qbox.min_value = 1
	qbox.max_value = MAX_DUMMIES
	qbox.value = clampi(_dummy_qty, 1, MAX_DUMMIES)
	qbox.custom_minimum_size.x = 64.0
	qbox.value_changed.connect(func(v: float): _dummy_qty = int(v))
	dr.add_child(qbox)
	UI.button(dr, "Spawn", func():
		spawn_dummies(String(DUMMY_TYPES[_dummy_sel][0]), _dummy_qty)
		_rebuild(), 11)
	_row_buttons([
		["+1", func():
			spawn_dummies(String(DUMMY_TYPES[_dummy_sel][0]), 1)
			_rebuild()],
		["+5", func():
			spawn_dummies(String(DUMMY_TYPES[_dummy_sel][0]), 5)
			_rebuild()],
		["+10", func():
			spawn_dummies(String(DUMMY_TYPES[_dummy_sel][0]), 10)
			_rebuild()],
		["-1", func():
			despawn_dummies(1)
			_rebuild()],
		["Hapus Jenis", func():
			despawn_dummies(-1, String(DUMMY_TYPES[_dummy_sel][0]))
			_rebuild()],
		["Hapus Semua", func():
			despawn_dummies(-1)
			_rebuild()],
	])
	var ib := UI.button(_body, "Dummy Kebal Mati: %s" % ("AKTIF (Tidak Bisa Mati)" if _dummy_immortal else "MATI (Bisa Dibunuh)"), Callable(), 11)
	ib.pressed.connect(func():
		_dummy_immortal = not _dummy_immortal
		for d in get_tree().get_nodes_in_group("dev_dummies"):
			if is_instance_valid(d):
				d.dummy_immortal = _dummy_immortal
		_rebuild())
	var pb := UI.button(_body, "Perilaku Dummy: %s" % ("DIAM (Latihan Combo)" if _dummy_passive else "MELAWAN (Menyerang)"), Callable(), 11)
	pb.pressed.connect(func():
		_dummy_passive = not _dummy_passive
		for d in get_tree().get_nodes_in_group("dev_dummies"):
			if is_instance_valid(d):
				d.dummy_passive = _dummy_passive
				if _dummy_passive:
					d.telegraph = 0
					d.state = "idle"
		_rebuild())

	UI.divider(_body)
	# --- 1B. LATAR TEMPAT (AREA), WAKTU & CUACA ---
	var ar := _arena()
	if ar != null and ar.has_method("set_dev_environment"):
		var cur_a := String(ar.get("dev_area_override"))
		var cur_t := String(ar.get("dev_time_override"))
		var cur_w := String(ar.get("dev_weather_override"))
		var shown_a := "Otomatis (ikut wave)" if cur_a == "" else cur_a.capitalize()
		for item in GameConfig.AREAS:
			if String(item.id) == cur_a:
				shown_a = String(item.name)
				break
		var time_labels := {
			"": "Auto (Berurutan)",
			"pagi": "Pagi",
			"siang": "Siang",
			"sore": "Sore",
			"malam": "Malam",
		}
		var weather_labels := {
			"": "Auto (Timer)",
			"cerah": "Cerah",
			"mendung": "Mendung",
			"gerimis": "Gerimis",
			"hujan": "Hujan",
			"badai": "Badai",
		}
		var live_w := String(ar.get("current_weather_id"))
		var w_rem := int(ceil(maxf(float(ar.get("weather_left")), 0.0)))
		UI.label(_body, "LATAR TEMPAT, WAKTU & CUACA", 12, Color("6ee8ff"))
		UI.label(_body, "Aktif: %s  ·  %s  ·  %s (%ds)" % [
			shown_a,
			String(time_labels.get(cur_t, cur_t)),
			String(weather_labels.get(cur_w, cur_w)) if cur_w != "" else ("%s" % String(weather_labels.get(live_w, live_w))),
			w_rem
		], 10, Color("a8d8f0"))
		# Grid pilih Area (Otomatis + seluruh 12 map)
		var ar_grid := GridContainer.new()
		ar_grid.columns = 4
		ar_grid.add_theme_constant_override("h_separation", 4)
		ar_grid.add_theme_constant_override("v_separation", 3)
		_body.add_child(ar_grid)
		var area_opts := [["", "Otomatis"]]
		for item in GameConfig.AREAS:
			area_opts.append([String(item.id), String(item.name)])
		for i in area_opts.size():
			var aid := String(area_opts[i][0])
			var anm := String(area_opts[i][1])
			var ab := UI.button(ar_grid, anm, func():
				ar.set_dev_environment(aid, String(ar.get("dev_time_override")), String(ar.get("dev_weather_override")))
				_rebuild(), 9)
			ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if cur_a == aid:
				ab.add_theme_color_override("font_color", Color("7fe08a"))
		# Baris pilih Waktu (Auto + Pagi/Siang/Sore/Malam)
		var t_grid := GridContainer.new()
		t_grid.columns = 5
		t_grid.add_theme_constant_override("h_separation", 4)
		t_grid.add_theme_constant_override("v_separation", 3)
		_body.add_child(t_grid)
		for opt in [["", "Waktu: Auto"], ["pagi", "Pagi"], ["siang", "Siang"], ["sore", "Sore"], ["malam", "Malam"]]:
			var tid := String(opt[0])
			var tnm := String(opt[1])
			var tb := UI.button(t_grid, tnm, func():
				ar.set_dev_environment(String(ar.get("dev_area_override")), tid, String(ar.get("dev_weather_override")))
				_rebuild(), 9)
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if cur_t == tid:
				tb.add_theme_color_override("font_color", Color("ffd36b"))
		# Baris pilih Cuaca (Auto + Cerah/Mendung/Gerimis/Hujan/Badai)
		var w_grid := GridContainer.new()
		w_grid.columns = 6
		w_grid.add_theme_constant_override("h_separation", 4)
		w_grid.add_theme_constant_override("v_separation", 3)
		_body.add_child(w_grid)
		for opt in [["", "Cuaca: Auto"], ["cerah", "Cerah"], ["mendung", "Mendung"], ["gerimis", "Gerimis"], ["hujan", "Hujan"], ["badai", "Badai"]]:
			var wid := String(opt[0])
			var wnm := String(opt[1])
			var wb := UI.button(w_grid, wnm, func():
				ar.set_dev_environment(String(ar.get("dev_area_override")), String(ar.get("dev_time_override")), wid)
				_rebuild(), 9)
			wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if cur_w == wid:
				wb.add_theme_color_override("font_color", Color("6ee8ff"))

	UI.divider(_body)
	# --- 1C. RINTANGAN MINI MAP (GLOBAL — BERLAKU DI GAME UTAMA & SEMUA AKUN) ---
	var master_on: bool = Settings.area_hazards_enabled
	var mb := UI.button(_body, "Rintangan Mini Map (Semua Akun): %s" % ("AKTIF" if master_on else "MATI"), func():
		Settings.set_area_hazards_enabled(not Settings.area_hazards_enabled)
		_rebuild(), 11)
	mb.add_theme_color_override("font_color", Color("7fe08a") if master_on else Color("ff7a7a"))

	UI.divider(_body)
	# --- 2. STATUS & CHEAT UJI COBA ---
	_toggle("Uang tak terbatas", func(): return Progress.dev_money, func(v): Progress.dev_money = v)
	_toggle("Granat tak terbatas", func(): return Progress.dev_grenades, func(v): Progress.dev_grenades = v)
	_toggle("Amunisi tak terbatas", func(): return Progress.dev_ammo, func(v): Progress.dev_ammo = v)
	_toggle("Anti-mati (kena damage, HP tak habis)", func(): return Progress.dev_god, func(v): Progress.dev_god = v)
	_toggle("Murka tak terbatas", func(): return Progress.dev_fury, func(v): Progress.dev_fury = v)
	_row_buttons([["Isi HP", _heal], ["Isi amunisi", func(): _fill_ammo(_player())],
		["Isi granat", func(): _fill_grenades(_player())],
		["Isi Murka", func(): if _player() and _player().get("fury"): _player().fury.meter = float(GameConfig.FURY.max)]])
	_row_buttons([
		["Isi Bazoka", func():
			Progress.bazooka = int(GameConfig.BAZOOKA.max_carry)
			Progress.changed.emit()],
		["Buka Semua Perk", func():
			for pid in GameConfig.PERKS:
				if not Progress.perks.has(pid):
					Progress.perks.append(pid)
			Progress.changed.emit()
			_rebuild()],
	])

	UI.divider(_body)
	# --- 2b. MUTATOR (aktif/nonaktif langsung, tanpa perlu membuka kunci) ---
	UI.label(_body, "MUTATOR", 12, Color("c9a0ff"))
	var tier_row := _row_buttons([])
	for tid in GameConfig.MUTATOR_TIERS:
		var tb := UI.button(tier_row, String(GameConfig.MUTATOR_TIERS[tid].label), func():
			Progress.mutator_tier = tid
			_refresh_mutators()
			_rebuild(), 11)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.disabled = (Progress.mutator_tier == tid)
	for mid in GameConfig.MUTATORS:
		var mkey: String = mid
		_toggle(String(GameConfig.MUTATORS[mkey].name),
			func(): return Progress.has_mutator(mkey),
			func(v):
				if v and not Progress.mutators.has(mkey):
					Progress.mutators.append(mkey)
				elif not v:
					Progress.mutators.erase(mkey)
				_refresh_mutators())

	UI.divider(_body)
	# --- 3. LOMPAT WAVE & LAWAN BOSS ---
	var w = _arena().waves if _arena() else null
	if w:
		var nxt: int = w.wave + (0 if w.phase == "intermission" else 1)
		UI.label(_body, "Wave sekarang: %d (%s)" % [w.wave, "jeda" if w.phase == "intermission" else "bertarung"],
			11, Color("ffd36b"))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 4)
		_body.add_child(h)
		UI.label(h, "Lompat ke wave", 12)
		_wave_box = SpinBox.new()
		_wave_box.min_value = 1
		_wave_box.max_value = 500
		_wave_box.value = maxi(nxt, 1)
		_wave_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(_wave_box)
		UI.button(h, "Lompat", func(): _jump(int(_wave_box.value)), 12)
		_row_buttons([["-10", func(): _jump(nxt - 10)], ["-1", func(): _jump(nxt - 1)],
			["+1", func(): _jump(nxt + 1)], ["+5", func(): _jump(nxt + 5)], ["+10", func(): _jump(nxt + 10)],
			["Boss berikut", func(): _jump(int(nxt / 5.0) * 5 + 5)]])
	_toggle("Tanpa kroco (wave boss hanya bos)", func(): return Progress.dev_boss_only,
		func(v): Progress.dev_boss_only = v)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 4)
	_body.add_child(bh)
	UI.label(bh, "Lawan boss", 12)
	var ob := OptionButton.new()
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ob.add_theme_font_size_override("font_size", 11)
	var order: Array = _arena().waves.BOSS_ORDER if _arena() else []
	for i in order.size():
		ob.add_item("Wave %d - %s" % [(i + 1) * 5, String(order[i]).capitalize()], i)
	ob.add_item("FINAL - %s" % String(GameConfig.BOSS_NAMES.get(GameConfig.FINAL_BOSS.id, "")), order.size())
	bh.add_child(ob)
	UI.button(bh, "Lawan!", func():
		_jump_boss(int(GameConfig.FINAL_BOSS.wave) if ob.selected >= order.size() else (ob.selected + 1) * 5), 12)

	UI.divider(_body)
	# --- 4. UPGRADE INSTAN ---
	UI.label(_body, "UPGRADE SENJATA (tanpa pedagang)", 12, Color("ffd36b"))
	_row_buttons([["Maks semua", func(): _all_upgrades(true)], ["Reset semua", func(): _all_upgrades(false)]])
	for id in Settings.slots:
		UI.label(_body, String(GameConfig.WEAPONS[id].name), 11, Color("9ee8ff"))
		var wr := HBoxContainer.new()
		wr.add_theme_constant_override("separation", 2)
		_body.add_child(wr)
		for key in GameConfig.UPGRADES:
			_stepper(wr, id, key)

	UI.divider(_body)
	# --- 5. KESULITAN & KELUAR ---
	UI.label(_body, "Kesulitan: %s" % Progress.difficulty_name(), 11, Color("ffd36b"))
	var dr2 := _row_buttons([])
	for id in GameConfig.DIFFICULTY_ORDER:
		var b := UI.button(dr2, String(GameConfig.DIFFICULTY[id].short), func():
			Progress.difficulty = id
			_rebuild(), 11)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = (Progress.difficulty == id)
	UI.divider(_body)
	UI.button(_body, "Keluar ke Menu Utama", func():
		Progress.dev_mode = false
		close()
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn"), 12)

## Terapkan perubahan mutator ke pemain yang sedang bermain (hitbox Pitik, perisai, senjata, HUD).
func _refresh_mutators() -> void:
	var p = _player()
	if p != null:
		p._set_height(p._crouch_h() if p.crouching else p._stand_h())
		if p.get("weapons") != null:
			p.weapons._refresh()
		if p.get("visual") != null:
			p.visual.queue_redraw()
	Progress.changed.emit()

## Memunculkan sejumlah dummy kroco (tidak memengaruhi hitungan wave; total maks 100 di arena).
func spawn_dummies(type_id: String, count := 1) -> Array:
	var out: Array = []
	var a := _arena()
	if a == null or not a.get("waves") or not a.waves.SCRIPTS.has(type_id):
		return out
	if a.waves.BOSSES.has(type_id):
		return out
	var existing: int = get_tree().get_nodes_in_group("dev_dummies").size()
	var room: int = maxi(MAX_DUMMIES - existing, 0)
	if room <= 0:
		return out
	var p := _player()
	var base_x: float = p.global_position.x if p != null else float(a.WIDTH) * 0.5
	var dir_s: float = float(p.facing if (p != null and p.facing != 0) else 1)
	var cur_w: int = maxi(int(a.waves.wave), 1)
	count = clampi(count, 1, room)
	for i in count:
		var e: Node2D = a.waves.SCRIPTS[type_id].new()
		e.is_dummy = true
		e.dummy_immortal = _dummy_immortal
		e.dummy_passive = _dummy_passive
		e.hp_mult = a.waves.hp_mult(cur_w)
		e.speed_mult = a.waves.speed_mult(cur_w)
		e.aggression = a.waves.aggression(cur_w)
		e.add_to_group("dev_dummies")
		a.add_child(e)
		var step := 22.0 * float(i % 20)
		var side := dir_s if (i % 2 == 0 or count <= 3) else -dir_s
		var sx := clampf(base_x + side * (70.0 + step) + randf_range(-8.0, 8.0), 54.0, float(a.WIDTH) - 54.0)
		var sy := (float(a.FLOOR_Y) - 115.0 - float((i % 4) * 18)) if bool(e.flying) else (float(a.FLOOR_Y) - 2.0)
		e.global_position = Vector2(sx, sy)
		if i < 12:
			Fx.ring(e.global_position + Vector2(0.0, -float(e.height) * 0.5), Color("7fe08a") if _dummy_immortal else Color("ffd36b"))
		out.append(e)
	return out

## Menghapus dummy dari arena (count < 0 = hapus semua yang cocok; filter_type = "" berarti semua jenis).
func despawn_dummies(count := -1, filter_type := "") -> int:
	var list: Array = []
	for d in get_tree().get_nodes_in_group("dev_dummies"):
		if not is_instance_valid(d):
			continue
		if filter_type != "" and String(d.get("type_id")) != filter_type:
			continue
		list.append(d)
	var removed := 0
	if count < 0:
		for d in list:
			d.remove_from_group("dev_dummies")
			d.remove_from_group("enemies")
			d.queue_free()
			removed += 1
	else:
		# Hapus dari yang paling baru dispawn terlebih dahulu
		var n := mini(count, list.size())
		for i in n:
			var d = list[list.size() - 1 - i]
			d.remove_from_group("dev_dummies")
			d.remove_from_group("enemies")
			d.queue_free()
			removed += 1
	return removed

func _stepper(parent: Node, id: String, key: String) -> void:
	var u: Dictionary = GameConfig.UPGRADES[key]
	var minus := UI.button(parent, "-", func(): _set_level(id, key, Progress.level(id, key) - 1), 11)
	var lab := UI.label(parent, "%s %d/%d" % [String(u.name).split(" ")[0], Progress.level(id, key), int(u.max)], 10)
	lab.custom_minimum_size.x = 56.0
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.button(parent, "+", func(): _set_level(id, key, Progress.level(id, key) + 1), 11)
	minus.custom_minimum_size.x = 22.0
	var sp := Control.new()
	sp.custom_minimum_size.x = 6.0
	parent.add_child(sp)

func _set_level(id: String, key: String, lv: int) -> void:
	if not Progress.upgrades.has(id):
		Progress.upgrades[id] = {}
	Progress.upgrades[id][key] = clampi(lv, 0, int(GameConfig.UPGRADES[key].max))
	Progress.changed.emit()
	_rebuild()

func _all_upgrades(maxed: bool) -> void:
	for id in Settings.slots:
		for key in GameConfig.UPGRADES:
			if not Progress.upgrades.has(id):
				Progress.upgrades[id] = {}
			Progress.upgrades[id][key] = int(GameConfig.UPGRADES[key].max) if maxed else 0
	Progress.changed.emit()
	_rebuild()

## Langsung ke wave boss: tanpa kroco, langsung pindah ke map boss-nya & mulai wave.
func _jump_boss(n: int) -> void:
	Progress.dev_boss_only = true
	_jump(n)

func _heal() -> void:
	var p := _player()
	if p:
		p.health.heal(p.health.max_health)

func _jump(n: int) -> void:
	if not Progress.dev_mode:
		return
	var a := _arena()
	if a == null:
		return
	n = maxi(n, 1)
	if is_instance_valid(a.get("hazards")):
		a.hazards.clear()
	a.waves.jump_to_wave(n)
	a.update_area_time(true)
	var p := _player()
	if p != null:
		p.global_position = Vector2(155.0, float(a.FLOOR_Y))
		p.velocity = Vector2.ZERO
	close()
	a.waves.start_next_wave()
