extends Node
## Statistik, rekor, dan achievement profil aktif. Kode game cukup memanggil hook on_*();
## semuanya diam (tidak menulis apa pun) di Mode Develop, tutorial, atau bila belum ada profil.
## Data tersimpan di Profiles.data (profile.json), ditulis saat flush() (wave selesai, mati, keluar).

signal achievement_unlocked(id: String)
signal record_broken(text: String)
signal tutorial_event(key: String)   # dipakai tutorial (F8); berjalan walau statistik tidak dicatat

const TOAST := preload("res://scripts/ui/achievement_toast.gd")

var wave_counters := {}     # penghitung per wave (blok sempurna, dll.)
var boss_fight := {}        # pertarungan boss berjalan: {id, t0, hits, guns, knife, grenade, fury, bazooka}
var last_hurt_src := ""     # type_id sumber damage terakhir yang mengenai pemain
var _dirty := false
var _flush_t := 0.0
var _toast: CanvasLayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_toast = TOAST.new()
	add_child(_toast)

func enabled() -> bool:
	return Profiles.has_active() and Progress.records_enabled()

func _stats() -> Dictionary:
	if not Profiles.data.has("stats"):
		Profiles.data["stats"] = {}
	return Profiles.data["stats"]

func get_stat(key: String) -> float:
	return float(_stats().get(key, 0.0))

## Kejadian untuk penghitung langkah tutorial (tidak disimpan).
func tutorial(key: String) -> void:
	if Progress.mode == "tutorial":
		tutorial_event.emit(key)

func add(key: String, n: float = 1.0) -> void:
	tutorial(key)
	if not enabled():
		return
	var s := _stats()
	s[key] = float(s.get(key, 0.0)) + n
	_dirty = true
	_check_counters()

func _wave_add(key: String, n := 1) -> int:
	wave_counters[key] = int(wave_counters.get(key, 0)) + n
	return int(wave_counters[key])

# ---------- waktu main ----------
func _process(delta: float) -> void:
	if not enabled() or get_tree().paused:
		return
	var a := get_tree().get_first_node_in_group("arena")
	if a == null:
		return
	var s := _stats()
	s["play_time"] = float(s.get("play_time", 0.0)) + delta
	Progress.run["time"] = float(Progress.run.get("time", 0.0)) + delta
	_dirty = true
	_flush_t += delta
	if _flush_t >= 30.0:
		# Hindari penulisan disk sinkron di tengah pertempuran aktif (penyebab stutter berkala);
		# data akan langsung disimpan begitu wave selesai / jeda / mati / keluar.
		var wm = a.get("waves")
		if wm == null or String(wm.get("phase")) != "fighting":
			flush()

func flush() -> void:
	_flush_t = 0.0
	if not enabled() or not _dirty:
		return
	_dirty = false
	Profiles.save_data()
	Progress.save_run()

# ---------- hook tempur ----------
func on_kill(e: Node) -> void:
	if not enabled() or e == null:
		return
	add("kills")
	Progress.run["kills"] = int(Progress.run.get("kills", 0)) + 1
	var s := _stats()
	var by: Dictionary = s.get("kills_by", {})
	var t := String(e.get("type_id"))
	by[t] = int(by.get(t, 0)) + 1
	s["kills_by"] = by
	if bool(e.get_meta("knife_hit", false)):
		add("knife_kills")
	var p := get_tree().get_first_node_in_group("player")
	if p and p.get("fury") and p.fury.is_active():
		add("fury_kills")

func on_headshot() -> void:
	add("headshots")

func on_block(perfect: bool) -> void:
	add("blocks")
	if perfect:
		add("perfect_blocks")
		if _wave_add("perfect_blocks") >= 10:
			unlock("cold_hands")

func on_shield_break() -> void:
	add("shield_breaks")

func on_fury_activate() -> void:
	add("fury_activations")
	unlock("fury_first")
	if not boss_fight.is_empty():
		boss_fight["fury"] = true

func on_fury_extend_max() -> void:
	unlock("unstoppable")

func on_item_used(type: String) -> void:
	add({"heal": "heals", "frag": "frags", "flash": "flashes"}.get(type, type))
	if type != "heal" and not boss_fight.is_empty():
		boss_fight["grenade"] = true

## Satu frag membunuh sekian musuh sekaligus.
func on_frag_kills(n: int) -> void:
	if n >= 6:
		unlock("wholesale")

## Satu peluru mengenai sekian musuh (sniper tembus).
func on_bullet_hits(weapon: String, n: int) -> void:
	if weapon == "sniper" and n >= 4:
		unlock("one_bullet")

func on_weapon_fired(id: String) -> void:
	tutorial("fired_" + id)
	if not boss_fight.is_empty():
		var g: Dictionary = boss_fight.get("guns", {})
		g[id] = true
		boss_fight["guns"] = g

