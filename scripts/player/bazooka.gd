extends Node
## Bazoka (F5): tombol "bazooka" (G) = angkat & simpan, klik kiri = tembak,
## ganti senjata (1-4 / roda) atau klik kanan (perisai) = simpan lagi.
## Setelah menembak, bazoka TIDAK langsung terlepas:
## - Mode biasa (peluru habis): tabung tetap terpegang dalam kondisi KOSONG sampai pemain menekan G / ganti senjata.
## - Mode mutator tak terbatas (atau masih punya stok): tabung kosong selama cooldown lalu terisi otomatis & langsung siap tembak lagi!

signal fired(muzzle_pos: Vector2, angle: float)
signal reloaded

const ROCKET := preload("res://scripts/projectiles/rocket.gd")

var player
var aiming := false
var aim_t := 0.0          # detik sejak bazoka diangkat
var cooldown := 0.0       # jeda antar-tembakan (mutator / isi ulang)
var cooldown_total := 0.0 # durasi total cooldown terakhir (untuk bar isi ulang)
var _was_cooling := false

func setup(p) -> void:
	player = p

## True bila ada roket terpasang di ujung laras & siap diisi/ditembakkan.
func is_loaded() -> bool:
	return Progress.has_bazooka() and cooldown <= 0.0

func ready_to_fire() -> bool:
	return aiming and is_loaded() and aim_t >= float(GameConfig.BAZOOKA.aim_time)

func aim_ratio() -> float:
	return clampf(aim_t / float(GameConfig.BAZOOKA.aim_time), 0.0, 1.0) if aiming else 0.0

func cooldown_ratio() -> float:
	if cooldown <= 0.0 or cooldown_total <= 0.01:
		return 0.0
	return clampf(cooldown / cooldown_total, 0.0, 1.0)

func move_mult() -> float:
	return float(GameConfig.BAZOOKA.aim_move_mult) if (aiming and is_loaded()) else 1.0

func cancel() -> void:
	aiming = false
	aim_t = 0.0

## Posisi dunia tepat di mulut laras bazoka di bahu (agar roket meluncur pas dari ujung tabung!).
func muzzle_world_pos() -> Vector2:
	if player == null:
		return Vector2.ZERO
	var is_pitik := Progress.has_mutator("baby_chick")
	var crouching := bool(player.crouching)
	var aim := float(player.aim_angle)
	var dir_sign := -1.0 if cos(aim) < 0.0 else 1.0
	var rest_y := (-11.5 if crouching else -16.5) if is_pitik else (-13.5 if crouching else -21.8)
	var rest_x := dir_sign * (2.5 if is_pitik else 4.0)
	var dir := Vector2.from_angle(aim)
	var tip_dist := 19.0 if is_pitik else 22.0
	return player.global_position + Vector2(rest_x, rest_y) + dir * tip_dist

## Dipanggil Player tiap frame fisika (selain saat Murka/terhuyung).
func tick(delta: float) -> void:
	var prev_cd := cooldown
	cooldown = maxf(cooldown - delta, 0.0)
	if aiming:
		aim_t += delta
		# Mutator / stok tersisa selesai cooldown -> roket baru otomatis masuk ke tabung!
		if prev_cd > 0.0 and cooldown <= 0.0 and Progress.has_bazooka():
			Sfx.play("reload", -5.0, 0.72)
			reloaded.emit()
	_was_cooling = cooldown > 0.0
	if Input.is_action_just_pressed("bazooka"):
		if aiming:
			cancel()
		elif Progress.has_bazooka() and not player.shield_up:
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
	if Input.is_action_just_pressed("shoot") and not player.weapon_wheel_open:
		if ready_to_fire():
			fire()
		elif not Progress.has_bazooka() and aim_t >= 0.15:
			# Tabung sudah kosong di mode biasa: bunyi klik kosong, tetap dipegang sampai ganti senjata / tekan G
			Sfx.play("empty", -4.0, 0.8)

func fire() -> void:
	if not is_loaded():
		return
	var muzzle := muzzle_world_pos()
	var ang := float(player.aim_angle)
	var r: Node2D = ROCKET.new()
	player.get_parent().add_child(r)
	r.global_position = muzzle
	r.setup(Vector2.from_angle(ang))
	Progress.consume_bazooka()
	Stats.on_bazooka_fired()
	if Progress.bazooka_unlimited():
		cooldown_total = float(Progress.mutator_cfg().bazooka_cooldown)
		cooldown = cooldown_total
	elif Progress.has_bazooka():
		cooldown_total = 0.45
		cooldown = cooldown_total
	else:
		cooldown_total = 0.0
		cooldown = 0.0
	player.velocity.x -= cos(ang) * 120.0   # hentakan mundur
	Sfx.play("bazooka_launch", -8.0, 1.6)
	Fx.shake(4.5)
	fired.emit(muzzle, ang)
	# Bazoka TIDAK otomatis terlepas: tetap dipegang (kosong di mode biasa, atau isi ulang otomatis di mutator)
