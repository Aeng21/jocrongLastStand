extends CharacterBody2D
## Pemain: lari, lompat, menunduk, dash (kebal singkat), perisai, pisau, item, granat.

signal died
signal grenade_changed

const GRENADE := preload("res://scripts/projectiles/grenade.gd")
const FURY := preload("res://scripts/player/fury.gd")
const FURY_VISUAL := preload("res://scripts/player/fury_visual.gd")
const EMBER_TRAIL := preload("res://scripts/effects/ember_trail.gd")
const BAZOOKA := preload("res://scripts/player/bazooka.gd")
const BAZOOKA_VISUAL := preload("res://scripts/player/bazooka_visual.gd")

@onready var shape_node: CollisionShape2D = $CollisionShape2D
@onready var visual: Node2D = $Visual
@onready var health: HealthComponent = $Health
@onready var camera: Camera2D = $Camera2D
@onready var weapons = $Weapons
@onready var inventory = $Inventory

var cfg: Dictionary
var facing := 1
var crouching := false
var dashing := false
var dash_dir := 1
var aim_angle := 0.0
var shield_meter := 100.0
var shield_up := false
var shield_lock := 0.0       # >0: perisai pecah, tidak bisa dipakai
var stun_t := 0.0            # >0: terhuyung (perisai pecah)
var block_flash := 0.0
var _raise_t := 0.0
var _regen_delay := 0.0
# Blok sempurna anti-spam (lihat _start_raise / _resolve_perfect)
var _raise_perfect := false    # angkatan perisai saat ini berhak atas jendela blok sempurna
var _perfect_cd := 0.0         # >0: blok sempurna belum siap lagi
var _perfect_pending := false  # angkatan berhak & jendelanya belum selesai dinilai
var _perfect_landed := false   # ada serangan yang kena blok sempurna di angkatan ini
var _dodged_srcs := {}         # penyerang yang sudah dihitung "menghindar" pada dash ini (satu peluru = satu hitungan)
var _counter_t := 0.0          # >0: baru tebas balik dari perisai, perisai belum bisa naik
var _auto_raise := false       # perisai naik lagi sendiri setelah tebas balik (tanpa blok sempurna)
# Roda / ganti cepat senjata (tombol weapon_wheel)
var _wheel_start_ms := 0
var _wheel_start_id := ""
var _wheel_max_drag := 0.0
var _wheel_slow_on_ms := -1    # waktu nyata saat mulai melambat (-1 = belum)
var _wheel_key_prev := false   # tombol roda ditahan pada frame fisika sebelumnya
var _wheel_fresh := false      # roda dibuka oleh tekanan BARU (bukan terbuka lagi karena tombol masih ditahan)
var weapon_wheel_open := false
var weapon_wheel_origin := Vector2(320.0, 180.0)
var weapon_wheel_press_pos := Vector2.ZERO   # posisi kursor saat roda dibuka
var _wheel_home := Vector2.ZERO               # posisi kursor asli (dikembalikan saat roda ditutup)
var _wheel_rel := Vector2.ZERO                # total GERAKAN mouse selama roda terbuka (= drag)
var _wheel_captured := false                  # mouse dikunci selama roda terbuka
var weapon_wheel_drag := Vector2.ZERO
var weapon_wheel_dir := -1   # -1=netral, 0=Atas, 1=Bawah, 2=Kanan, 3=Kiri
var weapon_wheel_t := 0.0
var grenade_type := "frag"
var _throw_cd := 0.0
var grenade_aiming := false    # E ditahan lewat grenade_aim_hold: bidik pakai kursor
var _gren_held := -1.0         # >= 0: E sedang ditahan selama ini (detik); -1 = tidak
var _gren_frame := -10         # frame fisika terakhir _handle_grenade berjalan
var _melee_cd := 0.0
var _knife_t := -1.0   # >= 0: animasi ayunan pisau sedang berjalan (0..0.2 detik)
var last_pickup_text := ""
var _dash_left := 0.0
var _dash_cd := 0.0
var _coyote := 0.0
var _jump_buffer := 0.0
var _shake := 0.0
var _drop_left := 0.0
var _drop_y := 0.0      # tinggi kaki saat mulai turun: platform solid lagi begitu kaki lewat bawah platform ini
var _last_crouch_press := -10.0
var _shape: RectangleShape2D
var acid_coat_left := 0.0
var acid_coat_max := 4.0
var acid_coat_color := Color("8fd13a")
var fury: Node   # Mode Murka (ulti), lihat fury.gd
var hurt_blink := 0.0   # >0: tubuh berkedip karena BARU kena damage (bukan sekadar kebal dari dev mode)
var second_wind_used := false   # perk Napas Kedua: sudah terpakai di wave ini
var bazooka: Node   # F5, lihat bazooka.gd
var last_melee_from_key := false   # tebasan pisau terakhir dari tombol pisau (bukan tebas balik); dibaca tutorial
var _bazooka_input_frame := -1   # frame fisika saat tombol dipakai bazoka (cegah tembak/pisau ganda)
var _since_hurt_t := 99.0        # detik sejak terakhir kena damage (untuk regen Perisai Dewa)
var cutscene_walk := 0.0         # != 0: jalan otomatis saat transisi keluar-kanan / masuk-kiri antar wave
var cutscene_locked := false     # true: kunci kontrol penuh selama tirai transisi antar wave

func _is_pitik() -> bool:
	return Progress.has_mutator("baby_chick")

func _body_w() -> float:
	return 14.0 if _is_pitik() else float(cfg.width)

func _stand_h() -> float:
	return 30.0 if _is_pitik() else float(cfg.stand_height)

func _crouch_h() -> float:
	return 19.0 if _is_pitik() else float(cfg.crouch_height)

func _speed_mult() -> float:
	return float(Progress.mutator_cfg().pitik_speed_mult) if _is_pitik() else 1.0

