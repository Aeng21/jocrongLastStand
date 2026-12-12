extends "res://scripts/enemies/duelist_boss.gd"
## BOSS FINAL "Mbah Mulyono": kakek sakti berpeci putih, kaos putih, sarung. Muncul sendirian setelah
## Architect (wave teknis 51, label "FINAL"). 5 fase; tiap fase menguji ulang mekanik boss sebelumnya:
## F1 SILAT (darat)        : Guard 3 pip dipecah blok sempurna, combo tongkat atas/bawah/penutup,
##                           tusukan tongkat; FATAL "Sandal Kilat" (melesat 3x bolak-balik).
## F2 ONTEL (darat)        : seruduk naik ontel (berat, bisa diblok; nabrak dinding = jatuh/encok),
##                           sarung = tameng DEPAN (pukul dari belakang), sabetan tongkat;
##                           FATAL hentakan kaki (gelombang tanah dua arah).
## F3 BAKAR SAMPAH (darat) : jalur api, buntelan daun terbakar; badan tahan panas (35%) kecuali saat
##                           NGETEH (x3, celah utama); FATAL bakar sampah se-RT (lantai, 3 celah).
## F4 KARPET SARUNG (udara): terbang di atas sarungnya. Kelapa dijatuhkan, tukikan sandal (bisa diblok;
##                           mendarat = encok), batu akik melingkar (bisa diblok); FATAL sorot kacamata.
## F5 SERIUS (udara)       : TITIK ENCOK bersinar berpindah (x3, badan 40%), meniru senjatamu (bisa
##                           diblok); FATAL amukan: hujan durian + sorot kacamata.
## Kalah = ketiduran. Semua angka di GameConfig.ENEMIES.mulyono (HP/damage ikut pengali kesulitan).

const PROJ := preload("res://scripts/projectiles/enemy_projectile.gd")

var _run_dir := 1
var _target_y := 0.0
var _bomb_t := 0.0
var _dive_vec := Vector2.ZERO
var _weak_i := 0
var _weak_t := 0.0
var _mirror_wid := "handgun"
var _burst := 0
var _burst_t := 0.0

## Titik encok fase 5 (koordinat sprite, menghadap kanan): pinggang, punggung, lutut.
const WEAK_SPOTS := [Rect2(-13, -30, 12, 12), Rect2(-7, -44, 12, 12), Rect2(4, -20, 12, 12)]

func _init() -> void:
	type_id = "mulyono"
	boss_name = "MBAH MULYONO"
	is_boss = true
	boss_climb = true

func _physics_process(delta: float) -> void:
	if not dead:
		if phase >= 5:
			_weak_t -= delta
			if _weak_t <= 0.0:
				_weak_i = (_weak_i + 1) % WEAK_SPOTS.size()
				_weak_t = float(cfg.weak_move)
		if _burst > 0 and flinch_left <= 0.0 and stagger_left <= 0.0 and player:
			_burst_t -= delta
			if _burst_t <= 0.0:
				shoot(-26.0, Vector2.from_angle(_aim_at() + randf_range(-0.1, 0.1)), 380.0, float(cfg.damage) * 0.5, true)
				_burst -= 1
				_burst_t = 0.08
	super._physics_process(delta)

## Bertengger hanya dihukum saat ia masih di darat & bisa memanjat (fase 1-2).
func _perch_limit() -> float:
	return 3.0 if phase <= 2 else 0.0

func _damage_mult(dir: Vector2, hit_pos: Vector2, ap: float) -> float:
	match phase:
		1:
			return super._damage_mult(dir, hit_pos, ap)   # Guard: 10% / pecah x1,5
		2:
			if dir.x * facing > 0.0:
				return 1.5   # dari belakang
			if stagger_left > 0.0:
				return 1.0   # encok: armor tidak menahan (+25% terhuyung dari enemy_base)
			return 1.0 - float(cfg.front_reduce) * (1.0 - ap)   # sarung menahan dari depan
		3:
			if state == "tea":
				return float(cfg.tea_mult)
			return 1.0 if stagger_left > 0.0 else float(cfg.guarded_mult)
		4:
			return 1.0   # encok setelah mendarat: +25% terhuyung dari enemy_base
	if hit_pos == Vector2.ZERO:
		return 0.5   # pisau / ledakan: tidak bisa memicu titik encok
	if weak_rect_world().grow(4.0).has_point(hit_pos):
		return float(cfg.weak_mult)
	return 1.0 if stagger_left > 0.0 else float(cfg.body_mult)

