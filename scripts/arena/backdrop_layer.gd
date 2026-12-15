extends Node2D
## Latar parallax kota besar malam hari berlapis dengan efek kedalaman atmosfer & badai petir:
## - sky         (0.00): langit malam badai, bulan berawan, awan bergerak, kilatan petir bercabang
## - far_skyline (0.10): gedung pencakar langit metropolitan jauh, antena suar merah, kabut jarak jauh
## - mid_city    (0.26): blok gedung kota, papan neon bercahaya, jalan layang & lampu mobil melintas
## - near_city   (0.48): fasad gang kota, tangga darurat, tiang kabel, kabut rendah & lapisan hujan jauh

var kind := "sky"
var lightning_flash := 0.0
var lightning_bolt: Array = []   # Array of [Vector2, Vector2, float_width]
var day_k := 0.0                 # 0 = malam, 1 = siang (di-lerp halus dari atmosphere.gd)
var target_day_k := 0.0
var morning_k := 0.0             # 0..1 cahaya pagi segar (matahari terbit di timur)
var target_morning_k := 0.0
var dusk_k := 0.0                # 0..1 cahaya sore/senja (matahari terbenam di barat)
var target_dusk_k := 0.0
var rain_k := 0.0                # 0..1 intensitas hujan latar (halus)
var target_rain_k := 0.0
var fog_k := 0.0                 # 0..1 kabut cuaca
var target_fog_k := 0.0
var area_sky := Color("1a1f33")  # warna langit khas area
var area_id := "kota"
var _t := 0.0

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4821
	match kind:
		"sky":
			_draw_sky()
		"far_skyline":
			_draw_far_skyline(rng)
		"mid_city":
			_draw_mid_city(rng)
		"near_city":
			_draw_near_city(rng)

## Faktor sore/senja, pagi, & siang penuh (langsung dari target waktu berurutan yang di-lerp mulus).
func _dusk_k() -> float:
	return clampf(dusk_k, 0.0, 1.0)

func _morning_k() -> float:
	return clampf(morning_k, 0.0, 1.0)

func _sun_k() -> float:
	return clampf(day_k * (1.0 - dusk_k * 0.85) * (1.0 - morning_k * 0.75), 0.0, 1.0)

func _tint_bldg(night_col: Color) -> Color:
	var dk := _dusk_k()
	var sk := _sun_k()
	var area_tint := Color.WHITE
	match area_id:
		"pasar": area_tint = Color(1.12, 0.94, 0.98)
		"pabrik": area_tint = Color(1.08, 1.00, 0.90)
		"atap": area_tint = Color(0.92, 1.04, 1.15)
		"markas": area_tint = Color(1.16, 0.86, 0.92)
		"sarang": area_tint = Color(0.84, 1.12, 0.86)
		"reruntuhan": area_tint = Color(1.18, 1.02, 0.84)
		"katedral": area_tint = Color(1.04, 0.90, 1.14)
		"benteng": area_tint = Color(1.12, 1.04, 0.92)
		"menara": area_tint = Color(0.86, 1.02, 1.20)
		"lab": area_tint = Color(0.98, 0.92, 1.22)
		"pedesaan": area_tint = Color(0.88, 1.12, 0.86)
	var base := night_col * area_tint
	if dk > 0.01:
		base = base.lerp(Color("3b2236") * area_tint, dk * 0.65)
	if sk > 0.01:
		base = base.lerp(Color("4c617c") * area_tint, sk * 0.72)
	return base

