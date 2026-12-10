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

	# 1. Properti latar belakang (di belakang karakter & platform)
	match area_id:
		"pasar":
			_draw_pasar()
		"pabrik":
			_draw_pabrik()
		"atap":
			_draw_atap(acc)
		"markas":
			_draw_markas()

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

	# Tenda warung pasar malam berjejer (hindari menimpa tepat di depan merchant x=456)
	for x in [48.0, 210.0, 620.0, 860.0, 1090.0]:
		# Pendar hangat di bawah tenda
		draw_rect(Rect2(x + 8.0, floor_y - 44.0, 80.0, 44.0), Color(1.0, 0.62, 0.25, 0.08))
		if tenda != null:
			draw_texture(tenda, Vector2(x, floor_y - 64.0))

	# Gerobak bakso / sate khas Indonesia + uap tipis naik
	for gx_v in [160.0, 748.0, 995.0]:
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

	# Dinding baja markas berjejer di latar (sisakan ceruk lapang x=392..520 khusus kedai pedagang x=456)
	if dinding != null:
		for x in [16.0, 144.0, 272.0, 548.0, 684.0, 820.0, 956.0, 1104.0]:
			draw_texture(dinding, Vector2(x, floor_y - 128.0))
	if pilar != null:
		for x in [114.0, 242.0, 370.0, 520.0, 650.0, 786.0, 922.0, 1068.0]:
			draw_texture(pilar, Vector2(x, floor_y - 128.0))

	# Layar monitor taktis terpasang rapi di tengah panel dinding + garis scan cyan berjalan
	for mx in [32.0, 288.0, 564.0, 836.0, 1120.0]:
		if monitor != null:
			draw_texture(monitor, Vector2(mx, 214.0))
		var sy := 220.0 + fmod(_t * 18.0 + mx * 0.1, 26.0)
		draw_rect(Rect2(mx + 6.0, sy, 52.0, 2.0), Color(0.42, 0.96, 0.88, 0.35))

	# Lampu sirene darurat merah terpasang rapi di atas pilar baja, berkedip bergantian + kerucut cahaya
	var siren_xs := [128.0, 384.0, 534.0, 800.0, 1082.0]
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
