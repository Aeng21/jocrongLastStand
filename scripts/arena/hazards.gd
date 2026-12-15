extends Node2D
## Bahaya arena yang dipakai boss: ledakan tanah, jalur api/genangan, laser (head/low/vert),
## hujan bom. Semua punya tanda peringatan dulu. Dibuat satu kali oleh arena (group "hazards").

const PROJ := preload("res://scripts/projectiles/enemy_projectile.gd")

var floor_y := 320.0
var width := 1280.0
var items: Array = []
var rubble_fx: Array = []   # serpihan batu & kepulan debu saat batu/puing menghantam lantai (tanpa ledakan api!)

func _ready() -> void:
	add_to_group("hazards")
	z_index = 3

func clear() -> void:
	items.clear()
	rubble_fx.clear()
	queue_redraw()

## Efek hantaman batu / puing tambang: pecahan batu terpental + kepulan debu tanah + retakan lantai.
func add_rubble_impact(pos: Vector2, big := false) -> void:
	var chunks: Array = []
	var n_chunks := 13 if big else 7
	for i in n_chunks:
		var ang := randf_range(-PI * 0.92, -PI * 0.08)
		var spd := randf_range(75.0, 210.0) if big else randf_range(55.0, 145.0)
		chunks.append({
			"pos": pos + Vector2(randf_range(-8.0, 8.0), -2.0),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd - (35.0 if big else 15.0)),
			"sz": randf_range(3.0, 7.5) if big else randf_range(2.0, 4.5),
			"rot": randf_range(0.0, TAU),
			"spin": randf_range(-10.0, 10.0),
			"col": Color("5c4c3e") if i % 3 == 0 else (Color("7a6856") if i % 3 == 1 else Color("3a3028")),
		})
	var dusts: Array = []
	var n_dust := 7 if big else 4
	for i in n_dust:
		var dir := -1.0 if i % 2 == 0 else 1.0
		dusts.append({
			"pos": pos + Vector2(dir * randf_range(2.0, 12.0), -randf_range(2.0, 7.0)),
			"vel": Vector2(dir * randf_range(22.0, 72.0 if big else 46.0), -randf_range(10.0, 28.0)),
			"r": randf_range(6.0, 13.0) if big else randf_range(4.0, 8.5),
		})
	rubble_fx.append({
		"pos": pos, "big": big, "t": 0.0, "max_t": 0.95 if big else 0.72,
		"chunks": chunks, "dusts": dusts,
	})
	queue_redraw()

func add_blast(x: float, delay: float, dmg: float, w := 36.0, h := 130.0, color := Color("ff5c28")) -> void:
	items.append({"type": "blast", "x": x, "w": w, "h": h, "t": delay, "warn": maxf(delay, 0.01), "dmg": dmg, "color": color})

## Jalur api / genangan di lantai (y = tinggi permukaan; default lantai utama).
func add_fire(x: float, w: float, warn: float, burn: float, dmg: float,
		color := Color("ff6a2a"), y := -9999.0) -> void:
	items.append({"type": "fire", "x": x, "w": w, "burn": burn, "dmg": dmg, "color": color,
		"y": floor_y if y < -9000.0 else y, "state": "warn" if warn > 0.0 else "burn",
		"t": warn if warn > 0.0 else burn, "warn": maxf(warn, 0.01), "tick": 0.0})

## kind: "head" (hindari dengan crouch), "low" (lompat), "vert" (pindah). Mengikuti pemain
## sampai 0.35 detik sebelum menembak, lalu terkunci. Dash menghindari semuanya.
func add_laser(kind: String, x: float, warn: float, dmg: float, source: Node2D = null) -> void:
	items.append({"type": "laser", "kind": kind, "x": x, "y": floor_y, "t": warn, "warn": maxf(warn, 0.01),
		"dmg": dmg, "source": source})

func add_rain(x: float, delay: float, dmg: float, skin := "") -> void:
	items.append({"type": "rain", "x": x, "t": delay, "warn": maxf(delay, 0.01), "dmg": dmg, "skin": skin})

