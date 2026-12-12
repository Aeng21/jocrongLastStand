extends Node
## Helper efek visual: popup angka, ledakan, ring parry, shake, hit-stop, flash layar.

const BURST := preload("res://scripts/effects/burst.gd")
const SLASH := preload("res://scripts/effects/slash.gd")
const ATTACK_FX := preload("res://scripts/effects/attack_fx.gd")
const SpriteLib := preload("res://scripts/components/sprite_lib.gd")
const UI := preload("res://scripts/ui/ui_util.gd")

const RUPIAH_TEXS := [
	"res://assets/visuals/currency/100000.png",
	"res://assets/visuals/currency/50000.png",
	"res://assets/visuals/currency/20000.png",
	"res://assets/visuals/currency/10000.png",
]

var root: Node = null
var _hitstop := false
var _light_tex: Texture2D
var _active_fx_lights := 0
const MAX_FX_LIGHTS := 3
var _active_popups: Array = []   # tanpa tipe: isinya bisa saja sudah dihapus node lain
const MAX_POPUPS := 28

func try_acquire_fx_light() -> bool:
	if _active_fx_lights >= MAX_FX_LIGHTS:
		return false
	_active_fx_lights += 1
	return true

func release_fx_light() -> void:
	_active_fx_lights = maxi(_active_fx_lights - 1, 0)

## Tekstur cahaya radial (putih di tengah, memudar ke tepi) untuk PointLight2D.
func light_texture() -> Texture2D:
	if _light_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color.BLACK])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 128
		t.height = 128
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_light_tex = t
	return _light_tex

func _parent() -> Node:
	return root if is_instance_valid(root) else get_tree().root

## Performa: label popup dipakai ulang (pool), bukan dibuat & dihapus tiap angka damage.
## Tampilan, gerak, durasi & batas jumlahnya sama persis dengan sebelumnya.
var _popup_pool: Array = []
var _popup_tweens := {}   # Label -> Tween yang sedang berjalan

func _popup_usable(l, parent: Node) -> bool:
	return is_instance_valid(l) and not l.is_queued_for_deletion() and l.get_parent() == parent

func _recycle_popup(l) -> void:
	_active_popups.erase(l)
	var tw: Tween = _popup_tweens.get(l)
	_popup_tweens.erase(l)
	if tw and tw.is_valid():
		tw.kill()
	if is_instance_valid(l) and not l.is_queued_for_deletion():
		l.visible = false
		_popup_pool.append(l)

func popup(pos: Vector2, text: String, color := Color.WHITE) -> void:
	# Batasi jumlah serentak agar burst Shotgun/TMP tidak membanjiri layar (popup tertua disingkirkan).
	while _active_popups.size() >= MAX_POPUPS:
		_recycle_popup(_active_popups.pop_front())
	var parent := _parent()
	var l: Label = null
	while not _popup_pool.is_empty():
		var c = _popup_pool.pop_back()   # cek dulu masih ada, baru dipakai
		if _popup_usable(c, parent):
			l = c
			break
		_popup_tweens.erase(c)
	if l == null:
		l = Label.new()
		l.z_index = 50
		l.add_theme_font_size_override("font_size", 10)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 3)
		parent.add_child(l)
	else:
		parent.move_child(l, -1)   # urutan gambar sama seperti label yang baru ditambahkan
		l.visible = true
		l.modulate.a = 1.0
	l.text = text
	l.size = Vector2.ZERO
	l.position = pos + Vector2(-8, 0)
	l.add_theme_color_override("font_color", color)
	_active_popups.append(l)
	var t := l.create_tween()
	_popup_tweens[l] = t
	t.tween_property(l, "position:y", l.position.y - 28.0, 0.55)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.55)
	t.tween_callback(_recycle_popup.bind(l))

func explosion(pos: Vector2, radius: float, color: Color, flash := false) -> void:
	_burst(pos, radius, color, "flash" if flash else "blast", 0.4)
	if flash:
		screen_flash(0.35)

## Goresan ayunan pisau di depan pemain.
func slash(pos: Vector2, facing: int, radius: float) -> void:
	var s: Node2D = SLASH.new()
	_parent().add_child(s)
	s.global_position = pos
	s.setup(facing, radius)

## Efek visual serangan musuh & boss (tebasan, tusukan, hantaman, cambuk, kilat tembakan, dll).
func attack_fx(pos: Vector2, style: String, facing: int, reach: float, color: Color, dur := 0.24) -> void:
	var fx: Node2D = ATTACK_FX.new()
	_parent().add_child(fx)
	fx.global_position = pos
	fx.setup(style, facing, reach, color, dur)

func ring(pos: Vector2, color: Color) -> void:
	_burst(pos, 36.0, color, "ring", 0.3)

func _burst(pos: Vector2, radius: float, color: Color, style: String, life: float) -> void:
	var b: Node2D = BURST.new()
	_parent().add_child(b)
	b.global_position = pos
	b.setup(radius, color, style, life)

