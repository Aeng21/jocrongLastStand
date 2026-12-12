extends Node
## Mode Murka (ulti). Bar diisi dari damage ke musuh, kill, blok sempurna, dan terluka,
## tetapi MAKSIMAL GameConfig.FURY.wave_cap per wave, jadi bar penuh paling cepat ~3,3 wave.
## Tombol "ulti" = nyala/mati (minimal FURY.min_activate, tiap menyala terpotong toggle_cost).
## Selama aktif bar terkuras (penuh = FURY.duration detik); dimatikan sendiri = sisa bar disimpan,
## kelelahan pendek + jeda reactivate_cd. Bar habis = kelelahan penuh.
## Aktif: ayam berkostum prajurit, dua pedang berantai, damage masuk berkurang.
## Senjata api, perisai, dan granat mati.
## Damage ke boss dihitung boss_factor(): selalu di atas burst senjata api terkuat.
##
## Kontrol saat aktif (semua ikut mouse):
##   klik kiri        = tebas kipas tepat ke arah kursor (sudut bebas); 3x beruntun = combo berat;
##                      di udara + tahan S = hantam tanah
##   klik kanan (aksi "block", tombol perisai) = rantai ke arah kursor: musuh kecil ditarik ke depan,
##                      boss/elite = ayam melesat ke mereka
##   kiri + kanan     = putaran 360
##   dash             = dash tebas

signal activated
signal ended

var player
var cfg: Dictionary
var meter := 0.0
var state := "idle"        # idle | activating | active | exhausted
var state_t := 0.0         # waktu berjalan pada state sekarang
var time_left := 0.0       # sisa durasi saat aktif (= meter / laju kuras)
var extend_used := 0.0     # tambahan dari kill (detik) pada nyala sekarang
var rearm := 0.0           # sisa jeda sebelum boleh menyala lagi (setelah dimatikan sendiri)
var exhaust_len := 0.0     # lama kelelahan yang sedang berjalan
var shout_t := -1.0        # >= 0: teriakan aktivasi sedang tampil (dipakai visual)

# animasi serangan (dipakai visual): -1 = tidak berjalan, selain itu waktu berjalan
var slash_t := -1.0
var slash_side := 1        # 1 = pedang depan, -1 = pedang belakang (bergantian)
var spin_t := -1.0
var chain_t := -1.0
var chain_point := Vector2.ZERO   # ujung rantai (posisi dunia)
var slash_angle := 0.0     # arah tebasan (radian): 0 kanan, PI/2 bawah, PI kiri, -PI/2 atas
var slash_zone := "right"  # arah kasar tebasan (4 arah): right / left / up / down
var slash_pose := "right"  # arah pose tubuh (8 arah terdekat), untuk animasi final
var slash_heavy := false   # tebasan sekarang = combo ke-3
var combo_step := 0        # 0..2: tebasan ke berapa dalam combo
var slamming := false      # sedang meluncur turun (hantam tanah)
var slam_t := -1.0         # animasi dampak hantam tanah
var slam_point := Vector2.ZERO
var dash_slash_t := -1.0   # animasi dash tebas
var leaping := false       # rantai ke boss/elite: ayam sedang melesat ke target
var _leap_dest := Vector2.ZERO
var _leap_left := 0.0

var _wave := -1
var _wave_gain := 0.0
var _dmg_budget := 0.0
var _slash_cd := 0.0
var _spin_cd := 0.0
var _chain_cd := 0.0
var _full_announced := false
var _since_slash := 99.0
var _slam_cd := 0.0
var _dash_hit := {}
var _chain_pending := -1.0   # >= 0: klik kanan baru ditekan, menunggu kemungkinan klik kiri (putaran)

func setup(p) -> void:
	player = p
	cfg = GameConfig.FURY
	_dmg_budget = float(cfg.damage_rate_cap)

# ---------- status ----------
func is_on() -> bool:
	return state == "activating" or state == "active"

func is_active() -> bool:
	return state == "active"

func is_activating() -> bool:
	return state == "activating"

func is_exhausted() -> bool:
	return state == "exhausted"

func is_full() -> bool:
	return meter >= float(cfg.max) - 0.001

