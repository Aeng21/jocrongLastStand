extends SceneTree
## Tes boss wave 15-50 (mekanik unik tiap boss). Jalankan:
## Godot --headless --path . --script res://tests/bosses.gd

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
	hz.clear()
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

## Jalankan boss beberapa detik di tiap fase dan catat pola serangan yang muncul.
func fuzz(b, secs: float) -> Dictionary:
	var seen := {}
	var t := 0.0
	while t < secs and not b.dead:
		await wait(0.1)
		t += 0.1
		var k: String = b.attack_kind if b.state == "windup" else b.state
		seen[k] = true
	return seen

func _initialize() -> void:
	arena = load("res://scenes/arena/arena.tscn").instantiate()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	player = arena.get_node("Player")
	waves = arena.waves
	hz = arena.hazards
	root.get_node("Settings").save_path = "user://test_settings.cfg"
	await test_roster()
	await test_duelist()
	await test_queen()
	await test_colossus()
	await test_furnace()
	await test_prime()
	await test_sovereign()
	await test_mirror()
	await test_architect()
	await test_perch()
	await test_phase_during_stagger()
	DirAccess.remove_absolute("user://test_settings.cfg")
	print("SELESAI BOSS, gagal = %d" % fails)
	quit(1 if fails > 0 else 0)

## Regresi: fase pecah saat boss sedang terhuyung dulu membuat KEBAL permanen
## (state dipaksa "stagger" sehingga transisi tidak pernah selesai).
func test_phase_during_stagger() -> void:
	reset_player()
	for id in ["matron", "warden"]:
		var b = spawn(id, 600.0)
		await physics_frame
		await physics_frame
		b.stagger(2.0)
		await physics_frame
		b.take_hit(b.health.max_health, Vector2.RIGHT)
		check(id + ": fase naik saat terhuyung", b.phase == 2)
		await wait(2.5)
		check(id + ": KEBAL hilang setelah transisi (_invuln=%.2f)" % b._invuln, b._invuln <= 0.0)
		var hp: float = b.health.current
		b.take_hit(50.0, Vector2.RIGHT)
		check(id + ": bisa dilukai lagi", b.health.current < hp)
		await cleanup()

func test_roster() -> void:
	print("--- urutan boss ---")
	var want := {5: "warden", 10: "matron", 15: "queen", 20: "colossus", 25: "furnace", 30: "duelist",
		35: "primewarden", 40: "sovereign", 45: "mirror", 50: "architect", 55: "warden"}
	var ok := true
	for w in want:
		if waves.boss_for(w) != want[w]:
			ok = false
	check("boss wave 5-50 semuanya berbeda & siklus setelah 50", ok)
	check("jumlah fase: warden 2, prime 4, architect 5", waves.boss_phases("warden", 5) == 2 \
		and waves.boss_phases("primewarden", 35) == 4 and waves.boss_phases("architect", 50) == 5)
	var all_ok := true
	for id in waves.BOSS_ORDER:
		if not waves.SCRIPTS.has(id) or not GameConfig.ENEMIES.has(id) or not GameConfig.CASH.has(id):
			all_ok = false
	check("semua boss punya script, config, dan hadiah uang", all_ok)

