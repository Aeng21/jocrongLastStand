extends SceneTree
## Tes fitur plan.md (F1-F4, F11, F13, F14). Jalankan:
## Godot --headless --path . --script res://tests/features.gd
## Profiles otomatis memakai folder user://test_profiles/ saat dijalankan dari skrip tes.

var fails := 0
var PG
var PR
var ST
var arena
var player
var waves

func check(name: String, cond: bool) -> void:
	print(("PASS  " if cond else "FAIL  ") + name)
	if not cond:
		fails += 1

func wait(t: float) -> void:
	await create_timer(t).timeout

func _initialize() -> void:
	root.get_node("Settings").save_path = "user://test_settings.cfg"
	PG = root.get_node("Progress")
	PR = root.get_node("Profiles")
	ST = root.get_node("Stats")
	await process_frame
	test_profiles()
	await test_arena_stats()
	await test_perks()
	await test_boss_retry()
	await test_practice()
	await test_endless_state()
	await test_bazooka()
	await test_areas()
	await test_tutorial()
	DirAccess.remove_absolute("user://test_settings.cfg")
	print("SELESAI FEATURES, gagal = %d" % fails)
	quit(1 if fails > 0 else 0)

# ---------------------------------------------------------------- F1
func test_profiles() -> void:
	print("--- profil ---")
	check("mode tes: folder profil terpisah", PR.test_mode and PR.root_dir.begins_with("user://test_profiles"))
	check("profil tes otomatis ada & aktif", PR.has_active() and PR.active_name() == "Tes")
	check("checkpoint per profil", String(PG.save_path).begins_with("user://test_profiles/"))
	check("nama kosong ditolak", PR.name_error("   ") != "")
	check("nama terlalu panjang ditolak", PR.name_error("abcdefghijklm") != "")
	check("karakter aneh ditolak", PR.name_error("a/b") != "")
	check("nama sama (beda huruf besar) ditolak", PR.name_error("tes") != "")
	var tes_id: String = PR.active_id
	var id2: String = PR.create("Teman")
	check("buat profil kedua & otomatis aktif", id2 != "" and PR.active_id == id2)
	# progres profil 1 tidak terganggu profil 2
	PR.select(tes_id)
	PG.new_game("normal")
	PG.money = 777
	PG._write({"next_wave": 21, "money": 777, "difficulty": "normal"})
	PR.select(id2)
	check("profil 2 tidak melihat checkpoint profil 1", not PG.has_checkpoint())
	PR.select(tes_id)
	check("profil 1 tetap di wave 21", PG.checkpoint_wave() == 21)
	check("peek wave profil lain", PR.peek_campaign_wave(tes_id) == 21)
	check("ganti nama", PR.rename(id2, "Kawan") and PR.profiles[PR.find(id2)].name == "Kawan")
	check("hapus profil", PR.delete(id2) and PR.find(id2) < 0)
	check("profil aktif tetap profil 1", PR.active_id == tes_id)
	PG.delete_checkpoint()
	# maksimal 8 profil
	var made: Array = []
	for i in 10:
		var id: String = PR.create("P%d" % i)
		if id != "":
			made.append(id)
	check("maksimal 8 profil", PR.profiles.size() == PR.MAX_PROFILES)
	for id in made:
		PR.delete(id)
	PR.select(tes_id)
	# kostum terkunci tidak bisa dipakai
	var st = root.get_node("Settings")
	st.set_player_skin("emas")
	check("kostum terkunci (Ayam Emas) tidak bisa dipilih", st.player_skin != "emas")
	PR.data.bosses["duelist"] = {"wins": 1}
	st.set_player_skin("zoro")
	check("kalahkan Duelist membuka Joroh", st.player_skin == "zoro" and String(PR.data.skin) == "zoro")
	st.set_player_skin("chicken")
	PR.data.bosses.erase("duelist")

# ---------------------------------------------------------------- F2 + F6
func _load_arena() -> void:
	if arena and is_instance_valid(arena):
		arena.queue_free()
		await process_frame
	paused = false
	arena = load("res://scenes/arena/arena.tscn").instantiate()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	player = arena.get_node("Player")
	waves = arena.waves

func _spawn(id: String, x: float):
	var e = waves.SCRIPTS[id].new()
	arena.add_child(e)
	e.global_position = Vector2(x, 316)
	return e

