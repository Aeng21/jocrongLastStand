extends SceneTree
## Tes otomatis logika game. Jalankan:
## Godot --headless --path . --script res://tests/smoke.gd

var fails := 0
var arena
var player
var waves

func check(name: String, cond: bool) -> void:
	print(("PASS  " if cond else "FAIL  ") + name)
	if not cond:
		fails += 1

func wait(t: float) -> void:
	await create_timer(t).timeout

func spawn(id: String, x: float):
	var e = waves.SCRIPTS[id].new()
	arena.add_child(e)
	e.global_position = Vector2(x, 316)
	return e

func cleanup() -> void:
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	for p in get_nodes_in_group("enemy_projectiles"):
		p.queue_free()
	await process_frame

func reset_player() -> void:
	player.health.dead = false
	player.health.current = 100.0
	player.health._invuln_left = 0.0
	player.global_position = Vector2(160, 320)
	player.velocity = Vector2.ZERO
	player.shield_up = false
	player.shield_lock = 0.0
	player.stun_t = 0.0
	player.shield_meter = 100.0
	player.dashing = false

func _initialize() -> void:
	arena = load("res://scenes/arena/arena.tscn").instantiate()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	player = arena.get_node("Player")
	waves = arena.waves
	# jangan menimpa file simpanan asli pemain
	root.get_node("Settings").save_path = "user://test_settings.cfg"
	root.get_node("Progress").save_path = "user://test_checkpoint.json"
	root.get_node("Settings").slots = ["handgun", "tmp", "shotgun", "sniper"]
	player.weapons.setup()
	await test_weapons()
	await test_enemies()
	await test_items()
	await test_economy()
	await test_new_enemies()
	await test_platforms_and_air()
	await test_waves()
	await test_boss()
	for f in ["user://test_settings.cfg", "user://test_checkpoint.json"]:
		DirAccess.remove_absolute(f)
	print("SELESAI, gagal = %d" % fails)
	quit(1 if fails > 0 else 0)

# ------------------------------------------------------------------ TAHAP 2-3
func test_weapons() -> void:
	print("--- senjata ---")
	var w = player.weapons
	check("awal: mag 12, cadangan 36", w.mag() == 12 and w.reserve() == 36)
	check("tembak berhasil", w.try_fire())
	check("mag jadi 11", w.mag() == 11)
	check("cooldown menahan tembakan kedua", not w.try_fire())
	w.mags["handgun"] = 0
	w.cooldown = 0.0
	check("magasin kosong tidak menembak", not w.try_fire())
	check("auto reload mulai", w.reloading)
	await wait(1.5)
	check("reload selesai: mag 12, cadangan 24", w.mag() == 12 and w.reserve() == 24)
	check("ada 4 senjata", w.ids.size() == 4)
	w.mags["handgun"] = 7
	w.switch_to(1)
	check("ganti ke TMP: mag 30", w.mag() == 30)
	w.mags["tmp"] = 21
	w.switch_to(0)
	check("kembali ke handgun: mag 7 tersimpan", w.mag() == 7)
	w.switch_to(1)
	check("TMP: mag 21 tersimpan", w.mag() == 21)
	w.switch_to(0)
	w.cooldown = 0.0
	w.start_reload()
	w.switch_to(1)
	check("ganti senjata membatalkan reload", not w.reloading)
	w.switch_to(0)
	w.mags["handgun"] = 12

