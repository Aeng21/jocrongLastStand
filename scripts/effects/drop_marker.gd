extends Node2D
## Penanda di tanah: musuh akan terjun dari atas di titik ini.

var _t := 0.0
const LIFE := 1.0

func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var k := clampf(_t / LIFE, 0.0, 1.0)
	var pulse := 0.6 + 0.4 * absf(sin(_t * 18.0))
	var c := Color("ff4a52")
	# Sorot jatuh tipis vertikal + zona mendarat menyempit
	draw_line(Vector2(0, -76.0), Vector2(0, 0), Color(c, 0.14 + 0.16 * k), 1.0)
	var rw := lerpf(16.0, 5.0, k)
	draw_rect(Rect2(-rw, -2.5, rw * 2.0, 2.5), Color(c, (0.55 + 0.45 * k) * pulse))
	draw_line(Vector2(-rw, -5.0), Vector2(-rw, 0.0), Color(c, 0.85 * pulse), 1.2)
	draw_line(Vector2(rw, -5.0), Vector2(rw, 0.0), Color(c, 0.85 * pulse), 1.2)
	# Panah ganda turun mendekati lantai
	var cy := -12.0 - (1.0 - k) * 16.0
	draw_polyline(PackedVector2Array([Vector2(-6, cy - 5), Vector2(0, cy), Vector2(6, cy - 5)]), Color(c, pulse), 1.8)
	draw_polyline(PackedVector2Array([Vector2(-4, cy - 10), Vector2(0, cy - 6), Vector2(4, cy - 10)]), Color(1.0, 0.78, 0.65, 0.75 * pulse), 1.2)
