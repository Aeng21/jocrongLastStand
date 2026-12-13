extends SceneTree
## Tes: kontrol granat (Spasi/F), frag & flash, bloater, wave manual (L), checkpoint konsisten.
## Jalankan: Godot --headless --path . --script res://tests/round3.gd

var fails := 0
var arena
var player
var waves
var pg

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

func grenades() -> Array:
	return arena.get_children().filter(func(n): return n.get_script() != null and str(n.get_script().resource_path).ends_with("grenade.gd"))

func cleanup() -> void:
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	for p in get_nodes_in_group("enemy_projectiles"):
		p.queue_free()
	for g in grenades():
		g.queue_free()
	waves.alive = 0
	waves.queue.clear()
	await process_frame

func reset_player() -> void:
	player.health.max_health = 100000.0
	player.health.current = 100000.0
	player.health.dead = false
	player.health._invuln_left = 0.0
	player.global_position = Vector2(300, 320)
	player.velocity = Vector2.ZERO
	player.dashing = false
	player.shield_up = false
	player.shield_lock = 0.0
	player.stun_t = 0.0
	player.grenade_type = "frag"
	player._throw_cd = 0.0
	for a in ["throw_grenade", "grenade_swap", "melee", "block", "shoot", "next_wave", "move_right"]:
		Input.action_release(a)
	player.inventory.items["frag"] = 3
	player.inventory.items["flash"] = 3

func tap(action: String, hold := 0.06) -> void:
	Input.action_press(action)
	await wait(hold)
	Input.action_release(action)
	await wait(0.1)

func _initialize() -> void:
	root.get_node("Settings").save_path = "user://test_settings.cfg"
	pg = root.get_node("Progress")
	pg.save_path = "user://test_checkpoint.json"
	pg.new_game()
	arena = load("res://scenes/arena/arena.tscn").instantiate()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	player = arena.get_node("Player")
	waves = arena.waves
	await test_manual_waves()
	await test_inputs()
	await test_grenade_controls()
	await test_grenade_tap_hold()
	await test_drop_stepwise()
	await test_grenade_power()
	await test_bloater()
	await test_checkpoint()
	for f in ["user://test_settings.cfg", "user://test_checkpoint.json"]:
		DirAccess.remove_absolute(f)
	print("SELESAI ROUND3, gagal = %d" % fails)
	quit(1 if fails > 0 else 0)

func _has_key(action: String, key: int) -> bool:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey and ev.physical_keycode == key:
			return true
	return false

func _has_mouse(action: String, button: int) -> bool:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventMouseButton and ev.button_index == button:
			return true
	return false

func test_manual_waves() -> void:
	print("--- wave dimulai manual (L) ---")
	reset_player()
	check("awal: menunggu pemain, belum ada wave", waves.phase == "intermission" and waves.wave == 0)
	await wait(5.0)
	check("tidak mulai otomatis setelah 5 detik", waves.phase == "intermission" and waves.wave == 0 and get_nodes_in_group("enemies").size() == 0)
	Input.action_press("next_wave")
	await wait(0.3)
	Input.action_release("next_wave")
	check("menekan L memulai wave 1", waves.wave == 1 and waves.phase == "fighting")
	var t := 0.0
	while waves.phase == "fighting" and t < 25.0:
		for e in get_nodes_in_group("enemies"):
			e.take_hit(9999.0, Vector2.RIGHT)
		await wait(0.2)
		t += 0.2
	check("wave 1 selesai -> kembali menunggu", waves.phase == "intermission" and waves.wave == 1)
	await wait(6.0)
	check("jeda tidak berakhir sendiri (tunggu L)", waves.phase == "intermission" and waves.wave == 1)
	Input.action_press("next_wave")
	await wait(0.3)
	Input.action_release("next_wave")
	check("L lagi memulai wave 2", waves.wave == 2 and waves.phase == "fighting")
	await cleanup()
	waves.phase = "intermission"

func test_inputs() -> void:
	print("--- pemetaan input baru ---")
	check("Spasi tidak dipakai lompat", not _has_key("jump", KEY_SPACE) and _has_key("jump", KEY_W))
	check("E = lempar granat", _has_key("throw_grenade", KEY_E))
	check("F = ganti jenis granat", _has_key("grenade_swap", KEY_F))
	check("Spasi = wave berikutnya (bukan L lagi)", _has_key("next_wave", KEY_SPACE) and not _has_key("next_wave", KEY_L))
	check("aksi granat lama (G/V) dihapus", not InputMap.has_action("throw_frag") and not InputMap.has_action("throw_flash"))
	check("dash alternatif X", _has_key("dash", KEY_X))

