extends SceneTree
## Tes keseimbangan senjata (plan.md): pisau 1 musuh & jangkauan pendek, Pisau Vampir, shotgun tembus
## kroco tapi berhenti di boss, dorongan shotgun, kelemahan senjata, peluru umum/langka, peluru darurat,
## musuh bergerombol. Jalankan:
## Godot --headless --path . --script res://tests/weapons.gd

var BULLET

var fails := 0
var arena
var player
var waves
var bal
var pg
var GC

func check(name: String, cond: bool) -> void:
	print(("PASS  " if cond else "FAIL  ") + name)
	if not cond:
		fails += 1

func _initialize() -> void:
	root.get_node("Settings").save_path = "user://test_settings.cfg"
	pg = root.get_node("Progress")
	GC = root.get_node("GameConfig")
	BULLET = load("res://scripts/projectiles/bullet.gd")
	pg.save_path = "user://test_checkpoint.json"
	pg.new_game("normal")
	bal = root.get_node("Balance")
	arena = load("res://scenes/arena/arena.tscn").instantiate()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	player = arena.get_node("Player")
	waves = arena.waves
	await test_knife()
	await test_shotgun()
	await test_weakness()
	await test_ammo_rules()
	await test_emergency_ammo()
	await test_groups()
	pg.new_game("normal")
	pg.delete_checkpoint()
	DirAccess.remove_absolute("user://test_settings.cfg")
	print("SELESAI WEAPONS, gagal = %d" % fails)
	quit(1 if fails > 0 else 0)

# ---------------------------------------------------------------- bantuan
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
	for c in arena.get_children():
		if c.get_script() == BULLET or c.get("type") == "ammo":
			c.queue_free()
	waves.alive = 0
	waves.queue.clear()
	await physics_frame

func reset_player() -> void:
	player.health.max_health = 100.0
	player.health.current = 50.0
	player.health.dead = false
	player.health._invuln_left = 0.0
	player.global_position = Vector2(400, 320)
	player.velocity = Vector2.ZERO
	player.shield_up = false
	player.dashing = false
	player.facing = -1
	player._melee_cd = 0.0
	var w = player.weapons
	for id in w.ids:
		w.mags[id] = int(pg.effective(id).mag_size)
		w.reserves[id] = int(pg.effective(id).max_reserve)

func freeze(e) -> void:
	e.set_physics_process(false)
	e.cd = 99.0

func fire(weapon_id: String, from: Vector2, dir: Vector2) -> void:
	var s: Dictionary = pg.effective(weapon_id)
	var b = BULLET.new()
	arena.add_child(b)
	b.global_position = from
	b.weapon_id = weapon_id
	b.knock_cap = float(s.get("knock_cap", 0.0))
	b.pierce_boss = bool(s.get("pierce_boss", true))
	b.setup(dir, float(s.bullet_speed), float(s.damage), float(s["range"]), float(s.knockback), int(s.pierce),
		Color.WHITE, float(s.armor_pierce), float(s.crit_mult), 0.0)

func ammo_pickups() -> Array:
	var out := []
	for c in arena.get_children():
		if c.get("type") == "ammo" and not c.is_queued_for_deletion():
			out.append(c)
	return out

