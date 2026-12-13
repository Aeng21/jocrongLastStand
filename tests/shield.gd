extends SceneTree
## Tes perisai, kontrol (kiri tembak, tahan kanan perisai, kiri saat perisai = tebas balik, C pisau, Q heal),
## blok sempurna anti-spam, ketuk Spasi = senjata sebelumnya, gerak lambat roda senjata, dan petunjuk boss.
## Jalankan: Godot --headless --path . --script res://tests/shield.gd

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

## Tunggu dalam waktu nyata (tidak ikut Engine.time_scale / gerak lambat). Untuk menahan tombol pakai
## frames(n): jumlah frame fisika tidak bisa "terlewat" bila Godot tersendat (frame yang tertinggal dikejar),
## sedangkan jam dinding bisa melompat sebelum game sempat melihat tombolnya.
func wait_real(t: float) -> void:
	await create_timer(t, true, false, true).timeout

func frames(n: int) -> void:
	for i in n:
		await physics_frame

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
	player.health.max_health = 100.0
	player.health.current = 100.0
	player.health.dead = false
	player.health._invuln_left = 0.0
	player.global_position = Vector2(300, 320)
	player.velocity = Vector2.ZERO
	player.dashing = false
	player.shield_up = false
	player.shield_lock = 0.0
	player.stun_t = 0.0
	player.shield_meter = 100.0
	player._perfect_cd = 0.0
	player._perfect_pending = false
	player._counter_t = 0.0
	player._auto_raise = false
	Input.action_release("shoot")
	Input.action_release("melee")
	Input.action_release("block")
	Input.action_release("weapon_wheel")

## Angkat perisai lewat input sungguhan (tahan kanan), lalu tunggu sampai di luar jendela blok sempurna.
func raise_shield() -> void:
	Input.action_press("block")
	await wait(0.4)

func lower_shield() -> void:
	Input.action_release("shoot")
	Input.action_release("block")
	await wait(0.1)

func _initialize() -> void:
	root.get_node("Settings").save_path = "user://test_settings.cfg"
	root.get_node("Progress").save_path = "user://test_checkpoint.json"
	arena = load("res://scenes/arena/arena.tscn").instantiate()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	player = arena.get_node("Player")
	waves = arena.waves
	await test_inputs()
	await test_shield()
	await test_controls()
	await test_counter_slash()
	await test_perfect_anti_spam()
	await test_quick_swap()
	await test_wheel_slow()
	await test_bosses()
	test_hints()
	test_shield_upgrades()
	for f in ["user://test_settings.cfg", "user://test_checkpoint.json"]:
		DirAccess.remove_absolute(f)
	print("SELESAI SHIELD, gagal = %d" % fails)
	quit(1 if fails > 0 else 0)

func _has_event(action: String, key: int, mouse: int) -> bool:
	for ev in InputMap.action_get_events(action):
		if key != 0 and ev is InputEventKey and ev.physical_keycode == key:
			return true
		if mouse != 0 and ev is InputEventMouseButton and ev.button_index == mouse:
			return true
	return false

func test_inputs() -> void:
	print("--- pemetaan input ---")
	check("aksi parry sudah dihapus", not InputMap.has_action("parry"))
	check("klik kiri = tembak", _has_event("shoot", 0, MOUSE_BUTTON_LEFT))
	check("pisau = C + Mouse 4, bukan klik kanan", _has_event("melee", KEY_C, 0) and _has_event("melee", 0, MOUSE_BUTTON_XBUTTON1) and not _has_event("melee", 0, MOUSE_BUTTON_RIGHT))
	check("perisai = klik kanan saja", _has_event("block", 0, MOUSE_BUTTON_RIGHT) and not _has_event("block", 0, MOUSE_BUTTON_LEFT))
	check("Spasi = mode pilih senjata (drag), E = lempar granat & dagang", _has_event("weapon_wheel", KEY_SPACE, 0) and _has_event("throw_grenade", KEY_E, 0) and _has_event("interact", KEY_E, 0) and not _has_event("weapon_wheel", 0, MOUSE_BUTTON_RIGHT))
	check("heal dipindah ke Q", _has_event("item_heal", KEY_Q, 0) and not _has_event("item_heal", KEY_F, 0))
	check("Q tidak lagi dipakai untuk pisau", not _has_event("melee", KEY_Q, 0))

