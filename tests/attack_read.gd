extends SceneTree
## Tes keterbacaan serangan musuh tanpa tanda UI: kelas serangan fatal (ancang-ancang lebih panjang,
## tidak dipendekkan agresi wave), pose tarik -> tahan -> lepas, antrean ancang-ancang kroco,
## tempo Duelist / Mirror, bantuan tanda serangan (bawaan mati), suara ancang-ancang, dan teks petunjuk.
## Jalankan: Godot --headless --path . --script res://tests/attack_read.gd

var EV   # dimuat saat runtime (setelah autoload terdaftar)

var fails := 0
var arena
var player
var waves
var st

func check(name: String, cond: bool) -> void:
	print(("PASS  " if cond else "FAIL  ") + name)
	if not cond:
		fails += 1

func wait(t: float) -> void:
	await create_timer(t).timeout

func _initialize() -> void:
	EV = load("res://scripts/components/enemy_visuals.gd")
	st = root.get_node("Settings")
	st.save_path = "user://test_settings.cfg"
	root.get_node("Progress").save_path = "user://test_checkpoint.json"
	arena = load("res://scenes/arena/arena.tscn").instantiate()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	player = arena.get_node("Player")
	waves = arena.waves
	player.health.max_health = 100000.0
	player.health.current = 100000.0
	test_cues_setting()
	await test_fatal_floors()
	await test_hold_pose()
	await test_attack_queue()
	await test_parry_stagger()
	await test_duelist()
	await test_duelist_lunge()
	await test_duelist_combo()
	await test_duelist_dash()
	await test_mirror_tempo()
	await test_duelist_playable()
	await test_duelist_spam()
	test_texts()
	for f in ["user://test_settings.cfg", "user://test_checkpoint.json"]:
		DirAccess.remove_absolute(f)
	print("SELESAI ATTACK_READ, gagal = %d" % fails)
	quit(1 if fails > 0 else 0)

func spawn(id: String, x: float):
	var e = waves.SCRIPTS[id].new()
	arena.add_child(e)
	e.global_position = Vector2(x, 316)
	return e

func clear_enemies() -> void:
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	await physics_frame
	await physics_frame

func test_cues_setting() -> void:
	print("--- bantuan tanda serangan ---")
	var fresh = load("res://autoload/settings.gd").new()
	check("bawaan: tanda serangan di atas kepala MATI", fresh.attack_cues == false)
	fresh.free()
	st.set_attack_cues(true)
	var cf := ConfigFile.new()
	cf.load(st.save_path)
	check("pilihan tanda serangan tersimpan", bool(cf.get_value("display", "attack_cues", false)))
	st.set_attack_cues(false)
	var sfx = root.get_node("Sfx")
	check("suara ancang-ancang biasa & fatal tersedia", sfx._sounds.has("enemy_windup") and sfx._sounds.has("enemy_windup_fatal"))

func test_fatal_floors() -> void:
	print("--- ancang-ancang fatal ---")
	await clear_enemies()
	var k = spawn("heavy", 900)
	await physics_frame
	k.aggression = 0.3   # agresi ekstrem (jauh di atas wave 50)
	k._begin_windup("swing", float(k.cfg.windup), true)
	var normal_t: float = k.state_t
	check("kroco serangan biasa tetap tipis (%.2f dtk, boleh memendek)" % normal_t, normal_t < 0.45 and normal_t >= 0.28 - 0.001)
	check("serangan biasa bukan fatal", not k.fatal_windup)
	k.state = "idle"
	k._begin_windup("slam", float(k.cfg.slam_windup), false)
	check("slam Heavy = fatal", k.fatal_windup)
	check("slam Heavy tetap panjang walau agresi ekstrem (%.2f dtk >= 0,8)" % k.state_t, k.state_t >= float(k.cfg.slam_windup) * 0.85 - 0.001)
	k.state = "idle"
	k._begin_windup("x", 0.2, false)
	check("serangan fatal kroco minimal 0,60 dtk", k.state_t >= 0.60 - 0.001)
	k.state = "idle"
	k._begin_windup("x", 0.2, false, false)
	check("tembakan kecil tanpa tanda (bukan fatal) cukup 0,40 dtk", not k.fatal_windup and is_equal_approx(k.state_t, 0.40))
	var b = spawn("warden", 1100)
	await physics_frame
	b.aggression = 0.3
	b._begin_windup("slam", 1.0, false)
	check("boss: slam fatal tidak dipendekkan agresi (%.2f dtk)" % b.state_t, b.state_t >= 0.85 - 0.001)
	b._begin_windup("charge", 1.0, true, true, true)
	check("boss: charge (berat) juga fatal & panjang", b.fatal_windup and b.state_t >= 0.85 - 0.001)
	b._begin_windup("x", 0.2, false)
	check("boss: serangan fatal minimal 0,75 dtk", b.state_t >= 0.75 - 0.001)
	b._begin_windup("swipe", 0.8, true)
	check("boss: serangan biasa tetap boleh dipercepat agresi", not b.fatal_windup and b.state_t < 0.8 * 0.85)
	await clear_enemies()

