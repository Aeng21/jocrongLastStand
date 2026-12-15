extends Node
## Mengatur gelombang: komposisi, scaling (bukan sekadar HP), spawn (darat & dari atas),
## jeda antar-wave, drop uang/item.
## Wave 1 basic | 2 +ranged | 3 +fast/armored/drone | 5 boss 1 (Warden) | 6+ heavy & Bloater |
## 10 boss 2 (Matron) | 11+ Phantom | 15 boss | 16+ Medic ... (lihat docs/rencana_musuh_boss.md)
## Musuh baru muncul SETELAH tiap boss supaya variasinya terasa tapi tidak berlebihan.

signal wave_started(n: int, boss: bool)
signal wave_cleared(n: int)
signal boss_spawned(boss)
signal boss_defeated(boss, summary: Dictionary)   # summary: {time, hits, best, new_best, bazooka}

const SCRIPTS := {
	"basic": preload("res://scripts/enemies/basic_enemy.gd"),
	"ranged": preload("res://scripts/enemies/ranged_enemy.gd"),
	"armored": preload("res://scripts/enemies/armored_enemy.gd"),
	"fast": preload("res://scripts/enemies/fast_enemy.gd"),
	"heavy": preload("res://scripts/enemies/heavy_enemy.gd"),
	"flyer": preload("res://scripts/enemies/flyer_enemy.gd"),
	"bloater": preload("res://scripts/enemies/bloater_enemy.gd"),
	"phantom": preload("res://scripts/enemies/phantom_enemy.gd"),
	"medic": preload("res://scripts/enemies/medic_enemy.gd"),
	"crawler": preload("res://scripts/enemies/crawler_enemy.gd"),
	"splitter": preload("res://scripts/enemies/splitter_enemy.gd"),
	"shield": preload("res://scripts/enemies/shield_enemy.gd"),
	"spitter": preload("res://scripts/enemies/spitter_enemy.gd"),
	"hunter": preload("res://scripts/enemies/hunter_enemy.gd"),
	"summoner": preload("res://scripts/enemies/summoner_enemy.gd"),
	"berserker": preload("res://scripts/enemies/berserker_enemy.gd"),
	"warden": preload("res://scripts/enemies/boss.gd"),
	"matron": preload("res://scripts/enemies/matron_boss.gd"),
	"duelist": preload("res://scripts/enemies/duelist_boss.gd"),
	"queen": preload("res://scripts/enemies/queen_boss.gd"),
	"colossus": preload("res://scripts/enemies/colossus_boss.gd"),
	"furnace": preload("res://scripts/enemies/furnace_boss.gd"),
	"primewarden": preload("res://scripts/enemies/prime_warden_boss.gd"),
	"sovereign": preload("res://scripts/enemies/sovereign_boss.gd"),
	"mirror": preload("res://scripts/enemies/mirror_boss.gd"),
	"architect": preload("res://scripts/enemies/architect_boss.gd"),
	"mulyono": preload("res://scripts/enemies/mulyono_boss.gd"),
}
## Urutan boss: wave 5, 10, 15, ... 50. Setelah wave 50 siklus mulai lagi (lebih kuat).
const BOSS_ORDER := GameConfig.BOSS_ORDER
const BOSSES := BOSS_ORDER
const PICKUP := preload("res://scripts/items/pickup.gd")

var host: Node = null
var arena_width := 1280.0
var floor_y := 320.0
var wave := 0
var phase := "intermission"
var queue: Array[String] = []
var alive := 0
var boss_alive := false
var current_boss_id := ""
var _spawn_cd := 0.0
var _intermission_t := 0.0   # lama jeda berjalan; input mulai-wave diabaikan 1.2 detik pertama
var _boss_max_phase := 3
var _boss_mult := 1.0
var _no_ammo_kills := 0      # kill beruntun tanpa drop amunisi (untuk jaminan "pity")
var _emergency_t := 0.0      # detik sejak SEMUA senjata kosong (peluru darurat di lantai)
var _emergency_pickup: Node = null
var _wave_t0 := 0.0          # telemetri: waktu mulai wave
var _dmg_taken := 0.0        # telemetri: damage yang diterima pemain di wave ini
var _hooked_player: Node = null
var auto_start_enabled := true   # false = wave tidak bisa dimulai (layar perk/tutorial)

