extends Node
## Tutorial (F8): 21 langkah KECIL di arena biasa tanpa wave. Satu langkah = satu mekanik = satu misi wajib
## (misi hanya selesai kalau mekanik itu benar-benar dipakai). Penghitung dari Stats.tutorial_event.
## Pemain tidak bisa mati (player.gd). Bisa dilewati / diulang lewat menu jeda.
## Kartu kecil di pojok kanan bawah kotak uang: judul, 1 kalimat penjelasan, tombol & combo, MISI (hijau).
## Nama tombol selalu dari Settings.action_text (ikut rebind).

const UI := preload("res://scripts/ui/ui_util.gd")
const PAGES := preload("res://scripts/ui/menu_pages.gd")
const PICKUP := preload("res://scripts/items/pickup.gd")
const BOX_RIGHT := 634.0   # kartu menempel di pojok kanan, tepat di bawah kotak uang (Rp)
const BOX_Y := 34.0
const BOX_W := 240.0
## Nama tombol mouse (Settings.event_text) -> keycap gaya mouse (kuning).
const MOUSE_CAPS := {"Klik Kiri": "LMB", "Klik Kanan": "RMB", "Klik Tengah": "MMB", "Mouse 4": "M4", "Mouse 5": "M5"}

var arena
var player
var step := -1
var counts := {}
var done := false
var _spawned: Array = []
var _step_t := 0.0
var _tick_t := 0.0
var _layer: CanvasLayer
var _root: Control
var _box: PanelContainer
var _title: Label
var _body: Label
var _mission: Label
var _step_fill: ColorRect
var _keys_row: VBoxContainer   # satu baris per tombol / combo
var _last_step := -2

func _k(action: String) -> String:
	return Settings.action_text(action)

