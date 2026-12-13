extends Node
## Progres run: uang, upgrade senjata, perk, bazoka, checkpoint (disimpan ke file), dan transaksi merchant.
## Mode permainan: "campaign" (kampanye 1-50 + siklus), "endless", "practice" (Latihan Boss), "tutorial".
## Mode Develop tetap memakai flag dev_mode (sesi terpisah, tidak pernah menulis simpanan).

signal changed

var save_path := "user://checkpoint.json"     # checkpoint kampanye (diatur Profiles per profil)
var endless_path := "user://endless.json"     # run Endless yang disimpan (diatur Profiles)
var suspend_path := "user://suspend.json"     # progres terakhir tepat saat keluar/close (diatur Profiles)
var resume_suspend_pending := false           # arena baru dimuat untuk memulihkan suspend.json
var mode := "campaign"
var money := 0
var upgrades := {}       # weapon_id -> {kunci_upgrade: level}
var start_wave := 1
var snapshot := {}       # item & amunisi saat checkpoint (dipulihkan di awal arena)
var boss_losses := {}    # id boss -> berapa kali pemain kalah darinya (untuk petunjuk)
var difficulty := "normal"   # kunci GameConfig.DIFFICULTY; dipilih saat Game baru
var full_heal_used := false  # HP penuh hanya bisa dibeli 1x per jeda antar-wave
var perks: Array = []        # id perk yang dimiliki run ini (GameConfig.PERKS)
var perk_offer: Array = []   # 3 kartu yang sedang ditawarkan (disimpan: tidak bisa diacak ulang)
var perk_pending := false    # layar pilih perk belum selesai
var bazooka := 0             # bazoka yang dibawa (maks GameConfig.BAZOOKA.max_carry)
var bazooka_bought_wave := -1   # wave jeda terakhir saat bazoka dibeli (1x per jeda)
var mutators: Array = []     # mutator run ini (GameConfig.MUTATORS)
var mutator_tier := "balanced"   # "balanced" (Seimbang) | "chaos" (Seru-seruan)
var run := {}                # statistik run: time, kills, continues, bazookas, deaths
var retry_boss := false      # arena dimuat dari "Coba lagi boss"
var practice_boss := ""      # mode practice: id boss yang dilawan
var endless_score := 0
var endless_boss_bag: Array = []   # urutan boss Endless yang belum keluar
var tutorial_then_campaign := false   # tutorial dibuka dari Game Baru: selesai -> wave 1

# ---------- mode develop (uji coba; lihat scripts/ui/dev_panel.gd, tombol F3) ----------
# Saat dev_mode aktif, checkpoint TIDAK ditulis supaya simpanan asli aman.
var dev_mode := false
var dev_money := true      # uang tak terbatas
var dev_grenades := true   # granat tak terbatas
var dev_ammo := true       # amunisi tak terbatas
var dev_god := true        # kebal
var dev_fury := false     # Mode Murka tak terbatas (bar selalu penuh, tidak habis; V lagi = matikan)
var dev_boss_only := false # tanpa kroco: wave boss hanya memunculkan bosnya

func _reset_run_state() -> void:
	full_heal_used = false
	money = 0
	upgrades = {}
	start_wave = 1
	snapshot = {}
	boss_losses = {}
	perks = []
	perk_offer = []
	perk_pending = false
	bazooka = 0
	bazooka_bought_wave = -1
	mutators = []
	mutator_tier = "balanced"
	run = {"time": 0.0, "kills": 0, "continues": 0, "bazookas": 0, "deaths": 0}
	retry_boss = false
	resume_suspend_pending = false
	practice_boss = ""
	endless_score = 0
	endless_boss_bag = []
	tutorial_then_campaign = false

## Mulai run baru. diff kosong = pakai tingkat kesulitan yang sedang dipakai (mis. "Ulangi dari awal").
func new_game(diff := "", muts: Array = [], tier := "balanced") -> void:
	if diff != "" and GameConfig.DIFFICULTY.has(diff):
		difficulty = diff
	_reset_run_state()
	dev_mode = false
	mode = "campaign"
	mutator_tier = tier if GameConfig.MUTATOR_TIERS.has(tier) else "balanced"
	for m in muts:
		if GameConfig.MUTATORS.has(m):
			mutators.append(m)
	changed.emit()

