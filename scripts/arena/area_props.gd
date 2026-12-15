extends Node2D
## Properti latar & lantai/platform khas tiap area (Pasar Malam, Kawasan Pabrik, Atap Gedung, Markas Pusat).
## Area "kota" memakai lantai & properti jalan kota di arena.gd.
## Platform selalu digambar paling akhir di ATAS semua properti agar selalu terbaca jelas.

const SpriteLib := preload("res://scripts/components/sprite_lib.gd")

var area_id := "kota"
var floor_y := 320.0
var width := 1280.0
var _t := 0.0

var arena: Node = null   # untuk menggambar ulang platform di atas properti

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func set_area(id: String) -> void:
	area_id = id
	queue_redraw()

func _tex(name: String) -> Texture2D:
	return SpriteLib.get_tex("res://assets/visuals/env/%s/%s.png" % [area_id, name])

func _draw() -> void:
	var a: Dictionary = {}
	for ar in GameConfig.AREAS:
		if String(ar.id) == area_id:
			a = ar
	if a.is_empty() or area_id == "kota":
		return
	var acc: Color = a.accent

	# 1. Properti latar belakang (di belakang karakter & platform; selalu sisakan celah Merchant x=392..520)
	match area_id:
		"pasar":
			_draw_pasar()
		"pabrik":
			_draw_pabrik()
		"atap":
			_draw_atap(acc)
		"markas":
			_draw_markas()
		"pedesaan":
			_draw_pedesaan()
		"sarang":
			_draw_sarang()
		"reruntuhan":
			_draw_reruntuhan()
		"katedral":
			_draw_katedral()
		"benteng":
			_draw_benteng()
		"menara":
			_draw_menara()
		"lab":
			_draw_lab()

	# 2. Lantai ubin khas area (y = floor_y..360)
	var fl_tex := _tex("floor_tile")
	if fl_tex != null:
		var tw := int(fl_tex.get_size().x)
		for fx in range(0, int(width), tw):
			draw_texture(fl_tex, Vector2(fx, floor_y))
	else:
		draw_rect(Rect2(0, floor_y, width, 40), Color(a.floor, 0.92))
		draw_rect(Rect2(0, floor_y, width, 2), acc.darkened(0.25))

	# 3. Platform khas area — WAJIB digambar PALING AKHIR di atas semua properti!
	if arena != null:
		var pl_tex := _tex("platform_tile")
		for i in arena.PLATFORMS.size():
			if arena.plat_down.size() > i and float(arena.plat_down[i]) > 0.0:
				continue
			var r: Rect2 = arena.PLATFORMS[i]
			# Bayangan lembut bawah platform agar menonjol di segala latar
			draw_rect(Rect2(r.position.x + 2.0, r.position.y + 8.0, r.size.x - 4.0, 3.0), Color(0, 0, 0, 0.35))
			if pl_tex != null:
				var ptw := pl_tex.get_size().x
				var px := r.position.x
				while px < r.end.x:
					var seg_w := minf(ptw, r.end.x - px)
					draw_texture_rect_region(pl_tex, Rect2(px, r.position.y, seg_w, 9.0), Rect2(0, 0, seg_w, 9.0))
					px += seg_w
			else:
				draw_rect(Rect2(r.position, Vector2(r.size.x, 8)), a.plat)
				draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), acc)

