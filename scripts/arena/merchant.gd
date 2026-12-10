extends Node2D
## Kedai gelap pedagang senjata misterius (gaya noir kota malam):
## Muncul di jeda antar-wave dengan kedai sedang berkanopi, rak senjata berhias bazoka pajangan,
## meja konter penuh persediaan, dan pedagang misterius yang hanya menoleh mengikuti pemain.

const SpriteLib := preload("res://scripts/components/sprite_lib.gd")

const BARK_LINES := [
	"Heh... mendekatlah, orang asing.",
	"Jangan menatap bazoka itu... cuma pajangan.",
	"Hujan malam ini cocok untuk transaksi rahasia.",
	"Cari sesuatu yang bisa membuatmu tetap hidup?",
	"Sst... jangan tanya dari mana asal barang ini.",
]

const FAREWELL_LINES := [
	"Bertahanlah... aku tak suka kehilangan pelanggan.",
	"Kita bertemu lagi di sela badai berikutnya.",
	"Gunakan baik-baik. Malam masih panjang...",
	"Bazokanya tetap tak kujual, jangan menoleh lagi.",
]

const CLOSE_LINES := [
	"Wave datang... aku tutup dulu.",
	"Urus mereka dulu, aku sembunyi di dalam.",
	"Tirai besi turun—selamat berjuang.",
]

var is_open := true
var shutter := 0.0   # 0.0 = terbuka penuh, 1.0 = rolling door tertutup penuh
var near := false
var facing := 1
var _was_near := false
var _t := 0.0
var _bubble_text := ""
var _bubble_left := 0.0
var _talk_anim := 0.0
var _bark_cd := 0.0
var _lamp: PointLight2D

func _ready() -> void:
	add_to_group("merchant")
	# Lampu gantung hangat di dalam kedai (diam di tempat)
	_lamp = PointLight2D.new()
	_lamp.texture = Fx.light_texture()
	_lamp.color = Color("ffc86e")
	_lamp.energy = 0.85 * (1.0 - shutter)
	_lamp.texture_scale = 1.65
	_lamp.position = Vector2(4.0, -44.0)
	add_child(_lamp)

func set_open(open: bool, instant := false) -> void:
	var changed := (is_open != open)
	is_open = open
	if instant:
		shutter = 0.0 if open else 1.0
		if not open:
			near = false
			_was_near = false
			_bubble_left = 0.0
		if _lamp:
			_lamp.energy = 0.82 if open else 0.0
		queue_redraw()
		return
	if not changed:
		return
	if open:
		Sfx.play("shutter_open", -6.0, 1.0)
		_bark_cd = 0.4
	else:
		near = false
		_was_near = false
		say(String(CLOSE_LINES[randi() % CLOSE_LINES.size()]), 2.2)
		Sfx.play("shutter_close", -5.0, 1.0)

func _physics_process(delta: float) -> void:
	_t += delta
	_bark_cd = maxf(_bark_cd - delta, 0.0)
	_bubble_left = maxf(_bubble_left - delta, 0.0)
	_talk_anim = maxf(_talk_anim - delta, 0.0)

	var target_shutter := 0.0 if is_open else 1.0
	var speed := (1.0 / 0.50) if is_open else (1.0 / 0.45)
	shutter = move_toward(shutter, target_shutter, speed * delta)

	var p := get_tree().get_first_node_in_group("player")
	if is_open and shutter < 0.35 and p != null:
		var dx: float = p.global_position.x - (global_position.x - 10.0)
		if absf(dx) > 10.0:
			facing = 1 if dx >= 0.0 else -1
		near = absf(p.global_position.x - global_position.x) < 68.0 \
			and absf(p.global_position.y - global_position.y) < 64.0
	else:
		near = false

	if is_open and near and not _was_near and _bark_cd <= 0.0 and _bubble_left <= 0.0:
		say(String(BARK_LINES[randi() % BARK_LINES.size()]), 3.4)
		_bark_cd = 6.5
	_was_near = near

	if _lamp:
		var open_k := clampf(1.0 - shutter, 0.0, 1.0)
		_lamp.energy = (0.82 + sin(_t * 8.5) * 0.06) * open_k

	if can_trade() and Input.is_action_just_pressed("interact"):
		var shop := get_tree().get_first_node_in_group("shop")
		if shop:
			shop.open()
	queue_redraw()