## Mulai sesi Mode Develop terpisah total dari simpanan/checkpoint mode normal.
func start_dev_mode() -> void:
	difficulty = "normal"
	_reset_run_state()
	dev_mode = true
	mode = "campaign"
	bazooka = int(GameConfig.BAZOOKA.max_carry)
	changed.emit()

func is_campaign() -> bool:
	return mode == "campaign"

## Simpanan, statistik, dan achievement hanya berjalan di mode "sungguhan" (bukan dev, tutorial, atau mutator Seru-seruan).
func records_enabled() -> bool:
	if dev_mode or mode == "tutorial":
		return false
	if mutator_tier == "chaos" and not mutators.is_empty():
		return false
	return true

func has_mutator(id: String) -> bool:
	return mutators.has(id)

func is_chaos_mutator() -> bool:
	return mutator_tier == "chaos" and not mutators.is_empty()

func mutator_cfg() -> Dictionary:
	return GameConfig.MUTATOR_TIERS.get(mutator_tier, GameConfig.MUTATOR_TIERS["balanced"])

func is_fury_unlimited() -> bool:
	if dev_mode and dev_fury:
		return true
	return has_mutator("blade_fury") and bool(mutator_cfg().fury_unlimited)

# ---------- perk ----------
func has_perk(id: String) -> bool:
	return perks.has(id)

## Acak 3 perk yang belum dimiliki dan sudah boleh muncul di wave n.
func roll_perk_offer(n: int) -> Array:
	var pool: Array = []
	for id in GameConfig.PERKS:
		if not perks.has(id) and n >= int(GameConfig.PERKS[id].min_wave):
			pool.append(id)
	pool.shuffle()
	perk_offer = pool.slice(0, mini(3, pool.size()))
	perk_pending = not perk_offer.is_empty()
	return perk_offer

func choose_perk(id: String) -> bool:
	if not perk_offer.has(id):
		return false
	perks.append(id)
	perk_offer = []
	perk_pending = false
	changed.emit()
	return true

# ---------- petunjuk boss ----------
func record_boss_loss(id: String) -> void:
	if dev_mode or not is_campaign():
		return
	boss_losses[id] = int(boss_losses.get(id, 0)) + 1
	_persist_losses()

## Simpan hitungan kalah ke file checkpoint (tanpa mengubah uang/upgrade/item di dalamnya).
func _persist_losses() -> void:
	if dev_mode or not is_campaign():
		return
	var d := _read()
	if d.is_empty():
		return
	d["boss_losses"] = boss_losses
	_write(d)

func clear_boss_losses(id: String) -> void:
	if dev_mode:
		return
	boss_losses.erase(id)
	_persist_losses()

## Teks petunjuk bila pemain sudah kalah 3 kali dari boss ini, selain itu "".
func boss_hint(id: String) -> String:
	if int(boss_losses.get(id, 0)) >= 3 and GameConfig.BOSS_HINTS.has(id):
		return String(GameConfig.BOSS_HINTS[id])
	return ""

# ---------- uang ----------
## Format tampilan uang: satuan game -> "Rp 1.250.000" (logika tetap pakai satuan, lihat GameConfig.RUPIAH_PER_UNIT).
func rp(units: int) -> String:
	var s := str(absi(units) * int(GameConfig.RUPIAH_PER_UNIT))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if units < 0 else "") + "Rp " + s + out

func add_money(n: int) -> void:
	money += n
	if n > 0 and has_node("/root/Stats"):
		Stats.on_money(n)
	changed.emit()

func spend(n: int) -> bool:
	if money < n:
		return false
	money -= n
	if n > 0 and has_node("/root/Stats"):
		Stats.add("money_spent", n)
		Stats.tutorial("spend")
	changed.emit()
	return true

# ---------- upgrade ----------
func level(id: String, key: String) -> int:
	return int(upgrades.get(id, {}).get(key, 0))

## Definisi upgrade: id "shield" memakai SHIELD_UPGRADES, selain itu UPGRADES (senjata).
func upgrade_def(id: String, key: String) -> Dictionary:
	return GameConfig.SHIELD_UPGRADES[key] if id == "shield" else GameConfig.UPGRADES[key]