## Sisa detik jeda otomatis Endless (untuk HUD), -1 bila bukan Endless.
func endless_countdown() -> float:
	if Progress.mode != "endless" or phase != "intermission":
		return -1.0
	return maxf(float(GameConfig.ENDLESS.intermission) - _intermission_t, 0.0)

func remaining() -> int:
	return queue.size() + alive

func is_boss_wave(n: int) -> bool:
	return n % 5 == 0 or is_final_wave(n)

## Wave boss FINAL (Mbah Mulyono): tepat setelah boss wave 50, hanya di kampanye
## (dan Latihan Boss untuk boss final). Ditampilkan "FINAL", bukan nomor wave.
func is_final_wave(n: int) -> bool:
	if n != int(GameConfig.FINAL_BOSS.wave):
		return false
	if Progress.mode == "practice":
		return String(Progress.practice_boss) == String(GameConfig.FINAL_BOSS.id)
	return Progress.mode == "campaign"

## Label wave untuk HUD/pesan: "FINAL" untuk boss final, selain itu nomornya.
func wave_label(n: int) -> String:
	return "FINAL" if is_final_wave(n) else str(n)

## Boss untuk wave kelipatan 5 (tiap boss unik; siklus ulang setelah wave 50) + boss final.
func boss_for(n: int) -> String:
	if is_final_wave(n):
		return String(GameConfig.FINAL_BOSS.id)
	return BOSS_ORDER[(int(n / 5.0) - 1) % BOSS_ORDER.size()]

## Jumlah fase boss: Warden pertama 2 fase, Prime 4, Architect 5, lainnya 3.
func boss_phases(id: String, n: int) -> int:
	match id:
		"warden": return 2 if n < 10 else 3
		"primewarden": return 4
		"architect", "mulyono": return 5
	return 3

## Komposisi musuh (tipe -> jumlah) untuk wave n.
func composition(n: int) -> Dictionary:
	var c := {}
	match n:
		1: c = {"basic": 4}
		2: c = {"basic": 4, "ranged": 2}
		3: c = {"basic": 3, "ranged": 2, "fast": 2, "armored": 1, "flyer": 1}
		4: c = {"basic": 3, "ranged": 3, "fast": 3, "armored": 2, "flyer": 2}
		_:
			c = _weighted(n)
	if is_final_wave(n):
		return {}   # boss final bertarung sendirian
	if is_boss_wave(n):
		# wave boss: musuh biasa lebih sedikit sebagai anak buah
		c = {"basic": 2 + int(n / 10.0), "ranged": 1 + int(n / 10.0)}
		if n >= 10:
			c["armored"] = 1
	return c

## Wave 5+: bobot tiap jenis (jenis baru masuk setelah tiap boss), lalu diskalakan ke
## Balance.target_count(n) supaya jumlah total naik mulus (gigi gergaji, tidak mentok di 40).
func _weighted(n: int) -> Dictionary:
	var w := {"basic": 3.0 + n / 6.0, "ranged": 2.0 + n / 6.0, "fast": 2.0 + n / 6.0,
		"armored": 1.0 + n / 8.0, "flyer": 1.0 + n / 6.0}
	if n >= 6:
		w["heavy"] = 1.0 + (n - 6) / 8.0
	# Endless: semua jenis kroco tersedia lebih cepat (mulai GameConfig.ENDLESS.all_enemies_from)
	var all_from := int(GameConfig.ENDLESS.all_enemies_from) if Progress.mode == "endless" else 999
	for row in [[6, "bloater", 3.0], [11, "phantom", 6.0], [16, "medic", 8.0], [21, "splitter", 6.0],
			[26, "shield", 6.0], [31, "spitter", 6.0], [36, "hunter", 6.0], [41, "summoner", 8.0],
			[46, "berserker", 6.0]]:
		var from := mini(int(row[0]), all_from)
		if n >= from:
			w[row[1]] = 1.0 + (n - from) / float(row[2])
	var tot := 0.0
	for k in w:
		tot += float(w[k])
	var target := Balance.target_count(n)
	# pembagian sisa terbesar: total selalu tepat = target (tiap jenis minimal 1)
	var out := {}
	var rest := []
	var used := 0
	for k in w:
		var exact := float(w[k]) * target / tot
		out[k] = maxi(1, int(floor(exact)))
		used += int(out[k])
		rest.append([exact - floor(exact), k])
	rest.sort_custom(func(a, b): return a[0] > b[0])
	var i := 0
	while used < target and i < rest.size():
		out[rest[i][1]] += 1
		used += 1
		i += 1
	return out