func test_shield() -> void:
	print("--- perisai ---")
	await cleanup()
	reset_player()
	var e = spawn("basic", 700)
	e.stun_left = 99.0
	await raise_shield()
	check("tahan klik kanan saja mengangkat perisai", player.shield_up)
	var mags_before: int = player.weapons.mags[player.weapons.current_id()]
	await wait(0.3)
	check("saat perisai terangkat tidak menembak (peluru tetap)", player.weapons.mags[player.weapons.current_id()] == mags_before)
	# headless: kursor di kiri -> pemain menghadap kiri; sumber di kiri = depan
	var front: Node2D = Node2D.new()
	arena.add_child(front)
	front.global_position = Vector2(player.global_position.x - 40.0, player.global_position.y)
	var m0: float = player.shield_meter
	var res: String = player.receive_attack(10.0, front, true)
	check("serangan dari depan diblok: tanpa damage", res == "blocked" and player.health.current == 100.0)
	check("blok memakai meter (damage x2 = 20)", is_equal_approx(m0 - player.shield_meter, 20.0))
	var back: Node2D = Node2D.new()
	arena.add_child(back)
	back.global_position = Vector2(player.global_position.x + 40.0, player.global_position.y)
	player.health._invuln_left = 0.0
	res = player.receive_attack(10.0, back, true)
	check("serangan dari belakang tetap kena", res == "hit" and player.health.current == 90.0)
	player.health._invuln_left = 0.0
	res = player.receive_attack(10.0, front, false)
	check("serangan bertanda merah (tak bisa diblok) tetap kena", res == "hit" and player.health.current == 80.0)
	# serangan tubuh berat: bisa diblok tapi biaya x3 (bukan x2)
	player.health._invuln_left = 0.0
	player.shield_meter = 100.0
	var hp_heavy: float = player.health.current
	res = player.receive_attack(10.0, front, true, true)
	check("serangan berat diblok: tanpa damage", res == "blocked" and player.health.current == hp_heavy)
	check("blok berat memakai meter damage x3 = 30", is_equal_approx(100.0 - player.shield_meter, 30.0))
	player.shield_meter = 100.0
	player.health._invuln_left = 0.0
	# musuh tidak terkena efek apa pun (tanpa stun)
	var foe = spawn("basic", player.global_position.x - 30.0)
	foe.stun_left = 0.0
	await physics_frame
	player.health._invuln_left = 0.0
	player.receive_attack(10.0, foe, true)
	check("blok biasa tidak membuat musuh terhuyung/stun", foe.stagger_left == 0.0 and foe.stun_left == 0.0)
	# gerak melambat
	player.velocity = Vector2.ZERO
	Input.action_press("move_right")
	await wait(0.6)
	Input.action_release("move_right")
	check("gerak melambat saat perisai terangkat", absf(player.velocity.x) <= float(player.cfg.move_speed) * 0.45)
	await lower_shield()
	check("lepas tombol: perisai turun", not player.shield_up)
	front.queue_free()
	back.queue_free()

	# blok sempurna: baru diangkat -> gratis, dan memberi kabar ke musuh
	await cleanup()
	reset_player()
	var duel = spawn("duelist", 900)
	await physics_frame
	front = Node2D.new()
	arena.add_child(front)
	front.global_position = Vector2(player.global_position.x - 40.0, player.global_position.y)
	Input.action_press("block")
	await physics_frame
	await physics_frame
	var m1: float = player.shield_meter
	var guard0: int = duel.guard
	var res2: String = player.receive_attack(10.0, duel, true)   # src = duelist (posisi di kanan -> belakang)
	player.health._invuln_left = 0.0
	# duelist ada di belakang; gunakan penyerang depan yang meneruskan kabar blok sempurna
	duel.global_position = Vector2(player.global_position.x - 40.0, 316)
	res2 = player.receive_attack(10.0, duel, true)
	check("blok sempurna: gratis (meter tidak berkurang)", res2 == "blocked" and player.shield_meter >= m1 - 0.5)
	check("blok sempurna dikabarkan ke penyerang (guard Duelist -1)", duel.guard == guard0 - 1)
	await lower_shield()
	front.queue_free()

	# peluru pink diblok dan hilang
	await cleanup()
	reset_player()
	await raise_shield()
	var pr: Node2D = load("res://scripts/projectiles/enemy_projectile.gd").new()
	arena.add_child(pr)
	pr.global_position = Vector2(player.global_position.x - 60.0, player.global_position.y - 22.0)
	pr.setup(Vector2.RIGHT, 120.0, 10.0, true, "orb")
	var m2: float = player.shield_meter
	await wait(0.8)
	check("peluru pink dari depan diblok & hilang", not is_instance_valid(pr) or pr.is_queued_for_deletion())
	check("blok peluru tidak melukai", player.health.current == 100.0 and player.shield_meter < m2)
	await lower_shield()

	# meter habis: perisai pecah, sisa damage tembus, pemain terhuyung dan tak bisa memakai perisai
	await cleanup()
	reset_player()
	await raise_shield()
	player.shield_meter = 10.0
	front = Node2D.new()
	arena.add_child(front)
	front.global_position = Vector2(player.global_position.x - 40.0, player.global_position.y)
	res = player.receive_attack(10.0, front, true)
	check("meter tidak cukup: sisa damage tembus (5%)", res == "hit" and is_equal_approx(player.health.current, 95.0))
	check("perisai pecah: terhuyung & terkunci", player.shield_meter == 0.0 and player.stun_t > 0.0 and player.shield_lock > 0.0)
	await lower_shield()
	await wait(1.2)
	check("terhuyung berakhir setelah sekitar 1 detik", player.stun_t <= 0.0)
	Input.action_press("block")
	await wait(0.3)
	check("perisai tidak bisa diangkat selama terkunci", not player.shield_up)
	await lower_shield()
	player.shield_lock = 0.0
	front.queue_free()

	# menahan terus menguras meter, lalu terisi lagi
	reset_player()
	await raise_shield()
	var m3: float = player.shield_meter
	await wait(1.0)
	check("menahan terus menguras meter pelan (~6/detik)", player.shield_meter < m3 - 4.0 and player.shield_meter > m3 - 9.0)
	await lower_shield()
	var m4: float = player.shield_meter
	await wait(2.0)
	check("meter terisi lagi setelah perisai diturunkan", player.shield_meter > m4 + 5.0)