## Statistik perisai setelah upgrade (dipakai Player).
func shield_stats() -> Dictionary:
	var d: Dictionary = GameConfig.SHIELD_UPGRADES
	var p: Dictionary = GameConfig.PLAYER
	return {
		"max": float(p.shield_max) * (1.0 + float(d.durability.per_level) * level("shield", "durability")),
		"regen": float(p.shield_regen) * (1.0 + float(d.recovery.per_level) * level("shield", "recovery")),
		"delay": maxf(float(p.shield_regen_delay) - float(d.recovery.delay_per_level) * level("shield", "recovery"), 0.4),
	}

## Biaya upgrade berikutnya; -1 jika sudah maksimal.
func upgrade_cost(id: String, key: String) -> int:
	var u: Dictionary = upgrade_def(id, key)
	var lv := level(id, key)
	if lv >= int(u.max):
		return -1
	return int(round(float(u.cost) * pow(float(u.growth), lv) * _price_perk_mult()))

func buy_upgrade(id: String, key: String) -> bool:
	var c := upgrade_cost(id, key)
	if c < 0 or money < c:
		return false
	if not upgrades.has(id):
		upgrades[id] = {}
	upgrades[id][key] = level(id, key) + 1
	money -= c
	if has_node("/root/Stats"):
		Stats.add("money_spent", c)
		Stats.tutorial("spend")   # upgrade juga dihitung "beli" di misi tutorial Merchant
		Stats.on_upgrade(id)
	changed.emit()
	return true

## Statistik senjata setelah upgrade (dipakai WeaponManager).
func effective(id: String) -> Dictionary:
	var base: Dictionary = GameConfig.WEAPONS[id]
	var s: Dictionary = base.duplicate()
	var u: Dictionary = GameConfig.UPGRADES
	s["damage"] = float(base.damage) * (1.0 + float(u.damage.per_level) * level(id, "damage"))
	if has_mutator("sultan_arsenal"):
		s["damage"] = float(s["damage"]) * float(mutator_cfg().sultan_dmg_mult)
	s["mag_size"] = int(round(float(base.mag_size) * (1.0 + float(u.mag.per_level) * level(id, "mag"))))
	s["reload_time"] = maxf(float(base.reload_time) * (1.0 - float(u.reload.per_level) * level(id, "reload")), 0.35)
	s["fire_interval"] = float(base.fire_interval) * (1.0 - float(u.rate.per_level) * level(id, "rate"))
	if has_perk("eagle_eye"):
		s["crit_mult"] = float(base.crit_mult) + float(GameConfig.PERKS.eagle_eye.value)
	return s

# ---------- belanja ----------
## Perk "Langganan" + mutator "Arsenal Sultan": harga merchant lebih murah.
func _price_perk_mult() -> float:
	var m := 1.0 - float(GameConfig.PERKS.discount.value) if has_perk("discount") else 1.0
	if has_mutator("sultan_arsenal"):
		m *= (1.0 - float(mutator_cfg().sultan_discount))
	return m

## Harga item saat ini (naik per wave, x kesulitan).
func item_price(type: String) -> int:
	return int(round(Balance.price(float(GameConfig.SHOP.items[type]), Balance.current_wave()) * _price_perk_mult()))

func full_heal_price() -> int:
	return int(round(item_price("heal") * float(GameConfig.SHOP.full_heal_mult)))

func buy_item(player: Node, type: String) -> bool:
	var price := item_price(type)
	if money < price or player.inventory.count(type) >= player.inventory.capacity(type):
		return false
	player.inventory.add(type)
	return spend(price)

func buy_full_heal(player: Node) -> bool:
	var price := full_heal_price()
	if full_heal_used or money < price or player.health.current >= player.health.max_health:
		return false
	player.health.heal(player.health.max_health)
	full_heal_used = true
	return spend(price)

# ---------- bazoka ----------
## Dijual setelah Matron (wave 10) dikalahkan di kampanye; di Endless sejak awal.
func bazooka_for_sale() -> bool:
	if dev_mode or mode == "endless" or Profiles.is_dev_profile():
		return true
	return is_campaign() and Balance.current_wave() >= int(GameConfig.BAZOOKA.unlock_after_wave)

func bazooka_price() -> int:
	var base := float(Balance.price(float(GameConfig.BAZOOKA.price), Balance.current_wave()))
	if has_mutator("sultan_arsenal"):
		base *= (1.0 - float(mutator_cfg().sultan_discount))
	return int(round(base))