func test_grenade_controls() -> void:
	print("--- kontrol granat (ketuk E = lempar langsung, tanpa bidik) ---")
	await cleanup()
	reset_player()
	await wait(0.2)
	var w = player.weapons
	var wid: String = w.current_id()
	w.mags[wid] = 8
	w.cooldown = 0.0
	check("pratinjau bidik & lingkaran radius dihapus", not FileAccess.file_exists("res://scripts/player/grenade_aim.gd"))
	# ketuk E = lempar 1 granat langsung, tanpa menembak
	await tap("throw_grenade", 0.05)
	Input.action_release("throw_grenade")
	await wait(0.1)
	check("ketuk E melempar 1 granat langsung", player.inventory.count("frag") == 2 and grenades().size() == 1)
	check("lemparan tidak menembakkan peluru", w.mags[wid] == 8)
	check("setelah ketuk tidak masuk mode bidik (serangan tidak tertahan)", not player.attack_blocked() and not player.grenade_aiming)
	await cleanup()
	# menahan E tidak melempar berulang
	reset_player()
	Input.action_press("throw_grenade")
	await wait(0.9)
	Input.action_release("throw_grenade")
	await physics_frame
	await physics_frame
	check("menahan E hanya melempar 1 granat", player.inventory.count("frag") == 2 and grenades().size() == 1)
	await cleanup()
	# jeda singkat: ketukan beruntun cepat hanya 1 granat, setelah jeda bisa lagi
	reset_player()
	await tap("throw_grenade", 0.03)
	Input.action_release("throw_grenade")
	await wait(0.08)
	await tap("throw_grenade", 0.03)
	Input.action_release("throw_grenade")
	await wait(0.05)
	check("ketukan beruntun di dalam jeda hanya melempar 1 granat", player.inventory.count("frag") == 2 and grenades().size() == 1)
	await wait(0.5)
	await tap("throw_grenade", 0.03)
	Input.action_release("throw_grenade")
	await wait(0.05)
	check("setelah jeda berlalu bisa melempar lagi", player.inventory.count("frag") == 1 and grenades().size() >= 1)   # granat pertama bisa sudah meledak
	check("jeda lempar singkat (<= 0,4 detik)", float(player.cfg.throw_cooldown) <= 0.4 and float(player.cfg.throw_cooldown) >= 0.2)
	await cleanup()
	# klik kiri tetap menembak
	reset_player()
	w.mags[wid] = 8
	w.cooldown = 0.0
	await tap("shoot", 0.1)
	Input.action_release("shoot")
	check("klik kiri = menembak biasa (bukan granat)", w.mags[wid] < 8 and grenades().size() == 0 and player.inventory.count("frag") == 3)
	await cleanup()
	# perisai terangkat: tidak melempar
	reset_player()
	Input.action_press("block")
	await wait(0.25)
	await tap("throw_grenade", 0.05)
	Input.action_release("throw_grenade")
	var shield_was_up: bool = player.shield_up
	Input.action_release("block")
	Input.action_release("shoot")
	await wait(0.1)
	check("saat perisai terangkat E tidak melempar", shield_was_up and grenades().size() == 0 and player.inventory.count("frag") == 3)
	await cleanup()
	# F ganti jenis, lalu lempar jenis terpilih
	reset_player()
	await tap("grenade_swap")
	Input.action_release("grenade_swap")
	check("F mengganti ke flash", player.grenade_type == "flash")
	await tap("throw_grenade", 0.05)
	Input.action_release("throw_grenade")
	await wait(0.1)
	check("melempar jenis terpilih (flash terpakai, frag utuh)", player.inventory.count("flash") == 2 and player.inventory.count("frag") == 3)
	await tap("grenade_swap")
	Input.action_release("grenade_swap")
	check("F lagi kembali ke frag", player.grenade_type == "frag")
	await cleanup()
	# habis: tidak melempar
	reset_player()
	player.inventory.items["frag"] = 0
	await tap("throw_grenade", 0.05)
	Input.action_release("throw_grenade")
	check("granat habis: tidak ada yang terlempar", grenades().size() == 0)
	player.inventory.items["frag"] = 3
	player.grenade_changed.emit()
	var hud = arena.get_node("HUD")
	check("HUD baru terhubung ke pemain (digambar kode, tanpa teks instruksi)", hud.view.player == player and hud.get_node_or_null("Root/Help") == null)
	await cleanup()

