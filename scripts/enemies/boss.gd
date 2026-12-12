extends "res://scripts/enemies/enemy_base.gd"
## Boss "Warden" dengan fase. Setiap fase menambah pola baru:
## Fase 1: swipe (bisa diblok) + slam gelombang tanah (lompat/dash)
## Fase 2: + charge (dash menghindar, nabrak dinding = terbuka) + volley peluru pink (bisa diblok)
## Fase 3: + quake (ledakan tanah bertanda, harus pindah) + memanggil anak buah
## Titik lemah: kepala (crit besar), dan saat terhuyung (stagger) damage +25%.
## Kebal flash grenade. Fase terakhir ditentukan max_phase (2 = mini-boss).

signal phase_changed(n)

var boss_name := "WARDEN"
var phase := 1
var max_phase := 3
var blasts: Array = []        # {x, t}
var _charge_dir := 1
var _hit_done := false
var _invuln := 0.0
var _immune_pop := 0.0
var _flinch_cd := 0.0

func _init() -> void:
	type_id = "warden"
	is_boss = true

func stun(_t: float) -> void:
	pass   # kebal stun

func take_hit(damage: float, dir: Vector2, knockback := 0.0, hit_pos := Vector2.ZERO,
		armor_pierce := 0.0, crit_mult := 1.5, interrupt_t := 0.0) -> void:
	if dead:
		return
	if _invuln > 0.0:
		# kebal saat ganti fase: beri tanda supaya pemain tahu tembakannya memang tidak masuk
		if _immune_pop <= 0.0:
			_immune_pop = 0.4
			Fx.popup(global_position + Vector2(0.0, -height - 6.0), "KEBAL", Color("9aa3ad"))
		return
	super.take_hit(damage, dir, knockback, hit_pos, armor_pierce, crit_mult, interrupt_t)
	if dead:
		return
	_check_phase()

## Gerbang fase: damage tidak bisa melompati batas fase (burst TMP/sniper tidak bisa skip fase).
## Sisa damage dibuang, boss masuk transisi (kebal sebentar).
func _clamp_damage(dmg: float) -> float:
	if phase >= max_phase:
		return dmg
	var gate := health.max_health * (1.0 - float(phase) / float(max_phase))
	return minf(dmg, maxf(health.current - gate + 0.01, 0.0))

## Fase naik rata sesuai max_phase (2 fase: 50%; 3 fase: 67%/33%; 5 fase: tiap 20%).
func _check_phase() -> void:
	if dead:
		return
	var ratio := health.current / health.max_health
	var want := clampi(1 + int(floor((1.0 - ratio) * max_phase)), 1, max_phase)
	if want > phase:
		_enter_phase(want)

var _turn_t := 0.0

## Menoleh ke pemain dengan jeda (boss besar tidak langsung berbalik -> punggung bisa diserang).
func _slow_face(delta: float, interval := 1.2) -> void:
	_turn_t -= delta
	var want := 1 if player.global_position.x >= global_position.x else -1
	if want != facing and _turn_t <= 0.0:
		facing = want
		_turn_t = interval

## Bazoka kena langsung: mati seketika, menembus KEBAL dan gerbang fase.
func bazooka_kill() -> void:
	if dead:
		return
	_invuln = 0.0
	phase = max_phase
	health._invuln_left = 0.0
	Fx.popup(global_position + Vector2(0.0, -height - 22.0), "BAZOKA!", Color("ffb040"))
	health.take_damage(health.current + 1.0)

## Boss pengecualian (Architect): bazoka kena langsung = fase sekarang langsung habis.
func bazooka_phase_skip() -> void:
	if dead:
		return
	if phase >= max_phase:
		set_meta("bazooka_kill", true)
		bazooka_kill()
		return
	_invuln = 0.0
	var gate := health.max_health * (1.0 - float(phase) / float(max_phase))
	Fx.popup(global_position + Vector2(0.0, -height - 22.0), "FASE HANCUR!", Color("ffb040"))
	health.take_damage(maxf(health.current - gate + 0.01, 0.0))
	_check_phase()