func _dash_cd_val() -> float:
	var cd := float(GameConfig.PERKS.swift_dash.value) if Progress.has_perk("swift_dash") else float(cfg.dash_cooldown)
	if _is_pitik():
		cd = minf(cd, float(Progress.mutator_cfg().pitik_dash_cd))
	return cd

func _ready() -> void:
	z_index = 2   # di depan Merchant/tiang/properti latar (z=0), sehingga layer belakang bazoka/Murka (z=1) tidak terpotong!
	cfg = GameConfig.PLAYER
	_shape = shape_node.shape.duplicate()
	shape_node.shape = _shape
	_set_height(cfg.stand_height)
	health.max_health = cfg.max_health
	health.current = cfg.max_health
	health.invulnerability_time = cfg.hurt_invulnerability
	health.died.connect(func(): died.emit())
	health.damaged.connect(func(_a): hurt_blink = float(cfg.hurt_invulnerability))
	shield_meter = float(Progress.shield_stats().max)
	var marker := Node2D.new()
	marker.set_script(preload("res://scripts/player/grenade_marker.gd"))
	marker.player = self
	add_child(marker)
	_set_height(_stand_h())
	fury = FURY.new()
	fury.name = "Fury"
	add_child(fury)
	fury.setup(self)
	var fv := Node2D.new()
	fv.set_script(FURY_VISUAL)
	fv.name = "FuryVisual"
	fv.player = self
	add_child(fv)
	bazooka = BAZOOKA.new()
	bazooka.name = "Bazooka"
	add_child(bazooka)
	bazooka.setup(self)
	var bv := Node2D.new()
	bv.set_script(BAZOOKA_VISUAL)
	bv.name = "BazookaVisual"
	bv.player = self
	add_child(bv)

func _physics_process(delta: float) -> void:
	_update_shake(delta)
	if health.dead:
		acid_coat_left = 0.0
		if fury.is_on():
			fury.reset()
		_cancel_wheel()
		velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
		velocity.y += cfg.gravity * delta
		move_and_slide()
		visual.sync_state(self)
		return

	if _knife_t >= 0.0:
		_knife_t += delta
		if _knife_t > 0.2:
			_knife_t = -1.0
	_dash_cd = maxf(_dash_cd - delta, 0.0)
	_throw_cd = maxf(_throw_cd - delta, 0.0)
	_melee_cd = maxf(_melee_cd - delta, 0.0)
	shield_lock = maxf(shield_lock - delta, 0.0)
	_perfect_cd = maxf(_perfect_cd - delta, 0.0)
	_counter_t = maxf(_counter_t - delta, 0.0)
	_resolve_perfect()
	block_flash = maxf(block_flash - delta, 0.0)
	acid_coat_left = maxf(acid_coat_left - delta, 0.0)
	fury.tick(delta)
	hurt_blink = maxf(hurt_blink - delta, 0.0)
	_since_hurt_t += delta
	if Progress.has_mutator("god_shield") and not health.dead and health.current < health.max_health:
		var mc := Progress.mutator_cfg()
		if _since_hurt_t >= float(mc.hp_regen_delay):
			health.heal(float(mc.hp_regen) * delta)
	if fury.is_activating():   # ganti kostum: diam di tempat, kebal total
		_halt(delta)
		return
	if cutscene_locked or absf(cutscene_walk) > 0.01:   # transisi jalan keluar kanan / masuk kiri antar wave
		shield_up = false
		crouching = false
		_set_height(_stand_h())
		_cancel_wheel()
		bazooka.cancel()
		if absf(cutscene_walk) > 0.01:
			facing = 1 if cutscene_walk > 0.0 else -1
			aim_angle = 0.0 if facing > 0 else PI
		velocity.x = cutscene_walk * float(cfg.move_speed)
		velocity.y += float(cfg.gravity) * delta
		move_and_slide()
		visual.sync_state(self)
		return
	if stun_t > 0.0:   # perisai pecah: terhuyung, tidak bisa beraksi
		bazooka.cancel()
		stun_t -= delta
		shield_up = false
		_cancel_wheel()
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		velocity.y += cfg.gravity * delta
		move_and_slide()
		visual.sync_state(self)
		return
	if _drop_left > 0.0:
		_drop_left -= delta
		# turun BERTAHAP: begitu kaki melewati bawah platform asal, platform solid lagi,
		# jadi pemain mendarat di platform berikutnya di bawahnya (bukan langsung ke lantai dasar)
		if _drop_left <= 0.0 or global_position.y > _drop_y + float(cfg.drop_clear):
			_drop_left = 0.0
			collision_mask = 17   # platform solid lagi

	var dir := Input.get_axis("move_left", "move_right")
	if not weapon_wheel_open:
		var mouse := get_global_mouse_position()
		aim_angle = (mouse - get_muzzle_position()).angle()
		if not dashing:
			facing = 1 if mouse.x >= global_position.x else -1

	if Input.is_action_just_pressed("crouch"):   # tekan S dua kali cepat = turun menembus platform
		var now := Time.get_ticks_msec() / 1000.0
		if now - _last_crouch_press < 0.3 and is_on_floor() and not dashing:
			_start_drop()
		_last_crouch_press = now
	_update_crouch()
	_try_start_dash(dir)
	if Input.is_action_just_pressed("ulti") and fury.try_activate():
		shield_up = false
		bazooka.cancel()
		weapons.cancel_reload()
		_halt(delta)
		return
	if fury.is_on():   # Mode Murka: pedang berantai menggantikan senjata api, perisai, pisau, granat
		shield_up = false
		_cancel_wheel()
		_handle_items()
		fury.handle_attacks()
	else:
		var was_aiming: bool = bazooka.aiming
		bazooka.tick(delta)
		if bazooka.aiming or was_aiming or Input.is_action_just_pressed("bazooka"):
			# bazoka terangkat / baru ditembak / baru dibatalkan: klik ini milik bazoka
			_bazooka_input_frame = Engine.get_physics_frames()
			shield_up = false
			if bazooka.aiming and not Input.is_action_just_pressed("bazooka"):
				_handle_weapon_wheel(delta)
			else:
				_cancel_wheel()
			_handle_items()
		else:
			var was_up := shield_up
			_handle_shield(delta)
			_handle_weapon_wheel(delta)
			_handle_items()
			_handle_grenade()
			_handle_melee_input(was_up)

	if fury.slamming:   # hantam tanah: meluncur lurus ke bawah sampai menyentuh lantai
		dashing = false
		velocity = Vector2(0.0, fury.slam_speed())
		move_and_slide()
		if is_on_floor():
			fury.slam_land()
		visual.sync_state(self)
		return

	if fury.leaping:   # rantai ke boss/elite: melesat lurus ke samping target, tanpa gravitasi
		dashing = false
		velocity = fury.leap_velocity(delta)
		move_and_slide()
		if fury.leaping and (is_on_wall() or is_on_ceiling()):
			fury.leap_blocked()
		if not fury.leaping:
			velocity = Vector2.ZERO
		visual.sync_state(self)
		return

	if dashing:
		_dash_left -= delta
		velocity = Vector2(dash_dir * cfg.dash_speed, 0.0)
		if fury.dash_slash_t >= 0.0:
			fury.dash_slash_step()
		if _dash_left <= 0.0:
			dashing = false
			velocity.x = dash_dir * cfg.move_speed * _speed_mult()
	else:
		var sm := _speed_mult()
		var target: float = 0.0 if crouching else dir * cfg.move_speed * sm * fury.move_mult() * bazooka.move_mult()
		if shield_up:
			target *= float(cfg.shield_move_mult)
		var accel: float = (cfg.ground_accel if is_on_floor() else cfg.air_accel) * sm
		velocity.x = move_toward(velocity.x, target, accel * delta)
		velocity.y += cfg.gravity * delta
		_handle_jump(delta)

	move_and_slide()
	_update_debug()
	visual.sync_state(self)

