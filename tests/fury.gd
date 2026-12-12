extends SceneTree
## Tes Mode Murka (ulti). Jalankan:
## Godot --headless --path . --script res://tests/fury.gd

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

func _initialize() -> void:
	arena = load("res://scenes/arena/arena.tscn").instantiate()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	player = arena.get_node("Player")
	waves = arena.waves
	root.get_node("Settings").save_path = "user://test_settings.cfg"
	root.get_node("Progress").save_path = "user://test_checkpoint.json"
	var f = player.fury
	var cfg: Dictionary = root.get_node("GameConfig").FURY
	check("fury node ada", f != null)

	# --- batas isi per wave ---
	f.meter = 0.0
	f._wave = -1
	for i in 50:
		f.add(5.0)
	check("isi dibatasi wave_cap (%.1f)" % f.meter, is_equal_approx(f.meter, float(cfg.wave_cap)))
	f.on_parry()
	check("parry tidak menembus batas wave", is_equal_approx(f.meter, float(cfg.wave_cap)))
	check("belum penuh -> tidak bisa aktif", not f.try_activate())

	# --- isi dari damage dibatasi per detik ---
	f.meter = 0.0
	f._wave = -1
	f._dmg_budget = float(cfg.damage_rate_cap)
	f.on_damage_dealt(100000.0)
	check("isi dari damage dibatasi rate cap", f.meter <= float(cfg.damage_rate_cap) + 0.01)

	# --- aktivasi ---
	player.global_position = Vector2(300, 320)
	player.health.current = 100.0
	f.meter = float(cfg.max)
	check("penuh -> bisa aktif", f.try_activate())
	check("meter direset saat aktif", f.meter == 0.0)
	var r: String = player.receive_attack(20.0, null, true)
	check("kebal saat animasi aktivasi", r == "ignored" and player.health.current == 100.0)
	check("senjata api diblok saat Murka", player.attack_blocked())
	await wait(float(cfg.activate_time) + 0.15)
	check("status aktif", f.is_active())
	player.health._invuln_left = 0.0
	var before: float = player.health.current
	player.receive_attack(20.0, null, true)
	var taken: float = before - player.health.current
	var expect: float = 20.0 * root.get_node("Balance").enemy_dmg_mult * float(cfg.damage_taken_mult)
	check("damage masuk dikurangi (%.2f ~ %.2f)" % [taken, expect], absf(taken - expect) < 0.01)
	f.add(50.0)
	check("bar tidak terisi saat aktif", f.meter == 0.0)

	# --- tebasan rantai mengenai musuh jauh di depan ---
	player.facing = 1
	var e = spawn("basic", 300.0 + 100.0)
	await physics_frame
	var hp0: float = e.health.current
	f._since_slash = 99.0
	f._slash(0.0)
	check("tebasan rantai kena musuh 100px", e.health.current < hp0)
	var tl: float = f.time_left
	e.health.take_damage(99999.0)
	e._die() if not e.dead else null
	check("kill memperpanjang durasi", f.time_left > tl)

	# --- selesai -> kelelahan -> normal ---
	f.time_left = 0.01
	await wait(0.1)
	check("habis -> kelelahan", f.is_exhausted())
	check("gerak melambat saat kelelahan", f.move_mult() < 1.0)
	await wait(float(cfg.exhaust_time) + 0.1)
	check("kembali normal", f.state == "idle")

	await test_new_attacks(f, cfg)
	await test_dev_and_blink(f, cfg)

	print("\nfury: %d gagal" % fails)
	quit(1 if fails > 0 else 0)

func _clear_enemies() -> void:
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	await process_frame

func _activate(f, cfg) -> void:
	f.reset()
	f.meter = float(cfg.max)
	f.try_activate()
	await wait(float(cfg.activate_time) + 0.1)