func can_buy_bazooka() -> bool:
	return bazooka_for_sale() and bazooka < int(GameConfig.BAZOOKA.max_carry) \
		and bazooka_bought_wave != Balance.current_wave() and money >= bazooka_price()

func buy_bazooka() -> bool:
	if not can_buy_bazooka():
		return false
	var price := bazooka_price()
	bazooka += 1
	bazooka_bought_wave = Balance.current_wave()
	if has_node("/root/Stats"):
		Stats.on_bazooka_bought()
	return spend(price)

## Mutator Bazoka Tak Terbatas: tidak pernah habis.
func bazooka_unlimited() -> bool:
	return has_mutator("bazooka_unlimited")

func has_bazooka() -> bool:
	return bazooka > 0 or bazooka_unlimited()

func consume_bazooka() -> void:
	if not bazooka_unlimited():
		bazooka = maxi(bazooka - 1, 0)
	run["bazookas"] = int(run.get("bazookas", 0)) + 1
	changed.emit()

# ---------- checkpoint kampanye ----------
func has_checkpoint() -> bool:
	return FileAccess.file_exists(save_path) and int(_read().get("next_wave", 0)) > 0

## Hapus simpanan checkpoint (dipakai saat pemain memilih mulai dari awal).
func delete_checkpoint() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	delete_suspend()

# ---------- suspend progres terakhir (keluar / close game di tengah run) ----------
func has_suspend() -> bool:
	return FileAccess.file_exists(suspend_path) and not _read_path(suspend_path).is_empty()

func suspend_info() -> Dictionary:
	var d := _read_path(suspend_path)
	if d.is_empty():
		return {}
	var wd: Dictionary = d.get("waves", {})
	var pr: Dictionary = d.get("progress", {})
	return {
		"wave": int(d.get("display_wave", maxi(int(wd.get("wave", 1)), 1))),
		"phase": String(wd.get("phase", "intermission")),
		"difficulty": String(pr.get("difficulty", "normal")),
	}

func save_suspend(data: Dictionary) -> void:
	if dev_mode or not is_campaign() or data.is_empty():
		return
	_write_path(suspend_path, data)

func load_suspend_data() -> Dictionary:
	return _read_path(suspend_path)

func delete_suspend() -> void:
	if FileAccess.file_exists(suspend_path):
		DirAccess.remove_absolute(suspend_path)

func resume_suspend() -> bool:
	var d := _read_path(suspend_path)
	if d.is_empty():
		return false
	dev_mode = false
	mode = "campaign"
	retry_boss = false
	practice_boss = ""
	tutorial_then_campaign = false
	_apply_state(d.get("progress", {}))
	var wd: Dictionary = d.get("waves", {})
	start_wave = maxi(int(d.get("display_wave", int(wd.get("wave", 1)))), 1)
	resume_suspend_pending = true
	changed.emit()
	return true

## Nomor wave yang akan dimulai dari checkpoint (0 jika tidak ada).
func checkpoint_wave() -> int:
	var d := _read()
	return int(d.get("next_wave", 0))

## Tingkat kesulitan yang tersimpan di checkpoint ("" bila tidak ada).
func checkpoint_difficulty() -> String:
	var d := _read()
	return String(d.get("difficulty", "normal")) if not d.is_empty() else ""

func checkpoint_mutators() -> Array:
	return _read().get("mutators", [])

func difficulty_name(id := "") -> String:
	var k := id if id != "" else difficulty
	return String(GameConfig.DIFFICULTY.get(k, GameConfig.DIFFICULTY["normal"]).name)

func _player_snapshot(player: Node) -> Dictionary:
	var items := {}
	for k in player.inventory.items:
		items[k] = int(player.inventory.items[k])
	var weps := {}
	for id in player.weapons.ids:
		weps[id] = {"mag": int(player.weapons.mags[id]), "reserve": int(player.weapons.reserves[id])}
	return {"items": items, "weapons": weps, "fury": float(player.fury.meter) if player.get("fury") else 0.0}

func _state_dict() -> Dictionary:
	return {"money": money, "difficulty": difficulty, "upgrades": upgrades, "perks": perks,
		"perk_offer": perk_offer, "perk_pending": perk_pending, "bazooka": bazooka,
		"mutators": mutators, "mutator_tier": mutator_tier, "run": run}