## Berhenti di tempat (gravitasi tetap jalan) lalu sinkron visual.
func _halt(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	velocity.y += cfg.gravity * delta
	move_and_slide()
	visual.sync_state(self)

func _handle_jump(delta: float) -> void:
	# S + Lompat = turun menembus platform
	if Input.is_action_just_pressed("jump") and Input.is_action_pressed("crouch") and is_on_floor():
		_start_drop()
		_jump_buffer = 0.0
		return
	_coyote = cfg.coyote_time if is_on_floor() else _coyote - delta
	_jump_buffer = cfg.jump_buffer if Input.is_action_just_pressed("jump") else _jump_buffer - delta
	if _jump_buffer > 0.0 and _coyote > 0.0 and not crouching:
		velocity.y = cfg.jump_velocity
		_jump_buffer = 0.0
		_coyote = 0.0
		Sfx.play("jump", -10.0)
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= cfg.jump_cut

func _start_drop() -> void:
	Stats.tutorial("drop")
	_drop_left = 0.4      # batas aman; biasanya platform sudah solid lagi jauh sebelum ini
	_drop_y = global_position.y
	collision_mask = 1   # platform tidak solid sesaat

func _try_start_dash(dir: float) -> void:
	if dashing or _dash_cd > 0.0 or not Input.is_action_just_pressed("dash"):
		return
	if crouching and not _can_stand():
		return
	crouching = false
	_set_height(_stand_h())
	dashing = true
	_dodged_srcs.clear()
	dash_dir = int(signf(dir)) if dir != 0.0 else facing
	facing = dash_dir
	_dash_cd = _dash_cd_val()
	if Progress.has_perk("ember_dash"):
		var trail: Node2D = EMBER_TRAIL.new()
		get_parent().add_child(trail)
		trail.global_position = global_position
		trail.follow = self
	if fury.is_active():   # Mode Murka: dash lebih jauh + menebas musuh yang dilewati
		_dash_left = fury.start_dash_slash()
		return
	_dash_left = cfg.dash_duration
	Sfx.play("dash", -8.0)

func _update_crouch() -> void:
	var want := Input.is_action_pressed("crouch") and is_on_floor() and not dashing
	if want and not crouching:
		crouching = true
		_set_height(_crouch_h())
	elif not want and crouching and _can_stand():
		crouching = false
		_set_height(_stand_h())

func _can_stand() -> bool:
	var extra: float = _stand_h() - _crouch_h()
	return not test_move(global_transform, Vector2(0.0, -extra))

func _set_height(h: float) -> void:
	_shape.size = Vector2(_body_w(), h)
	shape_node.position = Vector2(0.0, -h * 0.5)

# ---------- perisai ----------
## Perisai = tahan tombol Perisai (bawaan klik kanan). Selama tebas balik (_counter_t) perisai belum bisa naik.
func _handle_shield(delta: float) -> void:
	var want := Input.is_action_pressed("block")
	if not want:
		_auto_raise = false
	var god_sh := Progress.has_mutator("god_shield")
	if god_sh:
		shield_lock = 0.0
		shield_meter = float(Progress.shield_stats().max)
	var allowed := shield_lock <= 0.0 and not dashing and shield_meter > 0.0 and _counter_t <= 0.0
	if want and allowed:
		if not shield_up:
			shield_up = true
			_raise_t = 0.0
			_start_raise(not _auto_raise)
			_auto_raise = false
			_knife_t = -1.0
			weapons.cancel_reload()
			Sfx.play("switch", -4.0, 0.6)
		_raise_t += delta
		if not god_sh:
			shield_meter = maxf(shield_meter - float(cfg.shield_hold_drain) * delta, 0.0)
			if shield_meter <= 0.0:
				_break_shield()
	else:
		if shield_up:
			shield_up = false
			_regen_delay = float(Progress.shield_stats().delay)
		_regen_delay -= delta
		if _regen_delay <= 0.0 and shield_lock <= 0.0 and not fury.is_exhausted():
			var ss := Progress.shield_stats()
			shield_meter = minf(shield_meter + float(ss.regen) * delta, float(ss.max))

## Perisai baru terangkat. manual=false: naik sendiri setelah tebas balik (tidak pernah blok sempurna).
## Blok sempurna hanya untuk angkatan manual yang sudah 'siap' (_perfect_cd habis). Tiap angkatan
## memulai ulang jeda siap, jadi spam angkat-turun tidak pernah memberi blok sempurna.
func _start_raise(manual: bool) -> void:
	_perfect_landed = false
	if Progress.has_mutator("god_shield"):   # Perisai Dewa: tidak kena aturan anti-spam
		_raise_perfect = true
		_perfect_pending = false
		return
	_raise_perfect = manual and _perfect_cd <= 0.0
	_perfect_pending = _raise_perfect
	_perfect_cd = maxf(_perfect_cd, float(cfg.shield_perfect_rearm))

## Jendela blok sempurna selesai (lewat waktu / perisai turun) tanpa ada serangan yang kena = meleset:
## blok sempurna baru siap lagi shield_perfect_whiff detik setelah perisai diangkat.
func _resolve_perfect() -> void:
	if not _perfect_pending:
		return
	var w := _perfect_window()
	if shield_up and _raise_t <= w:
		return
	_perfect_pending = false
	if not _perfect_landed:
		_perfect_cd = maxf(_perfect_cd, float(cfg.shield_perfect_whiff) - minf(_raise_t, w))

## Untuk HUD: true bila mengangkat perisai sekarang akan memberi jendela blok sempurna
## (atau perisai sedang di dalam jendela itu).
func perfect_ready() -> bool:
	if Progress.has_mutator("god_shield"):
		return true
	if shield_up:
		return is_perfect_block_window()
	return _perfect_cd <= 0.0 and shield_lock <= 0.0

func _break_shield() -> void:
	shield_up = false
	shield_meter = 0.0
	shield_lock = float(cfg.shield_break_lock)
	stun_t = float(cfg.shield_break_stun)
	_regen_delay = 0.0
	Fx.popup(global_position + Vector2(0.0, -58.0), "PERISAI PECAH", Color("ff8a5a"))
	Stats.on_shield_break()
	Fx.hitstop(float(GameConfig.HIT_FX.shield_break))
	Fx.ring(global_position + Vector2(facing * 12.0, -24.0), Color("ff8a5a"))
	Sfx.play("explosion", -8.0, 1.5)
	Fx.shake(3.0)

## Dipakai WeaponManager: tidak boleh menembak/reload saat bertahan, terhuyung, atau memilih senjata.
func attack_blocked() -> bool:
	return shield_up or stun_t > 0.0 or _counter_t > 0.0 or weapon_wheel_open or _wheel_held() or fury.is_on() \
		or (bazooka != null and bazooka.aiming) or _bazooka_input_frame >= Engine.get_physics_frames() - 1 \
		or grenade_aiming

# ---------- mode pilih senjata (tahan Spasi + geser mouse) ----------
## Tombol roda senjata ditahan. Di kampanye (game utama & Mode Develop) lanjut wave lewat jalan ke kanan,
## sehingga Spasi SELALU aktif untuk roda senjata — baik saat bertarung maupun saat jeda antar-wave!
func _wheel_held() -> bool:
	if not Input.is_action_pressed("weapon_wheel"):
		return false
	if Progress.mode == "tutorial":
		return true
	if Progress.mode == "campaign" and DisplayServer.get_name() != "headless":
		return true
	var a := get_tree().get_first_node_in_group("arena")
	if a and a.get("waves") and a.waves and a.waves.phase == "intermission" and a.waves.auto_start_enabled:
		return false
	return true

## Dekat pedagang yang buka: E = dagang (bukan lempar granat).
func _near_trade() -> bool:
	for m in get_tree().get_nodes_in_group("merchant"):
		if m.has_method("can_trade") and m.can_trade():
			return true
	return false

## Ketuk (dilepas cepat tanpa geser) = kembali ke senjata sebelumnya. Tahan / geser = roda 4 arah:
## waktu melambat sebentar, dan setelah dilepas kursor dikembalikan ke titik awal agar bidikan tidak bergeser.
func _handle_weapon_wheel(_delta: float) -> void:
	var held := _wheel_held()
	var blocked := shield_up or stun_t > 0.0
	var key_prev := _wheel_key_prev
	_wheel_key_prev = Input.is_action_pressed("weapon_wheel")
	if not held or blocked:
		if weapon_wheel_open:
			_close_weapon_wheel(not blocked)
		weapon_wheel_open = false
		weapon_wheel_dir = -1
		weapon_wheel_drag = Vector2.ZERO
		weapon_wheel_t = 0.0
		return
	var mp := get_viewport().get_mouse_position()
	if not weapon_wheel_open:
		weapon_wheel_open = true
		weapon_wheel_press_pos = mp
		weapon_wheel_origin = Vector2(clampf(mp.x, 112.0, 528.0), clampf(mp.y, 76.0, 248.0))
		_wheel_home = mp
		# Drag = GERAKAN mouse, bukan posisi kursor: mouse dikunci sementara (kursor diam di tempat),
		# jadi di pojok/tepi layar pun mouse tetap bisa digeser ke segala arah.
		_wheel_rel = Vector2.ZERO
		_wheel_captured = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		weapon_wheel_drag = Vector2.ZERO
		weapon_wheel_dir = -1
		weapon_wheel_t = 0.0
		_wheel_start_ms = Time.get_ticks_msec()
		_wheel_start_id = weapons.current_id()
		_wheel_max_drag = 0.0
		_wheel_slow_on_ms = -1
		# tombol sudah ditahan sebelumnya (roda sempat ditutup perisai/terhuyung/bazoka): bukan ketuk
		_wheel_fresh = not key_prev
		Sfx.play("switch", -12.0, 1.35)
	else:
		weapon_wheel_t = _wheel_real_t()   # waktu nyata: animasi roda tidak ikut melambat
		weapon_wheel_drag = _wheel_rel
		_wheel_max_drag = maxf(_wheel_max_drag, weapon_wheel_drag.length())
		apply_weapon_wheel_drag(weapon_wheel_drag)
	_update_wheel_slow()

func _wheel_real_t() -> float:
	return float(Time.get_ticks_msec() - _wheel_start_ms) / 1000.0

## Gerak lambat roda senjata: mulai saat tombol ditahan > wheel_tap_time atau mouse mulai digeser
## (ketuk tidak memicu), maksimal wheel_slow_max detik nyata lalu kembali normal walau masih ditahan.
func _update_wheel_slow() -> void:
	var now := Time.get_ticks_msec()
	if _wheel_slow_on_ms < 0 and (_wheel_real_t() >= float(cfg.wheel_tap_time) or _wheel_max_drag >= float(cfg.wheel_tap_dist)):
		_wheel_slow_on_ms = now
	var sc := 1.0
	if _wheel_slow_on_ms >= 0 and Settings.hit_fx:
		var t := float(now - _wheel_slow_on_ms) / 1000.0
		var lo := float(cfg.wheel_slow_scale)
		var t_in := maxf(float(cfg.wheel_slow_in), 0.001)
		var t_max := float(cfg.wheel_slow_max)
		if t < t_in:
			sc = lerpf(1.0, lo, t / t_in)
		elif t < t_max:
			sc = lo
		else:
			sc = lerpf(lo, 1.0, clampf((t - t_max) / maxf(float(cfg.wheel_slow_out), 0.001), 0.0, 1.0))
	Fx.set_wheel_slow(sc)

## released=true: tombol dilepas pemain (bukan dipotong perisai/terhuyung).
func _close_weapon_wheel(released: bool) -> void:
	Fx.set_wheel_slow(1.0)
	var tap := released and _wheel_fresh and _wheel_real_t() < float(cfg.wheel_tap_time) \
		and _wheel_max_drag < float(cfg.wheel_tap_dist) and weapon_wheel_dir < 0
	if tap:
		weapons.swap_to_previous()
		Stats.tutorial("wheel_tap")
		_wheel_restore_mouse()
		return
	_wheel_restore_mouse()
	# senjata sementara yang dilewati saat menggeser tidak dihitung: "sebelumnya" = sebelum roda dibuka
	if _wheel_start_id != "" and weapons.current_id() != _wheel_start_id:
		weapons.prev_id = _wheel_start_id
		Stats.tutorial("wheel_pick")   # satu kali buka roda = satu pilihan (tutorial)

## Lepas kunci mouse dan kembalikan kursor ke titik saat roda dibuka (bidikan tidak bergeser).
func _wheel_restore_mouse() -> void:
	if _wheel_captured:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN   # crosshair yang menampilkan kursor game
		get_viewport().warp_mouse(_wheel_home)
	_wheel_captured = false
	_wheel_rel = Vector2.ZERO

## Selama roda terbuka, kumpulkan gerakan mouse (tetap terbaca walau kursor di tepi layar).
func _input(event: InputEvent) -> void:
	if weapon_wheel_open and event is InputEventMouseMotion:
		# dibatasi seperti stik analog: sudah jauh ke kiri lalu geser ke bawah sedikit = langsung pindah ke bawah
		_wheel_rel = (_wheel_rel + (event as InputEventMouseMotion).relative).limit_length(float(cfg.wheel_drag_radius))

## Roda dibatalkan paksa (mati, terhuyung, Murka, bazoka): tutup & kembalikan mouse.
func _cancel_wheel() -> void:
	if weapon_wheel_open:
		_wheel_restore_mouse()
	weapon_wheel_open = false
	weapon_wheel_dir = -1

## Menentukan arah drag roda senjata (0=Atas, 1=Bawah, 2=Kanan, 3=Kiri) dan langsung mengganti senjata.
func apply_weapon_wheel_drag(drag: Vector2) -> int:
	if drag.length() < 14.0:
		if drag.length() < 10.0:
			weapon_wheel_dir = -1
		return weapon_wheel_dir
	var dir := 0
	if absf(drag.y) >= absf(drag.x):
		dir = 0 if drag.y < 0.0 else 1
	else:
		dir = 2 if drag.x > 0.0 else 3
	weapon_wheel_dir = dir
	if dir >= 0 and dir < Settings.slots.size():
		var wid := String(Settings.slots[dir])
		var had_bazooka: bool = bazooka != null and bazooka.aiming
		if weapons.current_id() != wid or had_bazooka:
			var idx: int = weapons.ids.find(wid)
			if idx >= 0:
				weapons.switch_to(idx)
	return weapon_wheel_dir

## Kemajuan ayunan pisau 0..1, atau -1 bila tidak sedang menebas (dipakai visual).
func knife_ratio() -> float:
	return clampf(_knife_t / 0.2, 0.0, 1.0) if _knife_t >= 0.0 else -1.0

func shield_ratio() -> float:
	return clampf(shield_meter / float(Progress.shield_stats().max), 0.0, 1.0)

func _perfect_window() -> float:
	if Progress.has_mutator("god_shield"):
		return float(Progress.mutator_cfg().shield_perfect_window)
	return float(cfg.shield_perfect_window)

func is_perfect_block_window() -> bool:
	if not shield_up:
		return false
	if Progress.has_mutator("god_shield") and bool(Progress.mutator_cfg().shield_always_perfect):
		return true
	return _raise_perfect and _raise_t <= _perfect_window()

func _src_in_front(src: Node) -> bool:
	if not (src is Node2D):
		return true
	var side := signf(src.global_position.x - global_position.x)
	return side == 0.0 or int(side) == facing

func _block(dmg: float, src: Node, heavy := false) -> String:
	var heavy_mult := float(GameConfig.PERKS.steel_shield.value) if Progress.has_perk("steel_shield") else float(cfg.shield_heavy_cost_mult)
	var mult: float = heavy_mult if heavy else float(cfg.shield_cost_mult)
	var cost := dmg * mult
	block_flash = 0.15
	var god_sh := Progress.has_mutator("god_shield")
	var perfect := is_perfect_block_window()
	if perfect:
		# berhasil = langsung siap lagi: combo beruntun (mis. Duelist) bisa di-blok sempurna terus,
		# sedangkan spam tetap terhukum lewat angkatan yang meleset
		_perfect_landed = true
		_perfect_cd = 0.0
	Stats.on_block(perfect)
	if perfect or god_sh:   # blok sempurna atau Perisai Dewa: gratis
		cost = 0.0
		if perfect:
			_perfect_block_perks(src)
		Fx.popup(global_position + Vector2(0.0, -58.0), "BLOK SEMPURNA", Color("7fdcff"))
		Fx.ring(global_position + Vector2(facing * 14.0, -24.0), Color("7fdcff"))
		Fx.hitstop(0.05)
		Sfx.play("parry")
		fury.on_parry()
		if src and src.has_method("on_perfect_block"):
			src.on_perfect_block()
	else:
		Sfx.play("hit", -4.0, 0.6)
		Fx.shake(3.0 if heavy else 1.5)
	if heavy and cost > 0.0 and src is Node2D:   # blok serangan berat: terdorong mundur
		velocity.x = signf(global_position.x - src.global_position.x) * 160.0
	if cost <= shield_meter:
		shield_meter -= cost
		return "blocked"
	# meter tidak cukup: sisa damage tembus dan perisai pecah
	var leftover := (cost - shield_meter) / mult
	shield_meter = 0.0
	_break_shield()
	health.take_damage(leftover)
	Sfx.play("hurt")
	return "hit"

# ---------- item & granat ----------
func _handle_items() -> void:
	if Input.is_action_just_pressed("item_heal") and health.current < health.max_health:
		if inventory.use("heal"):
			Stats.on_item_used("heal")
			health.heal(GameConfig.ITEMS.heal.heal_pct)
			Fx.popup(global_position + Vector2(0.0, -56.0), "+%d%%" % int(GameConfig.ITEMS.heal.heal_pct), Color("6be08a"))
			Sfx.play("pickup", -2.0, 0.8)

# ---------- granat ----------
## Ketuk E = lempar cepat ke titik TETAP di depan kaki (grenade_quick_range, ke arah hadap).
## Tahan E lebih dari grenade_aim_hold = mode bidik: titik jatuh ikut kursor, lepas E = lempar.
## Ada jeda singkat (throw_cooldown) supaya tidak terlempar beruntun tanpa sengaja. F = ganti frag <-> flash.
func _handle_grenade() -> void:
	var frame := Engine.get_physics_frames()
	if frame - _gren_frame > 1:   # sempat terputus (Murka, bazoka, terhuyung, dll.): batalkan tahanan E
		_cancel_grenade()
	_gren_frame = frame
	if Input.is_action_just_pressed("grenade_swap"):
		grenade_type = "flash" if grenade_type == "frag" else "frag"
		Stats.tutorial("grenade_swap")
		Sfx.play("switch", -6.0, 1.3)
		grenade_changed.emit()
	if Input.is_action_just_pressed("throw_grenade") and not shield_up and stun_t <= 0.0 and not _near_trade():
		if inventory.count(grenade_type) <= 0:
			Fx.popup(global_position + Vector2(0.0, -58.0), "%s habis" % GameConfig.ITEMS[grenade_type].name, Color("ff8a5a"))
		elif _throw_cd <= 0.0:
			_gren_held = 0.0
	if _gren_held < 0.0:
		return
	if Input.is_action_just_pressed("block"):   # klik kanan saat menahan E = batal lempar
		_cancel_grenade()
		return
	if shield_up or stun_t > 0.0 or inventory.count(grenade_type) <= 0:
		_cancel_grenade()
		return
	if Input.is_action_pressed("throw_grenade"):
		_gren_held += get_physics_process_delta_time()
		grenade_aiming = _gren_held >= float(cfg.grenade_aim_hold)
		return
	_throw_grenade(grenade_aiming)
	_cancel_grenade()

func _cancel_grenade() -> void:
	_gren_held = -1.0
	grenade_aiming = false

## Titik pendaratan granat. aim = false: lantai sejauh grenade_quick_range di depan kaki (arah hadap).
## aim = true: lantai tepat di bawah x kursor (tinggi kursor diabaikan), x dibatasi grenade_max_range.
## null kalau tidak ada lantai di bawahnya.
func grenade_landing_point(aim: bool = grenade_aiming) -> Variant:
	var from := get_muzzle_position()
	var x := global_position.x + facing * float(cfg.grenade_quick_range)
	var top_y := from.y
	if aim:
		var m := get_global_mouse_position()
		var max_r: float = cfg.grenade_max_range
		x = clampf(m.x, from.x - max_r, from.x + max_r)
		top_y = minf(m.y, from.y)
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, top_y), Vector2(x, top_y + 1600.0), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return null
	return hit.position + Vector2(0.0, -3.0)