func test_hold_pose() -> void:
	print("--- pose tarik -> tahan -> lepas ---")
	var hold := float(root.get_node("GameConfig").ATTACK_READ.hold)
	var win := float(player.cfg.shield_perfect_window)
	check("jendela blok sempurna 0,20 dtk (%.2f)" % win, is_equal_approx(win, 0.20))
	# manusia butuh ~0,2 dtk dari melihat sampai menekan: klik setelah melihat pose diam harus masih sempurna
	check("lama 'tahan' (%.2f) > reaksi manusia 0,2 dan klik hasil reaksi masuk jendela" % hold,
		hold - 0.2 > 0.0 and hold - 0.2 < win)
	var e = spawn("basic", 900)
	await physics_frame
	e.state = "windup"
	e.windup_total = 0.6
	e.state_t = 0.4
	var early: float = EV.windup_progress(e)
	e.state_t = hold + 0.02
	var before_hold: float = EV.windup_progress(e)
	e.state_t = hold * 0.5
	var in_hold: float = EV.windup_progress(e)
	check("awal ancang-ancang: pose baru sebagian (%.2f)" % early, early > 0.0 and early < 0.6)
	check("sebelum fase tahan: pose belum puncak (%.2f)" % before_hold, before_hold < 1.0)
	check("fase tahan: pose terkunci di puncak", is_equal_approx(in_hold, 1.0) and EV.in_windup_hold(e))
	e.windup_total = 0.2   # ancang-ancang sangat singkat: fase tahan tidak menelan seluruh gerakan
	e.state_t = 0.15
	check("ancang-ancang singkat tetap punya gerakan tarik", EV.windup_progress(e) < 1.0)
	e.state = "idle"
	await clear_enemies()

func _perfect_vs(e) -> void:
	player.global_position = Vector2(400, 320)
	player.velocity = Vector2.ZERO
	player.shield_meter = 1000.0
	player.health._invuln_left = 0.0
	player._perfect_cd = 0.0
	player.facing = 1 if e.global_position.x > 400.0 else -1
	Input.action_press("block")
	await physics_frame
	await physics_frame
	var r: String = player.receive_attack(10.0, e, true)
	check("  (blok sempurna terjadi: %s)" % r, r == "blocked" and player._perfect_landed)
	Input.action_release("block")
	await physics_frame