func test_controls() -> void:
	print("--- kontrol: tembak, pisau, heal ---")
	await cleanup()
	reset_player()
	var w = player.weapons
	w.mags[w.current_id()] = 5
	w.cooldown = 0.0
	Input.action_press("shoot")
	await wait(0.15)
	Input.action_release("shoot")
	check("klik kiri saja = menembak", w.mags[w.current_id()] < 5)
	# pisau: tekan tombol C
	var e = spawn("basic", player.global_position.x - 30.0)
	e.stun_left = 99.0
	e.cd = 99.0
	await physics_frame
	e.health.max_health = 5000.0   # supaya tidak mati dan bisa diukur berulang
	e.health.current = 5000.0
	var hp: float = e.health.current
	player._melee_cd = 0.0
	Input.action_press("melee")
	await wait(0.08)
	Input.action_release("melee")
	await wait(0.08)
	check("tombol pisau (C) = tebas pisau", e.health.current < hp)
	# tahan kanan = perisai, dan TIDAK menebas & TIDAK membuka roda senjata
	hp = e.health.current
	player._melee_cd = 0.0
	await raise_shield()
	check("perisai tidak membuka roda senjata", not player.weapon_wheel_open)
	await lower_shield()
	check("mengangkat perisai tidak ikut menebas", e.health.current == hp)
	# klik kanan ditahan => membuka roda senjata, tidak menembak, drag langsung ganti senjata, lepas langsung hilang
	waves.phase = "fighting"   # saat jeda Spasi = mulai wave, roda senjata baru aktif saat bertarung
	waves.queue.append("basic")   # antrean tak kosong + spawn ditahan: wave tidak dianggap selesai
	waves._spawn_cd = 99999.0
	w.mags[w.current_id()] = 5
	w.cooldown = 0.0
	var st = root.get_node("Settings")
	st.slots = ["handgun", "shotgun", "tmp", "sniper"]
	st.slots_changed.emit()
	Input.action_press("weapon_wheel")
	await wait(0.08)
	check("tahan Spasi membuka mode pilih senjata", player.weapon_wheel_open)
	check("roda terbuka: mouse dikunci, kursor tidak dipindah", player._wheel_captured and player._wheel_home == player.weapon_wheel_press_pos)
	# drag ke bawah -> shotgun (slots[1])
	player.apply_weapon_wheel_drag(Vector2(0, 32))
	check("drag ke bawah langsung ganti ke senjata bawah (shotgun)", w.current_id() == "shotgun")
	# drag ke kanan -> tmp (slots[2])
	player.apply_weapon_wheel_drag(Vector2(32, 0))
	check("drag ke kanan langsung ganti ke senjata kanan (tmp)", w.current_id() == "tmp")
	# drag ke kiri -> sniper (slots[3])
	player.apply_weapon_wheel_drag(Vector2(-32, 0))
	check("drag ke kiri langsung ganti ke senjata kiri (sniper)", w.current_id() == "sniper")
	# atur manual atas = sniper -> drag ke atas langsung ke sniper (setelah pindah ke handgun)
	st.assign(0, "sniper")
	player.apply_weapon_wheel_drag(Vector2(-32, 0))   # kiri sekarang handgun (tertukar)
	check("pengaturan arah manual (kiri setelah tukar -> handgun)", w.current_id() == "handgun")
	player.apply_weapon_wheel_drag(Vector2(0, -32))
	check("drag ke atas langsung ganti ke senjata atas manual (sniper)", w.current_id() == "sniper")
	st.slots = ["handgun", "shotgun", "tmp", "sniper"]
	st.slots_changed.emit()
	Input.action_release("weapon_wheel")
	await wait(0.08)
	check("lepas Spasi langsung menutup tampilan roda senjata", not player.weapon_wheel_open)
	check("lepas Spasi melepas kunci mouse", not player._wheel_captured)
	# drag = GERAKAN mouse: kursor mepet kiri layar tetap bisa memilih senjata kiri
	Input.action_press("weapon_wheel")
	await wait(0.08)
	var mv := InputEventMouseMotion.new()
	mv.relative = Vector2(-40.0, 2.0)
	player._input(mv)
	await physics_frame
	await physics_frame
	check("gerak mouse ke kiri (walau kursor di pojok) = senjata kiri (sniper)", w.current_id() == "sniper" and player.weapon_wheel_dir == 3)
	var far := InputEventMouseMotion.new()
	far.relative = Vector2(-300.0, 0.0)   # sudah jauh ke kiri...
	player._input(far)
	var down := InputEventMouseMotion.new()
	down.relative = Vector2(0.0, 60.0)    # ...lalu geser ke bawah secukupnya
	player._input(down)
	await physics_frame
	await physics_frame
	check("setelah jauh ke kiri, geser ke bawah langsung pindah ke senjata bawah (shotgun)", w.current_id() == "shotgun" and player.weapon_wheel_dir == 1)
	Input.action_release("weapon_wheel")
	await wait(0.08)
	check("setelah roda ditutup, gerakan tidak lagi dihitung", player._wheel_rel == Vector2.ZERO)
	# klik kanan ditahan + klik kiri => tidak boleh menembak
	w.mags[w.current_id()] = 5
	w.cooldown = 0.0
	Input.action_press("weapon_wheel")
	await wait(0.1)
	Input.action_press("shoot")
	await wait(0.2)
	Input.action_release("shoot")
	Input.action_release("weapon_wheel")
	check("saat Spasi (roda senjata) ditahan peluru tidak keluar", w.mags[w.current_id()] == 5)
	waves.queue.clear()
	waves.phase = "intermission"
	await cleanup()
	# heal di Q
	reset_player()
	player.health.current = 50.0
	player.inventory.items["heal"] = 1
	# kirim sebagai event input asli (action_press kadang terlewat oleh just_pressed di frame fisika)
	var ev := InputEventAction.new()
	ev.action = "item_heal"
	ev.pressed = true
	Input.parse_input_event(ev)
	await wait(0.1)
	var ev_up := InputEventAction.new()
	ev_up.action = "item_heal"
	ev_up.pressed = false
	Input.parse_input_event(ev_up)
	check("tombol heal (Q) memulihkan HP", player.health.current > 50.0 and player.inventory.count("heal") == 0)

