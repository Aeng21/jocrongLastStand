extends Node2D
## Proyektil musuh. kind "orb" = bola (kena dinding), "wave" = gelombang tanah
## (harus dilompati). Pink = bisa diblok perisai; merah = harus dihindari.

const SpriteLib := preload("res://scripts/components/sprite_lib.gd")

var velocity := Vector2.ZERO
var damage := 10.0
var blockable := false
var owner_enemy: Node = null   # penembak (menerima kabar blok sempurna)
var reflected := false         # dipantulkan blok sempurna: melukai musuh, tidak lagi melukai pemain
var kind := "orb"
var skin := ""                 # skin visual opsional (mis. "kelapa", "akik_hijau", "akik_merah", "buntelan", "durian")
var life := 3.5
var travelled := 0.0
var max_dist := 99999.0
var size := Vector2(7, 7)
var tint := Color("ff4040")
var pool_w := 60.0            # untuk kind "lob": genangan saat mendarat
var pool_burn := 4.0
var pool_dmg := 8.0
var pool_color := Color("8fd13a")
var _trail: Array[Vector2] = []
var _age := 0.0

func setup(dir: Vector2, speed: float, dmg: float, pry: bool, k := "orb") -> void:
	velocity = dir * speed
	damage = dmg
	blockable = pry
	kind = k
	if k == "wave":
		size = Vector2(20, 16)
		max_dist = 340.0
		tint = Color("c9803a")
	elif k == "bomb":
		size = Vector2(8, 8)
		tint = Color("ff6a2a")
	elif k == "lob":
		size = Vector2(8, 8)
		tint = Color("8fd13a")
	else:
		tint = Color("ff6ad5") if pry else Color("ff4040")
	add_to_group("enemy_projectiles")

func _physics_process(delta: float) -> void:
	life -= delta
	_age += delta
	if kind == "bomb":
		velocity.y += 700.0 * delta
	elif kind == "lob":
		velocity.y += 520.0 * delta
	var step := velocity * delta
	travelled += step.length()
	if life <= 0.0 or travelled > max_dist:
		queue_free()
		return
	if kind == "orb" or kind == "bomb" or kind == "lob":
		# Proyektil menembus platform one-way saat naik ke atas (tidak mentok di bawah platform!).
		# Untuk "lob" (asam Queen/Spitter & bola api Furnace), juga menembus platform jika pemain di lantai bawah.
		var mask := 1
		if kind == "bomb" and velocity.y > 0.0:
			mask = 17
		elif kind == "lob" and velocity.y > 0.0:
			var pl := get_tree().get_first_node_in_group("player")
			if pl != null and pl.global_position.y < 310.0 and global_position.y < pl.global_position.y + 4.0:
				mask = 17
		var q := PhysicsRayQueryParameters2D.create(global_position, global_position + step, mask)
		var hit := get_world_2d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			if kind == "bomb":
				global_position = hit.position
				_explode()
			elif kind == "lob":
				_land(hit.position)
			else:
				queue_free()
			return
	_trail.append(global_position)
	if _trail.size() > 6:
		_trail.pop_front()
	global_position += step
	var box: Rect2
	if kind == "wave":
		box = Rect2(global_position.x - size.x * 0.5, global_position.y - size.y, size.x, size.y)
	else:
		box = Rect2(global_position - size * 0.5, size)
	if reflected:
		_hit_enemies(box)
		queue_redraw()
		return
	var p := get_tree().get_first_node_in_group("player")
	if p and box.intersects(p.get_hurtbox()):
		if kind == "bomb":
			_explode()
			return
		if kind == "lob":
			p.receive_attack(damage, self, false)
			if pool_color.g > pool_color.r and p.has_method("apply_acid_coat"):
				p.apply_acid_coat(pool_burn, pool_color)
			Fx.explosion(global_position, 12.0, pool_color)
			_land(global_position, true)
			return
		var res: String = p.receive_attack(damage, self, blockable)
		if reflected:   # baru dipantulkan oleh blok sempurna: lanjut terbang balik ke penembak
			queue_redraw()
			return
		if res == "hit" or res == "blocked":
			queue_free()
			return
	queue_redraw()