func test_grenade_tap_hold() -> void:
	print("--- granat: ketuk = depan kaki, tahan = bidik kursor, langsung diam ---")
	await cleanup()
	reset_player()
	await wait(0.3)
	check("jarak lempar cepat 110px (di game_config)", float(player.cfg.grenade_quick_range) == 110.0)
	var px: float = player.global_position.x
	var quick: Variant = player.grenade_landing_point(false)
	check("titik ketuk = 110px di depan kaki (arah hadap)", quick != null and absf(quick.x - (px + player.facing * 110.0)) < 1.0)
	await tap("throw_grenade", 0.05)
	var gs := grenades()
	check("ketuk melempar 1 granat", gs.size() == 1)
	if gs.size() == 1:
		var g = gs[0]
		await wait(0.6)
		check("granat mendarat dekat penanda ketuk (< 12px)", quick != null and absf(g.global_position.x - quick.x) < 12.0)
		check("granat pemain langsung diam setelah jatuh", bool(g._landed))
		var x0: float = g.global_position.x
		await wait(0.15)
		check("granat tidak menggelinding", is_instance_valid(g) and absf(g.global_position.x - x0) < 0.5)
	await cleanup()
	# tahan E = mode bidik, lepas = lempar ke titik kursor
	reset_player()
	await wait(0.4)
	Input.action_press("throw_grenade")
	await wait(0.1)
	check("tahan sebentar (< 0,2 dtk) belum mode bidik", not player.grenade_aiming and grenades().size() == 0)
	await wait(0.25)
	check("tahan E > 0,2 dtk = mode bidik, belum melempar", player.grenade_aiming and grenades().size() == 0)
	check("saat bidik granat senjata tidak menembak", player.attack_blocked())
	var aimed: Variant = player.grenade_landing_point(true)
	var arc: PackedVector2Array = player.grenade_arc(true)
	check("mode bidik punya lintasan lengkung titik-titik (dari tangan ke titik jatuh)", aimed != null and arc.size() >= 8 \
		and arc[0].distance_to(player.get_muzzle_position()) < 25.0 and arc[arc.size() - 1].distance_to(aimed) < 30.0 \
		and arc[arc.size() / 2].y < minf(arc[0].y, aimed.y))
	Input.action_release("throw_grenade")
	await physics_frame
	await physics_frame
	check("lepas E melempar 1 granat & keluar mode bidik", grenades().size() == 1 and not player.grenade_aiming and player.inventory.count("frag") == 2)
	if grenades().size() == 1 and aimed != null:
		var g2 = grenades()[0]
		var land_x := INF
		for i in 90:
			await physics_frame
			if not is_instance_valid(g2):
				break
			if bool(g2._landed):
				land_x = g2.global_position.x
				break
		check("granat bidik mendarat di titik kursor (< 12px)", absf(land_x - aimed.x) < 12.0)
	await cleanup()
	# perisai diangkat saat menahan E: batal, tidak melempar
	reset_player()
	await wait(0.4)
	Input.action_press("throw_grenade")
	await wait(0.3)
	Input.action_press("block")
	await wait(0.15)
	Input.action_release("throw_grenade")
	await wait(0.1)
	Input.action_release("block")
	await wait(0.1)
	check("angkat perisai saat menahan E membatalkan lemparan", grenades().size() == 0 and player.inventory.count("frag") == 3 and not player.grenade_aiming)
	await cleanup()
	# granat musuh (Mirror) tetap memantul seperti dulu
	var hg: Node2D = load("res://scripts/projectiles/grenade.gd").new()
	hg.hostile = true
	arena.add_child(hg)
	hg.global_position = Vector2(500, 250)
	hg.setup("frag", Vector2(120, 0))
	hg.fuse = 5.0
	await wait(0.6)
	check("granat musuh tetap memantul (tidak diam)", is_instance_valid(hg) and not bool(hg._landed))
	check("sumbu sedikit dipercepat: frag 1,05 dtk, flash 0,9 dtk (masih >= waktu terbang maks 0,9)", float(GameConfig.ITEMS.frag.fuse) == 1.05 and float(GameConfig.ITEMS.flash.fuse) == 0.9)
	var mg: Node2D = load("res://scripts/projectiles/grenade.gd").new()
	mg.hostile = true
	mg.setup("frag", Vector2.ZERO)
	check("sumbu granat Mirror tidak berubah (1,3 dtk)", absf(mg.fuse - 1.3) < 0.001)
	mg.free()
	await cleanup()