func _draw_pasar() -> void:
	var tenda := _tex("tenda")
	var gerobak := _tex("gerobak")
	var lampion := _tex("lampion")
	var spanduk := _tex("spanduk")

	# Tenda warung pasar malam berjejer (hindari menimpa tepat di belakang merchant sisi kanan x=824)
	for x in [48.0, 210.0, 410.0, 610.0, 1070.0]:
		# Pendar hangat di bawah tenda
		draw_rect(Rect2(x + 8.0, floor_y - 44.0, 80.0, 44.0), Color(1.0, 0.62, 0.25, 0.08))
		if tenda != null:
			draw_texture(tenda, Vector2(x, floor_y - 64.0))

	# Gerobak bakso / sate khas Indonesia + uap tipis naik
	for gx_v in [160.0, 540.0, 995.0]:
		var gx: float = float(gx_v)
		if gerobak != null:
			draw_texture(gerobak, Vector2(gx, floor_y - 42.0))
		for s in 3:
			var sp := fposmod(_t * 0.7 + float(s) * 0.33 + gx * 0.01, 1.0)
			var sx: float = gx + 32.0 + sin(sp * 5.0 + gx) * 3.0
			var sy: float = floor_y - 42.0 - sp * 18.0
			draw_rect(Rect2(sx, sy, 3.0, 3.0), Color(0.95, 0.92, 0.88, (1.0 - sp) * 0.32))

	# Spanduk merah-emas melintang di atas (digantung dengan kabel dari tali lampion agar tidak melayang)
	for sx in [120.0, 690.0, 1020.0]:
		draw_line(Vector2(sx + 6.0, 80.0), Vector2(sx + 6.0, 116.0), Color(0.14, 0.10, 0.12, 0.85), 1.0)
		draw_line(Vector2(sx + 74.0, 80.0), Vector2(sx + 74.0, 116.0), Color(0.14, 0.10, 0.12, 0.85), 1.0)
		if spanduk != null:
			draw_texture(spanduk, Vector2(sx, 114.0))

	# Untaian kabel & lampion bergoyang sepanjang pasar malam
	for x in range(0, int(width), 56):
		var sag := 8.0
		draw_line(Vector2(x, 78.0), Vector2(x + 28.0, 78.0 + sag), Color(0.14, 0.10, 0.12, 0.82), 1.0)
		draw_line(Vector2(x + 28.0, 78.0 + sag), Vector2(x + 56.0, 78.0), Color(0.14, 0.10, 0.12, 0.82), 1.0)
		var sway := sin(_t * 2.2 + float(x) * 0.06) * 2.0
		var lx := float(x) + 28.0 + sway
		var ly := 84.0
		draw_circle(Vector2(lx, ly + 11.0), 16.0, Color(1.0, 0.48, 0.22, 0.11 + 0.03 * sin(_t * 4.0 + x)))
		if lampion != null:
			draw_texture(lampion, Vector2(lx - 9.0, ly))
		else:
			draw_circle(Vector2(lx, ly + 8.0), 5.0, Color("ff6a3a"))

func _draw_pabrik() -> void:
	var cerobong := _tex("cerobong")
	var kontainer := _tex("kontainer")
	var pipa := _tex("pipa")
	var crane := _tex("crane")

	# Rangka crane industri tinggi di latar
	for cx in [280.0, 820.0]:
		if crane != null:
			draw_texture(crane, Vector2(cx, 128.0))
			draw_texture(crane, Vector2(cx, 224.0))

	# Cerobong asap tinggi + kepulan asap piksel melayang
	for x_v in [92.0, 560.0, 1030.0]:
		var x: float = float(x_v)
		for i in 4:
			var k := fposmod(_t * 0.28 + float(i) * 0.25 + x * 0.005, 1.0)
			var px: float = x + 22.0 + k * 28.0
			var py: float = 174.0 - k * 56.0
			var r := 7.0 + k * 11.0
			draw_rect(Rect2(px - r, py - r * 0.6, r * 2.0, r * 1.2), Color(0.46, 0.45, 0.48, (1.0 - k) * 0.28))
		if cerobong != null:
			draw_texture(cerobong, Vector2(x, floor_y - 140.0))

	# Jalur pipa uap horizontal di ketinggian y=148 + semburan uap berkala
	if pipa != null:
		for px in range(0, int(width), 64):
			draw_texture(pipa, Vector2(px, 146.0))
	for vx in [224.0, 672.0, 992.0]:
		var burst := fposmod(_t * 0.65 + vx * 0.01, 1.0)
		if burst < 0.55:
			var bk := burst / 0.55
			draw_rect(Rect2(vx - 3.0 - bk * 4.0, 144.0 - bk * 22.0, 6.0 + bk * 8.0, 5.0 + bk * 5.0),
				Color(0.84, 0.88, 0.92, (1.0 - bk) * 0.34))

	# Kontainer baja berat di tepi halaman pabrik
	for kx in [175.0, 695.0, 1135.0]:
		if kontainer != null:
			draw_texture(kontainer, Vector2(kx, floor_y - 42.0))

