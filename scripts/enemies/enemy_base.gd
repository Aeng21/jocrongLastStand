extends CharacterBody2D
## Dasar semua musuh. Mengurus health, gravitasi, knockback, stagger, stun, kematian,
## urutan serangan (windup -> execute -> recover) dan gambar overlay.
## Tiap tipe musuh mengisi: _init (type_id), _ai, _execute, _draw_sprite.

signal died(enemy)

const GRAVITY := 1100.0
const Nav := preload("res://scripts/arena/nav.gd")
const PINK := Color("ff6ad5")
const RED := Color("ff3030")
const PINK_HEAVY := Color("ff9a3c")

var type_id := ""
var cfg: Dictionary = {}
var health: HealthComponent
var hp_mult := 1.0
var speed_mult := 1.0
var aggression := 1.0     # <1 = windup/cooldown lebih cepat (wave tinggi)
var facing := -1
var state := "idle"
var state_t := 0.0
var cd := 0.5
var attack_kind := ""
var telegraph := 0        # 0 tidak ada, 1 bisa diblok perisai (pink), 2 tidak bisa (merah), 3 bisa diblok tapi berat (biaya x3)
var stagger_left := 0.0
var stun_left := 0.0
var dead := false
var width := 22.0
var height := 44.0
var poise := 0.0
var player: Node2D = null
var flying := false       # true = tidak terkena gravitasi (drone)
var is_boss := false
var is_dummy := false     # Mode Develop: kroco latihan (tidak ikut hitungan wave, bisa dispawn/despawn bebas)
var dummy_immortal := true # Mode Develop: true = kebal mati, false = bisa mati normal
var dummy_passive := false # Mode Develop: true = diam sebagai sasaran combo, false = ikut menyerang
var _dummy_regen_t := 0.0
var climb_range := 70.0   # 0 = tidak menavigasi platform (mis. musuh jarak jauh)
var boss_climb := false   # boss yang cukup kecil boleh memanjat platform seperti kroco (Duelist)
var _jump_cd := 0.0
var _air_t := 0.0
var _air_dir := 0
var _last_player_pos := Vector2.ZERO   # posisi terakhir pemain saat menginjak permukaan
var _dropping := false    # sedang terjun dari atas, belum mendarat
var _flash := 0.0
var _anim := 0.0
var _knock_x := 0.0
var _interrupt_cd := 0.0
var _dead_t := 0.0
# Data khusus animasi halus (tidak memengaruhi timing / logika gameplay)
var windup_total := 0.5
var recover_total := 0.4
var last_attack := ""
var attack_fx_t := 0.0
var attack_fx_total := 0.36
var hit_jolt := 0.0
var _walk_phase := 0.0
var _walk_blend := 0.0

# ---------- hook untuk subclass ----------
func _ai(_delta: float) -> void:
	pass

func _execute(_kind: String) -> float:
	return 0.4   # durasi recover

func _cancel_attack() -> void:
	pass

func _draw_sprite() -> void:
	pass

func _damage_mult(_dir: Vector2, _hit_pos: Vector2, _armor_pierce: float) -> float:
	return 1.0

## Aksi khusus bawaan boss (nama diawali "@"); -1 = bukan aksi khusus, pakai _execute.
func _special_execute(_kind: String) -> float:
	return -1.0

## Batas damage satu pukulan (boss: gerbang fase).
func _clamp_damage(dmg: float) -> float:
	return dmg