func test_parry_stagger() -> void:
	print("--- blok sempurna membuat kroco terhuyung ---")
	await clear_enemies()
	var k = spawn("basic", 360)
	await physics_frame
	await _perfect_vs(k)
	check("kroco biasa terhuyung ~1 dtk (%.2f)" % k.stagger_left, k.stagger_left > 0.9 and k.state == "stagger")
	k.queue_free()
	var h = spawn("heavy", 360)
	await physics_frame
	await _perfect_vs(h)
	check("kroco berat terhuyung lebih singkat ~0,5 dtk (%.2f)" % h.stagger_left, h.stagger_left > 0.4 and h.stagger_left <= 0.5)
	h.queue_free()
	# penembak jarak jauh: tidak terhuyung, pelurunya memantul balik dan melukai dia
	var rg = spawn("ranged", 360)
	await physics_frame
	rg.cd = 99.0
	rg.facing = 1
	rg.shoot(-6.0, Vector2.RIGHT, 200.0, 10.0, true)
	var pj = null
	for n in get_nodes_in_group("enemy_projectiles"):
		pj = n
	pj.global_position = Vector2(392, 300)
	pj.velocity = Vector2.ZERO   # diam di depan pemain: blok sempurna dipicu manual di bawah
	player.global_position = Vector2(400, 320)
	player.velocity = Vector2.ZERO
	player.shield_meter = 1000.0
	player.health._invuln_left = 0.0
	player._perfect_cd = 0.0
	player.facing = -1
	Input.action_press("block")
	await physics_frame
	await physics_frame
	var hp0: float = rg.health.current
	var rr: String = player.receive_attack(10.0, pj, true)
	Input.action_release("block")
	check("  (blok sempurna peluru terjadi: %s)" % rr, rr == "blocked" and player._perfect_landed)
	check("penembak jarak jauh TIDAK terhuyung oleh blok sempurna", rg.stagger_left == 0.0 and rg.state != "stagger")
	check("peluru dipantulkan (tidak lagi melukai pemain)", pj.reflected and not pj.blockable and pj.velocity.x < 0.0)
	var hp_player: float = player.health.current
	for i in 40:
		await physics_frame
	check("peluru pantulan melukai penembaknya (%.1f -> %.1f)" % [hp0, rg.health.current], rg.health.current < hp0)
	check("damage pantulan = damage asli x pengali (tidak ganda): 30", is_equal_approx(hp0 - rg.health.current, 10.0 * float(root.get_node("GameConfig").ATTACK_READ.parry_reflect_dmg)))
	check("pemain tidak terluka oleh peluru pantulan", player.health.current >= hp_player)
	rg.queue_free()
	var b = spawn("warden", 360)
	await physics_frame
	await _perfect_vs(b)
	check("boss tidak terhuyung oleh blok sempurna", b.stagger_left == 0.0)
	check("boss tersentak 0,3 dtk (%.2f)" % b.flinch_left, b.flinch_left > 0.2 and b.flinch_left <= 0.3)
	# tersentak = ancang-ancang berhenti sesaat (tidak dibatalkan)
	b.flinch_left = 0.0
	b._flinch_cd = 0.0
	b.cd = 99.0
	b._begin_windup("swipe", 0.8, true)
	b.flinch_left = 0.3
	var st0: float = b.state_t
	await wait(0.15)
	check("selama tersentak, ancang-ancang berhenti (tidak batal)", b.state == "windup" and is_equal_approx(b.state_t, st0))
	await wait(0.3)
	check("setelah tersentak, ancang-ancang lanjut", b.state_t < st0 or b.state != "windup")
	# anti dikunci: sentakan berikutnya baru boleh setelah 1,5 dtk
	b.state = "idle"
	b.flinch_left = 0.0
	b._flinch_cd = 0.0
	b._parry_flinch()
	b.flinch_left = 0.0
	b._parry_flinch()
	check("sentakan kedua dalam 1,5 dtk diabaikan", b.flinch_left == 0.0)
	# seruduk: tidak tersentak (celahnya menabrak dinding)
	b._flinch_cd = 0.0
	b.state = "charge"
	b._parry_flinch()
	check("seruduk tidak dihentikan sentakan", b.flinch_left == 0.0)
	b.state = "idle"
	await clear_enemies()
	# Duelist: tersentak di tiap blok sempurna, juga di tengah combo
	var d = spawn("duelist", 360)
	await physics_frame
	d.cd = 99.0
	d.state = "windup"
	d.on_perfect_block()
	var f1: bool = d.flinch_left > 0.0
	d.flinch_left = 0.0
	d.on_perfect_block()
	check("Duelist tersentak di tiap blok sempurna (combo B)", f1 and d.flinch_left > 0.0 and d.guard == 1)
	await clear_enemies()

