extends SceneTree
## Tes: arena sempit, musuh memanjat platform, musuh kroco wave 21+. Jalankan:
## Godot --headless --path . --script res://tests/grunts.gd

var fails := 0
var arena
var player
var waves
var hz

func check(name: String, cond: bool) -> void:
	print(("PASS  " if cond else "FAIL  ") + name)
	if not cond:
		fails += 1

func wait(t: float) -> void:
	await create_timer(t).timeout

func spawn(id: String, x: float, y := 316.0):
	var e = waves.SCRIPTS[id].new()
	arena.add_child(e)
	e.global_position = Vector2(x, y)
	return e

func cleanup() -> void:
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	for p in get_nodes_in_group("enemy_projectiles"):
		p.queue_free()
	for p in get_nodes_in_group("portals"):
		p.queue_free()
	hz.clear()
	waves.alive = 0
	await process_frame

func reset_player() -> void:
	player.health.max_health = 100000.0
	player.health.current = 100000.0
	player.health.dead = false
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
	hz = arena.hazards
	root.get_node("Settings").save_path = "user://test_settings.cfg"
	await test_arena_and_climb()
	await test_roster()
	await test_splitter()
	await test_shield()
	await test_spitter_hunter()
	await test_summoner()
	await test_berserker()
	DirAccess.remove_absolute("user://test_settings.cfg")
	print("SELESAI GRUNTS, gagal = %d" % fails)
	quit(1 if fails > 0 else 0)

func test_arena_and_climb() -> void:
	print("--- arena sempit & memanjat ---")
	check("arena lebar 1280 (dua layar)", arena.WIDTH == 1280 and GameConfig.ARENA_W == 1280.0)
	check("kamera dibatasi lebar arena", player.camera.limit_right == 1280)
	var inside := true
	for r in arena.PLATFORMS:
		if r.position.x < 0.0 or r.end.x > 1280.0:
			inside = false
	check("semua platform berada di dalam arena", inside)
	await cleanup()
	reset_player()
	# pemain di platform bawah (P1: x110-220, y275); musuh di lantai harus naik
	player.global_position = Vector2(165, 270)
	await wait(0.4)
	check("pemain berdiri di platform bawah", absf(player.global_position.y - 275.0) < 2.0)
	var e = spawn("basic", 230)
	var climbed := false
	for i in 50:
		await wait(0.1)
		if e.global_position.y < 285.0:
			climbed = true
			break
	check("musuh darat memanjat ke platform pemain", climbed)
	await cleanup()
	# pemain di platform atas (P2: y235) -> musuh harus memanjat dua kali
	reset_player()
	player.global_position = Vector2(220, 230)
	await wait(0.4)
	check("pemain berdiri di platform atas", absf(player.global_position.y - 235.0) < 2.0)
	e = spawn("basic", 190)
	climbed = false
	for i in 90:
		await wait(0.1)
		if e.global_position.y < 245.0:
			climbed = true
			break
	check("musuh memanjat sampai platform atas (dua tingkat)", climbed)
	await cleanup()
	# ranged membidik ke atas
	reset_player()
	player.global_position = Vector2(165, 270)
	await wait(0.4)
	var r = spawn("ranged", 520)
	r.cd = 0.0
	var upward := false
	for i in 40:
		await wait(0.1)
		for p in get_nodes_in_group("enemy_projectiles"):
			if p.velocity.y < -8.0:
				upward = true
		if upward:
			break
	check("musuh jarak jauh membidik ke pemain di platform", upward)
	await cleanup()

func test_roster() -> void:
	print("--- jadwal musuh kroco ---")
	var sched := {"splitter": 21, "shield": 26, "spitter": 31, "hunter": 36, "summoner": 41, "berserker": 46}
	var ok := true
	for id in sched:
		var n: int = sched[id]
		if not waves.composition(n).has(id) or waves.composition(n - 1).has(id) and not waves.is_boss_wave(n - 1):
			ok = false
		if not waves.SCRIPTS.has(id) or not GameConfig.ENEMIES.has(id) or not GameConfig.CASH.has(id):
			ok = false
	check("tiap musuh baru muncul tepat di wavenya & lengkap (script, config, uang)", ok)
	var total := 0
	for k in waves.composition(48):
		total += int(waves.composition(48)[k])
	print("total musuh wave 48: ", total)
	check("komposisi wave 48 bervariasi (>= 9 jenis)", waves.composition(48).size() >= 9)
	check("total musuh per wave dibatasi (<= 75)", total <= 75)

func test_splitter() -> void:
	print("--- Splitter ---")
	await cleanup()
	reset_player()
	waves.wave = 21
	waves.phase = "fighting"
	waves.queue.clear()
	waves._spawn("splitter")
	await physics_frame
	var s = null
	for e in get_nodes_in_group("enemies"):
		if e.type_id == "splitter":
			s = e
	check("splitter muncul", s != null and waves.alive == 1)
	s.global_position = Vector2(700, 316)
	s.stun_left = 99.0
	s._dropping = false
	s.take_hit(9999.0, Vector2.RIGHT)
	await wait(0.3)
	var crawlers := 0
	for e in get_nodes_in_group("enemies"):
		if e.type_id == "crawler":
			crawlers += 1
	check("splitter mati -> pecah jadi 2 crawler", crawlers == 2)
	check("crawler dihitung wave (alive = 2)", waves.alive == 2)
	waves.phase = "intermission"
	waves.wave = 0
	await cleanup()