func _draw_atap(acc: Color) -> void:
	var reklame := _tex("reklame")
	var antena := _tex("antena")
	var ac := _tex("ac_unit")
	var tangki := _tex("tangki")

	# Hamparan lampu gedung-gedung jauh di bawah atap
	for i in 56:
		var lx := fmod(float(i) * 97.0 + 18.0, width)
		var ly := 252.0 + float(i % 6) * 10.0
		var tw := 0.45 + 0.55 * sin(_t * 2.5 + float(i) * 1.3)
		var lc := Color(1.0, 0.86, 0.48, 0.42 * tw) if i % 3 != 0 else Color(0.45, 0.90, 1.0, 0.42 * tw)
		draw_rect(Rect2(lx, ly, 2.0, 2.0), lc)

	# Menara antena pemancar + lampu suar merah berkedip
	for ax in [186.0, 740.0, 1110.0]:
		if antena != null:
			draw_texture(antena, Vector2(ax, floor_y - 96.0))
		var pulse := 0.35 + 0.65 * absf(sin(_t * 3.6 + ax * 0.02))
		draw_circle(Vector2(ax + 14.0, floor_y - 93.0), 6.0, Color(1.0, 0.22, 0.26, 0.24 * pulse))

	# Tangki air atap & papan reklame neon raksasa (dengan rangka tiang baja menancap ke lantai atap!)
	for tx in [72.0, 960.0]:
		if tangki != null:
			draw_texture(tangki, Vector2(tx, floor_y - 52.0))
	for rx_v in [264.0, 810.0]:
		var rx: float = float(rx_v)
		# Tiang baja penopang reklame menancap penuh dari bawah kaki papan (y=172) sampai lantai atap (floor_y)
		var leg_l: float = rx + 18.0
		var leg_r: float = rx + 104.0
		var leg_top := 172.0
		var leg_h := floor_y - leg_top
		# Palang silang rangka besi (truss) antar kedua tiang
		var brace_col := Color(0.15, 0.19, 0.27, 0.92)
		var brace_hi := Color(0.27, 0.33, 0.44, 0.85)
		var y_step := leg_top + 10.0
		while y_step + 34.0 <= floor_y - 6.0:
			var y_next := y_step + 34.0
			draw_line(Vector2(leg_l + 6.0, y_step), Vector2(leg_r, y_next), brace_col, 2.0)
			draw_line(Vector2(leg_r, y_step), Vector2(leg_l + 6.0, y_next), brace_col, 2.0)
			draw_rect(Rect2(leg_l + 6.0, y_step, leg_r - (leg_l + 6.0), 3.0), Color("11151f"))
			draw_rect(Rect2(leg_l + 6.0, y_step + 1.0, leg_r - (leg_l + 6.0), 1.0), brace_hi)
			y_step = y_next
		# Dua tiang baja utama (lebar 7px sama persis dengan kaki reklame.png: x+18..24 & x+104..110)
		for leg_x in [leg_l, leg_r]:
			draw_rect(Rect2(leg_x, leg_top, 7.0, leg_h), Color("0e121a"))
			draw_rect(Rect2(leg_x + 1.0, leg_top, 5.0, leg_h), Color("343e52"))
			draw_rect(Rect2(leg_x + 1.0, leg_top, 1.0, leg_h), Color("586884"))
			draw_rect(Rect2(leg_x + 5.0, leg_top, 1.0, leg_h), Color("202736"))
			# Tapak beton/baja di lantai atap
			draw_rect(Rect2(leg_x - 3.0, floor_y - 8.0, 13.0, 8.0), Color("0e121a"))
			draw_rect(Rect2(leg_x - 2.0, floor_y - 7.0, 11.0, 6.0), Color("46536b"))
			draw_rect(Rect2(leg_x - 2.0, floor_y - 7.0, 11.0, 2.0), Color("6c7e9c"))
		var flick := 0.85 + 0.15 * sin(_t * 8.0 + rx)
		draw_rect(Rect2(rx - 4.0, 108.0, 136.0, 54.0), Color(acc.r, acc.g, acc.b, 0.08 * flick))
		if reklame != null:
			draw_texture(reklame, Vector2(rx, 110.0))

	# Unit AC atap
	for acx in [235.0, 625.0, 1180.0]:
		if ac != null:
			draw_texture(ac, Vector2(acx, floor_y - 28.0))

	# Tembok pembatas pinggir atap (parapet rendah)
	draw_rect(Rect2(0, floor_y - 6.0, width, 6.0), Color("2c3444"))
	draw_rect(Rect2(0, floor_y - 6.0, width, 2.0), Color("52627a"))