func _draw_sky() -> void:
	var lf := clampf(lightning_flash, 0.0, 1.0)
	var dk := _dusk_k()
	var sk := _sun_k()

	# Palet langit malam khas per area
	var n_top := Color("050710")
	var n_mid := Color("10152a")
	var n_hor := Color("241f3b")
	match area_id:
		"pasar":
			n_top = Color("12081a"); n_mid = Color("261430"); n_hor = Color("4a2434")
		"pabrik":
			n_top = Color("100e0d"); n_mid = Color("221c18"); n_hor = Color("422c1e")
		"atap":
			n_top = Color("040a18"); n_mid = Color("0e1e38"); n_hor = Color("1e3858")
		"markas":
			n_top = Color("120408"); n_mid = Color("260c14"); n_hor = Color("48141c")
		"sarang":
			n_top = Color("060e0a"); n_mid = Color("102218"); n_hor = Color("1f3c26")
		"reruntuhan":
			n_top = Color("140e0a"); n_mid = Color("2a1f16"); n_hor = Color("4c3624")
		"katedral":
			n_top = Color("0a0616"); n_mid = Color("1c1230"); n_hor = Color("3a1a32")
		"benteng":
			n_top = Color("0e0c0c"); n_mid = Color("221c18"); n_hor = Color("443222")
		"menara":
			n_top = Color("030816"); n_mid = Color("0c1c3a"); n_hor = Color("1c3a62")
		"lab":
			n_top = Color("09071a"); n_mid = Color("181438"); n_hor = Color("30225a")
		"pedesaan":
			n_top = Color("08121e"); n_mid = Color("142838"); n_hor = Color("2c4448")

	# Palet senja & siang
	var d_top := Color("241942"); var d_mid := Color("943a4c"); var d_hor := Color("f29d4b")
	var s_top := Color("2e6bb0"); var s_mid := Color("5b9cd4"); var s_hor := Color("b4d8f2")
	if area_id == "pabrik" or area_id == "reruntuhan":
		s_top = Color("5a6e7c"); s_mid = Color("8c9494"); s_hor = Color("d4c0a4")
	elif area_id == "markas":
		s_top = Color("3c3a4c"); s_mid = Color("6b5460"); s_hor = Color("a67474")
	elif area_id == "sarang":
		s_top = Color("244032"); s_mid = Color("3a5e44"); s_hor = Color("6e8c66")
	elif area_id == "pedesaan":
		d_top = Color("2a264e"); d_mid = Color("a64e52"); d_hor = Color("f6b25e")
		s_top = Color("327ac8"); s_mid = Color("6cb4e8"); s_hor = Color("d4ecfa")

	var c_top := n_top.lerp(d_top, dk).lerp(s_top, sk)
	var c_mid := n_mid.lerp(d_mid, dk).lerp(s_mid, sk)
	var c_hor := n_hor.lerp(d_hor, dk).lerp(s_hor, sk)
	var mk := _morning_k()
	if mk > 0.02:
		# Langit pagi cerah segar (biru lembut atas + keemasan hangat di cakrawala!)
		c_top = c_top.lerp(Color("3c78b8"), mk * 0.88)
		c_mid = c_mid.lerp(Color("82bce2"), mk * 0.88)
		c_hor = c_hor.lerp(Color("f7d49c"), mk * 0.92)
	var overcast := clampf(fog_k * 0.75 + rain_k * 0.45, 0.0, 1.0)
	if overcast > 0.02:
		var fc := Color("627080") if day_k > 0.35 else Color("242e3e")
		c_top = c_top.lerp(fc, overcast * 0.38)
		c_mid = c_mid.lerp(fc, overcast * 0.44)
		c_hor = c_hor.lerp(fc.lightened(0.10), overcast * 0.48)

	for i in 24:
		var t := float(i) / 23.0
		var c: Color = c_top.lerp(c_mid, t / 0.55) if t < 0.55 else c_mid.lerp(c_hor, (t - 0.55) / 0.45)
		if lf > 0.01:
			c = c.lerp(Color("6c8ecc"), lf * (0.48 - 0.16 * t))
		draw_rect(Rect2(0, i * 15, 700, 16), c)

	# Bintang malam (memudar mulus sesuai day_k)
	if day_k < 0.35 and area_id in ["atap", "kota", "pasar", "pedesaan", "menara", "katedral", "lab"]:
		var st_a := clampf((0.35 - day_k) / 0.35, 0.0, 1.0) * (0.72 if area_id in ["atap", "menara", "pedesaan"] else 0.40) * (1.0 - fog_k * 0.55)
		for i in 30:
			var sx := fmod(float(i) * 73.0 + 19.0, 680.0)
			var sy := 10.0 + fmod(float(i) * 41.0, 110.0)
			var tw := 0.5 + 0.5 * sin(_t * 2.2 + float(i))
			draw_rect(Rect2(sx, sy, 2.0 if i % 5 == 0 else 1.0, 2.0 if i % 5 == 0 else 1.0), Color(0.92, 0.95, 1.0, st_a * tw))

	# Matahari Pagi (timur), Siang (tinggi), Sore (barat rendah), dan Bulan Malam — semua memudar halus!
	var clear_sky := 1.0 - clampf(rain_k * 0.55 + fog_k * 0.35, 0.0, 0.75)
	if mk > 0.05:
		var ep := Vector2(165, 138)
		draw_circle(ep, 62.0, Color(1.0, 0.86, 0.52, 0.16 * mk * clear_sky))
		draw_circle(ep, 32.0, Color(1.0, 0.90, 0.62, 0.30 * mk * clear_sky))
		draw_circle(ep, 17.0, Color(1.0, 0.95, 0.78, mk * clear_sky))
	if sk > 0.05:
		var sp := Vector2(360, 56)
		draw_circle(sp, 58.0, Color(1.0, 0.96, 0.78, 0.14 * sk * clear_sky))
		draw_circle(sp, 30.0, Color(1.0, 0.97, 0.84, 0.28 * sk * clear_sky))
		draw_circle(sp, 16.0, Color(1.0, 0.97, 0.86, sk * clear_sky))
	if dk > 0.05:
		var dp := Vector2(520, 178)
		draw_circle(dp, 68.0, Color(1.0, 0.56, 0.24, 0.18 * dk * clear_sky))
		draw_circle(dp, 38.0, Color(1.0, 0.72, 0.34, 0.32 * dk * clear_sky))
		draw_circle(dp, 20.0, Color(1.0, 0.82, 0.49, dk * clear_sky))
	var moon_a := clampf((0.40 - day_k) / 0.40, 0.0, 1.0) * clear_sky
	if moon_a > 0.05:
		var mp := Vector2(525, 56)
		var m_col := Color("f0c4c8") if area_id in ["markas", "katedral"] else Color("dce4f2")
		draw_circle(mp, 52.0, Color(m_col.r, m_col.g, m_col.b, (0.06 + 0.05 * lf) * moon_a))
		draw_circle(mp, 32.0, Color(m_col.r, m_col.g, m_col.b, 0.10 * moon_a))
		draw_circle(mp, 15.0, Color(m_col.r, m_col.g, m_col.b, moon_a))
		draw_circle(mp + Vector2(-4, -3), 3.5, Color(m_col.darkened(0.14), moon_a))
		draw_circle(mp + Vector2(5, 4), 4.5, Color(m_col.darkened(0.18), moon_a))

	# Lapisan awan (putih cerah siang, jingga hangat senja, gelap badai malam)
	for i in 7:
		var spd := 3.2 + float(i % 3) * 1.4
		var cx := fmod(_t * spd + i * 128.0, 860.0) - 130.0
		var cy := 22.0 + float(i) * 16.0
		var cw := 115.0 + float(i % 4) * 26.0
		var cloud_dark := Color(0.08, 0.10, 0.17, 0.68).lerp(Color(0.42, 0.22, 0.30, 0.65), dk).lerp(Color(0.86, 0.91, 0.97, 0.72), sk)
		var cloud_rim := Color(0.18, 0.22, 0.34, 0.42).lerp(Color(1.0, 0.68, 0.38, 0.68), dk).lerp(Color(1.0, 1.0, 1.0, 0.85), sk)
		if lf > 0.01:
			cloud_dark = cloud_dark.lerp(Color(0.35, 0.46, 0.68, 0.72), lf * 0.6)
			cloud_rim = cloud_rim.lerp(Color(0.72, 0.85, 1.0, 0.78), lf * 0.85)
		draw_rect(Rect2(cx, cy, cw, 11.0), cloud_dark)
		draw_rect(Rect2(cx + 18.0, cy - 6.0, cw * 0.62, 7.0), cloud_dark)
		draw_rect(Rect2(cx + 10.0, cy + 9.0, cw * 0.82, 3.0), cloud_rim)

	# Lampu sorot berayun di langit khusus area Markas Pusat & Benteng Penjara
	if area_id in ["markas", "benteng"]:
		var scol := Color(1.0, 0.82, 0.38, 0.08 * (1.0 - sk * 0.5)) if area_id == "benteng" else Color(1.0, 0.24, 0.30, 0.075 * (1.0 - sk * 0.5))
		for si in 2:
			var bx := 150.0 + float(si) * 340.0
			var sway := sin(_t * (0.9 + float(si) * 0.35) + float(si) * 2.0) * 140.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(bx - 10.0, 360.0), Vector2(bx + 10.0, 360.0),
				Vector2(bx + sway + 34.0, 0.0), Vector2(bx + sway - 34.0, 0.0)
			]), scol)

	# Sambaran petir bercabang di langit malam badai
	if lf > 0.04 and not lightning_bolt.is_empty():
		var bolt_a := clampf(lf * 1.4, 0.0, 1.0)
		for seg in lightning_bolt:
			var a: Vector2 = seg[0]
			var b: Vector2 = seg[1]
			var w: float = float(seg[2])
			draw_line(a, b, Color(0.42, 0.72, 1.0, 0.38 * bolt_a), w + 5.0)
			draw_line(a, b, Color(0.74, 0.90, 1.0, 0.78 * bolt_a), w + 2.0)
			draw_line(a, b, Color(0.96, 0.99, 1.0, bolt_a), maxf(w, 1.0))

