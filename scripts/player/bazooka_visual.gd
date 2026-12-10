extends Node2D
## Visual bazoka BERTUMPU DI BAHU (over-the-shoulder):
## - Layer belakang (z=-1 relatif ke pemain): tabung bazoka bertumpu tinggi di bahu belakang kepala + tangan penopang depan,
##   sehingga ujung belakang tabung menyembul di belakang kepala & laras depan + hulu ledak menjulur gagah di depan bahu,
##   sementara wajah, mata, & paruh ayam tetap 100% terlihat jelas!
## - Layer depan (z=+4): tangan pemicu terangkat ke atas menggenggam gagang bazoka, garis bidik, asap backblast, & indikator "SIAP!".
## - Animasi keluar & simpan halus berayun dari punggung ke bahu, tidak tumpang-tindih dengan senjata utama.

const SpriteLib := preload("res://scripts/components/sprite_lib.gd")
const BAZOOKA_TEX := "res://assets/visuals/weapons/bazooka.png"
const SMOKE_TEX := "res://assets/visuals/effects/bazooka/smoke_puff.png"

var player
var _back_layer: Node2D
var _was_aiming := false
var _was_ready := false
var _deploy := 0.0           # 0 = tersimpan di punggung, 1 = bertumpu penuh di bahu
var _recoil := 0.0           # hentakan mundur singkat sesaat setelah menembak
var _last_angle := 0.0
var _last_origin := Vector2.ZERO
var _last_crouch := false
var _puffs: Array = []       # [{pos, vel, life, max_life, size, col}]

func _ready() -> void:
	z_index = 4
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Anak node khusus di BELAKANG sprite tubuh pemain (4 + (-5) = -1 < Visual z_index 0)
	_back_layer = Node2D.new()
	_back_layer.name = "BazookaBackLayer"
	_back_layer.z_index = -5
	_back_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_back_layer.draw.connect(_draw_back_layer)
	add_child(_back_layer)

func _process(delta: float) -> void:
	if player != null and player.bazooka != null:
		var aiming: bool = bool(player.bazooka.aiming)
		var interrupted: bool = bool(player.health.dead) or bool(player.dashing) \
			or bool(player.shield_up) or (player.fury != null and bool(player.fury.is_on()))
		if interrupted:
			_deploy = 0.0
			_recoil = 0.0
			_was_aiming = false
			_was_ready = false
		elif aiming:
			_last_angle = float(player.aim_angle)
			_last_origin = player.get_muzzle_position() - player.global_position
			_last_crouch = bool(player.crouching)
			var k: float = float(player.bazooka.aim_ratio())
			var target_d := clampf(0.14 + 0.86 * k, 0.0, 1.0)
			_deploy = move_toward(_deploy, target_d, delta * 6.5) if _deploy > target_d else maxf(_deploy, target_d)
			_was_ready = bool(player.bazooka.ready_to_fire())
			_was_aiming = true
		else:
			if _was_aiming:
				var fired: bool = _was_ready and (absf(player.velocity.x) > 40.0 or float(player.bazooka.cooldown) > 0.0 or not Progress.has_bazooka())
				if fired:
					_spawn_fire_smoke(_last_origin, _last_angle)
					_recoil = 1.0
				elif _deploy > 0.15:
					Sfx.play("switch", -6.0, 0.45)
				_was_aiming = false
				_was_ready = false
			# Animasi menyimpan kembali bazoka ke belakang pundak (~0.17 dtk, selesai sebelum senjata utama muncul lagi)
			_deploy = move_toward(_deploy, 0.0, delta * 6.0)
		_recoil = move_toward(_recoil, 0.0, delta * 5.2)

	for i in range(_puffs.size() - 1, -1, -1):
		var pf: Dictionary = _puffs[i]
		pf.life = float(pf.life) - delta
		if float(pf.life) <= 0.0:
			_puffs.remove_at(i)
			continue
		pf.pos = Vector2(pf.pos) + Vector2(pf.vel) * delta
		pf.vel = Vector2(pf.vel) * (1.0 - 3.2 * delta)
	queue_redraw()
	if _back_layer != null:
		_back_layer.queue_redraw()