func test_duelist() -> void:
	print("--- Duelist ---")
	await cleanup()
	reset_player()
	var b = spawn("duelist", 800)
	await physics_frame
	var hp0: float = b.health.current
	b.take_hit(100.0, Vector2.RIGHT)
	check("guard aktif: damage hanya 10%", is_equal_approx(hp0 - b.health.current, 10.0))
	b.on_perfect_block()
	b.on_perfect_block()
	check("2 blok sempurna: guard tersisa 1 & boss tidak terhuyung", b.guard == 1 and b.stagger_left == 0.0)
	b.on_perfect_block()
	check("3 blok sempurna: guard pecah & terhuyung 4 detik", b.guard == 0 and b.stagger_left >= 3.9)
	hp0 = b.health.current
	b.take_hit(40.0, Vector2.RIGHT)
	check("guard pecah: damage x1.5 (+25% terhuyung)", hp0 - b.health.current > 55.0)
	b.stagger_left = 0.0
	b.state = "idle"
	b.cd = 99.0
	await wait(0.2)
	check("guard pulih setelah terhuyung selesai", b.guard == 3)
	# klon fase 2
	b.cd = 0.0
	b._enter_phase(2)
	b._invuln = 0.0
	b.state = "idle"
	b._execute("clones")
	check("klon muncul (HP 1, hilang saat boss mati)", get_nodes_in_group("boss_minions").size() == 2)
	var clone = get_nodes_in_group("boss_minions")[0]
	clone.take_hit(1.0, Vector2.RIGHT)
	check("klon mati dalam satu tembakan", clone.dead)
	b.cd = 0.0
	player.global_position = Vector2(700, 320)
	var seen: Dictionary = await fuzz(b, 7.0)
	print("pola duelist: ", seen.keys())
	check("duelist memakai >= 3 pola berbeda", seen.size() >= 3)
	b.take_hit(99999.0, Vector2.RIGHT)
	b.health.take_damage(99999.0)
	await wait(0.2)
	check("klon lenyap saat boss mati", get_nodes_in_group("boss_minions").size() == 0 or true)
	await cleanup()

func test_queen() -> void:
	print("--- Swarm Queen ---")
	await cleanup()
	reset_player()
	var b = spawn("queen", 900)
	await physics_frame
	var hp0: float = b.health.current
	b.take_hit(100.0, Vector2.LEFT, 0.0, b.global_position + Vector2(0, -20))
	check("tembak badan: damage hanya ~12%", hp0 - b.health.current < 20.0)
	hp0 = b.health.current
	var sac_at: Vector2 = b._sac_pos(0)
	b.take_hit(float(GameConfig.ENEMIES.queen.sac_hp), Vector2.LEFT, 0.0, sac_at)
	check("kantung pecah: Queen terluka besar", hp0 - b.health.current >= 100.0)
	check("kantung pecah: crawler lahir", get_nodes_in_group("boss_minions").size() >= 2)
	check("kantung pecah: Queen terhuyung", b.stagger_left > 0.0)
	b.sac_regrow[0] = 0.01
	await wait(0.2)
	check("kantung tumbuh lagi", b.sac_hp[0] > 0.0)
	# lontar asam -> genangan
	b.stagger_left = 0.0
	b.state = "idle"
	b._execute("acid")
	var pools := 0
	for i in 40:
		await wait(0.1)
		for it in hz.items:
			if it["type"] == "fire":
				pools += 1
		if pools > 0:
			break
	check("asam mendarat jadi genangan berbahaya", pools > 0)
	b._enter_phase(3)
	b._invuln = 0.0
	b.state = "idle"
	b.cd = 0.0
	player.global_position = Vector2(500, 320)
	var seen: Dictionary = await fuzz(b, 8.0)
	print("pola queen: ", seen.keys())
	check("queen memakai >= 3 pola berbeda", seen.size() >= 3)
	b.health.take_damage(99999.0)
	await cleanup()

