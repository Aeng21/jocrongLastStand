extends SceneTree
## Tes balance: kurva per wave, ekonomi, amunisi, tingkat kesulitan, dan deck serangan boss. Jalankan:
## Godot --headless --path . --script res://tests/balance.gd

var fails := 0
var arena
var player
var waves
var bal
var pg

func check(name: String, cond: bool) -> void:
	print(("PASS  " if cond else "FAIL  ") + name)
	if not cond:
		fails += 1

func wait(t: float) -> void:
	await create_timer(t).timeout

func _initialize() -> void:
	root.get_node("Settings").save_path = "user://test_settings.cfg"
	pg = root.get_node("Progress")
	pg.save_path = "user://test_checkpoint.json"
	bal = root.get_node("Balance")
	arena = load("res://scenes/arena/arena.tscn").instantiate()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	player = arena.get_node("Player")
	waves = arena.waves
	test_curves()
	test_composition()
	test_economy()
	test_difficulty()
	await test_damage_scaling()
	await test_windup_floor()
	await test_deck()
	await test_warden_charge_window()
	await test_phase_gate()
	await test_knife_and_wheel()
	test_rupiah()
	await test_menu()
	pg.new_game("normal")
	pg.delete_checkpoint()
	DirAccess.remove_absolute("user://test_settings.cfg")
	print("SELESAI BALANCE, gagal = %d" % fails)
	quit(1 if fails > 0 else 0)

func test_curves() -> void:
	print("--- kurva per wave ---")
	pg.difficulty = "normal"
	check("HP kroco wave 50 = 3,45x", is_equal_approx(bal.hp_mult(50), 1.0 + 0.05 * 49))
	check("damage kroco naik per wave (w50 ~1,49x)", bal.dmg_mult(50) > 1.45 and bal.dmg_mult(50) < 1.55 and bal.dmg_mult(1) == 1.0)
	var grows := true
	for n in range(2, 51):
		if bal.aggression(n) > bal.aggression(n - 1) or bal.hp_mult(n) <= bal.hp_mult(n - 1):
			grows = false
	check("kesulitan terus naik sampai wave 50", grows)
	check("aggression kroco belum mentok di wave 20", bal.aggression(20) > bal.aggression(40))
	check("boss lebih lunak dari kroco (pola terbaca)", bal.boss_aggression(50) >= 0.7 and bal.boss_aggression(50) > bal.aggression(50))
	check("ritme lama wave 1-10: agresi w5 0,86 & w10 0,685", is_equal_approx(bal.aggression(5), 0.86) and is_equal_approx(bal.aggression(10), 0.685))
	check("boss w5 lebih agresif dari sebelumnya (<= 0,92)", bal.boss_aggression(5) <= 0.921)
	check("speed dibatasi 1,30", bal.speed_mult(60) <= 1.3)
	var base := 0.0
	for k in GameConfig.ENEMIES:
		if not GameConfig.ENEMIES[k].has("poise") and k != "decoy":
			base = maxf(base, float(GameConfig.ENEMIES[k].damage))
	check("pukulan kroco terkuat di wave 50 <= 35%% (sekarang %.1f%%)" % (base * bal.dmg_mult(50)), base * bal.dmg_mult(50) <= 35.0)

func test_composition() -> void:
	print("--- komposisi ---")
	var prev := 0
	var ok := true
	var cap_ok := true
	for n in range(5, 51):
		if waves.is_boss_wave(n):
			continue
		var t := 0
		var c: Dictionary = waves.composition(n)
		for k in c:
			t += int(c[k])
		if t > int(GameConfig.SCALING.count_cap) + 4:
			cap_ok = false
		if n % 5 == 4 and t < prev:
			print("  turun di wave ", n, ": ", t, " < ", prev)
			ok = false
		if n % 5 == 4:
			prev = t
	check("wave sebelum boss makin ramai dari siklus ke siklus", ok)
	check("jumlah musuh per wave tidak melebihi batas", cap_ok)
	var t6 := 0
	var t9 := 0
	for k in waves.composition(6):
		t6 += int(waves.composition(6)[k])
	for k in waves.composition(9):
		t9 += int(waves.composition(9)[k])
	check("gigi gergaji: wave setelah boss lebih ringan dari wave sebelum boss", t6 < t9)
	check("musuh bersamaan naik pelan (8 -> 16)", bal.max_alive(1) == 8 and bal.max_alive(48) == 16)
	var t8 := 0
	for k in waves.composition(8):
		t8 += int(waves.composition(8)[k])
	check("wave 8 ramai lagi (>= 18 kroco)", t8 >= 18)
	check("kroco sudah cepat di wave 8 (agresi <= 0,93)", bal.aggression(8) <= 0.93)
	pg.difficulty = "easy"
	var c_easy: int = bal.target_count(20)
	pg.difficulty = "hard"
	var c_hard: int = bal.target_count(20)
	pg.difficulty = "normal"
	check("jumlah kroco: easy < normal < hardcore", c_easy < bal.target_count(20) and bal.target_count(20) < c_hard)

