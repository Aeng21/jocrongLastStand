extends Node
## Bazoka (F5): barang sekali pakai. Tombol "bazooka" (G) = angkat & bidik, klik kiri = tembak,
## G / tombol perisai (klik kanan) = simpan lagi. Kena serangan saat membidik = bidikan batal (roket tidak hilang).
## Logika saja; tampilan dasar di bazooka_visual.gd (final: Antigravity V5).

const ROCKET := preload("res://scripts/projectiles/rocket.gd")

var player
var aiming := false
var aim_t := 0.0          # detik sejak bazoka diangkat
var cooldown := 0.0       # mutator Bazoka Tak Terbatas: jeda antar-tembakan

func setup(p) -> void:
	player = p

func ready_to_fire() -> bool:
	return aiming and aim_t >= float(GameConfig.BAZOOKA.aim_time)

func aim_ratio() -> float:
	return clampf(aim_t / float(GameConfig.BAZOOKA.aim_time), 0.0, 1.0) if aiming else 0.0

func move_mult() -> float:
	return float(GameConfig.BAZOOKA.aim_move_mult) if aiming else 1.0

func cancel() -> void:
	aiming = false
	aim_t = 0.0

## Dipanggil Player tiap frame fisika (selain saat Murka/terhuyung).
func tick(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)
	if aiming:
		aim_t += delta
	if Input.is_action_just_pressed("bazooka"):
		if aiming:
			cancel()
		elif Progress.has_bazooka() and cooldown <= 0.0 and not player.shield_up:
			aiming = true
			aim_t = 0.0
			player.weapons.cancel_reload()
			Sfx.play("switch", -2.0, 0.55)
		elif not Progress.has_bazooka():
			Fx.popup(player.global_position + Vector2(0.0, -58.0), "Tidak punya bazoka", Color("ff8a5a"))
	if not aiming:
		return
	if Input.is_action_just_pressed("block") and not Input.is_action_pressed("shoot"):
		cancel()
		return
	if ready_to_fire() and Input.is_action_just_pressed("shoot") and not player.weapon_wheel_open:
		fire()

func fire() -> void:
	if not Progress.has_bazooka():
		cancel()
		return
	var r: Node2D = ROCKET.new()
	player.get_parent().add_child(r)
	r.global_position = player.get_muzzle_position()
	r.setup(Vector2.from_angle(player.aim_angle))
	Progress.consume_bazooka()
	Stats.on_bazooka_fired()
	if Progress.bazooka_unlimited():
		cooldown = float(Progress.mutator_cfg().bazooka_cooldown)
	player.velocity.x -= cos(player.aim_angle) * 120.0   # hentakan mundur
	Sfx.play("bazooka_launch", -8.0, 1.6)
	Fx.shake(4.0)
	cancel()
