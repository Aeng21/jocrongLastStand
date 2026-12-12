extends Node
## Tutorial lengkap (F8): 13 langkah di arena biasa tanpa wave. Tiap langkah selesai otomatis saat
## syaratnya terpenuhi (penghitung dari Stats.tutorial_event). Pemain tidak bisa mati (player.gd).
## Bisa dilewati / diulang lewat menu jeda. Teks tombol selalu dari Settings.action_text (ikut rebind).
## Tampilan kotak instruksi = dasar; versi final: docs/prompt_antigravity_visual.md bagian V8.

const UI := preload("res://scripts/ui/ui_util.gd")
const PAGES := preload("res://scripts/ui/menu_pages.gd")
const PICKUP := preload("res://scripts/items/pickup.gd")
const PROJ := preload("res://scripts/projectiles/enemy_projectile.gd")
const LABELS := {
	"climb": "Naik ke platform teratas", "crouch": "Jongkok", "dodge": "Dash menembus peluru",
	"headshots": "Headshot", "reload": "Reload", "pickup_ammo": "Ambil amunisi",
	"fired_handgun": "Tembak Handgun", "fired_tmp": "Tembak TMP", "fired_shotgun": "Tembak Shotgun",
	"fired_sniper": "Tembak Sniper", "knife_kills": "Bunuh dengan pisau", "blocks": "Blok serangan",
	"perfect_blocks": "Blok sempurna", "heals": "Pakai heal", "frags": "Lempar frag", "flashes": "Lempar flash",
	"fury_activations": "Aktifkan Murka", "fury_slash": "Tebas", "fury_combo": "Combo ke-3",
	"fury_slam": "Hantam tanah", "fury_spin": "Putaran", "fury_chain": "Tarik rantai",
	"bazookas": "Tembakkan bazoka", "pickup_cash": "Ambil uang", "shop_opens": "Buka toko",
	"spend": "Beli 1 barang", "kills": "Kalahkan musuh", "survive": "Bertahan 30 detik",
}

var arena
var player
var step := -1
var counts := {}
var done := false
var _spawned: Array = []
var _step_t := 0.0
var _tick_t := 0.0
var _layer: CanvasLayer
var _box: PanelContainer
var _title: Label
var _body: Label
var _prog: Label
var _step_fill: ColorRect
var _keys_row: HBoxContainer
var _goals_row: HFlowContainer
var _last_step := -2
var _done_goals := {}

func _k(action: String) -> String:
	return Settings.action_text(action)