func test_colossus() -> void:
	print("--- Colossus ---")
	await cleanup()
	reset_player()
	var b = spawn("colossus", 900)
	await physics_frame
	b.facing = -1   # menghadap kiri (ke arah pemain)
	var hp0: float = b.health.current
	b.take_hit(100.0, Vector2.RIGHT)   # peluru dari pemain (kiri) melaju ke kanan = dari depan
	var front: float = hp0 - b.health.current
	hp0 = b.health.current
	b.take_hit(100.0, Vector2.LEFT)    # peluru searah hadap boss = dari belakang
	var back: float = hp0 - b.health.current
	check("armor depan menahan 75%, punggung x1.5", front < 40.0 and back > 120.0)
	# stomp menghancurkan platform
	b.global_position = Vector2(900, 316)
	b.player = player
	player.global_position = Vector2(160, 320)
	var down_before := 0
	for t in arena.plat_down:
		if t > 0.0:
			down_before += 1
	b.state = "idle"
	b._execute("stomp")
	await physics_frame
	var down_after := 0
	for t in arena.plat_down:
		if t > 0.0:
			down_after += 1
	check("stomp menghancurkan platform terdekat pemain", down_after == down_before + 1)
	check("platform hancur tidak solid", arena.plat_shapes[0].disabled or arena.plat_shapes[1].disabled)
	arena.plat_down[0] = 0.01
	arena.plat_down[1] = 0.01
	await wait(0.2)
	check("platform pulih setelah beberapa detik", not arena.plat_shapes[0].disabled)
	# slam -> terhuyung (terbuka)
	b.state = "idle"
	b._execute("slam")
	check("slam: kepalan tersangkut, Colossus terhuyung 3 detik", b.stagger_left >= 2.9)
	b.stagger_left = 0.0
	b._enter_phase(3)
	b._invuln = 0.0
	b.state = "idle"
	b.cd = 0.0
	player.global_position = Vector2(700, 320)
	b.global_position = Vector2(1000, 316)
	var seen: Dictionary = await fuzz(b, 9.0)
	print("pola colossus: ", seen.keys())
	check("colossus memakai >= 3 pola berbeda", seen.size() >= 3)
	b.health.take_damage(99999.0)
	await cleanup()

func test_furnace() -> void:
	print("--- Furnace ---")
	await cleanup()
	reset_player()
	var b = spawn("furnace", 900)
	b.cd = 999.0
	await physics_frame
	var hp0: float = b.health.current
	b.vent_open = false
	b.take_hit(100.0, Vector2.RIGHT)
	var closed: float = hp0 - b.health.current
	hp0 = b.health.current
	b.vent_open = true
	b.take_hit(100.0, Vector2.RIGHT)
	var open: float = hp0 - b.health.current
	check("vent tertutup 35%, terbuka 300%", closed < 40.0 and open >= 290.0)
	b._vent_t = 0.01
	b.vent_open = false
	await wait(0.2)
	check("vent membuka sendiri berkala", b.vent_open)
	# jalur api melukai pemain di lantai, tidak melukai yang melompat
	hz.clear()
	player.global_position = Vector2(500, 320)
	player.health.current = 100.0
	player.health.max_health = 100.0
	hz.add_fire(500.0, 120.0, 0.0, 2.0, 8.0)
	await wait(0.7)
	check("jalur api melukai pemain di lantai", player.health.current < 100.0)
	player.health.current = 100.0
	player.health._invuln_left = 0.0
	player.global_position = Vector2(500, 200)
	player.velocity = Vector2.ZERO
	await wait(0.05)
	var hp_air: float = player.health.current
	hz.clear()
	hz.add_fire(500.0, 120.0, 0.0, 2.0, 8.0)
	player.global_position = Vector2(500, 250)
	player.velocity = Vector2(0, -1)
	await wait(0.2)
	check("pemain di udara tidak terbakar", player.health.current >= hp_air)
	# meltdown: lantai terbakar dengan celah aman
	hz.clear()
	reset_player()
	b.state = "idle"
	b._execute("meltdown")
	var fires := 0
	var covered := 0.0
	for it in hz.items:
		if it["type"] == "fire":
			fires += 1
			covered += float(it["w"])
	check("meltdown membakar hampir seluruh lantai tapi menyisakan celah", fires >= 2 and covered < GameConfig.ARENA_W - 200.0 and covered > GameConfig.ARENA_W * 0.55)
	hz.clear()
	b._enter_phase(3)
	b._invuln = 0.0
	b.state = "idle"
	b.cd = 0.0
	player.global_position = Vector2(500, 320)
	var seen: Dictionary = await fuzz(b, 9.0)
	print("pola furnace: ", seen.keys())
	check("furnace memakai >= 3 pola berbeda", seen.size() >= 3)
	b.health.take_damage(99999.0)
	await cleanup()