## Area kena peluru, disesuaikan dengan gambar sprite (badan tidak selalu di tengah tekstur dan
## sering lebih lebar dari kotak gerak). [geser_x (arah hadap kanan), lebar, tinggi] dalam piksel.
## Kotak gerak (width/height) tetap dipakai untuk fisika & serangan musuh itu sendiri.
const HURT := {
	"ranged": [0.0, 21.0, 46.0], "armored": [3.0, 26.0, 46.0], "fast": [0.0, 24.0, 34.0],
	"flyer": [0.0, 37.0, 26.0], "bloater": [0.0, 28.0, 37.0], "phantom": [0.0, 21.0, 48.0],
	"matron": [0.0, 73.0, 53.0], "hunter": [0.0, 21.0, 40.0], "summoner": [0.0, 25.0, 48.0],
	"berserker": [4.0, 26.0, 46.0], "duelist": [0.0, 27.0, 48.0], "queen": [-2.0, 110.0, 90.0],
	"colossus": [2.0, 90.0, 161.0], "furnace": [0.0, 70.0, 111.0], "primewarden": [0.0, 50.0, 92.0],
	"sovereign": [-14.0, 24.0, 59.0], "architect": [0.0, 50.0, 107.0], "warden": [0.0, 55.0, 86.0],
}
const HURT_PAD := Vector2(4.0, 3.0)   # kelonggaran setebal jejak peluru
var _hurt_area: Area2D
var _hurt_shape: RectangleShape2D

## Kotak kena peluru/pisau di koordinat dunia.
func get_hit_rect() -> Rect2:
	var h: Array = HURT.get(type_id, [0.0, width, height])
	var w := maxf(float(h[1]), width) + HURT_PAD.x
	var hh := maxf(float(h[2]), height) + HURT_PAD.y
	var cx := global_position.x + float(h[0]) * float(facing if facing != 0 else 1)
	return Rect2(cx - w * 0.5, global_position.y - hh, w, hh)

func _sync_hurtbox() -> void:
	if _hurt_area == null:
		return
	var r := get_hit_rect()
	_hurt_shape.size = r.size
	_hurt_area.position = r.get_center() - global_position

# ---------- siklus hidup ----------
func _ready() -> void:
	cfg = GameConfig.ENEMIES[type_id]
	width = float(cfg.width)
	height = float(cfg.height)
	poise = float(cfg.get("poise", 0.0))
	collision_layer = 0   # peluru mengenai Area hurtbox (layer 3), bukan kotak gerak
	collision_mask = 17   # dunia (1) + platform (16)
	add_to_group("enemies")
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(width, height)
	cs.shape = sh
	cs.position = Vector2(0.0, -height * 0.5)
	add_child(cs)
	_hurt_area = Area2D.new()
	_hurt_area.name = "Hurtbox"
	_hurt_area.collision_layer = 4
	_hurt_area.collision_mask = 0
	_hurt_area.monitoring = false
	_hurt_area.monitorable = false
	var hcs := CollisionShape2D.new()
	_hurt_shape = RectangleShape2D.new()
	hcs.shape = _hurt_shape
	_hurt_area.add_child(hcs)
	add_child(_hurt_area)
	_sync_hurtbox()
	health = HealthComponent.new()
	health.max_health = float(cfg.hp) * hp_mult
	add_child(health)
	health.died.connect(_die)
	cd = randf_range(0.4, 1.0)

func spd() -> float:
	return float(cfg.speed) * speed_mult

func get_hurtbox() -> Rect2:
	return Rect2(global_position.x - width * 0.5, global_position.y - height, width, height)