func _draw_far_skyline(rng: RandomNumberGenerator) -> void:
	var lf := clampf(lightning_flash, 0.0, 1.0)
	if area_id == "pedesaan":
		_draw_far_pedesaan(lf)
		return
	if area_id == "reruntuhan":
		_draw_far_reruntuhan(lf)
		return
	if area_id == "katedral":
		_draw_far_katedral(lf)
		return
	if area_id == "sarang":
		_draw_far_sarang(lf)
		return
	if area_id == "menara":
		_draw_far_menara(lf)
		return
	var base_col := _tint_bldg(Color("0d1222")).lerp(Color("1e2c4c"), lf * 0.55)
	var rim_col := _tint_bldg(Color("1c2642")).lightened(0.18).lerp(Color("82a9e8"), lf * 0.8)
	# Bianglala khas Pasar Malam berputar pelan di cakrawala jauh!
	if area_id == "pasar":
		var fc := Vector2(460.0, 178.0)
		var fr := 62.0
		var wcol := Color("ff8c42").lerp(Color("ffd36b"), 0.4)
		draw_line(fc, Vector2(fc.x - 32.0, 326.0), base_col.darkened(0.2), 4.0)
		draw_line(fc, Vector2(fc.x + 32.0, 326.0), base_col.darkened(0.2), 4.0)
		draw_arc(fc, fr, 0.0, TAU, 24, Color(wcol.r, wcol.g, wcol.b, 0.55), 2.0)
		draw_arc(fc, fr * 0.55, 0.0, TAU, 16, Color(wcol.r, wcol.g, wcol.b, 0.35), 1.0)
		for sp in 10:
			var ang := _t * 0.25 + float(sp) * TAU / 10.0
			var tip := fc + Vector2.from_angle(ang) * fr
			draw_line(fc, tip, Color(wcol.r, wcol.g, wcol.b, 0.30), 1.0)
			draw_rect(Rect2(tip.x - 4.0, tip.y - 2.0, 8.0, 6.0), Color("ff5c5c") if sp % 2 == 0 else Color("ffd36b"))
	var bx := -30.0
	while bx < 980.0:
		var bw := rng.randf_range(34.0, 68.0)
		var bh := rng.randf_range(80.0, 155.0) if area_id == "atap" else rng.randf_range(120.0, 248.0)
		if area_id == "pasar":
			bh *= 0.65
		var top := 326.0 - bh
		# Badan pencakar langit jauh
		draw_rect(Rect2(bx, top, bw, bh), base_col)
		draw_rect(Rect2(bx, top, bw, 2.0), rim_col)
		draw_rect(Rect2(bx, top, 2.0, bh), rim_col * Color(1, 1, 1, 0.35))

		# Variasi mahkota gedung (bertingkat / miring / menara antena)
		var crown := rng.randi() % 3
		if crown == 0 and bw >= 44.0:
			var cw := bw * 0.56
			var cx := bx + (bw - cw) * 0.5
			draw_rect(Rect2(cx, top - 22.0, cw, 22.0), base_col)
			draw_rect(Rect2(cx, top - 22.0, cw, 2.0), rim_col)
			# Antena + lampu suar pesawat merah berkedip
			var sx := cx + cw * 0.5
			draw_rect(Rect2(sx - 1.0, top - 50.0, 2.0, 28.0), rim_col)
			if int(_t * 1.8 + bx * 0.03) % 2 == 0:
				draw_circle(Vector2(sx, top - 51.0), 3.5, Color(1.0, 0.22, 0.28, 0.32))
				draw_rect(Rect2(sx - 1.0, top - 52.0, 2.0, 2.0), Color("ff4754"))
		elif crown == 1:
			draw_colored_polygon(PackedVector2Array([
				Vector2(bx, top), Vector2(bx + bw, top - 16.0), Vector2(bx + bw, top)
			]), base_col)

		# Kisi jendela kantor berkilau samar (biru dingin & kuning hangat)
		var cols := int((bw - 10.0) / 7.0)
		var rows := int((bh - 30.0) / 10.0)
		for r in rows:
			var lit_row := rng.randf() < 0.32
			for ci in cols:
				if (lit_row and rng.randf() < 0.55) or rng.randf() < 0.10:
					var wx := bx + 5.0 + ci * 7.0
					var wy := top + 8.0 + r * 10.0
					var wc := Color("567ca8") if (r + ci) % 3 != 0 else Color("a8804a")
					draw_rect(Rect2(wx, wy, 3.0, 4.0), Color(wc.r, wc.g, wc.b, 0.55))
		bx += bw + rng.randf_range(-6.0, 10.0)

	# Kabut kedalaman atmosfer memisahkan pencakar langit jauh dari kota tengah
	draw_rect(Rect2(-40, 215, 1060, 115), Color(0.11, 0.14, 0.25, 0.36))
	draw_rect(Rect2(-40, 265, 1060, 65), Color(0.14, 0.17, 0.30, 0.34))