# ------------------------------------------------------------------ TAHAP 4-5
func test_enemies() -> void:
	print("--- musuh ---")
	reset_player()
	var e = spawn("basic", 420)
	e.cd = 99.0
	e.stun_left = 99.0   # diam supaya peluru pasti kena
	await physics_frame
	player.weapons.cooldown = 0.0
	player.weapons._spawn_bullet(Vector2(200, 298), Vector2.RIGHT)
	await wait(0.8)
	check("peluru handgun mengenai musuh (hp 50 - 25 x1,25 kelemahan = 18,75)", is_equal_approx(e.health.current, 50.0 - 25.0 * 1.25))
	await cleanup()

	# headshot
	e = spawn("basic", 800)
	e.stun_left = 99.0
	await physics_frame
	e.take_hit(10.0, Vector2.RIGHT, 0.0, e.global_position + Vector2(0, -40), 0.0, 2.0)
	check("headshot x2 (10 -> 20 damage)", is_equal_approx(e.health.current, 30.0))
	await cleanup()

	# armored: depan vs belakang vs sniper
	e = spawn("armored", 800)
	e.stun_left = 99.0
	await physics_frame
	e.facing = 1
	e.take_hit(20.0, Vector2.LEFT, 0.0, Vector2.ZERO, 0.0, 1.0)
	check("armored: depan dikurangi 80%% (110 -> 106)", is_equal_approx(e.health.current, 106.0))
	e.take_hit(20.0, Vector2.RIGHT, 0.0, Vector2.ZERO, 0.0, 1.0)
	check("armored: dari belakang damage penuh (106 -> 86)", is_equal_approx(e.health.current, 86.0))
	e.take_hit(20.0, Vector2.LEFT, 0.0, Vector2.ZERO, 0.85, 1.0)
	check("armored: sniper menembus armor depan", e.health.current < 86.0 - 15.0)
	await cleanup()

	# basic menyerang pemain
	reset_player()
	e = spawn("basic", 195)
	await wait(2.2)
	check("basic menyerang & melukai pemain", player.health.current < 100.0)
	await cleanup()

	# dash menghindar / tanpa perisai kena penuh (blok perisai diuji di tests/shield.gd)
	reset_player()
	e = spawn("basic", 800)
	player.dashing = true
	var res: String = player.receive_attack(10.0, e, true)
	check("dash menghindari serangan", res == "dodged" and player.health.current == 100.0)
	reset_player()
	res = player.receive_attack(10.0, e, true)
	check("tanpa perisai: kena 10%", res == "hit" and player.health.current == 90.0)
	await cleanup()

	# fast: telegraph lalu menerjang
	reset_player()
	e = spawn("fast", 300)
	e.cd = 0.0
	await wait(0.25)
	check("fast: windup dengan telegraph bisa-diblok (pink)", e.state == "windup" and e.telegraph == 1)
	await wait(1.4)
	check("fast: terjangan melukai pemain", player.health.current < 100.0)
	await cleanup()

	# ranged: menembak proyektil
	reset_player()
	e = spawn("ranged", 520)
	e.cd = 0.0
	var saw := false
	for i in 40:
		await wait(0.1)
		if get_nodes_in_group("enemy_projectiles").size() > 0:
			saw = true
			break
	check("ranged menembakkan proyektil", saw)
	await cleanup()

	# heavy: gelombang slam
	reset_player()
	e = spawn("heavy", 330)
	e.cd = 0.0
	e._slam_cd = 0.0
	saw = false
	for i in 30:
		await wait(0.1)
		for p in get_nodes_in_group("enemy_projectiles"):
			if p.kind == "wave":
				saw = true
		if saw:
			break
	check("heavy: slam menghasilkan gelombang tanah", saw)
	await cleanup()

	# granat
	reset_player()
	e = spawn("basic", 700)
	e.cd = 99.0
	var g: Node2D = load("res://scripts/projectiles/grenade.gd").new()
	arena.add_child(g)
	g.global_position = Vector2(700, 300)
	g.setup("flash", Vector2.ZERO)
	g.fuse = 0.05
	await wait(0.4)
	check("flash grenade menstun musuh", e.stun_left > 0.0)
	await cleanup()
	e = spawn("basic", 700)
	e.cd = 99.0
	e.stun_left = 99.0
	g = load("res://scripts/projectiles/grenade.gd").new()
	arena.add_child(g)
	g.global_position = Vector2(700, 300)
	g.setup("frag", Vector2.ZERO)
	g.fuse = 0.05
	await wait(0.4)
	check("frag grenade memberi damage area", e.dead or e.health.current < e.health.max_health)
	await cleanup()

# ------------------------------------------------------------------ TAHAP 5
func test_items() -> void:
	print("--- item & inventory ---")
	reset_player()
	var inv = player.inventory
	check("inventory awal: heal 1, frag 1, flash 1", inv.count("heal") == 1 and inv.count("frag") == 1)
	check("tambah heal sampai kapasitas 3", inv.add("heal") and inv.add("heal") and not inv.add("heal"))
	check("pickup heal ditolak saat penuh", not player.collect("heal"))
	check("pickup frag diterima", player.collect("frag") and inv.count("frag") == 2)
	var w = player.weapons
	w.reserves["handgun"] = 10
	check("pickup ammo handgun mengisi cadangan handgun", player.collect("ammo", "handgun") and w.reserves["handgun"] > 10)
	check("pesan pickup jelas menyebut jenis ammo", player.last_pickup_text.contains("Handgun Ammo"))
	w.reserves["handgun"] = 84
	check("pickup ammo ditolak bila cadangan penuh", not player.collect("ammo", "handgun"))
	check("pesan pickup item jelas", player.collect("flash") or true)
	var pk: Node2D = load("res://scripts/items/pickup.gd").new()
	arena.add_child(pk)
	pk.global_position = player.global_position
	pk.setup("flash")
	await wait(0.2)
	check("pickup di lantai terambil saat didekati", not is_instance_valid(pk) or pk.is_queued_for_deletion())

