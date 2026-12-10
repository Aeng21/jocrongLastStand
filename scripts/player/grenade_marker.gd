extends Node2D
## Penanda kecil di lantai: tempat granat akan mendarat (tanpa garis lintasan / radius).

var player: Node2D
var _t := 0.0

func _ready() -> void:
	top_level = true
	z_index = 20

func _process(delta: float) -> void:
	_t += delta
	if player == null or not player.has_method("grenade_landing_point"):
		visible = false
		return
	var p: Variant = player.grenade_landing_point()
	visible = p != null
	if visible:
		global_position = p
		queue_redraw()

func _draw() -> void:
	var col := Color(1.0, 0.55, 0.3, 0.9) if player.grenade_type == "frag" else Color(0.55, 0.95, 1.0, 0.9)
	# Kursor lebih jauh dari jarak lempar maksimum -> penanda berhenti di batas & redup.
	var out_of_range := absf(player.get_global_mouse_position().x - global_position.x) > 4.0
	if out_of_range:
		col.a = 0.45
	var pulse := 1.0 + 0.15 * sin(_t * 8.0)
	var c := Vector2(0.0, -6.0)   # diangkat agar seluruh cincin di atas lantai
	draw_arc(c, 6.0 * pulse, 0.0, TAU, 20, col, 1.5)
	draw_circle(c, 1.8, col)
	if out_of_range:
		var dir := signf(player.get_global_mouse_position().x - global_position.x)
		draw_line(c + Vector2(dir * 10.0, 0.0), c + Vector2(dir * 16.0, 0.0), col, 1.5)