func _draw_markas() -> void:
	var dinding := _tex("panel_dinding")
	var monitor := _tex("monitor")
	var sirene := _tex("sirene")
	var pilar := _tex("pilar")

	# Dinding baja markas berjejer di latar (sisakan ceruk lapang x=752..908 khusus kedai pedagang x=824)
	if dinding != null:
		for x in [16.0, 144.0, 272.0, 400.0, 528.0, 640.0, 920.0, 1080.0]:
			draw_texture(dinding, Vector2(x, floor_y - 128.0))
	if pilar != null:
		for x in [114.0, 242.0, 370.0, 498.0, 626.0, 744.0, 902.0, 1054.0]:
			draw_texture(pilar, Vector2(x, floor_y - 128.0))

	# Layar monitor taktis terpasang rapi di tengah panel dinding + garis scan cyan berjalan
	for mx in [32.0, 288.0, 544.0, 936.0, 1096.0]:
		if monitor != null:
			draw_texture(monitor, Vector2(mx, 214.0))
		var sy := 220.0 + fmod(_t * 18.0 + mx * 0.1, 26.0)
		draw_rect(Rect2(mx + 6.0, sy, 52.0, 2.0), Color(0.42, 0.96, 0.88, 0.35))

	# Lampu sirene darurat merah terpasang rapi di atas pilar baja, berkedip bergantian + kerucut cahaya
	var siren_xs := [128.0, 384.0, 640.0, 916.0, 1068.0]
	for i in siren_xs.size():
		var sx: float = siren_xs[i]
		var on := int(_t * 2.6 + float(i)) % 2 == 0
		if on:
			draw_colored_polygon(PackedVector2Array([
				Vector2(sx, 190.0), Vector2(sx - 56.0, floor_y), Vector2(sx + 56.0, floor_y)
			]), Color(1.0, 0.16, 0.22, 0.085))
			draw_circle(Vector2(sx, 184.0), 14.0, Color(1.0, 0.18, 0.24, 0.28))
		if sirene != null:
			draw_texture(sirene, Vector2(sx - 12.0, 172.0))

func _draw_pedesaan() -> void:
	var rumah := _tex("rumah_desa")
	var pos := _tex("pos_ronda")
	var kelapa := _tex("pohon_kelapa")
	var jemuran := _tex("jemuran_sarung")
	# Pohon kelapa tinggi di tepi halaman desa (tempat buah kelapa jatuh!)
	for kx in [20.0, 292.0, 610.0, 945.0, 1185.0]:
		if kelapa != null:
			draw_texture(kelapa, Vector2(kx, floor_y - 126.0))
	# Rumah teras kayu khas kampung (hindari menimpa Merchant sisi kanan x=824)
	for rx in [105.0, 415.0, 1055.0]:
		draw_rect(Rect2(rx + 18.0, floor_y - 44.0, 80.0, 44.0), Color(1.0, 0.78, 0.34, 0.08))
		if rumah != null:
			draw_texture(rumah, Vector2(rx, floor_y - 78.0))
	# Pos Ronda dengan kentongan & lampu kuning hangat
	for px in [245.0, 935.0]:
		draw_circle(Vector2(px + 37.0, floor_y - 36.0), 26.0, Color(1.0, 0.80, 0.36, 0.10))
		if pos != null:
			draw_texture(pos, Vector2(px, floor_y - 62.0))
	# Jemuran sarung kotak-kotak & kaos putih Mbah Mulyono!
	for jx in [560.0, 985.0]:
		if jemuran != null:
			draw_texture(jemuran, Vector2(jx, floor_y - 42.0))
	# Pagar bambu rendah sepanjang latar
	for bx in range(0, int(width), 28):
		if bx >= 752 and bx <= 896:
			continue
		draw_rect(Rect2(bx, floor_y - 14.0, 4.0, 14.0), Color("584024"))
		draw_rect(Rect2(bx, floor_y - 10.0, 28.0, 2.0), Color("745632"))