func _draw_mid_city(rng: RandomNumberGenerator) -> void:
	var lf := clampf(lightning_flash, 0.0, 1.0)
	if area_id == "pedesaan":
		_draw_mid_pedesaan(lf)
		return
	if area_id == "sarang":
		_draw_mid_sarang(lf)
		return
	if area_id == "reruntuhan":
		_draw_mid_reruntuhan(lf)
		return
	if area_id == "katedral":
		_draw_mid_katedral(lf)
		return
	if area_id == "benteng":
		_draw_mid_benteng(lf)
		return
	if area_id == "menara":
		_draw_mid_menara(lf)
		return
	if area_id == "lab":
		_draw_mid_lab(lf)
		return
	var bldg_col := _tint_bldg(Color("121626")).lerp(Color("222d48"), lf * 0.42)
	var edge_col := _tint_bldg(Color("232c45")).lightened(0.15).lerp(Color("789cd6"), lf * 0.65)
	var neon_palette := [Color("45e2ff"), Color("ff4a8d"), Color("ffb347"), Color("7dff9b")]
	if area_id == "pasar":
		neon_palette = [Color("ff6a3a"), Color("ffd36b"), Color("ff4a6a"), Color("ffb84d")]
	elif area_id == "pabrik":
		neon_palette = [Color("ffa030"), Color("ff6824"), Color("ffd36b"), Color("8fd13a")]
	elif area_id == "markas":
		neon_palette = [Color("ff3a4a"), Color("ff6874"), Color("ffd36b"), Color("6ee8ff")]

	var x := -24.0
	var idx := 0
	while x < 1220.0:
		var w := rng.randf_range(52.0, 96.0)
		var h := rng.randf_range(95.0, 188.0)
		var top := 326.0 - h
		draw_rect(Rect2(x, top, w, h), bldg_col)
		draw_rect(Rect2(x, top, w, 2.0), edge_col)
		draw_rect(Rect2(x + w - 2.0, top, 2.0, h), Color(0.05, 0.06, 0.11, 0.6))

		# Detail atap kota: tangki air / unit AC / papan iklan
		var roof_prop := rng.randi() % 3
		if roof_prop == 0:
			var tx := x + 12.0
			draw_rect(Rect2(tx, top - 14.0, 12.0, 9.0), Color("191e30"))
			draw_colored_polygon(PackedVector2Array([
				Vector2(tx - 1, top - 14), Vector2(tx + 6, top - 19), Vector2(tx + 13, top - 14)
			]), Color("191e30"))
			draw_line(Vector2(tx + 2, top - 5), Vector2(tx + 1, top), Color("191e30"), 1.5)
			draw_line(Vector2(tx + 10, top - 5), Vector2(tx + 11, top), Color("191e30"), 1.5)
		elif roof_prop == 1:
			draw_rect(Rect2(x + 8.0, top - 6.0, 14.0, 6.0), Color("1a2033"))
			draw_rect(Rect2(x + 26.0, top - 4.0, 10.0, 4.0), Color("1a2033"))

		# Jendela apartemen & kantor kota
		var cols := int((w - 14.0) / 10.0)
		var rows := int((h - 46.0) / 14.0)
		for r in rows:
			for ci in cols:
				var roll := rng.randf()
				if roll < 0.27:
					var wx := x + 7.0 + ci * 10.0
					var wy := top + 12.0 + r * 14.0
					var wc := Color("b88246") if roll < 0.16 else (Color("5689b8") if roll < 0.23 else Color("68495c"))
					draw_rect(Rect2(wx, wy, 5.0, 7.0), wc)
					draw_rect(Rect2(wx + 1.0, wy + 1.0, 3.0, 2.0), wc.lightened(0.32))

		# Papan neon bercahaya di dinding gedung kota (berkedip halus)
		if idx % 2 == 0 and h > 115.0:
			var ncol: Color = neon_palette[idx % neon_palette.size()]
			var flick := 1.0 if (sin(_t * (6.0 + idx) + idx * 2.1) > -0.82) else 0.35
			var nx := x + (w - 10.0 if idx % 4 == 0 else 4.0)
			var ny := top + 24.0
			if idx % 4 == 0:
				# Neon vertikal khas kota besar malam hari
				draw_rect(Rect2(nx - 4, ny - 4, 15, 36), Color(ncol.r, ncol.g, ncol.b, 0.12 * flick))
				draw_rect(Rect2(nx, ny, 7, 28), Color("0e111c"))
				draw_rect(Rect2(nx, ny, 7, 28), Color(ncol.r, ncol.g, ncol.b, 0.85 * flick), false, 1.0)
				for gy in range(4, 24, 6):
					draw_rect(Rect2(nx + 2, ny + gy, 3, 2), Color(ncol.r, ncol.g, ncol.b, 0.9 * flick))
			else:
				# Neon horizontal di atas gedung
				draw_rect(Rect2(nx - 3, top - 16, 34, 14), Color(ncol.r, ncol.g, ncol.b, 0.12 * flick))
				draw_rect(Rect2(nx, top - 13, 28, 9), Color("0e111c"))
				draw_rect(Rect2(nx, top - 13, 28, 9), Color(ncol.r, ncol.g, ncol.b, 0.85 * flick), false, 1.0)
				draw_rect(Rect2(nx + 3, top - 10, 22, 3), Color(ncol.r, ncol.g, ncol.b, 0.85 * flick))

		x += w + rng.randf_range(-4.0, 14.0)
		idx += 1

	# Jalan layang metropolitan di jarak menengah + kilatan lampu mobil melintas!
	var oy := 262.0
	for px in range(40, 1240, 150):
		draw_rect(Rect2(px, oy + 10.0, 14.0, 66.0), Color("0d101b"))
		draw_rect(Rect2(px, oy + 10.0, 2.0, 66.0), Color("1b2236"))
	draw_rect(Rect2(-20, oy, 1280, 11.0), Color("111523"))
	draw_rect(Rect2(-20, oy, 1280, 2.0), Color("242d47"))
	# Lampu kendaraan jauh (putih melaju ke kanan, merah melaju ke kiri)
	for ci in 6:
		var vx := fmod(_t * (68.0 + ci * 11.0) + ci * 215.0, 1260.0)
		draw_rect(Rect2(vx - 10.0, oy - 2.0, 10.0, 2.0), Color(0.95, 0.92, 0.72, 0.45))
		draw_rect(Rect2(vx, oy - 2.0, 3.0, 2.0), Color("fff6d4"))
		var rx := 1260.0 - fmod(_t * (54.0 + ci * 9.0) + ci * 190.0, 1260.0)
		draw_rect(Rect2(rx + 3.0, oy - 3.0, 12.0, 2.0), Color(1.0, 0.22, 0.25, 0.42))
		draw_rect(Rect2(rx, oy - 3.0, 3.0, 2.0), Color("ff3b48"))

	# Kabut kedalaman antara kota tengah & jalanan dekat
	draw_rect(Rect2(-30, 272, 1300, 60), Color(0.11, 0.14, 0.24, 0.44))