# ---------------------------------------------------------------- pisau
func test_knife() -> void:
	print("--- pisau: 1 musuh, jangkauan pendek ---")
	await cleanup()
	reset_player()
	var px: float = player.global_position.x
	check("jangkauan pisau diperpendek (< 44 px)", float(GC.PLAYER.melee_reach) < 44.0)
	# dua musuh berdempetan di depan: hanya yang terdekat kena
	var near = spawn("heavy", px - 32.0)
	var far = spawn("heavy", px - 44.0)
	await physics_frame
	freeze(near)
	freeze(far)
	var hn: float = near.health.current
	var hf: float = far.health.current
	player._do_melee()
	check("pisau mengenai musuh terdekat", near.health.current < hn)
	check("pisau TIDAK mengenai musuh kedua (hanya 1 musuh)", is_equal_approx(far.health.current, hf))
	await cleanup()
	# musuh di 60 px: dulu (44 px) masih kena, sekarang tidak
	reset_player()
	var e = spawn("basic", px - 60.0)
	await physics_frame
	freeze(e)
	var h0: float = e.health.current
	player._do_melee()
	check("musuh 60 px di depan tidak terjangkau pisau", is_equal_approx(e.health.current, h0))
	await cleanup()
	# Pisau Vampir: pemulihan naik karena sekarang hanya 1 musuh
	var pv: Dictionary = GC.PERKS.vampire_knife
	check("Pisau Vampir dinaikkan (3% / 6% saat terhuyung)", float(pv.value) >= 3.0 and float(pv.value_stagger) >= 6.0)
	reset_player()
	pg.perks = ["vampire_knife"]
	var v = spawn("heavy", px - 32.0)
	await physics_frame
	freeze(v)
	var hp0: float = player.health.current
	player._do_melee()
	check("Pisau Vampir memulihkan %d%% HP per tebasan" % int(pv.value), is_equal_approx(player.health.current - hp0, float(pv.value)))
	pg.perks = []
	await cleanup()

# ---------------------------------------------------------------- shotgun
func test_shotgun() -> void:
	print("--- shotgun: tembus kroco, berhenti di boss, dorongan kuat ---")
	await cleanup()
	reset_player()
	var a = spawn("heavy", 600.0)
	var b = spawn("heavy", 640.0)
	await physics_frame
	freeze(a)
	freeze(b)
	var ha: float = a.health.current
	var hb: float = b.health.current
	fire("shotgun", Vector2(700.0, 316.0 - 30.0), Vector2.LEFT)
	for i in 10:
		await physics_frame
	check("pelet shotgun mengenai kroco pertama", b.health.current < hb)
	check("pelet shotgun tembus ke kroco kedua", a.health.current < ha)
	await cleanup()
	# boss menahan pelet: kroco di belakang boss tidak kena
	var boss = spawn("warden", 620.0)
	var behind = spawn("heavy", 560.0)
	await physics_frame
	freeze(boss)
	freeze(behind)
	boss._invuln = 0.0
	var hbe: float = behind.health.current
	var hbo: float = boss.health.current
	fire("shotgun", Vector2(720.0, 316.0 - 40.0), Vector2.LEFT)
	for i in 12:
		await physics_frame
	check("pelet mengenai boss", boss.health.current < hbo)
	check("pelet shotgun berhenti di boss (tidak tembus)", is_equal_approx(behind.health.current, hbe))
	await cleanup()
	# sniper tetap tembus boss seperti dulu
	boss = spawn("warden", 620.0)
	behind = spawn("heavy", 560.0)
	await physics_frame
	freeze(boss)
	freeze(behind)
	boss._invuln = 0.0
	hbe = behind.health.current
	fire("sniper", Vector2(720.0, 316.0 - 40.0), Vector2.LEFT)
	for i in 6:
		await physics_frame
	check("sniper tetap tembus boss (tidak berubah)", behind.health.current < hbe)
	await cleanup()
	# dorongan: 8 pelet shotgun bisa melewati batas 220, senjata lain tidak
	var e = spawn("basic", 600.0)
	await physics_frame
	freeze(e)
	var sg: Dictionary = pg.effective("shotgun")
	for i in 8:
		e.prepare_bullet_hit("shotgun", float(sg.knock_cap))
		e.take_hit(0.01, Vector2.LEFT, float(sg.knockback))
	check("dorongan shotgun lebih jauh dari batas biasa (> 220)", absf(e._knock_x) > 220.0 and absf(e._knock_x) <= float(sg.knock_cap))
	e._knock_x = 0.0
	for i in 8:
		e.take_hit(0.01, Vector2.LEFT, 60.0)
	check("tanpa shotgun batas dorongan tetap 220", absf(e._knock_x) <= 220.0)
	var boss2 = spawn("warden", 900.0)
	await physics_frame
	freeze(boss2)
	boss2._invuln = 0.0
	for i in 8:
		boss2.prepare_bullet_hit("shotgun", float(sg.knock_cap))
		boss2.take_hit(0.01, Vector2.LEFT, float(sg.knockback))
	check("boss tidak terdorong shotgun", is_zero_approx(boss2._knock_x))
	await cleanup()

