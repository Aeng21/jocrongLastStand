extends SceneTree
## Tes boss FINAL Mbah Mulyono: posisi wave (setelah 50, label FINAL), pengali kesulitan, mekanik
## tiap fase, serangan yang muncul, dan layar TAMAT. Jalankan:
## Godot --headless --path . --script res://tests/final_boss.gd

var fails := 0
var arena
var player
var waves
var hz
var pg

func check(name: String, cond: bool) -> void:
	print(("PASS  " if cond else "FAIL  ") + name)
	if not cond:
		fails += 1

func wait(t: float) -> void:
	await create_timer(t).timeout

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func spawn(x: float, y := 316.0):
	var e = waves.SCRIPTS["mulyono"].new()
	arena.add_child(e)
	e.global_position = Vector2(x, y)
	return e

func cleanup() -> void:
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	for p in get_nodes_in_group("enemy_projectiles"):
		p.queue_free()
	hz.clear()
	waves.queue.clear()
	waves.alive = 0
	waves.boss_alive = false
	await frames(2)

func reset_player() -> void:
	player.health.max_health = 100000.0
	player.health.current = 100000.0
	player.health.dead = false
	player.health._invuln_left = 0.0
	player.global_position = Vector2(400, 320)
	player.velocity = Vector2.ZERO
	player.shield_up = false
	player.dashing = false

## Masuk fase n lalu tunggu transisi selesai.
func to_phase(b, n: int) -> void:
	b._enter_phase(n)
	await wait(1.4)

func _initialize() -> void:
	arena = load("res://scenes/arena/arena.tscn").instantiate()
	root.add_child(arena)
	await frames(2)
	player = arena.get_node("Player")
	waves = arena.waves
	hz = arena.hazards
	pg = root.get_node("Progress")
	root.get_node("Settings").save_path = "user://test_settings.cfg"
	pg.save_path = "user://test_final_checkpoint.json"
	waves.auto_start_enabled = false
	test_roster()
	await test_difficulty()
	await test_phase1()
	await test_phase2()
	await test_phase3()
	await test_phase4()
	await test_phase5()
	await test_patterns()
	await test_ending()
	DirAccess.remove_absolute("user://test_settings.cfg")
	DirAccess.remove_absolute("user://test_final_checkpoint.json")
	print("SELESAI FINAL, gagal = %d" % fails)
	quit(1 if fails > 0 else 0)

func test_roster() -> void:
	print("--- posisi boss final ---")
	pg.mode = "campaign"
	check("wave 51 kampanye = boss final", waves.is_final_wave(51) and waves.is_boss_wave(51) and waves.boss_for(51) == "mulyono")
	check("boss final sendirian (tanpa kroco)", waves.composition(51).is_empty())
	check("label HUD 'FINAL'", waves.wave_label(51) == "FINAL" and waves.wave_label(50) == "50")
	check("wave 52 biasa, wave 55 Warden lagi (siklus)", not waves.is_boss_wave(52) and waves.boss_for(55) == "warden")
	check("5 fase", waves.boss_phases("mulyono", 51) == 5)
	pg.mode = "endless"
	check("Endless: tidak ada boss final", not waves.is_final_wave(51))
	pg.mode = "campaign"
	check("Latihan Boss: wave 51", pg.practice_wave("mulyono") == 51)
	check("tidak masuk BOSS_ORDER (siklus tetap 10)", not GameConfig.BOSS_ORDER.has("mulyono") and GameConfig.BOSS_ORDER.size() == 10)
	check("punya petunjuk & nama", GameConfig.BOSS_HINTS.has("mulyono") and GameConfig.BOSS_NAMES.has("mulyono"))