func test_new_attacks(f, cfg) -> void:
	await _clear_enemies()
	player.global_position = Vector2(300, 320)
	player.health.current = 100.0
	await _activate(f, cfg)
	check("aktif lagi untuk tes serangan", f.is_active())
	var hit = f.get_script()
	# zona kursor dibagi diagonal
	check("zona kanan", hit.zone_of(0.3) == "right")
	check("zona kiri", hit.zone_of(PI - 0.3) == "left")
	check("zona atas", hit.zone_of(-PI * 0.5 + 0.3) == "up")
	check("zona bawah", hit.zone_of(PI * 0.5 - 0.3) == "down")
	# kipas: seluruh isinya kena, sama untuk keempat arah
	var c := Vector2(0, 0)
	var small := Vector2(6, 6)
	var ok_all := true
	for ang in [0.0, PI * 0.5, PI, -PI * 0.5]:
		var fwd := Vector2.RIGHT.rotated(ang)
		var side := fwd.orthogonal()
		# lurus 100 px, serong 45° 100 px, tepi 55° 120 px -> kena; 75° dan 140 px -> tidak
		for p in [fwd * 100.0, (fwd + side).normalized() * 100.0, (fwd - side).normalized() * 100.0,
				fwd.rotated(deg_to_rad(55.0)) * 120.0, fwd * 20.0]:
			if not hit.sector_hits(c, ang, 130.0, 60.0, Rect2(p - small * 0.5, small)):
				ok_all = false
		for p in [fwd.rotated(deg_to_rad(75.0)) * 100.0, fwd * 140.0, -fwd * 60.0]:
			if hit.sector_hits(c, ang, 130.0, 60.0, Rect2(p - small * 0.5, small)):
				ok_all = false
	check("kipas 120° penuh & sama di 4 arah (lurus/serong/tepi kena, luar tidak)", ok_all)

	# tebas ke atas mengenai drone di atas kepala (jangkauan sama dengan ke samping)
	var fl = spawn("flyer", 300.0)
	await physics_frame
	fl.set_physics_process(false)
	fl.global_position = Vector2(300, 320 - 24 - 100)
	var hp_fl: float = fl.health.current
	f._since_slash = 99.0
	f.basic_attack(-PI * 0.5)
	check("mouse di atas: tebas ke atas kena drone 100px", fl.health.current < hp_fl and f.slash_zone == "up")
	# drone serong 45° kanan-atas: kena tebasan atas (kipas meluber ke zona sebelah)
	fl.global_position = Vector2(300 + 60, 320 - 24 - 60)
	hp_fl = fl.health.current
	f._slash_cd = 0.0
	f._since_slash = 99.0
	f._slash(-PI * 0.5)
	check("drone serong 45° kena tebasan atas", fl.health.current < hp_fl)
	await _clear_enemies()

	# sudut bebas: mouse serong 30° kanan-atas -> kipas berpusat tepat di sana
	var ang30 := -deg_to_rad(30.0)
	var chest: Vector2 = f._chest()
	fl = spawn("flyer", 300.0)
	await physics_frame
	fl.set_physics_process(false)
	fl.global_position = chest + Vector2.RIGHT.rotated(ang30) * 100.0 + Vector2(0, 10)
	hp_fl = fl.health.current
	var lo = spawn("basic", 300.0)
	await physics_frame
	lo.set_physics_process(false)
	lo.global_position = chest + Vector2.RIGHT.rotated(deg_to_rad(80.0)) * 110.0 + Vector2(0, 22)
	var hp_lo: float = lo.health.current
	f._slash_cd = 0.0
	f._since_slash = 99.0
	f._slash(ang30)
	check("kipas berpusat di sudut mouse (30°)", is_equal_approx(f.slash_angle, ang30))
	check("musuh tepat di arah mouse 30° kena", fl.health.current < hp_fl)
	check("musuh kanan-bawah 80° (di luar kipas) tidak kena", lo.health.current == hp_lo)
	check("pose tubuh 8 arah: serong kanan-atas", f.pose_of(ang30) == "up_right" or f.pose_of(ang30) == "right")
	check("pose 45° atas-kanan", f.pose_of(-PI * 0.25) == "up_right")
	await _clear_enemies()

	# di udara: tanpa S = tebas ke zona mouse (bawah), dengan S = hantam tanah
	player.global_position = Vector2(456, 200)
	player.velocity = Vector2.ZERO
	await physics_frame
	await physics_frame
	check("pemain di udara untuk tes hantam", not player.is_on_floor())
	f._slash_cd = 0.0
	f._since_slash = 99.0
	f.basic_attack(PI * 0.5)
	check("udara tanpa S + mouse bawah = tebas bawah", not f.slamming and f.slash_zone == "down")
	Input.action_press("crouch")
	f._slam_cd = 0.0
	f.basic_attack(PI * 0.5)
	Input.action_release("crouch")
	check("udara + tahan S = hantam tanah", f.slamming)
	for i in 60:
		await physics_frame
		if not f.slamming:
			break
	player.global_position = Vector2(300, 320)
	await physics_frame
	await physics_frame
	f._slash_cd = 0.0
	f._since_slash = 99.0
	f.basic_attack(PI * 0.5)
	check("tanah + mouse bawah = tebas bawah", not f.slamming and f.slash_zone == "down")

	f._since_slash = 99.0
	f._slash(0.0)
	check("tebasan 1 bukan berat", not f.slash_heavy)
	f._slash(0.0)
	check("tebasan 2 bukan berat", not f.slash_heavy)
	f._slash(0.0)
	check("tebasan 3 = combo berat", f.slash_heavy and f.combo_step == 0)
	f._since_slash = 99.0
	f._slash(0.0)
	check("jeda lama -> combo mulai dari awal", not f.slash_heavy and f.combo_step == 1)

	var e1 = spawn("heavy", 300.0 + 90.0)
	await physics_frame
	e1.set_physics_process(false)
	f._since_slash = 99.0
	var h0: float = e1.health.current
	f._slash(0.0)
	var d1: float = h0 - e1.health.current
	e1.stagger_left = 0.0
	f._slash(0.0)
	h0 = e1.health.current
	e1.stagger_left = 0.0
	f._slash(0.0)
	var d3: float = h0 - e1.health.current
	check("combo ke-3 damage > biasa (%.1f > %.1f)" % [d3, d1], d3 > d1 * 1.5)
	await _clear_enemies()

	var g = spawn("basic", 300.0 + 60.0)
	var g_far = spawn("basic", 300.0 + 200.0)
	await physics_frame
	g.set_physics_process(false)
	g_far.set_physics_process(false)
	player.global_position = Vector2(300, 240)
	player.velocity = Vector2.ZERO
	await physics_frame
	var hg: float = g.health.current
	var hgf: float = g_far.health.current
	f._slam_cd = 0.0
	f._start_slam()
	check("mulai meluncur turun", f.slamming)
	for i in 60:
		await physics_frame
		if not f.slamming:
			break
	check("mendarat -> hantam selesai", not f.slamming and f.slam_t >= 0.0)
	check("hantam kena musuh 60px", g.health.current < hg)
	check("hantam tidak kena musuh 200px", g_far.health.current == hgf)
	await _clear_enemies()

	player.global_position = Vector2(300, 320)
	player.velocity = Vector2.ZERO
	await physics_frame
	var d = spawn("basic", 300.0 + 50.0)
	await physics_frame
	d.set_physics_process(false)
	var hd: float = d.health.current
	player._dash_cd = 0.0
	player.dash_dir = 1
	player.dashing = true
	player._dash_left = f.start_dash_slash()
	check("dash tebas lebih lama dari dash biasa", player._dash_left > float(root.get_node("GameConfig").PLAYER.dash_duration))
	var x0: float = player.global_position.x
	for i in 20:
		await physics_frame
	check("dash tebas kena musuh yang dilewati", d.health.current < hd)
	check("dash tebas maju ~90px (%.0f)" % (player.global_position.x - x0), player.global_position.x - x0 > 70.0)
	await _clear_enemies()

	# tombol: kiri + kanan = putaran, kanan saja = tarik rantai
	player.global_position = Vector2(300, 320)
	player.velocity = Vector2.ZERO
	await _activate(f, cfg)
	f._spin_cd = 0.0
	f._chain_cd = 0.0
	_act("shoot", true)
	_act("block", true)
	await wait(0.1)
	_act("shoot", false)
	_act("block", false)
	await wait(0.05)
	check("kiri + kanan = putaran", f._spin_cd > 0.0)
	check("kiri + kanan tidak menarik rantai", f._chain_cd == 0.0)
	await wait(0.4)
	_act("block", true)
	await wait(0.2)
	_act("block", false)
	await wait(0.05)
	check("kanan saja = tarik rantai", f._chain_cd > 0.0)
	f.reset()

func _act(name: String, down: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = name
	ev.pressed = down
	Input.parse_input_event(ev)

func test_dev_and_blink(f, cfg) -> void:
	var prog = root.get_node("Progress")
	prog.dev_mode = true
	prog.dev_fury = true
	f.reset()
	f.meter = 0.0
	await physics_frame
	await physics_frame
	check("dev: bar langsung penuh", f.is_full())
	f.try_activate()
	await wait(float(cfg.activate_time) + 0.1)
	f.time_left = 0.5
	await wait(0.7)
	check("dev: mode tidak habis", f.is_active())
	f.try_activate()
	check("dev: V lagi = matikan tanpa kelelahan", f.state == "idle")
	prog.dev_fury = false
	player.health.grant_invulnerability(1.0)
	player.hurt_blink = 0.0
	for i in 6:
		await physics_frame
	check("kebal tanpa kena damage -> tidak berkedip", player.get_node("Visual").modulate.a == 1.0)
	prog.dev_mode = false