## Titik-titik lintasan granat (koordinat global) dari tangan ke titik jatuh, untuk garis putus-putus mode bidik.
func grenade_arc(aim: bool = grenade_aiming, step := 0.035) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var land: Variant = grenade_landing_point(aim)
	if land == null:
		return pts
	var from := get_muzzle_position()
	var v := _grenade_velocity(from, land)
	var total := _grenade_flight_time(from, land)
	var t := step
	while t < total:
		pts.append(from + v * t + Vector2(0.0, 0.5 * 900.0 * t * t))
		t += step
	return pts

func _grenade_flight_time(from: Vector2, target: Vector2) -> float:
	return clampf((target - from).length() / 260.0, 0.45, 0.9)

## Kecepatan lempar agar granat mendarat di 'target'.
func _grenade_velocity(from: Vector2, target: Vector2) -> Vector2:
	var d := target - from
	var t := _grenade_flight_time(from, target)
	var g := 900.0   # sama dengan gravitasi di grenade.gd
	return Vector2(d.x / t, (d.y - 0.5 * g * t * t) / t)

func _throw_grenade(aim := false) -> void:
	if _throw_cd > 0.0 or not inventory.use(grenade_type):
		return
	var g: Node2D = GRENADE.new()
	get_parent().add_child(g)
	g.global_position = get_muzzle_position()
	var land: Variant = grenade_landing_point(aim)
	var target: Vector2
	if land != null:
		target = land
	elif aim:
		target = get_global_mouse_position()
	else:
		target = Vector2(global_position.x + facing * float(cfg.grenade_quick_range), global_position.y)
	g.setup(grenade_type, _grenade_velocity(g.global_position, target))
	Stats.on_item_used(grenade_type)
	_throw_cd = cfg.throw_cooldown
	Sfx.play("throw", -6.0)

