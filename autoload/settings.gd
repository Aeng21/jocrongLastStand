extends Node
## Pengaturan pemain yang disimpan: susunan senjata (slot 1-4), volume, layar penuh (F11).

signal slots_changed
signal skin_changed
signal bgm_changed
signal sfx_changed
signal title_music_changed

const TITLE_MUSICS := ["start_game", "start_game2"]
const TITLE_MUSIC_LABELS := {
	"start_game": "Start Game 1",
	"start_game2": "Start Game 2",
}

var save_path := "user://settings.cfg"
var slots: Array = ["handgun", "shotgun", "tmp", "sniper"]
var volume := 1.0
var bgm_volume := 1.0
var sfx_volume := 1.0
var title_music := "start_game"
var hit_fx := true   # hit-stop & gerak lambat (F11)
var attack_cues := false   # bantuan tanda serangan musuh (pink/oranye/merah di atas kepala). Bawaan: mati
var area_hazards_enabled := true   # saklar global rintangan mini map (berlaku di game utama & semua akun)
var player_skin := "chicken"   # "chicken" | "zoro" | "leon"
var bindings := {}   # aksi -> daftar event tersimpan (hanya aksi yang diubah pemain)
## Versi skema kontrol. v2: perisai = tahan klik kanan saja, pisau = C / Mouse 4 (dulu kanan = pisau, kiri+kanan = perisai).
const CONTROLS_VERSION := 2
## Aksi yang artinya berubah di v2: simpanan lama untuk aksi ini dibuang (kembali ke bawaan baru).
const _V2_RESET := ["melee", "block"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	_apply_volume()

func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(save_path) != OK:
		return
	_load_bindings(cf)
	var s: Array = cf.get_value("loadout", "slots", slots)
	if _valid(s):
		slots = s
	volume = clampf(float(cf.get_value("audio", "volume", 1.0)), 0.0, 1.0)
	bgm_volume = clampf(float(cf.get_value("audio", "bgm_volume", 1.0)), 0.0, 1.0)
	sfx_volume = clampf(float(cf.get_value("audio", "sfx_volume", 1.0)), 0.0, 1.0)
	var tm := String(cf.get_value("audio", "title_music", "start_game"))
	title_music = tm if tm in TITLE_MUSICS else "start_game"
	hit_fx = bool(cf.get_value("display", "hit_fx", true))
	attack_cues = bool(cf.get_value("display", "attack_cues", false))
	area_hazards_enabled = bool(cf.get_value("gameplay", "area_hazards_enabled", true))
	var sk := String(cf.get_value("appearance", "skin", "chicken"))
	player_skin = sk if sk in SKINS else "chicken"

func save_settings() -> void:
	var cf := ConfigFile.new()
	for action in bindings:
		cf.set_value("bindings", action, bindings[action])
	cf.set_value("controls", "version", CONTROLS_VERSION)
	cf.set_value("loadout", "slots", slots)
	cf.set_value("audio", "volume", volume)
	cf.set_value("audio", "bgm_volume", bgm_volume)
	cf.set_value("audio", "sfx_volume", sfx_volume)
	cf.set_value("audio", "title_music", title_music)
	cf.set_value("appearance", "skin", player_skin)
	cf.set_value("display", "hit_fx", hit_fx)
	cf.set_value("display", "attack_cues", attack_cues)
	cf.set_value("gameplay", "area_hazards_enabled", area_hazards_enabled)
	cf.save(save_path)

## Cek apakah rintangan mini map aktif (global untuk semua mode & semua profil/akun).
func is_area_hazard_enabled(_aid := "") -> bool:
	return area_hazards_enabled

func set_area_hazards_enabled(v: bool) -> void:
	area_hazards_enabled = v
	save_settings()

func _valid(s: Array) -> bool:
	if s.size() != 4:
		return false
	var seen := {}
	for id in s:
		if not GameConfig.WEAPONS.has(id) or seen.has(id):
			return false
		seen[id] = true
	return true

## Pasang senjata ke slot. Jika senjata itu sudah di slot lain, keduanya bertukar.
func assign(slot: int, weapon: String) -> void:
	if slot < 0 or slot > 3 or not GameConfig.WEAPONS.has(weapon):
		return
	var from := slots.find(weapon)
	if from == slot:
		return
	if from >= 0:
		slots[from] = slots[slot]
	slots[slot] = weapon
	save_settings()
	slots_changed.emit()

const SKINS := ["chicken", "zoro", "leon", "jagoan", "emas", "bayangan"]
const SKIN_LABELS := {
	"chicken": "Standar",
	"zoro": "Joroh",
	"leon": "Leyon",
	"jagoan": "Ayam Jagoan",
	"emas": "Ayam Emas",
	"bayangan": "Ayam Bayangan",
}

func is_chicken_based(skin := player_skin) -> bool:
	return skin in SKINS

func skin_label(skin := player_skin) -> String:
	return String(SKIN_LABELS.get(skin, "Standar"))

## Kostum terkunci (lihat GameConfig.SKIN_UNLOCKS) tidak bisa dipakai. Pilihan disimpan per profil.
func skin_unlocked(id: String) -> bool:
	return Profiles.is_skin_unlocked(id)

func set_player_skin(id: String) -> void:
	var target := id if id in SKINS else "chicken"
	if not skin_unlocked(target):
		return
	if Profiles.has_active() and String(Profiles.data.get("skin", "")) != target:
		Profiles.data["skin"] = target
		Profiles.save_data()
	if player_skin == target:
		return
	player_skin = target
	save_settings()
	skin_changed.emit()

## Geser ke kostum berikutnya yang sudah terbuka.
func cycle_player_skin(dir := 1) -> void:
	var idx := SKINS.find(player_skin)
	if idx < 0:
		idx = 0
	for step in range(1, SKINS.size() + 1):
		var nxt := String(SKINS[(idx + dir * step + SKINS.size() * 4) % SKINS.size()])
		if skin_unlocked(nxt):
			set_player_skin(nxt)
			return

func toggle_player_skin() -> void:
	cycle_player_skin(1)

func set_hit_fx(on: bool) -> void:
	hit_fx = on
	save_settings()

func set_attack_cues(on: bool) -> void:
	attack_cues = on
	save_settings()

func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	_apply_volume()
	save_settings()

func set_bgm_volume(v: float) -> void:
	bgm_volume = clampf(v, 0.0, 1.0)
	save_settings()
	bgm_changed.emit()

func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	save_settings()
	sfx_changed.emit()

func title_music_label(id := title_music) -> String:
	return String(TITLE_MUSIC_LABELS.get(id, "Start Game 1"))

func set_title_music(id: String) -> void:
	var target := id if id in TITLE_MUSICS else "start_game"
	if title_music == target:
		return
	title_music = target
	save_settings()
	title_music_changed.emit()

func cycle_title_music(dir := 1) -> void:
	var i := TITLE_MUSICS.find(title_music)
	if i < 0:
		i = 0
	set_title_music(String(TITLE_MUSICS[(i + dir + TITLE_MUSICS.size()) % TITLE_MUSICS.size()]))

func _apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, -80.0 if volume <= 0.001 else linear_to_db(volume))

