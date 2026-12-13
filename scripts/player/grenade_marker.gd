extends Node2D
## Penanda kecil di lantai: tempat granat akan mendarat.
## Normal (ketuk E): garis datar + panah kecil ⌄ di depan kaki, ikut karakter, BUKAN kursor,
##   jadi tidak tertukar dengan lingkaran tembakan.
## Tahan E (bidik): garis lengkung titik-titik dari tangan ke titik jatuh (ikut kursor) + cincin kecil
##   di ujungnya; crosshair dipudarkan (lihat crosshair.gd).

var player: Node2D
var _t := 0.0

func _ready() -> void:
	top_level = true
	z_index = 20

func _process(delta: float) -> void:
	_t += delta
	if player == null or not player.has_method("grenade_landing_point") or not _usable():
		visible = false
		return
	var p: Variant = player.grenade_landing_point()
	visible = p != null
	if visible:
		global_position = p
		queue_redraw()

## Penanda hanya muncul kalau granat jenis terpilih masih ada dan pemain bisa melempar.
func _usable() -> bool:
	if player.health.dead or player.get_tree().paused:
		return false
	var f = player.get("fury")
	if f != null and f.is_on():
		return false
	var b = player.get("bazooka")
	if b != null and b.aiming:
		return false
	return player.inventory.count(player.grenade_type) > 0

func _draw() -> void:
	var col := Color(1.0, 0.55, 0.3) if player.grenade_type == "frag" else Color(0.55, 0.95, 1.0)
	var out := Color(0.04, 0.04, 0.08, 0.6)
	if player.grenade_aiming:
		col.a = 0.95
		# Kursor lebih jauh dari jarak lempar maksimum -> penanda berhenti di batas & redup.
		var out_of_range := absf(player.get_global_mouse_position().x - global_position.x) > 4.0
		if out_of_range:
			col.a = 0.5
		# Lintasan lengkung titik-titik dari tangan ke titik jatuh (titik bergeser pelan ke depan).
		var pts: PackedVector2Array = player.grenade_arc(true)
		var shift := fmod(_t * 3.0, 1.0)
		for i in range(1, pts.size()):
			var q: Vector2 = pts[i - 1].lerp(pts[i], shift) - global_position
			draw_circle(q, 2.2, Color(0.04, 0.04, 0.08, col.a * 0.6))
			draw_circle(q, 1.4, col)
		var c := Vector2(0.0, -3.0)
		draw_arc(c, 5.0, 0.0, TAU, 20, Color(0.04, 0.04, 0.08, col.a * 0.6), 3.0)
		draw_arc(c, 5.0, 0.0, TAU, 20, col, 1.5)
		draw_circle(c, 1.5, col)
		if out_of_range:
			var dir := signf(player.get_global_mouse_position().x - global_position.x)
			draw_line(c + Vector2(dir * 10.0, 0.0), c + Vector2(dir * 16.0, 0.0), col, 1.5)
		return
	# Mode ketuk: garis datar di lantai + panah kecil ke bawah, agak transparan.
	col.a = 0.6
	var bob := 1.0 * sin(_t * 5.0)
	draw_line(Vector2(-7.0, 1.0), Vector2(7.0, 1.0), out, 3.0)
	draw_line(Vector2(-6.0, 1.0), Vector2(6.0, 1.0), col, 1.5)
	var tip := Vector2(0.0, -4.0 + bob)
	draw_line(tip + Vector2(-3.5, -3.5), tip, col, 1.5)
	draw_line(tip, tip + Vector2(3.5, -3.5), col, 1.5)