## Tombol Pisau (C / Mouse 4) = tebas pisau: hanya kena 1 musuh (yang paling dekat di depan).
## x3 pada musuh yang terhuyung/stun. Kill pisau saat SEMUA senjata kosong pasti menjatuhkan amunisi.
## Saat perisai SUDAH terangkat (was_up), Tembak atau Pisau = tebas balik: perisai turun, menebas,
## terbuka sebentar (shield_counter_recover), lalu perisai naik lagi sendiri bila tombolnya masih ditahan.
func _handle_melee_input(was_up: bool) -> void:
	if shield_up and was_up and (Input.is_action_just_pressed("shoot") or Input.is_action_just_pressed("melee")):
		_shield_counter(Input.is_action_just_pressed("shoot"))
		return
	if Input.is_action_just_pressed("melee"):
		last_melee_from_key = true
		if _do_melee(false):
			Stats.tutorial("melee_key")   # tebas pisau langsung (tanpa perisai)

func _shield_counter(via_shoot := false) -> void:
	if _melee_cd > 0.0 or dashing:
		return
	shield_up = false
	_regen_delay = float(Progress.shield_stats().delay)
	_counter_t = float(cfg.shield_counter_recover)
	_auto_raise = true
	last_melee_from_key = false
	var hit := _do_melee(true)
	if via_shoot and hit:
		Stats.tutorial("counter_hits")   # tebas balik yang kena musuh
	if via_shoot:   # tahan perisai (klik kanan) lalu klik kiri: cara utama pisau, dihitung tutorial
		Stats.tutorial("counter_slash")