func _hazards() -> Node:
	return get_tree().get_first_node_in_group("hazards")

func _die() -> void:
	var hz := _hazards()
	if hz:
		hz.clear()
	for m in get_tree().get_nodes_in_group("boss_minions"):
		m.queue_free()
	for p in get_tree().get_nodes_in_group("enemy_projectiles"):
		p.queue_free()
	super._die()

func _enter_phase(n: int) -> void:
	phase = n
	_bag.clear()
	_card = ""
	_intro = _intro_move(n)
	# Transisi menggantikan terhuyung/stun. Kalau stagger dibiarkan, enemy_base terus memaksa
	# state = "stagger" sehingga cabang "transition" di _ai tidak pernah jalan -> _invuln tidak
	# pernah turun dan boss KEBAL selamanya (sering terjadi: fase pecah tepat saat celah terhuyung).
	stagger_left = 0.0
	stun_left = 0.0
	state = "transition"
	state_t = 1.2
	_invuln = 1.2
	telegraph = 0
	blasts.clear()
	for p in get_tree().get_nodes_in_group("enemy_projectiles"):
		p.queue_free()
	Fx.boss_phase_fx(global_position + Vector2(0.0, -height * 0.55), boss_name, n, max_phase)
	_phase_supply()
	Sfx.play("roar")
	Fx.shake(6.5)
	Fx.hitstop(float(GameConfig.HIT_FX.boss_phase))
	phase_changed.emit(n)

## Tiap ganti fase boss menjatuhkan 1 amunisi (pertarungan panjang tidak buntu karena peluru habis).
func _phase_supply() -> void:
	var a := get_tree().get_first_node_in_group("arena")
	if a and a.get("waves") and a.waves and a.waves.has_method("drop_ammo_near"):
		a.waves.drop_ammo_near(global_position)

func _physics_process(delta: float) -> void:
	if not dead:
		_tick_blasts(delta)
		_tick_perch(delta)
	_immune_pop -= delta
	_flinch_cd = maxf(_flinch_cd - delta, 0.0)
	# Pengaman: KEBAL hanya boleh bertahan selama state "transition" (yang mengaturnya sendiri).
	if _invuln > 0.0 and state != "transition":
		_invuln = maxf(_invuln - delta, 0.0)
	super._physics_process(delta)

# ---------- anti free-hit ----------
# Pemain tidak boleh bebas menembak dari tempat yang tidak terjangkau boss:
# - pemain berdiri di platform lebih tinggi terlalu lama -> platform itu diruntuhkan (ada tanda merah 1 detik);
# - boss (yang bisa memanjat) tertinggal di platform di atas pemain -> ia menjatuhkan diri ke lantai.
var _perch_t := 0.0
var _perch_cd := 0.0
var _drop_t := 0.0
var _perch_rect := Rect2()

## Detik pemain boleh bertengger di platform yang tidak terjangkau. 0 = nonaktif
## (boss yang bisa membalas ke atas dengan peluru, atau boss terbang).
func _perch_limit() -> float:
	return 3.0

func _tick_perch(delta: float) -> void:
	if _drop_t > 0.0:
		_drop_t -= delta
		if _drop_t <= 0.0:
			collision_mask = 17   # platform solid lagi
	_perch_cd = maxf(_perch_cd - delta, 0.0)
	var limit := _perch_limit()
	if limit <= 0.0 or flying or _dropping or player == null or player.health.dead:
		_perch_t = 0.0
		return
	var gap := global_position.y - player.global_position.y   # > 0: pemain lebih tinggi dari boss
	var player_up: bool = gap > 30.0 and player.is_on_floor()
	var boss_up: bool = gap < -30.0 and is_on_floor()
	if player_up or boss_up:
		_perch_t += delta
	else:
		_perch_t = maxf(_perch_t - delta * 2.0, 0.0)
	if state != "idle" or _perch_cd > 0.0:
		return
	if boss_up and _perch_t >= minf(limit, 1.5):
		_perch_t = 0.0
		_perch_cd = 2.0
		collision_mask = 1   # jatuh menembus platform, seperti pemain (S dua kali)
		_drop_t = 0.45
	elif player_up and _perch_t >= limit:
		_perch_t = 0.0
		_perch_cd = 2.5
		var arena := get_tree().get_first_node_in_group("arena")
		_perch_rect = Rect2()
		if arena and arena.has_method("platform_under"):
			var i: int = arena.platform_under(player.global_position)
			if i >= 0:
				_perch_rect = arena.PLATFORMS[i]
		Fx.popup(global_position + Vector2(0.0, -height - 18.0), "PLATFORM RETAK!", Color("ff8a5a"))
		_begin_windup("@perch", 1.0, false)