func test_economy() -> void:
	print("--- ekonomi ---")
	pg.difficulty = "normal"
	check("harga heal wave 1 = 100", bal.price(100.0, 1) == 100)
	check("harga heal naik ~2,2x di wave 50", bal.price(100.0, 50) >= 215 and bal.price(100.0, 50) <= 230)
	check("bonus wave lebih kecil dari sebelumnya (w50 < 550)", bal.wave_bonus(50) < 550)
	check("cash mult w50 < 2,0 (sebelumnya)", bal.cash_mult(50) < 1.5)
	check("upgrade damage bisa sampai level 8", int(GameConfig.UPGRADES.damage.max) == 8)
	check("isi pickup amunisi naik per wave", bal.ammo_pickup_mags(50) > 1.8 and bal.ammo_pickup_mags(1) == 1.0)
	check("persediaan amunisi antar-wave bertambah", bal.supply_ammo(45) > bal.supply_ammo(1))
	check("frag tetap membunuh basic di wave 50", bal.frag_damage(50) >= 50.0 * bal.hp_mult(50))
	# jaminan amunisi (pity): 4 kill tanpa drop -> pasti jatuh
	waves._no_ammo_kills = int(GameConfig.WAVE.ammo_pity) - 1
	var dummy = waves.SCRIPTS["basic"].new()
	arena.add_child(dummy)
	dummy.global_position = Vector2(600, 316)
	waves.alive += 1
	waves._on_died(dummy)
	var ammo_dropped := false
	for c in arena.get_children():
		if c.get("type") == "ammo":
			ammo_dropped = true
	check("pity: amunisi dijamin jatuh setelah %d kill tanpa amunisi" % int(GameConfig.WAVE.ammo_pity), ammo_dropped and waves._no_ammo_kills == 0)
	dummy.queue_free()

func test_difficulty() -> void:
	print("--- tingkat kesulitan ---")
	check("3 tingkat kesulitan dengan judulnya", GameConfig.DIFFICULTY.easy.name == "Lemah, Miskin, Busung Lapar" \
		and GameConfig.DIFFICULTY.hard.name == "Syulit, Susah, Ripuh" and GameConfig.DIFFICULTY.has("normal"))
	pg.difficulty = "easy"
	var e_hp: float = bal.hp_mult(20)
	var e_dmg: float = bal.dmg_mult(20)
	var e_price: int = bal.price(100.0, 20)
	var e_agg: float = bal.boss_aggression(20)
	pg.difficulty = "hard"
	check("hardcore: musuh lebih tebal & sakit", bal.hp_mult(20) > e_hp and bal.dmg_mult(20) > e_dmg)
	check("hardcore: harga lebih mahal, windup lebih cepat", bal.price(100.0, 20) > e_price and bal.boss_aggression(20) < e_agg)
	pg.new_game("easy")
	check("new_game(diff) memilih kesulitan", pg.difficulty == "easy")
	pg.new_game()
	check("ulangi dari awal mempertahankan kesulitan", pg.difficulty == "easy")
	pg.save_checkpoint(11, player)
	pg.difficulty = "normal"
	pg.continue_game()
	check("kesulitan tersimpan di checkpoint", pg.difficulty == "easy" and pg.checkpoint_difficulty() == "easy")
	pg.delete_checkpoint()
	pg.new_game("normal")

func reset_player() -> void:
	player.health.max_health = 100.0
	player.health.current = 100.0
	player.health.dead = false
	player.health._invuln_left = 0.0
	player.global_position = Vector2(160, 320)
	player.velocity = Vector2.ZERO
	player.shield_up = false
	player.dashing = false

func test_damage_scaling() -> void:
	print("--- skala damage ---")
	reset_player()
	bal.enemy_dmg_mult = 1.5
	player.receive_attack(10.0, null, false)
	check("damage musuh dikali pengali wave (10 x 1,5 = 15)", is_equal_approx(player.health.current, 85.0))
	reset_player()
	bal.enemy_dmg_mult = 1.0
	waves.wave = 29
	waves.start_next_wave()
	check("wave 30 (boss) memakai pengali damage boss", is_equal_approx(bal.enemy_dmg_mult, bal.boss_dmg_mult(30)))
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	waves.queue.clear()
	await physics_frame
	waves.alive = 0
	await physics_frame
	await physics_frame
	bal.enemy_dmg_mult = 1.0