func test_arena_stats() -> void:
	print("--- statistik & achievement ---")
	PG.new_game("normal")
	await _load_arena()
	var k0: float = ST.get_stat("kills")
	waves.wave = 0
	waves.start_next_wave()
	var e = _spawn("basic", 400)
	e.died.connect(waves._on_died)
	waves.alive += 1
	await physics_frame
	e.take_hit(9999.0, Vector2.RIGHT, 0.0, Vector2(400, 316 - 44 + 2))
	await physics_frame
	check("kill tercatat", ST.get_stat("kills") >= k0 + 1)
	check("headshot tercatat", ST.get_stat("headshots") >= 1)
	check("kill run tercatat", int(PG.run.kills) >= 1)
	# blok sempurna 10x dalam 1 wave -> achievement
	for i in 10:
		ST.on_block(true)
	check("achievement Tangan Dingin (10 blok sempurna/wave)", PR.has_achievement("cold_hands"))
	check("toast achievement muncul", ST._toast._queue.size() > 0 or ST._toast.current_text() != "")
	var prog: Array = ST.achievement_progress("living_wall")
	check("bar kemajuan achievement penghitung", float(prog[0]) > 0.0 and String(prog[1]).contains("/200"))
	# dev mode tidak mencatat
	PG.dev_mode = true
	var b0: float = ST.get_stat("blocks")
	ST.on_block(false)
	check("Mode Develop tidak mencatat statistik", ST.get_stat("blocks") == b0)
	PG.dev_mode = false
	ST.flush()
	var disk: Dictionary = PR._read_json(PR.dir_of(PR.active_id) + "profile.json")
	check("statistik tersimpan ke disk", float(disk.get("stats", {}).get("kills", 0)) >= 1.0)

# ---------------------------------------------------------------- F4
func test_perks() -> void:
	print("--- perk ---")
	PG.new_game("normal")
	var offer: Array = PG.roll_perk_offer(5)
	check("3 kartu ditawarkan", offer.size() == 3 and PG.perk_pending)
	var ok := true
	for id in offer:
		if int(GameConfig.PERKS[id].min_wave) > 5:
			ok = false
	check("hanya perk yang boleh muncul di wave 5", ok)
	check("perk di luar tawaran ditolak", not PG.choose_perk("not_a_perk"))
	check("pilih perk", PG.choose_perk(String(offer[0])) and PG.has_perk(String(offer[0])) and not PG.perk_pending)
	var offer2: Array = PG.roll_perk_offer(50)
	check("perk yang dimiliki tidak ditawarkan lagi", not offer2.has(offer[0]))
	# tawaran tersimpan di checkpoint -> keluar-masuk tidak mengacak ulang
	await _load_arena()
	PG.save_checkpoint(11, player)
	var saved: Array = PG.perk_offer.duplicate()
	PG.continue_game()
	check("tawaran perk tersimpan & dipulihkan", PG.perk_offer == saved and PG.perk_pending)
	PG.perk_offer = []
	PG.perk_pending = false
	# efek perk
	PG.perks = ["deep_pockets", "swift_dash", "discount", "eagle_eye"]
	check("Kantong Tebal: kapasitas heal 4", player.inventory.capacity("heal") == 4)
	var bal = root.get_node("Balance")
	var base_price := int(round(bal.price(100.0, bal.current_wave())))
	check("Langganan: harga heal -10%", PG.item_price("heal") < base_price)
	check("Mata Elang: crit sniper +0,4", is_equal_approx(float(PG.effective("sniper").crit_mult), 2.9))
	PG.perks = ["second_wind"]
	player.second_wind_used = false
	player.health.current = 10.0
	player.health._invuln_left = 0.0
	player.dashing = false
	player.shield_up = false
	player.receive_attack(50.0, null, false)
	check("Napas Kedua: serangan mematikan menyisakan 1% HP", not player.health.dead and player.health.current > 0.0)
	PG.perks = ["parry_reload"]
	var w = player.weapons
	w.mags["handgun"] = 3
	w.switch_to(w.ids.find("handgun"))
	player._raise_t = 0.0
	player._raise_perfect = true
	player.shield_up = true
	player._block(10.0, null)
	check("Tangkis Isi: blok sempurna +1 peluru", int(w.mags["handgun"]) == 4)
	player.shield_up = false
	PG.perks = []
	PG.delete_checkpoint()
	# layar perk hanya muncul bila boss benar-benar kalah
	PG.new_game("normal")
	await _load_arena()
	waves.wave = 4
	waves.start_next_wave()
	for en in get_nodes_in_group("enemies"):
		en.queue_free()
	waves.queue.clear()
	await physics_frame
	waves.alive = 0
	await physics_frame
	await physics_frame
	check("wave boss selesai tanpa boss kalah: tidak ada perk", not PG.perk_pending)
	PG.delete_checkpoint()