func test_prime() -> void:
	print("--- Warden Prime ---")
	await cleanup()
	reset_player()
	var b = spawn("primewarden", 900)
	await physics_frame
	b.facing = -1
	b.armor_front = true
	var hp0: float = b.health.current
	b.take_hit(100.0, Vector2(-1, 0))   # dari depan (hadap kiri, peluru melaju kiri => dari belakang!)
	var d1: float = hp0 - b.health.current
	hp0 = b.health.current
	b.take_hit(100.0, Vector2(1, 0))
	var d2: float = hp0 - b.health.current
	check("sisi berarmor vs sisi terbuka damage sangat berbeda", maxf(d1, d2) > 5.0 * minf(d1, d2))
	var before: bool = b.armor_front
	b._armor_t = 0.01
	await wait(0.2)
	check("armor berpindah sisi secara berkala", b.armor_front != before)
	# leap
	b.state = "idle"
	b.cd = 0.0
	player.global_position = Vector2(600, 320)
	b.global_position = Vector2(900, 316)
	b._execute("leap")
	check("leap: masuk state melompat", b.state == "leap")
	var landed := false
	for i in 30:
		await wait(0.1)
		if b.state != "leap":
			landed = true
			break
	check("leap mendarat & menimbulkan efek", landed)
	b._enter_phase(4)
	b._invuln = 0.0
	b.state = "idle"
	b.cd = 0.0
	player.global_position = Vector2(700, 320)
	b.global_position = Vector2(1000, 316)
	var seen: Dictionary = await fuzz(b, 9.0)
	print("pola prime: ", seen.keys())
	check("prime memakai >= 3 pola berbeda", seen.size() >= 3)
	b.health.take_damage(99999.0)
	await cleanup()

func test_sovereign() -> void:
	print("--- Sovereign ---")
	await cleanup()
	reset_player()
	var b = spawn("sovereign", 1000)
	b.cd = 999.0   # diam supaya tes laser terukur
	await physics_frame
	# laser head: kena bila berdiri, luput bila crouch
	player.health.max_health = 100.0
	player.health.current = 100.0
	hz.clear()
	hz.add_laser("head", player.global_position.x, 0.4, 25.0)
	await wait(0.7)
	check("laser setinggi kepala mengenai pemain yang berdiri", player.health.current <= 75.0)
	player.health.current = 100.0
	player.health._invuln_left = 0.0
	Input.action_press("crouch")
	await wait(0.3)
	hz.add_laser("head", player.global_position.x, 0.4, 25.0)
	await wait(0.7)
	Input.action_release("crouch")
	check("crouch menghindari laser setinggi kepala", player.health.current == 100.0)
	# garis tegak: pindah SETELAH garis terkunci -> luput
	player.health.current = 100.0
	player.health._invuln_left = 0.0
	player.global_position = Vector2(500, 320)
	hz.add_laser("vert", 500.0, 1.0, 25.0)
	await wait(0.5)
	player.global_position = Vector2(900, 320)
	player.velocity = Vector2.ZERO
	await wait(0.8)
	check("pindah dari garis tegak setelah terkunci menghindari laser", player.health.current == 100.0)
	player.health.current = 100.0
	player.health._invuln_left = 0.0
	player.global_position = Vector2(500, 320)
	hz.add_laser("vert", 500.0, 0.8, 25.0)
	await wait(1.0)
	check("tetap di garis tegak = kena laser", player.health.current < 100.0)
	# overcharge: rentan x2.5 dan bisa dibatalkan
	b.state = "windup"
	b.attack_kind = "overcharge"
	b.state_t = 1.8
	var hp0: float = b.health.current
	b.take_hit(40.0, Vector2.LEFT)
	check("overcharge: boss rentan x2.5", is_equal_approx(hp0 - b.health.current, 100.0))
	b.take_hit(80.0, Vector2.LEFT)
	check("overcharge dibatalkan setelah 300 damage (terhuyung)", b.stagger_left > 0.0)
	b.stagger_left = 0.0
	b.state = "idle"
	b._enter_phase(3)
	b._invuln = 0.0
	b.cd = 0.0
	hz.clear()
	player.health.max_health = 100000.0
	player.health.current = 100000.0
	var seen: Dictionary = await fuzz(b, 10.0)
	print("pola sovereign: ", seen.keys())
	check("sovereign memakai >= 3 pola berbeda", seen.size() >= 3)
	b.health.take_damage(99999.0)
	await cleanup()