func _spawn_fire_smoke(origin: Vector2, angle: float) -> void:
	var dir := Vector2.from_angle(angle)
	var is_pitik := Progress.has_mutator("baby_chick")
	var sh_y := (-11.0 if _last_crouch else -16.0) if is_pitik else (-13.5 if _last_crouch else -22.0)
	var sh_origin := Vector2(0.0, sh_y)
	var back_pos := sh_origin - dir * 20.0
	var front_pos := sh_origin + dir * 26.0
	for i in 7:
		var spread := randf_range(-0.48, 0.48)
		var spd := randf_range(38.0, 96.0)
		var v := (-dir).rotated(spread) * spd + Vector2(0.0, randf_range(-16.0, -4.0))
		var is_hot := i < 2
		_puffs.append({
			"pos": back_pos + (-dir) * randf_range(0.0, 6.0),
			"vel": v,
			"life": randf_range(0.32, 0.58),
			"max_life": 0.58,
			"size": randf_range(10.0, 17.0),
			"col": Color("ffb24a") if is_hot else Color("d8dce6"),
		})
	for i in 4:
		var spread := randf_range(-0.35, 0.35)
		_puffs.append({
			"pos": front_pos,
			"vel": dir.rotated(spread) * randf_range(24.0, 64.0) + Vector2(0.0, -10.0),
			"life": randf_range(0.20, 0.36),
			"max_life": 0.36,
			"size": randf_range(8.0, 14.0),
			"col": Color("ffe48a") if i == 0 else Color("cfd4df"),
		})

func _draw_wing_curved(canvas: CanvasItem, shoulder: Vector2, tip: Vector2, s: float, is_back: bool, slim: bool, alpha: float) -> void:
	var d := tip - shoulder
	var dist := d.length()
	var mid := shoulder.lerp(tip, 0.5)
	if dist > 2.0:
		var dir := d / dist
		var down_perp := Vector2(-dir.y, dir.x) * s
		if down_perp.y < 0.0:
			down_perp = -down_perp
		mid += down_perp * clampf(dist * (0.20 if slim else 0.16), 0.7, 2.5 if slim else 2.1)
	var out := Color(0.07, 0.06, 0.10, 0.94 * alpha)
	var sk := "pitik" if Progress.has_mutator("baby_chick") else Settings.player_skin
	var sleeve_fill := Color("ebe5dc") if is_back else Color("faf6f0")
	var sleeve_hi := Color("f7f3ed") if is_back else Color.WHITE
	var hand_fill := Color("ebe5dc") if is_back else Color("faf6f0")
	var hand_hi := Color("f7f3ed") if is_back else Color.WHITE
	if sk == "pitik":
		sleeve_fill = Color("e8b220") if is_back else Color("ffe044")
		sleeve_hi = Color("ffe044") if is_back else Color("fff698")
		hand_fill = sleeve_fill
		hand_hi = sleeve_hi
	elif sk == "zoro":
		sleeve_fill = Color("264a28") if is_back else Color("386838")
		sleeve_hi = Color("386838") if is_back else Color("4e864a")
	elif sk == "leon":
		sleeve_fill = Color("3c2624") if is_back else Color("563832")
		sleeve_hi = Color("563832") if is_back else Color("704c42")
	elif sk == "jagoan":
		sleeve_fill = Color("246c3a") if is_back else Color("34904e")
		sleeve_hi = Color("34904e") if is_back else Color("54b86a")
		hand_fill = Color("ebe5dc") if is_back else Color("faf6f0")
		hand_hi = Color("f7f3ed") if is_back else Color.WHITE
	elif sk == "emas":
		sleeve_fill = Color("b88016") if is_back else Color("e0aa28")
		sleeve_hi = Color("e0aa28") if is_back else Color("ffd85a")
		hand_fill = Color("d8a020") if is_back else Color("f8cc44")
		hand_hi = Color("f8cc44") if is_back else Color("fff09a")
	elif sk == "bayangan":
		sleeve_fill = Color("221834") if is_back else Color("342652")
		sleeve_hi = Color("342652") if is_back else Color("564080")
		hand_fill = Color("4a366a") if is_back else Color("684e92")
		hand_hi = Color("684e92") if is_back else Color("8a6eb8")
	sleeve_fill.a = alpha
	sleeve_hi.a = alpha
	hand_fill.a = alpha
	hand_hi.a = alpha
	var w_out := 5.0 if slim else 6.2
	var w_in := 3.0 if slim else 4.0
	canvas.draw_line(shoulder, mid, out, w_out)
	canvas.draw_line(mid, tip, out, w_out - 0.5)
	canvas.draw_circle(mid, w_out * 0.48, out)
	canvas.draw_circle(tip, 2.2 if slim else 2.6, out)
	canvas.draw_line(shoulder, mid, sleeve_fill, w_in)
	canvas.draw_line(mid, tip, sleeve_fill if sk in ["chicken", "pitik"] else hand_fill, w_in - 0.4)
	canvas.draw_circle(mid, w_in * 0.48, sleeve_fill)
	canvas.draw_circle(tip, 1.5 if slim else 1.8, hand_fill)
	canvas.draw_line(shoulder + Vector2(0, -0.6), mid + Vector2(0, -0.6), sleeve_hi, 0.9 if slim else 1.1)
	canvas.draw_line(mid + Vector2(0, -0.6), tip + Vector2(0, -0.6), hand_hi, 0.8 if slim else 1.0)

