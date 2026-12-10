extends "res://scripts/enemies/enemy_base.gd"
## Berserker (wave 46+): saat HP < 50% ia MENGAMUK: lebih cepat (x1.7), kebal terhuyung/stun,
## dan menebas 2 kali beruntun (blok masing-masing). Habisi cepat sebelum mengamuk atau hindari.

var enraged := false

func _init() -> void:
	type_id = "berserker"

func spd() -> float:
	return super.spd() * (float(cfg.enrage_speed) if enraged else 1.0)

func take_hit(damage: float, dir: Vector2, knockback := 0.0, hit_pos := Vector2.ZERO,
		armor_pierce := 0.0, crit_mult := 1.5, interrupt_t := 0.0) -> void:
	super.take_hit(damage, dir, knockback, hit_pos, armor_pierce, crit_mult, interrupt_t)
	if not dead and not enraged and health.current < health.max_health * 0.5:
		enraged = true
		poise = 1.0
		aggression *= 0.6
		Fx.popup(global_position + Vector2(0.0, -height - 18.0), "MENGAMUK!", Color("ff4a4a"))
		Sfx.play("roar", -2.0, 1.3)
		Fx.ring(global_position + Vector2(0.0, -height * 0.5), Color("ff4a4a"))

func stagger(t: float) -> void:
	if enraged:
		return
	super.stagger(t)

func stun(t: float) -> void:
	if enraged:
		return
	super.stun(t)

func _ai(_delta: float) -> void:
	_face_player()
	if absf(_dx()) > float(cfg.attack_range):
		state = "chase"
		velocity.x = facing * spd()
	else:
		state = "idle"
		velocity.x = 0.0
		if cd <= 0.0:
			_begin_windup("swing", float(cfg.windup), true)

func _execute(kind: String) -> float:
	_melee_hit(float(cfg.attack_range) + 12.0, float(cfg.damage), true)
	if enraged and kind == "swing":
		_face_player()
		_begin_windup("swing2", 0.25, true)
		return 0.0
	cd = float(cfg.cooldown) * aggression
	return float(cfg.recover)

func _draw_sprite() -> void:
	var step := int(_anim * (12.0 if enraged else 7.0)) % 2 if absf(velocity.x) > 5.0 else 0
	var raise := 0.0
	if state == "windup":
		raise = -14.0 * clampf(1.0 - state_t / (float(cfg.windup) * aggression), 0.0, 1.0)
	var skin := Color("c0503a") if enraged else Color("b08a6a")
	draw_rect(Rect2(-8, -14, 7, 14 - step * 2), _col(Color("2a2030")))
	draw_rect(Rect2(1, -14, 7, 12 + step * 2), _col(Color("2a2030")))
	draw_rect(Rect2(-12, -36, 24, 24), _col(skin))
	draw_rect(Rect2(-12, -36, 24, 4), _col(skin.lightened(0.15)))
	draw_rect(Rect2(-7, -48, 14, 13), _col(skin.darkened(0.1)))
	draw_rect(Rect2(1, -43, 4, 3), _col(Color("ffe03a") if enraged else Color("2a2a2a")))
	draw_rect(Rect2(8, -32 + raise, 18, 7), _col(skin))
	draw_rect(Rect2(22, -38 + raise, 6, 18), _col(Color("5a5a64")))
	if enraged and not _outline:
		draw_rect(Rect2(-14, -50, 28, 52), Color(1, 0.15, 0.1, 0.18))