## Definisi langkah. "keys": baris tombol (lihat _add_key_row), "text": 1 kalimat penjelasan (boleh kosong),
## "mission": suruhan misi (hijau), "goals": {kejadian: jumlah}, "setup"/"tick": fungsi persiapan / tiap frame.
func steps() -> Array:
	return [
		{"title": "Gerak", "keys": [[["@move_left", "/", "@move_right"], "jalan"]], "text": "",
			"mission": "Jalan ke kiri dan ke kanan.", "goals": {"walk_left": 1, "walk_right": 1}},
		{"title": "Lompat", "keys": [[["@jump"], "lompat"], [["@jump~tahan"], "lompat lebih tinggi"]],
			"text": "Naik lewat platform yang bertingkat.",
			"mission": "Naik ke platform paling atas.", "goals": {"climb": 1}},
		{"title": "Jongkok & turun", "keys": [[["@crouch"], "jongkok"], [["@crouch~2x cepat"], "turun 1 tingkat platform"]],
			"text": "",
			"mission": "Jongkok sekali, lalu naik ke platform dan turun menembusnya.", "goals": {"crouch": 1, "drop_land": 1}, "ordered": true},
		{"title": "Dash", "keys": [[["@dash"], "dash"]], "text": "Gelombang tanah TIDAK bisa diblok. Selama dash kamu KEBAL: serangan lewat begitu saja.",
			"mission": "Dash menembus 3 gelombang tanah dari boss.", "goals": {"dodge": 3},
			"setup": "_setup_slammer", "tick": "_tick_slammer"},
		{"title": "Menembak", "keys": [[["@shoot"], "tembak ke arah mouse"]], "text": "",
			"mission": "Tembak musuh 3 kali.", "goals": {"shot_hits": 3}, "setup": "_setup_target"},
		{"title": "Amunisi & reload", "keys": [[["@reload"], "reload"]],
			"text": "Amunisi TERBATAS: ambil kotak amunisi yang jatuh.",
			"mission": "Ambil kotak amunisi, lalu reload.", "goals": {"pickup_ammo": 1, "reload": 1}, "ordered": true,
			"setup": "_setup_ammo"},
		{"title": "Ganti senjata", "keys": [[["#1", "-", "#4"], "pilih senjata"], [["#Scroll"], "senjata berikut / sebelumnya"]],
			"text": "",
			"mission": "Tembakkan keempat senjata: Handgun, TMP, Shotgun, Sniper.",
			"goals": {"fired_handgun": 1, "fired_tmp": 1, "fired_shotgun": 1, "fired_sniper": 1}, "setup": "_setup_target"},
		{"title": "Roda senjata", "keys": [[["@weapon_wheel~tahan", "+", "geser mouse"], "pilih senjata"]],
			"text": "Waktu melambat sebentar selama roda terbuka.",
			"mission": "Pilih senjata lewat roda 2 kali.", "goals": {"wheel_pick": 2}},
		{"title": "Senjata sebelumnya", "keys": [[["@weapon_wheel~ketuk"], "kembali ke senjata sebelumnya"]],
			"text": "",
			"mission": "Ketuk %s sekali (tanpa geser mouse)." % _k("weapon_wheel"), "goals": {"wheel_tap": 1}},
		{"title": "Perisai", "keys": [[["@block~tahan"], "perisai"]],
			"text": "Menahan serangan dari depan. Meter habis = perisai pecah.",
			"mission": "Tahan 3 serangan dengan perisai.", "goals": {"blocks": 3}, "setup": "_setup_attacker"},
		{"title": "Tebas balik", "keys": [[["@block~tahan", "+", "@shoot~klik"], "tebas balik"]],
			"text": "Cara utama pisau: tahan perisai, lalu balas menebas saat musuh menyerang.",
			"mission": "Tahan serangan musuh, lalu tebas balik sampai kena 2 kali.", "goals": {"counter_hits": 2},
			"setup": "_setup_counter_enemy"},
		{"title": "Pisau cepat", "keys": [[["@melee"], "tebas pisau tanpa perisai"]],
			"text": "Pisau x3 ke musuh TERHUYUNG (bintang kuning berputar).",
			"mission": "Bunuh musuh yang terhuyung dengan %s." % _k("melee"),
			"goals": {"knife_c_kills": 1}, "setup": "_setup_knife", "tick": "_tick_stagger"},
		{"title": "Membaca serangan", "keys": [[["@block~tahan"], "blok serangan biasa"], [["@dash"], "hindari serangan berat"]],
			"text": "Ancang-ancang lama + gemuruh = serangan BERAT: dash atau lompat.",
			"mission": "Blok 2 serangan, lalu hindari 1 serangan dengan dash.", "goals": {"blocks": 2, "dodge": 1},
			"setup": "_setup_warden", "timeout": 35.0},
		{"title": "Blok sempurna", "keys": [[["@block~tepat saat musuh diam"], "blok sempurna"]],
			"text": "Gratis tanpa meter + mengisi Murka. Spam tidak dihitung.",
			"mission": "Lakukan blok sempurna 3 kali.", "goals": {"perfect_blocks": 3}, "setup": "_setup_attacker"},
		{"title": "Heal", "keys": [[["@item_heal"], "heal 35%"]], "text": "",
			"mission": "Pakai heal sekali.", "goals": {"heals": 1}, "setup": "_setup_heal"},
		{"title": "Granat", "keys": [[["@throw_grenade~ketuk"], "lempar ke depan kaki"], [["@throw_grenade~tahan"], "bidik, lepas = lempar"],
			[["@block~saat menahan"], "batal (ketuk tak bisa)"], [["@grenade_swap"], "ganti frag / flash"]],
			"text": "",
			"mission": "Lempar frag, ganti flash, lempar flash.", "goals": {"frags": 1, "grenade_swap": 1, "flashes": 1}, "ordered": true,
			"setup": "_setup_items"},
		{"title": "Mode Murka", "keys": [[["@ulti"], "nyalakan / matikan Murka"], [["@shoot"], "tebas (3x beruntun = combo)"]],
			"text": "Bar Murka terisi dari bertarung.",
			"mission": "Nyalakan Murka, lalu tebas 3x beruntun.", "goals": {"fury_activations": 1, "fury_combo": 1}, "ordered": true,
			"setup": "_setup_fury", "tick": "_tick_fury"},
		{"title": "Jurus Murka", "keys": [[["di udara:", "@crouch~tahan", "+", "@shoot"], "hantam tanah"], [["@shoot", "+", "@block"], "putaran"], [["@block"], "tarik rantai"]],
			"text": "Murka mati? Tekan %s lagi." % _k("ulti"),
			"mission": "Coba hantam tanah, putaran, dan tarik rantai.", "goals": {"fury_slam": 1, "fury_spin": 1, "fury_chain": 1},
			"setup": "_setup_fury", "tick": "_tick_fury"},
		{"title": "Bazoka", "keys": [[["@bazooka"], "angkat bazoka"], [["@shoot~saat siap"], "tembak roket"]],
			"text": "Kena LANGSUNG = mati seketika, bahkan boss. Sekali pakai.",
			"mission": "Tembakkan bazoka gratis ini.", "goals": {"bazookas": 1}, "setup": "_setup_bazooka"},
		{"title": "Merchant", "keys": [[["@interact~dekat merchant"], "buka toko"]],
			"text": "Merchant buka di jeda antar-wave: beli barang atau upgrade senjata.",
			"mission": "Ambil uang, buka toko, lalu beli 1 barang.", "goals": {"pickup_cash": 1, "shop_opens": 1, "spend": 1}, "ordered": true,
			"setup": "_setup_money"},
		{"title": "Ujian", "keys": [], "text": "Damage musuh dikurangi. Pakai semua yang sudah dipelajari!",
			"mission": "Kalahkan 5 musuh sungguhan.", "goals": {"kills": 5}, "setup": "_setup_exam"},
	]