# ---------- blok sempurna: tersentak ----------
## Boss kena blok sempurna = tersentak sesaat (tidak memutus serangan, tanpa bonus damage).
## Tidak berlaku saat seruduk / tukikan / aksi khusus lain (state di luar FLINCH_STATES),
## karena serangan itu sudah punya celah sendiri (menabrak dinding / mendarat).
const FLINCH_STATES := ["attack", "recover", "windup", "idle"]

func on_perfect_block() -> void:
	_parry_flinch()

## Jeda minimum antar-sentakan (anti dikunci terus).
func _flinch_gap() -> float:
	return float(GameConfig.ATTACK_READ.boss_flinch_gap)

func _parry_flinch() -> void:
	if dead or _invuln > 0.0 or _flinch_cd > 0.0 or not (String(state) in FLINCH_STATES):
		return
	flinch_left = float(GameConfig.ATTACK_READ.boss_flinch)
	_flinch_cd = _flinch_gap()
	_knock_x = -facing * 120.0   # terdorong mundur sedikit

func _special_execute(kind: String) -> float:
	if kind != "@perch":
		return -1.0
	var arena := get_tree().get_first_node_in_group("arena")
	if arena and arena.has_method("break_platform_under"):
		arena.break_platform_under(player.global_position, 6.0)
	_perch_rect = Rect2()
	Fx.shake(5.0)
	Sfx.play("explosion", -4.0, 0.8)
	cd = maxf(cd, 0.8)
	return 0.6

func _tick_blasts(delta: float) -> void:
	var keep: Array = []
	for b in blasts:
		b.t -= delta
		if b.t <= 0.0:
			_blast(float(b.x))
		else:
			keep.append(b)
	blasts = keep

func _blast(x: float) -> void:
	Fx.explosion(Vector2(x, global_position.y - 24.0), 30.0, Color("ff7a2a"))
	Sfx.play("explosion", -6.0)
	Fx.shake(3.0)
	if player and not player.health.dead:
		var r := Rect2(x - 18.0, global_position.y - 130.0, 36.0, 130.0)
		if r.intersects(player.get_hurtbox()):
			player.receive_attack(float(cfg.quake_damage), self, false)

func _ai(delta: float) -> void:
	match state:
		"transition":
			state_t -= delta
			_invuln = maxf(state_t, 0.0)
			velocity.x = 0.0
			if state_t <= 0.0:
				_invuln = 0.0
				state = "idle"
				cd = 0.6
		"charge":
			state_t -= delta
			velocity.x = _charge_dir * 340.0
			if not _hit_done:
				if _melee_hit(28.0, float(cfg.charge_damage), true, true) == "hit":
					_hit_done = true
			if is_on_wall():
				Fx.shake(6.0)
				Sfx.play("explosion", -4.0)
				stagger(float(cfg.get("wall_stagger", 2.2)))   # menabrak dinding -> terbuka
				cd = 1.0
			elif state_t <= 0.0:
				state = "recover"
				state_t = 0.6
				cd = 1.0
		_:
			_choose(delta)

# ---------- deck serangan ----------
# Serangan diambil dari "tumpukan kartu" per fase yang dikocok, bukan acak murni:
# - serangan yang sama tidak keluar lebih dari 2x beruntun;
# - serangan PEMBUKA CELAH (_opener) dijamin keluar tiap <= 4 serangan;
# - serangan baru tiap fase diperkenalkan sekali dengan windup lebih lambat.
# Subclass cukup mengisi _deck(), _opener(), _intro_move(), _card_ok(), lalu memanggil _next_attack().
var _bag: Array[String] = []
var _hist: Array[String] = []
var _since_opener := 0
var _intro := ""
var _card := ""
var _card_intro := false
var _card_wait := 0.0