func _physics_process(delta: float) -> void:
	_sync_hurtbox()
	if dead:
		_dead_t -= delta
		velocity.y += GRAVITY * delta
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		move_and_slide()
		modulate.a = clampf(_dead_t / 0.6, 0.0, 1.0)
		queue_redraw()
		if _dead_t <= 0.0:
			queue_free()
		return

	_anim += delta
	_flash = maxf(_flash - delta, 0.0)
	attack_fx_t = maxf(attack_fx_t - delta, 0.0)
	hit_jolt = maxf(hit_jolt - delta * 7.0, 0.0)
	var spd_x := absf(velocity.x)
	if spd_x > 6.0 and (flying or is_on_floor()):
		_walk_blend = move_toward(_walk_blend, 1.0, delta * 9.0)
		var stride_rate := clampf(spd_x * 0.135, 5.5, 16.0)
		_walk_phase += delta * stride_rate
	else:
		_walk_blend = move_toward(_walk_blend, 0.0, delta * 10.0)
	cd = maxf(cd - delta, 0.0)
	_interrupt_cd = maxf(_interrupt_cd - delta, 0.0)
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
	var player_alive: bool = player != null and not player.health.dead

	if stagger_left > 0.0 or stun_left > 0.0:
		state = "stagger" if stagger_left > 0.0 else "stun"
		stagger_left = maxf(stagger_left - delta, 0.0)
		stun_left = maxf(stun_left - delta, 0.0)
		velocity.x = 0.0
		if stagger_left <= 0.0 and stun_left <= 0.0:
			state = "idle"
	elif state == "windup":
		state_t -= delta
		velocity.x = 0.0
		if state_t <= 0.0:
			telegraph = 0
			state = "attack"
			last_attack = attack_kind
			attack_fx_t = attack_fx_total
			EnemyVisuals.on_attack_execute(self, attack_kind)
			var rec: float = _special_execute(attack_kind)
			if rec < 0.0:
				rec = _execute(attack_kind)
			if state == "attack":
				state = "recover"
				state_t = rec * aggression
				recover_total = maxf(state_t, 0.05)
	elif state == "recover":
		state_t -= delta
		velocity.x = 0.0
		if state_t <= 0.0:
			state = "idle"
	elif player_alive and not _dropping:
		if is_dummy and dummy_passive:
			_face_player()
			velocity.x = 0.0
			if flying:
				velocity.y = 0.0
		else:
			_ai(delta)
	else:
		velocity.x = 0.0

	if is_dummy and dummy_immortal and health:
		if _dummy_regen_t > 0.0:
			_dummy_regen_t = maxf(_dummy_regen_t - delta, 0.0)
		elif health.current < health.max_health:
			health.current = minf(health.current + health.max_health * 1.2 * delta, health.max_health)

	_jump_cd = maxf(_jump_cd - delta, 0.0)
	if player_alive and not flying and (not is_boss or boss_climb) and not _dropping and climb_range > 0.0 \
			and not (is_dummy and dummy_passive) and is_on_floor() and (state == "idle" or state == "chase"):
		_navigate()
	if _air_t > 0.0:
		_air_t -= delta
		velocity.x = _air_dir * spd()   # selama lompatan naik: lurus ke atas (0) atau ayun ke permukaan sebelah
	if flying and state in ["windup", "recover", "stagger", "stun"]:
		velocity.y = 0.0
	velocity.x += _knock_x
	_knock_x = move_toward(_knock_x, 0.0, 900.0 * delta)
	if not flying:
		velocity.y += GRAVITY * delta
	move_and_slide()
	if _dropping and is_on_floor():
		_dropping = false
		Fx.explosion(global_position, 16.0, Color("8a8a8a"))
		Fx.shake(1.5)
	_separate(delta)
	queue_redraw()

## Jika pemain berada di permukaan lebih tinggi, cari jalan lewat tangga: naik satu tingkat
## demi satu tingkat dengan lompatan yang sama tingginya dengan lompatan pemain.
func _navigate() -> void:
	var arena := get_tree().get_first_node_in_group("arena")
	if arena == null:
		return
	var surfs: Array = arena.get_surfaces()
	if player.is_on_floor():
		_last_player_pos = player.global_position
	var target := Nav.surface_at(surfs, _last_player_pos)
	var mine := Nav.surface_at(surfs, global_position)
	if mine < 0 or target < 0 or mine == target:
		return
	var step := Nav.next_step(surfs, mine, target)
	if step < 0:
		return
	var cur: Dictionary = surfs[mine]
	var nxt: Dictionary = surfs[step]
	if float(nxt.y) >= float(cur.y):
		return   # turun / sejajar: AI biasa berjalan mengejar lalu jatuh sendiri
	var lp := Nav.launch_point(cur, nxt, global_position.x)
	var tx: float = lp.x
	if absf(global_position.x - tx) > 5.0:
		facing = 1 if tx > global_position.x else -1
		velocity.x = facing * spd()
	else:
		velocity.x = 0.0
		if _jump_cd <= 0.0:
			velocity.y = float(GameConfig.PLAYER.jump_velocity)   # sama dengan lompatan pemain
			_jump_cd = 0.5
			_air_dir = int(lp.dir)
			_air_t = 0.7