func _baz_to_player(local_pt: Vector2, anchor: Vector2, ang: float, y_sign: float) -> Vector2:
	return anchor + Vector2(local_pt.x, local_pt.y * y_sign).rotated(ang)

## Hitung seluruh geometri pose bahu satu kali agar layer belakang & depan 100% sinkron.
func _pose_data() -> Dictionary:
	var aiming: bool = bool(player.bazooka.aiming)
	var k: float = float(player.bazooka.aim_ratio()) if aiming else 0.0
	var ease_d := 1.0 - pow(1.0 - clampf(_deploy, 0.0, 1.0), 2.4)
	var ready: bool = aiming and bool(player.bazooka.ready_to_fire())
	var aim: float = float(player.aim_angle) if aiming else _last_angle
	var crouching: bool = bool(player.crouching) if aiming else _last_crouch
	var flip_v := cos(aim) < 0.0
	var dir_sign := -1.0 if flip_v else 1.0
	var y_sign := -1.0 if flip_v else 1.0
	var alpha := clampf(_deploy / 0.24, 0.0, 1.0)
	var is_pitik := Progress.has_mutator("baby_chick")

	# Tumpuan BAHU sejati: tinggi sejajar bahu/pipi atas, di BALIK kepala (layer belakang)
	# sehingga ujung belakang tabung terlihat gagah di belakang kepala & laras depan menjulur jauh di depan!
	var body_sh_y := (-5.5 if crouching else -9.5) if is_pitik else (-7.0 if crouching else -13.5)
	var rest_y := (-11.5 if crouching else -16.5) if is_pitik else (-13.5 if crouching else -21.8)
	var rest_x := dir_sign * (2.5 if is_pitik else 4.0)
	# Animasi keluar/simpan: berayun naik dari punggung belakang ke atas bahu
	var sling_off := Vector2(-dir_sign * 7.0, 6.5)
	var lift_angle := aim - dir_sign * (1.0 - ease_d) * 0.85 - dir_sign * _recoil * 0.22
	var dir := Vector2.from_angle(lift_angle)
	var anchor := Vector2(rest_x, rest_y) + sling_off * (1.0 - ease_d) - dir * (5.5 * _recoil)

	# Dimensi bazoka besar di bahu: ekor belakang (-26) tembus keluar jelas di balik kepala, hulu ledak (+25) menjulur gagah di depan!
	var bw := 46.0 if is_pitik else 52.0
	var bh := 15.0 if is_pitik else 16.5
	var bx := -23.0 if is_pitik else -26.5
	var by := -bh * 0.56

	# Posisi kedua bahu & genggaman (terangkat ke atas ke bawah laras & pemicu bazoka!)
	var far_shoulder := Vector2(dir_sign * (4.5 if is_pitik else 5.5), body_sh_y)
	var near_shoulder := Vector2(-dir_sign * (3.5 if is_pitik else 4.5), body_sh_y + 1.0)
	var front_grip := _baz_to_player(Vector2(bx + bw * 0.80, by + bh * 0.78), anchor, lift_angle, y_sign)
	var rear_grip := _baz_to_player(Vector2(bx + bw * 0.65, by + bh * 0.84), anchor, lift_angle, y_sign)
	var hand_pull := clampf((ease_d - 0.10) / 0.90, 0.0, 1.0)
	var front_hand := far_shoulder.lerp(front_grip, 0.40 + 0.60 * hand_pull)
	var rear_hand := near_shoulder.lerp(rear_grip, 0.40 + 0.60 * hand_pull)

	return {
		"aiming": aiming, "k": k, "ready": ready, "aim": aim, "crouching": crouching,
		"dir_sign": dir_sign, "y_sign": y_sign, "alpha": alpha, "is_pitik": is_pitik,
		"lift_angle": lift_angle, "anchor": anchor, "bx": bx, "by": by, "bw": bw, "bh": bh,
		"far_shoulder": far_shoulder, "near_shoulder": near_shoulder,
		"front_hand": front_hand, "rear_hand": rear_hand,
	}