## Lob (asam / bola api): selalu jatuh ke permukaan di bawahnya (tidak pernah melayang di udara!).
func _land(pos: Vector2, hit_player := false) -> void:
	var hz := get_tree().get_first_node_in_group("hazards")
	var land_pos := pos
	if hz:
		var mask := 17
		if hit_player:
			var pl := get_tree().get_first_node_in_group("player")
			if pl == null or pl.global_position.y >= 310.0:
				mask = 1   # pemain di lantai utama -> cairan langsung jatuh ke lantai bawah
		var q := PhysicsRayQueryParameters2D.create(pos + Vector2(0.0, -2.0), Vector2(pos.x, float(hz.floor_y) + 40.0), mask)
		var hit := get_world_2d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			land_pos = hit.position
		else:
			land_pos = Vector2(pos.x, float(hz.floor_y))
		hz.add_fire(land_pos.x, pool_w, 0.0, pool_burn, pool_dmg, pool_color, land_pos.y)
	if not hit_player:
		Fx.explosion(land_pos, 14.0, pool_color)
	queue_free()

## Bom / guguran batu: ledakan area kecil (atau pecahan batu + debu untuk guguran tambang).
func _explode() -> void:
	var is_rock := (skin == "batu" or skin == "puing")
	var is_big := (skin == "puing")
	if is_rock:
		var hz := get_tree().get_first_node_in_group("hazards")
		if hz != null and hz.has_method("add_rubble_impact"):
			hz.add_rubble_impact(global_position, is_big)
		Sfx.play("explosion", -9.0 if is_big else -11.0, 0.42 if is_big else 0.58)
		Fx.shake(3.2 if is_big else 1.8)
	else:
		Fx.explosion(global_position, 30.0, Color("ff9a3c"))
		Sfx.play("explosion", -6.0)
		Fx.shake(2.0)
	var p := get_tree().get_first_node_in_group("player")
	if p and not p.health.dead:
		var rad := 36.0 if is_big else 30.0
		var r := Rect2(global_position.x - rad, global_position.y - 34.0, rad * 2.0, 44.0)
		if r.intersects(p.get_hurtbox()):
			p.receive_attack(damage, self, false)
	queue_free()

## Blok sempurna pada peluru. Penembak kroco (Ranged) TIDAK terhuyung: pelurunya dipantulkan balik
## ke dia. Penembak boss tetap dikabari seperti dulu (Mirror menghitung blok sempurna beruntun).
func on_perfect_block() -> void:
	if reflected or not is_instance_valid(owner_enemy):
		return
	if kind == "orb" and not bool(owner_enemy.get("is_boss")):
		_reflect()
	elif owner_enemy.has_method("on_perfect_block"):
		owner_enemy.on_perfect_block()

## Balikkan peluru ke arah penembaknya, lebih cepat dan lebih sakit (GameConfig.ATTACK_READ.parry_reflect_*).
func _reflect() -> void:
	var cr: Dictionary = GameConfig.ATTACK_READ
	reflected = true
	blockable = false
	damage *= float(cr.parry_reflect_dmg)
	var tgt: Vector2 = owner_enemy.global_position + Vector2(0.0, -float(owner_enemy.height) * 0.5)
	var spd := maxf(velocity.length(), 120.0) * float(cr.parry_reflect_speed)
	velocity = (tgt - global_position).normalized() * spd
	life = 3.5
	travelled = 0.0
	tint = Color("7fdcff")
	_trail.clear()

## Peluru pantulan: kena musuh pertama yang dilewati (kroco saja; boss tidak ikut kena).
func _hit_enemies(box: Rect2) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or bool(e.get("dead")) or bool(e.get("is_boss")):
			continue
		if box.intersects(e.get_hurtbox()):
			e.take_hit(damage, velocity.normalized(), 0.0, Vector2.ZERO)
			Fx.ring(global_position, Color("7fdcff"))
			queue_free()
			return

func _draw() -> void:
	var pulse := sin(_age * 18.0)
	var ang := velocity.angle() if velocity.length_squared() > 1.0 else 0.0

	if skin != "" and _draw_skinned(ang, pulse):
		return
	if kind == "lob":
		_draw_lob(ang, pulse)
	elif kind == "bomb":
		_draw_bomb(ang)
	elif kind == "wave":
		if size.y >= 40.0:
			_draw_fire_wall()
		else:
			_draw_shockwave()
	else:
		_draw_orb(ang, pulse)