## Mengembalikan true bila tebasan terjadi (want_hit=true: hanya true bila kena musuh).
func _do_melee(want_hit := false) -> bool:
	if _melee_cd > 0.0 or dashing or shield_up:
		return false
	_melee_cd = cfg.melee_cooldown
	var x0: float = global_position.x + facing * cfg.width * 0.5
	var reach: float = cfg.melee_reach
	var h: float = cfg.crouch_height if crouching else cfg.stand_height
	var box := Rect2(x0 if facing > 0 else x0 - reach, global_position.y - h, reach, h)
	_knife_t = 0.0
	Stats.on_knife()
	Fx.slash(Vector2(global_position.x, global_position.y - h + 22.0), facing, reach + 10.0)
	Sfx.play("dash", -6.0, 1.6)
	var e = _knife_target(box)
	if e != null:
		var dmg: float = cfg.melee_damage
		if e.is_boss:
			dmg *= float(cfg.melee_boss_mult)
		var staggered: bool = e.stagger_left > 0.0 or e.stun_left > 0.0
		if staggered:
			dmg *= float(cfg.melee_stagger_mult)
		if Progress.has_mutator("blade_fury"):
			var mc := Progress.mutator_cfg()
			dmg *= float(mc.knife_dmg_mult)
			if not bool(e.get("is_dummy")):
				health.heal(float(mc.knife_heal_stagger if staggered else mc.knife_heal))
		if Progress.has_perk("vampire_knife") and not bool(e.get("is_dummy")):
			var pv: Dictionary = GameConfig.PERKS.vampire_knife
			health.heal(float(pv.value_stagger if staggered else pv.value))
		e.set_meta("knife_hit", true)   # dibaca WaveManager._on_died (peluru darurat), Stats & tutorial
		e.take_hit(dmg, Vector2(facing, 0.0), 160.0, Vector2.ZERO, 0.6, 1.0)
		if is_instance_valid(e):
			e.set_meta("knife_hit", false)
		if e.has_method("on_knife_hit"):
			e.on_knife_hit()
	return e != null or not want_hit