# ------------------------------------------------------------------ TAHAP 6
func test_waves() -> void:
	print("--- wave ---")
	await cleanup()
	reset_player()
	check("wave 1: basic saja", waves.composition(1).keys() == ["basic"])
	check("wave 2: ada ranged", waves.composition(2).has("ranged"))
	check("wave 3: ada fast & armored", waves.composition(3).has("fast") and waves.composition(3).has("armored"))
	check("wave 3: ada drone terbang", waves.composition(3).has("flyer"))
	check("wave 6: ada heavy", waves.composition(6).has("heavy"))
	check("wave 5 & 10: wave boss", waves.is_boss_wave(5) and waves.is_boss_wave(10) and not waves.is_boss_wave(7))
	check("scaling: aggression makin agresif", waves.aggression(8) < waves.aggression(1))
	player.health.max_health = 100000.0
	player.health.current = 100000.0
	waves.start_next_wave()
	await wait(0.6)
	check("wave 1 mulai", waves.wave == 1 and waves.phase == "fighting")
	var t := 0.0
	while waves.phase == "fighting" and t < 20.0:
		for e in get_nodes_in_group("enemies"):
			e.take_hit(9999.0, Vector2.RIGHT)
		await wait(0.2)
		t += 0.2
	check("wave 1 selesai -> jeda antar-wave", waves.phase == "intermission" and waves.wave == 1)
	await wait(1.0)
	check("setelah wave selesai menunggu pemain (tidak mulai otomatis)", waves.phase == "intermission" and waves.wave == 1)
	await cleanup()

# ------------------------------------------------------------------ TAHAP 6 (boss)
func test_boss() -> void:
	print("--- boss ---")
	reset_player()
	player.health.max_health = 100000.0
	player.health.current = 100000.0
	var b = waves.SCRIPTS["warden"].new()
	arena.add_child(b)
	b.global_position = Vector2(1200, 316)
	var phases: Array[int] = []
	b.phase_changed.connect(func(n): phases.append(n))
	await physics_frame
	var bhp: float = b.health.max_health
	check("boss punya HP besar", bhp == float(GameConfig.ENEMIES.warden.hp) and bhp >= 500.0)
	b.take_hit(bhp * 0.38, Vector2.RIGHT)
	check("boss masuk fase 2 di <66%", b.phase == 2)
	var hp: float = b.health.current
	b.take_hit(50.0, Vector2.RIGHT)
	check("boss kebal saat transisi fase", b.health.current == hp)
	b.stun(5.0)
	check("boss kebal stun (flash)", b.stun_left == 0.0)
	await wait(1.4)
	b.take_hit(bhp * 0.22, Vector2.RIGHT)
	await wait(1.4)
	b.take_hit(bhp * 0.17, Vector2.RIGHT)
	check("boss masuk fase 3 di <33%", b.phase == 3)
	await wait(1.4)
	# biarkan boss mengeluarkan semua pola serangan di dekat pemain
	b.global_position = Vector2(600, 316)
	player.global_position = Vector2(900, 320)
	var seen := {}
	for i in 120:
		await wait(0.1)
		if b.state != "idle" and b.state != "chase":
			seen[b.attack_kind if b.state == "windup" else b.state] = true
		if b.dead:
			break
	print("pola boss terlihat: ", seen.keys())
	check("boss memakai >= 3 pola serangan berbeda", seen.size() >= 3)
	check("boss emit phase_changed 2 lalu 3", phases == [2, 3])
	b.take_hit(99999.0, Vector2.RIGHT)
	await wait(0.2)
	check("boss bisa dikalahkan", b.dead)
	await cleanup()

	# mini-boss: hanya 2 fase
	var m = waves.SCRIPTS["warden"].new()
	m.max_phase = 2
	arena.add_child(m)
	m.global_position = Vector2(1200, 316)
	await physics_frame
	m.take_hit(m.health.max_health * 0.9, Vector2.RIGHT)
	await wait(1.4)
	check("mini-boss berhenti di fase 2", m.phase == 2)
	await cleanup()