func _draw_sarang() -> void:
	var pipa := _tex("pipa_asam")
	var kepompong := _tex("kepompong")
	var pilar := _tex("pilar_bata")
	for px in [30.0, 240.0, 560.0, 710.0, 1060.0]:
		if pilar != null:
			draw_texture(pilar, Vector2(px, floor_y - 120.0))

	# --- Jaringan pipa langit-langit gorong-gorong (parat sampai atas y=0 dengan banyak detail) ---
	var p_out := Color("0c0c14")
	var p_hi := Color("5c7660")
	var p_mid := Color("3a4c3e")
	var p_sh := Color("243128")
	var p_dark := Color("1a241e")
	var p_rust := Color("6e4228")

	# Balok langit-langit gelap di tepi paling atas (y=0..8)
	draw_rect(Rect2(0.0, 0.0, width, 8.0), Color("101714"))
	draw_rect(Rect2(0.0, 8.0, width, 2.0), Color("202c25"))

	# Pipa feeder vertikal latar tipis yang menancap langsung ke langit-langit y=0
	for fx in [54.0, 206.0, 428.0, 526.0, 774.0, 1028.0, 1222.0]:
		var fh := 68.0 if int(fx) % 2 == 0 else 50.0
		draw_rect(Rect2(fx, 0.0, 12.0, fh), p_out)
		draw_rect(Rect2(fx + 1.0, 0.0, 3.0, fh), p_mid)
		draw_rect(Rect2(fx + 4.0, 0.0, 7.0, fh), p_dark)
		# Sambungan cincin atas
		draw_rect(Rect2(fx - 2.0, 16.0, 16.0, 5.0), p_out)
		draw_rect(Rect2(fx - 1.0, 17.0, 14.0, 3.0), p_mid)
		# Siku belokan bawah menyambung ke pipa horizontal
		draw_rect(Rect2(fx - 2.0, fh - 6.0, 16.0, 7.0), p_out)
		draw_rect(Rect2(fx - 1.0, fh - 5.0, 14.0, 5.0), p_sh)

	# Lapisan 1 (belakang): pipa induk atas (y=12..25)
	draw_rect(Rect2(0.0, 12.0, width, 13.0), p_out)
	draw_rect(Rect2(0.0, 13.0, width, 3.0), p_mid)
	draw_rect(Rect2(0.0, 16.0, width, 6.0), p_sh)
	draw_rect(Rect2(0.0, 22.0, width, 2.0), p_dark)
	for jx in range(40, int(width), 108):
		draw_rect(Rect2(jx, 10.0, 8.0, 17.0), p_out)
		draw_rect(Rect2(jx + 1.0, 11.0, 6.0, 15.0), p_mid)
		draw_rect(Rect2(jx + 2.0, 13.0, 2.0, 2.0), p_hi)
		draw_rect(Rect2(jx + 2.0, 22.0, 2.0, 2.0), p_dark)

	# Lapisan 2 (utama): pipa gorong-gorong besar horizontal (y=32..50) + gantungan ke y=0 + katup & manometer
	for hx in range(88, int(width), 160):
		draw_rect(Rect2(hx, 0.0, 6.0, 34.0), p_out)
		draw_rect(Rect2(hx + 1.0, 0.0, 2.0, 34.0), p_mid)
		draw_rect(Rect2(hx + 3.0, 0.0, 2.0, 34.0), p_dark)
	draw_rect(Rect2(0.0, 32.0, width, 18.0), p_out)
	draw_rect(Rect2(0.0, 33.0, width, 4.0), p_hi)
	draw_rect(Rect2(0.0, 37.0, width, 8.0), p_mid)
	draw_rect(Rect2(0.0, 45.0, width, 4.0), p_sh)
	for jx in range(72, int(width), 128):
		# Sambungan flensa berbaut + karat halus
		draw_rect(Rect2(jx, 29.0, 11.0, 24.0), p_out)
		draw_rect(Rect2(jx + 1.0, 30.0, 9.0, 4.0), p_hi)
		draw_rect(Rect2(jx + 1.0, 34.0, 9.0, 14.0), p_mid)
		draw_rect(Rect2(jx + 1.0, 48.0, 9.0, 4.0), p_sh)
		draw_rect(Rect2(jx + 3.0, 31.0, 2.0, 2.0), p_rust)
		draw_rect(Rect2(jx + 6.0, 47.0, 2.0, 2.0), p_rust)
		# Roda katup merah karat / pengukur tekanan berselang-seling
		if (jx / 128) % 2 == 0:
			var vc := Vector2(jx + 5.0, 41.0)
			draw_circle(vc, 7.0, p_out)
			draw_circle(vc, 5.5, Color("8a3428"))
			draw_circle(vc, 3.0, p_mid)
			draw_line(vc + Vector2(-5.0, 0.0), vc + Vector2(5.0, 0.0), Color("b84c36"), 1.2)
			draw_line(vc + Vector2(0.0, -5.0), vc + Vector2(0.0, 5.0), Color("b84c36"), 1.2)
		else:
			# Manometer kecil di atas pipa
			draw_rect(Rect2(jx + 4.0, 24.0, 3.0, 6.0), p_out)
			draw_circle(Vector2(jx + 5.5, 22.0), 4.5, p_out)
			draw_circle(Vector2(jx + 5.5, 22.0), 3.2, Color("cad6c2"))
			draw_line(Vector2(jx + 5.5, 22.0), Vector2(jx + 7.5, 20.5), Color("b82a2a"), 1.0)

	# Lapisan 3 (bawah): pipa saluran asam kecil horizontal (y=58..67) + lumut asam menempel
	draw_rect(Rect2(0.0, 58.0, width, 9.0), p_out)
	draw_rect(Rect2(0.0, 59.0, width, 2.0), p_hi)
	draw_rect(Rect2(0.0, 61.0, width, 4.0), p_mid)
	draw_rect(Rect2(0.0, 65.0, width, 1.0), p_sh)
	for mx in range(36, int(width), 96):
		draw_rect(Rect2(mx, 56.0, 6.0, 13.0), p_out)
		draw_rect(Rect2(mx + 1.0, 57.0, 4.0, 11.0), p_mid)
		if (mx / 96) % 2 == 1:
			# Lumut/lelehan asam hijau tipis di bawah sambungan pipa kecil
			draw_rect(Rect2(mx + 1.0, 68.0, 4.0, 5.0), Color(0.55, 0.90, 0.24, 0.72))
			draw_rect(Rect2(mx + 2.0, 73.0, 2.0, 4.0), Color(0.72, 0.98, 0.36, 0.62))

	# --- Pipa asam vertikal utama: parat penuh dari langit-langit y=0, ujung lebih tinggi & variatif ---
	var acid_pipes := [
		[115.0, 36.0],
		[315.0, 54.0],
		[660.0, 30.0],
		[920.0, 50.0],
		[1145.0, 38.0],
	]
	for item in acid_pipes:
		var ax: float = float(item[0])
		var top_y: float = float(item[1])
		# Batang pipa vertikal penuh dari y=0 sampai menyatu mulus dengan sprite pipa_asam (x+13..x+35)
		var stem_h := top_y + 4.0
		draw_rect(Rect2(ax + 13.0, 0.0, 22.0, stem_h), p_out)
		draw_rect(Rect2(ax + 14.0, 0.0, 4.0, stem_h), p_hi)
		draw_rect(Rect2(ax + 18.0, 0.0, 16.0, stem_h), p_mid)
		if pipa != null:
			draw_texture(pipa, Vector2(ax, top_y))
		# Sambungan T-joint pada pipa utama (y=29..53) & cincin penguat pipa kecil (y=56..69) memeluk batang pipa
		draw_rect(Rect2(ax + 9.0, 29.0, 30.0, 24.0), p_out)
		draw_rect(Rect2(ax + 10.0, 30.0, 6.0, 22.0), p_hi)
		draw_rect(Rect2(ax + 16.0, 30.0, 22.0, 22.0), p_mid)
		draw_rect(Rect2(ax + 10.0, 48.0, 28.0, 4.0), p_sh)
		draw_rect(Rect2(ax + 10.0, 56.0, 28.0, 13.0), p_out)
		draw_rect(Rect2(ax + 11.0, 57.0, 5.0, 11.0), p_hi)
		draw_rect(Rect2(ax + 16.0, 57.0, 21.0, 11.0), p_mid)
		# Tetesan asam hijau menetes pelan tepat dari mulut pipa
		var nozzle_y := top_y + 84.0
		var dp := fposmod(_t * 0.58 + ax * 0.013, 1.0)
		var drop_y := nozzle_y + dp * (floor_y - nozzle_y - 4.0)
		draw_circle(Vector2(ax + 24.0, nozzle_y + 1.0), 4.0, Color(0.58, 0.94, 0.26, 0.22))
		draw_circle(Vector2(ax + 24.0, drop_y), 2.2, Color(0.62, 0.96, 0.28, 0.78 * (1.0 - dp * 0.35)))

	for kx in [155.0, 600.0, 920.0, 1110.0]:
		var glow := 0.10 + 0.05 * sin(_t * 3.2 + kx)
		draw_circle(Vector2(kx + 24.0, floor_y - 24.0), 26.0, Color(0.55, 0.92, 0.24, glow))
		if kepompong != null:
			draw_texture(kepompong, Vector2(kx, floor_y - 48.0))