## Musuh yang kena tebasan pisau: yang kotaknya menyentuh area tebasan dan paling dekat dengan pemain.
func _knife_target(box: Rect2):
	var best = null
	var best_d := INF
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.get("dead"):
			continue
		var r: Rect2 = e.get_hit_rect() if e.has_method("get_hit_rect") else e.get_hurtbox()
		if not box.intersects(r):
			continue
		var d := absf(r.get_center().x - global_position.x)
		if d < best_d:
			best_d = d
			best = e
	return best

## Dipanggil pickup. true = diterima; pesan jelas ada di last_pickup_text.
func collect(type: String, weapon := "", value := 0) -> bool:
	Stats.tutorial("pickup_" + type)
	match type:
		"ammo":
			if not weapons.reserves.has(weapon):
				return false
			var s: Dictionary = Progress.effective(weapon)
			var n: int = weapons.add_ammo_to(weapon, Balance.ammo_pickup_amount(s))
			if n <= 0:
				return false
			last_pickup_text = "+%d %s Ammo" % [n, s.name]
			return true
		"cash":
			Progress.add_money(value)
			last_pickup_text = "+" + Progress.rp(value)
			return true
		_:
			if not inventory.add(type):
				return false
			var nm: String = GameConfig.ITEMS[type].name
			last_pickup_text = "+1 " + nm + ("" if type == "heal" else " Grenade")
			return true