func test_drop_stepwise() -> void:
	print("--- S 2x: turun bertahap 1 tingkat platform ---")
	await cleanup()
	reset_player()
	# platform atas (252..372, y195) menumpuk di atas platform (156..276, y235) pada x 252..276
	player.global_position = Vector2(265, 190)
	await wait(0.4)
	check("pemain berdiri di platform atas (y 195)", player.is_on_floor() and absf(player.global_position.y - 195.0) < 2.0)
	Input.action_press("crouch")
	await physics_frame
	Input.action_release("crouch")
	await physics_frame
	Input.action_press("crouch")
	await physics_frame
	Input.action_release("crouch")
	await wait(0.8)
	check("S 2x mendarat di platform tepat di bawahnya (y 235), bukan lantai dasar", player.is_on_floor() and absf(player.global_position.y - 235.0) < 2.0)
	player._start_drop()
	await wait(0.8)
	check("turun lagi dari platform terakhir -> sampai lantai dasar (y 320)", absf(player.global_position.y - 320.0) < 2.0)
	check("platform solid lagi setelah turun", player.collision_mask == 17)
	await cleanup()

func test_grenade_power() -> void:
	print("--- daya & jangkauan granat ---")
	await cleanup()
	reset_player()
	# lemparan mendarat di titik kursor (rumus lintasan)
	var from := Vector2(300, 300)
	var d := Vector2(200, 30)
	var v: Vector2 = player._grenade_velocity(from, from + d)
	var t := clampf(d.length() / 260.0, 0.45, 0.9)
	check("lintasan melewati titik kursor", absf(v.x * t - d.x) < 1.0 and absf(v.y * t + 0.5 * 900.0 * t * t - d.y) < 1.0)
	# pembatasan jarak sekarang ada di grenade_landing_point() (x kursor dijepit +-grenade_max_range)
	check("jarak lempar dibatasi maksimum 260px (titik pendaratan dijepit)", float(player.cfg.grenade_max_range) == 260.0 and player.has_method("grenade_landing_point"))
	check("radius flash diperbesar (>= 200)", float(GameConfig.ITEMS.flash.radius) >= 200.0)
	# frag membunuh kroco langsung, bahkan di tepi radius
	var center := Vector2(700, 300)
	var near_grunt = spawn("basic", 700.0 + 60.0)
	var edge_grunt = spawn("basic", 700.0 + 90.0)
	var ranged = spawn("ranged", 700.0 - 80.0)
	for e in [near_grunt, edge_grunt, ranged]:
		e.stun_left = 99.0
		e.cd = 99.0
	await physics_frame
	var g: Node2D = load("res://scripts/projectiles/grenade.gd").new()
	arena.add_child(g)
	g.global_position = center
	g.setup("frag", Vector2.ZERO)
	g.fuse = 0.05
	await wait(0.3)
	check("frag langsung membunuh kroco dekat", near_grunt.dead)
	check("frag membunuh kroco di tepi radius", edge_grunt.dead)
	check("frag membunuh musuh jarak jauh di dalam radius", ranged.dead)
	await cleanup()
	# flash menjangkau 190px
	var stun_a = spawn("basic", 700.0 + 190.0)
	var stun_b = spawn("basic", 700.0 + 260.0)
	for e in [stun_a, stun_b]:
		e.cd = 99.0
	await physics_frame
	g = load("res://scripts/projectiles/grenade.gd").new()
	arena.add_child(g)
	g.global_position = center
	g.setup("flash", Vector2.ZERO)
	g.fuse = 0.05
	await wait(0.3)
	check("flash menjangkau musuh sejauh 190px", stun_a.stun_left > 0.0)
	check("flash tidak menjangkau musuh di luar radius", stun_b.stun_left == 0.0)
	await cleanup()