## Layer BELAKANG (di balik kepala/tubuh ayam): tangan penopang depan + tabung bazoka bertumpu di bahu!
func _draw_back_layer() -> void:
	if player == null or player.bazooka == null or _deploy <= 0.01:
		return
	var d := _pose_data()
	var alpha: float = float(d.alpha)
	var y_sign: float = float(d.y_sign)
	var anchor: Vector2 = d.anchor
	var lift_angle: float = float(d.lift_angle)
	var bx: float = float(d.bx)
	var by: float = float(d.by)
	var bw: float = float(d.bw)
	var bh: float = float(d.bh)

	# 1. Tangan belakang (terangkat menopang laras depan bazoka di sisi belakang tabung)
	_draw_wing_curved(_back_layer, d.far_shoulder, d.front_hand, float(d.dir_sign), true, bool(d.crouching), alpha)

	# 2. Tabung bazoka bertumpu tinggi di atas bahu (ekor belakang muncul di balik kepala, laras depan menjulur gagah!)
	var btex := SpriteLib.get_tex(BAZOOKA_TEX)
	_back_layer.draw_set_transform(anchor, lift_angle, Vector2(1.0, y_sign))
	if btex != null:
		_back_layer.draw_texture_rect(btex, Rect2(bx, by, bw, bh), false, Color(1.0, 1.0, 1.0, alpha))
		if bool(d.ready) and int(Time.get_ticks_msec() / 140) % 2 == 0:
			_back_layer.draw_rect(Rect2(bx + bw - 4.5, by + bh * 0.36, 4.0, 4.0), Color(1.0, 0.94, 0.60, 0.92))
	else:
		_back_layer.draw_line(Vector2(bx + 2.0, 0.0), Vector2(bx + bw - 2.0, 0.0), Color(0.18, 0.29, 0.14, alpha), 8.5)
		_back_layer.draw_line(Vector2(bx + 2.0, 0.0), Vector2(bx + bw - 2.0, 0.0), Color(0.30, 0.42, 0.23, alpha), 6.5)
	_back_layer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Layer DEPAN (di depan tubuh ayam): asap backblast, garis bidik, tangan depan yang terangkat memegang pemicu, & "SIAP!".