func _draw_near_city(rng: RandomNumberGenerator) -> void:
	var lf := clampf(lightning_flash, 0.0, 1.0)
	var wall_base := _tint_bldg(Color("0c0f1a"))
	var rim_base := _tint_bldg(Color("1e253b")).lightened(0.12)
	if area_id in ["atap", "markas", "pedesaan", "sarang", "reruntuhan", "katedral", "benteng", "menara", "lab"]:
		# Map-map ini menggambar latar dekat & properti khasnya sendiri di area_props.gd
		if rain_k > 0.02:
			for ri in 90:
				var rx := fmod(rng.randf_range(0.0, 1680.0) - _t * 62.0, 1680.0)
				if rx < 0.0:
					rx += 1680.0
				var ry := fmod(rng.randf_range(0.0, 326.0) + _t * 270.0, 326.0)
				draw_line(Vector2(rx, ry), Vector2(rx - 3.5, ry + 13.0), Color(0.68, 0.80, 0.96, (0.18 + 0.14 * lf) * rain_k), 1.0)
		return
	# Bangunan ruko/gudang pinggir jalan gelap + tangga darurat besi
	var x := -16.0
	while x < 1680.0:
		var w := rng.randf_range(76.0, 130.0)
		var h := rng.randf_range(64.0, 118.0)
		var top := 326.0 - h
		var wall := wall_base.lerp(Color("192136"), lf * 0.35)
		draw_rect(Rect2(x, top, w, h), wall)
		draw_rect(Rect2(x, top, w, 2.0), rim_base.lerp(Color("5d7db3"), lf * 0.5))
		# Kanopi & jendela etalase redup
		if rng.randf() < 0.65:
			draw_rect(Rect2(x + 10.0, top + 14.0, 18.0, 12.0), Color("171e30"))
			draw_rect(Rect2(x + 12.0, top + 16.0, 14.0, 8.0), Color(0.32, 0.48, 0.68, 0.22))
		if rng.randf() < 0.55:
			# Tangga darurat zig-zag di dinding samping
			var fx := x + w - 22.0
			draw_rect(Rect2(fx, top + 20.0, 18.0, 2.0), Color("1a2033"))
			draw_rect(Rect2(fx, top + 44.0, 18.0, 2.0), Color("1a2033"))
			draw_line(Vector2(fx + 2, top + 22), Vector2(fx + 16, top + 44), Color("1a2033"), 1.5)
		x += w + rng.randf_range(18.0, 48.0)

	# Tiang kabel utilitas & kabel listrik menggantung melengkung sepanjang jalan
	var poles: Array[float] = []
	for px in range(60, 1680, 210):
		poles.append(float(px))
		draw_rect(Rect2(px, 198, 4, 130), Color("0a0d16"))
		draw_rect(Rect2(px - 8, 204, 20, 2), Color("151b2b"))
		draw_rect(Rect2(px - 6, 212, 16, 2), Color("151b2b"))
	for i in poles.size() - 1:
		var x0 := poles[i]
		var x1 := poles[i + 1]
		var xm := (x0 + x1) * 0.5
		draw_line(Vector2(x0, 205), Vector2(xm, 220), Color(0.06, 0.08, 0.14, 0.85), 1.0)
		draw_line(Vector2(xm, 220), Vector2(x1, 205), Color(0.06, 0.08, 0.14, 0.85), 1.0)
		draw_line(Vector2(x0, 213), Vector2(xm, 226), Color(0.06, 0.08, 0.14, 0.72), 1.0)
		draw_line(Vector2(xm, 226), Vector2(x1, 213), Color(0.06, 0.08, 0.14, 0.72), 1.0)

	# Pita kabut rendah berjalan di jalanan
	for i in 4:
		var off := fmod(_t * (9.0 + i * 3.5) + i * 370.0, 1960.0)
		draw_rect(Rect2(off - 420.0, 268.0 + i * 13.0, 860.0, 22.0), Color(0.45, 0.56, 0.78, 0.055))

	# Lapisan hujan latar belakang (memudar halus sesuai rain_k!)
	if rain_k > 0.02:
		var ra := (0.18 + 0.14 * lf) * rain_k
		for ri in 110:
			var rx := fmod(rng.randf_range(0.0, 1680.0) - _t * 62.0, 1680.0)
			if rx < 0.0:
				rx += 1680.0
			var ry := fmod(rng.randf_range(0.0, 326.0) + _t * 270.0, 326.0)
			draw_line(Vector2(rx, ry), Vector2(rx - 3.5, ry + 13.0), Color(0.68, 0.80, 0.96, ra), 1.0)