func _physics_process(delta: float) -> void:
	if not rubble_fx.is_empty():
		var keep_fx: Array = []
		for fx in rubble_fx:
			fx["t"] = float(fx["t"]) + delta
			if float(fx["t"]) >= float(fx["max_t"]):
				continue
			for ch in fx["chunks"]:
				var v: Vector2 = ch["vel"]
				v.y += 560.0 * delta
				var cp: Vector2 = ch["pos"] + v * delta
				if cp.y >= floor_y - 1.0:
					cp.y = floor_y - 1.0
					v.y = -absf(v.y) * 0.32
					v.x *= 0.62
				ch["pos"] = cp
				ch["vel"] = v
				ch["rot"] = float(ch["rot"]) + float(ch["spin"]) * delta
			for ds in fx["dusts"]:
				var dv: Vector2 = ds["vel"]
				ds["pos"] = Vector2(ds["pos"]) + dv * delta
				ds["vel"] = dv * (1.0 - 3.2 * delta)
				ds["r"] = float(ds["r"]) + delta * 14.0
			keep_fx.append(fx)
		rubble_fx = keep_fx
		queue_redraw()
	if items.is_empty():
		return
	var p := get_tree().get_first_node_in_group("player")
	var keep: Array = []
	for it in items:
		it["t"] = float(it["t"]) - delta
		match it["type"]:
			"blast":
				if it["t"] <= 0.0:
					_blast(it, p)
				else:
					keep.append(it)
			"fire":
				if it["state"] == "warn" and it["t"] <= 0.0:
					it["state"] = "burn"
					it["t"] = it["burn"]
				elif it["state"] == "burn":
					it["tick"] = float(it["tick"]) - delta
					if it["tick"] <= 0.0 and p and not p.health.dead and _in_fire(it, p):
						it["tick"] = 0.5
						p.receive_attack(float(it["dmg"]), self, false)
						var fc: Color = it["color"]
						if fc.g > fc.r and p.has_method("apply_acid_coat"):
							p.apply_acid_coat(minf(maxf(float(it["t"]), 1.2), 2.5), fc)
				if it["state"] == "warn" or it["t"] > 0.0:
					keep.append(it)
			"laser":
				var lock := 0.6 if it["kind"] == "vert" else 0.35   # garis tegak terkunci lebih awal
				if p and it["t"] > lock:
					it["y"] = p.global_position.y
					it["x"] = p.global_position.x
				if it["t"] <= 0.0:
					keep.append(_fire_laser(it, p))
				else:
					keep.append(it)
			"rain":
				if it["t"] <= 0.0:
					_drop_bomb(it)
				else:
					keep.append(it)
			"zap":
				if it["t"] > 0.0:
					keep.append(it)
	items = keep
	queue_redraw()

func _in_fire(it: Dictionary, p: Node) -> bool:
	return absf(p.global_position.y - float(it["y"])) <= 10.0 \
		and absf(p.global_position.x - float(it["x"])) <= float(it["w"]) * 0.5 + 8.0

func _blast(it: Dictionary, p: Node) -> void:
	var x: float = it["x"]
	var bc: Color = it.get("color", Color("ff7a2a"))
	Fx.explosion(Vector2(x, floor_y - 24.0), 30.0, bc)
	Sfx.play("explosion", -6.0)
	Fx.shake(3.0)
	if p and not p.health.dead:
		var r := Rect2(x - float(it["w"]) * 0.5, floor_y - float(it["h"]), float(it["w"]), float(it["h"]))
		if r.intersects(p.get_hurtbox()):
			p.receive_attack(float(it["dmg"]), self, false)

