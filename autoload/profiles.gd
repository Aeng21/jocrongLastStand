extends Node
## Profil pemain (multi-akun di satu PC). Tiap profil punya folder sendiri:
##   <root>/<id>/campaign.json  checkpoint kampanye (Progress.save_path)
##   <root>/<id>/endless.json   run Endless yang disimpan (Progress.endless_path)
##   <root>/<id>/profile.json   statistik, achievement, kostum, tutorial, Endless terbuka
## Global: <root>/index.json (daftar profil) dan leaderboard (lihat leaderboard.gd).
## Saat dijalankan dari skrip tes (main loop punya skrip), root dialihkan ke folder tes
## supaya simpanan asli pemain tidak pernah tersentuh.

signal profile_changed
signal data_changed

const MAX_PROFILES := 8
const NAME_MAX := 12
const VERSION := 2
const DEV_PROFILE_NAME := "PERINTIS"

var root_dir := "user://profiles/"
var test_mode := false
var profiles: Array = []      # [{id, name, created}]
var active_id := ""
var data: Dictionary = {}     # isi profile.json profil aktif

func _ready() -> void:
	var ml := Engine.get_main_loop()
	test_mode = ml != null and ml.get_script() != null
	if test_mode:
		root_dir = "user://test_profiles/"
		_wipe_dir(root_dir)
	_load_index()
	_migrate_legacy()
	if not test_mode:
		_ensure_dev_profile()
	if test_mode and profiles.is_empty():   # tes otomatis: profil sementara di folder tes
		create("Tes")
	if active_id == "" and not profiles.is_empty():
		active_id = String(profiles[0].id)
	if active_id != "":
		select(active_id)

func is_dev_profile(id := active_id) -> bool:
	var i := find(id)
	if i < 0:
		return false
	return String(profiles[i].name).strip_edges().to_upper() == DEV_PROFILE_NAME

func _build_dev_data(existing: Dictionary = {}) -> Dictionary:
	var d := _merge_defaults(existing)
	d["name"] = DEV_PROFILE_NAME
	d["tutorial_done"] = true
	d["endless_unlocked"] = true
	var now := int(Time.get_unix_time_from_system())
	var achs: Dictionary = d.get("achievements", {})
	for aid in GameConfig.ACHIEVEMENTS:
		if not achs.has(aid):
			achs[aid] = now
	d["achievements"] = achs
	var bosses: Dictionary = d.get("bosses", {})
	for bid in GameConfig.BOSS_ORDER + [GameConfig.FINAL_BOSS.id]:
		var rec: Dictionary = bosses.get(bid, {})
		rec["attempts"] = maxi(int(rec.get("attempts", 0)), 1)
		rec["wins"] = maxi(int(rec.get("wins", 0)), 1)
		rec["losses"] = int(rec.get("losses", 0))
		rec["best_time"] = float(rec.get("best_time", 0.0))
		rec["nohit"] = true
		rec["bazooka_skips"] = int(rec.get("bazooka_skips", 0))
		bosses[bid] = rec
	d["bosses"] = bosses
	var wb: Dictionary = d.get("wave_best", {})
	for diff_id in GameConfig.DIFFICULTY_ORDER:
		wb[diff_id] = maxi(int(wb.get(diff_id, 0)), 50)
	d["wave_best"] = wb
	return d

func _apply_dev_unlocks() -> void:
	if not is_dev_profile(active_id):
		return
	data = _build_dev_data(data)
	_write_json(dir_of(active_id) + "profile.json", data)

## Pastikan akun khusus PERINTIS tersedia di mode main biasa tanpa mengubah profil aktif pemain.
func _ensure_dev_profile() -> void:
	var idx := find_by_name(DEV_PROFILE_NAME)
	if idx >= 0:
		var did := String(profiles[idx].id)
		var existing := _read_json(dir_of(did) + "profile.json")
		_write_json(dir_of(did) + "profile.json", _build_dev_data(existing))
		return
	if profiles.size() >= MAX_PROFILES:
		return
	var n := 1
	while find("p%d" % n) >= 0:
		n += 1
	var id := "p%d" % n
	DirAccess.make_dir_recursive_absolute(dir_of(id))
	profiles.append({"id": id, "name": DEV_PROFILE_NAME, "created": Time.get_datetime_string_from_system(false, true)})
	_write_json(dir_of(id) + "profile.json", _build_dev_data({}))
	_save_index()