func marker(pos: Vector2) -> void:
	var m: Node2D = preload("res://scripts/effects/drop_marker.gd").new()
	_parent().add_child(m)
	m.global_position = pos

func shake(amount: float) -> void:
	var p := get_tree().get_first_node_in_group("player")
	if p and p.has_method("shake"):
		p.shake(amount)

func hitstop(t: float) -> void:
	if _hitstop or not Settings.hit_fx:
		return
	_hitstop = true
	Engine.time_scale = 0.05
	await get_tree().create_timer(t, true, false, true).timeout
	_hitstop = false
	_apply_time()

var _slowmo := false
var _slowmo_scale := 1.0
var _wheel_scale := 1.0      # gerak lambat roda senjata (diisi Player tiap frame fisika)
var _wheel_frame := -10      # frame fisika terakhir Player memperbarui _wheel_scale

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # pengaman tetap jalan saat game dijeda

## Skala waktu gabungan: hit-stop > gerak lambat boss / roda senjata (ambil yang paling lambat).
func _apply_time() -> void:
	if _hitstop:
		return
	Engine.time_scale = minf(_slowmo_scale if _slowmo else 1.0, _wheel_scale)

## Dipanggil Player tiap frame fisika selama roda senjata terbuka (1.0 = normal).
func set_wheel_slow(scale: float) -> void:
	_wheel_frame = Engine.get_physics_frames()
	var s := clampf(scale, 0.05, 1.0)
	if is_equal_approx(s, _wheel_scale):
		return
	_wheel_scale = s
	_apply_time()

## Pengaman: Player berhenti memperbarui (jeda, mati, pindah scene) -> waktu langsung normal lagi.
func _process(_delta: float) -> void:
	if _wheel_scale < 1.0 and (get_tree().paused or Engine.get_physics_frames() - _wheel_frame > 2):
		_wheel_scale = 1.0
		_apply_time()

## Efek dramatis saat boss naik fase (V11): gelombang kejut ganda + teks "FASE N" besar.
func boss_phase_fx(pos: Vector2, boss_label: String, phase_num: int, max_phase := 3) -> void:
	_burst(pos, 72.0, Color("ff6c36"), "flash", 0.28)
	_burst(pos, 96.0, Color("ff3d4a"), "ring", 0.44)
	_burst(pos, 128.0, Color("ffd36b"), "ring", 0.56)

	var holder := Node2D.new()
	holder.global_position = pos + Vector2(0.0, -34.0)
	holder.z_index = 55
	_parent().add_child(holder)

	var is_final := phase_num >= max_phase
	var accent := Color("ff3a48") if is_final else Color("ffd36b")

	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.02, 0.04, 0.86)
	bg.position = Vector2(-62.0, -18.0)
	bg.size = Vector2(124.0, 32.0)
	holder.add_child(bg)

	var top_bar := ColorRect.new()
	top_bar.color = accent
	top_bar.position = Vector2(-62.0, -18.0)
	top_bar.size = Vector2(124.0, 2.0)
	holder.add_child(top_bar)

	var bot_bar := ColorRect.new()
	bot_bar.color = accent
	bot_bar.position = Vector2(-62.0, 12.0)
	bot_bar.size = Vector2(124.0, 2.0)
	holder.add_child(bot_bar)

	var lbl := Label.new()
	lbl.text = "FASE %d" % phase_num
	lbl.position = Vector2(-62.0, -16.0)
	lbl.size = Vector2(124.0, 20.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", UI.title_font())
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", accent)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.01, 0.02, 0.98))
	lbl.add_theme_constant_override("outline_size", 4)
	holder.add_child(lbl)

	var sub := Label.new()
	sub.text = ("%s · AMUK!" % boss_label.to_upper()) if is_final else boss_label.to_upper()
	sub.position = Vector2(-62.0, 2.0)
	sub.size = Vector2(124.0, 11.0)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 7)
	sub.add_theme_color_override("font_color", Color("ffe8c4"))
	holder.add_child(sub)

	holder.scale = Vector2(0.55, 0.55)
	var tw := holder.create_tween()
	tw.tween_property(holder, "scale", Vector2(1.08, 1.08), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "scale", Vector2(1.0, 1.0), 0.08)
	tw.tween_interval(0.55)
	tw.tween_property(holder, "position:y", holder.position.y - 22.0, 0.32)
	tw.parallel().tween_property(holder, "modulate:a", 0.0, 0.32)
	tw.tween_callback(holder.queue_free)

func _find_boss_pos() -> Vector2:
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and bool(e.get("is_boss")):
			return e.global_position + Vector2(0.0, -float(e.get("height")) * 0.45)
	var p := get_tree().get_first_node_in_group("player")
	if is_instance_valid(p):
		return p.global_position + Vector2(0.0, -28.0)
	return Vector2(320.0, 260.0)