# ---------- Latar parallax khusus map baru ----------
func _draw_far_pedesaan(lf: float) -> void:
	# Gunung kembar Jawa + bukit hijau berlapis di kejauhan
	var m1 := _tint_bldg(Color("182834")).lerp(Color("2e4456"), lf * 0.4)
	var m2 := _tint_bldg(Color("1c342c")).lerp(Color("304e42"), lf * 0.35)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-40, 326), Vector2(140, 128), Vector2(310, 232),
		Vector2(490, 108), Vector2(680, 210), Vector2(880, 140), Vector2(1020, 326)
	]), m1)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-40, 326), Vector2(90, 218), Vector2(260, 198), Vector2(440, 224),
		Vector2(630, 192), Vector2(820, 216), Vector2(1020, 326)
	]), m2)
	# Kabut lembah pagi/senja lembut
	draw_rect(Rect2(-40, 236, 1060, 90), Color(0.62, 0.74, 0.68, 0.12 + 0.18 * fog_k))

func _draw_mid_pedesaan(_lf: float) -> void:
	# Terasering sawah hijau + siluet rumah joglo/atap genteng kampung & pohon kelapa bergoyang
	var hill := _tint_bldg(Color("1e3a24"))
	var paddy := _tint_bldg(Color("284e2a"))
	draw_rect(Rect2(-20, 238, 1280, 88), hill)
	for i in 4:
		var y := 244.0 + float(i) * 18.0
		draw_rect(Rect2(-20, y, 1280, 3.0), paddy.lightened(0.12))
	# Rumah-rumah desa beratap genteng di kejauhan dengan jendela kuning hangat
	for hx in [80.0, 320.0, 620.0, 880.0, 1110.0]:
		draw_rect(Rect2(hx, 218.0, 56.0, 26.0), _tint_bldg(Color("2c241c")))
		draw_colored_polygon(PackedVector2Array([
			Vector2(hx - 8.0, 220.0), Vector2(hx + 28.0, 198.0), Vector2(hx + 64.0, 220.0)
		]), _tint_bldg(Color("52281c")))
		draw_rect(Rect2(hx + 14.0, 225.0, 8.0, 8.0), Color(1.0, 0.80, 0.36, 0.72))
		draw_rect(Rect2(hx + 34.0, 225.0, 8.0, 8.0), Color(1.0, 0.76, 0.32, 0.65))
	# Siluet pohon kelapa di latar tengah
	for px in [180.0, 470.0, 760.0, 1020.0]:
		var sw := sin(_t * 1.4 + px * 0.02) * 3.0
		draw_line(Vector2(px, 246.0), Vector2(px + sw, 174.0), _tint_bldg(Color("261e16")), 4.0)
		for a in [-2.5, -1.9, -1.2, -0.5, 0.1]:
			var tip := Vector2(px + sw, 174.0) + Vector2.from_angle(a) * 24.0
			draw_line(Vector2(px + sw, 174.0), tip, _tint_bldg(Color("1a3c20")), 3.0)