func save_checkpoint(next_wave: int, player: Node) -> void:
	if dev_mode or not is_campaign():
		return
	snapshot = _player_snapshot(player)
	start_wave = next_wave
	var d := _read()
	d.merge(_state_dict(), true)
	d["version"] = 2
	d["next_wave"] = next_wave
	d["snapshot"] = snapshot
	d["boss_losses"] = boss_losses
	d.erase("boss_ckpt")   # checkpoint biasa baru = checkpoint boss lama tidak berlaku
	# Checkpoint setelah boss (W6, W11, ...) = titik mundur: tetap tersimpan walau checkpoint
	# utama maju ke wave boss berikutnya (kalah di boss W10 -> opsi ulang dari W6).
	if next_wave > 1 and (next_wave - 1) % 5 == 0:
		var base := _state_dict()
		base["wave"] = next_wave
		base["snapshot"] = snapshot
		d["base_ckpt"] = base
	_write(d)

## Wave titik mundur (checkpoint setelah boss sebelumnya); 0 jika belum ada.
func base_checkpoint_wave() -> int:
	return int(_read().get("base_ckpt", {}).get("wave", 0))

func has_base_checkpoint() -> bool:
	return is_campaign() and not dev_mode and base_checkpoint_wave() > 0

## Mundur ke checkpoint setelah boss sebelumnya: checkpoint utama & checkpoint boss ikut diganti,
## jadi "Lanjutkan" dari menu juga mulai dari wave ini.
func load_base_checkpoint() -> bool:
	var d := _read()
	var bc: Dictionary = d.get("base_ckpt", {})
	if bc.is_empty() or int(bc.get("wave", 0)) <= 0:
		return false
	for k in _state_dict():
		if bc.has(k):
			d[k] = bc[k]
	d["next_wave"] = int(bc.wave)
	d["snapshot"] = bc.get("snapshot", {})
	d.erase("boss_ckpt")
	_write(d)
	return continue_game()

## Perbarui hanya data perk di checkpoint (setelah pemain memilih kartu).
func save_perks() -> void:
	if dev_mode or not is_campaign():
		return
	var d := _read()
	if d.is_empty():
		return
	d["perks"] = perks
	d["perk_offer"] = perk_offer
	d["perk_pending"] = perk_pending
	var bc: Dictionary = d.get("boss_ckpt", {})
	if not bc.is_empty():
		bc["perks"] = perks
	var base: Dictionary = d.get("base_ckpt", {})
	if not base.is_empty() and int(d.get("next_wave", 0)) == int(base.get("wave", -1)):
		base["perks"] = perks
		base["perk_offer"] = perk_offer
		base["perk_pending"] = perk_pending
	_write(d)

## Simpan statistik run (waktu, kill, dll.) tanpa mengubah isi checkpoint lain.
func save_run() -> void:
	if dev_mode or not is_campaign():
		return
	var d := _read()
	if d.is_empty():
		return
	d["run"] = run
	_write(d)

func _apply_state(d: Dictionary) -> void:
	money = int(d.get("money", 0))
	var df := String(d.get("difficulty", "normal"))
	difficulty = df if GameConfig.DIFFICULTY.has(df) else "normal"
	upgrades = {}
	var up: Dictionary = d.get("upgrades", {})
	for id in up:
		upgrades[id] = {}
		for key in up[id]:
			upgrades[id][key] = int(up[id][key])
	perks = Array(d.get("perks", [])).filter(func(p): return GameConfig.PERKS.has(p))
	perk_offer = Array(d.get("perk_offer", [])).filter(func(p): return GameConfig.PERKS.has(p))
	perk_pending = bool(d.get("perk_pending", false)) and not perk_offer.is_empty()
	bazooka = int(d.get("bazooka", 0))
	mutators = Array(d.get("mutators", [])).filter(func(m): return GameConfig.MUTATORS.has(m))
	var mt := String(d.get("mutator_tier", "balanced"))
	mutator_tier = mt if GameConfig.MUTATOR_TIERS.has(mt) else "balanced"
	var r: Dictionary = d.get("run", {})
	run = {"time": float(r.get("time", 0.0)), "kills": int(r.get("kills", 0)),
		"continues": int(r.get("continues", 0)), "bazookas": int(r.get("bazookas", 0)),
		"deaths": int(r.get("deaths", 0))}

