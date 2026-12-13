extends SceneTree
## Tes perbaikan: platform 3 tingkat, navigasi musuh, tekan S dua kali, konfirmasi ulang,
## drop amunisi, putaran senjata. Jalankan: Godot --headless --path . --script res://tests/fixes.gd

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
	var s = root.get_node("Settings")
	var pg = root.get_node("Progress")
	s.save_path = "user://test_settings.cfg"
	pg.save_path = "user://test_checkpoint.json"
	arena = load("res://scenes/arena/arena.tscn").instantiate()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	player = arena.get_node("Player")
	waves = arena.waves
	await test_platforms()
	await test_navigation()
	await test_double_tap()
	await test_confirm()
	await test_ammo()
	await test_handgun_role()
	await test_hitbox()
	test_gun_flip()
	for f in ["user://test_settings.cfg", "user://test_checkpoint.json"]:
		DirAccess.remove_absolute(f)
	print("SELESAI FIXES, gagal = %d" % fails)
	quit(1 if fails > 0 else 0)

func _shoot(from: Vector2, dir: Vector2) -> void:
	var b: Node2D = load("res://scripts/projectiles/bullet.gd").new()
	arena.add_child(b)
	b.global_position = from
	b.setup(dir, 900.0, 10.0, 400.0, 0.0, 0, Color.WHITE)
	await wait(0.25)

func test_hitbox() -> void:
	print("--- hitbox & peluru ---")
	await cleanup()
	reset_player()
	player.global_position = Vector2(160, 320)
	# 1) peluru yang mulai di DALAM badan musuh (musuh menempel ke pemain) tetap kena
	var e = spawn("basic", 500)
	await physics_frame
	await physics_frame
	e.set_physics_process(false)
	var hp0: float = e.health.current
	await _shoot(Vector2(498, 300), Vector2.RIGHT)
	check("tembakan jarak nol (musuh menempel) tetap memberi damage", e.health.current < hp0)
	await cleanup()
	# 2) peluru mengenai tepi gambar (sayap drone) di luar kotak gerak lama tetap kena
	var f = spawn("flyer", 500, 250)
	await physics_frame
	await physics_frame
	f.set_physics_process(false)
	f._sync_hurtbox()
	await physics_frame
	var fx: float = f.global_position.x + 15.0   # kotak gerak lama hanya +-10
	hp0 = f.health.current
	await _shoot(Vector2(fx, 150), Vector2.DOWN)
	check("hurtbox mengikuti gambar: sayap drone bisa ditembak", f.health.current < hp0)
	await cleanup()
	# 3) hurtbox Sovereign mengikuti badan yang tidak di tengah tekstur, dan ikut berbalik arah
	var sv = waves.SCRIPTS["basic"].new()
	sv.type_id = "sovereign"
	var hb: Array = sv.HURT["sovereign"]
	sv.free()
	check("hurtbox sovereign digeser ke badan", float(hb[0]) < -10.0)
	var e2 = spawn("basic", 400)
	await physics_frame
	e2.set_physics_process(false)
	e2.facing = 1
	var r1: Rect2 = e2.get_hit_rect()
	e2.facing = -1
	var r2: Rect2 = e2.get_hit_rect()
	check("hit rect lebih longgar dari kotak gerak", r1.size.x > e2.width and r1.size.y > e2.height)
	check("hit rect basic simetris saat berbalik", absf(r1.position.x - r2.position.x) < 0.01)
	# 4) musuh mati tidak menahan peluru
	e2.health.take_damage(99999.0)
	await physics_frame
	await physics_frame
	check("hurtbox musuh mati dimatikan", e2._hurt_area.collision_layer == 0)
	await cleanup()

