extends "res://scripts/enemies/boss.gd"
## Boss wave 30 "Duelist": duel anggar.
## - GUARD 3 pip: selama guard aktif damage hanya 10%. Tiap BLOK SEMPURNA pemain memecah 1 pip.
##   Guard pecah = terhuyung 4 detik dan damage x1.5.
## - Serangan: thrust (blok), combo 3 tebasan (blok beruntun!), blink ke belakang pemain.
## - Tiap tusukan / tebasan diakhiri dash tipis ke depan (maks. 120 / 70 px) supaya selalu menjangkau.
## - Combo terbaca: tebasan atas / bawah bergantian, jeda "kembali kuda-kuda" di antaranya, bunyi
##   makin tinggi, tebasan TERAKHIR = penutup (ancang-ancang lebih lama, lebih sakit). Hanya tebasan
##   pertama yang dash tipis; berikutnya melangkah kecil tanpa efek. Angka di ENEMIES.duelist.
## - Fase 2: klon palsu (HP 1). Fase 3: combo 4 tebasan, lebih cepat.
## - FATAL "tusukan kilat": merunduk, pedang ditarik & berpendar merah, lalu melesat menembus pemain
##   3x bolak-balik (kanan-kiri-kanan). TIDAK bisa diblok: dash / lompati tiap lesatan. Tiap lesatan
##   didahului bidik ulang singkat (diam sesaat) supaya pemain sempat bereaksi. Selesai = terbuka.
## Keterbacaan (boss blok sempurna): combo bertempo TETAP per fase (tidak dipercepat agresi wave) supaya
## ritmenya bisa dirasakan; tusukan melangkah maju SELAMA ancang-ancang (jarak sudah tetap saat pose
## diam di puncak), bukan meloncat saat pukulan; ancang-ancang setelah blink lebih panjang.

const DECOY := preload("res://scripts/enemies/decoy_enemy.gd")

var guard := 3
var _guard_broken := false
var _step_left := 0.0   # sisa langkah maju tusukan (px), dijalankan di awal ancang-ancang

## Tempo combo per fase: [tebasan pertama, tebasan berikutnya] (detik, tidak dipercepat agresi).
const COMBO_TEMPO := {1: [0.60, 0.52], 2: [0.55, 0.48], 3: [0.50, 0.44]}
const THRUST_WINDUP := 0.60
const BLINK_THRUST_WINDUP := 0.75
const STEP_SPEED := 300.0
## Dash tipis saat memukul: menutup sisa jarak supaya blok sempurna yang tepat waktu tidak "meleset"
## karena pemain sedikit di luar jangkauan. Hanya maju ke DEPAN (dash melewati Duelist = tetap lolos).
const LUNGE_MAX := {"thrust": 120.0, "combo": 70.0}
const LUNGE_MARGIN := 14.0
## Tusukan kilat (fatal, tak bisa diblok).
const DASH_COUNT := 3
const DASH_WINDUP := 0.9      # ancang-ancang pertama (merunduk + gemuruh)
const DASH_REAIM := 0.5       # bidik ulang di antara lesatan (termasuk diam di puncak)
const DASH_SPEED := 700.0     # px/dtk: cepat tapi masih bisa dibaca (Lesatan ~0,4-0,6 dtk)
const DASH_OVERSHOOT := 130.0 # melesat melewati pemain sejauh ini
const DASH_MAX := 460.0
const DASH_DMG := 1.3
const DASH_RECOVER := 1.1     # celah serangan balik setelah lesatan terakhir
var _dash_left := 0
var _dash_target := 0.0
var _dash_hit := false
var _combo_next := 0   # tebasan berikutnya setelah jeda "cgap"

func _lunge(reach: float, max_dist: float, fx := true) -> void:
	if player == null or signf(_dx()) != float(facing):
		return
	var hb: Rect2 = player.get_hurtbox()
	var x0 := global_position.x + facing * width * 0.5
	var gap := ((hb.position.x - x0) if facing > 0 else (x0 - hb.end.x)) - (reach - LUNGE_MARGIN)
	if gap <= 0.0:
		return
	var from := global_position
	global_position.x = clampf(global_position.x + facing * minf(gap, max_dist), 40.0, GameConfig.ARENA_W - 40.0)
	if not fx:
		return
	Fx.attack_fx(from + Vector2(0.0, -height * 0.5), "thrust", facing, absf(global_position.x - from.x) + 10.0,
		Color(0.5, 0.86, 1.0, 0.5), 0.14)
	Sfx.play("dash", -12.0, 1.4)

func _init() -> void:
	type_id = "duelist"
	boss_name = "DUELIST"
	is_boss = true
	boss_climb = true   # cukup kecil: memanjat platform seperti kroco (tidak bisa difree-hit dari atas)

func _damage_mult(_dir: Vector2, _hit_pos: Vector2, _ap: float) -> float:
	return 0.1 if guard > 0 else 1.5