func _fire_laser(it: Dictionary, p: Node) -> Dictionary:
	var y: float = it["y"]
	var r: Rect2
	match it["kind"]:
		"head": r = Rect2(0.0, y - 40.0, width, 12.0)
		"low": r = Rect2(0.0, y - 10.0, width, 8.0)
		_: r = Rect2(float(it["x"]) - 14.0, 0.0, 28.0, 400.0)
	Sfx.play("shot_sniper", -6.0, 1.4)
	if p and not p.health.dead and r.intersects(p.get_hurtbox()):
		p.receive_attack(float(it["dmg"]), self, false)
	return {"type": "zap", "kind": it["kind"], "x": it["x"], "y": y, "t": 0.15, "source": it.get("source", null)}

func _drop_bomb(it: Dictionary) -> void:
	var b: Node2D = PROJ.new()
	get_parent().add_child(b)
	var sk := String(it.get("skin", ""))
	var start_y := 22.0 if (sk == "batu" or sk == "puing") else -10.0
	b.global_position = Vector2(float(it["x"]), start_y)
	b.setup(Vector2.DOWN, 0.0, float(it["dmg"]), false, "bomb")
	b.velocity = Vector2(0.0, 120.0 if sk == "puing" else 160.0)
	if sk != "":
		b.skin = sk
		if sk == "puing":
			b.size = Vector2(20, 18)

func _draw() -> void:
	var ms := Time.get_ticks_msec() / 1000.0
	for it in items:
		match it["type"]:
			"blast":
				_draw_blast_warn(it, ms)
			"fire":
				var c: Color = it["color"]
				if c.g > c.r:
					_draw_acid_pool(it, ms)
				else:
					_draw_fire_lane(it, ms)
			"laser":
				_draw_laser_warn(it, ms)
			"rain":
				_draw_rain_warn(it, ms)
			"zap":
				_draw_laser_zap(it, ms)
	for fx in rubble_fx:
		_draw_rubble_fx(fx)