func _draw_reruntuhan() -> void:
	var pilar := _tex("pilar_retak")
	var batu := _tex("batu_besar")
	var tiang := _tex("tiang_tambang")

	# --- Atap gua tambang kropos & retak di bagian atas (y=0..58) tempat batu & puing berjatuhan! ---
	var r_out := Color("120e0c")
	var r_dark := Color("241c16")
	var r_mid := Color("3b2f25")
	var r_hi := Color("59483a")

	# Lapisan atap batu bergerigi kropos cukup turun ke bawah (y=52..96) agar jelas terlihat di bawah HUD atas!
	var ceil_pts := PackedVector2Array([Vector2(0.0, 0.0)])
	var x_step := 0.0
	var idx := 0
	while x_step <= width + 24.0:
		var depth := 52.0 + fmod(float(idx * 37 + 13), 26.0)
		if idx % 5 == 2:
			depth += 20.0   # stalaktit / bongkahan batu menggantung
		elif idx % 4 == 0:
			depth += 10.0
		ceil_pts.append(Vector2(x_step, depth))
		x_step += 28.0
		idx += 1
	ceil_pts.append(Vector2(width + 24.0, 0.0))
	draw_colored_polygon(ceil_pts, r_dark)
	# Lapisan pinggiran batu yang lebih gelap & retak di tepi bawah atap
	for i in range(1, ceil_pts.size() - 2):
		var a: Vector2 = ceil_pts[i]
		var b: Vector2 = ceil_pts[i + 1]
		draw_line(a, b, r_out, 2.8)
		draw_line(a + Vector2(0.0, -5.0), b + Vector2(0.0, -5.0), r_mid, 3.5)
		draw_line(a + Vector2(0.0, -12.0), b + Vector2(0.0, -12.0), Color(r_hi, 0.45), 2.0)
		if i % 3 == 0:
			# Retakan zig-zag di atap kropos
			var mid_x := (a.x + b.x) * 0.5
			var mid_y := minf(a.y, b.y)
			draw_line(Vector2(mid_x, mid_y - 24.0), Vector2(mid_x - 5.0, mid_y - 12.0), r_out, 1.8)
			draw_line(Vector2(mid_x - 5.0, mid_y - 12.0), Vector2(mid_x + 3.0, mid_y - 2.0), r_out, 1.8)
		if i % 4 == 1:
			# Kerikil & debu halus berjatuhan pelan dari retakan atap kropos
			var dp := fposmod(_t * 0.42 + float(i) * 0.27, 1.0)
			var dy := a.y + dp * 95.0
			draw_rect(Rect2(a.x + sin(dp * 6.0 + float(i)) * 2.0, dy, 2.2, 2.2), Color(r_hi, 0.72 * (1.0 - dp)))

	# Properti dasar lantai tambang (hindari menutupi Merchant sisi kanan x=752..896)
	for px in [56.0, 295.0, 585.0, 930.0, 1145.0]:
		if pilar != null:
			draw_texture(pilar, Vector2(px, floor_y - 112.0))
	for tx in [145.0, 655.0, 1015.0]:
		draw_circle(Vector2(tx + 37.0, floor_y - 80.0), 26.0, Color(1.0, 0.76, 0.34, 0.11))
		if tiang != null:
			draw_texture(tiang, Vector2(tx, floor_y - 112.0))
	for bx in [100.0, 600.0, 960.0, 1170.0]:
		if batu != null:
			draw_texture(batu, Vector2(bx, floor_y - 46.0))