func test_platforms() -> void:
	print("--- platform 3 tingkat ---")
	var ys := {}
	for r in arena.PLATFORMS:
		ys[r.position.y] = true
	check("ada 3 tingkat platform (275, 235, 195)", ys.has(275.0) and ys.has(235.0) and ys.has(195.0))
	var apex: float = player.cfg.jump_velocity * player.cfg.jump_velocity / (2.0 * player.cfg.gravity)
	var surfs: Array = arena.get_surfaces()
	var Nav = load("res://scripts/arena/nav.gd")
	var all_reach := true
	var max_rise := 0.0
	for i in range(1, surfs.size()):
		var step: int = Nav.next_step(surfs, 0, i)
		if step < 0:
			all_reach = false
	for a in surfs:
		for b in surfs:
			if Nav._edge(a, b) and float(a.y) > float(b.y):
				max_rise = maxf(max_rise, float(a.y) - float(b.y))
	check("semua platform terjangkau dari lantai lewat tangga", all_reach)
	check("setiap lompatan antar-tingkat <= tinggi lompatan pemain", max_rise <= apex - 10.0)
	# pemain benar-benar bisa naik 3 tingkat dengan lompatan biasa
	await cleanup()
	reset_player()
	player.global_position = Vector2(100, 320)
	await wait(0.3)
	Input.action_press("jump")
	await wait(0.12)
	Input.action_release("jump")
	await wait(0.9)
	check("pemain naik ke tingkat 1 (y=275)", absf(player.global_position.y - 275.0) < 2.0)
	player.global_position = Vector2(170, 270)
	await wait(0.3)
	Input.action_press("jump")
	await wait(0.12)
	Input.action_release("jump")
	await wait(0.9)
	check("pemain naik ke tingkat 2 (y=235)", absf(player.global_position.y - 235.0) < 2.0)
	Input.action_press("jump")
	await wait(0.12)
	Input.action_release("jump")
	await wait(0.2)
	player.global_position = Vector2(265, 230)
	await wait(0.4)
	Input.action_press("jump")
	await wait(0.12)
	Input.action_release("jump")
	await wait(0.9)
	check("pemain naik ke tingkat 3 (y=195)", absf(player.global_position.y - 195.0) < 2.0)

func test_navigation() -> void:
	print("--- navigasi musuh lewat tangga ---")
	await cleanup()
	reset_player()
	player.global_position = Vector2(300, 190)   # tingkat 3
	await wait(0.4)
	check("pemain di tingkat 3", absf(player.global_position.y - 195.0) < 2.0)
	var e = spawn("basic", 200)
	var visited := {}
	var max_jump := 0.0
	var takeoff_y := 0.0
	var prev_floor := true
	var reached := false
	for i in 1800:
		await physics_frame
		var on_floor: bool = e.is_on_floor()
		if prev_floor and not on_floor:
			takeoff_y = e.global_position.y
		if on_floor and not prev_floor:
			visited[int(round(e.global_position.y / 5.0) * 5.0)] = true
			max_jump = maxf(max_jump, takeoff_y - e.global_position.y)
		prev_floor = on_floor
		if on_floor and e.global_position.y < 205.0:
			reached = true
			break
	print("permukaan yang dilewati musuh: ", visited.keys())
	check("musuh mencapai pemain di tingkat 3", reached)
	check("musuh lewat tingkat 1 dan tingkat 2 dulu (tidak loncat langsung)", visited.has(275) and visited.has(235))
	check("tiap lompatan musuh <= lompatan pemain", max_jump <= 70.0)
	await cleanup()

func test_double_tap() -> void:
	print("--- S dua kali ---")
	reset_player()
	player.global_position = Vector2(120, 270)
	await wait(0.5)
	check("berdiri di tingkat 1", absf(player.global_position.y - 275.0) < 2.0)
	Input.action_press("crouch")
	await wait(0.6)
	Input.action_release("crouch")
	await wait(0.5)
	check("S ditahan/sekali tidak menjatuhkan pemain", absf(player.global_position.y - 275.0) < 2.0)
	Input.action_press("crouch")
	await wait(0.08)
	Input.action_release("crouch")
	await wait(0.12)
	Input.action_press("crouch")
	await wait(0.08)
	Input.action_release("crouch")
	await wait(0.9)
	check("S dua kali cepat: turun menembus platform", absf(player.global_position.y - 320.0) < 2.0)
	check("platform solid lagi setelah turun", player.collision_mask == 17)