## Masuk fase bertarung (roda senjata hanya aktif saat bertarung; saat jeda Spasi = mulai wave).
func _fighting(on: bool) -> void:
	if on:
		waves.phase = "fighting"
		waves.queue.append("basic")
		waves._spawn_cd = 99999.0
	else:
		waves.queue.clear()
		waves.phase = "intermission"

func test_counter_slash() -> void:
	print("--- tebas balik dari perisai ---")
	await cleanup()
	reset_player()
	var w = player.weapons
	w.mags[w.current_id()] = 5
	w.cooldown = 0.0
	var e = spawn("basic", player.global_position.x - 30.0)   # kursor headless di kiri: musuh di depan
	e.stun_left = 99.0
	e.cd = 99.0
	await physics_frame
	e.health.max_health = 5000.0
	e.health.current = 5000.0
	var hp: float = e.health.current
	player._melee_cd = 0.0
	await raise_shield()
	Input.action_press("shoot")
	await frames(2)
	check("klik kiri saat perisai terangkat = tebas pisau", e.health.current < hp)
	check("tebas balik menurunkan perisai sebentar", not player.shield_up and player._counter_t > 0.0)
	check("tebas balik tidak menembakkan peluru", w.mags[w.current_id()] == 5)
	Input.action_release("shoot")
	await wait(0.35)
	check("perisai naik lagi sendiri karena kanan masih ditahan", player.shield_up)
	check("perisai yang naik sendiri tidak memberi blok sempurna", not player.is_perfect_block_window())
	await lower_shield()
	await wait(0.4)
	check("kanan dilepas: perisai tetap turun", not player.shield_up)
	await cleanup()