## Pemain bisa dagang sekarang (pintu terbuka & dekat). Saat true, E = dagang, bukan roda senjata.
func can_trade() -> bool:
	return is_open and shutter < 0.35 and near

func say(line: String, duration := 3.4) -> void:
	_bubble_text = line
	_bubble_left = duration
	_talk_anim = 0.55
	Sfx.play("merchant_talk", -8.0, randf_range(0.90, 1.06))

func say_farewell() -> void:
	say(String(FAREWELL_LINES[randi() % FAREWELL_LINES.size()]), 3.5)

func _draw() -> void:
	var s := float(facing)
	var sh_e := shutter * shutter * (3.0 - 2.0 * shutter)   # smoothstep 0..1
	var open_k := clampf(1.0 - sh_e, 0.0, 1.0)
	var bob := sin(_t * 2.2) * 0.7 + (absf(sin(_t * 16.0)) * -1.2 if _talk_anim > 0.0 else 0.0)
	var out := Color("0d0e16")

	# Bayangan lebar kedai di aspal basah + pantulan cahaya hangat (meredup saat kedai tutup)
	SpriteLib.draw_shadow(self, 48.0, 0.45)
	if open_k > 0.02:
		draw_rect(Rect2(-44.0, 2.0, 88.0, 4.0), Color(1.0, 0.74, 0.34, 0.16 * open_k))
		draw_rect(Rect2(-28.0, 6.0, 56.0, 2.0), Color(1.0, 0.82, 0.48, 0.11 * open_k))

	# 1. Struktur belakang kedai sedang (DIAM DI TEMPAT, tidak ikut berbalik!)
	draw_rect(Rect2(-42, -56, 84, 56), Color("111420"))
	draw_rect(Rect2(-42, -56, 84, 56), out, false, 1.5)
	# Papan rak belakang gelap dengan tekstur lubang pegboard samar
	draw_rect(Rect2(-38, -52, 76, 32), Color("181d2c"))
	draw_rect(Rect2(-38, -52, 76, 32), Color("0d1019"), false, 1.0)
	for py in range(-48, -22, 6):
		for px in range(-34, 36, 8):
			draw_rect(Rect2(px, py, 1, 1), Color("283047"))
	# Tiang rangka besi kiri & kanan kedai (sekaligus rel rolling door)
	draw_rect(Rect2(-43, -58, 4, 58), Color("23293b"))
	draw_rect(Rect2(39, -58, 4, 58), Color("23293b"))
	draw_rect(Rect2(-42, -58, 1, 58), Color("3c4663"))
	draw_rect(Rect2(40, -58, 1, 58), Color("3c4663"))

	# 2. Isi dalam kedai (hanya digambar saat belum tertutup penuh oleh rolling door)
	if sh_e < 0.99:
		# Kiri: siluet pistol, senapan, & sabuk amunisi gantung
		draw_rect(Rect2(-34, -46, 10, 3), Color("2f384d"))
		draw_rect(Rect2(-33, -43, 3, 4), Color("3b2c24"))
		draw_rect(Rect2(-35, -34, 15, 3), Color("2a3245"))
		draw_rect(Rect2(-36, -33, 5, 4), Color("4a3324"))
		for ax in range(-28, -20, 2):
			draw_rect(Rect2(ax, -27, 1, 4), Color("b88b35"))

		# Kanan-tengah: BAZOKA BESAR PAJANGAN (hanya hiasan, tidak dijual!)
		_draw_display_bazooka(Vector2(17.0, -39.0))

		# Lampu gantung hangat di langit-langit kedai
		var lamp_pos := Vector2(4.0, -49.0)
		draw_line(Vector2(4.0, -56.0), lamp_pos, Color("0d0f18"), 1.0)
		if open_k > 0.05:
			draw_circle(lamp_pos, 26.0 + sin(_t * 6.0) * 2.0, Color(1.0, 0.75, 0.32, 0.08 * open_k))
			draw_circle(lamp_pos, 13.0, Color(1.0, 0.85, 0.45, 0.14 * open_k))
		draw_rect(Rect2(lamp_pos.x - 3, lamp_pos.y - 2, 6, 3), Color("2c3242"))
		var bulb_col := Color("3b4052").lerp(Color("ffe48a"), open_k)
		draw_rect(Rect2(lamp_pos.x - 2, lamp_pos.y + 1, 4, 3), bulb_col)

		# 3. Pedagang misterius berdiri DI BELAKANG meja konter (menunduk masuk saat rolling door turun!)
		var mtex := SpriteLib.get_tex("res://assets/visuals/env/merchant.png")
		if mtex != null:
			var sz := mtex.get_size()
			var duck_y := sh_e * 12.0
			var m_alpha := clampf(1.0 - sh_e * 1.15, 0.0, 1.0)
			if m_alpha > 0.02:
				draw_set_transform(Vector2(-12.0, roundf(bob + duck_y)), 0.0, Vector2(s, 1.0))
				draw_texture_rect(mtex, Rect2(-floorf(sz.x * 0.5), -sz.y + 2.0, sz.x, sz.y), false, Color(1.0, 1.0, 1.0, m_alpha))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Barang pajangan di atas meja konter (Medkit, Granat Frag, Flashbang, Peti)
		draw_rect(Rect2(6, -27, 9, 6), out)
		draw_rect(Rect2(7, -26, 7, 4), Color("e6eaf2"))
		draw_rect(Rect2(10, -25, 1.5, 3), Color("d63a42"))
		draw_rect(Rect2(9, -24.2, 3.5, 1.2), Color("d63a42"))
		draw_rect(Rect2(18, -26, 5, 5), out)
		draw_rect(Rect2(19, -25, 3, 3), Color("4e8c4a"))
		draw_rect(Rect2(25, -26, 5, 5), out)
		draw_rect(Rect2(26, -25, 3, 3), Color("56b4e8"))
		draw_rect(Rect2(32, -26, 9, 5), out)
		draw_rect(Rect2(33, -25, 7, 3), Color("364236"))
		draw_rect(Rect2(35, -24, 3, 1.5), Color("d9a843"))

	# 3b. Rolling door / tirai besi baja (meluncur turun dari atas saat wave aktif!)
	if sh_e > 0.01:
		var sh_h := roundf(35.0 * sh_e)
		if sh_h >= 2.0:
			var sh_top := -55.0
			draw_rect(Rect2(-40, sh_top, 80, sh_h), Color("202636"))
			# Garis-garis lipatan baja bergelombang tiap 4px
			var ry := sh_top + 2.0
			while ry < sh_top + sh_h - 3.0:
				draw_rect(Rect2(-39, ry, 78, 1), Color("323b52"))
				draw_rect(Rect2(-39, ry + 1.0, 78, 1), Color("141824"))
				ry += 4.0
			# Garis peringatan diagonal pudar di bagian bawah tirai saat sudah cukup turun
			if sh_h >= 22.0:
				draw_rect(Rect2(-39, sh_top + sh_h - 8.0, 78, 3), Color("2b2028"))
			# Batang kunci bawah tirai besi + 2 gagang tarik logam
			draw_rect(Rect2(-40, sh_top + sh_h - 3.0, 80, 3), Color("161a26"))
			draw_rect(Rect2(-40, sh_top + sh_h - 3.0, 80, 1), Color("455170"))
			draw_rect(Rect2(-18, sh_top + sh_h - 5.0, 7, 2), Color("526082"))
			draw_rect(Rect2(11, sh_top + sh_h - 5.0, 7, 2), Color("526082"))
			draw_rect(Rect2(-40, sh_top, 80, sh_h), out, false, 1.0)
			# Plakat kecil "TUTUP" merah redup saat tirai hampir/sudah tertutup penuh
			if sh_e > 0.72:
				var ca := clampf((sh_e - 0.72) / 0.28, 0.0, 1.0)
				var cf := ThemeDB.fallback_font
				draw_rect(Rect2(-20, -43, 40, 11), Color(0.08, 0.07, 0.11, 0.92 * ca))
				draw_rect(Rect2(-20, -43, 40, 11), Color(0.75, 0.24, 0.30, 0.75 * ca), false, 1.0)
				draw_string(cf, Vector2(-20, -35), "TUTUP", HORIZONTAL_ALIGNMENT_CENTER, 40, 7, Color(0.92, 0.36, 0.42, ca))

	# 4. Meja konter depan kedai (lebar & kokoh)
	draw_rect(Rect2(-43, -19, 86, 19), Color("242026"))
	draw_rect(Rect2(-43, -19, 86, 19), out, false, 1.5)
	draw_rect(Rect2(-39, -15, 78, 12), Color("1b1921"))
	draw_rect(Rect2(-39, -15, 78, 12), Color("363242"), false, 1.0)
	for lx in range(-32, 36, 12):
		draw_rect(Rect2(lx, -14, 1, 10), Color("121017"))
	# Papan daun meja atas
	draw_rect(Rect2(-45, -21, 90, 4), Color("47362b"))
	draw_rect(Rect2(-45, -21, 90, 1), Color("6b5241"))
	draw_rect(Rect2(-45, -21, 90, 4), out, false, 1.0)
	# Lampu neon kecil di bawah meja depan (padam saat tutup)
	var flick := (1.0 if sin(_t * 9.0) > -0.82 else 0.45) * open_k
	if flick > 0.03:
		draw_rect(Rect2(-24, -12, 48, 5), Color(0.95, 0.32, 0.38, 0.14 * flick))
		draw_rect(Rect2(-22, -11, 44, 3), Color(0.95, 0.35, 0.40, 0.78 * flick))
	else:
		draw_rect(Rect2(-22, -11, 44, 3), Color("261c22"))

	# 5. Atap kanopi kedai miring + papan neon kecil "ARMS"
	draw_colored_polygon(PackedVector2Array([
		Vector2(-47, -56), Vector2(-43, -64), Vector2(43, -64), Vector2(47, -56)
	]), Color("1e2333"))
	for sx in range(-44, 44, 12):
		draw_rect(Rect2(sx, -56, 6, 5), Color("6e232c"))
		draw_rect(Rect2(sx + 6, -56, 6, 5), Color("1f2536"))
	draw_rect(Rect2(-47, -56, 94, 5), out, false, 1.0)
	draw_line(Vector2(-43, -64), Vector2(43, -64), Color("3d4969"), 1.5)
	# Papan neon "ARMS" di atap kanan kedai (menyala saat buka, padam gelap saat tutup)
	var nf := (1.0 if sin(_t * 7.0 + 1.2) > -0.78 else 0.35) * open_k
	draw_rect(Rect2(14, -75, 28, 11), Color("0d1018"))
	var sign_border := Color("242b3c").lerp(Color(0.28, 0.88, 1.0, 0.85), nf)
	var sign_text := Color("303a4f").lerp(Color(0.45, 0.94, 1.0, 1.0), nf)
	draw_rect(Rect2(14, -75, 28, 11), sign_border, false, 1.0)
	var f := ThemeDB.fallback_font
	draw_string(f, Vector2(14, -67), "ARMS", HORIZONTAL_ALIGNMENT_CENTER, 28, 7, sign_text)

	# 6. Label & tombol interaksi (label meredup saat tutup agar tidak mengganggu pertempuran)
	var lbl_col := Color("626a7d").lerp(Color("ffd36b"), open_k)
	draw_string(f, Vector2(-46, -69), "PEDAGANG", HORIZONTAL_ALIGNMENT_CENTER, 66, 8, Color(0, 0, 0, 0.72 + 0.2 * open_k))
	draw_string(f, Vector2(-47, -70), "PEDAGANG", HORIZONTAL_ALIGNMENT_CENTER, 66, 8, lbl_col)

	var top_y := -82.0
	if is_open and shutter < 0.35 and near:
		var prompt := "[%s] DAGANG" % Settings.action_text("interact")
		var py := -82.0 + sin(_t * 5.5) * 1.4
		draw_rect(Rect2(-42, py - 10, 84, 13), Color(0.05, 0.06, 0.10, 0.92))
		draw_rect(Rect2(-42, py - 10, 84, 13), Color("ffd36b"), false, 1.0)
		draw_string(f, Vector2(-42, py), prompt, HORIZONTAL_ALIGNMENT_CENTER, 84, 8, Color.WHITE)
		top_y = -100.0

	# 7. Balon percakapan pedagang misterius
	if _bubble_left > 0.0 and _bubble_text != "":
		var alpha := clampf(_bubble_left / 0.35, 0.0, 1.0)
		var tw := clampf(_bubble_text.length() * 4.8 + 16.0, 84.0, 214.0)
		var bx := -tw * 0.5
		var by := top_y - 16.0
		draw_rect(Rect2(bx + 1, by + 1, tw, 16), Color(0, 0, 0, 0.58 * alpha))
		draw_rect(Rect2(bx, by, tw, 16), Color(0.07, 0.08, 0.13, 0.95 * alpha))
		draw_rect(Rect2(bx, by, tw, 16), Color(0.86, 0.30, 0.38, 0.92 * alpha), false, 1.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-15, by + 16), Vector2(-9, by + 16), Vector2(-12, by + 20)
		]), Color(0.86, 0.30, 0.38, 0.92 * alpha))
		draw_string(f, Vector2(bx, by + 11), _bubble_text, HORIZONTAL_ALIGNMENT_CENTER, tw, 8, Color(0.96, 0.93, 0.88, alpha))