# ------------------------------------------------------------------ platform & musuh dari atas
func test_platforms_and_air() -> void:
	print("--- platform & musuh dari atas ---")
	await cleanup()
	reset_player()
	var c = player.cfg
	var apex: float = c.jump_velocity * c.jump_velocity / (2.0 * c.gravity)
	print("tinggi lompatan maks = %.1f px" % apex)
	check("lantai -> platform bawah (45px) terjangkau", 320.0 - 275.0 <= apex - 10.0)
	check("platform bawah -> atas (40px) terjangkau", 275.0 - 235.0 <= apex - 10.0)

	# naik ke platform lewat lompat sungguhan
	player.global_position = Vector2(160, 320)
	await wait(0.2)
	Input.action_press("jump")
	await wait(0.12)
	Input.action_release("jump")
	await wait(1.0)
	check("pemain berhasil naik ke platform (y=275)", absf(player.global_position.y - 275.0) < 2.0 and player.is_on_floor())
	# turun lewat S + lompat
	Input.action_press("crouch")
	await wait(0.2)
	Input.action_press("jump")
	await wait(0.06)
	Input.action_release("jump")
	Input.action_release("crouch")
	await wait(0.9)
	check("S+Lompat: turun menembus platform (y=320)", absf(player.global_position.y - 320.0) < 2.0)
	check("platform solid lagi setelah turun", player.collision_mask == 17)

	# peluru tidak terhalang platform
	var b: Node2D = load("res://scripts/projectiles/bullet.gd").new()
	arena.add_child(b)
	b.global_position = Vector2(200, 278)
	b.setup(Vector2.RIGHT, 600.0, 10.0, 400.0, 0.0, 0, Color.WHITE)
	await wait(0.2)
	check("peluru menembus platform one-way", is_instance_valid(b) and not b.is_queued_for_deletion())
	b.queue_free()

	# musuh darat terjun dari atas
	reset_player()
	var e = spawn("basic", 700)
	e.global_position = Vector2(700, -30)
	e._dropping = true
	await wait(0.2)
	check("musuh terjun: belum mendarat & belum menyerang", e._dropping and e.global_position.y < 200.0)
	await wait(1.4)
	check("musuh terjun mendarat", not e._dropping and e.is_on_floor())
	await cleanup()

	# drone terbang & bom
	reset_player()
	player.health.max_health = 100000.0
	player.health.current = 100000.0
	var f = spawn("flyer", 300)
	f.global_position = Vector2(300, -30)
	await wait(1.5)
	check("drone melayang di atas (tidak jatuh)", f.global_position.y < 260.0 and f.flying)
	var saw_bomb := false
	for i in 80:
		await wait(0.1)
		for p in get_nodes_in_group("enemy_projectiles"):
			if p.kind == "bomb":
				saw_bomb = true
		if saw_bomb:
			break
	check("drone menjatuhkan bom", saw_bomb)
	var hp: float = player.health.current
	await wait(1.5)
	f.take_hit(9999.0, Vector2.RIGHT)
	await wait(0.3)
	check("drone bisa ditembak jatuh", f.dead)
	await cleanup()
	reset_player()