# ---------------------------------------------------------------- F13
func test_boss_retry() -> void:
	print("--- coba lagi boss ---")
	PG.new_game("normal")
	PG.delete_checkpoint()
	await _load_arena()
	PG.money = 1234
	player.inventory.items["heal"] = 2
	waves.wave = 4
	waves.start_next_wave()   # wave 5 = boss
	await physics_frame
	check("checkpoint boss tersimpan saat wave boss mulai", PG.has_boss_checkpoint() and PG.boss_checkpoint_wave() == 5)
	check("checkpoint utama maju ke wave boss (Lanjutkan tidak ulang dari awal)", PG.checkpoint_wave() == 5)
	PG.money = 5
	player.health.take_damage(1000.0)
	await wait(1.6)
	var go = get_first_node_in_group("_none")
	for n in arena.get_children():
		if n.name == "GameOver":
			go = n
	check("game over muncul", go != null)
	var rb = go.find_child("RetryBoss", true, false) if go else null
	check("tombol 'Coba lagi boss' ada saat mati di wave boss", rb != null)
	check("muat checkpoint boss", PG.load_boss_checkpoint() and PG.start_wave == 5 and PG.money == 1234 and PG.retry_boss)
	check("item dipulihkan dari snapshot boss", int(PG.snapshot.items.heal) == 2)
	check("hitungan lanjut bertambah", int(PG.run.continues) >= 1)
	paused = false
	await _load_arena()
	check("arena coba-lagi: merchant tutup", not arena.merchant.is_open)
	check("arena coba-lagi: siap di wave boss", waves.wave == 4 and waves.phase == "intermission")
	# mati di wave biasa: tidak ada tombol coba lagi boss
	waves.wave = 6
	waves.start_next_wave()
	player.health.take_damage(1000.0)
	await wait(1.6)
	go = null
	for n in arena.get_children():
		if n.name == "GameOver":
			go = n
	check("mati di wave biasa: tidak ada 'Coba lagi boss'", go != null and go.find_child("RetryBoss", true, false) == null)
	paused = false
	PG.delete_checkpoint()

# ---------------------------------------------------------------- F14
func test_practice() -> void:
	print("--- latihan boss ---")
	PG.new_game("normal")
	PG.money = 999
	PG._write({"next_wave": 16, "money": 999, "difficulty": "normal"})
	PG.start_practice("matron", "hard")
	check("practice: wave boss Matron = 10", PG.start_wave == 10 and PG.mode == "practice")
	check("practice: perlengkapan standar (upgrade ±0,69 x 10/50)", PG.level("handgun", "damage") == int(round(8 * 0.69 * 10.0 / 50.0)))
	await _load_arena()
	await wait(2.0)
	check("practice: wave boss mulai otomatis", waves.wave == 10 and waves.boss_alive)
	check("practice: merchant tutup", not arena.merchant.is_open)
	var full := true
	for id in player.weapons.ids:
		if int(player.weapons.reserves[id]) != int(PG.effective(id).max_reserve):
			full = false
	check("practice: amunisi penuh", full)
	var items_full := true
	for k in player.inventory.items:
		if int(player.inventory.items[k]) != int(player.inventory.capacity(k)):
			items_full = false
	check("practice: heal/frag/flash penuh", items_full)
	check("practice: bar Murka penuh", player.fury.meter >= float(root.get_node("GameConfig").FURY.max) - 0.01)
	PG.save_checkpoint(99, player)
	check("practice tidak menulis checkpoint kampanye", PG.checkpoint_wave() == 16)
	# menang -> hasil latihan + rekor waktu
	var boss = null
	for en in get_nodes_in_group("enemies"):
		if en.is_boss:
			boss = en
	for en in get_nodes_in_group("enemies"):
		if not en.is_boss:
			en.queue_free()
	boss.health.take_damage(boss.health.current + 10.0)
	await wait(2.8)
	var go = null
	for n in arena.get_children():
		if n.name == "GameOver":
			go = n
	check("practice menang: layar hasil", go != null and go.practice_win)
	check("practice menang: boss tercatat menang", PR.boss_defeated("matron"))
	paused = false
	PG.new_game("normal")
	PG.delete_checkpoint()

func test_endless_state() -> void:
	print("--- endless (simpanan) ---")
	PG.new_endless("hard")
	check("endless: uang awal", PG.money == int(GameConfig.ENDLESS.start_money) and PG.mode == "endless")
	await _load_arena()
	check("endless: merchant buka", arena.merchant.is_open)
	PG.endless_score = 4321
	PG.save_endless(7, player)
	check("endless: simpanan ada", PG.has_endless_save())
	PG.new_game("normal")
	check("endless: lanjutkan run", PG.continue_endless() and PG.start_wave == 7 and PG.endless_score == 4321 and PG.difficulty == "hard")
	var b1: String = waves._endless_boss()
	var seen := {b1: true}
	for i in 9:
		seen[waves._endless_boss()] = true
	check("endless: 10 boss acak tanpa berulang", seen.size() == 10)
	PG.delete_endless()
	check("endless: simpanan terhapus", not PG.has_endless_save())
	PG.new_game("normal")
	paused = false
	arena.queue_free()
	await process_frame