func _draw_far_sarang(lf: float) -> void:
	# Dinding lengkung terowongan gorong-gorong raksasa di latar jauh
	var wcol := _tint_bldg(Color("101c14")).lerp(Color("1e3424"), lf * 0.3)
	draw_rect(Rect2(-40, 0, 1080, 326), wcol.darkened(0.25))
	for ax in range(0, 1000, 160):
		draw_rect(Rect2(ax, 40, 28, 286), wcol)
		draw_arc(Vector2(ax + 94, 140), 70.0, PI, TAU, 16, wcol, 14.0)
		# Aliran limbah hijau berpendar di dasar lengkungan
		draw_rect(Rect2(ax + 68, 175, 10, 150), Color(0.42, 0.84, 0.24, 0.18))

func _draw_mid_sarang(_lf: float) -> void:
	var pipe := _tint_bldg(Color("1a2a20"))
	var hi := _tint_bldg(Color("2e4c36"))
	for py in [92.0, 186.0]:
		draw_rect(Rect2(-20, py, 1280, 14.0), pipe)
		draw_rect(Rect2(-20, py, 1280, 2.0), hi)
		for jx in range(40, 1240, 140):
			draw_rect(Rect2(jx, py - 3.0, 10.0, 20.0), hi)
	# Kanal limbah hijau bercahaya di bawah
	draw_rect(Rect2(-20, 282, 1280, 44), Color(0.22, 0.52, 0.16, 0.35))

func _draw_far_reruntuhan(lf: float) -> void:
	# Dinding gua tambang bawah tanah (bukan gunung segitiga!): dinding batu gelap berlapis + mulut lorong tambang
	var wall := _tint_bldg(Color("1c1510")).lerp(Color("342820"), lf * 0.35)
	var strata := _tint_bldg(Color("281e17")).lerp(Color("423328"), lf * 0.3)
	var cave := _tint_bldg(Color("0e0a08"))
	# Dinding cadas penuh dari atas sampai lantai (menyisakan sedikit celah retakan langit di atas)
	draw_rect(Rect2(-40.0, 22.0, 1080.0, 304.0), wall)
	# Lapisan garis strata batuan miring alami
	for sy in [68.0, 118.0, 174.0, 232.0]:
		draw_colored_polygon(PackedVector2Array([
			Vector2(-40.0, sy), Vector2(240.0, sy - 10.0), Vector2(560.0, sy + 8.0),
			Vector2(1040.0, sy - 6.0), Vector2(1040.0, sy + 14.0), Vector2(-40.0, sy + 16.0)
		]), strata)
	# Mulut lorong tambang gelap melengkung di latar jauh
	for tx in [110.0, 410.0, 730.0]:
		draw_rect(Rect2(tx, 168.0, 112.0, 158.0), cave)
		draw_circle(Vector2(tx + 56.0, 168.0), 56.0, cave)
		draw_arc(Vector2(tx + 56.0, 168.0), 58.0, PI, TAU, 16, strata, 4.0)
		# Garis rel lori tambang pudar masuk ke dalam lorong
		draw_line(Vector2(tx + 34.0, 326.0), Vector2(tx + 46.0, 240.0), Color("3c3228"), 1.5)
		draw_line(Vector2(tx + 78.0, 326.0), Vector2(tx + 66.0, 240.0), Color("3c3228"), 1.5)