func _draw_rubble_fx(fx: Dictionary) -> void:
	var u := clampf(float(fx["t"]) / float(fx["max_t"]), 0.0, 1.0)
	var fade := clampf(1.0 - u, 0.0, 1.0)
	var pos: Vector2 = fx["pos"]
	var big := bool(fx["big"])
	# Retakan singkat di lantai saat hantaman
	if u < 0.65:
		var ca := clampf(1.0 - u / 0.65, 0.0, 1.0)
		var cw := 20.0 if big else 11.0
		draw_rect(Rect2(pos.x - cw, floor_y - 1.5, cw * 2.0, 2.5), Color(0.10, 0.08, 0.06, 0.85 * ca))
		draw_line(Vector2(pos.x - cw * 0.7, floor_y), Vector2(pos.x - cw * 0.2, floor_y - 3.0), Color(0.08, 0.06, 0.05, 0.75 * ca), 1.2)
		draw_line(Vector2(pos.x + cw * 0.2, floor_y - 2.0), Vector2(pos.x + cw * 0.8, floor_y), Color(0.08, 0.06, 0.05, 0.75 * ca), 1.2)
	# Kepulan debu batu coklat-kelabu menyebar mendatar
	for ds in fx["dusts"]:
		draw_circle(Vector2(ds["pos"]), float(ds["r"]), Color(0.56, 0.48, 0.39, 0.34 * fade * fade))
		draw_circle(Vector2(ds["pos"]) + Vector2(0.0, -2.0), float(ds["r"]) * 0.62, Color(0.72, 0.64, 0.54, 0.24 * fade * fade))
	# Serpihan batu terpental & memantul dengan gravitasi
	for ch in fx["chunks"]:
		var cp: Vector2 = ch["pos"]
		var sz := float(ch["sz"])
		var col: Color = ch["col"]
		draw_set_transform(cp, float(ch["rot"]), Vector2.ONE)
		draw_rect(Rect2(-sz * 0.5, -sz * 0.45, sz, sz * 0.9), Color(col.r, col.g, col.b, fade))
		draw_rect(Rect2(-sz * 0.5, -sz * 0.45, sz, 1.2), Color(0.75, 0.66, 0.56, 0.7 * fade))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_acid_pool(it: Dictionary, ms: float) -> void:
	var w2: float = float(it["w"])
	var x2: float = float(it["x"])
	var y2: float = float(it["y"])
	var c: Color = it["color"]
	var half_w := w2 * 0.5
	var fade := clampf(float(it["t"]) / 0.45, 0.0, 1.0) if it["state"] == "burn" else 1.0
	if it["state"] == "warn":
		var pulse := 0.45 + 0.5 * absf(sin(ms * 12.0))
		draw_rect(Rect2(x2 - half_w, y2 - 2.0, w2, 3.0), Color(c, 0.75 * pulse))
		return

	# 1. Cahaya beracun lembut menyebar di permukaan lantai/platform
	draw_rect(Rect2(x2 - half_w - 5.0, y2 - 3.0, w2 + 10.0, 7.0), Color(c, 0.16 * fade))
	# 2. Badan genangan cairan asam organik yang rata memeluk permukaan (bukan batang vertikal!)
	var segs := clampi(int(w2 / 8.0), 6, 18)
	var pts := PackedVector2Array()
	pts.append(Vector2(x2 - half_w - 2.0, y2 + 1.0))
	for i in range(segs + 1):
		var u := float(i) / float(segs)
		var px := lerpf(x2 - half_w, x2 + half_w, u)
		var edge_t := sin(u * PI)
		var wave := sin(ms * 4.2 + u * 11.0 + x2 * 0.07) * 1.1
		var thick := (2.2 + 2.6 * edge_t + wave * edge_t) * fade
		pts.append(Vector2(px, y2 - maxf(thick, 0.8)))
	pts.append(Vector2(x2 + half_w + 2.0, y2 + 1.0))
	draw_colored_polygon(pts, Color(c.darkened(0.32), 0.90 * fade))

	# Lapisan permukaan hijau neon lebih cerah di tengah genangan
	var inner_pts := PackedVector2Array()
	inner_pts.append(Vector2(x2 - half_w * 0.88, y2 + 0.5))
	for i in range(segs + 1):
		var u := float(i) / float(segs)
		var px := lerpf(x2 - half_w * 0.88, x2 + half_w * 0.88, u)
		var edge_t := sin(u * PI)
		var wave := sin(ms * 5.0 + u * 13.0 + x2 * 0.11) * 0.9
		var thick := (1.2 + 1.9 * edge_t + wave * edge_t) * fade
		inner_pts.append(Vector2(px, y2 - maxf(thick, 0.5)))
	inner_pts.append(Vector2(x2 + half_w * 0.88, y2 + 0.5))
	draw_colored_polygon(inner_pts, Color(c.lightened(0.18), 0.88 * fade))

	# Tetesan kecil menciprat di tepi kiri & kanan genangan
	draw_circle(Vector2(x2 - half_w - 5.0, y2 - 0.5), 1.6 * fade, Color(c, 0.78 * fade))
	draw_circle(Vector2(x2 + half_w + 5.0, y2 - 0.5), 1.5 * fade, Color(c, 0.78 * fade))

	# 3. Gelembung asam mendidih & uap racun tipis yang naik dari genangan
	var bcount := clampi(int(w2 / 14.0), 3, 9)
	for i in bcount:
		var phase := fmod(ms * (1.1 + float(i % 3) * 0.35) + float(i) * 0.41 + x2 * 0.013, 1.0)
		var u := (float(i) + 0.5) / float(bcount)
		var bx := lerpf(x2 - half_w + 6.0, x2 + half_w - 6.0, u) + sin(ms * 3.0 + float(i) * 2.1) * 2.0
		var by := y2 - 2.0 - phase * 9.5
		var br := (1.2 + 1.7 * sin(phase * PI)) * fade
		var ba := (1.0 - phase) * fade
		if br > 0.5:
			draw_circle(Vector2(bx, by), br + 0.8, Color(c.darkened(0.35), 0.55 * ba))
			draw_circle(Vector2(bx, by), br, Color(c.lightened(0.28), 0.88 * ba))
			draw_rect(Rect2(bx - br * 0.35, by - br * 0.45, 1.2, 1.2), Color(0.95, 1.0, 0.82, 0.9 * ba))
		# Kabut asap racun samar melayang di atas gelembung
		var fy := y2 - 5.0 - phase * 14.0
		draw_circle(Vector2(bx + sin(phase * 5.0 + float(i)) * 2.5, fy), 2.8 + phase * 2.2, Color(c, 0.12 * ba))