func _draw_katedral() -> void:
	var kaca := _tex("kaca_patri")
	var pilar := _tex("pilar_gotik")
	var lilin := _tex("tempat_lilin")
	for kx in [76.0, 260.0, 588.0, 780.0, 972.0, 1148.0]:
		draw_rect(Rect2(kx + 8.0, 150.0, 48.0, 110.0), Color(0.88, 0.24, 0.36, 0.09))
		if kaca != null:
			draw_texture(kaca, Vector2(kx, floor_y - 150.0))
	for px in [28.0, 210.0, 355.0, 540.0, 730.0, 922.0, 1106.0]:
		if pilar != null:
			draw_texture(pilar, Vector2(px, floor_y - 128.0))
	for lx in [164.0, 682.0, 876.0, 1064.0]:
		var fl := 0.12 + 0.04 * sin(_t * 9.0 + lx)
		draw_circle(Vector2(lx + 14.0, floor_y - 44.0), 18.0, Color(1.0, 0.72, 0.28, fl))
		if lilin != null:
			draw_texture(lilin, Vector2(lx, floor_y - 52.0))

func _draw_benteng() -> void:
	var menara := _tex("menara_jaga")
	var gerbang := _tex("gerbang_besi")
	var kawat := _tex("kawat_duri")
	for mx in [48.0, 560.0, 1090.0]:
		if menara != null:
			draw_texture(menara, Vector2(mx, floor_y - 124.0))
	for gx in [215.0, 445.0, 985.0]:
		if gerbang != null:
			draw_texture(gerbang, Vector2(gx, floor_y - 74.0))
	if kawat != null:
		for kx in range(0, int(width), 64):
			if kx >= 752 and kx <= 896:
				continue
			draw_texture(kawat, Vector2(kx, floor_y - 20.0))