func test_attack_queue() -> void:
	print("--- antrean ancang-ancang kroco ---")
	await clear_enemies()
	var mobs: Array = []
	for i in 5:
		mobs.append(spawn("basic", 700 + i * 40))
	await physics_frame
	var started := 0
	for m in mobs:
		m.state = "idle"
		m._begin_windup("swing", 0.5, true)
		if m.state == "windup":
			started += 1
	var cap := int(root.get_node("GameConfig").ATTACK_READ.max_windup_mobs)
	check("maks. %d kroco ancang-ancang bersamaan (mulai: %d)" % [cap, started], started == cap)
	check("kroco yang ditolak menunggu giliran (cd > 0)", mobs[4].state != "windup" and mobs[4].cd > 0.0)
	await clear_enemies()
	var heavies: Array = []
	for i in 3:
		heavies.append(spawn("heavy", 700 + i * 60))
	await physics_frame
	var fatal_started := 0
	for h in heavies:
		h.state = "idle"
		h._begin_windup("slam", 0.9, false)
		if h.state == "windup":
			fatal_started += 1
	check("maks. 1 kroco ancang-ancang serangan FATAL bersamaan (mulai: %d)" % fatal_started, fatal_started == 1)
	heavies[1].state = "idle"
	heavies[1]._begin_windup("swing", 0.5, true)
	check("serangan biasa tetap boleh saat ada 1 fatal", heavies[1].state == "windup")
	# boss tidak ikut antre
	var b = spawn("warden", 1150)
	await physics_frame
	b._begin_windup("slam", 1.0, false)
	check("boss tidak dibatasi antrean kroco", b.state == "windup")
	# combo lanjutan (dari state attack) tidak ditolak
	await clear_enemies()
	var many: Array = []
	for i in 3:
		many.append(spawn("basic", 700 + i * 40))
	var bz = spawn("berserker", 900)
	await physics_frame
	for m in many:
		m.state = "idle"
		m._begin_windup("swing", 0.5, true)
	bz.state = "attack"
	bz._begin_windup("swing2", 0.25, true)
	check("tebasan lanjutan combo tidak ikut antre", bz.state == "windup")
	await clear_enemies()

func test_duelist() -> void:
	print("--- Duelist: tempo tetap & tusukan terbaca ---")
	await clear_enemies()
	player.global_position = Vector2(400, 320)
	var d = spawn("duelist", 620)
	await physics_frame
	d.aggression = 0.3
	d.phase = 1
	d._begin_windup("c1", float(d._tempo()[0]), true, true, false, true)
	check("combo tebasan pertama bertempo tetap 0,60 dtk walau agresi tinggi (%.2f)" % d.state_t, is_equal_approx(d.state_t, 0.60))
	d.phase = 3
	d._begin_windup("c2", float(d._tempo()[1]), true, true, false, true)
	check("fase 3 tetap terbaca: jeda tebasan 0,44 dtk (%.2f)" % d.state_t, is_equal_approx(d.state_t, 0.44))
	check("jeda tebasan lebih lama dari jeda siap blok sempurna (0 setelah berhasil)", d.state_t > float(root.get_node("GameConfig").ATTACK_READ.hold))
	# tusukan: melangkah maju SELAMA ancang-ancang, bukan meloncat saat memukul
	d.phase = 1
	d.state = "idle"
	d.global_position.x = 620.0
	d._face_player()
	d._start_thrust(d.THRUST_WINDUP)
	var x0: float = d.global_position.x
	await wait(0.35)
	var x_mid: float = d.global_position.x
	check("tusukan: sudah melangkah maju di tengah ancang-ancang (%.0f px)" % (x0 - x_mid), x0 - x_mid > 60.0)
	check("tusukan: masih ancang-ancang saat langkah selesai", d.state == "windup" and d.attack_kind == "thrust")
	while d.state == "windup":
		await physics_frame
	check("tusukan: dash tipis saat memukul menutup sisa jarak (%.0f px)" % (x_mid - d.global_position.x),
		x_mid - d.global_position.x > 20.0 and _front_gap(d) <= 70.0)
	await clear_enemies()