func _separate(delta: float) -> void:
	for o in get_tree().get_nodes_in_group("enemies"):
		if o == self:
			continue
		var dx: float = global_position.x - o.global_position.x
		if absf(dx) < 12.0:
			global_position.x += (signf(dx) if dx != 0.0 else 1.0) * 30.0 * delta

# ---------- helper aksi ----------
func _face_player() -> void:
	facing = 1 if player.global_position.x >= global_position.x else -1

func _dx() -> float:
	return player.global_position.x - global_position.x

## >1 = windup BERIKUTNYA diperlambat sekali (dipakai boss untuk memperkenalkan serangan baru).
var windup_scale := 1.0

func _begin_windup(kind: String, t: float, blockable: bool, show := true, heavy := false) -> void:
	state = "windup"
	var tel := (3 if heavy else 1) if blockable else 2
	# windup minimum: serangan selalu bisa direaksi, berapa pun agresi wave-nya
	state_t = maxf(t * aggression, Balance.windup_floor(is_boss, tel)) * windup_scale
	windup_total = maxf(state_t, 0.05)
	windup_scale = 1.0
	attack_kind = kind
	last_attack = kind
	telegraph = tel if show else 0

func _melee_hit(reach: float, dmg: float, blockable: bool, heavy := false) -> String:
	var x0 := global_position.x + facing * width * 0.5
	var r := Rect2(x0 if facing > 0 else x0 - reach, global_position.y - height, reach, height)
	if not r.intersects(player.get_hurtbox()):
		return "miss"
	return player.receive_attack(dmg, self, blockable, heavy)

func shoot(offset_y: float, dir: Vector2, speed: float, dmg: float, blockable: bool) -> void:
	var p: Node2D = preload("res://scripts/projectiles/enemy_projectile.gd").new()
	get_parent().add_child(p)
	p.global_position = global_position + Vector2(facing * width * 0.5, offset_y)
	p.setup(dir, speed, dmg, blockable, "orb")
	p.owner_enemy = self
	Sfx.play("enemy_shot", -8.0)

# ---------- menerima efek ----------
func take_hit(damage: float, dir: Vector2, knockback := 0.0, hit_pos := Vector2.ZERO,
		armor_pierce := 0.0, crit_mult := 1.5, interrupt_t := 0.0) -> void:
	if dead:
		return
	# Interupsi (handgun): peluru memutus windup pink milik musuh non-poise; ada cooldown per musuh.
	var interrupted := false
	if interrupt_t > 0.0 and state == "windup" and telegraph == 1 and poise < 0.5 and _interrupt_cd <= 0.0:
		interrupted = true
	var m := _damage_mult(dir, hit_pos, armor_pierce)
	var dmg := damage * m
	var crit := false
	if hit_pos != Vector2.ZERO and hit_pos.y < global_position.y - height * 0.78:
		dmg *= crit_mult
		crit = true
	if stagger_left > 0.0:
		dmg *= 1.25
	# Perk Eksekutor: peluru (punya titik kena) ke musuh terhuyung/stun lebih sakit
	if hit_pos != Vector2.ZERO and (stagger_left > 0.0 or stun_left > 0.0) and Progress.has_perk("executioner"):
		dmg *= 1.0 + float(GameConfig.PERKS.executioner.value)
	if crit:
		Stats.on_headshot()
	var pos := global_position + Vector2(0.0, -height - 6.0)
	if m < 0.5 and not crit:
		Fx.popup(pos, "BLOCK", Color("9aa3ad"))
	else:
		Fx.popup(pos, str(int(round(dmg))), Color("ffb24a") if crit else Color.WHITE)
	_flash = 0.07
	hit_jolt = 1.0
	_knock_x = clampf(_knock_x + dir.x * knockback * (1.0 - poise), -220.0, 220.0)
	Sfx.play("hit", -6.0)
	dmg = _clamp_damage(dmg)
	if is_dummy and dummy_immortal:
		_dummy_regen_t = 1.6
		var applied := minf(dmg, maxf(health.current - 1.0, 0.0))
		if applied > 0.0:
			health.take_damage(applied)
		_notify_fury("on_damage_dealt", dmg)
	elif health.take_damage(dmg):
		_notify_fury("on_damage_dealt", dmg)
	# headshot membuat musuh biasa terhuyung sebentar -> peluang pisau (Q)
	if crit and not dead and poise < 0.5:
		stagger(0.6)
	elif interrupted and not dead:
		stagger(interrupt_t)
		_interrupt_cd = 1.2
		Fx.popup(global_position + Vector2(0.0, -height - 22.0), "TERPUTUS", Color("ffd36b"))