# ---------------------------------------------------------------- F5
func test_bazooka() -> void:
	print("--- bazoka ---")
	PG.new_game("normal")
	await _load_arena()
	waves.wave = 5
	check("bazoka belum dijual sebelum Matron kalah (wave 6)", not PG.bazooka_for_sale())
	waves.wave = 10
	check("bazoka dijual mulai jeda sebelum wave 11", PG.bazooka_for_sale())
	PG.money = 100000
	var price: int = PG.bazooka_price()
	check("harga bazoka ikut inflasi (wave 10 > harga dasar)", price > int(GameConfig.BAZOOKA.price))
	check("beli bazoka", PG.buy_bazooka() and PG.bazooka == 1 and PG.money == 100000 - price)
	check("maks bawa 1 / 1x per jeda", not PG.buy_bazooka())
	check("achievement Jangan Menatapnya", PR.has_achievement("dont_stare"))
	# kena langsung: boss mati seketika menembus gerbang fase
	var R = load("res://scripts/projectiles/rocket.gd")
	var b = _spawn("warden", 700)
	b.max_phase = 3
	b.died.connect(waves._on_died)
	waves.alive += 1
	await physics_frame
	R.direct_hit(b)
	await physics_frame
	check("bazoka: Warden mati seketika", b.dead and b.get_meta("bazooka_kill", false))
	# Architect: 1 fase hancur, bukan mati
	var a = _spawn("architect", 900)
	a.max_phase = 5
	await physics_frame
	R.direct_hit(a)
	await physics_frame
	check("bazoka: Architect tidak mati, fase naik", not a.dead and a.phase == 2)
	a.queue_free()
	# ledakan: kroco di sekitar mati walau berzirah
	var k = _spawn("armored", 400)
	var k2 = _spawn("shield", 430)
	await physics_frame
	var rk = R.new()
	arena.add_child(rk)
	rk.global_position = Vector2(415, 300)
	rk.explode(Vector2(415, 300), null)
	await physics_frame
	check("bazoka: ledakan membunuh kroco berzirah/perisai", k.dead and k2.dead)
	# alur pemain: angkat, tunggu, tembak
	for en in get_nodes_in_group("enemies"):
		en.queue_free()
	await physics_frame
	PG.bazooka = 1
	player.health.dead = false
	player.health.current = 100.0
	player.bazooka.aiming = true
	player.bazooka.aim_t = 0.0
	check("bazoka: belum siap sebelum 0,6 dtk", not player.bazooka.ready_to_fire())
	check("bazoka: menahan tembakan senjata saat membidik", player.attack_blocked())
	player.bazooka.aim_t = 0.7
	var n0: int = arena.get_children().filter(func(n): return n.get_script() == R).size()
	player.bazooka.fire()
	var n1: int = arena.get_children().filter(func(n): return n.get_script() == R).size()
	check("bazoka: roket diluncurkan, stok habis & tabung tetap dipegang dalam kondisi kosong",
		n1 == n0 + 1 and PG.bazooka == 0 and player.bazooka.aiming and not player.bazooka.is_loaded())
	player.bazooka.fire()
	var n2: int = arena.get_children().filter(func(n): return n.get_script() == R).size()
	check("bazoka kosong: klik tembak lagi tidak meluncurkan roket", n2 == n1 and player.bazooka.aiming)
	player.bazooka.cancel()
	check("bazoka kosong: lepas lagi dengan G", not player.bazooka.aiming)
	# Ganti senjata (1-4 / scroll / drag wheel) otomatis melepas bazoka (terisi maupun kosong) tanpa harus menekan G
	PG.bazooka = 1
	player.weapons.switch_to(0)
	player.bazooka.aiming = true
	player.weapons.switch_to(1)
	check("bazoka: ganti senjata lain langsung lepas bazoka", not player.bazooka.aiming and player.weapons.index == 1)
	player.bazooka.aiming = true
	player.weapons.switch_to(1)
	check("bazoka: pilih senjata aktif lagi tetap lepas bazoka", not player.bazooka.aiming and player.weapons.index == 1)
	player.bazooka.aiming = true
	player.apply_weapon_wheel_drag(Vector2(0.0, -30.0))
	var set_node := root.get_node("/root/Settings")
	check("bazoka: drag roda senjata langsung lepas bazoka", not player.bazooka.aiming and player.weapons.current_id() == String(set_node.slots[0]))
	PG.new_game("normal", ["bazooka_unlimited"])
	check("mutator: bazoka tak terbatas", PG.has_bazooka())
	player.bazooka.aiming = true
	player.bazooka.aim_t = 0.8
	player.bazooka.cooldown = 0.0
	var m0: int = arena.get_children().filter(func(n): return n.get_script() == R).size()
	player.bazooka.fire()
	var m1: int = arena.get_children().filter(func(n): return n.get_script() == R).size()
	check("mutator bazoka: setelah tembak tetap terpegang & kosong selama cooldown",
		m1 == m0 + 1 and player.bazooka.aiming and player.bazooka.cooldown > 0.0 and not player.bazooka.is_loaded())
	player.bazooka.tick(float(PG.mutator_cfg().bazooka_cooldown) + 0.1)
	check("mutator bazoka: selesai cooldown langsung terisi & siap tembak lagi tanpa tekan G",
		player.bazooka.aiming and player.bazooka.is_loaded() and player.bazooka.ready_to_fire())
	player.bazooka.cancel()
	PG.new_game("normal")
	paused = false