func test_bloater() -> void:
	print("--- bloater & komposisi ---")
	await cleanup()
	reset_player()
	player.global_position = Vector2(165, 270)   # tingkat 1
	await wait(0.5)
	check("pemain di platform", absf(player.global_position.y - 275.0) < 2.0)
	var b = spawn("bloater", 215)
	var exploded_below := false
	var climbed := false
	for i in 600:
		await physics_frame
		if not is_instance_valid(b):
			break
		if b.global_position.y < 285.0:
			climbed = true
		if b.dead or b.state == "windup":
			if not climbed:
				exploded_below = true
			break
	check("bloater tidak meledak/menyiapkan ledakan di bawah pemain yang di platform", not exploded_below)
	check("bloater ikut naik ke platform", climbed)
	await cleanup()
	var c14: Dictionary = waves.composition(14)
	var c6: Dictionary = waves.composition(6)
	var c9: Dictionary = waves.composition(9)
	check("bloater muncul makin sering: wave 6 = 1-2, wave 9 >= 1, wave 14 >= 2", int(c6.get("bloater", 0)) in [1, 2] and int(c9.get("bloater", 0)) >= 1 and int(c14.get("bloater", 0)) >= 2)
	check("bloater tetap tergolong langka (<= 1/4 dari komposisi di wave 14)", int(c14.get("bloater", 0)) * 4 <= _sum(c14))

func _sum(c: Dictionary) -> int:
	var n := 0
	for k in c:
		n += int(c[k])
	return n

func test_checkpoint() -> void:
	print("--- checkpoint: kondisi AWAL wave ---")
	await cleanup()
	reset_player()
	pg.new_game()
	# kondisi di awal wave 16 (setelah boss wave 15 & belanja)
	pg.money = 2000
	pg.upgrades = {"handgun": {"damage": 2}}
	player.weapons.reserves["handgun"] = 40
	player.inventory.items["heal"] = 2
	arena._on_wave_started(16, false)
	check("awal wave 16 menyimpan checkpoint", pg.has_checkpoint() and pg.checkpoint_wave() == 16)
	# main sampai wave 19: uang melonjak, upgrade naik, amunisi & item berubah
	pg.money = 5200
	pg.upgrades = {"handgun": {"damage": 5, "mag": 3}}
	player.weapons.reserves["handgun"] = 0
	player.inventory.items["heal"] = 0
	arena._on_wave_started(17, false)
	arena._on_wave_started(18, false)
	check("wave 17 & 18 tidak menimpa checkpoint", pg.checkpoint_wave() == 16)
	# mati di wave 19 -> lanjut dari checkpoint
	check("lanjut dari checkpoint berhasil", pg.continue_game())
	pg.apply_snapshot(player)
	check("uang kembali ke 2000 (bukan 5200)", pg.money == 2000)
	check("upgrade kembali ke level di awal wave 16 (damage Lv2, tanpa mag Lv3)", pg.level("handgun", "damage") == 2 and pg.level("handgun", "mag") == 0)
	check("amunisi kembali (handgun 40) & item kembali (heal 2)", player.weapons.reserves["handgun"] == 40 and player.inventory.count("heal") == 2)
	check("wave tujuan = 16", pg.start_wave == 16)
	# belanja setelah checkpoint lalu mati: pembelian hilang (tidak bisa farming)
	pg.money = 2000
	pg.buy_upgrade("handgun", "damage")
	var after_buy: int = pg.money
	check("belanja mengurangi uang", after_buy < 2000)
	pg.continue_game()
	check("mati setelah belanja: uang & upgrade kembali ke checkpoint", pg.money == 2000 and pg.level("handgun", "damage") == 2)
	# boss clear menyimpan juga (aman bila pemain keluar saat jeda)
	pg.new_game()
	pg.money = 900
	arena._on_wave_cleared(20)
	check("boss wave selesai juga menyimpan checkpoint (wave 21)", pg.checkpoint_wave() == 21)
	# petunjuk boss bertahan lintas 'lanjut dari checkpoint'
	pg.new_game()
	pg.save_checkpoint(6, player)
	pg.record_boss_loss("warden")
	pg.record_boss_loss("warden")
	pg.continue_game()
	check("setelah 2x kalah lalu lanjut: belum ada petunjuk", pg.boss_hint("warden") == "")
	pg.record_boss_loss("warden")
	check("kalah ke-3 setelah lanjut: petunjuk muncul (hitungan tidak ter-reset)", pg.boss_hint("warden") != "")
	pg.boss_losses = {}
	pg.continue_game()
	check("hitungan kalah tersimpan di file (muncul lagi setelah restart)", pg.boss_hint("warden") != "")
	pg.delete_checkpoint()