## Bisa dinyalakan sekarang: diam, jeda nyala ulang habis, bar >= min_activate.
func can_activate() -> bool:
	if state != "idle" or rearm > 0.0:
		return false
	return _dev_unlimited() or meter >= float(cfg.min_activate) - 0.001

## Isi bar 0..1 (saat aktif bar ini yang terkuras).
func ratio() -> float:
	return clampf(meter / float(cfg.max), 0.0, 1.0)

## Lama Murka bila bar penuh (detik), termasuk perk Murka Panjang & mutator Amarah Pendekar.
func full_duration() -> float:
	var d := float(cfg.duration) * (float(Progress.mutator_cfg().fury_dur_mult) if Progress.has_mutator("blade_fury") else 1.0)
	if Progress.has_perk("fury_long"):
		d += float(GameConfig.PERKS.fury_long.value)
	return maxf(d, 0.1)

## Isi bar yang terkuras per detik selama aktif.
func drain_rate() -> float:
	return float(cfg.max) / full_duration()

## Sisa isi yang masih boleh didapat di wave ini (0..cap).
func wave_room() -> float:
	_sync_wave()
	return maxf(_cap() - _wave_gain, 0.0)

## Getter read-only sisa cooldown Tarik Rantai & Putaran 360° (untuk indikator HUD & animasi).
func chain_cd_left() -> float:
	return _chain_cd

func chain_cd_ratio() -> float:
	return clampf(_chain_cd / maxf(float(cfg.chain_cooldown), 0.01), 0.0, 1.0)

func spin_cd_left() -> float:
	return _spin_cd

func spin_cd_ratio() -> float:
	return clampf(_spin_cd / maxf(float(cfg.spin_cooldown), 0.01), 0.0, 1.0)

func move_mult() -> float:
	if is_active():
		return float(cfg.move_mult)
	if is_exhausted():
		return float(cfg.exhaust_move_mult)
	return 1.0

func reset() -> void:
	state = "idle"
	time_left = 0.0
	rearm = 0.0
	shout_t = -1.0
	_clear_anims()

func _clear_anims() -> void:
	slash_t = -1.0
	spin_t = -1.0
	chain_t = -1.0
	slam_t = -1.0
	dash_slash_t = -1.0
	slamming = false
	leaping = false
	combo_step = 0
	_chain_pending = -1.0

func _dev_unlimited() -> bool:
	return Progress.is_fury_unlimited()

# ---------- pengisian ----------
func _waves():
	var a := get_tree().get_first_node_in_group("arena") if is_inside_tree() else null
	return a.waves if a and a.get("waves") else null

func _sync_wave() -> void:
	var w := Balance.current_wave()
	if w != _wave:
		_wave = w
		_wave_gain = 0.0

func _cap() -> float:
	var bonus := float(GameConfig.PERKS.fury_stack.value) if Progress.has_perk("fury_stack") else 0.0
	var wm = _waves()
	var is_boss_w: bool = wm != null and wm.has_method("is_boss_wave") and wm.is_boss_wave(_wave)
	if Progress.has_mutator("blade_fury"):
		var mc := Progress.mutator_cfg()
		return float(mc.fury_boss_cap if is_boss_w else mc.fury_wave_cap) + bonus
	if is_boss_w:
		return float(cfg.boss_wave_cap) + bonus
	return float(cfg.wave_cap) + bonus

## Lama kelelahan setelah Murka habis (perk Murka Panjang / mutator Amarah Pendekar memperpendek).
func exhaust_time() -> float:
	var t := float(GameConfig.PERKS.fury_long.exhaust) if Progress.has_perk("fury_long") else float(cfg.exhaust_time)
	if Progress.has_mutator("blade_fury"):
		t = minf(t, float(Progress.mutator_cfg().fury_exhaust_time))
	return t

func add(amount: float) -> void:
	if amount <= 0.0 or is_on():
		return
	if Progress.has_mutator("blade_fury"):
		amount *= float(Progress.mutator_cfg().fury_charge_mult)
	_sync_wave()
	var g := minf(amount, minf(_cap() - _wave_gain, float(cfg.max) - meter))
	if g <= 0.0:
		return
	meter += g
	_wave_gain += g
	if is_full() and not _full_announced:
		_full_announced = true
		if player:
			Fx.popup(player.global_position + Vector2(-20.0, -64.0), "MURKA SIAP! [%s]" % _key_name(), Color("ff4a3a"))
		Sfx.play("parry", -4.0, 0.6)