func _ready() -> void:
	arena = get_parent()
	player = arena.player
	Stats.tutorial_event.connect(_on_event)
	_build_ui()
	# perlengkapan latihan: amunisi penuh
	for id in player.weapons.ids:
		var s := Progress.effective(id)
		player.weapons.mags[id] = int(s.mag_size)
		player.weapons.reserves[id] = int(s.max_reserve)
	player.weapons.changed.emit()
	start_step.call_deferred(0)

func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 12   # di bawah HUD (13): roda senjata tergambar di atas kartu
	add_child(_layer)
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_root)
	_box = PanelContainer.new()
	_box.name = "TutorialBox"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UI._make_box(Color(0.045, 0.060, 0.102, 0.94), Color("6ee8ff"), 1, 3, 7, 4, 5)
	sb.border_width_top = 2
	sb.border_width_left = 3
	_box.add_theme_stylebox_override("panel", sb)
	_box.custom_minimum_size = Vector2(BOX_W, 0)
	_box.position = Vector2(BOX_RIGHT - BOX_W, BOX_Y)
	_root.add_child(_box)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(vb)

	# Judul + petunjuk Esc
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(hdr)
	_title = UI.label(hdr, "", 9, Color("6ee8ff"))
	_title.add_theme_font_override("font", UI.title_font())
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var esc_p := PAGES._pill(hdr, "[ESC] Lewati", Color("9aa8bd"), Color(0.04, 0.05, 0.09, 0.9), Color(0.28, 0.36, 0.48, 0.8), 7)
	esc_p.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Bar progres langkah
	var pbg := ColorRect.new()
	pbg.color = Color(0.03, 0.04, 0.07, 0.92)
	pbg.custom_minimum_size = Vector2(0, 3)
	pbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(pbg)
	_step_fill = ColorRect.new()
	_step_fill.color = Color("6ee8ff")
	_step_fill.anchor_bottom = 1.0
	_step_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pbg.add_child(_step_fill)

	# 1 kalimat penjelasan mekanik
	_body = UI.label(vb, "", 9, Color("eef3fa"))
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size.x = BOX_W - 16.0
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Tombol & combo
	_keys_row = VBoxContainer.new()
	_keys_row.add_theme_constant_override("separation", 2)
	_keys_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_keys_row)

	# Misi (hijau) + hitungan, selalu paling bawah
	_mission = UI.label(vb, "", 9, Color("86f7a8"))
	_mission.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mission.custom_minimum_size.x = BOX_W - 16.0
	_mission.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _add_keycap(parent: Node, key_txt: String, is_mouse := false) -> void:
	var cap := PanelContainer.new()
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := Color(0.14, 0.12, 0.07, 0.96) if is_mouse else Color(0.11, 0.14, 0.21, 0.98)
	var bd := UI.COL_ACCENT if is_mouse else Color("6ee8ff")
	var sb := UI._make_box(bg, bd, 1, 2, 5, 1)
	sb.border_width_bottom = 2
	cap.add_theme_stylebox_override("panel", sb)
	parent.add_child(cap)
	var l := UI.label(cap, key_txt.to_upper(), 7, UI.COL_ACCENT if is_mouse else Color("eef6ff"))
	l.add_theme_font_override("font", UI.title_font())
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE

## Satu baris tombol. Token combo:
##   "@aksi"          -> keycap tombol aksi itu (nama dari Settings, ikut rebind)
##   "@aksi~catatan"  -> keycap + catatan kecil kuning di belakangnya (mis. "tahan", "ketuk")
##   "#teks"          -> keycap bertuliskan teks itu apa adanya (mis. "#1", "#Scroll")
##   lainnya          -> teks abu-abu biasa (mis. "+", "di udara:")
func _add_key_row(combo: Array, desc: String) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 3)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_keys_row.add_child(line)
	for t in combo:
		var tok := String(t)
		if tok.begins_with("@"):
			var parts := tok.substr(1).split("~")
			var key_name := _k(parts[0])
			_add_keycap(line, key_name, MOUSE_CAPS.has(key_name))
			if parts.size() > 1:
				var note := UI.label(line, parts[1], 8, Color("ffd36b"))
				note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		elif tok.begins_with("#"):
			_add_keycap(line, tok.substr(1), false)
		else:
			var g := UI.label(line, tok, 8, Color("9aa8bd"))
			g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var eq := UI.label(line, "=", 8, Color("6ee8ff"))
	eq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var d := UI.label(line, desc, 8, Color("eef3fa"))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.custom_minimum_size.x = 50.0
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE

func start_step(i: int) -> void:
	_clear_spawned()
	step = i
	counts = {}
	_last_event_t = {}
	_drop_from_y = INF
	_step_t = 0.0
	_tick_t = 0.0
	if i >= steps().size():
		_complete()
		return
	var s: Dictionary = steps()[i]
	if String(s.get("setup", "")) != "":
		call(String(s.setup))
	_refresh()
	Sfx.play("ui_click", -4.0, 1.2)

func restart_step() -> void:
	start_step(maxi(step, 0))

## Hitungan misi: jumlah semua sasaran yang sudah tercapai / jumlah yang dibutuhkan.
func mission_progress() -> Vector2i:
	if step < 0 or step >= steps().size():
		return Vector2i.ZERO
	var s: Dictionary = steps()[step]
	var have := 0
	var need := 0
	for g in s.goals:
		var n := int(s.goals[g])
		need += n
		have += mini(int(counts.get(g, 0)), n)
	return Vector2i(have, need)

func _refresh() -> void:
	if step < 0 or step >= steps().size():
		return
	var all_steps := steps()
	var s: Dictionary = all_steps[step]
	var step_changed := (step != _last_step)
	_last_step = step

	_title.text = "TUTORIAL %d/%d — %s" % [step + 1, all_steps.size(), String(s.title).to_upper()]
	_step_fill.anchor_right = clampf(float(step + 1) / float(maxi(1, all_steps.size())), 0.0, 1.0)
	_body.text = String(s.get("text", ""))
	_body.visible = _body.text != ""
	var pr := mission_progress()
	_mission.text = "MISI: %s  (%d/%d)" % [String(s.mission), pr.x, pr.y]

	UI.clear(_keys_row)
	var rows: Array = s.get("keys", [])
	_keys_row.visible = not rows.is_empty()
	for r in rows:
		_add_key_row(Array(r[0]), String(r[1]))

	if not step_changed:   # hitungan bertambah: misi berkedip sebentar
		_mission.modulate = Color(1.6, 1.6, 1.2, 1.0)
		create_tween().tween_property(_mission, "modulate", Color.WHITE, 0.3)
	elif is_instance_valid(_box):   # transisi masuk halus antar-langkah
		_box.position.y = BOX_Y - 8.0
		_box.modulate.a = 0.65
		var tw := create_tween()
		tw.tween_property(_box, "position:y", BOX_Y, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_box, "modulate:a", 1.0, 0.18)

## Satu gerakan = satu hitungan. Kejadian yang sama dalam jeda ini diabaikan (mis. satu serangan
## boss yang mengenai perisai beberapa frame, atau 8 butir shotgun dari satu tembakan).
const EVENT_GAP := {"blocks": 0.5, "perfect_blocks": 0.5, "dodge": 0.5, "shot_hits": 0.15, "counter_hits": 0.3, "kills": 0.0}
const EVENT_GAP_DEFAULT := 0.3
var _last_event_t := {}
var _wait_exit := false   # tutorial selesai, menunggu pemain menekan tombol keluar
var _drop_from_y := INF   # tinggi pemain saat mulai turun dari platform (INF = tidak sedang turun)