func _draw_fire_lane(it: Dictionary, ms: float) -> void:
	var w2: float = float(it["w"])
	var x2: float = float(it["x"])
	var y2: float = float(it["y"])
	var c: Color = it["color"]
	var half_w := w2 * 0.5
	if it["state"] == "warn":
		var k := 1.0 - clampf(float(it["t"]) / float(it["warn"]), 0.0, 1.0)
		var pulse := 0.5 + 0.5 * absf(sin(ms * 14.0))
		# Retakan bara peringatan di aspal + siku batas bahaya di kiri & kanan
		draw_rect(Rect2(x2 - half_w, y2 - 4.0, w2, 5.0), Color(c, (0.14 + 0.24 * k) * pulse))
		draw_rect(Rect2(x2 - half_w, y2 - 2.0, w2, 2.0), Color(1.0, 0.55, 0.18, 0.55 + 0.45 * k))
		draw_line(Vector2(x2 - half_w, y2 - 8.0), Vector2(x2 - half_w, y2), Color(1.0, 0.4, 0.15, 0.9), 1.5)
		draw_line(Vector2(x2 + half_w, y2 - 8.0), Vector2(x2 + half_w, y2), Color(1.0, 0.4, 0.15, 0.9), 1.5)
		var sparks := clampi(int(w2 / 24.0), 2, 8)
		for i in sparks:
			var sp := fmod(ms * 2.2 + float(i) * 0.37, 1.0)
			var sx := lerpf(x2 - half_w + 6.0, x2 + half_w - 6.0, (float(i) + 0.5) / float(sparks))
			draw_circle(Vector2(sx, y2 - 2.0 - sp * 14.0), 1.4, Color(1.0, 0.78, 0.32, (1.0 - sp) * 0.9))
		return

	var fade := clampf(float(it["t"]) / 0.35, 0.0, 1.0)
	# Alas bara pijar & cahaya hangat api di aspal
	draw_rect(Rect2(x2 - half_w - 4.0, y2 - 5.0, w2 + 8.0, 8.0), Color(c, 0.20 * fade))
	draw_rect(Rect2(x2 - half_w, y2 - 2.5, w2, 3.5), Color(0.85, 0.22, 0.08, 0.92 * fade))
	# Lidah api organik berlapis yang menjilat ke atas secara alami (bukan balok lurus)
	var tongues := clampi(int(w2 / 11.0), 4, 28)
	for i in tongues:
		var u := (float(i) + 0.5) / float(tongues)
		var fx := lerpf(x2 - half_w + 4.0, x2 + half_w - 4.0, u)
		var edge_s := 0.55 + 0.45 * sin(u * PI)
		var flick := sin(ms * 12.5 + float(i) * 2.3 + x2 * 0.05) * 0.5 + 0.5
		var sway := sin(ms * 8.0 + float(i) * 1.7) * 3.2
		var fh := (10.0 + 10.5 * flick) * edge_s * fade
		var fw := 6.5 + 2.0 * edge_s
		var outer := PackedVector2Array([
			Vector2(fx - fw, y2), Vector2(fx - fw * 0.55 + sway * 0.4, y2 - fh * 0.55),
			Vector2(fx + sway, y2 - fh),
			Vector2(fx + fw * 0.55 + sway * 0.4, y2 - fh * 0.50), Vector2(fx + fw, y2)
		])
		draw_colored_polygon(outer, Color(c.darkened(0.18), 0.85 * fade))
		var mid := PackedVector2Array([
			Vector2(fx - fw * 0.65, y2), Vector2(fx + sway * 0.75, y2 - fh * 0.76), Vector2(fx + fw * 0.65, y2)
		])
		draw_colored_polygon(mid, Color(1.0, 0.58, 0.16, 0.90 * fade))
		var core := PackedVector2Array([
			Vector2(fx - fw * 0.34, y2), Vector2(fx + sway * 0.45, y2 - fh * 0.46), Vector2(fx + fw * 0.34, y2)
		])
		draw_colored_polygon(core, Color(1.0, 0.94, 0.62, 0.95 * fade))
		# Bara beterbangan di atas setiap beberapa lidah api
		if i % 2 == 0:
			var ep := fmod(ms * 1.9 + float(i) * 0.29, 1.0)
			var ex := fx + sin(ep * 6.0 + float(i)) * 4.0
			var ey := y2 - fh * 0.6 - ep * 16.0
			draw_rect(Rect2(ex, ey, 1.5, 1.5), Color(1.0, 0.85, 0.35, (1.0 - ep) * fade))