## Titik encok yang sedang bersinar (koordinat dunia).
func weak_rect_world() -> Rect2:
	var r: Rect2 = WEAK_SPOTS[_weak_i]
	var x := r.position.x if facing >= 0 else -(r.position.x + r.size.x)
	return Rect2(global_position + Vector2(x, r.position.y + _sit_y()), r.size)

## Fase 1: blok sempurna memecah Guard. Fase lain: tersentak biasa.
func on_perfect_block() -> void:
	if phase != 1:
		_parry_flinch()
		return
	guard = maxi(guard - 1, 0)
	Fx.popup(global_position + Vector2(0.0, -height - 24.0), "GUARD %d" % guard, Color("7fdcff"))
	if guard <= 0:
		_guard_broken = true
		stagger(float(cfg.guard_stagger))
	else:
		_parry_flinch()

func _flinch_gap() -> float:
	return 0.0 if phase == 1 else float(GameConfig.ATTACK_READ.boss_flinch_gap)

func _enter_phase(n: int) -> void:
	super._enter_phase(n)
	_combo_next = 0
	_burst = 0
	guard = 3 if n == 1 else 0
	_guard_broken = false
	flying = n >= 4
	boss_climb = n <= 2
	if n == 4:   # naik ke karpet sarung
		Fx.ring(global_position + Vector2(0.0, -20.0), Color("c9a8ff"))

func _cool() -> float:
	if phase == 1:
		return super._cool()
	return (1.5 - 0.1 * (phase - 2)) * aggression

# ---------- AI ----------
func _ai(delta: float) -> void:
	match state:
		"dive":
			_do_dive(delta)
			return
		"bombrun":
			_do_bombrun(delta)
			return
		"tea":
			state_t -= delta
			velocity.x = 0.0
			if state_t <= 0.0:
				state = "recover"
				state_t = 0.4
				recover_total = 0.4
				cd = _cool() * 0.5
			return
		"transition":
			if phase >= 4 and player:   # melayang naik saat masuk mode udara
				velocity.y = clampf((player.global_position.y - 130.0 - global_position.y) * 2.0, -150.0, 150.0)
	super._ai(delta)

func _deck() -> Array[String]:
	match phase:
		1: return ["thrust", "combo", "combo", "dash"]
		2: return ["swipe", "swipe", "ontel", "stomp"]
		3: return ["lanes", "ball", "ball", "teh", "meltdown"]
		4: return ["bombrun", "dive", "ring", "laser"]
	return ["mirror", "mirror", "ring", "dive", "amuk", "bombrun"]

func _opener() -> String:
	match phase:
		1: return "combo"
		2: return "ontel"
		3: return "teh"
	return "dive"

func _intro_move(n: int) -> String:
	match n:
		2: return "ontel"
		3: return "teh"
		4: return "dive"
		5: return "amuk"
	return ""

func _card_ok(card: String, d: float) -> bool:
	return d < 90.0 if card == "swipe" else true

func _card_patience(card_name: String) -> float:
	if phase == 1:
		return 0.0
	return 3.0 if card_name == "swipe" else 1.6   # sabetan: kakek sabar mendekat dulu