## Kartu serangan fase ini (nama ganda = lebih sering).
func _deck() -> Array[String]:
	match phase:
		1: return ["swipe", "swipe", "slam", "slam"]
		2: return ["swipe", "slam", "charge", "volley"]
	return ["swipe", "slam", "charge", "volley", "quake"]

## Serangan yang membuka celah serangan balik. "" = tidak ada.
func _opener() -> String:
	return "charge" if phase >= 2 else ""

## Serangan baru yang dipamerkan pertama kali (windup lebih lambat) saat masuk fase n.
func _intro_move(n: int) -> String:
	match n:
		2: return "charge"
		3: return "quake"
	return ""

## Apakah kartu bisa dipakai sekarang (d = jarak horizontal ke pemain).
func _card_ok(card: String, d: float) -> bool:
	return d < 90.0 if card == "swipe" else true

## Lama boss boleh menunggu (mis. berjalan mendekat) sebelum kartu yang belum bisa dipakai dibuang.
func _card_patience(_card_name: String) -> float:
	return 1.6

func _draw_card() -> String:
	if _intro != "":
		var it := _intro
		_intro = ""
		_card_intro = true
		return it
	_card_intro = false
	var op := _opener()
	if op != "" and _since_opener >= 4:
		_bag.erase(op)
		return op
	var i := 0
	while true:
		if i >= _bag.size():
			var more := _deck().duplicate()
			more.shuffle()
			_bag.append_array(more)
		var c: String = _bag[i]
		var repeat := _hist.size() >= 2 and _hist[-1] == c and _hist[-2] == c
		if not repeat or i > 40:
			_bag.remove_at(i)
			return c
		i += 1
	return ""

## Serangan berikutnya dari deck, atau "" bila kartu yang terambil belum bisa dipakai
## (boss mendekat / menunggu dulu). Panggil hanya saat cd <= 0.
func _next_attack(delta: float, d: float) -> String:
	if _card == "":
		_card = _draw_card()
		_card_wait = 0.0
	if not _card_ok(_card, d):
		_card_wait += delta
		if _card_wait < _card_patience(_card):
			return ""
		_card = _draw_card()
		_card_wait = 0.0
		if not _card_ok(_card, d):
			return ""
	var c := _card
	_card = ""
	_hist.append(c)
	if _hist.size() > 4:
		_hist.pop_front()
	_since_opener = 0 if c == _opener() else _since_opener + 1
	if _card_intro:
		_card_intro = false
		windup_scale = float(GameConfig.SCALING.boss_intro_windup)
		Fx.popup(global_position + Vector2(0.0, -height - 30.0), "SERANGAN BARU!", Color("ffd36b"))
	return c

func _choose(delta: float) -> void:
	_face_player()
	var d := absf(_dx())
	var pick := _next_attack(delta, d) if cd <= 0.0 else ""
	if pick == "":
		velocity.x = facing * spd() if d > 70.0 else 0.0
		return
	velocity.x = 0.0
	match pick:
		"swipe": _begin_windup("swipe", 0.8, true)
		"slam": _begin_windup("slam", 1.0, false)
		"charge": _begin_windup("charge", 1.0, true, true, true)
		"volley": _begin_windup("volley", 0.7, true)          # peluru pink: bisa diblok
		"quake": _begin_windup("quake", 0.6, false)           # merah: pindah posisi