func _draw_mid_reruntuhan(_lf: float) -> void:
	# Rangka balok kayu penyangga terowongan tambang + lentera gantung redup
	var wood := _tint_bldg(Color("342519"))
	var wood_hi := _tint_bldg(Color("4e3824"))
	var rock_mid := _tint_bldg(Color("261e18"))
	# Tonjolan dinding batu di belakang tiang kayu
	for rx in range(0, 1260, 220):
		var rw := 74.0 + fmod(float(rx) * 0.7, 36.0)
		draw_rect(Rect2(rx, 46.0, rw, 280.0), rock_mid)
	# Balok penyangga tambang latar (ukuran proporsional, tidak kegedean)
	for bx in range(60, 1220, 220):
		var top_y := 162.0
		var frame_w := 92.0
		draw_rect(Rect2(bx, top_y, 9.0, 326.0 - top_y), wood)
		draw_rect(Rect2(bx, top_y, 2.0, 326.0 - top_y), wood_hi)
		draw_rect(Rect2(bx + frame_w, top_y, 9.0, 326.0 - top_y), wood)
		draw_rect(Rect2(bx + frame_w, top_y, 2.0, 326.0 - top_y), wood_hi)
		# Balok melintang atas
		draw_rect(Rect2(bx - 4.0, top_y - 4.0, frame_w + 17.0, 8.0), wood)
		draw_rect(Rect2(bx - 4.0, top_y - 4.0, frame_w + 17.0, 2.0), wood_hi)
		# Siku diagonal penyangga
		draw_line(Vector2(bx + 8.0, top_y + 24.0), Vector2(bx + 26.0, top_y + 4.0), wood_hi, 3.5)
		draw_line(Vector2(bx + frame_w + 1.0, top_y + 24.0), Vector2(bx + frame_w - 17.0, top_y + 4.0), wood_hi, 3.5)
		# Lentera tambang kuning hangat kecil menggantung di tengah balok
		var lx := bx + frame_w * 0.5 + 4.5
		draw_line(Vector2(lx, top_y + 4.0), Vector2(lx, top_y + 15.0), Color("161210"), 1.0)
		draw_circle(Vector2(lx, top_y + 18.0), 15.0, Color(1.0, 0.72, 0.28, 0.10))
		draw_rect(Rect2(lx - 2.5, top_y + 15.0, 5.0, 6.0), Color("282018"))
		draw_rect(Rect2(lx - 1.5, top_y + 16.0, 3.0, 4.0), Color("ffd36b"))
	# Kabut debu tambang tipis di dekat lantai
	draw_rect(Rect2(-20, 272, 1280, 54), Color(0.32, 0.25, 0.18, 0.24))

func _draw_far_katedral(lf: float) -> void:
	var gothic := _tint_bldg(Color("120e1c")).lerp(Color("26203c"), lf * 0.5)
	for sx in range(30, 960, 150):
		draw_rect(Rect2(sx, 120, 66, 206), gothic)
		draw_colored_polygon(PackedVector2Array([
			Vector2(sx - 4, 120), Vector2(sx + 33, 46), Vector2(sx + 70, 120)
		]), gothic)

func _draw_mid_katedral(_lf: float) -> void:
	var col := _tint_bldg(Color("181326"))
	var rim := _tint_bldg(Color("342a4c"))
	for ax in range(20, 1220, 190):
		draw_rect(Rect2(ax, 84, 24, 242), col)
		draw_rect(Rect2(ax, 84, 3, 242), rim)
		# Jendela kaca patri bulat menyala hangat di antara pilar
		var cx := ax + 106.0
		draw_circle(Vector2(cx, 156.0), 34.0, Color(0.86, 0.26, 0.36, 0.22))
		draw_arc(Vector2(cx, 156.0), 34.0, 0.0, TAU, 20, rim, 3.0)
		draw_circle(Vector2(cx, 156.0), 16.0, Color(1.0, 0.72, 0.32, 0.25))

func _draw_mid_benteng(_lf: float) -> void:
	var wall := _tint_bldg(Color("1c1a18"))
	var rim := _tint_bldg(Color("463c2c"))
	draw_rect(Rect2(-20, 190, 1280, 136), wall)
	for cx in range(0, 1260, 36):
		draw_rect(Rect2(cx, 178, 22, 14), rim)
	# Menara pengawas tinggi dengan lampu kuning hangat
	for tx in [180.0, 610.0, 1040.0]:
		draw_rect(Rect2(tx, 96, 46, 230), wall.lightened(0.08))
		draw_rect(Rect2(tx - 6, 92, 58, 8), rim)
		draw_rect(Rect2(tx + 10, 108, 26, 10), Color(1.0, 0.80, 0.34, 0.55))

func _draw_far_menara(lf: float) -> void:
	# Lautan awan di bawah menara + kubah observatorium jauh
	var cloud := Color(0.18, 0.26, 0.42, 0.42).lerp(Color(0.64, 0.74, 0.88, 0.55), _sun_k())
	draw_rect(Rect2(-40, 235, 1060, 95), cloud)
	var dome := _tint_bldg(Color("12223c")).lerp(Color("284870"), lf * 0.45)
	for dx in [160.0, 540.0, 860.0]:
		draw_circle(Vector2(dx, 228.0), 54.0, dome)
		draw_rect(Rect2(dx - 54.0, 228.0, 108.0, 98.0), dome)

func _draw_mid_menara(_lf: float) -> void:
	var steel := _tint_bldg(Color("16263e"))
	var cyan := Color("5ce8ff")
	for px in range(60, 1220, 220):
		draw_rect(Rect2(px, 120, 16, 206), steel)
		draw_arc(Vector2(px + 8, 120), 28.0, PI * 0.9, PI * 1.9, 14, steel.lightened(0.22), 3.0)
		var bl := 0.45 + 0.55 * absf(sin(_t * 3.0 + px * 0.02))
		draw_circle(Vector2(px + 8, 96), 4.0, Color(cyan.r, cyan.g, cyan.b, 0.5 * bl))

func _draw_mid_lab(_lf: float) -> void:
	var glass := _tint_bldg(Color("181632"))
	var neon := Color("b86bff")
	var cyan := Color("5ce8ff")
	for lx in range(20, 1240, 120):
		draw_rect(Rect2(lx, 108, 92, 218), glass)
		draw_rect(Rect2(lx, 108, 92, 218), Color(neon.r, neon.g, neon.b, 0.28), false, 1.0)
		# Kilau diagonal kaca cermin
		draw_line(Vector2(lx + 12, 260), Vector2(lx + 72, 130), Color(cyan.r, cyan.g, cyan.b, 0.14), 6.0)