func _draw() -> void:
	# 1. Kepulan asap tembakan
	var smk := SpriteLib.get_tex(SMOKE_TEX)
	for pf in _puffs:
		var a := clampf(float(pf.life) / maxf(float(pf.max_life), 0.01), 0.0, 1.0)
		var sz := float(pf.size) * (1.35 - 0.35 * a)
		var c: Color = pf.col
		var col := Color(c.r, c.g, c.b, a * 0.88)
		if smk != null:
			draw_texture_rect(smk, Rect2(Vector2(pf.pos) - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, col)
		else:
			draw_circle(Vector2(pf.pos), sz * 0.45, col)

	if player == null or player.bazooka == null or _deploy <= 0.01:
		return

	var d := _pose_data()
	var aiming: bool = bool(d.aiming)
	var k: float = float(d.k)
	var ready: bool = bool(d.ready)
	var aim: float = float(d.aim)
	var crouching: bool = bool(d.crouching)
	var y_sign: float = float(d.y_sign)
	var alpha: float = float(d.alpha)
	var is_pitik: bool = bool(d.is_pitik)
	var anchor: Vector2 = d.anchor
	var lift_angle: float = float(d.lift_angle)
	var bx: float = float(d.bx)
	var by: float = float(d.by)
	var bw: float = float(d.bw)
	var bh: float = float(d.bh)

	# 2. Garis bidik (muncul dari ujung hulu ledak di bahu)
	var t_ms := Time.get_ticks_msec() / 1000.0
	if aiming:
		var ease_k := 1.0 - pow(1.0 - k, 2.5)
		var sight_len := 72.0 + 300.0 * ease_k
		var sight_dir := Vector2.from_angle(aim)
		var sight_start := _baz_to_player(Vector2(bx + bw + 2.0, by + bh * 0.48), anchor, lift_angle, y_sign)
		var dash_step := 12.0
		var dash_len := 6.0
		var offset := fmod(t_ms * (42.0 if ready else 18.0), dash_step)
		var lcol := Color(1.0, 0.28, 0.24, 0.72 if ready else 0.35) if ready else Color(1.0, 0.82, 0.34, 0.22 + 0.28 * ease_k)
		var dist := offset
		while dist < sight_len:
			var seg_end := minf(dist + dash_len, sight_len)
			draw_line(sight_start + sight_dir * dist, sight_start + sight_dir * seg_end, lcol, 1.5 if ready else 1.0)
			dist += dash_step
		if ready:
			var tip := sight_start + sight_dir * minf(sight_len, 180.0)
			var pulse := 3.0 + sin(t_ms * 16.0) * 1.0
			draw_line(tip + Vector2(-pulse, 0), tip + Vector2(pulse, 0), Color("ff4c56"), 1.5)
			draw_line(tip + Vector2(0, -pulse), tip + Vector2(0, pulse), Color("ff4c56"), 1.5)

	# 3. Tangan depan terangkat ke bahu menggenggam gagang pemicu bazoka!
	_draw_wing_curved(self, d.near_shoulder, d.rear_hand, float(d.dir_sign), false, crouching, alpha)

	# 4. Indikator status angkat / "SIAP!" melayang tinggi di atas jengger
	if not aiming:
		return
	var f := ThemeDB.fallback_font
	var hud_y := (-32.0 if crouching else -44.0) if is_pitik else (-58.0 if not crouching else -44.0)
	if not ready:
		var bw_bar := 28.0
		var br := Rect2(-bw_bar * 0.5, hud_y - 2.0, bw_bar, 4.0)
		draw_rect(br.grow(1.0), Color(0.04, 0.05, 0.08, 0.90))
		draw_rect(br, Color(0.14, 0.16, 0.22))
		draw_rect(Rect2(br.position, Vector2(bw_bar * k, br.size.y)), Color("ffd36b"))
		draw_rect(br, Color(0.45, 0.52, 0.65, 0.85), false, 1.0)
	else:
		var pulse_r := 0.78 + 0.22 * sin(t_ms * 14.0)
		var tag := Rect2(-17.0, hud_y - 6.0, 34.0, 11.0)
		draw_rect(tag.grow(1.0), Color(0.04, 0.05, 0.08, 0.92))
		draw_rect(tag, Color(0.10, 0.22, 0.08, 0.94))
		draw_rect(tag, Color(0.72, 0.96, 0.44, pulse_r), false, 1.0)
		draw_string(f, Vector2(tag.position.x, tag.position.y + 8.5), "SIAP!", HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 8, Color("d8ff8a"))