func _execute(kind: String) -> float:
	var cool := (1.3 - 0.25 * (phase - 1)) * aggression
	match kind:
		"swipe":
			_melee_hit(80.0, float(cfg.swipe_damage), true)
			cd = cool
			return 0.5
		"slam":
			_wave(facing)
			if phase >= 2:
				_wave(-facing)
			Fx.shake(4.0)
			Sfx.play("explosion", -6.0, 1.2)
			cd = cool
			return 0.7
		"charge":
			state = "charge"
			state_t = 4.5   # terus menyeruduk sampai menabrak dinding: celah serangan balik pasti datang
			_charge_dir = facing
			_hit_done = false
			return 0.0
		"volley":
			var base := (player.global_position + Vector2(0.0, -22.0) - (global_position + Vector2(0.0, -50.0))).angle()
			var i := 0
			for off in [-0.5, -0.25, 0.0, 0.25, 0.5]:
				var p: Node2D = preload("res://scripts/projectiles/enemy_projectile.gd").new()
				get_parent().add_child(p)
				p.global_position = global_position + Vector2(facing * 24.0, -50.0)
				p.setup(Vector2.from_angle(base + off), 200.0, float(cfg.volley_damage), true, "orb")
				i += 1
			Sfx.play("enemy_shot", -4.0, 0.7)
			cd = cool
			return 0.6
		"quake":
			var px := player.global_position.x
			for off in [-130.0, -65.0, 0.0, 65.0, 130.0]:
				blasts.append({"x": clampf(px + off, 40.0, GameConfig.ARENA_W - 40.0), "t": 0.9})
			cd = cool + 0.4
			return 0.9
	return 0.4

func _wave(dir: int) -> void:
	var w: Node2D = preload("res://scripts/projectiles/enemy_projectile.gd").new()
	get_parent().add_child(w)
	w.global_position = global_position + Vector2(dir * 40.0, 0.0)
	w.setup(Vector2(dir, 0.0), 210.0, float(cfg.slam_damage), false, "wave")

func _draw_sprite() -> void:
	var step := int(_anim * 4.0) % 2 if absf(velocity.x) > 5.0 else 0
	var t := 0.0
	if state == "windup":
		var total := 0.8 if attack_kind == "swipe" else 1.0
		t = clampf(1.0 - state_t / (total * aggression), 0.0, 1.0)
	var raise := -30.0 * t
	var steel := Color("4a4f5c")
	var glow := Color("ff3030") if phase < 3 else Color("ff9a30")
	draw_rect(Rect2(-18, -24, 14, 24 - step * 3), _col(Color("22252d")))
	draw_rect(Rect2(4, -24, 14, 22 + step * 3), _col(Color("22252d")))
	draw_rect(Rect2(-24, -62, 48, 40), _col(steel))
	draw_rect(Rect2(-24, -62, 48, 5), _col(Color("6a7080")))
	# duri bahu
	draw_rect(Rect2(-26, -72, 6, 12), _col(Color("2a2d36")))
	draw_rect(Rect2(14, -72, 6, 12), _col(Color("2a2d36")))
	# kepala (titik lemah) dengan visor menyala
	draw_rect(Rect2(-11, -78, 22, 18), _col(Color("353945")))
	draw_rect(Rect2(-2, -72, 12, 5), _col(glow))
	# lengan dan senjata
	draw_rect(Rect2(14, -56 + raise, 28, 10), _col(steel))
	draw_rect(Rect2(36, -70 + raise, 14, 34), _col(Color("2d3038")))
	if state == "transition" and not _outline:
		draw_rect(Rect2(-26, -80, 52, 82), Color(1, 0.3, 0.2, 0.25))

func _draw() -> void:
	super._draw()
	# tanda platform yang akan runtuh
	if state == "windup" and attack_kind == "@perch" and _perch_rect.size.x > 0.0:
		var pulse := 0.35 + 0.30 * sin(Time.get_ticks_msec() / 60.0)
		draw_rect(Rect2(_perch_rect.position - global_position, _perch_rect.size), Color(1.0, 0.25, 0.15, pulse))
	# penanda ledakan tanah (quake)
	for b in blasts:
		var lx: float = float(b.x) - global_position.x
		var k := 1.0 - clampf(float(b.t) / 0.9, 0.0, 1.0)
		draw_rect(Rect2(lx - 18, -4, 36, 4), Color(1, 0.3, 0.1, 0.5 + 0.5 * k))
		draw_rect(Rect2(lx - 18, -4 - 100 * k, 36, 2), Color(1, 0.5, 0.2, 0.6))