## Angkat perisai sebentar (ketuk kanan) lalu turunkan; kembalikan apakah angkatan itu berhak blok sempurna.
func _tap_block(hold_frames := 2, gap_frames := 2) -> bool:
	Input.action_press("block")
	await frames(hold_frames)
	var eligible: bool = player._raise_perfect and player.shield_up
	Input.action_release("block")
	await frames(gap_frames)
	return eligible

func test_perfect_anti_spam() -> void:
	print("--- blok sempurna anti-spam ---")
	await cleanup()
	reset_player()
	var front := Node2D.new()
	arena.add_child(front)
	front.global_position = Vector2(player.global_position.x - 40.0, player.global_position.y)
	# angkatan pertama yang 'siap' berhak blok sempurna
	check("angkatan pertama (siap) berhak blok sempurna", await _tap_block())
	# spam ketuk kanan: perisai tetap naik, tapi tidak pernah berhak blok sempurna
	var any_eligible := false
	var all_raised := true
	for i in 6:
		Input.action_press("block")
		await frames(2)
		all_raised = all_raised and player.shield_up
		any_eligible = any_eligible or player._raise_perfect
		Input.action_release("block")
		await frames(3)
	check("spam perisai: perisai tetap naik tiap ditekan", all_raised)
	check("spam perisai: tidak ada angkatan yang berhak blok sempurna", not any_eligible)
	# serangan pas setelah spam: blok biasa (memakan meter), bukan sempurna
	Input.action_press("block")
	await frames(2)
	var m0: float = player.shield_meter
	var res: String = player.receive_attack(10.0, front, true)
	check("serangan saat spam: diblok tapi BUKAN sempurna (meter berkurang)", res == "blocked" and player.shield_meter < m0 - 5.0)
	Input.action_release("block")
	await frames(2)
	# menunggu > jeda meleset: angkatan baru siap & sempurna
	await wait(1.1)
	check("PARRY siap lagi setelah jeda (HUD)", player.perfect_ready())
	Input.action_press("block")
	await frames(2)
	m0 = player.shield_meter
	player.health._invuln_left = 0.0
	res = player.receive_attack(10.0, front, true)
	check("angkat tepat setelah siap: blok sempurna (meter utuh)", res == "blocked" and player.shield_meter >= m0 - 0.5)
	await wait(0.3)
	Input.action_release("block")
	await frames(2)
	check("blok sempurna yang berhasil: langsung siap lagi (tanpa jeda)", player.perfect_ready())
	# combo beruntun (seperti Duelist, jeda ~0,4 dtk): angkat lagi segera setelah sempurna -> sempurna lagi
	Input.action_press("block")
	await frames(2)
	m0 = player.shield_meter
	player.health._invuln_left = 0.0
	res = player.receive_attack(10.0, front, true)
	check("combo: blok sempurna ke-2 beruntun tetap sempurna", res == "blocked" and player.shield_meter >= m0 - 0.5)
	Input.action_release("block")
	await frames(2)
	Input.action_press("block")
	await frames(2)
	m0 = player.shield_meter
	player.health._invuln_left = 0.0
	res = player.receive_attack(10.0, front, true)
	check("combo: blok sempurna ke-3 beruntun tetap sempurna", res == "blocked" and player.shield_meter >= m0 - 0.5)
	Input.action_release("block")
	await frames(2)
	# meleset: angkat tanpa ada serangan -> 0,6 dtk kemudian (lewat jeda 0,5 tapi < 1 dtk) belum siap
	await wait(1.1)
	reset_player()
	check("angkat tanpa serangan (meleset) masih berhak saat diangkat", await _tap_block(12, 2))
	await wait(0.45)
	check("setelah meleset: lewat 0,5 dtk belum siap (hukuman 1 dtk)", not player.perfect_ready())
	check("setelah meleset: angkatan baru tidak berhak blok sempurna", not await _tap_block())
	await wait(1.1)
	check("setelah jeda hukuman habis: siap lagi", player.perfect_ready() and await _tap_block())
	front.queue_free()
	await cleanup()