# ---------- path ----------
func dir_of(id: String) -> String:
	return root_dir + id + "/"

func _index_path() -> String:
	return root_dir + "index.json"

func has_active() -> bool:
	return active_id != "" and find(active_id) >= 0

func active_name() -> String:
	var i := find(active_id)
	return String(profiles[i].name) if i >= 0 else ""

func find(id: String) -> int:
	for i in profiles.size():
		if String(profiles[i].id) == id:
			return i
	return -1

func find_by_name(nm: String) -> int:
	var low := nm.strip_edges().to_lower()
	for i in profiles.size():
		if String(profiles[i].name).to_lower() == low:
			return i
	return -1

# ---------- validasi nama ----------
## "" bila nama sah, selain itu pesan kesalahan untuk pemain.
func name_error(nm: String, ignore_id := "") -> String:
	var s := nm.strip_edges()
	if s.is_empty():
		return "Nama tidak boleh kosong."
	if s.length() > NAME_MAX:
		return "Nama maksimal %d karakter." % NAME_MAX
	var re := RegEx.new()
	re.compile("^[A-Za-z0-9 _\\-]+$")
	if re.search(s) == null:
		return "Hanya huruf, angka, spasi, _ dan - yang boleh."
	var i := find_by_name(s)
	if i >= 0 and String(profiles[i].id) != ignore_id:
		return "Nama itu sudah dipakai profil lain."
	return ""

# ---------- CRUD ----------
## Buat profil baru dan langsung memilihnya. Mengembalikan id, atau "" bila gagal.
func create(nm: String) -> String:
	if profiles.size() >= MAX_PROFILES or name_error(nm) != "":
		return ""
	var n := 1
	while find("p%d" % n) >= 0:
		n += 1
	var id := "p%d" % n
	DirAccess.make_dir_recursive_absolute(dir_of(id))
	profiles.append({"id": id, "name": nm.strip_edges(), "created": Time.get_datetime_string_from_system(false, true)})
	_write_json(dir_of(id) + "profile.json", default_data())
	_save_index()
	select(id)
	return id

func rename(id: String, nm: String) -> bool:
	var i := find(id)
	if i < 0 or is_dev_profile(id) or name_error(nm, id) != "":
		return false
	profiles[i].name = nm.strip_edges()
	_save_index()
	if id == active_id:
		data["name"] = profiles[i].name
		if is_dev_profile(id):
			_apply_dev_unlocks()
		else:
			save_data()
	elif is_dev_profile(id):
		var ex := _read_json(dir_of(id) + "profile.json")
		_write_json(dir_of(id) + "profile.json", _build_dev_data(ex))
	profile_changed.emit()
	return true

func delete(id: String) -> bool:
	var i := find(id)
	if i < 0 or is_dev_profile(id):
		return false
	_wipe_dir(dir_of(id))
	DirAccess.remove_absolute(dir_of(id).trim_suffix("/"))
	profiles.remove_at(i)
	if active_id == id:
		active_id = ""
		data = {}
		if not profiles.is_empty():
			select(String(profiles[0].id))
	_save_index()
	profile_changed.emit()
	return true

func select(id: String) -> void:
	if find(id) < 0:
		return
	active_id = id
	DirAccess.make_dir_recursive_absolute(dir_of(id))
	data = _merge_defaults(_read_json(dir_of(id) + "profile.json"))
	data["name"] = active_name()
	if is_dev_profile(id):
		_apply_dev_unlocks()
	Progress.save_path = dir_of(id) + "campaign.json"
	Progress.endless_path = dir_of(id) + "endless.json"
	Progress.suspend_path = dir_of(id) + "suspend.json"
	Progress.boss_losses = {}
	_save_index()
	_apply_skin()
	profile_changed.emit()

## Kostum yang dipakai disimpan per profil; yang terkunci kembali ke Standar.
func _apply_skin() -> void:
	var skin := String(data.get("skin", "chicken"))
	if not is_skin_unlocked(skin):
		skin = "chicken"
	if Settings.player_skin != skin:
		Settings.player_skin = skin
		Settings.skin_changed.emit()