func continue_game() -> bool:
	var d := _read()
	if d.is_empty() or int(d.get("next_wave", 0)) <= 0:
		return false
	dev_mode = false
	mode = "campaign"
	retry_boss = false
	resume_suspend_pending = false
	practice_boss = ""
	tutorial_then_campaign = false
	full_heal_used = false
	bazooka_bought_wave = -1
	_apply_state(d)
	start_wave = int(d.get("next_wave", 1))
	snapshot = d.get("snapshot", {})
	# hitungan kalah boss TIDAK dikembalikan ke kondisi checkpoint: ambil yang terbesar
	# antara yang sedang berjalan dan yang tersimpan, supaya petunjuk 3x kalah tetap muncul.
	var bl: Dictionary = d.get("boss_losses", {})
	for k in bl:
		boss_losses[k] = maxi(int(boss_losses.get(k, 0)), int(bl[k]))
	run["continues"] = int(run.get("continues", 0)) + 1
	delete_suspend()
	changed.emit()
	return true

# ---------- checkpoint boss (F13: "Coba lagi boss") ----------
## Disimpan saat wave boss dimulai (setelah jeda belanja selesai).
func save_boss_checkpoint(wave_n: int, player: Node) -> void:
	if dev_mode or not is_campaign():
		return
	var d := _read()   # boleh belum ada file (boss pertama, wave 5): hanya boss_ckpt yang ditulis
	var bc := _state_dict()
	bc["wave"] = wave_n
	bc["snapshot"] = _player_snapshot(player)
	d["boss_ckpt"] = bc
	_write(d)

func has_boss_checkpoint() -> bool:
	return is_campaign() and not dev_mode and int(_read().get("boss_ckpt", {}).get("wave", 0)) > 0

func boss_checkpoint_wave() -> int:
	return int(_read().get("boss_ckpt", {}).get("wave", 0))

func clear_boss_checkpoint() -> void:
	var d := _read()
	if d.has("boss_ckpt"):
		d.erase("boss_ckpt")
		_write(d)

## Muat ulang kondisi persis saat wave boss dimulai. Arena langsung bersiap ke wave boss (toko tutup).
func load_boss_checkpoint() -> bool:
	var d := _read()
	var bc: Dictionary = d.get("boss_ckpt", {})
	if bc.is_empty() or int(bc.get("wave", 0)) <= 0:
		return false
	dev_mode = false
	mode = "campaign"
	practice_boss = ""
	full_heal_used = true   # jeda belanja sebelum boss tidak diulang
	_apply_state(bc)
	start_wave = int(bc.wave)
	snapshot = bc.get("snapshot", {})
	retry_boss = true
	var bl: Dictionary = d.get("boss_losses", {})
	for k in bl:
		boss_losses[k] = maxi(int(boss_losses.get(k, 0)), int(bl[k]))
	run["continues"] = int(run.get("continues", 0)) + 1
	delete_suspend()
	changed.emit()
	return true

# ---------- Endless ----------
func new_endless(diff: String) -> void:
	difficulty = diff if GameConfig.DIFFICULTY.has(diff) else "normal"
	_reset_run_state()
	dev_mode = false
	mode = "endless"
	money = int(GameConfig.ENDLESS.start_money)
	changed.emit()

func has_endless_save() -> bool:
	return FileAccess.file_exists(endless_path)

func endless_save_info() -> Dictionary:
	return _read_path(endless_path)

## Simpan & keluar (hanya di jeda antar-wave). Mati = simpanan dihapus.
func save_endless(next_wave: int, player: Node) -> void:
	if mode != "endless" or dev_mode:
		return
	var d := _state_dict()
	d["next_wave"] = next_wave
	d["snapshot"] = _player_snapshot(player)
	d["score"] = endless_score
	d["boss_bag"] = endless_boss_bag
	_write_path(endless_path, d)

func continue_endless() -> bool:
	var d := _read_path(endless_path)
	if d.is_empty():
		return false
	_reset_run_state()
	dev_mode = false
	mode = "endless"
	_apply_state(d)
	start_wave = int(d.get("next_wave", 1))
	snapshot = d.get("snapshot", {})
	endless_score = int(d.get("score", 0))
	endless_boss_bag = d.get("boss_bag", [])
	changed.emit()
	return true