func _on_event(key: String) -> void:
	if done or step < 0 or step >= steps().size():
		return
	if key == "drop":   # turun baru dihitung kalau benar-benar mulai dari platform (lihat _physics_process)
		_drop_from_y = player.global_position.y if player.global_position.y < float(arena.FLOOR_Y) - 20.0 else INF
	var s: Dictionary = steps()[step]
	if not s.goals.has(key):
		return
	if int(counts.get(key, 0)) >= int(s.goals[key]):
		return
	# misi berurutan: sasaran baru dihitung setelah semua sasaran sebelumnya selesai
	if bool(s.get("ordered", false)):
		for g in s.goals:
			if String(g) == key:
				break
			if int(counts.get(g, 0)) < int(s.goals[g]):
				return
	var now := Time.get_ticks_msec() / 1000.0
	var gap := float(EVENT_GAP.get(key, EVENT_GAP_DEFAULT))
	if gap > 0.0 and now - float(_last_event_t.get(key, -99.0)) < gap:
		return
	_last_event_t[key] = now
	counts[key] = int(counts.get(key, 0)) + 1
	_refresh()
	_check_done()

func _check_done() -> void:
	var s: Dictionary = steps()[step]
	for g in s.goals:
		if int(counts.get(g, 0)) < int(s.goals[g]):
			return
	Sfx.play("pickup", -2.0, 1.3)
	Fx.popup(player.global_position + Vector2(0.0, -64.0), "BAGUS!", Color("7fe08a"))
	var nxt := step + 1
	step = -1   # cegah hitungan ganda selama jeda singkat
	get_tree().create_timer(0.9, false).timeout.connect(func(): start_step(nxt))

## Kartu selalu pas dengan isinya dan menempel di kanan. Tidak pernah memudar: roda senjata
## (lapisan HUD) digambar DI ATAS kartu.
func _process(_delta: float) -> void:
	if not is_instance_valid(_box) or not is_instance_valid(_root):
		return
	if _wait_exit and not get_tree().paused and Input.is_action_just_pressed("interact"):
		_wait_exit = false
		finish(false)
		return
	_box.reset_size()
	_box.position.x = BOX_RIGHT - _box.size.x

func _physics_process(delta: float) -> void:
	if done or step < 0 or step >= steps().size():
		return
	_step_t += delta
	var s: Dictionary = steps()[step]
	_refill_supplies(s)
	# syarat gerak / posisi (dicek di sini, bukan lewat kejadian)
	if s.goals.has("walk_left") and player.is_on_floor() and player.velocity.x < -30.0 and int(counts.get("walk_left", 0)) == 0:
		_on_event("walk_left")
	if step >= 0 and s.goals.has("walk_right") and player.is_on_floor() and player.velocity.x > 30.0 and int(counts.get("walk_right", 0)) == 0:
		_on_event("walk_right")
	if step >= 0 and s.goals.has("crouch") and player.crouching and int(counts.get("crouch", 0)) == 0:
		_on_event("crouch")
	if s.goals.has("drop_land") and _drop_from_y < INF and player.is_on_floor() \
			and player.global_position.y > _drop_from_y + 20.0:
		_drop_from_y = INF
		_on_event("drop_land")
	if step >= 0 and s.goals.has("climb") and int(counts.get("climb", 0)) == 0 and player.is_on_floor() and player.global_position.y <= 200.0:
		_on_event("climb")
	if step >= 0 and s.has("timeout") and _step_t >= float(s.timeout):
		for g in s.goals:
			counts[g] = int(s.goals[g])
		_refresh()
		_check_done()
		return
	if step >= 0 and String(s.get("tick", "")) != "":
		_tick_t += delta
		call(String(s.tick), delta)