## Boss final lewat jalur spawn wave biasa -> HP & damage ikut pengali kesulitan.
func test_difficulty() -> void:
	print("--- kesulitan ---")
	reset_player()
	var hp := {}
	var dm := {}
	for diff in ["easy", "normal", "hard"]:
		await cleanup()
		pg.mode = "campaign"
		pg.difficulty = diff
		waves.phase = "intermission"
		waves.wave = 50
		waves.start_next_wave()
		var b = null
		for i in 90:
			await physics_frame
			for e in get_nodes_in_group("enemies"):
				if e.type_id == "mulyono":
					b = e
			if b:
				break
		check("%s: boss final muncul di wave 51" % diff, b != null and waves.wave == 51)
		if b:
			hp[diff] = float(b.health.max_health)
			dm[diff] = float(root.get_node("Balance").enemy_dmg_mult)
		var others := 0
		for e in get_nodes_in_group("enemies"):
			if e.type_id != "mulyono":
				others += 1
		check("%s: tanpa anak buah" % diff, others == 0)
	pg.difficulty = "normal"
	if hp.size() == 3:
		check("HP: easy < normal < hard (%.0f / %.0f / %.0f)" % [hp.easy, hp.normal, hp.hard], hp.easy < hp.normal and hp.normal < hp.hard)
		check("damage: easy < normal < hard (%.2f / %.2f / %.2f)" % [dm.easy, dm.normal, dm.hard], dm.easy < dm.normal and dm.normal < dm.hard)
		check("normal: HP sesuai config (bukan siklus 2)", is_equal_approx(hp.normal, float(GameConfig.ENEMIES.mulyono.hp)))
	await cleanup()
	waves.phase = "intermission"
	waves.wave = 0

func test_phase1() -> void:
	print("--- fase 1: silat ---")
	reset_player()
	var b = spawn(360.0)   # pemain menghadap kiri di headless
	await frames(3)
	b.cd = 99.0
	check("darat di fase 1", not b.flying)
	var hp0: float = b.health.current
	b.take_hit(100.0, Vector2.LEFT, 0.0, Vector2.ZERO)
	check("Guard: damage cuma 10%% (%.1f)" % (hp0 - b.health.current), absf((hp0 - b.health.current) - 10.0) < 0.5)
	b.on_perfect_block()
	check("blok sempurna memecah 1 Guard (+tersentak)", b.guard == 2 and b.flinch_left > 0.0)
	b.on_perfect_block()
	b.on_perfect_block()
	check("Guard pecah = encok (terhuyung)", b.guard == 0 and b.stagger_left > 3.0)
	hp0 = b.health.current
	b.take_hit(100.0, Vector2.LEFT, 0.0, Vector2.ZERO)
	check("Guard pecah: damage x1,5 (+25%% terhuyung) = %.1f" % (hp0 - b.health.current), absf((hp0 - b.health.current) - 187.5) < 0.5)
	check("deck fase 1 punya fatal Sandal Kilat", b._deck().has("dash"))
	await cleanup()

func test_phase2() -> void:
	print("--- fase 2: ontel ---")
	reset_player()
	var b = spawn(600.0)
	await frames(3)
	await to_phase(b, 2)
	b.cd = 99.0
	b.facing = -1   # menghadap pemain (kiri)
	var hp0: float = b.health.current
	b.take_hit(100.0, Vector2.RIGHT, 0.0, Vector2.ZERO)   # peluru dari kiri ke kanan = kena depan
	var front: float = hp0 - b.health.current
	hp0 = b.health.current
	b.take_hit(100.0, Vector2.LEFT, 0.0, Vector2.ZERO)    # dari belakang
	var back: float = hp0 - b.health.current
	check("sarung menahan dari depan (%.0f), belakang x1,5 (%.0f)" % [front, back], front < 30.0 and back > 140.0)
	# seruduk ontel sampai dinding -> jatuh/encok
	b.global_position.x = 200.0
	b.facing = -1
	b._execute("charge")
	var t := 0.0
	while t < 3.0 and b.stagger_left <= 0.0:
		await physics_frame
		t += 1.0 / 60.0
	check("seruduk ontel nabrak dinding = encok", b.stagger_left > 0.0)
	check("deck fase 2: ontel + hentakan kaki (fatal)", b._deck().has("ontel") and b._deck().has("stomp"))
	await cleanup()

func test_phase3() -> void:
	print("--- fase 3: bakar sampah ---")
	reset_player()
	var b = spawn(600.0)
	await frames(3)
	await to_phase(b, 3)
	b.cd = 99.0
	var hp0: float = b.health.current
	b.take_hit(100.0, Vector2.RIGHT, 0.0, Vector2.ZERO)
	var guarded: float = hp0 - b.health.current
	b._execute("teh")
	check("ngeteh = state tea", b.state == "tea")
	hp0 = b.health.current
	b.take_hit(100.0, Vector2.RIGHT, 0.0, Vector2.ZERO)
	var tea: float = hp0 - b.health.current
	check("tahan panas 35%% (%.0f), ngeteh x3 (%.0f)" % [guarded, tea], absf(guarded - 35.0) < 1.0 and absf(tea - 300.0) < 1.0)
	await wait(float(GameConfig.ENEMIES.mulyono.tea_time) + 0.3)
	check("selesai ngeteh kembali menyerang", b.state != "tea")
	await cleanup()