# ---------------------------------------------------------------- kelemahan
func test_weakness() -> void:
	print("--- kelemahan senjata ---")
	await cleanup()
	var W: Dictionary = GC.WEAKNESS
	var all_ok := true
	for id in W.enemies:
		if not GC.ENEMIES.has(id) or not GC.WEAPONS.has(String(W.enemies[id])):
			all_ok = false
	check("setiap kelemahan menunjuk musuh & senjata yang ada", all_ok)
	var covered := true
	for id in ["basic", "ranged", "armored", "fast", "heavy", "flyer", "bloater", "phantom", "medic",
			"splitter", "shield", "spitter", "hunter", "summoner", "berserker", "crawler"]:
		if not W.enemies.has(id):
			covered = false
	check("semua jenis kroco punya senjata yang tepat", covered)
	var e = spawn("heavy", 600.0)
	await physics_frame
	check("heavy: sniper = senjata tepat (x%.2f)" % float(W.mult.sniper), is_equal_approx(e.weapon_weak_mult("sniper"), float(W.mult.sniper)))
	check("heavy: handgun bukan kelemahannya (x1)", is_equal_approx(e.weapon_weak_mult("handgun"), 1.0))
	var f = spawn("fast", 700.0)
	check("fast: TMP = senjata tepat", f.weapon_weak_mult("tmp") > 1.0)
	var c = spawn("crawler", 750.0)
	check("crawler: shotgun = senjata tepat", c.weapon_weak_mult("shotgun") > 1.0)
	var bs = spawn("basic", 800.0)
	check("basic: handgun = senjata tepat", bs.weapon_weak_mult("handgun") > 1.0)
	var boss = spawn("warden", 1000.0)
	var none := true
	for wid in GC.WEAPONS:
		if not is_equal_approx(boss.weapon_weak_mult(wid), 1.0):
			none = false
	check("boss tidak punya kelemahan senjata", none)
	await cleanup()
	# damage nyata lewat peluru: handgun ke basic x1,25
	var t = spawn("heavy", 600.0)
	await physics_frame
	freeze(t)
	var h0: float = t.health.current
	fire("sniper", Vector2(700.0, 316.0 - 30.0), Vector2.LEFT)
	for i in 6:
		await physics_frame
	var want: float = float(pg.effective("sniper").damage) * float(W.mult.sniper)
	check("peluru sniper ke heavy: damage x%.2f (%.0f)" % [float(W.mult.sniper), want], is_equal_approx(h0 - t.health.current, want))
	await cleanup()