func _draw_skinned(ang: float, pulse: float) -> bool:
	if skin == "batu":
		# Guguran batu tambang (Reruntuhan Colossus)
		for i in _trail.size():
			var u := float(i + 1) / float(_trail.size() + 1)
			draw_circle(_trail[i] - global_position, 3.0 * u, Color(0.56, 0.48, 0.38, 0.28 * u))
		draw_set_transform(Vector2.ZERO, _age * 5.0, Vector2.ONE)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-6, -2), Vector2(-3, -6), Vector2(4, -5), Vector2(6, 1), Vector2(2, 6), Vector2(-4, 5)
		]), Color("2a221c"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(-4, -1), Vector2(-2, -4), Vector2(3, -3), Vector2(4, 1), Vector2(1, 4), Vector2(-3, 3)
		]), Color("7a6856"))
		draw_rect(Rect2(-2, -3, 3, 2), Color("b09a82"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return true
	if skin == "puing":
		# Bongkahan puing tambang besar (batu retak + potongan kayu balok penyangga)
		for i in _trail.size():
			var u := float(i + 1) / float(_trail.size() + 1)
			var tp := _trail[i] - global_position
			draw_circle(tp, 6.0 * u, Color(0.54, 0.46, 0.38, 0.26 * u))
			draw_rect(Rect2(tp.x + sin(float(i) * 2.1) * 5.0, tp.y, 2.0, 2.0), Color(0.68, 0.58, 0.48, 0.45 * u))
		draw_set_transform(Vector2.ZERO, _age * 2.8, Vector2.ONE)
		# Potongan balok kayu patah menancap di puing
		draw_rect(Rect2(-13, -3, 26, 5), Color("281b10"))
		draw_rect(Rect2(-12, -2, 24, 3), Color("6a482a"))
		# Bongkahan batu retak besar
		draw_colored_polygon(PackedVector2Array([
			Vector2(-11, -3), Vector2(-7, -10), Vector2(4, -11), Vector2(12, -4),
			Vector2(10, 7), Vector2(2, 10), Vector2(-9, 8)
		]), Color("261f1a"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(-9, -2), Vector2(-5, -8), Vector2(3, -9), Vector2(9, -3),
			Vector2(8, 5), Vector2(1, 8), Vector2(-7, 6)
		]), Color("6e5d4e"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(-7, -2), Vector2(-4, -7), Vector2(2, -7), Vector2(1, -1)
		]), Color("9c8872"))
		# Garis retakan gelap melintang di batu
		draw_line(Vector2(-3, -6), Vector2(1, 0), Color("261f1a"), 1.5)
		draw_line(Vector2(1, 0), Vector2(6, 4), Color("261f1a"), 1.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return true
	if skin == "pecahan_kaca":
		# Serpihan cermin berkilau bisa diblok (Laboratorium Mirror)
		var col := Color("7fdcff") if reflected else Color("e09aff")
		for i in _trail.size():
			var u := float(i + 1) / float(_trail.size() + 1)
			draw_circle(_trail[i] - global_position, 2.5 * u, Color(col, 0.35 * u))
		draw_set_transform(Vector2.ZERO, ang, Vector2.ONE)
		draw_circle(Vector2.ZERO, 7.5 + pulse * 0.5, Color(col, 0.25))
		draw_colored_polygon(PackedVector2Array([
			Vector2(8, 0), Vector2(0, -4.5), Vector2(-7, 0), Vector2(0, 4.5)
		]), Color("2a2240"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(6.5, 0), Vector2(0, -3.2), Vector2(-5.5, 0), Vector2(0, 3.2)
		]), col.lightened(0.25))
		draw_line(Vector2(-3, 0), Vector2(4, 0), Color.WHITE, 1.2)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return true
	var tex: Texture2D = SpriteLib.get_tex("res://assets/visuals/projectiles/mulyono/%s.png" % skin)
	if tex == null:
		return false
	var n := _trail.size()
	match skin:
		"kelapa":
			for i in n:
				var u := float(i + 1) / float(n + 1)
				draw_circle(_trail[i] - global_position, 2.6 * u, Color(0.55, 0.38, 0.22, 0.24 * u))
			draw_set_transform(Vector2.ZERO, _age * 6.5, Vector2.ONE)
			draw_texture(tex, -tex.get_size() * 0.5)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"durian":
			for i in n:
				var u := float(i + 1) / float(n + 1)
				draw_circle(_trail[i] - global_position, 2.8 * u, Color(0.68, 0.80, 0.24, 0.26 * u))
			draw_circle(Vector2.ZERO, 9.0 + pulse * 0.5, Color(0.76, 0.88, 0.28, 0.16))
			draw_set_transform(Vector2.ZERO, sin(_age * 10.0) * 0.18, Vector2.ONE)
			draw_texture(tex, -tex.get_size() * 0.5)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"buntelan":
			for i in n:
				var u := float(i + 1) / float(n + 1)
				var pt := _trail[i] - global_position
				draw_circle(pt, 4.0 * u, Color(0.45, 0.44, 0.48, 0.26 * u))
				draw_circle(pt, 2.4 * u, Color(1.0, 0.52, 0.14, 0.45 * u))
			draw_circle(Vector2.ZERO, 9.5 + pulse * 0.7, Color(1.0, 0.42, 0.12, 0.24))
			draw_set_transform(Vector2.ZERO, _age * 4.5, Vector2.ONE)
			draw_texture(tex, -tex.get_size() * 0.5)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_:   # akik_hijau / akik_merah (batu akik berkilau, tetap jelas bisa diblok)
			var gcol := Color("7fdcff") if reflected else (Color("48f098") if skin == "akik_hijau" else Color("ff5278"))
			for i in n:
				var u := float(i + 1) / float(n + 1)
				draw_circle(_trail[i] - global_position, 2.8 * u, Color(gcol, 0.34 * u))
			draw_circle(Vector2.ZERO, 8.2 + pulse * 0.7, Color(gcol, 0.28))
			if blockable and not reflected:
				draw_arc(Vector2.ZERO, 6.8 + pulse * 0.4, 0.0, TAU, 16, Color(1.0, 0.72, 0.92, 0.55), 1.0)
			var mod := Color("9beeff") if reflected else Color.WHITE
			draw_texture(tex, -tex.get_size() * 0.5, mod)
			# Kilau bintang kecil berdenyut di permukaan batu akik
			var sp := 2.4 + pulse * 0.9
			draw_line(Vector2(-2.0 - sp, -2.0), Vector2(-2.0 + sp, -2.0), Color(1, 1, 1, 0.85), 1.0)
			draw_line(Vector2(-2.0, -2.0 - sp), Vector2(-2.0, -2.0 + sp), Color(1, 1, 1, 0.85), 1.0)
	return true