func _key_name() -> String:
	var ev := Settings.primary_event("ulti") if Settings.has_method("primary_event") else null
	return Settings.event_text(ev) if ev else "V"

## Dipanggil musuh setiap terkena damage (enemy_base.take_hit).
func on_damage_dealt(dmg: float) -> void:
	if is_on():
		return
	var pts := dmg / (float(cfg.damage_unit) * maxf(Balance.hp_mult(maxi(_wave, 1)), 0.01))
	pts = minf(pts, _dmg_budget)
	_dmg_budget -= pts
	add(pts)

## Dipanggil musuh saat mati (enemy_base._die).
func on_kill(e) -> void:
	if e == null or bool(e.get("is_boss")):
		return
	if is_active():
		var max_ext := float(cfg.extend_max) * (float(Progress.mutator_cfg().fury_dur_mult) if Progress.has_mutator("blade_fury") else 1.0)
		var ext := minf(float(cfg.kill_extend), max_ext - extend_used)
		if ext > 0.0:
			extend_used += ext
			meter = minf(meter + ext * drain_rate(), float(cfg.max))
			time_left = meter / drain_rate()
			if extend_used >= max_ext - 0.001:
				Stats.on_fury_extend_max()
		return
	var base_hp := float(GameConfig.ENEMIES.get(String(e.get("type_id")), {}).get("hp", 0.0))
	add(float(cfg.kill_elite) if base_hp >= float(cfg.elite_hp) else float(cfg.kill))

func on_parry() -> void:
	add(float(cfg.parry))

func on_hurt(dmg: float) -> void:
	add(dmg * float(cfg.hurt_per_hp))

# ---------- aktivasi ----------
## Tombol ulti: menyalakan (true) atau, bila sedang aktif, mematikan (false).
func try_activate() -> bool:
	if is_active():
		turn_off()
		return false
	if not can_activate():
		return false
	state = "activating"
	state_t = 0.0
	Stats.on_fury_activate()
	extend_used = 0.0
	if not _dev_unlimited():
		meter = maxf(meter - float(cfg.toggle_cost), 0.0)
	time_left = meter / drain_rate()
	_full_announced = false
	shout_t = 0.0
	_clear_anims()
	Sfx.play("explosion", -6.0, 0.55)
	Fx.shake(5.0)
	activated.emit()
	return true

func _finish_activation() -> void:
	state = "active"
	state_t = 0.0
	var p: Vector2 = player.global_position + Vector2(0.0, -22.0)
	Fx.explosion(p, 70.0, Color("ff3a2a"))
	Fx.ring(p, Color("ffb24a"))
	Fx.screen_flash(0.12)
	Fx.shake(6.0)

## Dimatikan sendiri: sisa bar disimpan, kelelahan pendek, lalu jeda sebelum bisa menyala lagi.
## Mode develop / mutator tak terbatas: langsung normal tanpa kelelahan.
func turn_off() -> void:
	if not is_active():
		return
	_clear_anims()
	time_left = 0.0
	state_t = 0.0
	if _dev_unlimited():
		state = "idle"
	else:
		state = "exhausted"
		exhaust_len = minf(float(cfg.exhaust_manual), exhaust_time())
		rearm = float(cfg.reactivate_cd)
	ended.emit()

## Bar habis: kelelahan penuh.
func _end() -> void:
	state = "exhausted"
	state_t = 0.0
	time_left = 0.0
	meter = 0.0
	exhaust_len = exhaust_time()
	_clear_anims()
	Fx.popup(player.global_position + Vector2(-14.0, -60.0), "kelelahan...", Color("c9b8a6"))
	ended.emit()