## Tutorial tidak boleh macet karena perlengkapan habis: cadangan amunisi diisi lagi (kecuali di langkah
## Amunisi, yang memang sengaja kosong), dan barang yang diwajibkan misi diisi lagi selama misinya belum selesai.
func _refill_supplies(s: Dictionary) -> void:
	if not s.goals.has("pickup_ammo"):
		var ammo_changed := false
		for id in player.weapons.ids:
			var ws := Progress.effective(id)
			if int(player.weapons.reserves.get(id, 0)) < int(ws.mag_size):
				player.weapons.reserves[id] = int(ws.max_reserve)
				ammo_changed = true
		if ammo_changed:
			player.weapons.changed.emit()
	var need := {"frags": "frag", "flashes": "flash", "heals": "heal"}
	var inv_changed := false
	for g in need:
		var item: String = need[g]
		if s.goals.has(g) and int(counts.get(g, 0)) < int(s.goals[g]) and player.inventory.count(item) <= 0:
			player.inventory.items[item] = 1
			inv_changed = true
	if inv_changed:
		player.inventory.changed.emit()
	if s.goals.has("heals") and int(counts.get("heals", 0)) < int(s.goals.heals):
		player.health.current = minf(player.health.current, 60.0)   # heal tetap bisa dipakai

# ---------- persiapan tiap langkah ----------
func _spawn(type_id: String, x: float, immortal := true, passive := true, dummy := true) -> Node2D:
	var e: Node2D = arena.waves.SCRIPTS[type_id].new()
	e.is_dummy = dummy
	e.dummy_immortal = immortal
	e.dummy_passive = passive
	e.hp_mult = 1.0
	e.aggression = 1.3
	arena.add_child(e)
	e.global_position = Vector2(clampf(x, 60.0, float(arena.WIDTH) - 60.0), float(arena.FLOOR_Y) - 2.0)
	e.died.connect(_on_tut_enemy_died)
	_spawned.append(e)
	Fx.ring(e.global_position + Vector2(0.0, -20.0), Color("7fe08a"))
	return e

func _on_tut_enemy_died(e) -> void:
	if bool(e.get_meta("knife_hit", false)):
		_on_event("knife_kills")
		if bool(player.get("last_melee_from_key")):
			_on_event("knife_c_kills")   # kill pisau lewat tombol pisau (bukan tebas balik)
	_on_event("kills")
	var w: float = e.global_position.x
	var p: Node2D = PICKUP.new()   # kill pisau / ujian: amunisi seperti game sungguhan
	arena.add_child(p)
	p.global_position = Vector2(w, float(arena.FLOOR_Y))
	p.setup("ammo", String(player.weapons.current_id()), 0)
	_spawned.append(p)

func _front_x(dist: float) -> float:
	return player.global_position.x + dist * float(player.facing if player.facing != 0 else 1)

func _setup_target() -> void:
	_spawn("basic", _front_x(160.0))

func _setup_ammo() -> void:
	_setup_target()
	var p: Node2D = PICKUP.new()
	arena.add_child(p)
	p.global_position = Vector2(_front_x(70.0), float(arena.FLOOR_Y))
	p.setup("ammo", "handgun", 0)
	_spawned.append(p)
	# pegang handgun dengan magasin hampir kosong & cadangan habis: reload baru bisa SETELAH ambil amunisi
	var hi: int = player.weapons.ids.find("handgun")
	if hi >= 0:
		player.weapons.switch_to(hi)
	player.weapons.mags["handgun"] = 2
	player.weapons.reserves["handgun"] = 0
	player.weapons.changed.emit()

func _setup_knife() -> void:
	var e := _spawn("basic", _front_x(70.0), false, true)
	e.stagger(3.0)

func _tick_stagger(_delta: float) -> void:
	if _tick_t >= 2.5:
		_tick_t = 0.0
		for e in _spawned:
			if is_instance_valid(e) and e.has_method("stagger") and not bool(e.get("dead")):
				e.stagger(3.0)
		var alive := _spawned.filter(func(e): return is_instance_valid(e) and e.has_method("stagger") and not bool(e.get("dead")))
		if alive.is_empty():
			_setup_knife()

## Tebas balik: musuh yang MENYERANG dekat di depan (kebal mati), jadi pemain menahan lalu membalas.
func _setup_counter_enemy() -> void:
	player.shield_meter = float(Progress.shield_stats().max)
	_spawn("basic", _front_x(45.0), true, false)

func _setup_attacker() -> void:
	player.shield_meter = float(Progress.shield_stats().max)
	_spawn("basic", _front_x(90.0), true, false)

func _setup_warden() -> void:
	player.shield_meter = float(Progress.shield_stats().max)
	var w := _spawn("warden", _front_x(220.0), true, false)
	w.max_phase = 3
	w.phase = 3