func test_confirm() -> void:
	print("--- konfirmasi ulang dari awal ---")
	var pg = root.get_node("Progress")
	reset_player()
	pg.new_game()
	pg.money = 500
	pg.save_checkpoint(6, player)
	check("checkpoint ada", pg.has_checkpoint())
	var go = load("res://scripts/ui/game_over.gd").new()
	go.wave_reached = 5
	go.died_in_boss = true   # boss pertama (W5): tidak ada checkpoint sebelumnya -> opsi Wave 1
	arena.add_child(go)
	await process_frame
	var btn: Button = null
	for b in go.find_children("*", "Button", true, false):
		if b.text.begins_with("Ulangi"):
			btn = b
	check("tombol 'Ulangi dari awal' ada", btn != null)
	btn.pressed.emit()
	await process_frame
	var dlg = go.get_node_or_null("Confirm")
	check("muncul dialog konfirmasi Ya/Tidak", dlg != null and dlg.find_child("Yes", true, false) != null and dlg.find_child("No", true, false) != null)
	check("checkpoint belum dihapus sebelum dijawab", pg.has_checkpoint())
	dlg.find_child("No", true, false).pressed.emit()
	await process_frame
	check("jawab Tidak: dialog tutup, checkpoint & uang tetap", go.get_node_or_null("Confirm") == null and pg.has_checkpoint() and pg.money == 500)
	btn.pressed.emit()
	await process_frame
	dlg = go.get_node_or_null("Confirm")
	dlg.find_child("Yes", true, false).pressed.emit()
	await process_frame
	check("jawab Ya: checkpoint dihapus & progres direset", not pg.has_checkpoint() and pg.money == 0 and pg.start_wave == 1)
	go.queue_free()
	arena.get_tree().paused = false
	# menu utama: Game baru juga meminta konfirmasi bila ada checkpoint
	pg.money = 300
	pg.save_checkpoint(11, player)
	var menu = load("res://scenes/ui/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	for b in menu.find_children("*", "Button", true, false):
		if b.text.begins_with("Game baru"):
			b.pressed.emit()
	await process_frame
	check("menu utama: Game baru meminta konfirmasi bila ada checkpoint", menu.get_node_or_null("Confirm") != null and pg.has_checkpoint())
	menu.queue_free()
	pg.delete_checkpoint()
	await test_back_checkpoint()

## Kalah di boss W10 -> opsi mundur ke checkpoint W6 (bukan Wave 1). Kalah di wave biasa -> tanpa opsi Wave 1.
func test_back_checkpoint() -> void:
	print("--- mundur ke checkpoint sebelum boss ---")
	var pg = root.get_node("Progress")
	reset_player()
	pg.new_game()
	pg.delete_checkpoint()
	pg.money = 600
	pg.save_checkpoint(6, player)       # setelah boss W5
	pg.money = 1500
	pg.save_checkpoint(10, player)      # sampai di boss W10: checkpoint utama maju
	pg.save_boss_checkpoint(10, player)
	check("checkpoint utama W10, titik mundur W6", pg.checkpoint_wave() == 10 and pg.base_checkpoint_wave() == 6)
	var go = load("res://scripts/ui/game_over.gd").new()
	go.wave_reached = 10
	go.died_in_boss = true
	arena.add_child(go)
	await process_frame
	var texts: Array = []
	for b in go.find_children("*", "Button", true, false):
		texts.append(b.text)
	check("boss W10: tombol 'Ulang dari checkpoint (W6)' ada", go.find_child("BackCheckpoint", true, false) != null and "Ulang dari checkpoint (W6)" in texts)
	check("boss W10: tidak ada 'Ulangi dari Wave 1'", not ("Ulangi dari Wave 1" in texts))
	go.find_child("BackCheckpoint", true, false).pressed.emit()
	await process_frame
	var dlg = go.get_node_or_null("Confirm")
	check("mundur meminta konfirmasi", dlg != null and pg.checkpoint_wave() == 10)
	pg.money = 0
	check("load_base_checkpoint berhasil", pg.load_base_checkpoint())
	check("kembali ke W6 dengan uang saat itu", pg.start_wave == 6 and pg.money == 600)
	check("checkpoint utama jadi W6, checkpoint boss hilang", pg.checkpoint_wave() == 6 and not pg.has_boss_checkpoint())
	go.queue_free()
	arena.get_tree().paused = false
	# kalah di wave biasa (mis. W8, checkpoint W6): hanya 'Lanjut checkpoint', tanpa Wave 1
	var go2 = load("res://scripts/ui/game_over.gd").new()
	go2.wave_reached = 8
	arena.add_child(go2)
	await process_frame
	var texts2: Array = []
	for b in go2.find_children("*", "Button", true, false):
		texts2.append(b.text)
	check("wave biasa: ada 'Lanjut checkpoint (W6)', tanpa 'Ulangi dari Wave 1'", "Lanjut checkpoint (W6)" in texts2 and not ("Ulangi dari Wave 1" in texts2))
	go2.queue_free()
	arena.get_tree().paused = false
	pg.delete_checkpoint()
	check("hapus checkpoint juga menghapus titik mundur", pg.base_checkpoint_wave() == 0)

func test_ammo() -> void:
	print("--- drop amunisi ---")
	await cleanup()
	reset_player()
	var w = player.weapons
	for id in w.ids:
		w.reserves[id] = int(Progress_effective(id).max_reserve)
	var normal: float = waves.ammo_drop_chance()
	check("peluang amunisi normal >= 20% per musuh", normal >= 0.2)
	w.reserves["handgun"] = 2
	check("peluang naik (>= 40%) bila cadangan senjata menipis", waves.ammo_drop_chance() >= 0.4 and waves.ammo_drop_chance() > normal)
	var counts := {"handgun": 0, "tmp": 0, "shotgun": 0, "sniper": 0}
	for i in 400:
		counts[waves._ammo_weapon()] += 1
	print("pembagian drop amunisi (handgun kosong): ", counts)
	check("handgun yang menipis paling sering dapat amunisi", counts["handgun"] > counts["tmp"] and counts["handgun"] > counts["shotgun"] and counts["handgun"] > counts["sniper"])
	# semua sama-sama kosong: peluru umum (handgun/TMP) jauh lebih sering dari peluru langka (shotgun/sniper)
	for id in w.ids:
		w.reserves[id] = 0
	counts = {"handgun": 0, "tmp": 0, "shotgun": 0, "sniper": 0}
	for i in 1000:
		counts[waves._ammo_weapon()] += 1
	print("pembagian drop amunisi (semua kosong): ", counts)
	check("peluru umum lebih sering jatuh dari peluru langka", counts["handgun"] > counts["tmp"] and counts["tmp"] > counts["shotgun"] and counts["tmp"] > counts["sniper"])
	var rare_ok := true
	for i in 200:
		var rid: String = waves._ammo_weapon(true)
		if rid != "shotgun" and rid != "sniper":
			rare_ok = false
	check("drop peluru langka hanya shotgun/sniper", rare_ok)
	for id in w.ids:
		w.reserves[id] = int(Progress_effective(id).max_reserve)
	# simulasi 300 musuh mati: berapa banyak pickup amunisi muncul
	var before := 0
	for n in arena.get_children():
		if n.get_script() != null and str(n.get_script().resource_path).ends_with("pickup.gd") and n.type == "ammo":
			before += 1
	waves.wave = 3
	for i in 300:
		var fake = spawn("basic", 800)
		fake.died.connect(waves._on_died)
		waves.alive += 1
		fake.health.take_damage(99999.0)
	await process_frame
	var ammo := 0
	for n in arena.get_children():
		if n.get_script() != null and str(n.get_script().resource_path).ends_with("pickup.gd") and n.type == "ammo":
			ammo += 1
	print("pickup amunisi dari 300 musuh: ", ammo - before)
	check("300 musuh menjatuhkan >= 50 pickup amunisi (sekitar 25%)", ammo - before >= 50)
	await cleanup()

func Progress_effective(id: String) -> Dictionary:
	return root.get_node("Progress").effective(id)

func test_handgun_role() -> void:
	print("--- peran handgun & TMP ---")
	await cleanup()
	reset_player()
	var w = player.weapons
	var hg: Dictionary = Progress_effective("handgun")
	check("handgun punya interrupt, tidak tembus", bool(hg.get("interrupt", false)) and int(hg.pierce) == 0)
	var weps: Dictionary = root.get_node("GameConfig").WEAPONS
	check("tembus: sniper & shotgun saja (pelet shotgun berhenti di boss)", int(weps.sniper.pierce) > 0 and int(weps.shotgun.pierce) > 0 \
		and not bool(weps.shotgun.pierce_boss) and int(weps.handgun.pierce) == 0 and int(weps.tmp.pierce) == 0)
	# interupsi: windup pink diputus; telegraph merah / poise tinggi tidak
	var e = spawn("basic", 800)
	e.state = "windup"
	e.telegraph = 1
	e.take_hit(1.0, Vector2.LEFT, 0.0, Vector2.ZERO, 0.0, 1.0, 0.35)
	check("peluru handgun memutus windup pink", e.state == "stagger")
	var e2 = spawn("basic", 900)
	e2.state = "windup"
	e2.telegraph = 2
	e2.take_hit(1.0, Vector2.LEFT, 0.0, Vector2.ZERO, 0.0, 1.0, 0.35)
	check("windup merah tidak bisa diputus", e2.state == "windup")
	var e3 = spawn("basic", 1000)
	e3.state = "windup"
	e3.telegraph = 1
	e3.take_hit(1.0, Vector2.LEFT, 0.0, Vector2.ZERO, 0.0, 1.0, 0.0)
	check("TMP (tanpa interrupt) tidak memutus", e3.state == "windup")
	e.state = "windup"
	e.telegraph = 1
	e.stagger_left = 0.0
	e.take_hit(1.0, Vector2.LEFT, 0.0, Vector2.ZERO, 0.0, 1.0, 0.35)
	check("cooldown interupsi mencegah stunlock", e.state == "windup")
	# ukuran pickup TMP lebih kecil
	w.reserves["tmp"] = 0
	player.collect("ammo", "tmp")
	var bal = root.get_node("Balance")
	var want_tmp := int(30.0 * float(weps.tmp.pickup_mags) * bal.ammo_pickup_mags(bal.current_wave()))
	check("pickup TMP = %d peluru (porsi magasin x skala wave)" % want_tmp, int(w.reserves["tmp"]) == want_tmp)
	w.reserves["handgun"] = 0
	player.collect("ammo", "handgun")
	var want_hg := int(12.0 * float(weps.handgun.pickup_mags) * bal.ammo_pickup_mags(bal.current_wave()))
	check("pickup handgun = %d peluru (kurang dari 1 magasin)" % want_hg, int(w.reserves["handgun"]) == want_hg and want_hg < 12)
	w.reserves["shotgun"] = 0
	player.collect("ammo", "shotgun")
	check("pickup shotgun (peluru langka) = 3 butir", int(w.reserves["shotgun"]) == 3)
	w.reserves["sniper"] = 0
	player.collect("ammo", "sniper")
	check("pickup sniper (peluru langka) = 2 butir", int(w.reserves["sniper"]) == 2)
	# tidak ada lagi senjata yang terisi sendiri
	check("handgun tidak lagi punya isi gratis", not hg.has("regen_delay"))
	w.mags["handgun"] = 0
	w.reserves["handgun"] = 0
	for i in 30:
		await physics_frame
	check("handgun kosong tidak terisi sendiri", int(w.reserves["handgun"]) == 0 and int(w.mags["handgun"]) == 0)
	check("belum semua kosong: all_empty() = false", not w.all_empty())
	for id in w.ids:
		w.mags[id] = 0
		w.reserves[id] = 0
	check("semua senjata kosong: all_empty() = true", w.all_empty())
	for id in w.ids:
		w.reserves[id] = int(Progress_effective(id).max_reserve)
	# kontrol cepat: 1 = handgun<->TMP, 2 = shotgun<->sniper
	w.switch_to(w.ids.find("handgun"))
	w.toggle_pair(["handgun", "tmp"])
	check("tombol 1 dari handgun -> TMP", w.current_id() == "tmp")
	w.toggle_pair(["handgun", "tmp"])
	check("tombol 1 lagi: TMP -> handgun", w.current_id() == "handgun")
	w.toggle_pair(["shotgun", "sniper"])
	check("tombol 2 dari handgun -> shotgun", w.current_id() == "shotgun")
	w.toggle_pair(["shotgun", "sniper"])
	check("tombol 2 lagi: shotgun -> sniper", w.current_id() == "sniper")
	w.toggle_pair(["shotgun", "sniper"])
	check("tombol 2 lagi: sniper -> shotgun", w.current_id() == "shotgun")
	w.switch_to(0)
	check("urutan slot bawaan handgun, shotgun, TMP, sniper", w.ids == ["handgun", "shotgun", "tmp", "sniper"])
	await cleanup()

func test_gun_flip() -> void:
	print("--- putaran senjata ---")
	var v = player.get_node("Visual")
	player.aim_angle = PI
	v.sync_state(player)
	check("membidik ke kiri: senjata dibalik vertikal (genggaman tetap di bawah)", v.gun_flip)
	player.aim_angle = 0.0
	v.sync_state(player)
	check("membidik ke kanan: tidak dibalik", not v.gun_flip)