# ---------- update (dipanggil Player._physics_process) ----------
func tick(delta: float) -> void:
	_dmg_budget = minf(_dmg_budget + float(cfg.damage_rate_cap) * delta, float(cfg.damage_rate_cap))
	_slash_cd = maxf(_slash_cd - delta, 0.0)
	_spin_cd = maxf(_spin_cd - delta, 0.0)
	_chain_cd = maxf(_chain_cd - delta, 0.0)
	_slam_cd = maxf(_slam_cd - delta, 0.0)
	_since_slash += delta
	rearm = maxf(rearm - delta, 0.0)
	if _chain_pending >= 0.0:
		_chain_pending += delta
	if _dev_unlimited() and state != "exhausted":
		meter = float(cfg.max)
	if shout_t >= 0.0:
		shout_t += delta
		if shout_t > 2.2:
			shout_t = -1.0
	slash_t = _advance(slash_t, delta, float(cfg.combo_time if slash_heavy else cfg.slash_time))
	slam_t = _advance(slam_t, delta, float(cfg.slam_time))
	dash_slash_t = _advance(dash_slash_t, delta, float(cfg.dash_slash_duration))
	spin_t = _advance(spin_t, delta, float(cfg.spin_time))
	chain_t = _advance(chain_t, delta, float(cfg.chain_time))
	state_t += delta
	match state:
		"activating":
			if state_t >= float(cfg.activate_time):
				_finish_activation()
		"active":
			if not _dev_unlimited():
				meter = maxf(meter - drain_rate() * delta, 0.0)
			time_left = meter / drain_rate()
			if meter <= 0.0:
				_end()
		"exhausted":
			if state_t >= exhaust_len:
				state = "idle"
				state_t = 0.0

func _advance(t: float, delta: float, life: float) -> float:
	if t < 0.0:
		return t
	t += delta
	return -1.0 if t > life else t

## Input serangan saat aktif. Dipanggil Player sebagai pengganti tembak/perisai/pisau/granat.
## (Dash tebas ditangani Player lewat start_dash_slash/dash_slash_step.)
func handle_attacks() -> void:
	if not is_active() or slamming:
		return
	var left := Input.is_action_pressed("shoot")
	var right := Input.is_action_pressed("block")   # tombol perisai (bawaan klik kanan)
	# klik kiri + kanan bersamaan = putaran
	var both_now := left and right and (Input.is_action_just_pressed("shoot") or Input.is_action_just_pressed("block"))
	if both_now or (_chain_pending >= 0.0 and left):
		_chain_pending = -1.0
		if _spin_cd <= 0.0:
			_spin()
		return
	# klik kanan saja = tarik rantai (ditunda sebentar menunggu kemungkinan klik kiri)
	if Input.is_action_just_pressed("block") and not left:
		_chain_pending = 0.0
	if _chain_pending >= 0.0 and (_chain_pending >= float(cfg.both_grace) or not right):
		_chain_pending = -1.0
		if _chain_cd <= 0.0:
			_chain_pull()
	# klik kiri (boleh ditahan) = serangan dasar ke zona kursor; tidak saat dua tombol ditahan
	if left and not right and _slash_cd <= 0.0 and spin_t < 0.0:
		basic_attack(aim_from_chest())

## Sudut dari dada ayam (pangkal kipas) ke kursor: kursor selalu tepat di garis tengah kipas.
func aim_from_chest() -> float:
	return (player.get_global_mouse_position() - _chest()).angle()

const POSES := ["right", "down_right", "down", "down_left", "left", "up_left", "up", "up_right"]

## Arah pose tubuh terdekat dari 8 arah (tiap arah 45°).
static func pose_of(ang: float) -> String:
	var i := int(round(wrapf(ang, 0.0, TAU) / (PI * 0.25))) % 8
	return POSES[i]

## Arah kasar 4 arah (dibagi garis diagonal): "right", "left", "up", "down".
static func zone_of(ang: float) -> String:
	var d := Vector2.RIGHT.rotated(ang)
	if absf(d.x) >= absf(d.y):
		return "right" if d.x >= 0.0 else "left"
	return "down" if d.y > 0.0 else "up"


