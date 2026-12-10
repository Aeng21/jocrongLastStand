extends Node2D
## Percikan singkat saat peluru mengenai sesuatu.

var _life := 0.18
var _angles: Array[float] = []
var _tint := Color.WHITE

func setup(normal: Vector2, col: Color) -> void:
	_tint = col
	for i in 5:
		_angles.append(normal.angle() + randf_range(-1.3, 1.3))

func _process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var t := _life / 0.18
	var len := 3.0 + (1.0 - t) * 7.0
	for a in _angles:
		var d := Vector2.from_angle(a)
		draw_line(d * 2.0, d * len, Color(_tint, t), 1.0)