## Combo Duelist terbaca: jeda kuda-kuda antar tebasan, atas/bawah bergantian, penutup lebih lama.
func test_duelist_combo() -> void:
	print("--- Duelist: combo terbaca ---")
	await clear_enemies()
	player.global_position = Vector2(400, 320)
	player.velocity = Vector2.ZERO
	var d = spawn("duelist", 345)
	await physics_frame
	d.aggression = 0.3
	d.phase = 3
	d.cd = 99.0
	d._face_player()
	d._combo_windup(1)
	var hits: Array = []
	var kinds: Array = []
	var gap_seen := false
	var was_windup := true
	var t := 0.0
	while t < 6.0:
		await physics_frame
		t += 1.0 / 60.0
		player.health.current = player.health.max_health
		player.health._invuln_left = 0.0
		if d.state == "cgap":
			gap_seen = true
		var w: bool = d.state == "windup"
		if was_windup and not w:
			hits.append(t)
			kinds.append(d.combo_variant(String(d.last_attack)))
		was_windup = w
		if d.state == "recover" or d.state == "idle":
			break
	check("fase 3: combo 4 tebasan (%d)" % hits.size(), hits.size() == 4)
	check("tebasan bergantian atas/bawah, terakhir penutup %s" % str(kinds), kinds == ["high", "low", "high", "final"])
	check("ada jeda kembali kuda-kuda antar tebasan", gap_seen)
	var ok := hits.size() == 4
	for i in range(1, hits.size()):
		var dt: float = hits[i] - hits[i - 1]
		if dt < 0.55:
			ok = false
	check("jarak antar tebasan >= 0,55 dtk walau agresi tinggi", ok)
	if hits.size() == 4:
		check("penutup ditarik lebih lama (%.2f vs %.2f)" % [hits[3] - hits[2], hits[2] - hits[1]], hits[3] - hits[2] > hits[2] - hits[1] + 0.15)
	d.phase = 1
	check("fase 1: 3 tebasan", d._combo_total() == 3)
	await clear_enemies()

## Jarak dari ujung depan Duelist ke tepi badan pemain (px).
func _front_gap(d) -> float:
	var hb: Rect2 = player.get_hurtbox()
	var x0: float = d.global_position.x + d.facing * d.width * 0.5
	return (hb.position.x - x0) if d.facing > 0 else (x0 - hb.end.x)