## True bila kotak musuh r menyentuh kipas: pusat c, arah ang (radian), jari-jari radius,
## setengah sudut half_deg. Seluruh isi kipas dihitung (bukan cuma garis tengahnya).
static func sector_hits(c: Vector2, ang: float, radius: float, half_deg: float, r: Rect2) -> bool:
	if r.has_point(c):
		return true
	var half := deg_to_rad(half_deg)
	# 1) titik-titik kotak musuh yang berada di dalam kipas
	for ix in 5:
		for iy in 5:
			var p := r.position + r.size * Vector2(ix / 4.0, iy / 4.0)
			var d := p - c
			if d.length() <= radius and absf(angle_difference(ang, d.angle())) <= half:
				return true
	# 2) kotak kecil yang terselip di antara titik sampel: telusuri jari-jari kipas
	var steps := int(ceil(rad_to_deg(half * 2.0) / 6.0))
	for i in steps + 1:
		var a := ang - half + 2.0 * half * float(i) / float(steps)
		var dir := Vector2.RIGHT.rotated(a)
		var dist := 4.0
		while dist <= radius:
			if r.has_point(c + dir * dist):
				return true
			dist += 4.0
	return false

## Serangan dasar (klik kiri): di udara + tahan Menunduk (S) = hantam tanah,
## selain itu tebas kipas berpusat tepat di sudut kursor ang (di tanah maupun di udara).
func basic_attack(ang: float) -> void:
	if not player.is_on_floor() and Input.is_action_pressed("crouch"):
		if _slam_cd <= 0.0:
			_start_slam()
		return
	_slash(ang)

## Pengali damage pedang: ikut wave dan upgrade Damage terbaik pemain.
func damage_scale() -> float:
	var best := 0
	if player and player.weapons:
		for id in player.weapons.ids:
			best = maxi(best, Progress.level(String(id), "damage"))
	var up := 1.0 + float(GameConfig.UPGRADES.damage.per_level) * best
	return Balance.hp_mult(Balance.current_wave()) * up

func _hit(e, base: float, dir: Vector2, knock: float) -> void:
	if bool(e.get("is_boss")):
		# Boss: titik kena = titik badan boss terdekat dari kursor, jadi titik lemah (Architect, kantong Queen)
		# bisa dibidik seperti peluru. crit_mult 1.0: pedang tidak mendapat bonus headshot.
		e.take_hit(base * boss_factor(), dir, knock, _aim_point_on(e), 0.5, 1.0)
		return
	e.take_hit(base * damage_scale(), dir, knock, Vector2.ZERO, 0.5, 1.0)

## Titik di kotak kena musuh yang paling dekat dengan kursor.
func _aim_point_on(e) -> Vector2:
	var r := _enemy_rect(e)
	var m: Vector2 = player.get_global_mouse_position()
	var p := Vector2(clampf(m.x, r.position.x, r.end.x), clampf(m.y, r.position.y, r.end.y))
	return p if p != Vector2.ZERO else Vector2(0.01, 0.0)

# ---------- damage ke boss: selalu di atas burst senjata api ----------
## Detik nyata satu jeda yang dibulatkan ke atas ke frame fisika (jeda habis dicek tiap frame).
static func _frames(t: float) -> float:
	var hz := float(Engine.physics_ticks_per_second)
	return ceilf(t * hz - 0.001) / hz

## Damage dasar (tanpa pengali) dari menahan klik kiri selama t detik: tebas, tebas, combo berat, ulang.
func rotation_burst(t: float) -> float:
	var time := 0.0
	var dmg := 0.0
	var step := 0
	while time <= t + 0.0001:
		step += 1
		var heavy := step % 3 == 0
		dmg += float(cfg.slash_damage) * (float(cfg.combo_mult) if heavy else 1.0)
		time += _frames(float(cfg.combo_cooldown if heavy else cfg.slash_cooldown))
		if heavy and Settings.hit_fx:   # hitstop combo berat ikut memakan waktu nyata
			time += _frames(float(cfg.combo_hitstop))
	return dmg

