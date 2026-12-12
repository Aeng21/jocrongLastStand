extends Node2D
## Item di lantai: ammo (per jenis senjata) / heal / frag / flash / cash. Diambil dengan mendekat.

const SpriteLib := preload("res://scripts/components/sprite_lib.gd")

const PICKUP_TEX := {
	"ammo": "res://assets/visuals/items/pickup_ammo.png",
	"cash": "res://assets/visuals/items/pickup_cash.png",
	"heal": "res://assets/visuals/items/pickup_heal.png",
	"frag": "res://assets/visuals/items/pickup_frag.png",
	"flash": "res://assets/visuals/items/pickup_flash.png",
}

## Daftar sprite visual mata uang Rupiah (logika nilai/konversi mata uang tetap diatur terpisah).
const CURRENCY_TEX := {
	1000: "res://assets/visuals/currency/1000.png",
	2000: "res://assets/visuals/currency/2000.png",
	5000: "res://assets/visuals/currency/5000.png",
	10000: "res://assets/visuals/currency/10000.png",
	20000: "res://assets/visuals/currency/20000.png",
	50000: "res://assets/visuals/currency/50000.png",
	100000: "res://assets/visuals/currency/100000.png",
}

const CURRENCY_GLOW := {
	1000: Color("ffe247"),
	2000: Color("cbd8ea"),
	5000: Color("ff963a"),
	10000: Color("cc6eff"),
	20000: Color("36e878"),
	50000: Color("3cb4ff"),
	100000: Color("ff4a6b"),
}

## Pecahan yang ditampilkan mengikuti nilai Rupiah pickup (satuan game x RUPIAH_PER_UNIT).
func _cash_denom() -> int:
	var rupiah := value * int(GameConfig.RUPIAH_PER_UNIT)
	for d in [100000, 50000, 20000, 10000, 5000, 2000]:
		if rupiah >= d:
			return d
	return 1000

func _cash_visual_path() -> String:
	return String(CURRENCY_TEX.get(_cash_denom(), CURRENCY_TEX[1000]))

const WEAPON_COLORS := {
	"handgun": Color("ffd36b"), "tmp": Color("ffa24a"),
	"shotgun": Color("e05a4a"), "sniper": Color("7fdcff"),
}

var type := "ammo"
var weapon := ""
var value := 0
var life := float(GameConfig.PICKUP_LIFE.item)
var _t := 0.0

# Performa: gambar item (glow, ikon, teks) dibuat SEKALI di node anak, lalu tiap frame hanya
# digeser naik-turun. Dulu semuanya (termasuk teks) digambar ulang 60x per detik per item.
var _glow_rect: Node2D    # sorot cahaya vertikal (berdenyut lewat modulate)
var _glow_circle: Node2D  # lingkaran cahaya
var _shadow: Node2D       # bayangan lantai (diam)
var _body: Node2D         # ikon + garis ammo + label
var _glow_col := Color("ffd36b")
var _tex: Texture2D
var _lbl := ""
var _player: Node = null
var _configured := false   # gambar baru disiapkan setelah setup() (item selalu di-setup sesudah add_child)

func setup(t: String, w := "", v := 0) -> void:
	type = t
	weapon = w
	value = v
	life = float(GameConfig.PICKUP_LIFE.cash if t == "cash" else GameConfig.PICKUP_LIFE.item)
	if t == "ammo" and not GameConfig.WEAPONS.has(weapon):
		weapon = String(Settings.slots[0])
	_configured = true
	if _body != null:
		_apply_visual()

func _ready() -> void:
	add_to_group("pickups")
	_glow_rect = _make_layer(_draw_glow_rect)
	_glow_circle = _make_layer(_draw_glow_circle)
	_shadow = _make_layer(_draw_shadow)
	_body = _make_layer(_draw_body)
	if _configured:
		_apply_visual()
	_update_anim()