func _draw_blast_warn(it: Dictionary, ms: float) -> void:
	var k := 1.0 - clampf(float(it["t"]) / float(it["warn"]), 0.0, 1.0)
	var w: float = float(it["w"])
	var h: float = float(it["h"])
	var x: float = float(it["x"])
	var hw := w * 0.5
	var bc: Color = it.get("color", Color("ff5c28"))
	var pulse := 0.65 + 0.35 * sin(ms * 22.0)
	# Kolom energi lembut yang makin menyempit tajam saat hampir meledak
	draw_rect(Rect2(x - hw, floor_y - h, w, h), Color(bc.r, bc.g, bc.b, (0.04 + 0.14 * k) * pulse))
	var core_w := lerpf(w * 0.7, 4.0, k)
	draw_rect(Rect2(x - core_w * 0.5, floor_y - h * (0.55 + 0.45 * k), core_w, h * (0.55 + 0.45 * k)),
		Color(bc.r, bc.g, bc.b, (0.12 + 0.30 * k)))
	# Garis tepi & retakan di lantai
	draw_line(Vector2(x - hw, floor_y - 12.0), Vector2(x - hw, floor_y), Color(bc.r, bc.g, bc.b, 0.85), 1.5)
	draw_line(Vector2(x + hw, floor_y - 12.0), Vector2(x + hw, floor_y), Color(bc.r, bc.g, bc.b, 0.85), 1.5)
	draw_rect(Rect2(x - hw, floor_y - 3.0, w, 3.0), Color(bc.r, bc.g, bc.b, 0.55 + 0.45 * k))
	draw_rect(Rect2(x - hw * k, floor_y - 2.0, w * k, 2.0), Color(1.0, 0.96, 0.85, 0.95))
	# Percikan vertikal tertarik ke atas
	for i in 3:
		var sp := fmod(ms * 3.0 + float(i) * 0.33, 1.0)
		var sx := x + (float(i) - 1.0) * hw * 0.5
		var sy := floor_y - sp * h * 0.75
		draw_line(Vector2(sx, sy), Vector2(sx, sy + 6.0), Color(bc.lightened(0.35), (1.0 - sp) * 0.8), 1.2)

func _source_eye_pos(it: Dictionary) -> Vector2:
	var src = it.get("source", null)
	if src is Node2D and is_instance_valid(src):
		var f: float = float(src.get("facing")) if src.get("facing") != null and int(src.get("facing")) != 0 else 1.0
		return src.global_position + Vector2(f * 6.0, -36.0)
	return Vector2(-9999.0, -9999.0)