# ---------------------------------------------------------------- peluru
func test_ammo_rules() -> void:
	print("--- peluru umum & langka ---")
	await cleanup()
	reset_player()
	var D: Dictionary = GC.DIFFICULTY
	pg.difficulty = "easy"
	var ce: float = bal.ammo_drop_chance(false)
	pg.difficulty = "hard"
	var ch: float = bal.ammo_drop_chance(false)
	pg.difficulty = "normal"
	var cn: float = bal.ammo_drop_chance(false)
	check("peluang drop: easy > normal > hardcore", ce > cn and cn > ch)
	check("peluang drop normal dikurangi (< 30%)", cn < 0.30)
	check("Easy tetap paling royal", float(D.easy.ammo_bonus) > 0.0)
	check("shotgun & sniper = peluru langka", bool(GC.WEAPONS.shotgun.get("rare", false)) and bool(GC.WEAPONS.sniper.get("rare", false)))
	# boss ganti fase: 1 kotak biasa + 1 kotak peluru langka
	var before := ammo_pickups().size()
	waves.drop_ammo_near(Vector2(600.0, 316.0))
	var picks := ammo_pickups()
	var rare := 0
	for p in picks:
		if p.weapon == "shotgun" or p.weapon == "sniper":
			rare += 1
	check("boss ganti fase menjatuhkan 2 kotak, minimal 1 peluru langka", picks.size() - before == 2 and rare >= 1)
	await cleanup()
	# musuh besar kadang menjatuhkan peluru langka (di luar drop biasa)
	waves.wave = 10
	var rare_drops := 0
	for i in 100:
		var h = spawn("heavy", 800.0)
		h.died.connect(waves._on_died)
		waves.alive += 1
		h.health.take_damage(999999.0)
	await physics_frame
	for p in ammo_pickups():
		if p.weapon == "shotgun" or p.weapon == "sniper":
			rare_drops += 1
	print("peluru langka dari 100 heavy: ", rare_drops)
	check("musuh besar menjatuhkan peluru langka (sekitar 35%)", rare_drops >= 20)
	await cleanup()
	var basic_rare := 0
	for i in 100:
		var b = spawn("basic", 800.0)
		b.died.connect(waves._on_died)
		waves.alive += 1
		b.health.take_damage(999999.0)
	await physics_frame
	for p in ammo_pickups():
		if p.weapon == "shotgun" or p.weapon == "sniper":
			basic_rare += 1
	print("peluru langka dari 100 basic: ", basic_rare, " (dari ", ammo_pickups().size(), " kotak)")
	check("kroco kecil jarang menjatuhkan peluru langka", basic_rare < rare_drops)
	await cleanup()
	# kill pisau TIDAK lagi pasti menjatuhkan amunisi (selama masih ada peluru)
	reset_player()
	var no_drop := 0
	for i in 30:
		waves._no_ammo_kills = 0
		var k = spawn("basic", player.global_position.x - 30.0)
		k.died.connect(waves._on_died)
		waves.alive += 1
		await physics_frame
		freeze(k)
		var n0 := ammo_pickups().size()
		player._melee_cd = 0.0
		k.health.current = 1.0
		player._do_melee()
		await physics_frame
		if ammo_pickups().size() == n0:
			no_drop += 1
		await cleanup()
		reset_player()
	print("kill pisau tanpa drop (masih punya peluru): ", no_drop, "/30")
	check("masih punya peluru: kill pisau tidak selalu menjatuhkan amunisi", no_drop > 0)