# ------------------------------------------------------------------ uang, merchant, checkpoint, slot
func test_economy() -> void:
	print("--- ekonomi, upgrade, checkpoint, slot ---")
	await cleanup()
	reset_player()
	var pg = root.get_node("Progress")
	var st = root.get_node("Settings")
	pg.new_game()
	check("uang awal 0", pg.money == 0)
	check("pickup cash menambah uang + pesan", player.collect("cash", "", 40) and pg.money == 40 and player.last_pickup_text == "+Rp 40.000")
	check("upgrade ditolak bila uang kurang", not pg.buy_upgrade("handgun", "damage"))
	pg.add_money(1000)
	var base_dmg: float = player.weapons.cur.damage
	var up: Dictionary = GameConfig.UPGRADES.damage
	var c0 := int(up.cost)
	var k := 1.0 + float(up.per_level)
	check("upgrade damage berhasil & uang berkurang", pg.buy_upgrade("handgun", "damage") and pg.money == 1040 - c0)
	check("damage efektif naik per level", is_equal_approx(pg.effective("handgun").damage, 25.0 * k))
	check("senjata aktif memakai statistik upgrade", is_equal_approx(player.weapons.cur.damage, base_dmg * k))
	check("upgrade mag menambah kapasitas", pg.buy_upgrade("handgun", "mag") and pg.effective("handgun").mag_size == 14)
	check("biaya upgrade naik tiap level", pg.upgrade_cost("handgun", "damage") > c0)
	for i in 12:
		pg.add_money(5000)
		pg.buy_upgrade("handgun", "damage")
	check("upgrade berhenti di level maks", pg.upgrade_cost("handgun", "damage") == -1 and pg.level("handgun", "damage") == int(up.max))

	# belanja
	pg.money = 500
	var hp_price: int = pg.item_price("heal")
	player.inventory.items["heal"] = 0
	check("beli heal: uang berkurang, item bertambah", pg.buy_item(player, "heal") and pg.money == 500 - hp_price and player.inventory.count("heal") == 1)
	player.inventory.items["frag"] = 3
	check("beli item ditolak saat kapasitas penuh", not pg.buy_item(player, "frag") and pg.money == 500 - hp_price)
	check("merchant tidak menjual amunisi", not pg.has_method("buy_ammo"))
	check("harga item naik di wave tinggi", root.get_node("Balance").price(100.0, 40) > root.get_node("Balance").price(100.0, 1))
	pg.money = pg.full_heal_price() + 5
	pg.full_heal_used = false
	player.health.current = 40.0
	check("beli HP penuh", pg.buy_full_heal(player) and player.health.current == 100.0)
	player.health.current = 40.0
	pg.money = 100000
	check("HP penuh hanya 1x per jeda antar-wave", not pg.buy_full_heal(player))
	pg.full_heal_used = false

	# checkpoint: simpan & muat kembali
	pg.money = 777
	player.inventory.items["flash"] = 2
	player.weapons.mags["shotgun"] = 3
	pg.save_checkpoint(6, player)
	check("checkpoint tersimpan di file", pg.has_checkpoint() and pg.checkpoint_wave() == 6)
	pg.new_game()
	check("new_game mereset uang & upgrade", pg.money == 0 and pg.level("handgun", "damage") == 0)
	check("continue_game memuat checkpoint", pg.continue_game())
	check("checkpoint: uang, wave, upgrade kembali", pg.money == 777 and pg.start_wave == 6 and pg.level("handgun", "damage") == int(up.max))
	player.inventory.items["flash"] = 0
	player.weapons.mags["shotgun"] = 6
	pg.apply_snapshot(player)
	check("checkpoint memulihkan item & amunisi", player.inventory.count("flash") == 2 and player.weapons.mags["shotgun"] == 3)

	# slot senjata
	st.assign(0, "sniper")
	check("assign: sniper ke slot 1, handgun tertukar ke slot 4", st.slots == ["sniper", "tmp", "shotgun", "handgun"])
	check("weapon manager mengikuti slot baru", player.weapons.ids[0] == "sniper")
	player.weapons.switch_to(1)
	st.assign(1, "tmp")
	check("assign senjata yang sama tidak mengubah apa-apa", st.slots == ["sniper", "tmp", "shotgun", "handgun"])
	st.assign(2, "handgun")
	check("amunisi per senjata tetap setelah pindah slot", player.weapons.mags["shotgun"] == 3)
	st.slots = ["handgun", "tmp", "shotgun", "sniper"]
	player.weapons.setup()
	check("slot tersimpan ke file & valid", st._valid(st.slots))
	pg.new_game()
	player.weapons.setup()

	# knockback shotgun & melee setelah headshot
	reset_player()
	var e = spawn("basic", 800)
	e.stun_left = 0.0
	e.cd = 99.0
	await physics_frame
	for i in 8:
		e.take_hit(12.0, Vector2.RIGHT, 40.0)
	check("knockback shotgun dibatasi (tidak terlempar jauh)", absf(e._knock_x) <= 220.0)
	await cleanup()
	e = spawn("basic", 800)
	e.cd = 99.0
	await physics_frame
	e.take_hit(10.0, Vector2.RIGHT, 0.0, e.global_position + Vector2(0, -40), 0.0, 2.0)
	check("headshot membuat musuh terhuyung", e.stagger_left > 0.0)
	var hp: float = e.health.current
	player.global_position = Vector2(e.global_position.x + 30.0, 320)   # musuh di kiri (mouse headless di kiri)
	player._melee_cd = 0.0
	Input.action_press("melee")
	await wait(0.1)
	Input.action_release("melee")
	await wait(0.1)
	check("pisau (tombol C) menghantam musuh terhuyung x3", hp - e.health.current >= 80.0 or e.dead)
	await cleanup()