func on_perfect_block() -> void:
	guard = maxi(guard - 1, 0)
	Fx.popup(global_position + Vector2(0.0, -height - 24.0), "GUARD %d" % guard, Color("7fdcff"))
	if guard <= 0:
		_guard_broken = true
		stagger(4.0)   # semua pip pecah: terbuka 4 detik
	else:
		_parry_flinch()   # tersentak tiap blok sempurna, juga di tengah combo

func _flinch_gap() -> float:
	return 0.0

func _tempo() -> Array:
	return COMBO_TEMPO.get(clampi(phase, 1, 3), COMBO_TEMPO[3])

func _combo_total() -> int:
	var h: Array = cfg.combo_hits
	return int(h[clampi(phase, 1, h.size()) - 1])

## Variasi tebasan combo untuk pose & bunyi: "high" (dari atas), "low" (dari bawah), "final" (penutup).
func combo_variant(kind: String) -> String:
	if kind.length() != 2 or not kind.begins_with("c"):
		return ""
	var n := int(kind.substr(1))
	if n >= _combo_total():
		return "final"
	return "high" if n % 2 == 1 else "low"

## Ancang-ancang tebasan ke-n (tempo tetap; penutup lebih lama).
func _combo_windup(n: int) -> void:
	var t: float = float(_tempo()[0 if n == 1 else 1])
	if n >= _combo_total():
		t += float(cfg.combo_final_extra)
	_begin_windup("c%d" % n, t, true, true, false, true)

## Bunyi ancang-ancang combo makin tinggi; penutup berat & rendah.
func _windup_sfx(fatal: bool) -> void:
	var v := combo_variant(attack_kind)
	if v == "":
		super(fatal)
		return
	if v == "final":
		Sfx.play("enemy_windup", -4.0, 0.7)
	else:
		Sfx.play("enemy_windup", -8.0, 1.0 + 0.18 * (int(attack_kind.substr(1)) - 1))

## Tusukan: ancang-ancang bertempo tetap + langkah maju di awal ancang-ancang sampai jarak tusuk.
func _start_thrust(t: float) -> void:
	_begin_windup("thrust", t, true, true, false, true)
	if state == "windup":
		_step_left = clampf(absf(_dx()) - 40.0, 0.0, 90.0)

func _physics_process(delta: float) -> void:
	super(delta)
	if dead or _step_left <= 0.0 or flinch_left > 0.0:
		return
	if state != "windup" or attack_kind != "thrust":
		_step_left = 0.0
		return
	var step := minf(_step_left, STEP_SPEED * delta)
	global_position.x = clampf(global_position.x + facing * step, 40.0, GameConfig.ARENA_W - 40.0)
	_step_left -= step

## Mulai satu lesatan ke arah pemain (menembus & melewatinya).
func _start_dash() -> void:
	var dx := _dx()
	if absf(dx) > 2.0:
		facing = 1 if dx > 0.0 else -1
	var want := absf(dx) + DASH_OVERSHOOT
	_dash_target = clampf(global_position.x + facing * minf(want, DASH_MAX), 40.0, GameConfig.ARENA_W - 40.0)
	_dash_hit = false
	state = "dashthrust"
	state_t = 1.5   # pengaman
	Sfx.play("dash", -3.0, 0.85)

func _ai(delta: float) -> void:
	if state == "cgap":
		# jeda "kembali kuda-kuda" antar tebasan combo (tempo tetap)
		state_t -= delta
		velocity.x = 0.0
		if state_t <= 0.0:
			_face_player()
			_combo_windup(_combo_next)
		return
	if state != "dashthrust":
		super(delta)
		return
	state_t -= delta
	velocity.x = facing * DASH_SPEED
	attack_fx_t = attack_fx_total   # lengan tetap terjulur selama melesat
	if not _dash_hit and _melee_hit(26.0, float(cfg.damage) * DASH_DMG, false) != "miss":
		_dash_hit = true   # sekali kena (atau dihindari dash) per lesatan
	var arrived := (global_position.x - _dash_target) * facing >= 0.0
	if arrived or is_on_wall() or state_t <= 0.0:
		velocity.x = 0.0
		_dash_left -= 1
		if _dash_left > 0:
			_face_player()
			_begin_windup("dashthrust", DASH_REAIM, false, true, false, true)
			state_t = DASH_REAIM   # bidik ulang lebih singkat dari ancang-ancang pertama
			windup_total = DASH_REAIM
		else:
			state = "recover"
			state_t = DASH_RECOVER
			recover_total = DASH_RECOVER
			cd = _cool()

func _cool() -> float:
	return (1.0 - 0.18 * (phase - 1)) * aggression

func _decoys() -> int:
	var n := 0
	for m in get_tree().get_nodes_in_group("boss_minions"):
		if m.type_id == "decoy":
			n += 1
	return n