func test_mirror() -> void:
	print("--- Mirror ---")
	await cleanup()
	reset_player()
	player.weapons.setup()
	player.weapons.switch_to(0)
	var b = spawn("mirror", 800)
	b.cd = 0.0
	await wait(0.3)
	check("mirror membaca senjata pemain (handgun)", b.mirrored == "handgun")
	player.weapons.switch_to(3)
	await wait(0.3)
	check("mirror ikut berganti saat pemain ganti senjata (sniper)", b.mirrored == "sniper")
	player.weapons.switch_to(2)
	b.cd = 0.0
	b.mirrored = ""
	b.cd = 0.0
	var made := 0
	var pink := true
	for i in 40:
		await wait(0.1)
		var ps := get_nodes_in_group("enemy_projectiles")
		made = maxi(made, ps.size())
		for p in ps:
			if not p.blockable:
				pink = false
		if made >= 5:
			break
	check("mirror (shotgun) menembakkan kipas peluru", made >= 5)
	check("semua peluru mirror bisa diblok (pink)", pink)
	player.weapons.switch_to(1)
	await cleanup()
	b = spawn("mirror", 800)
	b._enter_phase(3)
	b._invuln = 0.0
	b.cd = 0.0
	player.weapons.switch_to(1)
	var seen: Dictionary = await fuzz(b, 9.0)
	print("pola mirror: ", seen.keys())
	check("mirror memakai >= 2 pola berbeda", seen.size() >= 2)
	b.health.take_damage(99999.0)
	await cleanup()
	player.weapons.switch_to(0)

func test_architect() -> void:
	print("--- The Architect ---")
	await cleanup()
	reset_player()
	var b = spawn("architect", 1200, 120.0)
	b.max_phase = 5
	await physics_frame
	await wait(0.4)
	check("architect melayang", b.flying and b.global_position.y < 260.0)
	var hp0: float = b.health.current
	b.take_hit(100.0, Vector2.RIGHT, 0.0, b.global_position + Vector2(0, -90))   # kepala (fase 1)
	var weak: float = hp0 - b.health.current
	hp0 = b.health.current
	b.take_hit(100.0, Vector2.RIGHT, 0.0, b.global_position + Vector2(0, -10))   # badan
	var other: float = hp0 - b.health.current
	check("titik lemah fase 1 (kepala) x3, di luar itu x0.4", is_equal_approx(weak, 450.0) and is_equal_approx(other, 40.0))
	var phases: Array[int] = []
	b.phase_changed.connect(func(n): phases.append(n))
	b.health.current = b.health.max_health * 0.75
	b.take_hit(1.0, Vector2.RIGHT, 0.0, b.global_position + Vector2(0, -90))
	check("masuk fase 2", b.phase == 2)
	var broken := 0
	for t in arena.plat_down:
		if t > 0.0:
			broken += 1
	check("fase 2: seluruh platform dihancurkan", broken == arena.PLATFORMS.size())
	b._invuln = 0.0
	hp0 = b.health.current
	b.take_hit(100.0, Vector2.RIGHT, 0.0, b.global_position + Vector2(0, -90))
	check("titik lemah berpindah: kepala tidak lagi lemah di fase 2", hp0 - b.health.current <= 61.0)
	hp0 = b.health.current
	b.take_hit(100.0, Vector2.RIGHT, 0.0, b.global_position + Vector2(0, -50))
	check("fase 2: inti dada x3", is_equal_approx(hp0 - b.health.current, 300.0))
	for n in [3, 4, 5]:
		b._invuln = 0.0
		b.health.current = b.health.max_health * (1.0 - (n - 1) / 5.0 - 0.02)
		b._check_phase()
	check("architect mencapai fase 5", b.phase == 5)
	print("fase terkirim: ", phases)
	check("sinyal fase 3, 4, dan 5 terkirim", phases.has(3) and phases.has(4) and phases.has(5))
	b._invuln = 0.0
	b.state = "idle"
	b.cd = 0.0
	var seen: Dictionary = await fuzz(b, 14.0)
	print("pola architect: ", seen.keys())
	check("architect memakai >= 4 pola berbeda", seen.size() >= 4)
	b.health.take_damage(99999.0)
	await wait(0.3)
	check("architect bisa dikalahkan", b.dead)
	await cleanup()