## Endless: boss acak, tidak berulang sebelum kesepuluhnya keluar (urutan disimpan di Progress).
func _endless_boss() -> String:
	if Progress.endless_boss_bag.is_empty():
		var bag: Array = BOSS_ORDER.duplicate()
		bag.shuffle()
		Progress.endless_boss_bag = bag
	return String(Progress.endless_boss_bag.pop_front())

func hp_mult(n: int) -> float:
	return Balance.hp_mult(n)

func speed_mult(n: int) -> float:
	return Balance.speed_mult(n)

func aggression(n: int) -> float:
	return Balance.aggression(n)

func _physics_process(delta: float) -> void:
	match phase:
		"intermission":
			# Wave berikutnya dimulai pemain (default: Spasi sekali), tidak otomatis.
			# Jeda awal 1.2 detik + tidak saat klik kiri ditahan, agar Spasi (ganti senjata)
			# di akhir pertempuran tidak langsung memulai wave baru.
			_intermission_t += delta
			var busy := host != null and bool(host.get("_transitioning"))
			if busy:
				return
			if Progress.mode == "endless" and auto_start_enabled and not Progress.perk_pending \
					and _intermission_t >= float(GameConfig.ENDLESS.intermission):
				start_next_wave()
			elif auto_start_enabled and Input.is_action_just_pressed("next_wave") and _intermission_t >= 1.2 \
					and not Input.is_action_pressed("shoot"):
				# Di kampanye (termasuk Mode Develop): pemain berjalan ke sisi kanan layar untuk lanjut wave.
				# Di Endless & test headless: tombol Spasi tetap berfungsi.
				var walk_only := Progress.mode == "campaign" \
					and DisplayServer.get_name() != "headless"
				if not walk_only:
					start_next_wave()
		"fighting":
			_spawn_cd -= delta
			if not queue.is_empty() and _spawn_cd <= 0.0 and alive < Balance.max_alive(wave):
				_spawn_next()
			_update_emergency_ammo(delta)
			if queue.is_empty() and alive <= 0:
				_clear()

## Spawn berikutnya: biasanya satu musuh, kadang segerombol sekaligus (WAVE.group_*).
## Jumlah total per wave tidak berubah; hanya cara datangnya.
func _spawn_next() -> void:
	var W: Dictionary = GameConfig.WAVE
	var room := Balance.max_alive(wave) - alive
	var group := 1
	if wave >= int(W.group_from_wave) and room >= int(W.group_min) and randf() < float(W.group_chance):
		group = mini(randi_range(int(W.group_min), int(W.group_max)), room)
	# boss tidak pernah masuk gerombolan
	var n := 0
	while n < group and n < queue.size() and not _is_boss_id(queue[n]):
		n += 1
	if n <= 1:
		_spawn(queue.pop_front())
		_spawn_cd = float(W.spawn_interval)
		return
	var side := _spawn_side(false)
	var pincer := randf() < float(W.group_pincer)
	for i in n:
		var sd := side
		if pincer and i % 2 == 1:
			sd = arena_width - side
		var off := floorf(float(i) / (2.0 if pincer else 1.0)) * float(W.group_spread)
		var x := sd + (off if sd < arena_width * 0.5 else -off)
		_spawn(queue.pop_front(), Vector2(x, floor_y - 4.0))
	_spawn_cd = float(W.group_rest)

func _is_boss_id(id: String) -> bool:
	return BOSSES.has(id) or id == String(GameConfig.FINAL_BOSS.id)