func test_windup_floor() -> void:
	print("--- windup minimum ---")
	var b = waves.SCRIPTS["duelist"].new()
	arena.add_child(b)
	b.global_position = Vector2(900, 316)
	await physics_frame
	b.aggression = 0.3   # agresi ekstrem pun tetap terbaca
	b._begin_windup("thrust", 0.45, true)
	check("windup boss pink >= 0,40 dtk", b.state_t >= 0.40 - 0.001)
	b._begin_windup("x", 0.5, false)
	check("windup boss merah >= 0,55 dtk", b.state_t >= 0.55 - 0.001)
	var k = waves.SCRIPTS["basic"].new()
	arena.add_child(k)
	k.global_position = Vector2(300, 316)
	await physics_frame
	k.aggression = 0.3
	k._begin_windup("swing", 0.45, true)
	check("windup kroco >= 0,28 dtk", k.state_t >= 0.28 - 0.001)
	b.queue_free()
	k.queue_free()
	await physics_frame

func test_deck() -> void:
	print("--- deck serangan boss ---")
	var b = waves.SCRIPTS["warden"].new()
	arena.add_child(b)
	b.global_position = Vector2(900, 316)
	await physics_frame
	b.phase = 3
	b._bag.clear()
	b._hist.clear()
	var seq: Array[String] = []
	for i in 300:
		var c: String = b._next_attack(0.016, 10.0)   # dekat: semua kartu valid
		if c != "":
			seq.append(c)
	var triple := false
	var max_gap := 0
	var gap := 0
	for i in seq.size():
		if i >= 2 and seq[i] == seq[i - 1] and seq[i] == seq[i - 2]:
			triple = true
		if seq[i] == "charge":
			gap = 0
		else:
			gap += 1
			max_gap = maxi(max_gap, gap)
	check("deck: tidak ada serangan sama 3x beruntun", not triple)
	check("deck: pembuka celah (charge) keluar tiap <= 5 serangan (jarak maks %d)" % max_gap, max_gap <= 4)
	var kinds := {}
	for c in seq:
		kinds[c] = true
	check("deck: semua serangan fase 3 dipakai", kinds.size() == 5)
	# serangan baru tiap fase diperkenalkan dulu dengan windup lebih lambat
	b._intro = b._intro_move(2)
	var first: String = b._next_attack(0.016, 10.0)
	check("fase baru: serangan baru (charge) keluar pertama", first == "charge")
	check("fase baru: windup serangan baru diperlambat", b.windup_scale > 1.0)
	b.queue_free()
	await physics_frame