func test_quick_swap() -> void:
	print("--- ketuk Spasi = senjata sebelumnya ---")
	await cleanup()
	reset_player()
	var w = player.weapons
	var st = root.get_node("Settings")
	st.slots = ["handgun", "shotgun", "tmp", "sniper"]
	st.slots_changed.emit()
	_fighting(true)
	w.switch_to(w.ids.find("tmp"))
	w.switch_to(w.ids.find("shotgun"))
	check("ganti biasa mencatat senjata sebelumnya", w.prev_id == "tmp")
	Input.action_press("weapon_wheel")
	await frames(2)
	Input.action_release("weapon_wheel")
	await frames(2)
	check("ketuk Spasi: kembali ke senjata sebelumnya (TMP)", w.current_id() == "tmp")
	Input.action_press("weapon_wheel")
	await frames(2)
	Input.action_release("weapon_wheel")
	await frames(2)
	check("ketuk lagi: bolak-balik ke Shotgun", w.current_id() == "shotgun")
	# drag melewati beberapa senjata: 'sebelumnya' = senjata sebelum roda dibuka
	Input.action_press("weapon_wheel")
	await frames(2)
	player.apply_weapon_wheel_drag(Vector2(32, 0))    # tmp
	player.apply_weapon_wheel_drag(Vector2(-32, 0))   # sniper
	await frames(18)
	Input.action_release("weapon_wheel")
	await frames(2)
	check("drag roda: senjata terpilih Sniper", w.current_id() == "sniper")
	check("drag roda: senjata sebelumnya = sebelum roda dibuka (Shotgun), bukan yang dilewati", w.prev_id == "shotgun")
	Input.action_press("weapon_wheel")
	await frames(2)
	Input.action_release("weapon_wheel")
	await frames(2)
	check("ketuk setelah drag: kembali ke Shotgun", w.current_id() == "shotgun")
	# tahan lama tanpa geser = bukan ketuk (tidak ganti senjata)
	Input.action_press("weapon_wheel")
	await frames(24)
	Input.action_release("weapon_wheel")
	await frames(2)
	check("tahan lama tanpa geser: tidak ganti senjata", w.current_id() == "shotgun")
	# Spasi ditahan, roda ditutup perisai lalu terbuka lagi: lepas cepat sesudahnya BUKAN ketuk
	Input.action_press("weapon_wheel")
	await frames(6)
	Input.action_press("block")
	await frames(3)
	Input.action_release("block")
	await frames(3)
	check("roda terbuka lagi setelah perisai turun (Spasi masih ditahan)", player.weapon_wheel_open)
	Input.action_release("weapon_wheel")
	await frames(2)
	check("lepas setelah roda terbuka lagi: tidak dianggap ketuk (senjata tetap)", w.current_id() == "shotgun")
	player._perfect_cd = 0.0
	# saat jeda antar-wave Spasi = mulai wave, bukan ganti senjata
	_fighting(false)
	waves._intermission_t = 0.0   # jeda awal: Spasi belum memulai wave
	Input.action_press("weapon_wheel")
	await frames(2)
	Input.action_release("weapon_wheel")
	await frames(2)
	check("saat jeda: ketuk Spasi tidak ganti senjata", w.current_id() == "shotgun")
	waves._intermission_t = 5.0
	await cleanup()