func is_fullscreen() -> bool:
	var m := DisplayServer.window_get_mode()
	return m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN

func toggle_fullscreen() -> void:
	if is_fullscreen():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		toggle_fullscreen()

# ---------------------------------------------------------------- pengaturan tombol
func _ev_to_dict(ev: InputEvent) -> Dictionary:
	if ev is InputEventKey:
		return {"t": "k", "c": ev.physical_keycode}
	if ev is InputEventMouseButton:
		return {"t": "m", "c": ev.button_index}
	return {}

func _dict_to_ev(d: Dictionary) -> InputEvent:
	if d.get("t", "") == "k":
		var ev := InputEventKey.new()
		ev.physical_keycode = int(d.c)
		return ev
	if d.get("t", "") == "m":
		var ev := InputEventMouseButton.new()
		ev.button_index = int(d.c)
		return ev
	return null

func _same(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		return a.physical_keycode == b.physical_keycode
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return a.button_index == b.button_index
	return false

func _share_ok(a: String, b: String) -> bool:
	for g in InputSetup.SHARED:
		if g.has(a) and g.has(b):
			return true
	return false

func _apply_events(action: String, events: Array) -> void:
	InputMap.action_erase_events(action)
	var saved: Array = []
	for ev in events:
		InputMap.action_add_event(action, ev)
		saved.append(_ev_to_dict(ev))
	bindings[action] = saved

func _load_bindings(cf: ConfigFile) -> void:
	if not cf.has_section("bindings"):
		return
	var old_scheme := int(cf.get_value("controls", "version", 1)) < CONTROLS_VERSION
	for action in cf.get_section_keys("bindings"):
		if not InputMap.has_action(action):
			continue
		if old_scheme and action in _V2_RESET:
			continue   # skema lama (kanan = pisau & perisai): pakai bawaan baru
		var evs: Array = []
		for d in cf.get_value("bindings", action, []):
			var ev := _dict_to_ev(d)
			if ev:
				evs.append(ev)
		if not evs.is_empty():
			_apply_events(action, evs)

func primary_event(action: String) -> InputEvent:
	var evs := InputMap.action_get_events(action)
	return evs[0] if not evs.is_empty() else null

func _linked_actions(action: String) -> Array:
	for g in InputSetup.SYNCED:
		if g.has(action):
			return g
	return [action]

func _all_rebind_actions() -> Array[String]:
	var out: Array[String] = []
	for pair in InputSetup.REBINDABLE:
		for a in _linked_actions(String(pair[0])):
			if not out.has(String(a)):
				out.append(String(a))
	return out

## Ganti tombol UTAMA sebuah aksi (beserta pasangan SHARED yang satu tombol dengannya; tombol cadangan tetap).
## Bila tombol itu dipakai aksi lain di luar grupnya, aksi lain tersebut mendapat tombol lama (bertukar).
func rebind(action: String, ev: InputEvent) -> void:
	var old_primary := primary_event(action)
	var group := _linked_actions(action)
	for other in _all_rebind_actions():
		if group.has(other) or _share_ok(action, other):
			continue
		var evs := InputMap.action_get_events(other)
		var changed := false
		for i in evs.size():
			if _same(evs[i], ev):
				if old_primary:
					evs[i] = old_primary
				else:
					evs.remove_at(i)
				changed = true
				break
		if changed:
			_apply_events(other, evs)
	for a in group:
		var act := String(a)
		var current := InputMap.action_get_events(act)
		var fresh: Array = [ev]
		for i in range(1, current.size()):   # buang tombol utama lama, simpan cadangan
			if not _same(current[i], ev):
				fresh.append(current[i])
		_apply_events(act, fresh)
	save_settings()

func reset_bindings() -> void:
	for action in _all_rebind_actions():
		InputMap.action_erase_events(action)
		for ev in InputSetup.default_events(action):
			InputMap.action_add_event(action, ev)
	bindings.clear()
	save_settings()

func event_text(ev: InputEvent) -> String:
	if ev is InputEventKey:
		return OS.get_keycode_string(ev.physical_keycode)
	if ev is InputEventMouseButton:
		match ev.button_index:
			MOUSE_BUTTON_LEFT: return "Klik Kiri"
			MOUSE_BUTTON_RIGHT: return "Klik Kanan"
			MOUSE_BUTTON_MIDDLE: return "Klik Tengah"
			MOUSE_BUTTON_XBUTTON1: return "Mouse 4"
			MOUSE_BUTTON_XBUTTON2: return "Mouse 5"
		return "Mouse %d" % ev.button_index
	return "?"

## Teks tombol untuk ditampilkan di panel Pengaturan Tombol (utama / cadangan).
func panel_action_text(action: String) -> String:
	return action_text(action, true)

## Teks semua tombol sebuah aksi, mis. "A / Kiri".
func action_text(action: String, all := false) -> String:
	var evs := InputMap.action_get_events(action)
	if evs.is_empty():
		return "-"
	if not all:
		return event_text(evs[0])
	var parts: Array[String] = []
	for ev in evs:
		parts.append(event_text(ev))
	return " / ".join(parts)