# ---------- data profil ----------
func default_data() -> Dictionary:
	return {
		"version": VERSION,
		"name": "",
		"stats": {},
		"wave_best": {},          # kesulitan -> wave tertinggi yang diselesaikan (kampanye)
		"bosses": {},             # id -> {attempts, losses, wins, best_time, nohit, bazooka_skips}
		"achievements": {},       # id -> waktu terbuka (unix)
		"tutorial_done": false,
		"endless_unlocked": false,
		"skin": "chicken",
		"title": "",
	}

func _merge_defaults(d: Dictionary) -> Dictionary:
	var out := default_data()
	for k in d:
		out[k] = d[k]
	return out

func save_data() -> void:
	if not has_active():
		return
	data["version"] = VERSION
	_write_json(dir_of(active_id) + "profile.json", data)
	data_changed.emit()

## Data profil lain (untuk daftar profil/leaderboard) tanpa memilihnya.
func peek(id: String) -> Dictionary:
	if id == active_id:
		return data
	return _merge_defaults(_read_json(dir_of(id) + "profile.json"))

## Wave checkpoint kampanye profil id (0 = tidak ada).
func peek_campaign_wave(id: String) -> int:
	var d := _read_json(dir_of(id) + "campaign.json")
	return int(d.get("next_wave", 0))

func stat(key: String) -> float:
	return float(data.get("stats", {}).get(key, 0.0))

func boss_record(id: String) -> Dictionary:
	var b: Dictionary = data.get("bosses", {})
	if not b.has(id):
		b[id] = {"attempts": 0, "losses": 0, "wins": 0, "best_time": 0.0, "nohit": false, "bazooka_skips": 0}
		data["bosses"] = b
	return b[id]

func boss_defeated(id: String) -> bool:
	if is_dev_profile():
		return true
	return int(data.get("bosses", {}).get(id, {}).get("wins", 0)) > 0

func has_achievement(id: String) -> bool:
	if is_dev_profile():
		return true
	return data.get("achievements", {}).has(id)

func is_skin_unlocked(skin: String) -> bool:
	if is_dev_profile():
		return true
	var req := String(GameConfig.SKIN_UNLOCKS.get(skin, ""))
	if req == "":
		return true
	if req.begins_with("boss:"):
		return boss_defeated(req.substr(5))
	return has_achievement(req)

func endless_unlocked() -> bool:
	if is_dev_profile():
		return true
	return bool(data.get("endless_unlocked", false))

func titles() -> Array:
	var out: Array = []
	for id in GameConfig.ACHIEVEMENTS:
		var t := String(GameConfig.ACHIEVEMENTS[id].get("title", ""))
		if t != "" and has_achievement(id):
			out.append(t)
	return out

# ---------- file ----------
func _load_index() -> void:
	var d := _read_json(_index_path())
	profiles = d.get("profiles", [])
	active_id = String(d.get("last", ""))
	if find(active_id) < 0:
		active_id = ""

func _save_index() -> void:
	DirAccess.make_dir_recursive_absolute(root_dir)
	_write_json(_index_path(), {"version": VERSION, "last": active_id, "profiles": profiles})

## Simpanan lama (user://checkpoint.json, sebelum ada profil) dipindah ke profil "Pemain 1".
func _migrate_legacy() -> void:
	if test_mode or not profiles.is_empty():
		return
	var legacy := "user://checkpoint.json"
	if not FileAccess.file_exists(legacy):
		return
	var id := create("Pemain 1")
	if id == "":
		return
	DirAccess.copy_absolute(legacy, dir_of(id) + "campaign.json")
	DirAccess.remove_absolute(legacy)

static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var v = JSON.parse_string(f.get_as_text())
	return v if typeof(v) == TYPE_DICTIONARY else {}

static func _write_json(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))

static func _wipe_dir(path: String) -> void:
	var da := DirAccess.open(path)
	if da == null:
		return
	for sub in da.get_directories():
		_wipe_dir(path + sub + "/")
		DirAccess.remove_absolute(path + sub)
	for f in da.get_files():
		DirAccess.remove_absolute(path + f)