func delete_endless() -> void:
	if FileAccess.file_exists(endless_path):
		DirAccess.remove_absolute(endless_path)

# ---------- Latihan Boss ----------
## Perlengkapan standar yang sama untuk semua orang supaya rekor waktu adil.
func start_practice(boss_id: String, diff: String) -> void:
	difficulty = diff if GameConfig.DIFFICULTY.has(diff) else "normal"
	_reset_run_state()
	dev_mode = false
	mode = "practice"
	practice_boss = boss_id
	var n := practice_wave(boss_id)
	start_wave = n
	upgrades = practice_upgrades(n)
	# Latihan langsung mulai dari boss (tanpa farming wave sebelumnya): semua perlengkapan penuh.
	snapshot = {"items": {}, "weapons": {}, "full_items": true, "full_ammo": true,
		"fury": float(GameConfig.FURY.max)}
	changed.emit()

static func practice_wave(boss_id: String) -> int:
	if boss_id == String(GameConfig.FINAL_BOSS.id):
		return int(GameConfig.FINAL_BOSS.wave)
	var i: int = GameConfig.BOSS_ORDER.find(boss_id)
	return (maxi(i, 0) + 1) * 5

## Level upgrade "rata-rata pemain" di wave n: ±69% semua upgrade di wave 49 (lihat docs/rencana_balance.md),
## naik merata dari wave 1.
static func practice_upgrades(n: int) -> Dictionary:
	var k := clampf(float(GameConfig.PRACTICE.upgrade_share) * float(n) / 50.0, 0.0, 1.0)
	var out := {}
	for wid in GameConfig.WEAPONS:
		out[wid] = {}
		for key in GameConfig.UPGRADES:
			out[wid][key] = int(round(float(GameConfig.UPGRADES[key].max) * k))
	out["shield"] = {}
	for key in GameConfig.SHIELD_UPGRADES:
		out["shield"][key] = int(round(float(GameConfig.SHIELD_UPGRADES[key].max) * k))
	return out

# ---------- Tutorial ----------
func start_tutorial(then_campaign: bool, diff := "normal") -> void:
	difficulty = diff if GameConfig.DIFFICULTY.has(diff) else "normal"
	var muts := mutators.duplicate()
	var tier := mutator_tier
	_reset_run_state()
	mutators = muts
	mutator_tier = tier
	dev_mode = false
	mode = "tutorial"
	tutorial_then_campaign = then_campaign
	changed.emit()

# ---------- file ----------
func _read() -> Dictionary:
	return _read_path(save_path)

func _write(d: Dictionary) -> void:
	_write_path(save_path, d)

static func _read_path(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var data = JSON.parse_string(f.get_as_text())
	return data if typeof(data) == TYPE_DICTIONARY else {}

static func _write_path(path: String, d: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))

## Dipanggil arena saat mulai: pulihkan item & amunisi dari checkpoint.
func apply_snapshot(player: Node) -> void:
	if snapshot.is_empty():
		return
	var items: Dictionary = snapshot.get("items", {})
	for k in items:
		if player.inventory.items.has(k):
			player.inventory.items[k] = mini(int(items[k]), player.inventory.capacity(k))
	if bool(snapshot.get("full_items", false)):   # Latihan Boss: heal/frag/flash penuh sesuai kapasitas
		for k in player.inventory.items:
			player.inventory.items[k] = player.inventory.capacity(k)
	player.inventory.changed.emit()
	var weps: Dictionary = snapshot.get("weapons", {})
	for id in weps:
		if player.weapons.mags.has(id):
			player.weapons.mags[id] = int(weps[id].mag)
			player.weapons.reserves[id] = int(weps[id].reserve)
	if bool(snapshot.get("full_ammo", false)):
		for id in player.weapons.ids:
			var s := effective(id)
			player.weapons.mags[id] = int(s.mag_size)
			player.weapons.reserves[id] = int(s.max_reserve)
	player.weapons.changed.emit()
	if player.get("fury"):
		player.fury.meter = clampf(float(snapshot.get("fury", 0.0)), 0.0, float(GameConfig.FURY.max))