func _choose(_delta: float) -> void:
	if _guard_broken and stagger_left <= 0.0:
		guard = 3
		_guard_broken = false
	_face_player()
	var d := absf(_dx())
	if d > 90.0:
		velocity.x = facing * spd() * 1.6
	elif d < 40.0:
		velocity.x = -facing * spd() * 0.6
	else:
		velocity.x = 0.0
	if cd > 0.0:
		return
	match _next_attack(_delta, d):
		"thrust": _start_thrust(THRUST_WINDUP)
		"combo": _combo_windup(1)
		"blink": _begin_windup("blink", 0.5, false, false)
		"clones": _begin_windup("clones", 0.8, false, false)
		"dash":
			_dash_left = DASH_COUNT
			_begin_windup("dashthrust", DASH_WINDUP, false, true, false, true)

func _deck() -> Array[String]:
	match phase:
		1: return ["thrust", "combo", "combo", "dash"]
		2: return ["thrust", "combo", "blink", "clones", "dash"]
	return ["thrust", "combo", "combo", "blink", "clones", "dash"]

## Combo = rangkaian blok sempurna untuk memecah guard.
func _opener() -> String:
	return "combo"

func _intro_move(n: int) -> String:
	match n:
		2: return "blink"
		3: return "combo"
	return ""

func _card_ok(card: String, _d: float) -> bool:
	return _decoys() < 2 if card == "clones" else true

func _card_patience(_card_name: String) -> float:
	return 0.0

func _execute(kind: String) -> float:
	var dmg: float = float(cfg.damage)
	match kind:
		"thrust":
			_step_left = 0.0
			_lunge(70.0, LUNGE_MAX.thrust)
			_melee_hit(70.0, dmg * 1.4, true)
			cd = _cool()
			return 0.5
		"c1", "c2", "c3", "c4", "c5":
			var n := int(kind.substr(1))
			var final := n >= _combo_total()
			if n == 1:
				_lunge(56.0, LUNGE_MAX.combo)
			else:
				_lunge(56.0, float(cfg.combo_step), false)   # langkah kecil, tanpa efek
			_melee_hit(56.0, dmg * (float(cfg.combo_final_dmg) if final else 1.0), true)
			if final:
				Sfx.play("fury_heavy", -6.0, 0.85)
			else:
				Sfx.play("fury_slash", -10.0, 1.0 + 0.15 * (n - 1))
			if not final:
				# tempo tetap: jeda kembali kuda-kuda, lalu tebasan berikutnya (lihat _ai "cgap")
				_combo_next = n + 1
				state = "cgap"
				state_t = float(cfg.combo_gap)
				return 0.0
			cd = _cool()
			return 0.6
		"blink":
			Fx.ring(global_position + Vector2(0.0, -height * 0.5), Color("7fdcff"))
			global_position.x = clampf(player.global_position.x - player.facing * 50.0, 40.0, GameConfig.ARENA_W - 40.0)
			Fx.ring(global_position + Vector2(0.0, -height * 0.5), Color("7fdcff"))
			_face_player()
			Sfx.play("dash", -4.0, 0.7)   # bunyi "wus" saat muncul di belakangmu
			_start_thrust(BLINK_THRUST_WINDUP)
			return 0.0
		"dashthrust":
			_start_dash()
			return 0.0
		"clones":
			for off in [-130.0, 130.0]:
				var c: Node2D = DECOY.new()
				get_parent().add_child(c)
				c.global_position = Vector2(clampf(global_position.x + off, 40.0, GameConfig.ARENA_W - 40.0), global_position.y)
			Sfx.play("roar", -8.0, 1.5)
			cd = _cool() + 1.0
			return 0.6
	return 0.4

func _draw_sprite() -> void:
	var step := int(_anim * 9.0) % 2 if absf(velocity.x) > 5.0 else 0
	var back := 0.0
	if state == "windup":
		back = -8.0 * clampf(1.0 - state_t / 0.45, 0.0, 1.0)
	draw_polygon_safe()
	draw_rect(Rect2(-7, -18, 6, 18 - step * 2), _col(Color("1d2030")))
	draw_rect(Rect2(1, -18, 6, 16 + step * 2), _col(Color("1d2030")))
	draw_rect(Rect2(-9, -36, 18, 20), _col(Color("e8e6f0")))
	draw_rect(Rect2(-9, -36, 18, 3), _col(Color("d4af37")))
	draw_rect(Rect2(-6, -48, 12, 12), _col(Color("d9b8a0")))
	draw_rect(Rect2(-7, -50, 14, 5), _col(Color("2a1a40")))
	draw_rect(Rect2(2, -44, 3, 2), _col(Color("ff3a5a")))
	draw_rect(Rect2(8 + back, -30, 38, 2), _col(Color("c8d0ff")))
	draw_rect(Rect2(6 + back, -32, 4, 6), _col(Color("d4af37")))
	if not _outline:
		for i in 3:
			var c := Color("7fdcff") if i < guard else Color("2a3040")
			draw_rect(Rect2(-14 + i * 10, -height - 24, 7, 7), c)

func draw_polygon_safe() -> void:
	# jubah merah di belakang
	draw_colored_polygon(PackedVector2Array([Vector2(-9, -34), Vector2(-26, -8), Vector2(-20, 0), Vector2(-9, -8)]),
		_col(Color("7a1f3a")))