func test_wheel_slow() -> void:
	print("--- gerak lambat roda senjata ---")
	await cleanup()
	reset_player()
	_fighting(true)
	var lo := float(player.cfg.wheel_slow_scale)
	Input.action_press("weapon_wheel")
	await frames(2)
	check("baru ditekan (masih mungkin ketuk): waktu belum melambat", is_equal_approx(Engine.time_scale, 1.0))
	await frames(26)
	check("ditahan: waktu melambat (%.2f)" % Engine.time_scale, absf(Engine.time_scale - lo) < 0.02)
	await frames(80)
	check("lewat batas 1 dtk: kembali normal walau masih ditahan (%.2f)" % Engine.time_scale, is_equal_approx(Engine.time_scale, 1.0))
	Input.action_release("weapon_wheel")
	await frames(2)
	# geser mouse langsung memicu lambat; dilepas = langsung normal
	Input.action_press("weapon_wheel")
	await frames(2)
	player._wheel_max_drag = 30.0
	await frames(14)
	check("geser: waktu melambat", Engine.time_scale < 0.5)
	Input.action_release("weapon_wheel")
	await frames(2)
	check("lepas: waktu langsung normal", is_equal_approx(Engine.time_scale, 1.0))
	# angkat perisai saat roda terbuka: roda tutup & waktu normal
	Input.action_press("weapon_wheel")
	await frames(26)
	Input.action_press("block")
	await frames(3)
	check("angkat perisai: roda tertutup & waktu normal", not player.weapon_wheel_open and is_equal_approx(Engine.time_scale, 1.0))
	Input.action_release("block")
	Input.action_release("weapon_wheel")
	await frames(2)
	# efek hit-stop/gerak lambat dimatikan pemain: roda tidak melambat
	var st = root.get_node("Settings")
	st.hit_fx = false
	Input.action_press("weapon_wheel")
	await frames(26)
	check("hit_fx mati: roda tidak memperlambat waktu", is_equal_approx(Engine.time_scale, 1.0))
	Input.action_release("weapon_wheel")
	await frames(2)
	st.hit_fx = true
	# dijeda (Esc) saat roda terbuka: waktu kembali normal
	Input.action_press("weapon_wheel")
	await frames(26)
	paused = true
	await wait_real(0.1)
	check("game dijeda saat roda terbuka: waktu normal lagi", is_equal_approx(Engine.time_scale, 1.0))
	paused = false
	Input.action_release("weapon_wheel")
	await frames(3)
	_fighting(false)
	await cleanup()