# ---------------------------------------------------------------- F10
func test_areas() -> void:
	print("--- area per boss, platform dinamis, cuaca acak & jalan kanan ---")
	var AP = load("res://scripts/arena/area_profile.gd")
	PG.new_game("normal")
	check("map per boss (tiap 5 wave) + pedesaan eksklusif wave 51",
		AP.area(1).id == "kota" and AP.area(6).id == "atap" and AP.area(11).id == "sarang"
		and AP.area(16).id == "reruntuhan" and AP.area(21).id == "pabrik" and AP.area(26).id == "katedral"
		and AP.area(31).id == "benteng" and AP.area(36).id == "menara" and AP.area(41).id == "lab"
		and AP.area(46).id == "markas" and AP.area(51).id == "pedesaan" and AP.area(52).id == "kota")
	PG.mode = "tutorial"
	check("tutorial memakai aset Pasar Malam", AP.area(1).id == "pasar")
	PG.mode = "practice"
	PG.practice_boss = "mulyono"
	check("latihan Mbah Mulyono langsung di map Pedesaan", AP.area(51).id == "pedesaan")
	PG.new_game("normal")
	var ok := true
	for k in GameConfig.TIME_OF_DAY:
		var tc := Color(GameConfig.TIME_OF_DAY[k].ambient)
		for wk in GameConfig.WEATHERS:
			var wc := Color(GameConfig.WEATHERS[wk].ambient_mul)
			var c: Color = AP.safe_ambient(tc * wc)
			if c.r < 0.6 or c.g < 0.6 or c.b < 0.6:
				ok = false
	check("ambient tidak pernah di bawah 0,60 di seluruh kombinasi waktu x cuaca", ok)
	# Waktu wajib berurutan realistis: pagi -> siang -> sore -> malam -> pagi
	check("waktu berurutan realistis (pagi -> siang -> sore -> malam -> pagi)",
		AP.time_id(1) == "pagi" and AP.time_id(2) == "siang" and AP.time_id(3) == "sore"
		and AP.time_id(4) == "malam" and AP.time_id(5) == "pagi" and AP.time_id(6) == "siang")
	# Cuaca acak selalu valid dan punya durasi realistis (hujan ~3 menit)
	var w_ok := true
	for _i in 10:
		var wid: String = AP.roll_weather_id("cerah")
		if not GameConfig.WEATHERS.has(wid) or wid == "cerah":
			w_ok = false
	var h_dur: float = AP.roll_weather_duration("hujan")
	check("cuaca acak valid & durasi hujan terstruktur (~3 menit)", w_ok and h_dur >= 155.0 and h_dur <= 205.0)
	# Platform dinamis aman: tidak pernah menimpa Merchant sisi kanan (x=752..896, y>=232) & tinggi <= 195
	var p_ok := true
	var merch_zone := Rect2(752, 232, 144, 88)
	for ar in GameConfig.AREAS:
		var pls: Array = AP.platforms_for(String(ar.id))
		if pls.size() < 6:
			p_ok = false
		for r in pls:
			if r.intersects(merch_zone) or r.position.y < 190.0 or r.position.y > 285.0:
				p_ok = false
	check("semua denah platform aman untuk lompatan & bebas bentrok Merchant sisi kanan", p_ok)
	check("rintangan map mati di wave 1-10 (kota/atap) & aktif mulai wave 11 (sarang..pedesaan)",
		not GameConfig.AREA_HAZARDS.has("kota") and not GameConfig.AREA_HAZARDS.has("atap")
		and GameConfig.AREA_HAZARDS.has("sarang") and GameConfig.AREA_HAZARDS.has("pedesaan"))
	var set_n := root.get_node("/root/Settings")
	var prev_all: bool = set_n.area_hazards_enabled
	set_n.set_area_hazards_enabled(false)
	check("saklar dev global mematikan semua rintangan mini lintas akun", not set_n.is_area_hazard_enabled("sarang") and not set_n.is_area_hazard_enabled("pedesaan"))
	set_n.set_area_hazards_enabled(true)
	check("saklar dev global menyalakan kembali semua rintangan mini lintas akun", set_n.is_area_hazard_enabled("sarang") and set_n.is_area_hazard_enabled("reruntuhan"))
	set_n.set_area_hazards_enabled(prev_all)
	PG.start_wave = 11
	await _load_arena()
	check("arena mulai di Sarang Gorong-Gorong saat lanjut wave 11", arena.area_id == "sarang" and arena.area_props.area_id == "sarang")
	# Uji jalan ke sisi kanan layar memicu transisi, waktu maju berurutan (sore -> malam),
	# sementara cuaca (hujan 150 dtk) TETAP bertahan lintas wave selama timer belum habis!
	arena.current_weather_id = "hujan"
	arena.weather_left = 150.0
	waves.phase = "intermission"
	waves.wave = 15
	waves._intermission_t = 2.0
	player.global_position = Vector2(float(arena.WIDTH) - 10.0, float(arena.FLOOR_Y))
	await wait(0.3)
	check("jalan ke kanan memindah map (sarang -> reruntuhan), waktu maju (malam), hujan tetap lanjut",
		arena.area_id == "reruntuhan" and waves.wave == 16 and waves.phase == "fighting"
		and arena.current_time_id == "malam" and arena.current_weather_id == "hujan"
		and player.global_position.x < 260.0)
	# Saat timer hujan habis di tengah wave, cuaca otomatis berganti acak dengan durasi baru
	arena.weather_left = 0.05
	await wait(0.25)
	check("timer cuaca habis di tengah wave -> cuaca berganti acak dengan durasi baru",
		arena.current_weather_id != "hujan" and arena.weather_left >= 60.0)
	PG.start_wave = 1
	PG.new_game("normal")
	paused = false