## Damage satu senjata api selama t detik ke satu target: magasin penuh, semua peluru & pelet kena,
## reload langsung saat kosong; porsi FURY.boss_burst_crit dianggap headshot (0 = semua badan).
## s = statistik efektif (Progress.effective: sudah termasuk upgrade, Arsenal Sultan, Mata Elang).
## (Perk Eksekutor tidak dihitung: tebasan Murka ke boss juga mendapatkannya.)
static func gun_burst(s: Dictionary, t: float) -> float:
	var crit_rate := clampf(float(GameConfig.FURY.boss_burst_crit), 0.0, 1.0)
	var shot := float(s.damage) * int(s.pellets) * (1.0 + crit_rate * (maxf(float(s.crit_mult), 1.0) - 1.0))
	var no_reload := Progress.has_mutator("sultan_arsenal") and bool(Progress.mutator_cfg().sultan_no_reload)
	var iv := maxf(_frames(float(s.fire_interval)), 0.001)
	var rl := 0.0 if no_reload else _frames(float(s.reload_time))
	var mag := maxi(int(s.mag_size) / maxi(int(s.ammo_per_shot), 1), 1)
	var time := 0.0
	var dmg := 0.0
	var left := mag
	while time <= t + 0.0001:
		dmg += shot
		left -= 1
		if left <= 0:
			left = mag
			time += rl
		else:
			time += iv
	return dmg

## Burst t detik senjata api terkuat yang dimiliki pemain.
func best_gun_burst(t: float) -> float:
	var ids: Array = player.weapons.ids if player and player.get("weapons") and player.weapons else GameConfig.WEAPON_ORDER
	var best := 0.0
	for id in ids:
		if GameConfig.WEAPONS.has(String(id)):
			best = maxf(best, gun_burst(Progress.effective(String(id)), t))
	return best

## Pengali damage pedang ke boss: menahan klik kiri boss_burst_time detik = margin x burst senjata terkuat.
## (Putaran, hantam, dash tebas menambah di atasnya.) Tidak ikut skala HP kroco per wave, sama seperti peluru.
func boss_factor() -> float:
	var t := float(cfg.boss_burst_time)
	return float(cfg.boss_burst_margin) * best_gun_burst(t) / maxf(rotation_burst(t), 1.0)

func _enemy_rect(e) -> Rect2:
	return e.get_hit_rect() if e.has_method("get_hit_rect") else e.get_hurtbox()

func _chest() -> Vector2:
	var h: float = GameConfig.PLAYER.crouch_height if player.crouching else GameConfig.PLAYER.stand_height
	return player.global_position + Vector2(0.0, -h * 0.55)

## Tebas rantai: kipas berpusat di sudut ang. Tebasan ke-3 beruntun (dalam combo_window) = combo berat.
func _slash(ang: float) -> void:
	combo_step = combo_step + 1 if _since_slash <= float(cfg.combo_window) else 1
	_since_slash = 0.0
	var heavy := combo_step >= 3
	if heavy:
		combo_step = 0
	slash_heavy = heavy
	Stats.tutorial("fury_combo" if heavy else "fury_slash")
	slash_t = 0.0
	slash_side = -slash_side
	slash_angle = wrapf(ang, -PI, PI)
	slash_zone = zone_of(slash_angle)
	slash_pose = pose_of(slash_angle)
	var reach := float(cfg.combo_reach if heavy else cfg.slash_reach)
	var arc := float(cfg.combo_arc if heavy else cfg.slash_arc)
	var dmg := float(cfg.slash_damage) * (float(cfg.combo_mult) if heavy else 1.0)
	var knock := float(cfg.combo_knock) if heavy else 140.0
	_slash_cd = float(cfg.combo_cooldown if heavy else cfg.slash_cooldown)
	var c := _chest()
	var dir := Vector2.RIGHT.rotated(slash_angle)
	var fx_face: int = (1 if dir.x > 0.0 else -1) if absf(dir.x) > 0.5 else int(player.facing)
	Sfx.play("dash", -2.0 if heavy else -5.0, (0.7 if heavy else 1.1) + randf() * 0.2)
	var any := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if sector_hits(c, slash_angle, reach, arc, _enemy_rect(e)):
			var side := signf(e.global_position.x - c.x)
			_hit(e, dmg, Vector2(side if side != 0.0 else fx_face, 0.0), knock)
			any = true
	if heavy:
		Fx.popup(c + dir * 40.0 + Vector2(-10.0, -16.0), "DUAR!", Color("ffb24a"))
		Fx.shake(5.0 if any else 2.5)
		if any:
			Fx.hitstop(float(cfg.combo_hitstop))
	elif any:
		Fx.shake(2.0)