## Definisi 13 langkah: judul, teks, sasaran {kejadian: jumlah}, dan nama fungsi persiapan/tiap-frame.
func steps() -> Array:
	return [
		{"title": "Gerak, lompat, jongkok", "goals": {"crouch": 1, "climb": 1}, "setup": "",
			"text": "[%s]/[%s] gerak, [%s] lompat (tahan = lebih tinggi), [%s] jongkok.\nJongkok sekali, lalu naik tangga platform sampai paling atas." % [_k("move_left"), _k("move_right"), _k("jump"), _k("crouch")]},
		{"title": "Dash", "goals": {"dodge": 3}, "setup": "", "tick": "_tick_bullets",
			"text": "[%s] = dash. Selama dash kamu KEBAL.\nDash menembus 3 peluru merah yang datang." % _k("dash")},
		{"title": "Reload & amunisi", "goals": {"reload": 1, "pickup_ammo": 1}, "setup": "_setup_ammo",
			"text": "[%s] = reload. Amunisi TERBATAS: ambil kotak amunisi yang dijatuhkan musuh.\nKalau lama tidak dapat, amunisi dijamin jatuh. Reload sekali, lalu ambil amunisi." % _k("reload")},
		{"title": "Ganti senjata", "goals": {"fired_handgun": 1, "fired_tmp": 1, "fired_shotgun": 1, "fired_sniper": 1}, "setup": "_setup_target",
			"text": "Klik kiri menembak ke arah mouse. Ganti senjata: tombol [1]-[4] atau roda mouse.\nTahan [%s] + geser mouse = roda senjata (waktu melambat sebentar). Ketuk [%s] = kembali ke senjata sebelumnya.\nTembakkan keempat senjata: Handgun, TMP, Shotgun, Sniper." % [_k("weapon_wheel"), _k("weapon_wheel")]},
		{"title": "Pisau", "goals": {"knife_kills": 1}, "setup": "_setup_knife", "tick": "_tick_stagger",
			"text": "[%s] = tebas pisau. Damage x3 ke musuh yang TERHUYUNG (bintang kuning berputar).\nKill dengan pisau selalu menjatuhkan amunisi. Bunuh boneka yang terhuyung dengan pisau." % _k("melee")},
		{"title": "Perisai", "goals": {"blocks": 3}, "setup": "_setup_attacker",
			"text": "Tahan [%s] = PERISAI (menahan serangan dari depan).\nSaat perisai terangkat, [%s] = TEBAS BALIK: perisai turun sebentar lalu naik lagi selama tombol perisai masih ditahan.\nTiap blok memakan meter perisai; meter kosong = perisai pecah. Tahan 3 serangan." % [_k("block"), _k("shoot")]},
		{"title": "Membaca serangan", "goals": {"blocks": 2, "dodge": 1}, "setup": "_setup_warden", "timeout": 35.0,
			"text": "Tidak ada tanda: baca GERAKAN musuh. Tiap serangan ditarik dulu, DIAM sesaat di puncak, lalu memukul.\nAncang-ancang singkat = serangan biasa (bisa diblok). Ancang-ancang lama + gemuruh = serangan BERAT:\nseruduk/sapuan (blok memakan 3x meter) atau hantaman tanah/ledakan/sinar (TIDAK bisa diblok: dash/lompat).\nBlok 2 serangan, hindari 1 dengan dash."},
		{"title": "Blok sempurna", "goals": {"perfect_blocks": 3}, "setup": "_setup_attacker",
			"text": "Angkat perisai TEPAT saat musuh diam di puncak ancang-ancang = BLOK SEMPURNA:\ngratis tanpa memakan meter, dan mengisi bar Murka. Spam perisai TIDAK memberi blok sempurna\n(tunggu PARRY di bar perisai menyala). Blok sempurna yang berhasil langsung siap lagi. Lakukan 3 kali."},
		{"title": "Item", "goals": {"heals": 1, "frags": 1, "flashes": 1}, "setup": "_setup_items",
			"text": "[%s] = heal 35%%.  [%s] = lempar granat ke arah mouse.  [%s] = ganti frag / flash.\nFrag meledak, flash membuat musuh pingsan. Pakai ketiganya." % [_k("item_heal"), _k("throw_grenade"), _k("grenade_swap")]},
		{"title": "Mode Murka", "goals": {"fury_activations": 1, "fury_slash": 1, "fury_combo": 1, "fury_slam": 1, "fury_spin": 1, "fury_chain": 1},
			"setup": "_setup_fury", "tick": "_tick_fury",
			"text": "Bar Murka terisi dari bertarung. Lewat garis batas: tekan [%s]! Tekan lagi = matikan, sisa bar disimpan.\nKlik kiri tebas (3x beruntun = combo), di udara tahan [%s] + klik kiri = hantam tanah,\n[%s] + [%s] = putaran, [%s] = rantai (musuh kecil ditarik, boss/elite kamu yang melesat)." % [_k("ulti"), _k("crouch"), _k("shoot"), _k("block"), _k("block")]},
		{"title": "Bazoka", "goals": {"bazookas": 1}, "setup": "_setup_bazooka",
			"text": "Bazoka dijual merchant setelah boss kedua. Sekali pakai: kena LANGSUNG = mati seketika,\nbahkan boss. [%s] angkat, tunggu siap, klik kiri tembak. Ini gratis, coba sekarang." % _k("bazooka")},
		{"title": "Uang, merchant, checkpoint", "goals": {"pickup_cash": 1, "shop_opens": 1, "spend": 1}, "setup": "_setup_money",
			"text": "Musuh menjatuhkan uang. Ambil uangnya, dekati merchant, tekan [%s] lalu beli 1 barang.\nSetelah tiap boss: CHECKPOINT tersimpan dan kamu memilih 1 dari 3 PERK." % _k("interact")},
		{"title": "Ujian", "goals": {"kills": 5}, "setup": "_setup_exam",
			"text": "Kalahkan 5 musuh sungguhan (damage mereka dikurangi). Pakai semua yang sudah dipelajari!"},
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
	_layer.layer = 12
	add_child(_layer)
	_box = PanelContainer.new()
	_box.name = "TutorialBox"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UI._make_box(Color(0.045, 0.060, 0.102, 0.94), Color("6ee8ff"), 1, 3, 9, 5, 6)
	sb.border_width_top = 2
	sb.border_width_left = 3
	_box.add_theme_stylebox_override("panel", sb)
	_box.position = Vector2(96, 38)
	_box.custom_minimum_size = Vector2(448, 0)
	_layer.add_child(_box)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(vb)

	# Baris header: judul + bar langkah + petunjuk Esc
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(hdr)
	_title = UI.label(hdr, "", 10, Color("6ee8ff"))
	_title.add_theme_font_override("font", UI.title_font())
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var esc_p := PAGES._pill(hdr, "[ESC] Lewati / Ulangi", Color("9aa8bd"), Color(0.04, 0.05, 0.09, 0.9), Color(0.28, 0.36, 0.48, 0.8), 7)
	esc_p.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Bar progres 13 langkah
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

	# Teks instruksi
	_body = UI.label(vb, "", 9, Color("eef3fa"))
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size.x = 428.0
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Bar tombol keycap / mouse visual (diisi otomatis dari teks langkah)
	_keys_row = HBoxContainer.new()
	_keys_row.add_theme_constant_override("separation", 4)
	_keys_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_keys_row)

	# Daftar sasaran dalam bentuk pil centang animasi
	_goals_row = HFlowContainer.new()
	_goals_row.add_theme_constant_override("h_separation", 5)
	_goals_row.add_theme_constant_override("v_separation", 3)
	_goals_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_goals_row)

	# Node cadangan agar _complete() tetap kompatibel
	_prog = UI.label(vb, "", 8, UI.COL_ACCENT)
	_prog.visible = false
	_prog.mouse_filter = Control.MOUSE_FILTER_IGNORE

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