func _draw_orb(ang: float, pulse: float) -> void:
	# Jejak plasma meruncing di belakang proyektil
	var n := _trail.size()
	for i in n:
		var u := float(i + 1) / float(n + 1)
		var pt := _trail[i] - global_position
		draw_circle(pt, 3.2 * u, Color(tint, 0.34 * u))
	# Badan baut plasma aerodinamis searah kecepatan (pink=bisa diblok, merah=hindari)
	draw_set_transform(Vector2.ZERO, ang, Vector2.ONE)
	draw_circle(Vector2.ZERO, 7.5 + pulse * 0.6, Color(tint, 0.22))
	var outer := PackedVector2Array([
		Vector2(8.0, 0.0), Vector2(1.0, -4.2), Vector2(-7.5, -1.8),
		Vector2(-9.5, 0.0), Vector2(-7.5, 1.8), Vector2(1.0, 4.2)
	])
	draw_colored_polygon(outer, tint.darkened(0.35))
	var mid := PackedVector2Array([
		Vector2(6.5, 0.0), Vector2(0.8, -3.0), Vector2(-6.0, 0.0), Vector2(0.8, 3.0)
	])
	draw_colored_polygon(mid, tint.lightened(0.12))
	var core := PackedVector2Array([
		Vector2(4.5, 0.0), Vector2(0.5, -1.6), Vector2(-2.5, 0.0), Vector2(0.5, 1.6)
	])
	draw_colored_polygon(core, Color(1.0, 0.96, 1.0, 0.96))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_lob(ang: float, pulse: float) -> void:
	var is_acid := tint.g > tint.r
	var n := _trail.size()
	for i in n:
		var u := float(i + 1) / float(n + 1)
		var pt := _trail[i] - global_position
		if is_acid:
			# Tetesan lendir asam mengikuti lintasan parabola
			draw_circle(pt + Vector2(0.0, (1.0 - u) * 2.5), 2.4 * u, Color(tint, 0.58 * u))
		else:
			# Ekor api & bara menyala di belakang bola api
			draw_circle(pt, 4.2 * u, Color(1.0, 0.38, 0.12, 0.42 * u))
			draw_circle(pt, 2.2 * u, Color(1.0, 0.82, 0.32, 0.55 * u))

	draw_set_transform(Vector2.ZERO, ang, Vector2.ONE)
	if is_acid:
		# Gumpalan cairan asam organik memanjang searah gerak + kilau basah
		draw_circle(Vector2.ZERO, 7.5 + pulse * 0.5, Color(tint, 0.22))
		var blob := PackedVector2Array([
			Vector2(6.5, 0.0), Vector2(4.0, -4.2), Vector2(-1.5, -4.5),
			Vector2(-7.5, -1.8), Vector2(-9.0, 0.0), Vector2(-7.5, 1.8),
			Vector2(-1.5, 4.5), Vector2(4.0, 4.2)
		])
		draw_colored_polygon(blob, tint.darkened(0.42))
		var inner := PackedVector2Array([
			Vector2(5.2, 0.0), Vector2(3.0, -3.0), Vector2(-1.5, -3.2),
			Vector2(-6.0, 0.0), Vector2(-1.5, 3.2), Vector2(3.0, 3.0)
		])
		draw_colored_polygon(inner, tint.lightened(0.15))
		draw_circle(Vector2(2.0, -1.4), 1.5, Color("f4ffd2"))
		draw_circle(Vector2(-6.5, 3.8), 1.3, Color(tint, 0.85))
	else:
		# Bola api meteor dengan ekor jilatan api
		draw_circle(Vector2.ZERO, 8.5 + pulse * 0.7, Color(1.0, 0.36, 0.10, 0.28))
		var flame := PackedVector2Array([
			Vector2(7.0, 0.0), Vector2(3.0, -4.8), Vector2(-3.0, -4.0),
			Vector2(-10.5, -2.0 + pulse * 1.1), Vector2(-7.0, 0.0),
			Vector2(-10.5, 2.0 - pulse * 1.1), Vector2(-3.0, 4.0), Vector2(3.0, 4.8)
		])
		draw_colored_polygon(flame, Color("d93814"))
		draw_circle(Vector2(1.0, 0.0), 4.0, Color("ff8c24"))
		draw_circle(Vector2(2.2, 0.0), 2.2, Color("fff4b0"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_bomb(ang: float) -> void:
	# Jejak asap tipis di belakang bom jatuh
	var n := _trail.size()
	for i in n:
		var u := float(i + 1) / float(n + 1)
		var pt := _trail[i] - global_position
		draw_circle(pt, 3.2 * (1.2 - u * 0.4), Color(0.55, 0.58, 0.68, 0.22 * u))

	draw_set_transform(Vector2.ZERO, ang, Vector2.ONE)
	draw_circle(Vector2.ZERO, 7.5, Color(1.0, 0.30, 0.14, 0.22))
	# Sirip ekor penstabil bom
	var fins := PackedVector2Array([
		Vector2(-8.0, -4.5), Vector2(-3.5, -2.5), Vector2(-3.5, 2.5), Vector2(-8.0, 4.5), Vector2(-6.5, 0.0)
	])
	draw_colored_polygon(fins, Color("383e4e"))
	# Badan mortir / bom logam gelap
	var body := PackedVector2Array([
		Vector2(6.5, 0.0), Vector2(4.0, -3.4), Vector2(-4.5, -3.2),
		Vector2(-6.0, 0.0), Vector2(-4.5, 3.2), Vector2(4.0, 3.4)
	])
	draw_colored_polygon(body, Color("1a1d26"))
	draw_line(Vector2(-3.5, -2.0), Vector2(3.5, -2.0), Color("566078"), 1.2)
	# Strip bahaya kuning-oranye + lampu pemicu merah berkedip di hidung bom
	draw_rect(Rect2(-1.5, -3.0, 2.2, 6.0), Color("d98a2b"))
	var blink := int(_age * 16.0) % 2 == 0
	draw_circle(Vector2(4.2, 0.0), 2.3 if blink else 1.5, Color("ff3b3b"))
	if blink:
		draw_circle(Vector2(4.2, 0.0), 1.0, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_shockwave() -> void:
	# Gelombang kejut tanah yang condong ke arah gerak + pecahan aspal & kilau energi
	var dir := 1.0 if velocity.x >= 0.0 else -1.0
	var hw := size.x * 0.5
	var h := size.y
	var bob := sin(_age * 24.0) * 1.5
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(dir, 1.0))
	# Sorot cahaya bawah gelombang
	draw_rect(Rect2(-hw - 4.0, -4.0, size.x + 8.0, 6.0), Color(tint, 0.25))
	# Puncak gelombang tanah & energi condong ke depan
	var crest := PackedVector2Array([
		Vector2(-hw - 3.0, 0.0), Vector2(-hw + 2.0, -h * 0.52),
		Vector2(-2.0, -h * 0.85), Vector2(hw * 0.55, -h - 3.0 + bob),
		Vector2(hw + 2.0, -h * 0.55), Vector2(hw, 0.0)
	])
	draw_colored_polygon(crest, tint.darkened(0.28))
	var mid := PackedVector2Array([
		Vector2(-hw + 2.0, 0.0), Vector2(0.0, -h * 0.72),
		Vector2(hw * 0.55, -h + 1.0 + bob), Vector2(hw - 2.0, 0.0)
	])
	draw_colored_polygon(mid, tint.lightened(0.15))
	var core := PackedVector2Array([
		Vector2(-2.0, 0.0), Vector2(hw * 0.45, -h * 0.65 + bob), Vector2(hw - 3.0, 0.0)
	])
	draw_colored_polygon(core, Color("fff0b8"))
	# Pecahan batu/aspal kecil berhamburan di belakang puncak gelombang
	draw_rect(Rect2(-hw - 6.0, -6.0 - absf(bob), 3.0, 2.5), Color("363d4f"))
	draw_rect(Rect2(-hw - 1.0, -11.0 + bob, 2.5, 2.5), Color("4f5870"))
	draw_circle(Vector2(-hw - 4.0, -2.5), 2.5, Color(0.7, 0.62, 0.52, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_fire_wall() -> void:
	# Dinding api Furnace tinggi (~75px) yang menderu & condong ke arah gerak
	var dir := 1.0 if velocity.x >= 0.0 else -1.0
	var hw := size.x * 0.5
	var h := size.y
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(dir, 1.0))
	# Cahaya api lebar menyinari sekitar
	draw_rect(Rect2(-hw - 8.0, -h, size.x + 14.0, h), Color(1.0, 0.32, 0.08, 0.20))
	# Badan jilatan api utama bertingkat
	var segs := 6
	var outer := PackedVector2Array([Vector2(-hw - 4.0, 0.0)])
	for i in range(segs + 1):
		var u := float(i) / float(segs)
		var yy := -h * u
		var sway := sin(_age * 16.0 + u * 8.0) * 4.0
		outer.append(Vector2(-hw - 2.0 - (1.0 - u) * 5.0 + sway, yy))
	outer.append(Vector2(hw * 0.3 + sin(_age * 14.0) * 3.0, -h - 6.0))
	for i in range(segs, -1, -1):
		var u := float(i) / float(segs)
		var yy := -h * u
		var wave := sin(_age * 18.0 + u * 7.0) * 3.0
		outer.append(Vector2(hw + sin(u * PI) * 5.0 + wave, yy))
	outer.append(Vector2(hw, 0.0))
	draw_colored_polygon(outer, Color("c92a10"))

	# Lapisan api oranye terang di dalam
	var mid := PackedVector2Array([
		Vector2(-hw * 0.6, 0.0), Vector2(-hw * 0.5 + sin(_age * 15.0) * 3.0, -h * 0.55),
		Vector2(hw * 0.25, -h * 0.92), Vector2(hw * 0.85, -h * 0.45), Vector2(hw * 0.75, 0.0)
	])
	draw_colored_polygon(mid, Color("ff7a1c"))
	# Inti kuning-putih menyala
	var core := PackedVector2Array([
		Vector2(-hw * 0.2, 0.0), Vector2(hw * 0.15, -h * 0.70), Vector2(hw * 0.55, 0.0)
	])
	draw_colored_polygon(core, Color("fff2a6"))
	# Bara beterbangan di belakang dinding api
	for i in 5:
		var ep := fmod(_age * 2.4 + float(i) * 0.21, 1.0)
		var ex := -hw - 4.0 - ep * 18.0
		var ey := -h * (0.15 + float(i) * 0.17) + sin(ep * 8.0 + float(i)) * 4.0
		draw_rect(Rect2(ex, ey, 2.2, 2.2), Color(1.0, 0.82, 0.30, 1.0 - ep))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