func on_knife() -> void:
	tutorial("knife")
	if not boss_fight.is_empty():
		boss_fight["knife"] = true

func on_money(n: int) -> void:
	add("money_earned", n)

func on_upgrade(id: String) -> void:
	if not enabled() or id == "shield":
		return
	for key in GameConfig.UPGRADES:
		if Progress.level(id, key) < int(GameConfig.UPGRADES[key].max):
			return
	unlock("maxed")

func on_shop_open() -> void:
	add("shop_opens")

func on_bazooka_bought() -> void:
	unlock("dont_stare")

func on_bazooka_fired() -> void:
	add("bazookas")
	if not boss_fight.is_empty():
		boss_fight["bazooka"] = true

func on_perk_chosen() -> void:
	if Progress.perks.size() >= 10:
		unlock("collector")

func on_player_hurt(src: Node, _dmg: float) -> void:
	if src != null and is_instance_valid(src):
		last_hurt_src = String(src.get("type_id")) if src.get("type_id") != null else ""
		if src.has_meta("blast_owner"):
			last_hurt_src = String(src.get_meta("blast_owner"))
	if not boss_fight.is_empty():
		boss_fight["hits"] = int(boss_fight.get("hits", 0)) + 1

func on_player_died(wave_n: int) -> void:
	if not enabled():
		return
	add("deaths")
	Progress.run["deaths"] = int(Progress.run.get("deaths", 0)) + 1
	if wave_n <= 1 and Progress.mode in ["campaign", "endless"]:
		unlock("misstep")
	if last_hurt_src == "bloater":
		unlock("backfire")
	if not boss_fight.is_empty():
		var rec := Profiles.boss_record(String(boss_fight.id))
		rec["losses"] = int(rec.get("losses", 0)) + 1
		boss_fight = {}
	_dirty = true
	flush()

# ---------- wave ----------
func on_wave_started(_n: int, _boss: bool) -> void:
	wave_counters = {}

func on_wave_cleared(n: int) -> void:
	if not enabled():
		return
	if Progress.is_campaign():
		var wb: Dictionary = Profiles.data.get("wave_best", {})
		if n > int(wb.get(Progress.difficulty, 0)):
			wb[Progress.difficulty] = n
			Profiles.data["wave_best"] = wb
			_dirty = true
		if n == int(GameConfig.FINAL_BOSS.wave):   # tamat = boss final (Mbah Mulyono) dikalahkan
			unlock("clear_" + Progress.difficulty)
			if int(Progress.run.get("bazookas", 0)) == 0:
				unlock("pure")
	elif Progress.mode == "endless":
		var s := _stats()
		if n > int(s.get("endless_best_wave", 0)):
			s["endless_best_wave"] = n
		if Progress.endless_score > int(s.get("endless_best_score", 0)):
			s["endless_best_score"] = Progress.endless_score
		for row in [[30, "endless_30"], [60, "endless_60"], [100, "endless_100"]]:
			if n >= int(row[0]):
				unlock(String(row[1]))
		_dirty = true
	flush()

## Run Endless berakhir (mati): catat rekor pribadi baru bila terlampaui.
func on_endless_over(wave_n: int) -> bool:
	if not enabled():
		return false
	var s := _stats()
	var is_new := false
	if wave_n > int(s.get("endless_best_wave", 0)):
		s["endless_best_wave"] = wave_n
		is_new = true
	if Progress.endless_score > int(s.get("endless_best_score", 0)):
		s["endless_best_score"] = Progress.endless_score
		is_new = true
	if is_new:
		_dirty = true
		flush()
	return is_new

# ---------- boss ----------
func on_boss_spawn(id: String) -> void:
	if not enabled():
		boss_fight = {}
		return
	boss_fight = {"id": id, "t0": Time.get_ticks_msec() / 1000.0, "hits": 0, "guns": {},
		"knife": false, "grenade": false, "fury": false, "bazooka": false}
	var rec := Profiles.boss_record(id)
	rec["attempts"] = int(rec.get("attempts", 0)) + 1
	_dirty = true

func boss_fight_time() -> float:
	if boss_fight.is_empty():
		return 0.0
	return Time.get_ticks_msec() / 1000.0 - float(boss_fight.t0)