## Nama tombol mouse (Settings.event_text) -> ikon keycap mouse.
const MOUSE_CAPS := {"Klik Kiri": "LMB", "Klik Kanan": "RMB", "Klik Tengah": "MMB", "Mouse 4": "M4", "Mouse 5": "M5"}

func _extract_keys(txt: String) -> Array:
	var out: Array = []
	var pos := 0
	while pos < txt.length():
		var a := txt.find("[", pos)
		if a < 0:
			break
		var b := txt.find("]", a + 1)
		if b < 0:
			break
		var tok := String(MOUSE_CAPS.get(txt.substr(a + 1, b - a - 1), txt.substr(a + 1, b - a - 1)))
		if tok != "" and tok.length() <= 14 and not out.has(tok):
			out.append(tok)
		pos = b + 1
	var low := txt.to_lower()
	if low.contains("klik kiri + kanan") and not out.has("LMB+RMB"):
		out.append("LMB+RMB")
	else:
		if low.contains("klik kiri") and not out.has("LMB"):
			out.append("LMB")
		if low.contains("klik kanan") and not out.has("RMB"):
			out.append("RMB")
	return out

func start_step(i: int) -> void:
	_clear_spawned()
	step = i
	counts = {}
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

func _refresh() -> void:
	if step < 0 or step >= steps().size():
		return
	var all_steps := steps()
	var s: Dictionary = all_steps[step]
	var step_changed := (step != _last_step)
	if step_changed:
		_last_step = step
		_done_goals.clear()

	_title.text = "TUTORIAL %d/%d — %s" % [step + 1, all_steps.size(), String(s.title).to_upper()]
	_step_fill.anchor_right = clampf(float(step + 1) / float(maxi(1, all_steps.size())), 0.0, 1.0)
	_body.text = String(s.text)

	# Bangun ikon tombol keyboard/mouse visual dari teks langkah (ikut Settings.action_text!)
	UI.clear(_keys_row)
	var keys := _extract_keys(String(s.text))
	_keys_row.visible = not keys.is_empty()
	if not keys.is_empty():
		var kl := UI.label(_keys_row, "TOMBOL:", 7, Color("7e94ae"))
		kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for k in keys:
			var ks := String(k)
			_add_keycap(_keys_row, ks, ks in ["LMB", "RMB", "LMB+RMB", "MMB", "M4", "M5"])

	# Bangun pil sasaran dengan animasi centang saat baru selesai!
	UI.clear(_goals_row)
	for g in s.goals:
		var gk := String(g)
		var need := int(s.goals[gk])
		var have := mini(int(counts.get(gk, 0)), need)
		var finished := have >= need
		var newly_done := finished and not bool(_done_goals.get(gk, false))
		if finished:
			_done_goals[gk] = true

		var pill := PanelContainer.new()
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_theme_stylebox_override("panel", UI._make_box(
			Color(0.06, 0.18, 0.11, 0.96) if finished else Color(0.07, 0.09, 0.15, 0.94),
			Color("65e88c") if finished else Color(0.95, 0.78, 0.38, 0.72),
			1, 2, 5, 2))
		_goals_row.add_child(pill)
		var pr := HBoxContainer.new()
		pr.add_theme_constant_override("separation", 4)
		pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(pr)
		var ci := TextureRect.new()
		ci.texture = PAGES._px_icon("check") if finished else PAGES._px_icon("check_off")
		ci.custom_minimum_size = Vector2(9, 9)
		ci.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ci.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ci.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ci.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pr.add_child(ci)
		var gl := UI.label(pr, "%s %d/%d" % [LABELS.get(gk, gk), have, need], 8, Color("86f7a8") if finished else UI.COL_ACCENT)
		gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if newly_done:
			pill.modulate = Color(1.5, 1.5, 1.1, 1.0)
			var gtw := create_tween()
			gtw.tween_property(pill, "modulate", Color.WHITE, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# Transisi masuk halus antar-langkah
	if step_changed and is_instance_valid(_box):
		_box.position.y = 30.0
		_box.modulate.a = 0.65
		var tw := create_tween()
		tw.tween_property(_box, "position:y", 38.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_box, "modulate:a", 1.0, 0.18)

func _on_event(key: String) -> void:
	if done or step < 0 or step >= steps().size():
		return
	var s: Dictionary = steps()[step]
	if not s.goals.has(key):
		return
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

func _physics_process(delta: float) -> void:
	if done or step < 0 or step >= steps().size():
		return
	_step_t += delta
	var s: Dictionary = steps()[step]
	# langkah 1: syarat posisi (dicek di sini, bukan lewat kejadian)
	if s.goals.has("crouch") and player.crouching and int(counts.get("crouch", 0)) == 0:
		_on_event("crouch")
	if s.goals.has("climb") and int(counts.get("climb", 0)) == 0 and player.is_on_floor() and player.global_position.y <= 200.0:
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
	player.weapons.reserves["handgun"] = 0   # supaya kotak amunisi pasti bisa diambil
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

func _setup_attacker() -> void:
	player.shield_meter = float(Progress.shield_stats().max)
	_spawn("basic", _front_x(90.0), true, false)

func _setup_warden() -> void:
	player.shield_meter = float(Progress.shield_stats().max)
	var w := _spawn("warden", _front_x(220.0), true, false)
	w.max_phase = 3
	w.phase = 3

func _setup_items() -> void:
	for k in ["heal", "frag", "flash"]:
		player.inventory.items[k] = maxi(player.inventory.count(k), 1)
	player.inventory.changed.emit()
	player.health.current = minf(player.health.current, 60.0)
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

## Langkah dash: peluru merah (tidak bisa diblok) ditembakkan ke arah pemain.
func _tick_bullets(_delta: float) -> void:
	if _tick_t < 1.3:
		return
	_tick_t = 0.0
	var side := 1.0 if player.facing >= 0 else -1.0
	var p: Node2D = PROJ.new()
	arena.add_child(p)
	p.global_position = player.global_position + Vector2(side * 230.0, -22.0)
	p.setup(Vector2(-side, 0.0), 180.0, 4.0, false, "orb")
	_spawned.append(p)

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
	_prog.text = ""
	Sfx.play("parry", -2.0, 0.8)
	get_tree().create_timer(2.5, false).timeout.connect(func(): finish(false))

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