func _draw_laser_warn(it: Dictionary, ms: float) -> void:
	var k2 := 1.0 - clampf(float(it["t"]) / float(it["warn"]), 0.0, 1.0)
	var lock := 0.6 if it["kind"] == "vert" else 0.35
	var locked := float(it["t"]) <= lock
	var flicker := 0.65 + 0.35 * sin(ms * (36.0 if locked else 16.0))
	var glow_col := Color(1.0, 0.14, 0.18, (0.12 + 0.24 * k2) * flicker)
	var core_col := Color(1.0, 0.85, 0.85, 0.85 * flicker) if locked else Color(1.0, 0.28, 0.24, 0.55 + 0.4 * k2)
	var yy: float = float(it["y"])
	var lx: float = float(it["x"])
	var eye := _source_eye_pos(it)
	match it["kind"]:
		"head":
			draw_rect(Rect2(0.0, yy - 38.0, width, 6.0), glow_col)
			draw_line(Vector2(0.0, yy - 35.0), Vector2(width, yy - 35.0), core_col, 1.5 if locked else 1.0)
			if eye.x > -9000.0:
				draw_line(eye, Vector2(lx, yy - 35.0), Color(1.0, 0.22, 0.22, (0.28 + 0.45 * k2) * flicker), 1.5)
				draw_circle(eye, 3.0 + 1.8 * k2, Color(1.0, 0.3, 0.25, 0.75 * flicker))
		"low":
			draw_rect(Rect2(0.0, yy - 10.0, width, 6.0), glow_col)
			draw_line(Vector2(0.0, yy - 7.0), Vector2(width, yy - 7.0), core_col, 1.5 if locked else 1.0)
			if eye.x > -9000.0:
				draw_line(eye, Vector2(lx, yy - 7.0), Color(1.0, 0.22, 0.22, (0.28 + 0.45 * k2) * flicker), 1.5)
				draw_circle(eye, 3.0 + 1.8 * k2, Color(1.0, 0.3, 0.25, 0.75 * flicker))
		_:
			draw_rect(Rect2(lx - 4.0, 0.0, 8.0, 360.0), glow_col)
			draw_line(Vector2(lx, 0.0), Vector2(lx, 360.0), core_col, 1.5 if locked else 1.0)
			# Target cincin kecil di lantai saat laser vertikal terkunci
			draw_arc(Vector2(lx, floor_y - 2.0), lerpf(16.0, 6.0, k2), 0.0, TAU, 16, core_col, 1.2)
			if eye.x > -9000.0:
				draw_line(eye, Vector2(lx, floor_y - 2.0), Color(1.0, 0.22, 0.22, (0.28 + 0.45 * k2) * flicker), 1.5)
				draw_circle(eye, 3.0 + 1.8 * k2, Color(1.0, 0.3, 0.25, 0.75 * flicker))

func _draw_laser_zap(it: Dictionary, ms: float) -> void:
	var a := clampf(float(it["t"]) / 0.15, 0.0, 1.0)
	var yz: float = float(it["y"])
	var xz: float = float(it["x"])
	var bloom := Color(1.0, 0.15, 0.22, 0.35 * a)
	var mid := Color(1.0, 0.42, 0.28, 0.82 * a)
	var core := Color(1.0, 0.96, 0.92, 0.98 * a)
	var eye := _source_eye_pos(it)
	match it["kind"]:
		"head":
			draw_rect(Rect2(0.0, yz - 42.0, width, 16.0), bloom)
			draw_rect(Rect2(0.0, yz - 38.0, width, 8.0), mid)
			draw_rect(Rect2(0.0, yz - 36.0, width, 4.0 * a), core)
			if eye.x > -9000.0:
				draw_line(eye, Vector2(xz, yz - 34.0), bloom, 10.0 * a)
				draw_line(eye, Vector2(xz, yz - 34.0), mid, 5.0 * a)
				draw_line(eye, Vector2(xz, yz - 34.0), core, 2.0 * a)
				draw_circle(eye, 7.0 * a, mid)
				draw_circle(eye, 3.5 * a, core)
		"low":
			draw_rect(Rect2(0.0, yz - 14.0, width, 16.0), bloom)
			draw_rect(Rect2(0.0, yz - 10.0, width, 8.0), mid)
			draw_rect(Rect2(0.0, yz - 8.0, width, 4.0 * a), core)
			if eye.x > -9000.0:
				draw_line(eye, Vector2(xz, yz - 6.0), bloom, 10.0 * a)
				draw_line(eye, Vector2(xz, yz - 6.0), mid, 5.0 * a)
				draw_line(eye, Vector2(xz, yz - 6.0), core, 2.0 * a)
				draw_circle(eye, 7.0 * a, mid)
				draw_circle(eye, 3.5 * a, core)
		_:
			draw_rect(Rect2(xz - 16.0, 0.0, 32.0, 360.0), bloom)
			draw_rect(Rect2(xz - 10.0, 0.0, 20.0, 360.0), mid)
			draw_rect(Rect2(xz - 4.0 * a, 0.0, 8.0 * a, 360.0), core)
			# Ledakan kecil di titik hantam lantai
			draw_circle(Vector2(xz, floor_y), 16.0 * a + sin(ms * 40.0) * 2.0, Color(1.0, 0.5, 0.3, 0.5 * a))
			if eye.x > -9000.0:
				draw_line(eye, Vector2(xz, floor_y), bloom, 10.0 * a)
				draw_line(eye, Vector2(xz, floor_y), mid, 5.0 * a)
				draw_line(eye, Vector2(xz, floor_y), core, 2.0 * a)
				draw_circle(eye, 7.0 * a, mid)
				draw_circle(eye, 3.5 * a, core)