## Mengembalikan ringkasan pertarungan (untuk layar "Boss kalah"): {time, hits, best, new_best}.
func on_boss_killed(id: String, by_bazooka: bool, wave_n: int) -> Dictionary:
	var out := {"time": boss_fight_time(), "hits": int(boss_fight.get("hits", 0)), "best": 0.0, "new_best": false}
	if not enabled() or boss_fight.is_empty():
		boss_fight = {}
		return out
	var rec := Profiles.boss_record(id)
	var first_win := int(rec.get("wins", 0)) == 0
	rec["wins"] = int(rec.get("wins", 0)) + 1
	if first_win:   # kostum yang dibuka boss ini
		for sk in GameConfig.SKIN_UNLOCKS:
			if String(GameConfig.SKIN_UNLOCKS[sk]) == "boss:" + id:
				notify("Kostum %s (Lemari)" % Settings.skin_label(sk))
		notify("Latihan Boss: %s" % GameConfig.BOSS_NAMES.get(id, id))
	var t := float(out.time)
	var hits := int(out.hits)
	var skipped := by_bazooka or bool(boss_fight.get("bazooka", false))
	if skipped:
		rec["bazooka_skips"] = int(rec.get("bazooka_skips", 0)) + 1
	else:
		var best := float(rec.get("best_time", 0.0))
		if best <= 0.0 or t < best:
			rec["best_time"] = t
			out["new_best"] = true
		if hits == 0:
			rec["nohit"] = true
			unlock("untouchable")
	out["best"] = float(rec.get("best_time", 0.0))
	if id == "warden":
		unlock("first_boss")
	var guns: Dictionary = boss_fight.get("guns", {})
	var pure_tools: bool = not boss_fight.get("grenade", false) and not boss_fight.get("fury", false) and not skipped
	if id == "duelist" and guns.is_empty() and pure_tools:
		unlock("silence")
	if id == "warden" and pure_tools and not boss_fight.get("knife", false) \
			and guns.size() == 1 and guns.has("handgun"):
		unlock("old_pistol")
	if Progress.is_campaign() and wave_n >= int(GameConfig.ENDLESS.unlock_boss_wave) \
			and not Profiles.endless_unlocked():
		Profiles.data["endless_unlocked"] = true
		unlock("endless_open")
		notify("Mode Endless (menu utama)")
	if Progress.mode == "endless":
		Progress.endless_score += int(GameConfig.ENDLESS.score_boss) * wave_n
	boss_fight = {}
	_dirty = true
	_check_counters()
	flush()
	return out

# ---------- achievement ----------
func counter_value(stat: String) -> int:
	match stat:
		"_bosses_beaten":
			var n := 0
			for id in Profiles.data.get("bosses", {}):
				if int(Profiles.data.bosses[id].get("wins", 0)) > 0:
					n += 1
			return n
		"_nohit_bosses":
			var n := 0
			for id in Profiles.data.get("bosses", {}):
				if bool(Profiles.data.bosses[id].get("nohit", false)):
					n += 1
			return n
	return int(get_stat(stat))

func _check_counters() -> void:
	for id in GameConfig.ACHIEVEMENTS:
		var a: Dictionary = GameConfig.ACHIEVEMENTS[id]
		if a.has("goal") and not Profiles.has_achievement(id) and counter_value(String(a.stat)) >= int(a.goal):
			unlock(id)

func unlock(id: String) -> void:
	if not enabled() or not GameConfig.ACHIEVEMENTS.has(id) or Profiles.has_achievement(id):
		return
	var ach: Dictionary = Profiles.data.get("achievements", {})
	ach[id] = int(Time.get_unix_time_from_system())
	Profiles.data["achievements"] = ach
	if id == "endless_open":
		Profiles.data["endless_unlocked"] = true
	_dirty = true
	achievement_unlocked.emit(id)
	_toast.show_achievement(id)
	Sfx.play("achievement", -2.0, 1.4)
	# Semua achievement lain sudah terbuka?
	if id != "all_done" and not Profiles.has_achievement("all_done"):
		var all := true
		for k in GameConfig.ACHIEVEMENTS:
			if k != "all_done" and not Profiles.has_achievement(k):
				all = false
				break
		if all:
			unlock("all_done")
	Profiles.save_data()

## Kemajuan 0..1 dan teks "37/100" untuk achievement berbasis penghitung.
func achievement_progress(id: String) -> Array:
	var a: Dictionary = GameConfig.ACHIEVEMENTS[id]
	if Profiles.has_achievement(id):
		return [1.0, "Terbuka"]
	if not a.has("goal"):
		return [0.0, ""]
	var v := mini(counter_value(String(a.stat)), int(a.goal))
	if String(a.stat) == "money_earned":
		return [float(v) / float(a.goal), "%s / %s" % [Progress.rp(v), Progress.rp(int(a.goal))]]
	return [float(v) / float(a.goal), "%d/%d" % [v, int(a.goal)]]

func notify(text: String) -> void:
	record_broken.emit(text)
	_toast.show_text(text)

func mutator_unlocked(m: String) -> bool:
	return Profiles.has_achievement(String(GameConfig.MUTATORS[m].unlock))