# ---------- hantam tanah ----------
func _start_slam() -> void:
	slamming = true
	slash_t = -1.0
	Sfx.play("dash", -4.0, 0.6)

## Dipanggil Player setiap frame selama slamming. Mengembalikan kecepatan jatuh.
func slam_speed() -> float:
	return float(cfg.slam_speed)

## Dipanggil Player saat menyentuh lantai ketika slamming.
func slam_land() -> void:
	Stats.tutorial("fury_slam")
	slamming = false
	_slam_cd = float(cfg.slam_cooldown)
	slam_t = 0.0
	slam_point = player.global_position
	var r := float(cfg.slam_radius)
	var hh := float(cfg.slam_height)
	var box := Rect2(slam_point.x - r, slam_point.y - hh, r * 2.0, hh + 4.0)
	Fx.explosion(slam_point + Vector2(0.0, -6.0), r * 0.6, Color("ff7a3a"))
	Fx.shake(6.0)
	Sfx.play("explosion", -6.0, 1.2)
	for e in get_tree().get_nodes_in_group("enemies"):
		if box.intersects(_enemy_rect(e)):
			var side := signf(e.global_position.x - slam_point.x)
			_hit(e, float(cfg.slam_damage), Vector2(side if side != 0.0 else 1.0, 0.0), 200.0)
			if is_instance_valid(e) and not e.dead and not bool(e.get("is_boss")):
				if not bool(e.get("flying")):
					e.velocity.y = -260.0   # terlempar ke atas
				e.stagger(0.5)

# ---------- dash tebas ----------
## Dipanggil Player saat mulai dash. Mengembalikan durasi dash yang dipakai.
func start_dash_slash() -> float:
	_dash_hit.clear()
	dash_slash_t = 0.0
	Sfx.play("dash", -3.0, 0.9)
	return float(cfg.dash_slash_duration)

## Dipanggil Player setiap frame selama dash tebas.
func dash_slash_step() -> void:
	var box: Rect2 = player.get_hurtbox().grow(float(cfg.dash_slash_pad))
	for e in get_tree().get_nodes_in_group("enemies"):
		var id: int = e.get_instance_id()
		if _dash_hit.has(id):
			continue
		if box.intersects(_enemy_rect(e)):
			_dash_hit[id] = true
			_hit(e, float(cfg.dash_slash_damage), Vector2(player.dash_dir, 0.0), 120.0)
			Fx.shake(1.5)

func _spin() -> void:
	Stats.tutorial("fury_spin")
	_spin_cd = float(cfg.spin_cooldown)
	spin_t = 0.0
	var r := float(cfg.spin_radius)
	var c := _chest()
	var box := Rect2(c - Vector2(r, r * 0.6), Vector2(r * 2.0, r * 1.2))
	Fx.ring(c, Color("ff7a3a"))
	Sfx.play("dash", -3.0, 0.75)
	var any := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if box.intersects(_enemy_rect(e)):
			var side := signf(e.global_position.x - c.x)
			_hit(e, float(cfg.spin_damage), Vector2(side if side != 0.0 else 1.0, 0.0), 220.0)
			any = true
	if any:
		Fx.shake(4.0)
		Fx.hitstop(0.04)

## Boss atau elite (HP dasar >= elite_hp): rantai menarik AYAMNYA, bukan musuhnya.
func is_big(e) -> bool:
	if bool(e.get("is_boss")):
		return true
	return float(GameConfig.ENEMIES.get(String(e.get("type_id")), {}).get("hp", 0.0)) >= float(cfg.elite_hp)