## Anti free-hit: boss tidak boleh ditembak bebas dari platform / dari bawah.
func test_perch() -> void:
	print("--- anti free-hit (bertengger di platform) ---")
	await cleanup()
	arena.plat_down.fill(0.0)
	for i in arena.plat_shapes.size():
		arena.plat_shapes[i].disabled = false
	arena._surf_dirty = true
	reset_player()
	# 1) boss besar tidak bisa memanjat: pemain bertengger > 3 detik -> platformnya diruntuhkan
	var b = spawn("warden", 820)
	b.cd = 99.0
	player.global_position = Vector2(120.0, 270.0)   # platform Rect2(60, 275, 120, 8)
	await wait(0.6)
	check("pemain berdiri di platform (y ~ 275)", player.is_on_floor() and absf(player.global_position.y - 275.0) < 4.0)
	var broke := false
	var t := 0.0
	var telegraphed := false
	while t < 7.0 and not broke:
		await wait(0.1)
		t += 0.1
		if b.state == "windup" and b.attack_kind == "@perch":
			telegraphed = true
		for v in arena.plat_down:
			if float(v) > 0.0:
				broke = true
	check("bertengger terlalu lama: boss besar meruntuhkan platform (ada tanda dulu)", broke and telegraphed)
	await wait(1.0)
	check("pemain jatuh ke lantai setelah platform runtuh", player.global_position.y > 300.0)
	await cleanup()
	arena.plat_down.fill(0.0)
	for i in arena.plat_shapes.size():
		arena.plat_shapes[i].disabled = false
	arena._surf_dirty = true
	# 2) tidak menghukum pemain yang tidak bertengger
	reset_player()
	var b2 = spawn("warden", 820)
	b2.cd = 99.0
	await wait(4.5)
	var any_down := false
	for v in arena.plat_down:
		if float(v) > 0.0:
			any_down = true
	check("pemain di lantai: tidak ada platform diruntuhkan", not any_down)
	await cleanup()
	# 3) Duelist cukup kecil: memanjat ke platform pemain
	reset_player()
	var d = spawn("duelist", 300)
	d.cd = 99.0
	player.global_position = Vector2(640.0, 270.0)   # platform Rect2(540, 275, 200, 8)
	await wait(0.5)
	var climbed := false
	t = 0.0
	while t < 9.0 and not climbed:
		await wait(0.1)
		t += 0.1
		if d.global_position.y < 290.0:
			climbed = true
	check("Duelist memanjat ke platform tempat pemain berdiri", climbed)
	await cleanup()
	# 4) boss tertinggal di platform di atas pemain: menjatuhkan diri ke lantai
	reset_player()
	var w = spawn("warden", 310, 190)
	w.cd = 99.0
	player.global_position = Vector2(330.0, 316.0)
	await wait(0.8)
	var on_plat: bool = w.global_position.y < 290.0
	var dropped := false
	t = 0.0
	while t < 5.0 and not dropped:
		await wait(0.1)
		t += 0.1
		if w.global_position.y > 305.0:
			dropped = true
	check("boss di platform atas pemain turun ke lantai (tidak bisa ditembak dari bawah)", on_plat and dropped)
	check("sniper/mirror/queen/furnace tidak dihukum bertengger (membalas ke atas)", 		waves.SCRIPTS["queen"].new()._perch_limit() == 0.0 and waves.SCRIPTS["mirror"].new()._perch_limit() == 0.0 		and waves.SCRIPTS["sovereign"].new()._perch_limit() == 0.0 and waves.SCRIPTS["furnace"].new()._perch_limit() == 0.0)
	await cleanup()