func test_phase4() -> void:
	print("--- fase 4: karpet sarung ---")
	reset_player()
	var b = spawn(600.0)
	await frames(3)
	await to_phase(b, 4)
	check("fase 4 terbang", b.flying)
	b.cd = 99.0
	await wait(0.6)
	check("melayang di atas pemain", b.global_position.y < player.global_position.y - 40.0)
	b._execute("dive")
	var t := 0.0
	while t < 2.5 and b.stagger_left <= 0.0:
		await physics_frame
		t += 1.0 / 60.0
	check("tukikan mendarat = encok & turun ke tanah", b.stagger_left > 0.0 and not b.flying)
	b.stagger_left = 0.0
	b.cd = 99.0
	await wait(0.5)
	check("terbang lagi setelah encok", b.flying)
	# batu akik tercatat milik boss (blok sempurna memberi tersentak)
	b._execute("ring")
	var owned := true
	for p in get_nodes_in_group("enemy_projectiles"):
		if p.owner_enemy != b:
			owned = false
	check("batu akik bisa diblok & milik boss", owned and get_nodes_in_group("enemy_projectiles").size() > 0)
	await cleanup()

func test_phase5() -> void:
	print("--- fase 5: titik encok ---")
	reset_player()
	var b = spawn(600.0)
	await frames(3)
	await to_phase(b, 5)
	b.cd = 99.0
	var r: Rect2 = b.weak_rect_world()
	var hp0: float = b.health.current
	b.take_hit(100.0, Vector2.RIGHT, 0.0, r.get_center())
	var weak: float = hp0 - b.health.current
	hp0 = b.health.current
	b.take_hit(100.0, Vector2.RIGHT, 0.0, b.global_position + Vector2(-22.0, -3.0))   # badan, bukan kepala/titik encok
	var body: float = hp0 - b.health.current
	check("titik encok x3 (%.0f), badan 40%% (%.0f)" % [weak, body], absf(weak - 300.0) < 1.0 and absf(body - 40.0) < 1.0)
	var i0: int = b._weak_i
	await wait(float(GameConfig.ENEMIES.mulyono.weak_move) + 0.3)
	check("titik encok berpindah", b._weak_i != i0)
	await cleanup()

## Tiap fase: serangan yang keluar sesuai deck dan selalu ada serangan fatal.
func test_patterns() -> void:
	print("--- pola serangan per fase ---")
	for n in [1, 2, 3, 4, 5]:
		reset_player()
		var b = spawn(560.0)
		await frames(3)
		if n > 1:
			await to_phase(b, n)
		var seen := {}
		var t := 0.0
		while t < 22.0 and not b.dead:
			await wait(0.1)
			t += 0.1
			player.health.current = player.health.max_health
			player.health.dead = false
			if b.state == "windup":
				seen[String(b.attack_kind)] = true
			if b.phase != n:
				break
		print("fase %d: %s" % [n, str(seen.keys())])
		check("fase %d: >= 3 jenis serangan" % n, seen.size() >= 3)
		var fatal := {1: "dashthrust", 2: "stomp", 3: "meltdown", 4: "laser", 5: "amuk"}
		check("fase %d: punya serangan fatal di deck" % n, b._deck().has({1: "dash", 2: "stomp", 3: "meltdown", 4: "laser", 5: "amuk"}[n]))
		check("fase %d: tetap di fase (tidak error)" % n, b.phase == n and not b.dead)
		await cleanup()

func test_ending() -> void:
	print("--- tamat ---")
	reset_player()
	pg.mode = "campaign"
	pg.difficulty = "normal"
	waves.phase = "intermission"
	waves.wave = 50
	waves.start_next_wave()
	var b = null
	for i in 90:
		await physics_frame
		for e in get_nodes_in_group("enemies"):
			if e.type_id == "mulyono":
				b = e
		if b:
			break
	if b == null:
		check("boss final muncul", false)
		return
	b.bazooka_kill()
	await wait(4.0)
	var ending = arena.get_node_or_null("Ending")
	check("layar TAMAT muncul setelah boss final kalah", ending != null)
	if ending:
		ending._continue()
		await frames(2)
		check("Lanjut Main: game jalan lagi", not paused and arena.get_node_or_null("Ending") == null)
	check("tidak ada pilihan perk setelah boss final", get_first_node_in_group("perk_select") == null)