## Boss mati (F11 + V11): ledakan berantai, uang Rupiah berhamburan, kilatan, serta hit-stop & gerak lambat.
## Hormati Settings.hit_fx (pemain bisa mematikan hit-stop & gerak lambat).
func boss_death_fx() -> void:
	var bpos := _find_boss_pos()
	var spec := _BossDeathSpectacle.new()
	spec.global_position = bpos
	_parent().add_child(spec)

	if not Settings.hit_fx:
		screen_flash(0.16)
		shake(6.0)
		return
	var cfg: Dictionary = GameConfig.HIT_FX
	screen_flash(0.22)
	shake(9.0)
	hitstop(float(cfg.boss_death))
	_slowmo = true
	_slowmo_scale = float(cfg.boss_death_slowmo)
	await get_tree().create_timer(float(cfg.boss_death), true, false, true).timeout
	_apply_time()
	await get_tree().create_timer(float(cfg.boss_death_slowmo_time), true, false, true).timeout
	_slowmo = false
	_apply_time()

## Efek visual ledakan berantai + hujan uang Rupiah + kilatan saat boss tumbang (berjalan dalam waktu nyata).
class _BossDeathSpectacle extends Node2D:
	var _t := 0.0
	var _dur := 1.45
	var _next_boom := 0.0
	var _booms := 0
	var _bills: Array = []   # [{pos, vel, rot, rspd, tex_i, phase, life}]

	func _ready() -> void:
		z_index = 48
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# Hujan uang Rupiah berhamburan dari boss yang tumbang!
		for i in 18:
			var ang := randf_range(-PI * 0.88, -PI * 0.12)
			var spd := randf_range(95.0, 225.0)
			_bills.append({
				"pos": Vector2(randf_range(-18.0, 18.0), randf_range(-14.0, 10.0)),
				"vel": Vector2.from_angle(ang) * spd,
				"rot": randf_range(-1.2, 1.2),
				"rspd": randf_range(-6.0, 6.0),
				"tex_i": i % RUPIAH_TEXS.size(),
				"phase": randf_range(0.0, TAU),
			})

	func _process(delta: float) -> void:
		# Pakai waktu nyata agar ledakan berantai tetap terasa hidup di tengah slow-mo
		var dt := delta / maxf(Engine.time_scale, 0.05)
		dt = minf(dt, 0.05)
		_t += dt
		if _booms < 6 and _t >= _next_boom:
			var off := Vector2.ZERO if _booms == 5 else Vector2(randf_range(-34.0, 34.0), randf_range(-30.0, 20.0))
			var rad := 82.0 if _booms == 5 else randf_range(36.0, 56.0)
			var col := Color("fff0a0") if _booms == 5 else (Color("ff7a36") if _booms % 2 == 0 else Color("ffd36b"))
			Fx.explosion(global_position + off, rad, col, _booms == 5)
			if _booms == 5:
				Fx.ring(global_position, Color("ffd36b"))
				Fx.shake(7.0)
			_booms += 1
			_next_boom = _t + 0.14
		for b in _bills:
			var v: Vector2 = b.vel
			v.y += 290.0 * dt
			v.x += sin(_t * 9.0 + float(b.phase)) * 45.0 * dt
			v.x *= (1.0 - 1.2 * dt)
			b.vel = v
			b.pos = Vector2(b.pos) + v * dt
			b.rot = float(b.rot) + float(b.rspd) * dt
		if _t >= _dur:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := clampf(_t / _dur, 0.0, 1.0)
		var inv := 1.0 - k
		# Kilatan emas-putih besar di pusat kematian boss
		if k < 0.32:
			var fk := 1.0 - k / 0.32
			draw_circle(Vector2.ZERO, 68.0 * (0.35 + 0.65 * (1.0 - fk)), Color(1.0, 0.90, 0.56, fk * 0.42))
		# Lembaran uang Rupiah melayang & berkilau
		var alpha := clampf(inv * 2.2, 0.0, 1.0)
		for b in _bills:
			var tex := SpriteLib.get_tex(RUPIAH_TEXS[int(b.tex_i)])
			if tex == null:
				continue
			draw_set_transform(Vector2(b.pos), float(b.rot), Vector2(1.0, 1.0))
			draw_texture_rect(tex, Rect2(-7.0, -4.0, 14.0, 8.0), false, Color(1.0, 1.0, 1.0, alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Pastikan waktu normal (dipanggil saat pindah scene / game over).
func reset_time() -> void:
	_slowmo = false
	_wheel_scale = 1.0
	Engine.time_scale = 1.0

func screen_flash(t: float) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	var r := ColorRect.new()
	r.color = Color(1, 1, 1, 0.8)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(r)
	_parent().add_child(layer)
	var tw := r.create_tween()
	tw.tween_property(r, "color:a", 0.0, t)
	tw.tween_callback(layer.queue_free)