## Serangan fatal Duelist: tusukan kilat 3x bolak-balik, tak bisa diblok, ada jeda bidik ulang.
func test_duelist_dash() -> void:
	print("--- Duelist: tusukan kilat (fatal) ---")
	await clear_enemies()
	player.global_position = Vector2(400, 320)
	player.velocity = Vector2.ZERO
	player.shield_meter = 1000.0
	var d = spawn("duelist", 650)
	await physics_frame
	d.phase = 1
	d.aggression = 0.3
	d.cd = 0.0
	d._face_player()
	d._dash_left = d.DASH_COUNT
	d._begin_windup("dashthrust", d.DASH_WINDUP, false, true, false, true)
	check("tusukan kilat = serangan fatal tak bisa diblok", d.fatal_windup and d.telegraph == 2)
	check("ancang-ancang pertama panjang walau agresi tinggi (%.2f dtk)" % d.state_t, d.state_t >= 0.85)
	check("ada di deck Duelist semua fase", d._deck().has("dash"))
	Input.action_press("block")   # perisai diangkat: tetap harus kena
	var hp0: float = player.health.current
	var hits := 0
	var dashes := 0
	var dirs := []
	var reaims := []
	var crossed := 0
	var side := signf(d.global_position.x - player.global_position.x)
	var prev_state := ""
	var reaim_t := 0.0
	var t := 0.0
	while t < 6.0:
		await physics_frame
		t += 1.0 / 60.0
		player.global_position.x = 400.0
		player.shield_meter = 1000.0
		player.health._invuln_left = 0.0
		if player.health.current < hp0:
			hits += 1
			hp0 = player.health.current
		if d.state == "dashthrust" and prev_state != "dashthrust":
			dashes += 1
			dirs.append(d.facing)
			if prev_state == "windup" and dashes > 1:
				reaims.append(reaim_t)
		if d.state == "windup":
			reaim_t += 1.0 / 60.0
		else:
			reaim_t = 0.0
		var sd := signf(d.global_position.x - player.global_position.x)
		if sd != 0.0 and sd != side:
			crossed += 1
			side = sd
		prev_state = d.state
		if d.state == "recover" and dashes >= 3:
			break
	Input.action_release("block")
	print("  lesatan=%d arah=%s kena=%d menembus=%d bidik_ulang=%s" % [dashes, str(dirs), hits, crossed, str(reaims)])
	check("melesat 3x", dashes == 3)
	check("bolak-balik (arah berganti tiap lesatan)", dirs.size() == 3 and dirs[0] != dirs[1] and dirs[1] != dirs[2])
	check("menembus pemain tiap lesatan", crossed >= 3)
	check("perisai tidak menahannya (kena %dx)" % hits, hits >= 2)
	check("tiap lesatan didahului bidik ulang >= 0,45 dtk", reaims.size() == 2 and reaims.min() >= 0.45)
	check("setelah lesatan terakhir terbuka (recover)", d.state == "recover" and d.state_t > 0.5)
	# dash pemain menembus lesatan = lolos
	d.state = "idle"
	d.global_position.x = 650.0
	d._face_player()
	d._dash_left = 1
	d._start_dash()
	hp0 = player.health.current
	for i in 40:
		player.dashing = true
		player._dash_left = 1.0
		player.dash_dir = 0
		player.global_position.x = 400.0
		await physics_frame
	player.dashing = false
	player._dash_left = 0.0
	check("dash pemain menghindari tusukan kilat", player.health.current == hp0)
	await clear_enemies()

func test_duelist_lunge() -> void:
	print("--- Duelist: dash tipis menjangkau pemain ---")
	await clear_enemies()
	player.global_position = Vector2(400, 320)
	player.velocity = Vector2.ZERO
	var d = spawn("duelist", 520)
	await physics_frame
	d.phase = 1
	d._face_player()
	var gap0 := _front_gap(d)
	var hp0: float = player.health.current
	player.health._invuln_left = 0.0
	d._execute("c1")
	check("tebasan combo: dash maju saat pemain sedikit di luar jangkauan (jarak %.0f -> %.0f)" % [gap0, _front_gap(d)],
		gap0 > 56.0 and _front_gap(d) <= 56.0)
	check("tebasan combo yang menjangkau benar-benar kena", player.health.current < hp0)
	# terlalu jauh: dash dibatasi (tidak menjadi teleport)
	d.state = "idle"
	d.global_position.x = 900.0
	d._face_player()
	var x_far: float = d.global_position.x
	d._execute("c1")
	check("dash dibatasi 70 px untuk tebasan (maju %.0f)" % (x_far - d.global_position.x),
		x_far - d.global_position.x <= 70.5 and x_far - d.global_position.x > 60.0)
	# pemain sudah di belakang (dash melewati): tidak mengejar ke belakang
	d.state = "idle"
	d.global_position.x = 520.0
	d.facing = 1
	var x_b: float = d.global_position.x
	d._execute("thrust")
	check("pemain di belakang: tidak dash mundur (lolos tetap lolos)", is_equal_approx(d.global_position.x, x_b))
	await clear_enemies()

func test_mirror_tempo() -> void:
	print("--- Mirror: ritme bidik tetap ---")
	await clear_enemies()
	var m = spawn("mirror", 900)
	await physics_frame
	m.aggression = 0.3
	m._begin_windup("sniper", float(m.WINDUP.sniper), true, true, false, true)
	check("bidikan sniper Mirror tidak dipercepat agresi (%.2f)" % m.state_t, is_equal_approx(m.state_t, float(m.WINDUP.sniper)))
	await clear_enemies()