func _choose(delta: float) -> void:
	match phase:
		1:
			flying = false
			super._choose(delta)   # silat: sama seperti Duelist (Guard pulih setelah encok)
		2:
			_slow_face(delta, 1.2)
			var d := absf(_dx())
			velocity.x = facing * spd() if d > 80.0 else 0.0
			if cd > 0.0:
				return
			match _next_attack(delta, d):
				"swipe": _begin_windup("swipe", 0.75, true)
				"ontel": _begin_windup("charge", 1.0, true, true, true)
				"stomp": _begin_windup("stomp", 0.9, false)
		3:
			_slow_face(delta, 1.0)
			var d3 := absf(_dx())
			if d3 > 260.0:
				velocity.x = facing * spd()
			elif d3 < 140.0:
				velocity.x = -facing * spd() * 0.6
			else:
				velocity.x = 0.0
			if cd > 0.0:
				return
			match _next_attack(delta, d3):
				"lanes": _begin_windup("lanes", 0.6, false)
				"ball": _begin_windup("ball", 0.6, false)
				"teh": _begin_windup("teh", 0.5, false, false)
				"meltdown": _begin_windup("meltdown", 1.2, false)
		_:
			flying = true
			_face_player()
			var target := Vector2(player.global_position.x + sin(_anim * 0.7) * 180.0, player.global_position.y - 130.0)
			velocity = ((target - global_position) * 2.0).limit_length(spd())
			if cd > 0.0 or _burst > 0:
				return
			match _next_attack(delta, 0.0):
				"bombrun": _begin_windup("bombrun", 0.8, false)
				"dive": _begin_windup("dive", 0.7, true)
				"ring": _begin_windup("ring", 0.8, true)
				"laser": _begin_windup("laser", 0.8, false)
				"amuk": _begin_windup("amuk", 1.2, false)
				"mirror":
					_mirror_wid = String(player.weapons.current_id())
					var mw: Dictionary = cfg.mirror_windup
					_begin_windup("mirror", float(mw.get(_mirror_wid, 0.45)), true, true, false, true)

func _aim_at() -> float:
	return (player.global_position + Vector2(0.0, -22.0) - (global_position + Vector2(facing * 12.0, -26.0))).angle()

func _execute(kind: String) -> float:
	if kind == "thrust" or kind == "dashthrust" or combo_variant(kind) != "":
		return super._execute(kind)
	var cool := _cool()
	var hz := _hazards()
	match kind:
		"swipe":
			_melee_hit(80.0, float(cfg.swipe_damage), true)
			cd = cool
			return 0.5
		"charge":   # seruduk ontel (boss.gd: terus melaju sampai nabrak dinding -> jatuh/encok)
			state = "charge"
			state_t = 4.5
			_charge_dir = facing
			_hit_done = false
			Sfx.play("dash", -4.0, 0.6)
			return 0.0
		"stomp":
			_wave(facing)
			_wave(-facing)
			Fx.shake(5.0)
			Sfx.play("explosion", -4.0, 0.8)
			cd = cool
			return 0.8
		"lanes":
			if hz:
				for i in 3:
					var x := clampf(player.global_position.x + randf_range(-260.0, 260.0), 80.0, GameConfig.ARENA_W - 80.0)
					hz.add_fire(x, 120.0, 1.0, 4.0, float(cfg.fire_damage))
		"ball":
			var p: Node2D = PROJ.new()
			get_parent().add_child(p)
			var from := global_position + Vector2(facing * 14.0, -40.0)
			p.global_position = from
			p.setup(Vector2.RIGHT, 0.0, float(cfg.ball_damage), false, "lob")
			var dx := player.global_position.x - from.x
			var t := clampf(absf(dx) / 260.0, 0.6, 1.4)
			p.velocity = Vector2(dx / t, -0.5 * 520.0 * t)
			p.pool_w = 60.0
			p.pool_burn = 4.0
			p.pool_dmg = float(cfg.fire_damage)
			p.pool_color = Color("ff6a2a")
			p.tint = Color("c98a3a")
			Sfx.play("throw", -6.0, 0.8)
		"teh":   # duduk ngeteh: lengah (damage x3) - celah utama fase 3
			state = "tea"
			state_t = float(cfg.tea_time)
			Sfx.play("pickup", -8.0, 0.55)
			return 0.0
		"meltdown":
			if hz:
				var gaps: Array[float] = [clampf(player.global_position.x, 120.0, GameConfig.ARENA_W - 120.0),
					randf_range(150.0, GameConfig.ARENA_W - 150.0), randf_range(150.0, GameConfig.ARENA_W - 150.0)]
				gaps.sort()
				var cursor := 0.0
				for g in gaps:
					if g - 55.0 > cursor:
						hz.add_fire((cursor + g - 55.0) * 0.5, g - 55.0 - cursor, 1.5, 3.0, float(cfg.fire_damage))
					cursor = g + 55.0
				if cursor < GameConfig.ARENA_W:
					hz.add_fire((cursor + GameConfig.ARENA_W) * 0.5, GameConfig.ARENA_W - cursor, 1.5, 3.0, float(cfg.fire_damage))
			Sfx.play("roar", -4.0, 0.9)
			cd = cool + 0.5
			return 0.8
		"bombrun":
			state = "bombrun"
			state_t = 4.0
			_run_dir = 1 if global_position.x < GameConfig.ARENA_W * 0.5 else -1
			_target_y = player.global_position.y - 150.0
			_bomb_t = 0.0
			cd = cool
			return 0.0
		"dive":
			state = "dive"
			state_t = 1.5
			_dive_vec = (player.global_position + Vector2(0.0, -18.0) - global_position).normalized() * 380.0
			_hit_done = false
			cd = cool
			return 0.0
		"ring":   # batu akik melingkar: bisa diblok
			var n := 10
			var a0 := _anim
			for i in n:
				var o: Node2D = PROJ.new()
				get_parent().add_child(o)
				o.global_position = global_position + Vector2(0.0, -30.0)
				o.setup(Vector2.from_angle(TAU * i / n + a0), 170.0, float(cfg.orb_damage), true, "orb")
				o.owner_enemy = self
			Sfx.play("enemy_shot", -4.0, 0.8)
		"laser":
			if hz:
				var kinds := ["head", "low", "vert"]
				for i in 2:
					hz.add_laser(kinds.pick_random(), player.global_position.x, 1.2 + 0.5 * i, float(cfg.laser_damage))
		"amuk":
			if hz:
				for i in 8:
					var rx := randf_range(80.0, GameConfig.ARENA_W - 80.0) if i % 2 == 0 else player.global_position.x + randf_range(-160.0, 160.0)
					hz.add_rain(clampf(rx, 40.0, GameConfig.ARENA_W - 40.0), 0.8 + 0.15 * i, float(cfg.rain_damage))
				hz.add_laser(["head", "low", "vert"].pick_random(), player.global_position.x, 1.8, float(cfg.laser_damage))
			Sfx.play("roar", -2.0, 0.8)
			cd = cool + 0.6
			return 0.8
		"mirror":   # meniru senjata pemain; semua pelurunya bisa diblok
			var dmg := float(cfg.damage) * 0.7
			match _mirror_wid:
				"tmp":
					_burst = 5
					_burst_t = 0.0
				"shotgun":
					var base := _aim_at()
					for i in 5:
						shoot(-26.0, Vector2.from_angle(base + lerpf(-0.35, 0.35, i / 4.0)), 270.0, dmg * 0.8, true)
				"sniper":
					shoot(-26.0, Vector2.from_angle(_aim_at()), 800.0, dmg * 2.2, true)
				_:
					shoot(-26.0, Vector2.from_angle(_aim_at()), 380.0, dmg, true)
	cd = cool
	return 0.6

