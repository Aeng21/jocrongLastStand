extends "res://scripts/enemies/boss.gd"
## Boss wave 45 "Mirror": MENIRU SENJATA yang sedang kamu pegang.
## handgun = tembakan terarah | tmp = rentetan 6 | shotgun = kipas 7 peluru (mendekat) |
## sniper = peluru super cepat (menjauh). Semua peluru PINK = bisa diblok perisai;
## 3x BLOK SEMPURNA membuatnya terbuka 3 detik. Saat kamu mengganti senjata ia butuh ~1 detik menyesuaikan.
## Fase 2: melempar granat. Fase 3: tembak 1.5x lebih cepat.

const GRENADE := preload("res://scripts/projectiles/grenade.gd")
const WINDUP := {"handgun": 0.35, "tmp": 0.4, "shotgun": 0.5, "sniper": 0.9}
const IDEAL := {"handgun": 220.0, "tmp": 200.0, "shotgun": 120.0, "sniper": 380.0}

var mirrored := ""
var _shots := 0      # tembakan sejak granat terakhir (granat tiap serangan ke-4 di fase 2+)
var _burst := 0
var _burst_t := 0.0

func _init() -> void:
	type_id = "mirror"
	boss_name = "MIRROR"
	is_boss = true

var _perfects := 0

func on_perfect_block() -> void:
	_perfects += 1
	if _perfects >= 3:
		_perfects = 0
		Fx.popup(global_position + Vector2(0.0, -height - 22.0), "TERBUKA!", Color("7fdcff"))
		stagger(float(cfg.parry_stagger))

func _rate() -> float:
	return (1.0 if phase < 3 else 0.65) * aggression

## Boss ini membalas ke atas dengan peluru/area, jadi tidak ada hukuman bertengger.
func _perch_limit() -> float:
	return 0.0

func _choose(delta: float) -> void:
	var wid: String = player.weapons.current_id()
	if wid != mirrored:
		mirrored = wid
		cd = maxf(cd, 0.9)   # butuh waktu menyesuaikan
		Fx.ring(global_position + Vector2(0.0, -height * 0.5), Color("c9a8ff"))
		Fx.popup(global_position + Vector2(0.0, -height - 14.0), wid.to_upper(), Color("c9a8ff"))
	_face_player()
	var ideal: float = float(IDEAL.get(wid, 220.0))
	var d := absf(_dx())
	if d > ideal + 30.0:
		velocity.x = facing * spd()
	elif d < ideal - 30.0:
		velocity.x = -facing * spd()
	else:
		velocity.x = 0.0
	if _burst > 0:
		_burst_t -= delta
		if _burst_t <= 0.0:
			_orb(_aim() + randf_range(-0.12, 0.12), 380.0, 5.0)
			_burst -= 1
			_burst_t = 0.07
		return
	if cd > 0.0:
		return
	if phase >= 2 and _shots >= 3:
		_shots = 0
		_begin_windup("grenade", 0.6, false)          # merah: menjauh
		return
	_shots += 1
	# semua pelurunya bisa diblok; tempo bidik TETAP (tidak dipercepat agresi wave) supaya ritme
	# blok sempurna bisa dipelajari (boss ini terbuka setelah 3 blok sempurna)
	_begin_windup(wid, float(WINDUP.get(wid, 0.4)), true, true, false, true)

func _aim() -> float:
	return (player.global_position + Vector2(0.0, -22.0) - (global_position + Vector2(facing * 11.0, -26.0))).angle()

func _orb(angle: float, speed: float, dmg: float) -> void:
	shoot(-26.0, Vector2.from_angle(angle), speed, dmg, true)

func _execute(kind: String) -> float:
	var dmg: float = float(cfg.damage)
	match kind:
		"handgun":
			_orb(_aim(), 380.0, dmg)
			cd = 0.55 * _rate()
		"tmp":
			_burst = 6
			_burst_t = 0.0
			cd = 1.3 * _rate()
		"shotgun":
			var base := _aim()
			for i in 7:
				_orb(base + lerpf(-0.4, 0.4, i / 6.0), 270.0, dmg * 0.8)
			cd = 1.2 * _rate()
		"sniper":
			_orb(_aim(), 850.0, dmg * 2.5)
			cd = 1.8 * _rate()
		"grenade":
			var g: Node2D = GRENADE.new()
			get_parent().add_child(g)
			g.global_position = global_position + Vector2(0.0, -30.0)
			g.hostile = true
			g.setup("frag", Vector2(clampf(_dx() * 1.1, -320.0, 320.0), -200.0))
			cd = 1.5 * _rate()
	return 0.25

func _draw_sprite() -> void:
	var step := int(_anim * 9.0) % 2 if absf(velocity.x) > 5.0 else 0
	var gc: Color = GameConfig.WEAPONS.get(mirrored, GameConfig.WEAPONS["handgun"]).get("gun_color", Color("8a8f98"))
	var gl: float = float(GameConfig.WEAPONS.get(mirrored, GameConfig.WEAPONS["handgun"]).get("gun_len", 14.0))
	draw_rect(Rect2(-8, -16, 7, 16 - step * 3), _col(Color("2a1f3a")))
	draw_rect(Rect2(1, -16, 7, 14 + step * 3), _col(Color("2a1f3a")))
	draw_rect(Rect2(-10, -36, 20, 22), _col(Color("5a3f7a")))
	draw_rect(Rect2(-10, -36, 20, 3), _col(Color("7a5fa0")))
	draw_rect(Rect2(-6, -48, 12, 12), _col(Color("c9b8e0")))
	draw_rect(Rect2(-6, -49, 12, 4), _col(Color("2a1a40")))
	draw_rect(Rect2(2, -44, 3, 3), _col(Color("ff5aff")))
	draw_rect(Rect2(2, -28, gl, 4), _col(gc))