func test_emergency_ammo() -> void:
	print("--- peluru darurat ---")
	await cleanup()
	reset_player()
	var w = player.weapons
	waves.phase = "fighting"
	waves.boss_alive = false
	waves._emergency_t = 0.0
	waves._update_emergency_ammo(30.0)
	check("masih ada peluru: tidak ada peluru darurat", ammo_pickups().is_empty())
	for id in w.ids:
		w.mags[id] = 0
		w.reserves[id] = 0
	waves._emergency_t = 0.0
	waves._update_emergency_ammo(float(GC.WAVE.emergency_ammo_wave) - 1.0)
	check("semua kosong (wave biasa): belum muncul sebelum %ds" % int(GC.WAVE.emergency_ammo_wave), ammo_pickups().is_empty())
	waves._update_emergency_ammo(1.5)
	var picks := ammo_pickups()
	check("semua kosong: sekotak amunisi handgun muncul di lantai", picks.size() == 1 and picks[0].weapon == "handgun")
	if picks.size() == 1:
		check("peluru darurat tidak jatuh di kaki pemain (harus diambil)", absf(picks[0].global_position.x - player.global_position.x) >= 150.0)
	waves._update_emergency_ammo(60.0)
	check("hanya 1 kotak darurat sekaligus", ammo_pickups().size() == 1)
	await cleanup()
	# boss fight: lebih cepat
	reset_player()
	for id in w.ids:
		w.mags[id] = 0
		w.reserves[id] = 0
	waves.phase = "fighting"
	waves.boss_alive = true
	waves._emergency_t = 0.0
	var n_before := ammo_pickups().size()
	waves._update_emergency_ammo(float(GC.WAVE.emergency_ammo_boss) + 0.1)
	check("boss fight + semua kosong: peluru darurat muncul dalam %ds" % int(GC.WAVE.emergency_ammo_boss), ammo_pickups().size() == n_before + 1)
	var p = ammo_pickups()[0] if ammo_pickups().size() > 0 else null
	if p:
		player.collect("ammo", "handgun")
	check("peluru darurat bisa diambil (handgun terisi)", int(w.reserves["handgun"]) > 0)
	waves.boss_alive = false
	# kill pisau saat semua kosong: pasti menjatuhkan amunisi
	await cleanup()
	reset_player()
	for id in w.ids:
		w.mags[id] = 0
		w.reserves[id] = 0
	var all_drop := true
	for i in 10:
		waves._no_ammo_kills = 0
		var k = spawn("basic", player.global_position.x - 30.0)
		k.died.connect(waves._on_died)
		waves.alive += 1
		await physics_frame
		freeze(k)
		var n0 := ammo_pickups().size()
		k.health.current = 1.0
		player._melee_cd = 0.0
		player._do_melee()
		await physics_frame
		if ammo_pickups().size() <= n0:
			all_drop = false
		for c in ammo_pickups():
			c.queue_free()
		await physics_frame
	check("semua kosong: kill pisau selalu menjatuhkan amunisi", all_drop)
	waves.phase = "intermission"
	await cleanup()

# ---------------------------------------------------------------- gerombolan
func test_groups() -> void:
	print("--- musuh datang campur: satu-satu & bergerombol ---")
	await cleanup()
	reset_player()
	waves.wave = 12
	var singles := 0
	var groups := 0
	var total := 0
	var max_group := 0
	for i in 60:
		waves.queue.clear()
		for j in 10:
			waves.queue.append("basic")
		waves.alive = 0
		waves._spawn_next()
		var n: int = 10 - waves.queue.size()
		total += n
		max_group = maxi(max_group, n)
		if n == 1:
			singles += 1
		elif n >= int(GC.WAVE.group_min):
			groups += 1
		for e in get_nodes_in_group("enemies"):
			e.queue_free()
		await physics_frame
	print("dari 60 spawn: %d satu-satu, %d gerombolan (maks %d musuh)" % [singles, groups, max_group])
	check("kadang satu-satu", singles > 0)
	check("kadang bergerombol", groups > 0)
	check("gerombolan tidak lebih dari group_max", max_group <= int(GC.WAVE.group_max))
	# jumlah musuh per wave tetap sama: gerombolan hanya memakai antrean yang ada
	waves.queue.clear()
	for j in 2:
		waves.queue.append("basic")
	waves.alive = 0
	for i in 5:
		if not waves.queue.is_empty():
			waves._spawn_next()
	check("gerombolan tidak menambah musuh (antrean 2 = 2 musuh)", get_nodes_in_group("enemies").size() == 2 and waves.queue.is_empty())
	await cleanup()
	# batas musuh hidup bersamaan tetap dihormati
	waves.queue.clear()
	for j in 20:
		waves.queue.append("basic")
	var cap: int = bal.max_alive(waves.wave)
	waves.alive = cap - 2
	for i in 20:
		if not waves.queue.is_empty() and waves.alive < cap:   # sama seperti loop spawn sungguhan
			waves._spawn_next()
	check("gerombolan tidak melewati batas musuh hidup", waves.alive <= cap)
	# boss tidak ikut gerombolan
	await cleanup()
	waves.queue.clear()
	waves.queue.append("warden")
	for j in 6:
		waves.queue.append("basic")
	waves.alive = 0
	waves._spawn_next()
	check("boss muncul sendirian (tidak ikut gerombolan)", waves.queue.size() == 6)
	waves.boss_alive = false
	waves.phase = "intermission"
	await cleanup()