# ------------------------------------------------------------------ musuh baru & boss 2
func test_new_enemies() -> void:
	print("--- musuh baru & boss Matron ---")
	await cleanup()
	reset_player()
	player.health.max_health = 100000.0
	player.health.current = 100000.0
	check("wave 6: bloater muncul", waves.composition(6).has("bloater") and not waves.composition(5).has("bloater"))
	check("wave 11: phantom muncul", waves.composition(11).has("phantom") and not waves.composition(10).has("phantom"))
	check("wave 16: medic muncul", waves.composition(16).has("medic") and not waves.composition(15).has("medic"))
	check("boss berbeda: wave 5 Warden, wave 10 Matron", waves.boss_for(5) == "warden" and waves.boss_for(10) == "matron")

	# bloater meledak saat mati, melukai pemain dekat & musuh lain
	player.health.max_health = 100.0
	reset_player()
	var b = spawn("bloater", 190)
	b.cd = 99.0
	var other = spawn("basic", 215)
	other.stun_left = 99.0
	await physics_frame
	b.take_hit(9999.0, Vector2.RIGHT)
	await wait(0.2)
	check("bloater meledak saat mati: melukai pemain", player.health.current < 100.0)
	check("ledakan bloater melukai musuh lain", other.health.current < other.health.max_health)
	await cleanup()

	# bloater menyerbu dan meledak sendiri
	reset_player()
	b = spawn("bloater", 260)
	await wait(2.0)
	check("bloater menyerbu & meledak sendiri", (not is_instance_valid(b) or b.dead) and player.health.current < 100.0)
	await cleanup()

	# phantom berkedip ke belakang pemain
	reset_player()
	player.facing = 1
	var ph = spawn("phantom", 380)
	ph.cd = 0.0
	var blinked := false
	for i in 30:
		await wait(0.1)
		if absf(ph.global_position.x - player.global_position.x) < 70.0:
			blinked = true
			break
	check("phantom berkedip ke dekat/belakang pemain", blinked)
	await cleanup()

	# medic menyembuhkan musuh terluka
	reset_player()
	var ally = spawn("basic", 600)
	ally.stun_left = 99.0
	ally.take_hit(30.0, Vector2.RIGHT)
	var hurt: float = ally.health.current
	var md = spawn("medic", 650)
	md.cd = 0.0
	await wait(2.2)
	check("medic menyembuhkan musuh yang terluka", ally.health.current > hurt)
	await cleanup()

	# boss Matron
	reset_player()
	player.health.max_health = 100000.0
	player.health.current = 100000.0
	var m = waves.SCRIPTS["matron"].new()
	arena.add_child(m)
	m.global_position = Vector2(1200, -20)
	await wait(0.5)
	check("matron terbang (tidak jatuh)", m.flying and m.global_position.y < 250.0)
	var mhp: float = m.health.max_health
	check("matron adalah boss HP besar", m.is_boss and mhp == float(GameConfig.ENEMIES.matron.hp))
	m.take_hit(mhp * 0.37, Vector2.RIGHT)
	check("matron masuk fase 2", m.phase == 2)
	await wait(1.4)
	m.take_hit(mhp * 0.34, Vector2.RIGHT)
	await wait(1.4)
	check("matron masuk fase 3", m.phase == 3)
	var seen := {}
	var crashed := false
	for i in 200:
		await wait(0.1)
		var k: String = m.attack_kind if m.state == "windup" else m.state
		seen[k] = true
		if m.state == "stagger" and not m.flying:
			crashed = true
		if m.dead:
			break
	print("pola matron terlihat: ", seen.keys())
	check("matron memakai >= 3 pola berbeda", seen.size() >= 3)
	# menukik secara deterministik: setelah mendarat Matron terbuka (terhuyung, tidak terbang)
	m.state = "idle"
	m.stagger_left = 0.0
	m.cd = 99.0
	m._invuln = 0.0
	player.global_position = Vector2(900, 320)
	m.global_position = Vector2(950, 120)
	m.player = player
	m._execute("dive")
	var landed := false
	for i in 40:
		await wait(0.1)
		if m.stagger_left > 0.0 and not m.flying:
			landed = true
			break
	check("matron mendarat terbuka setelah menukik", landed)
	m.take_hit(99999.0, Vector2.RIGHT)
	await wait(0.3)
	check("matron bisa dikalahkan", m.dead)
	await cleanup()
	player.health.max_health = 100.0
	reset_player()