func test_menu() -> void:
	print("--- menu kesulitan ---")
	pg.delete_checkpoint()
	var menu = load("res://scenes/ui/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	for b in menu.find_children("*", "Button", true, false):
		if b.text.begins_with("Game baru"):
			b.pressed.emit()
	await process_frame
	var page: Control = menu._pages["difficulty"]
	var names: Array = []
	for b in page.find_children("*", "Button", true, false):
		names.append(b.text)
	check("Game baru membuka halaman pilih kesulitan", page.visible and not menu._pages["main"].visible)
	check("ada EASY / NORMAL / HARDCORE dengan judulnya", names.size() == 4 \
		and String(names[0]).contains("Lemah, Miskin, Busung Lapar") \
		and String(names[1]).contains("Masuk Angin, Pegal Linu, Nyeri Otot") \
		and String(names[2]).contains("Syulit, Susah, Ripuh"))
	menu.queue_free()
	await process_frame

func test_phase_gate() -> void:
	print("--- gerbang fase boss ---")
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	await physics_frame
	var b = waves.SCRIPTS["warden"].new()
	arena.add_child(b)
	b.global_position = Vector2(700, 316)
	await physics_frame
	b.cd = 99.0
	var mx: float = b.health.max_health
	check("HP Warden wave 5 tebal (>= 1.800)", mx >= 1800.0)
	var ammo_before := 0
	for c in arena.get_children():
		if c.get("type") == "ammo":
			ammo_before += 1
	b.take_hit(99999.0, Vector2.LEFT)
	check("burst tidak bisa melompati fase: berhenti di batas fase 1", b.phase == 2 and not b.dead 		and b.health.current > mx * 0.6)
	b.take_hit(99999.0, Vector2.LEFT)
	check("saat transisi fase boss kebal", b.phase == 2 and b.health.current > mx * 0.6)
	var ammo_after := 0
	for c in arena.get_children():
		if c.get("type") == "ammo":
			ammo_after += 1
	check("ganti fase menjatuhkan amunisi", ammo_after > ammo_before)
	b._invuln = 0.0
	b.take_hit(99999.0, Vector2.LEFT)
	check("fase 2 juga harus dihabisi sendiri", b.phase == 3 and not b.dead)
	b._invuln = 0.0
	b.take_hit(99999.0, Vector2.LEFT)
	check("fase terakhir: boss bisa mati", b.dead)
	await physics_frame
	for c in arena.get_children():
		if c.get("type") == "ammo":
			c.queue_free()

func test_knife_and_wheel() -> void:
	print("--- pisau & roda senjata ---")
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	await physics_frame
	reset_player()
	pg.difficulty = "normal"
	var cfg: Dictionary = GameConfig.PLAYER
	check("pisau cukup kuat: >= 60 damage (membunuh kroco awal 1 tebasan)", float(cfg.melee_damage) >= 60.0)
	# kill dengan pisau saat SEMUA senjata kosong = amunisi dijamin jatuh
	var keep_m: Dictionary = player.weapons.mags.duplicate()
	var keep_r: Dictionary = player.weapons.reserves.duplicate()
	for id in player.weapons.ids:
		player.weapons.mags[id] = 0
		player.weapons.reserves[id] = 0
	var ammo_before := 0
	for c in arena.get_children():
		if c.get("type") == "ammo":
			ammo_before += 1
	var e = waves.SCRIPTS["basic"].new()
	arena.add_child(e)
	e.global_position = player.global_position + Vector2(28.0, 0.0)
	e.died.connect(waves._on_died)
	waves.alive += 1
	waves._no_ammo_kills = 0
	await physics_frame
	e.set_physics_process(false)
	player.facing = 1
	player._melee_cd = 0.0
	player._do_melee()
	check("1 tebasan pisau membunuh basic wave 1", e.dead)
	var ammo_after := 0
	for c in arena.get_children():
		if c.get("type") == "ammo":
			ammo_after += 1
	check("semua senjata kosong: kill pisau pasti menjatuhkan amunisi", ammo_after > ammo_before)
	player.weapons.mags = keep_m
	player.weapons.reserves = keep_r
	# Spasi: roda senjata saat bertarung; saat jeda Spasi = mulai wave (roda mati)
	var prev_phase: String = waves.phase
	Input.action_press("weapon_wheel")
	waves.phase = "fighting"
	check("saat bertarung: Spasi menahan roda senjata", player._wheel_held())
	waves.phase = "intermission"
	check("saat jeda: Spasi = mulai wave, roda senjata mati", not player._wheel_held())
	waves.phase = prev_phase
	Input.action_release("weapon_wheel")
	# E dekat pedagang yang buka = dagang, bukan lempar granat
	var m = get_first_node_in_group("merchant")
	if m:
		var was_open: bool = m.is_open
		m.is_open = true
		m.shutter = 0.0
		m.near = true
		check("dekat pedagang yang buka: E = dagang (tidak melempar granat)", player._near_trade())
		m.near = false
		check("jauh dari pedagang: E = lempar granat", not player._near_trade())
		m.is_open = was_open
	for c in arena.get_children():
		if c.get("type") == "ammo":
			c.queue_free()

func test_rupiah() -> void:
	print("--- tampilan Rupiah ---")
	check("format Rp: 0, 1, 40, 1029, 56000 satuan", pg.rp(0) == "Rp 0" and pg.rp(1) == "Rp 1.000" and pg.rp(40) == "Rp 40.000" 		and pg.rp(1029) == "Rp 1.029.000" and pg.rp(56000) == "Rp 56.000.000")
	pg.difficulty = "normal"
	check("balance tidak berubah: harga Heal masih 100 satuan (= Rp 100.000)", bal.price(100.0, 1) == 100 and pg.rp(bal.price(100.0, 1)) == "Rp 100.000")
	var pk = load("res://scripts/items/pickup.gd").new()
	var ok := true
	for pair in [[1, 1000], [2, 2000], [5, 5000], [10, 10000], [25, 20000], [50, 50000], [300, 100000]]:
		pk.value = pair[0]
		if pk._cash_denom() != pair[1]:
			ok = false
	check("pecahan pickup mengikuti nilai Rupiah (1 -> 1.000 ... 100+ -> 100.000)", ok)
	pk.free()

func test_warden_charge_window() -> void:
	print("--- celah Warden ---")
	reset_player()
	player.health.max_health = 100000.0
	player.health.current = 100000.0
	var b = waves.SCRIPTS["warden"].new()
	arena.add_child(b)
	b.global_position = Vector2(400, 316)
	await physics_frame
	player.global_position = Vector2(1100, 320)
	player.dashing = true   # pemain menghindar: charge tidak kena, harus tetap sampai dinding
	b.facing = 1
	b.cd = 99.0
	b._execute("charge")
	var hit_wall := false
	for i in 60:
		await wait(0.1)
		player.dashing = true
		if b.state == "stagger":
			hit_wall = true
			break
	player.dashing = false
	check("charge Warden selalu sampai dinding lalu terbuka (arena lebar)", hit_wall)
	b.queue_free()
	await physics_frame