# ---------------------------------------------------------------- F8
func test_tutorial() -> void:
	print("--- tutorial ---")
	PG.new_game("normal")
	PG.start_tutorial(false)
	await _load_arena()
	await physics_frame
	var tut = arena.get_node_or_null("Tutorial")
	check("tutorial aktif di arena", tut != null and tut.step == 0)
	check("tutorial: 21 langkah kecil", tut.steps().size() == 21)
	check("tutorial: wave tidak bisa dimulai", not waves.auto_start_enabled)
	# pemain tidak bisa mati
	player.health.current = 5.0
	player.health._invuln_left = 0.0
	player.receive_attack(500.0, null, false)
	check("tutorial: pemain tidak bisa mati", not player.health.dead and player.health.current >= 1.0)
	# tebas balik (tahan klik kanan, lalu klik kiri) dihitung tutorial; langkah Perisai memintanya
	var got_ev: Array = []
	root.get_node("Stats").tutorial_event.connect(func(k): got_ev.append(k))
	player._melee_cd = 0.0
	player.dashing = false
	player.shield_up = true
	player._shield_counter(true)
	check("tebas balik klik kanan+kiri memicu kejadian tutorial", "counter_slash" in got_ev)
	# dash menembus 1 peluru = 1 hitungan "menghindar" (bukan satu per frame)
	var bullet := Node.new()
	player.shield_up = false
	player.dashing = true
	player._dodged_srcs.clear()
	got_ev.clear()
	for i in 6:
		player.receive_attack(10.0, bullet, false)
	check("dash menembus 1 peluru dihitung sekali (%d)" % got_ev.count("dodge"), got_ev.count("dodge") == 1)
	player._dodged_srcs.clear()
	var bullet2 := Node.new()
	player.receive_attack(10.0, bullet, false)
	player.receive_attack(10.0, bullet2, false)
	check("dua peluru beda dalam satu dash dihitung dua kali", got_ev.count("dodge") == 3)
	player.dashing = false
	bullet.free()
	bullet2.free()
	var counter_goals := {}
	for st_def in tut.steps():
		if st_def.title == "Tebas balik":
			counter_goals = st_def.goals
	check("langkah Tebas balik wajib mengenai musuh", counter_goals.has("counter_hits"))
	var no_mission: Array = []
	for st_def in tut.steps():
		if String(st_def.get("mission", "")) == "":
			no_mission.append(st_def.title)
	check("semua langkah tutorial punya misi %s" % str(no_mission), no_mission.is_empty())
	player.shield_up = false
	# kejadian misi wajib dari pemain
	got_ev.clear()
	player._start_drop()
	check("turun menembus platform dihitung tutorial", "drop" in got_ev)
	var cur_w: String = player.weapons.current_id()
	var other_w := ""
	for wid in player.weapons.ids:
		if String(wid) != cur_w:
			other_w = String(wid)
	player._wheel_start_id = other_w   # roda dibuka saat memegang senjata lain, ditutup dengan senjata sekarang
	player._wheel_fresh = false
	player.weapon_wheel_dir = 1
	player._close_weapon_wheel(true)
	check("menutup roda dengan senjata baru = 1 pilihan lewat roda", got_ev.count("wheel_pick") == 1)
	player.weapon_wheel_dir = -1
	for i in tut.steps().size():
		if tut.steps()[i].title == "Tebas balik":
			tut.start_step(i)
	await physics_frame
	got_ev.clear()
	player._melee_cd = 0.0
	player.dashing = false
	player.shield_up = true
	player._shield_counter(true)
	check("tebas balik yang KENA boneka dihitung (counter_hits)", "counter_hits" in got_ev)
	player.shield_up = false
	# kartu: kecil, di pojok kanan, misi hijau + hitungan
	tut.start_step(2)
	tut._process(0.016)
	check("kartu menempel di pojok kanan (bawah kotak uang)", tut._box.position.x + tut._box.size.x <= 640.0 and tut._box.position.x > 320.0)
	check("kartu kecil (tinggi %.0f < 120)" % tut._box.size.y, tut._box.size.y < 120.0)
	check("misi tampil dengan hitungan (0/2)", tut._mission.text.begins_with("MISI:") and tut._mission.text.ends_with("(0/2)"))
	tut._on_event("crouch")
	check("hitungan misi bertambah (1/2)", tut._mission.text.ends_with("(1/2)"))
	check("tidak ada lagi fitur klik kartu", not tut.has_method("_input"))
	# satu gerakan = satu hitungan: 3 blok di saat yang sama (satu serangan kena beberapa frame) = 1
	for i in tut.steps().size():
		if tut.steps()[i].title == "Perisai":
			tut.start_step(i)
	for n in 3:
		tut._on_event("blocks")
	check("satu serangan yang kena perisai beberapa kali = 1 hitungan", int(tut.counts.get("blocks", 0)) == 1)
	# misi berurutan: reload sebelum ambil amunisi tidak dihitung
	for i in tut.steps().size():
		if tut.steps()[i].title == "Amunisi & reload":
			tut.start_step(i)
	check("langkah amunisi: handgun dipegang, cadangan kosong (reload baru bisa setelah ambil amunisi)",
		player.weapons.current_id() == "handgun" and int(player.weapons.reserves["handgun"]) == 0)
	tut._on_event("reload")
	check("reload SEBELUM ambil amunisi tidak dihitung", int(tut.counts.get("reload", 0)) == 0)
	tut._on_event("pickup_ammo")
	tut._last_event_t.clear()
	tut._on_event("reload")
	check("ambil amunisi lalu reload = misi selesai", tut.step == -1)
	# jongkok & turun: double-tap S di TANAH tidak menyelesaikan misi
	for i in tut.steps().size():
		if tut.steps()[i].title == "Jongkok & turun":
			tut.start_step(i)
	tut._on_event("crouch")
	tut._on_event("drop")
	for f in 10:
		await physics_frame
	check("turun di tanah (bukan platform) tidak dihitung", int(tut.counts.get("drop_land", 0)) == 0)
	tut._drop_from_y = float(arena.FLOOR_Y) - 45.0   # seolah mulai turun dari platform
	for f in 60:
		await physics_frame
		if tut.step != 2:
			break
	check("turun dari platform sampai mendarat lebih rendah = misi selesai", tut.step == -1 or tut.steps()[tut.step].title != "Jongkok & turun")
	await wait(1.1)   # biarkan jeda pindah langkah lewat dulu
	# dash: Warden hanya memukul tanah (gelombang tanah)
	var dash_i := -1
	for i in tut.steps().size():
		if tut.steps()[i].title == "Dash":
			dash_i = i
			tut.start_step(i)
	var slammer = null
	for n in tut._spawned:
		if is_instance_valid(n) and n.get("boss_name") != null:
			slammer = n
	check("langkah Dash memunculkan boss Warden", slammer != null)
	var waves_seen := 0
	var swipes := 0
	for f in 600:
		await physics_frame
		player.health.current = player.health.max_health
		if slammer.get("attack_kind") == "swipe":
			swipes += 1
		for c in arena.get_children():
			if c.get("kind") == "wave" and not c.has_meta("seen"):
				c.set_meta("seen", true)
				waves_seen += 1
	check("Warden memukul tanah berkali-kali (%d gelombang)" % waves_seen, waves_seen >= 2)
	check("Warden di langkah Dash tidak pernah swipe", swipes == 0)
	tut.start_step(dash_i)
	# merchant: upgrade senjata juga dihitung "beli"
	for i in tut.steps().size():
		if tut.steps()[i].title == "Merchant":
			tut.start_step(i)
	tut._on_event("pickup_cash")
	tut._on_event("shop_opens")
	PG.money = 10000
	PG.buy_upgrade(String(player.weapons.current_id()), "damage")
	check("beli upgrade di toko menyelesaikan misi Merchant", tut.step == -1 or tut.steps()[tut.step].title != "Merchant")
	# akhir tutorial: tidak keluar otomatis, menunggu tombol
	await wait(1.1)   # jeda pindah langkah dari tes sebelumnya lewat dulu
	tut._complete()
	await wait(3.5)
	check("tutorial selesai tidak keluar otomatis", is_instance_valid(tut) and tut._wait_exit and tut._mission.visible)
	check("pesan keluar menyebut tombolnya", tut._mission.text.begins_with("Tekan "))
	tut._wait_exit = false
	tut.done = false
	tut._keys_row.visible = true
	# perlengkapan habis tidak boleh bikin tutorial macet
	for i in tut.steps().size():
		if tut.steps()[i].title == "Granat":
			tut.start_step(i)
	player.inventory.items["frag"] = 0
	player.inventory.items["flash"] = 0
	player.weapons.reserves["handgun"] = 0
	await physics_frame
	await physics_frame
	check("granat/flash habis di langkah Granat: diisi lagi",
		player.inventory.count("frag") >= 1 and player.inventory.count("flash") >= 1)
	check("cadangan amunisi habis di luar langkah Amunisi: diisi lagi", int(player.weapons.reserves["handgun"]) > 0)
	tut._on_event("frags")
	player.inventory.items["frag"] = 0
	await physics_frame
	await physics_frame
	check("frag yang misinya sudah selesai tidak diisi lagi", player.inventory.count("frag") == 0)
	for i in tut.steps().size():
		if tut.steps()[i].title == "Amunisi & reload":
			tut.start_step(i)
	await physics_frame
	await physics_frame
	check("langkah Amunisi: cadangan tetap kosong (tidak diisi otomatis)", int(player.weapons.reserves["handgun"]) == 0)
	# pisau cepat: kill lewat tebas balik tidak menyelesaikan misi tombol pisau
	for i in tut.steps().size():
		if tut.steps()[i].title == "Pisau cepat":
			tut.start_step(i)
	player.last_melee_from_key = false
	var fake = Node2D.new()
	fake.set_meta("knife_hit", true)
	tut._on_tut_enemy_died(fake)
	check("kill pisau lewat tebas balik tidak dihitung di misi tombol pisau", int(tut.counts.get("knife_c_kills", 0)) == 0)
	player.last_melee_from_key = true
	tut._last_event_t.clear()
	tut._on_tut_enemy_died(fake)
	check("kill pisau lewat tombol pisau = misi selesai", tut.step == -1)
	fake.free()
	player.weapon_wheel_open = true
	player.weapon_wheel_origin = tut._box.position + tut._box.size * 0.5
	for i in 10:
		tut._process(0.05)
	check("roda menimpa kartu: kartu TIDAK memudar", is_equal_approx(tut._root.modulate.a, 1.0))
	check("roda senjata (HUD) digambar di atas kartu tutorial", arena.hud.layer > tut._layer.layer)
	player.weapon_wheel_open = false
	# selesaikan semua langkah lewat kejadian
	var ST2 = root.get_node("Stats")
	for i in tut.steps().size():
		var s: Dictionary = tut.steps()[i]
		tut.start_step(i)
		for g in s.goals:
			for n in int(s.goals[g]):
				tut._last_event_t.clear()   # tiap hitungan = gerakan terpisah
				tut._on_event(g)
		check("tutorial langkah %d selesai lewat syaratnya (%s)" % [i + 1, s.title], tut.step == -1)
	var t2 = arena.get_node("Tutorial")
	t2.done = true
	PG.mode = "tutorial"
	t2._clear_spawned()
	check("tutorial: statistik tidak dicatat saat tutorial", not ST2.enabled())
	PG.mode = "campaign"
	PR.data["tutorial_done"] = true
	ST2.unlock("tutorial")
	check("achievement Langkah Pertama", PR.has_achievement("tutorial"))
	PG.new_game("normal")
	paused = false
	arena.queue_free()
	arena = null
	await process_frame