func _draw_menara() -> void:
	var parabola := _tex("parabola")
	var radar := _tex("tiang_radar")
	var surya := _tex("panel_surya")
	for rx in [62.0, 324.0, 645.0, 960.0, 1188.0]:
		if radar != null:
			draw_texture(radar, Vector2(rx, floor_y - 116.0))
		var pulse := 0.4 + 0.6 * absf(sin(_t * 3.4 + rx * 0.03))
		draw_circle(Vector2(rx + 17.0, floor_y - 106.0), 8.0, Color(0.36, 0.92, 1.0, 0.25 * pulse))
	for px in [165.0, 760.0, 1060.0]:
		if parabola != null:
			draw_texture(parabola, Vector2(px, floor_y - 86.0))
	for sx in [242.0, 558.0, 862.0]:
		if surya != null:
			draw_texture(surya, Vector2(sx, floor_y - 44.0))

func _draw_lab() -> void:
	var cermin := _tex("panel_cermin")
	var tabung := _tex("tabung_lab")
	var konsol := _tex("konsol_lab")
	for cx in [44.0, 224.0, 575.0, 765.0, 955.0, 1140.0]:
		draw_rect(Rect2(cx, floor_y - 106.0, 64.0, 104.0), Color(0.72, 0.42, 1.0, 0.08))
		if cermin != null:
			draw_texture(cermin, Vector2(cx, floor_y - 104.0))
	for tx in [145.0, 678.0, 868.0, 1058.0]:
		var gl := 0.12 + 0.05 * sin(_t * 3.8 + tx)
		draw_circle(Vector2(tx + 20.0, floor_y - 44.0), 24.0, Color(0.38, 0.88, 1.0, gl))
		if tabung != null:
			draw_texture(tabung, Vector2(tx, floor_y - 86.0))
	for kx in [302.0, 608.0, 998.0]:
		if konsol != null:
			draw_texture(konsol, Vector2(kx, floor_y - 38.0))