func test_shield() -> void:
	print("--- Shield Bearer ---")
	await cleanup()
	reset_player()
	var s = spawn("shield", 800)
	s.stun_left = 99.0
	await physics_frame
	s.facing = 1
	var hp0: float = s.health.current
	s.take_hit(100.0, Vector2.LEFT, 0.0, Vector2.ZERO, 0.0, 1.0)   # dari depan (melaju ke kiri), handgun
	check("perisai menahan penuh peluru handgun", s.health.current == hp0)
	s.take_hit(100.0, Vector2.LEFT, 0.0, Vector2.ZERO, 0.85, 1.0)
	check("sniper menembus perisai (85%)", is_equal_approx(hp0 - s.health.current, 85.0) or s.dead)
	await cleanup()
	s = spawn("shield", 800)
	s.stun_left = 99.0
	await physics_frame
	s.facing = 1
	hp0 = s.health.current
	s.take_hit(40.0, Vector2.RIGHT, 0.0, Vector2.ZERO, 0.0, 1.0)   # dari belakang
	check("dari belakang damage penuh", is_equal_approx(hp0 - s.health.current, 40.0))
	s.on_knife_hit()
	s.on_knife_hit()
	check("2 tebasan pisau belum memecahkan perisai", s.shield_t == 0.0)
	s.on_knife_hit()
	check("3 tebasan pisau memecahkan perisai 4 detik", s.shield_t >= 3.9)
	hp0 = s.health.current
	s.take_hit(30.0, Vector2.LEFT, 0.0, Vector2.ZERO, 0.0, 1.0)
	check("perisai pecah -> damage depan penuh", is_equal_approx(hp0 - s.health.current, 30.0))
	await cleanup()

func test_spitter_hunter() -> void:
	print("--- Spitter & Hunter ---")
	await cleanup()
	reset_player()
	player.global_position = Vector2(470, 320)   # area terbuka tanpa platform di atasnya
	var sp = spawn("spitter", 330)
	sp.cd = 99.0
	sp.player = player
	await physics_frame
	sp.facing = 1
	sp._execute("spit")
	var pool := false
	for i in 40:
		await wait(0.1)
		for it in hz.items:
			if it["type"] == "fire" and absf(float(it["x"]) - player.global_position.x) < 120.0:
				pool = true
		if pool:
			break
	check("asam spitter mendarat dekat pemain jadi genangan", pool)
	await cleanup()
	reset_player()
	player.global_position = Vector2(500, 320)
	var h = spawn("hunter", 720)
	h.cd = 0.0
	var pounced := false
	for i in 40:
		await wait(0.1)
		if h.state == "pounce":
			pounced = true
			break
	check("hunter menerkam setelah telegraph", pounced)
	var landed := false
	for i in 20:
		await wait(0.1)
		if h.state != "pounce":
			landed = true
			break
	check("hunter mendarat setelah menerkam", landed)
	await cleanup()
	# hunter naik ke platform dengan terkaman tinggi
	reset_player()
	player.global_position = Vector2(220, 230)
	await wait(0.4)
	h = spawn("hunter", 400)
	h.cd = 0.0
	var up := false
	for i in 150:
		await wait(0.1)
		if h.global_position.y < 250.0:
			up = true
			break
	check("hunter mencapai pemain di platform atas", up)
	await cleanup()

func test_summoner() -> void:
	print("--- Summoner ---")
	await cleanup()
	reset_player()
	var s = spawn("summoner", 800)
	s.cd = 99.0
	s.player = player
	await physics_frame
	var got: Array = []
	s.summon_request.connect(func(id, n): got.append(id))
	s._execute("portal")
	check("portal terbuka", get_nodes_in_group("portals").size() == 1)
	var portal = get_nodes_in_group("portals")[0]
	portal.take_hit(40.0, Vector2.RIGHT)
	await wait(2.4)
	check("portal yang ditembak tidak memanggil drone", got.is_empty() and get_nodes_in_group("portals").size() == 0)
	s._execute("portal")
	await wait(2.3)
	check("portal yang dibiarkan memanggil drone", got.size() == 1 and got[0] == "flyer")
	s._execute("portal")
	s.health.take_damage(99999.0)
	await wait(0.2)
	check("portal hilang saat summoner mati", get_nodes_in_group("portals").size() == 0)
	await cleanup()

func test_berserker() -> void:
	print("--- Berserker ---")
	await cleanup()
	reset_player()
	var b = spawn("berserker", 800)
	b.cd = 99.0
	await physics_frame
	var base_speed: float = b.spd()
	b.stagger(1.0)
	check("sebelum mengamuk bisa terhuyung", b.stagger_left > 0.0)
	b.stagger_left = 0.0
	b.state = "idle"
	b.take_hit(50.0, Vector2.RIGHT)
	check("HP < 50% -> mengamuk", b.enraged)
	check("mengamuk: lebih cepat x1.7", is_equal_approx(b.spd(), base_speed * 1.7))
	b.stagger(2.0)
	b.stun(2.0)
	check("mengamuk: kebal terhuyung & stun", b.stagger_left == 0.0 and b.stun_left == 0.0)
	# combo dua tebasan
	b.state = "idle"
	b.facing = -1
	player.global_position = Vector2(780, 320)
	b.player = player
	b._execute("swing")
	check("mengamuk: tebasan kedua langsung menyusul", b.state == "windup" and b.attack_kind == "swing2")
	await cleanup()