# ---------- menerima serangan ----------
func get_hurtbox() -> Rect2:
	var h: float = _crouch_h() if crouching else _stand_h()
	var w: float = _body_w()
	return Rect2(global_position.x - w * 0.5, global_position.y - h, w, h)

## Hasil: "hit", "blocked" (diblok perisai), "dodged" (dash), atau "ignored".
## blockable=false (penanda merah) tidak bisa diblok: hindari dengan lompat/crouch/dash.
func receive_attack(dmg: float, src: Node, blockable: bool, heavy := false) -> String:
	if health.dead:
		return "ignored"
	dmg *= Balance.enemy_dmg_mult   # skala damage per wave & kesulitan (diatur WaveManager)
	if dashing:
		# peluru yang menembus pemain dicek tiap frame: hitung sekali per penyerang per dash
		var sid: int = src.get_instance_id() if src != null else 0
		if not _dodged_srcs.has(sid):
			_dodged_srcs[sid] = true
			Stats.tutorial("dodge")
		return "dodged"
	if Progress.mode == "tutorial":   # tutorial: pemain tidak bisa mati
		dmg = minf(dmg, maxf(health.current - 1.0, 0.0))
	if fury.is_activating():
		return "ignored"
	if health.is_invulnerable():
		return "ignored"
	if fury.is_active():   # Mode Murka: damage berkurang, tidak terpental
		if health.take_damage(dmg * float(GameConfig.FURY.damage_taken_mult)):
			Stats.on_player_hurt(src, dmg)
			Sfx.play("hurt", -4.0)
			Fx.shake(2.0)
		return "hit"
	if shield_up and blockable and _src_in_front(src):
		return _block(dmg, src, heavy)
	_since_hurt_t = 0.0
	if dmg >= health.current and Progress.has_perk("second_wind") and not second_wind_used \
			and not health.is_invulnerable():
		# perk Napas Kedua: sekali per wave, serangan mematikan menyisakan 1% HP
		second_wind_used = true
		dmg = maxf(health.current - float(GameConfig.PERKS.second_wind.value), 0.0)
		health.take_damage(dmg)
		health.grant_invulnerability(float(GameConfig.PERKS.second_wind.invuln))
		Fx.popup(global_position + Vector2(0.0, -60.0), "NAPAS KEDUA!", Color("7fe08a"))
		Stats.on_player_hurt(src, dmg)
		Sfx.play("hurt")
		return "hit"
	if health.take_damage(dmg):
		fury.on_hurt(dmg)
		bazooka.cancel()   # kena saat membidik: bidikan batal, roket tidak hilang
		Stats.on_player_hurt(src, dmg)
	var from_x: float = src.global_position.x if src is Node2D else global_position.x - facing
	var away := signf(global_position.x - from_x)
	velocity.x = (away if away != 0.0 else -facing) * float(cfg.hit_knock)
	if is_on_floor():
		velocity.y = -140.0
	Sfx.play("hurt")
	Fx.shake(4.0)
	return "hit"

## Efek perk saat blok sempurna: Tangkis Isi (peluru gratis) dan Pantulan (proyektil balik ke penembak).
func _perfect_block_perks(src: Node) -> void:
	if Progress.has_perk("parry_reload") and weapons and not weapons.ids.is_empty():
		var id: String = weapons.current_id()
		var s := Progress.effective(id)
		var pr: Dictionary = GameConfig.PERKS.parry_reload
		var n := int(pr.value_tmp if id == "tmp" else pr.value)
		var room := maxi(int(s.mag_size) - int(weapons.mags[id]), 0)
		if room > 0:
			weapons.mags[id] = int(weapons.mags[id]) + mini(n, room)
			weapons.changed.emit()
			Fx.popup(global_position + Vector2(0.0, -70.0), "+%d PELURU" % mini(n, room), Color("6ee8ff"))
	if Progress.has_perk("riposte") and src != null and src.get("owner_enemy") != null:
		var shooter = src.get("owner_enemy")
		if is_instance_valid(shooter) and not bool(shooter.get("dead")) and shooter.has_method("take_hit"):
			var dmg := float(GameConfig.PERKS.riposte.value) * Balance.hp_mult(Balance.current_wave())
			var dir: Vector2 = (shooter.global_position - global_position).normalized()
			shooter.take_hit(dmg, dir, 60.0, Vector2.ZERO, 0.5, 1.0)
			Fx.ring(shooter.global_position + Vector2(0.0, -20.0), Color("7fdcff"))
			Fx.popup(shooter.global_position + Vector2(0.0, -50.0), "PANTULAN", Color("7fdcff"))

# ---------- util ----------
func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)

func _update_shake(delta: float) -> void:
	camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	_shake = move_toward(_shake, 0.0, 30.0 * delta)

## Posisi bahu/senjata (asal peluru).
func get_muzzle_position() -> Vector2:
	if _is_pitik():
		return global_position + Vector2(0.0, -7.0 if crouching else -11.0)
	var h: float = cfg.crouch_height if crouching else cfg.stand_height
	return global_position + Vector2(0.0, -h + 22.0)

func dash_cooldown_ratio() -> float:
	return clampf(_dash_cd / maxf(_dash_cd_val(), 0.05), 0.0, 1.0)

## Melumuri tubuh pemain dengan efek visual cairan asam hijau selama durasi cairan bertahan.
func apply_acid_coat(dur: float, col := Color("8fd13a")) -> void:
	acid_coat_max = maxf(dur, 0.5)
	acid_coat_left = maxf(acid_coat_left, dur)
	acid_coat_color = col

func _update_debug() -> void:
	# F1 = terima 10%, F2 = pulihkan 10%, K = tambah amunisi.
	if Input.is_action_just_pressed("debug_hurt"):
		health.take_damage(GameConfig.DAMAGE.basic)
	if Input.is_action_just_pressed("debug_heal"):
		health.heal(10.0)