func _draw_rain_warn(it: Dictionary, ms: float) -> void:
	var rx: float = float(it["x"])
	var k := 1.0 - clampf(float(it["t"]) / float(it["warn"]), 0.0, 1.0)
	var pulse := 0.55 + 0.45 * absf(sin(ms * 18.0))
	var sk := String(it.get("skin", ""))
	var is_durian := sk == "durian"
	var is_batu := sk == "batu" or sk == "puing"
	var is_puing := sk == "puing"
	var is_kelapa := sk == "kelapa"
	var lcol := Color(0.74, 0.86, 0.24, 0.16 + 0.22 * k) if is_durian else (
		Color(0.76, 0.64, 0.48, 0.18 + 0.22 * k) if (is_batu or is_kelapa) else Color(1.0, 0.42, 0.18, 0.14 + 0.18 * k))
	var bcol := Color(0.78, 0.90, 0.26, (0.55 + 0.42 * k) * pulse) if is_durian else (
		Color(0.84, 0.70, 0.46, (0.55 + 0.42 * k) * pulse) if (is_batu or is_kelapa) else Color(1.0, 0.45, 0.18, (0.5 + 0.45 * k) * pulse))
	var ccol := Color(0.92, 0.96, 0.42, pulse) if is_durian else (
		Color(0.94, 0.82, 0.56, pulse) if (is_batu or is_kelapa) else Color(1.0, 0.65, 0.25, pulse))
	# Khusus guguran tambang: kerikil & debu rontok dari atap kropos sebagai tanda peringatan alami!
	if is_batu:
		var n_peb := 4 if is_puing else 2
		for pi in n_peb:
			var pf := fmod(ms * (2.6 + float(pi) * 0.4) + float(pi) * 0.31, 1.0)
			var px2 := rx + (float(pi) - float(n_peb - 1) * 0.5) * (6.0 if is_puing else 4.0)
			var py2 := lerpf(24.0, floor_y - 4.0, pf)
			draw_rect(Rect2(px2, py2, 2.2, 2.2), Color(0.72, 0.62, 0.50, 0.8 * (1.0 - pf * 0.3)))
	# Sorot jatuh tipis vertikal + tanda bidik mengecil di titik jatuh
	draw_line(Vector2(rx, 24.0 if is_batu else floor_y - 90.0), Vector2(rx, floor_y), lcol, 1.5 if is_puing else 1.0)
	var rr := lerpf(24.0 if is_puing else 15.0, 6.0 if is_puing else 4.0, k)
	draw_rect(Rect2(rx - rr, floor_y - 2.0, rr * 2.0, 2.5), bcol)
	var cy := floor_y - 14.0 - (1.0 - k) * 10.0
	draw_polyline(PackedVector2Array([
		Vector2(rx - 5.0, cy - 4.0), Vector2(rx, cy + 1.0), Vector2(rx + 5.0, cy - 4.0)
	]), ccol, 1.8)