func stagger(t: float) -> void:
	if dead:
		return
	stagger_left = maxf(stagger_left, t)
	telegraph = 0
	state = "stagger"
	_cancel_attack()

func stun(t: float) -> void:
	if dead:
		return
	stun_left = maxf(stun_left, t * float(cfg.get("stun_scale", 1.0)))
	telegraph = 0
	state = "stun"
	_cancel_attack()

## Dipanggil saat pemain memblok serangan musuh ini dengan "blok sempurna" (default: tanpa efek).
func on_perfect_block() -> void:
	pass

func _die() -> void:
	if is_dummy and dummy_immortal:
		if health:
			health.dead = false
			health.current = maxf(health.current, 1.0)
		return
	dead = true
	state = "dead"
	telegraph = 0
	collision_layer = 0
	if _hurt_area:
		_hurt_area.set_deferred("collision_layer", 0)
	remove_from_group("enemies")
	if is_in_group("dev_dummies"):
		remove_from_group("dev_dummies")
	velocity = Vector2(-facing * 60.0, -150.0)
	_dead_t = 0.6
	Fx.explosion(global_position + Vector2(0.0, -height * 0.5), 18.0, Color("a02020"))
	Sfx.play("enemy_death", -4.0)
	_notify_fury("on_kill", self)
	died.emit(self)

## Laporkan damage/kill ke bar Mode Murka pemain.
func _notify_fury(method: String, arg) -> void:
	var p := get_tree().get_first_node_in_group("player")
	if p and p.get("fury"):
		p.fury.call(method, arg)

# ---------- gambar ----------
const EnemyVisuals := preload("res://scripts/components/enemy_visuals.gd")
var _outline := false     # true saat menggambar lapisan kontur (siluet gelap)

func _col(c: Color) -> Color:
	if _outline:
		return Color(0.03, 0.03, 0.06, c.a)
	return Color.WHITE if _flash > 0.0 else c

func _draw() -> void:
	if EnemyVisuals.draw_enemy(self):
		return
	var s := facing if facing != 0 else 1
	if not dead:
		# kontur pixel-art 1px: gambar siluet gelap digeser ke 4 arah, lalu sprite asli di atasnya
		_outline = true
		for off in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			draw_set_transform(off, 0.0, Vector2(s, 1.0))
			_draw_sprite()
		_outline = false
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, 1.0))
	_draw_sprite()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if dead:
		return
	if telegraph > 0:
		var c := RED if telegraph == 2 else (PINK_HEAVY if telegraph == 3 else PINK)
		draw_rect(Rect2(-2, -height - 18, 4, 9), c)
		draw_rect(Rect2(-2, -height - 7, 4, 4), c)
	if stagger_left > 0.0 or stun_left > 0.0:
		for i in 3:
			var a := _anim * 6.0 + i * TAU / 3.0
			draw_rect(Rect2(cos(a) * 9.0 - 1.5, -height - 8.0 + sin(a) * 3.0, 3, 3), Color("ffe36b"))
	if health and health.current < health.max_health and health.max_health < 500.0 and not is_boss:
		var w := width + 4.0
		draw_rect(Rect2(-w * 0.5, -height - 10, w, 2), Color("222222"))
		draw_rect(Rect2(-w * 0.5, -height - 10, w * health.current / health.max_health, 2), Color("c94b4b"))
	if is_boss:
		EnemyVisuals.draw_boss_marker(self, type_id, _anim)
	elif bool(get("is_dummy")):
		EnemyVisuals.draw_dummy_marker(self, _anim)