func _draw_display_bazooka(center: Vector2) -> void:
	# Bazoka hijau militer besar terpajang di rak belakang (desain sama dengan bazooka.png yang bisa dibeli!)
	var x := center.x
	var y := center.y
	# Kait gantungan rak
	draw_rect(Rect2(x - 10, y - 6, 2, 11), Color("3c445c"))
	draw_rect(Rect2(x + 8, y - 6, 2, 11), Color("3c445c"))
	var btex := SpriteLib.get_tex("res://assets/visuals/weapons/bazooka.png")
	if btex != null:
		draw_texture_rect(btex, Rect2(x - 22.0, y - 8.0, 44.0, 16.5), false, Color.WHITE)
		# Kilau emas kecil saat bazoka sudah resmi dijual oleh pedagang
		if Progress.bazooka_for_sale():
			var gl := 0.45 + 0.55 * absf(sin(_t * 4.5))
			draw_rect(Rect2(x + 15.0, y - 6.0, 2.0, 2.0), Color(1.0, 0.88, 0.42, gl))
			draw_rect(Rect2(x + 14.0, y - 5.0, 4.0, 1.0), Color(1.0, 0.94, 0.68, gl * 0.8))
		return
	var out := Color("0b0c12")
	draw_rect(Rect2(x - 17, y - 4, 34, 8), out)
	draw_rect(Rect2(x - 16, y - 3, 32, 6), Color("445c3a"))