func test_texts() -> void:
	print("--- teks tanpa warna tanda ---")
	var gc = root.get_node("GameConfig")
	var bad := []
	for id in gc.BOSS_HINTS:
		var t := String(gc.BOSS_HINTS[id]).to_lower()
		if t.contains("pink") or t.contains("(oranye)") or t.contains("(merah"):
			bad.append(id)
	check("petunjuk boss tidak lagi bergantung pada warna tanda %s" % str(bad), bad.is_empty())
	var tut = load("res://scripts/arena/tutorial.gd").new()
	var titles: Array = tut.steps().map(func(s): return String(s.title))
	check("tutorial mengajarkan membaca gerakan", titles.has("Membaca serangan") and not titles.has("Tanda warna serangan"))
	tut.free()

## Bot pemain: angkat perisai TEPAT saat Duelist diam di puncak ancang-ancang, turunkan setelah pukulan.
## Membuktikan seluruh rantai (pose tahan + tempo tetap + blok sempurna anti-spam) bisa memecah Guard.
func test_duelist_playable() -> void:
	print("--- Duelist bisa dikalahkan dengan membaca gerakan ---")
	await clear_enemies()
	player.global_position = Vector2(400, 320)
	player.velocity = Vector2.ZERO
	player.shield_meter = 1000.0
	player._perfect_cd = 0.0
	var d = spawn("duelist", 340)   # kursor headless di kiri: pemain menghadap kiri
	await physics_frame
	var holding := false
	var hold_seen := 0.0   # lama bot sudah melihat pose diam (reaksi manusia ~0,2 dtk)
	var perfects := 0
	var opened := false
	var t := 0.0
	while t < 14.0 and not opened:
		await physics_frame
		t += 1.0 / 60.0
		player.shield_meter = 1000.0
		player.health._invuln_left = 0.0
		var hold_now: bool = d.state == "windup" and EV.in_windup_hold(d) and not (String(d.attack_kind) in d.NON_HARMFUL) and d.attack_kind != "dashthrust"
		hold_seen = hold_seen + 1.0 / 60.0 if hold_now else 0.0
		if hold_now and not holding and hold_seen >= 0.2:
			Input.action_press("block")
			holding = true
		elif holding and d.state != "windup":
			Input.action_release("block")
			holding = false
		if d.guard < 3 - perfects:
			perfects = 3 - d.guard
		# bot tidak bisa memutar badan (kursor headless di kiri): setelah Tusukan Kilat menembus,
		# kembalikan Duelist ke depan bot. Yang diuji di sini hanya blok sempurna.
		if d.state == "idle" and d.global_position.x > player.global_position.x:
			d.global_position.x = player.global_position.x - 60.0
		opened = d.stagger_left > 0.0 and d.guard <= 0
	Input.action_release("block")
	check("bot pembaca gerakan memecah Guard Duelist lewat blok sempurna (%d/3 dalam %.1f dtk)" % [perfects, t], opened)
	await clear_enemies()

## Pembanding: bot yang hanya spam ketuk perisai (tanpa membaca gerakan) tidak boleh memecah Guard.
func test_duelist_spam() -> void:
	print("--- spam perisai tidak memecah Guard ---")
	await clear_enemies()
	player.global_position = Vector2(400, 320)
	player.velocity = Vector2.ZERO
	player._perfect_cd = 0.0
	var d = spawn("duelist", 340)
	await physics_frame
	var t := 0.0
	var f := 0
	while t < 12.0:
		await physics_frame
		t += 1.0 / 60.0
		f += 1
		player.shield_meter = 1000.0
		player.health._invuln_left = 0.0
		player.health.current = player.health.max_health
		if f % 12 == 0:
			Input.action_press("block")
		elif f % 12 == 4:
			Input.action_release("block")
	Input.action_release("block")
	check("bot spam ketuk perisai (tiap 0,2 dtk) gagal memecah Guard (sisa %d)" % d.guard, d.guard >= 2)
	await clear_enemies()