func _make_layer(fn: Callable) -> Node2D:
	var n := Node2D.new()
	n.draw.connect(fn)
	add_child(n)
	return n

## Hitung warna / tekstur / teks sekali (hanya berubah lewat setup).
func _apply_visual() -> void:
	_glow_col = WEAPON_COLORS.get(weapon, Color("ffd36b")) if type == "ammo" else (
		Color("4ce67a") if type == "heal" else (
		Color("6ee8ff") if type == "flash" else (
		Color("ff8c42") if type == "frag" else CURRENCY_GLOW.get(_cash_denom(), Color("ffd36b")))))
	var tex_path: String = _cash_visual_path() if type == "cash" else String(PICKUP_TEX.get(type, PICKUP_TEX["ammo"]))
	_tex = SpriteLib.get_tex(tex_path)
	_lbl = _label()
	for n in [_glow_rect, _glow_circle, _shadow, _body]:
		n.queue_redraw()

## Gerak naik-turun, denyut cahaya & kedip sebelum hilang (sama dengan versi lama).
func _update_anim() -> void:
	visible = not (life < float(GameConfig.PICKUP_LIFE.blink) and int(life * 6.0) % 2 == 0)
	var y := -10.0 + sin(_t * 4.2) * 2.2
	_glow_rect.position.y = y
	_glow_rect.modulate.a = 0.08 + 0.04 * sin(_t * 5.0)
	_glow_circle.position.y = y
	_body.position.y = y

## Ganti wave: sisa waktu dipercepat -> berkedip lalu hilang, sama persis dengan item yang habis waktunya.
func expire_now() -> void:
	life = minf(life, float(GameConfig.PICKUP_LIFE.wave_fade))

func _physics_process(delta: float) -> void:
	_t += delta
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if _player == null or not is_instance_valid(_player) or not _player.is_inside_tree():
		_player = get_tree().get_first_node_in_group("player")
	var p := _player
	if p and not p.health.dead and global_position.distance_to(p.global_position + Vector2(0.0, -18.0)) < 26.0:
		if p.collect(type, weapon, value):
			Sfx.play("pickup", -4.0)
			Fx.popup(global_position + Vector2(0.0, -26.0), p.last_pickup_text, Color("9be39b"))
			queue_free()
			return
	_update_anim()

func _label() -> String:
	match type:
		"ammo":
			return String(GameConfig.WEAPONS[weapon].name) + " Ammo"
		"cash":
			return Progress.rp(value)
		"heal":
			return "Heal"
		"frag":
			return "Frag"
		"flash":
			return "Flash"
	return type

# ---------- gambar (dipanggil hanya saat _apply_visual, bukan tiap frame) ----------
func _draw_glow_rect() -> void:
	# alfa denyutnya diatur oleh modulate node ini
	_glow_rect.draw_rect(Rect2(-6, -16, 12, 26), Color(_glow_col, 1.0))

func _draw_glow_circle() -> void:
	_glow_circle.draw_circle(Vector2.ZERO, 10.0, Color(_glow_col, 0.16))

func _draw_shadow() -> void:
	SpriteLib.draw_shadow(_shadow, 7.0, 0.30)

func _draw_body() -> void:
	if _tex != null:
		var sz := _tex.get_size()
		_body.draw_texture_rect(_tex, Rect2(-sz.x * 0.5, -sz.y * 0.5, sz.x, sz.y), false, Color.WHITE)
		if type == "ammo":
			_body.draw_rect(Rect2(-6, -5, 12, 2), _glow_col)
	# Label dengan bayangan agar sangat jelas terbaca
	var f := ThemeDB.fallback_font
	_body.draw_string(f, Vector2(-31, -12), _lbl, HORIZONTAL_ALIGNMENT_CENTER, 62, 8, Color(0, 0, 0, 0.9))
	_body.draw_string(f, Vector2(-32, -13), _lbl, HORIZONTAL_ALIGNMENT_CENTER, 62, 8, _glow_col.lightened(0.35))