func _setup_heal() -> void:
	player.inventory.items["heal"] = maxi(player.inventory.count("heal"), 1)
	player.inventory.changed.emit()
	player.health.current = minf(player.health.current, 60.0)

func _setup_items() -> void:
	for k in ["frag", "flash"]:
		player.inventory.items[k] = maxi(player.inventory.count(k), 1)
	player.grenade_type = "frag"
	player.grenade_changed.emit()
	player.inventory.changed.emit()
	_spawn("basic", _front_x(150.0))
	_spawn("basic", _front_x(180.0))

func _setup_fury() -> void:
	player.fury.meter = float(GameConfig.FURY.max)
	for i in 3:
		_spawn("basic", _front_x(90.0 + 50.0 * i))

func _tick_fury(_delta: float) -> void:
	if not player.fury.is_on() and player.fury.state == "idle" and player.fury.meter < float(GameConfig.FURY.max):
		player.fury.meter = float(GameConfig.FURY.max)   # habis sebelum semua jurus dicoba: isi lagi

func _setup_bazooka() -> void:
	Progress.bazooka = maxi(Progress.bazooka, 1)
	_spawn("basic", _front_x(200.0))

func _setup_money() -> void:
	Progress.money = 0
	for i in 3:
		var p: Node2D = PICKUP.new()
		arena.add_child(p)
		p.global_position = Vector2(_front_x(50.0 + 20.0 * i), float(arena.FLOOR_Y))
		p.setup("cash", "", 100)
		_spawned.append(p)
	for k in ["heal", "frag", "flash"]:
		player.inventory.items[k] = 0
	player.inventory.changed.emit()
	if is_instance_valid(arena.merchant):
		arena.merchant.set_open(true, true)

func _setup_exam() -> void:
	Balance.enemy_dmg_mult = 0.5
	for i in 5:
		var side := 1.0 if i % 2 == 0 else -1.0
		_spawn("basic", player.global_position.x + side * (160.0 + 40.0 * i), false, false, false)

## Langkah dash: Warden (boss wave 5) hanya memakai pukulan ke tanah -> gelombang tanah ke arah pemain.
func _setup_slammer() -> void:
	var w := _spawn("warden", _front_x(220.0), true, false)
	w.max_phase = 3
	w.phase = 1

func _tick_slammer(_delta: float) -> void:
	for w in _spawned:
		if is_instance_valid(w) and w.get("_bag") != null:
			w._bag.assign(["slam", "slam", "slam"])
			w._hist.clear()
			if String(w._card) != "" and String(w._card) != "slam":
				w._card = "slam"

func _clear_spawned() -> void:
	for n in _spawned:
		if is_instance_valid(n):
			n.queue_free()
	_spawned.clear()
	Balance.enemy_dmg_mult = 1.0

# ---------- selesai / lewati ----------
func _complete() -> void:
	done = true
	_title.text = "TUTORIAL SELESAI!"
	_body.text = "Kamu siap. Ingat: boss memang akan membunuhmu beberapa kali sampai polanya terbaca."
	_body.visible = true
	_keys_row.visible = false
	_mission.text = "Tekan %s untuk keluar dari tutorial." % Settings.action_text("interact")
	_mission.visible = true
	Sfx.play("parry", -2.0, 0.8)
	if is_instance_valid(arena.merchant):
		arena.merchant.set_open(false, true)   # tombol keluar = tombol toko: jangan sampai membuka toko
	_wait_exit = true   # tidak keluar otomatis: pemain menekan tombol sendiri setelah selesai membaca

## skipped = dilewati dari menu jeda (tidak membuka achievement).
func finish(skipped: bool) -> void:
	done = true
	_clear_spawned()
	var then_campaign := Progress.tutorial_then_campaign
	var diff := Progress.difficulty
	var muts: Array = Progress.mutators.duplicate()
	var tier := Progress.mutator_tier
	Progress.mode = "campaign"
	if not skipped and Profiles.has_active():
		Profiles.data["tutorial_done"] = true
		Stats.unlock("tutorial")
		Profiles.save_data()
	get_tree().paused = false
	if then_campaign:
		Progress.new_game(diff, muts, tier)
		Progress.delete_checkpoint()
		get_tree().reload_current_scene()
	else:
		Progress.new_game(diff)
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