func test_bosses() -> void:
	print("--- boss tanpa parry ---")
	await cleanup()
	reset_player()
	player.health.max_health = 100000.0
	player.health.current = 100000.0
	var all_ok := true
	for id in waves.BOSS_ORDER:
		if not GameConfig.BOSS_HINTS.has(id):
			all_ok = false
	check("tiap boss punya teks petunjuk", all_ok)
	var s = spawn("shield", 900)
	s.stun_left = 99.0
	await physics_frame
	for i in 3:
		s.on_knife_hit()
	check("Shield Bearer: 3 tebasan pisau memecahkan perisai", s.shield_t > 0.0)
	await cleanup()
	var m = spawn("mirror", 900)
	await physics_frame
	for i in 3:
		m.on_perfect_block()
	check("Mirror: 3 blok sempurna membuatnya terbuka", m.stagger_left > 0.0)
	# peluru Mirror meneruskan blok sempurna ke pemiliknya
	m.stagger_left = 0.0
	var pr: Node2D = load("res://scripts/projectiles/enemy_projectile.gd").new()
	arena.add_child(pr)
	pr.owner_enemy = m
	pr.on_perfect_block()
	check("blok sempurna peluru diteruskan ke penembak", m._perfects == 1)
	await cleanup()

func test_shield_upgrades() -> void:
	print("--- upgrade perisai ---")
	var pg = root.get_node("Progress")
	pg.upgrades = {}
	pg.money = 100000
	var b: Dictionary = pg.shield_stats()
	check("meter perisai dasar 150", is_equal_approx(float(b.max), 150.0))
	check("durabilitas lv1: +20%", pg.buy_upgrade("shield", "durability") and is_equal_approx(float(pg.shield_stats().max), 180.0))
	check("pemulihan lv1: isi ulang +25% & jeda -0,1", pg.buy_upgrade("shield", "recovery")
		and is_equal_approx(float(pg.shield_stats().regen), float(b.regen) * 1.25)
		and is_equal_approx(float(pg.shield_stats().delay), float(b.delay) - 0.1))
	for i in 10:
		pg.buy_upgrade("shield", "durability")
	check("durabilitas maksimal lv5 (x2 = 300)", pg.level("shield", "durability") == 5 and is_equal_approx(float(pg.shield_stats().max), 300.0))
	check("upgrade perisai tidak mengubah upgrade senjata", pg.level("handgun", "damage") == 0)
	pg.upgrades = {}

func test_hints() -> void:
	print("--- petunjuk setelah 3x kalah ---")
	var pg = root.get_node("Progress")
	pg.new_game()
	pg.record_boss_loss("warden")
	pg.record_boss_loss("warden")
	check("2 kali kalah: belum ada petunjuk", pg.boss_hint("warden") == "")
	pg.record_boss_loss("warden")
	check("3 kali kalah: petunjuk muncul", pg.boss_hint("warden") != "")
	check("petunjuk hanya untuk boss yang sama", pg.boss_hint("matron") == "")
	# disimpan di checkpoint
	var p = arena.get_node("Player")
	pg.save_checkpoint(6, p)
	pg.new_game()
	check("new_game mereset hitungan kalah", pg.boss_hint("warden") == "")
	pg.continue_game()
	check("hitungan kalah ikut tersimpan di checkpoint", pg.boss_hint("warden") != "")
	# muncul di HUD saat boss spawn & hilang setelah boss dikalahkan
	var hud = arena.get_node("HUD")
	var b = waves.SCRIPTS["warden"].new()
	arena.add_child(b)
	hud.bind_boss(b)
	check("petunjuk TIDAK tampil di HUD saat boss muncul (hanya di game over)", hud.get_node_or_null("Root/HintLabel") == null)
	pg.clear_boss_losses("warden")
	check("kalahkan boss: hitungan kalah dihapus", pg.boss_hint("warden") == "")
	b.queue_free()
	# game over memuat petunjuk
	pg.record_boss_loss("matron")
	pg.record_boss_loss("matron")
	pg.record_boss_loss("matron")
	var go = load("res://scripts/ui/game_over.gd").new()
	go.wave_reached = 10
	go.hint = pg.boss_hint("matron")
	arena.add_child(go)
	var found := false
	for l in go.find_children("*", "Label", true, false):
		if l.text.begins_with("PETUNJUK"):
			found = true
	check("layar game over menampilkan petunjuk", found)
	go.queue_free()
	arena.get_tree().paused = false
	pg.delete_checkpoint()