func _do_bombrun(delta: float) -> void:
	state_t -= delta
	velocity = Vector2(_run_dir * 280.0, clampf((_target_y - global_position.y) * 3.0, -200.0, 200.0))
	_bomb_t -= delta
	if _bomb_t <= 0.0:   # kelapa dijatuhkan
		var b: Node2D = PROJ.new()
		get_parent().add_child(b)
		b.global_position = global_position + Vector2(0.0, 6.0)
		b.setup(Vector2.DOWN, 0.0, float(cfg.bomb_damage), false, "bomb")
		b.velocity = Vector2(_run_dir * 70.0, 30.0)
		b.tint = Color("7a5a2a")
		Sfx.play("throw", -8.0, 0.6)
		_bomb_t = 0.26 - 0.03 * (phase - 4)
	var out := (_run_dir > 0 and global_position.x > GameConfig.ARENA_W - 80.0) or (_run_dir < 0 and global_position.x < 80.0)
	if out or state_t <= 0.0:
		state = "recover"
		state_t = 0.6

func _do_dive(delta: float) -> void:
	state_t -= delta
	velocity = _dive_vec
	if not _hit_done and get_hurtbox().intersects(player.get_hurtbox()):
		if player.receive_attack(float(cfg.dive_damage), self, true) != "miss":
			_hit_done = true
	if state == "stagger":
		return
	if is_on_floor() or is_on_wall():
		flying = false   # mendarat -> encok, terbuka (_choose menerbangkannya lagi)
		Fx.shake(5.0)
		Sfx.play("explosion", -4.0)
		stagger(float(cfg.dive_stagger))
	elif state_t <= 0.0:
		state = "recover"
		state_t = 0.5