## Peluru darurat: bila SEMUA senjata kosong, sekotak amunisi handgun muncul di lantai tiap
## WAVE.emergency_ammo_boss (boss fight) / emergency_ammo_wave detik. Hanya satu kotak darurat sekaligus.
func _update_emergency_ammo(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player")
	if p == null or not p.get("weapons") or not p.weapons.has_method("all_empty") or not p.weapons.all_empty():
		_emergency_t = 0.0
		return
	if is_instance_valid(_emergency_pickup) and not _emergency_pickup.is_queued_for_deletion():
		return
	_emergency_t += delta
	var every := float(GameConfig.WAVE.emergency_ammo_boss if boss_alive else GameConfig.WAVE.emergency_ammo_wave)
	if _emergency_t < every:
		return
	_emergency_t = 0.0
	var wid := "handgun" if p.weapons.ids.has("handgun") else String(p.weapons.ids[0])
	# di sisi arena yang jauh dari pemain: harus diambil, tidak jatuh di kaki
	var px: float = p.global_position.x
	var x := clampf(arena_width - px + randf_range(-120.0, 120.0), 60.0, arena_width - 60.0)
	if absf(x - px) < 160.0:
		x = clampf(px + (240.0 if px < arena_width * 0.5 else -240.0), 60.0, arena_width - 60.0)
	_emergency_pickup = _drop("ammo", Vector2(x, floor_y), wid)
	Fx.popup(_emergency_pickup.global_position + Vector2(0.0, -30.0), "AMUNISI DARURAT", Color("ffd36b"))

## Dipanggil saat pemain menekan L (atau oleh tes).
func start_next_wave() -> void:
	if phase == "intermission":
		_start_wave()

## Mode develop: batalkan wave berjalan lalu siapkan jeda sebelum wave n (mulai dengan tombol next_wave).
func jump_to_wave(n: int) -> void:
	n = maxi(n, 1)
	queue.clear()
	for grp in ["enemies", "enemy_projectiles", "portals", "boss_minions"]:
		for node in get_tree().get_nodes_in_group(grp):
			node.queue_free()
	alive = 0
	boss_alive = false
	current_boss_id = ""
	wave = n - 1
	phase = "intermission"
	_intermission_t = 1.2
	Balance.enemy_dmg_mult = 1.0
	if host and host.get("hud") and host.hud.view:
		host.hud.view.boss = null
	if host and is_instance_valid(host.get("merchant")):
		host.merchant.set_open(true)

func _start_wave() -> void:
	wave += 1
	phase = "fighting"
	queue.clear()
	for pk in get_tree().get_nodes_in_group("pickups"):   # item sisa wave lalu berkedip lalu hilang
		pk.expire_now()
	_hook_player()
	_wave_t0 = Time.get_ticks_msec() / 1000.0
	_dmg_taken = 0.0
	var comp := composition(wave)
	var list: Array[String] = []
	for type in comp:
		for i in int(comp[type]):
			list.append(type)
	list.shuffle()
	if Progress.dev_mode and Progress.dev_boss_only:   # mode develop: tanpa kroco
		list.clear()
	if is_boss_wave(wave):
		var bid := _endless_boss() if Progress.mode == "endless" else boss_for(wave)
		list.push_front(bid)
		_boss_max_phase = boss_phases(bid, wave)
		# boss final dihitung seperti wave 50 (belum siklus kedua); tetap ikut pengali kesulitan
		var bw := wave - 1 if is_final_wave(wave) else wave
		_boss_mult = Balance.boss_hp_mult(bw)
		if bid == "warden" and wave >= 10:   # Warden siklus berikutnya: 3 fase, lebih tebal
			_boss_mult *= 1.8
		Balance.enemy_dmg_mult = Balance.boss_dmg_mult(bw)
	else:
		Balance.enemy_dmg_mult = Balance.dmg_mult(wave)
	queue = list
	_spawn_cd = 0.3
	Sfx.play("wave")
	Stats.on_wave_started(wave, is_boss_wave(wave))
	wave_started.emit(wave, is_boss_wave(wave))

func _clear() -> void:
	phase = "intermission"
	_intermission_t = 0.0
	if Progress.mode == "endless":
		Progress.endless_score += int(GameConfig.ENDLESS.score_wave) * wave
	_supply()
	_log_wave()
	wave_cleared.emit(wave)

func _hook_player() -> void:
	var p := get_tree().get_first_node_in_group("player")
	if p and p != _hooked_player and p.get("health"):
		_hooked_player = p
		p.health.damaged.connect(func(a: float): _dmg_taken += a)

## Telemetri playtest: satu baris per wave ke user://balance_log.csv
## (wave, kesulitan, detik, damage diterima, HP akhir, uang).
func _log_wave() -> void:
	if Progress.dev_mode:
		return
	var path := "user://balance_log.csv"
	var new_file := not FileAccess.file_exists(path)
	var f := FileAccess.open(path, FileAccess.WRITE if new_file else FileAccess.READ_WRITE)
	if f == null:
		return
	f.seek_end()
	if new_file:
		f.store_line("wave,difficulty,seconds,damage_taken,hp_end,money")
	var hp := -1.0
	if is_instance_valid(_hooked_player):
		hp = float(_hooked_player.health.current)
	f.store_line("%d,%s,%.1f,%.1f,%.1f,%d" % [wave, Progress.difficulty,
		Time.get_ticks_msec() / 1000.0 - _wave_t0, _dmg_taken, hp, Progress.money])

func _spawn(id: String, at := Vector2.INF) -> void:
	var is_boss := _is_boss_id(id)
	var e: Node2D = SCRIPTS[id].new()
	e.aggression = Balance.boss_aggression(wave) if is_boss else aggression(wave)
	if is_boss:
		e.max_phase = _boss_max_phase
		e.hp_mult = _boss_mult
		boss_alive = true
		current_boss_id = id
		e.phase_changed.connect(_on_boss_phase)
		if e.has_signal("summon_request"):
			e.summon_request.connect(_on_summon)
	else:
		e.hp_mult = hp_mult(wave)
		e.speed_mult = speed_mult(wave)
		if e.has_signal("summon_request"):
			e.summon_request.connect(_on_summon)
	host.add_child(e)
	var flying: bool = e.flying
	var from_above: bool = flying or (wave >= 2 and not is_boss and at == Vector2.INF \
		and randf() < float(GameConfig.WAVE.drop_in_chance))
	if at != Vector2.INF and not flying:
		e.global_position = at
	elif from_above:
		var pos := _top_pos()
		e.global_position = pos
		if not flying:
			e._dropping = true
			Fx.marker(Vector2(pos.x, floor_y))
	else:
		e.global_position = _spawn_pos(is_boss)
	e.died.connect(_on_died)
	alive += 1
	if is_boss:
		boss_spawned.emit(e)
		Stats.on_boss_spawn(id)
		Sfx.play("roar")

func _spawn_pos(boss: bool) -> Vector2:
	return Vector2(_spawn_side(boss) + randf_range(-20.0, 20.0), floor_y - 4.0)

## Sisi spawn darat (x): 70% sisi yang jauh dari pemain (boss selalu).
func _spawn_side(boss: bool) -> float:
	var px := arena_width * 0.5
	var p := get_tree().get_first_node_in_group("player")
	if p:
		px = p.global_position.x
	var far_side := 40.0 if px > arena_width * 0.5 else arena_width - 40.0
	return far_side if (boss or randf() < 0.7) else (arena_width - 40.0 if far_side < 100.0 else 40.0)

## Titik muncul di atas layar (terjun / terbang masuk).
func _top_pos() -> Vector2:
	var px := arena_width * 0.5
	var p := get_tree().get_first_node_in_group("player")
	if p:
		px = p.global_position.x
	return Vector2(clampf(px + randf_range(-280.0, 280.0), 60.0, arena_width - 60.0), -30.0)

## Musuh tambahan yang lahir saat wave berjalan (anak Splitter). Ikut dihitung agar wave tidak selesai dini.
func _spawn_extra(id: String, pos: Vector2) -> void:
	var e: Node2D = SCRIPTS[id].new()
	e.hp_mult = hp_mult(wave)
	e.speed_mult = speed_mult(wave)
	e.aggression = aggression(wave)
	host.add_child(e)
	e.global_position = pos
	e.died.connect(_on_died)
	alive += 1

func _on_boss_phase(n: int) -> void:
	if Progress.dev_mode and Progress.dev_boss_only:
		return
	if n == 3:   # fase 3: memanggil anak buah
		queue.push_front("fast")
		queue.push_front("basic")
		_spawn_cd = 0.2

func _on_summon(id: String, count: int) -> void:
	if Progress.dev_mode and Progress.dev_boss_only:
		return
	for i in count:
		queue.push_front(id)
	_spawn_cd = 0.2

func _random_weapon() -> String:
	return String(Settings.slots.pick_random())

## Peluang amunisi jatuh dari satu musuh; naik bila ada senjata yang cadangannya menipis.
func ammo_drop_chance() -> float:
	var bonus := float(GameConfig.PERKS.scavenger.value) if Progress.has_perk("scavenger") else 0.0
	var p := get_tree().get_first_node_in_group("player")
	if p:
		for id in p.weapons.ids:
			var mx: float = float(Progress.effective(id).max_reserve)
			if float(p.weapons.reserves[id]) / mx < 0.25:
				return minf(Balance.ammo_drop_chance(true) + bonus, 0.95)
	return minf(Balance.ammo_drop_chance(false) + bonus, 0.95)

## Pilih senjata penerima amunisi. Bobot = WEAPONS.ammo_weight (peluru umum sering, peluru langka
## jarang) x kebutuhan (cadangan yang paling tipis lebih sering terpilih).
## rare_only = hanya senjata ber-"rare" (shotgun/sniper): drop musuh besar & boss.
func _ammo_weapon(rare_only := false) -> String:
	var ids: Array = []
	for id in Settings.slots:
		if GameConfig.WEAPONS.has(id) and (not rare_only or bool(GameConfig.WEAPONS[id].get("rare", false))):
			ids.append(id)
	if ids.is_empty():
		return _random_weapon()
	var p := get_tree().get_first_node_in_group("player")
	var weights: Array[float] = []
	var total := 0.0
	for id in ids:
		var ratio := 0.0
		if p:
			var mx: float = float(Progress.effective(id).max_reserve)
			ratio = clampf(float(p.weapons.reserves.get(id, 0)) / mx, 0.0, 1.0)
		var w := (1.0 if rare_only else float(GameConfig.WEAPONS[id].get("ammo_weight", 1.0))) * (0.3 + (1.0 - ratio))
		weights.append(w)
		total += w
	var r := randf() * total
	for i in weights.size():
		r -= weights[i]
		if r <= 0.0:
			return String(ids[i])
	return String(ids[0])

func _on_died(e) -> void:
	alive -= 1
	var cash := int(float(GameConfig.CASH.get(e.type_id, 10)) * Balance.cash_mult(wave))
	if Progress.has_mutator("sultan_arsenal"):
		cash = int(round(float(cash) * float(Progress.mutator_cfg().sultan_cash_mult)))
	if not e.is_boss:
		Stats.on_kill(e)
	if Progress.mode == "endless":
		Progress.endless_score += int(round(float(GameConfig.CASH.get(e.type_id, 10)) * Balance.hp_mult(wave)))
	if e.is_boss:
		boss_alive = false
		Progress.clear_boss_losses(e.type_id)
		var by_bazooka := bool(e.get_meta("bazooka_kill", false))
		if by_bazooka:
			cash = int(cash * float(GameConfig.BAZOOKA.boss_cash_mult))
		var summary := Stats.on_boss_killed(e.type_id, by_bazooka, wave)
		summary["bazooka"] = by_bazooka
		boss_defeated.emit(e, summary)
		Fx.boss_death_fx()
		for t in ["heal", "heal"]:
			_drop(t, e.global_position + Vector2(randf_range(-50.0, 50.0), 0.0))
		for i in 3:   # 2 kotak biasa + 1 kotak peluru langka
			_drop("ammo", e.global_position + Vector2(randf_range(-50.0, 50.0), 0.0), _ammo_weapon(i == 2))
		_drop_cash(e.global_position, int(cash / 4.0) * 4, 60.0)   # total sama dengan versi 4 tumpukan lama
		return
	if e.type_id == "splitter":
		for side in [-1.0, 1.0]:
			_spawn_extra("crawler", e.global_position + Vector2(side * 14.0, -10.0))
	_drop_cash(e.global_position, cash)
	_no_ammo_kills += 1
	# kill dengan pisau saat SEMUA senjata kosong = amunisi dijamin (pisau = penyelamat terakhir)
	var pity := int(GameConfig.PERKS.scavenger.pity) if Progress.has_perk("scavenger") else int(GameConfig.WAVE.ammo_pity)
	var rescue := bool(e.get_meta("knife_hit", false)) and _player_all_empty()
	if randf() < ammo_drop_chance() or _no_ammo_kills >= pity or rescue:
		_no_ammo_kills = 0
		_drop("ammo", e.global_position, _ammo_weapon())
	# musuh besar: kadang menjatuhkan peluru langka (shotgun/sniper) di luar drop biasa
	if float(GameConfig.ENEMIES.get(e.type_id, {}).get("hp", 0.0)) >= float(GameConfig.WAVE.rare_elite_hp) \
			and randf() < float(GameConfig.WAVE.rare_elite_chance):
		_drop("ammo", e.global_position + Vector2(randf_range(-24.0, 24.0), 0.0), _ammo_weapon(true))
	if randf() < Balance.item_drop_chance():
		var r := randf()
		_drop("heal" if r < 0.4 else ("frag" if r < 0.7 else "flash"), e.global_position)

func _player_all_empty() -> bool:
	var p := get_tree().get_first_node_in_group("player")
	return p != null and p.get("weapons") != null and p.weapons.has_method("all_empty") and p.weapons.all_empty()

## Dipanggil boss saat ganti fase: 1 kotak biasa + 1 kotak peluru langka.
func drop_ammo_near(pos: Vector2) -> void:
	for rare in [false, true]:
		var x := clampf(pos.x + randf_range(-80.0, 80.0), 40.0, arena_width - 40.0)
		_drop("ammo", Vector2(x, floor_y), _ammo_weapon(rare))

## Pecahan uang Rupiah yang ada (dalam Rupiah), besar ke kecil.
const RUPIAH_NOTES := [100000, 50000, 20000, 10000, 5000, 2000, 1000]

## Pecah nominal jadi lembaran pecahan asli (mis. Rp 6.000 = 5.000 + 1.000).
static func split_cash(units: int) -> Array[int]:
	var out: Array[int] = []
	var per := int(GameConfig.RUPIAH_PER_UNIT)
	for d in RUPIAH_NOTES:
		if d % per != 0:
			continue
		var u: int = d / per
		while units >= u:
			out.append(u)
			units -= u
	return out

## Jatuhkan uang sebagai lembaran pecahan; lebih dari satu lembar disebar sedikit.
func _drop_cash(pos: Vector2, units: int, spread := 0.0) -> void:
	var notes := split_cash(units)
	var n := notes.size()
	for i in n:
		var off := 0.0
		if n > 1:
			var sp := maxf(spread, 14.0 * (n - 1))
			off = lerpf(-sp, sp, float(i) / float(n - 1)) + randf_range(-4.0, 4.0)
		_drop("cash", pos + Vector2(off, 0.0), "", notes[i])

func _drop(type: String, pos: Vector2, weapon := "", value := 0) -> Node2D:
	var p: Node2D = PICKUP.new()
	host.add_child(p)
	var y := floor_y if pos.y < floor_y - 90.0 else pos.y
	p.global_position = Vector2(clampf(pos.x, 30.0, arena_width - 30.0), y)
	p.setup(type, weapon, value)
	return p

## Persediaan di jeda antar-wave.
func _supply() -> void:
	var types := ["heal", "frag", "flash"]
	for i in Balance.supply_ammo(wave):
		types.insert(1, "ammo")
	for i in types.size():
		var x := arena_width * (0.12 + 0.15 * i) + randf_range(-30.0, 30.0)
		_drop(types[i], Vector2(x, floor_y), _ammo_weapon())
