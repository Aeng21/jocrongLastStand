extends Node2D
## Goresan ayunan pisau: lengkung bercahaya yang menyapu dari atas ke bawah di depan pemain,
## dengan ujung bilah menyala dan jejak yang memudar.

var facing := 1
var radius := 40.0
var life := 0.2
var _t := 0.0

func setup(f: int, r: float) -> void:
	facing = f
	radius = r
	z_index = 45

func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
	queue_redraw()

func _ang(a: float) -> float:
	return a if facing > 0 else PI - a

func _arc(rr: float, s: float, e: float, col: Color, w: float) -> void:
	var from_a := _ang(s)
	var to_a := _ang(e)
	if facing > 0:
		draw_arc(Vector2.ZERO, rr, from_a, to_a, 14, col, w)
	else:
		draw_arc(Vector2.ZERO, rr, to_a, from_a, 14, col, w)

func _draw() -> void:
	var k := clampf(_t / life, 0.0, 1.0)
	var sweep := clampf(k / 0.7, 0.0, 1.0)
	var a0 := deg_to_rad(-85.0)
	var a1 := deg_to_rad(70.0)
	var cur := lerpf(a0, a1, sweep)
	var fade := 1.0 - clampf((k - 0.5) / 0.5, 0.0, 1.0)
	for i in 4:   # beberapa lapis: tebal & terang di depan, tipis & redup di belakang
		var start := a0 + (cur - a0) * (0.18 * i)
		_arc(radius - i * 3.5, start, cur, Color(0.92, 0.96, 1.0, (0.9 - 0.2 * i) * fade), 3.0 - i * 0.6)
	var tip := Vector2.from_angle(_ang(cur)) * radius
	draw_circle(tip, 2.2, Color(1, 1, 1, fade))
	draw_circle(tip, 4.0, Color(0.8, 0.9, 1.0, 0.25 * fade))