# ---------- gambar sementara (placeholder; versi final dari aset Antigravity) ----------
const SKIN := Color("d8a878")
const WHITE := Color("eef0f2")
const SARUNG := Color("3a5a8a")
const SARUNG_D := Color("27406a")
const CANE := Color("7a5230")

## Geser badan ke bawah saat duduk di karpet sarung (fase udara).
func _sit_y() -> float:
	return 11.0 if flying else 0.0

func _draw_sprite() -> void:
	if dead:
		_draw_sleep()
		return
	var air := flying or phase >= 4
	var riding := (state == "charge") or (state == "windup" and attack_kind == "charge")
	var bob := sin(_anim * 2.2) * 2.0 if air else 0.0
	var oy := bob + (-10.0 if riding else 0.0)
	var wp := EnemyVisuals.windup_progress(self) if state == "windup" else 0.0
	var strike := clampf(attack_fx_t / maxf(attack_fx_total, 0.05), 0.0, 1.0) if attack_fx_t > 0.0 else 0.0
	var encok := stagger_left > 0.0
	if riding:
		_draw_ontel()
	if air:
		# karpet sarung kotak-kotak
		draw_rect(Rect2(-24, -4 + bob, 48, 5), _col(SARUNG))
		for i in 6:
			draw_rect(Rect2(-24 + i * 8, -4 + bob, 3, 5), _col(SARUNG_D))
		draw_rect(Rect2(-26, -3 + bob, 2, 3), _col(WHITE))
		draw_rect(Rect2(24, -3 + bob, 2, 3), _col(WHITE))
		# bersila
		draw_rect(Rect2(-11, -12 + bob, 22, 8), _col(SARUNG))
		draw_rect(Rect2(-11, -12 + bob, 22, 2), _col(SARUNG_D))
		oy = bob + _sit_y()
	else:
		# sarung + sandal (kaki terangkat saat hentakan)
		var lift := -8.0 * wp if (state == "windup" and attack_kind == "stomp") else 0.0
		draw_rect(Rect2(-9, -24 + oy, 18, 22), _col(SARUNG))
		for i in 3:
			draw_rect(Rect2(-9, -20 + i * 7 + oy, 18, 2), _col(SARUNG_D))
		draw_rect(Rect2(-8, -2 + oy, 7, 2), _col(Color("6a4a2a")))
		draw_rect(Rect2(2, -2 + oy + lift, 7, 2), _col(Color("6a4a2a")))
	var hunch := 2.0 if not encok else 4.0
	# kaos putih
	draw_rect(Rect2(-9 + hunch, -40 + oy, 17, 17), _col(WHITE))
	# kepala, rambut & kumis putih, kacamata, peci
	var hx := 1.0 + hunch
	draw_rect(Rect2(hx - 2, -49 + oy, 11, 10), _col(SKIN))
	draw_rect(Rect2(hx - 3, -46 + oy, 3, 5), _col(WHITE))
	draw_rect(Rect2(hx + 4, -41 + oy, 5, 1), _col(WHITE))
	var lens := Color("202024")
	if not _outline and state == "windup" and (attack_kind == "laser" or attack_kind == "amuk"):
		lens = Color(1.0, 0.25 + 0.5 * (1.0 - wp), 0.2)   # kacamata berpendar sebelum sorot
	draw_rect(Rect2(hx + 3, -46 + oy, 6, 2), _col(lens))
	draw_rect(Rect2(hx - 2, -53 + oy, 11, 4), _col(Color("f6f6f6")))
	# lengan + tongkat / benda di tangan
	var hand := Vector2(10, -27 + oy)
	var tip := Vector2(14, 0 + oy)
	var v := combo_variant(attack_kind if state == "windup" else last_attack)
	if encok:
		hand = Vector2(-10, -28 + oy)   # memegangi pinggang
		tip = Vector2(-14, 0 + oy)
	elif state == "windup":
		match attack_kind:
			"thrust", "dashthrust":
				hand = Vector2(-2 - 4 * wp, -30 + oy)
				tip = hand + Vector2(22, 0)
			"swipe":
				hand = Vector2(2, -34 - 14 * wp + oy)
				tip = hand + Vector2(-6, -16)
			"teh", "lanes", "ball", "meltdown":
				hand = Vector2(10, -34 + oy)
				tip = hand + Vector2(4, 22)
			_:
				if v == "low":
					hand = Vector2(2 - 4 * wp, -16 + oy)
					tip = hand + Vector2(-14, 6)
				elif v == "final":
					hand = Vector2(0 - 6 * wp, -40 - 14 * wp + oy)
					tip = hand + Vector2(-10, -20)
				elif v == "high":
					hand = Vector2(2 - 3 * wp, -36 - 10 * wp + oy)
					tip = hand + Vector2(-6, -16)
	elif strike > 0.0:
		hand = Vector2(14, -30 + oy)
		tip = hand + Vector2(22 + 6 * strike, -2)
	elif state == "dashthrust":
		hand = Vector2(14, -30 + oy)
		tip = hand + Vector2(24, 0)
	draw_line(Vector2(5 + hunch, -36 + oy), hand, _col(WHITE), 3.0)
	draw_rect(Rect2(hand.x - 2, hand.y - 2, 4, 4), _col(SKIN))
	if state == "tea" or (state == "windup" and attack_kind == "teh"):
		draw_rect(Rect2(hand.x - 3, hand.y - 6, 6, 6), _col(Color("b8b0a0")))   # gelas teh
		if not _outline:
			for i in 2:
				var sy := hand.y - 10.0 - i * 5.0 - fmod(_anim * 10.0, 5.0)
				draw_rect(Rect2(hand.x - 1 + i, sy, 2, 3), Color(1, 1, 1, 0.35))
	elif state == "windup" and attack_kind in ["lanes", "ball", "meltdown"]:
		draw_rect(Rect2(hand.x - 4, hand.y - 6, 8, 8), _col(Color("8a6a3a")))   # buntelan daun
		if not _outline:
			draw_rect(Rect2(hand.x - 3, hand.y - 10, 6, 5), Color(1.0, 0.5, 0.15, 0.6 + 0.3 * wp))
	elif state == "windup" and attack_kind == "dashthrust":
		draw_rect(Rect2(hand.x - 3, hand.y - 2, 8, 3), _col(Color("c02828")))   # sandal kilat
	else:
		draw_line(hand, tip, _col(CANE), 2.0)
	if state == "dashthrust" and not _outline:
		for i in 3:
			draw_rect(Rect2(-30 - i * 12, -34 + i * 8 + oy, 10, 2), Color(1, 1, 1, 0.4))
	# titik encok fase 5
	if phase >= 5 and not _outline:
		var r: Rect2 = WEAK_SPOTS[_weak_i]
		var pulse := 0.5 + 0.5 * sin(_anim * 6.0)
		var rr := Rect2(r.position + Vector2(0, _sit_y() + bob), r.size)
		draw_rect(rr, Color(1.0, 0.3 + 0.4 * pulse, 0.2, 0.55))
		draw_rect(rr.grow(-4.0), Color(1.0, 0.9, 0.6, 0.8))
	if state == "transition" and not _outline:
		draw_rect(Rect2(-26, -58 + oy, 52, 60), Color(1, 0.9, 0.5, 0.2))

func _draw_ontel() -> void:
	var c := _col(Color("2a2a30"))
	for wx in [-16.0, 16.0]:
		draw_arc(Vector2(wx, -8), 8.0, 0.0, TAU, 14, c, 2.0)
	draw_line(Vector2(-16, -8), Vector2(0, -16), c, 2.0)
	draw_line(Vector2(0, -16), Vector2(16, -8), c, 2.0)
	draw_line(Vector2(0, -16), Vector2(12, -24), c, 2.0)
	draw_rect(Rect2(-4, -18, 8, 3), _col(Color("4a3020")))

## Kalah: ketiduran di lantai.
func _draw_sleep() -> void:
	draw_rect(Rect2(-22, -8, 26, 8), _col(SARUNG))
	draw_rect(Rect2(4, -9, 14, 9), _col(WHITE))
	draw_rect(Rect2(18, -10, 10, 9), _col(SKIN))
	draw_rect(Rect2(26, -11, 4, 8), _col(Color("f6f6f6")))
	if not _outline:
		var k := fmod(_anim, 1.5) / 1.5
		draw_rect(Rect2(26 + 6 * k, -24 - 14 * k, 5, 5), Color(1, 1, 1, 1.0 - k))