## Lempar rantai ke arah kursor, kena musuh terdekat di garis itu:
## - musuh kecil (termasuk terbang): ditarik penuh ke depan dada lalu terhuyung;
## - boss / elite: ayam melesat ke depan mereka (elite non-boss ikut terhuyung, boss tidak).
func _chain_pull(ang := NAN) -> void:
	Stats.tutorial("fury_chain")
	_chain_cd = float(cfg.chain_cooldown)
	chain_t = 0.0
	var c := _chest()
	var dir := Vector2.RIGHT.rotated(aim_from_chest() if is_nan(ang) else ang)
	var rng := float(cfg.chain_range)
	chain_point = c + dir * rng
	var best = null
	var best_d := INF
	for e in get_tree().get_nodes_in_group("enemies"):
		if bool(e.get("dead")):
			continue
		var ec: Vector2 = _enemy_rect(e).get_center()
		var to := ec - c
		var d := to.length()
		if d > rng or d < 1.0:
			continue
		if absf(angle_difference(dir.angle(), to.angle())) > deg_to_rad(22.0):
			continue
		if d < best_d:
			best_d = d
			best = e
	Sfx.play("throw", -4.0, 0.8)
	if best == null:
		return
	var r := _enemy_rect(best)
	chain_point = r.get_center()
	var big := is_big(best)
	var toward := signf(c.x - best.global_position.x)
	_hit(best, float(cfg.chain_damage), Vector2(toward if toward != 0.0 else 1.0, 0.0), 0.0)
	if not is_instance_valid(best) or best.dead:
		return
	if big:
		_start_leap(r)
		if not bool(best.get("is_boss")):
			best.stagger(float(cfg.chain_stagger))
		Fx.popup(chain_point + Vector2(-10.0, -20.0), "HIYAAA!", Color("ffb24a"))
		return
	# musuh kecil: tarik penuh sampai depan dada (yang terbang ikut turun ke tinggi dada)
	var side := signf(best.global_position.x - c.x)
	if side == 0.0:
		side = float(player.facing)
	var want_center := Vector2(c.x + side * (float(cfg.chain_front) + r.size.x * 0.5), r.get_center().y)
	if best.get("flying"):
		want_center.y = c.y
	var dest: Vector2 = best.global_position + (want_center - r.get_center())
	dest.x = clampf(dest.x, 8.0, GameConfig.ARENA_W - 8.0)
	var tw: Tween = best.create_tween()
	tw.tween_property(best, "global_position", dest, float(cfg.chain_pull_time))
	best.stagger(float(cfg.chain_stagger))
	Fx.popup(chain_point + Vector2(-10.0, -20.0), "KEMARI!", Color("ffb24a"))

# ---------- rantai ke boss/elite: ayam melesat ----------
## Titik tujuan: tepat di samping target (sisi yang menghadap pemain), dada setinggi pusat target.
func _start_leap(r: Rect2) -> void:
	var side := signf(player.global_position.x - r.get_center().x)
	if side == 0.0:
		side = -float(player.facing)
	var half_w := float(GameConfig.PLAYER.width) * 0.5
	var chest_h := float(GameConfig.PLAYER.stand_height) * 0.55
	_leap_dest = Vector2(r.get_center().x + side * (r.size.x * 0.5 + float(cfg.chain_leap_gap) + half_w),
		r.get_center().y + chest_h)
	_leap_dest.x = clampf(_leap_dest.x, half_w, GameConfig.ARENA_W - half_w)
	# target di lantai: jangan menembus ke bawah lantai tempat pemain berdiri
	if player.is_on_floor():
		_leap_dest.y = minf(_leap_dest.y, player.global_position.y)
	_leap_left = float(cfg.chain_leap_max)
	leaping = true
	Sfx.play("dash", -3.0, 0.8)

## Dipanggil Player setiap frame selama leaping (sebelum move_and_slide). Mengembalikan kecepatan.
func leap_velocity(delta: float) -> Vector2:
	_leap_left -= delta
	var to: Vector2 = _leap_dest - player.global_position
	var spd := float(cfg.chain_leap_speed)
	if to.length() <= spd * delta:   # sampai frame ini
		leaping = false
		return to / maxf(delta, 0.001)
	if _leap_left <= 0.0:            # batas waktu (target terlalu jauh / terhalang)
		leaping = false
		return Vector2.ZERO
	return to.normalized() * spd

## Dipanggil Player setelah move_and_slide saat melesat: menabrak dinding/platform = berhenti.
func leap_blocked() -> void:
	leaping = false
