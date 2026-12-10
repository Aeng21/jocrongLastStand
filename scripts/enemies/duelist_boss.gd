extends "res://scripts/enemies/boss.gd"
## Boss wave 15 "Duelist": duel anggar.
## - GUARD 3 pip: selama guard aktif damage hanya 10%. Tiap BLOK SEMPURNA pemain memecah 1 pip.
##   Guard pecah = terhuyung 4 detik dan damage x1.5.
## - Serangan: thrust (blok), combo 3 tebasan (blok beruntun!), blink ke belakang pemain.
## - Fase 2: klon palsu (HP 1). Fase 3: combo 5 tebasan, lebih cepat.

const DECOY := preload("res://scripts/enemies/decoy_enemy.gd")

var guard := 3
var _guard_broken := false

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
		"thrust": _begin_windup("thrust", 0.5, true)
		"combo": _begin_windup("c1", 0.5, true)
		"blink": _begin_windup("blink", 0.5, false, false)
		"clones": _begin_windup("clones", 0.8, false, false)

func _deck() -> Array[String]:
	match phase:
		1: return ["thrust", "combo", "combo"]
		2: return ["thrust", "combo", "blink", "clones"]
	return ["thrust", "combo", "combo", "blink", "clones"]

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
			var gap: float = absf(_dx()) - 36.0
			global_position.x += facing * clampf(gap, 0.0, 90.0)
			_melee_hit(70.0, dmg * 1.4, true)
			cd = _cool()
			return 0.5
		"c1", "c2", "c3", "c4", "c5":
			_melee_hit(56.0, dmg, true)
			var n := int(kind.substr(1))
			var total := 3 if phase < 3 else 5
			if n < total:
				_face_player()
				_begin_windup("c%d" % (n + 1), 0.42, true)   # jeda antar-tebasan cukup untuk blok sempurna lagi
				return 0.0
			cd = _cool()
			return 0.6
		"blink":
			Fx.ring(global_position + Vector2(0.0, -height * 0.5), Color("7fdcff"))
			global_position.x = clampf(player.global_position.x - player.facing * 50.0, 40.0, GameConfig.ARENA_W - 40.0)
			Fx.ring(global_position + Vector2(0.0, -height * 0.5), Color("7fdcff"))
			_face_player()
			_begin_windup("thrust", 0.5, true)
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
