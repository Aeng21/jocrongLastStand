extends Node2D
## Perk "Dash Membara": jejak api di sepanjang jalur dash. Tiap titik bertahan GameConfig.PERKS.ember_dash.duration
## detik dan membakar musuh di atasnya (damage x Balance.hp_mult per tick). Tampilan dasar (placeholder).

var follow: Node2D = null       # pemain yang sedang dash (diikuti sampai dash selesai)
var _points: Array = []         # {pos, life}
var _tick := 0.0
var _follow_t := 0.0

func _ready() -> void:
	z_index = -1
	top_level = true

func _physics_process(delta: float) -> void:
	var cfg: Dictionary = GameConfig.PERKS.ember_dash
	if is_instance_valid(follow) and _follow_t < 0.3:
		_follow_t += delta
		var p: Vector2 = follow.global_position
		if _points.is_empty() or (p - _points[-1].pos).length() > 10.0:
			_points.append({"pos": p, "life": float(cfg.duration)})
	for pt in _points:
		pt.life = float(pt.life) - delta
	_points = _points.filter(func(pt): return float(pt.life) > 0.0)
	_tick -= delta
	if _tick <= 0.0 and not _points.is_empty():
		_tick = float(cfg.tick)
		_burn(float(cfg.value) * Balance.hp_mult(Balance.current_wave()))
	if _points.is_empty() and _follow_t >= 0.3:
		queue_free()
	queue_redraw()

func _burn(dmg: float) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		var r: Rect2 = e.get_hit_rect() if e.has_method("get_hit_rect") else e.get_hurtbox()
		for pt in _points:
			if r.grow(6.0).has_point(pt.pos + Vector2(0.0, -4.0)):
				e.take_hit(dmg, Vector2.ZERO, 0.0, Vector2.ZERO, 1.0, 1.0)
				break

func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var max_life := maxf(float(GameConfig.PERKS.ember_dash.duration), 0.1)
	for i in _points.size():
		var pt: Dictionary = _points[i]
		var life := float(pt.life)
		var a := clampf(life / 0.45, 0.0, 1.0)
		var ratio := clampf(life / max_life, 0.0, 1.0)
		var p: Vector2 = pt.pos.round()
		var seed_v := p.x * 0.37 + float(i) * 1.7

		# Bara gelap hangus di lantai
		draw_rect(Rect2(p.x - 8.0, p.y - 2.0, 16.0, 3.0), Color(0.18, 0.04, 0.03, 0.65 * a))
		draw_rect(Rect2(p.x - 6.0, p.y - 2.0, 12.0, 2.0), Color(0.95, 0.28, 0.08, 0.85 * a))

		# Lidah api piksel bertingkat (merah luar -> oranye tengah -> inti kuning terang)
		var step_t := floorf(t * 14.0 + seed_v)
		for k in 3:
			var ox := float(k - 1) * 4.0
			var h_base := (7.0 if k == 1 else 4.5) * (0.45 + 0.55 * ratio)
			var flick := floorf(absf(sin(step_t * 1.3 + float(k) * 2.1 + seed_v)) * 4.0)
			var fh := maxf(2.0, h_base + flick)
			var w := 5.0 if k == 1 else 4.0
			# Lapisan merah api
			draw_rect(Rect2(p.x + ox - w * 0.5, p.y - fh - 1.0, w, fh), Color(0.92, 0.22, 0.08, 0.88 * a))
			# Lapisan oranye menyala
			var oh := maxf(1.0, fh - 2.0)
			draw_rect(Rect2(p.x + ox - (w - 2.0) * 0.5, p.y - oh - 1.0, maxf(2.0, w - 2.0), oh), Color(1.0, 0.56, 0.14, 0.92 * a))
			# Inti kuning-putih panas di pangkal
			if k == 1 or ratio > 0.35:
				var ch := maxf(1.0, floorf(fh * 0.45))
				draw_rect(Rect2(p.x + ox - 1.0, p.y - ch - 1.0, 2.0, ch), Color(1.0, 0.94, 0.58, 0.95 * a))

		# Percikan bara piksel 1x1 / 2x2 melayang ke atas
		var spark_phase := fposmod(t * 2.4 + seed_v * 0.5, 1.0)
		var sx := roundf(p.x + sin(seed_v * 3.1 + spark_phase * 5.0) * 5.0)
		var sy := roundf(p.y - 4.0 - spark_phase * 14.0)
		var sa := (1.0 - spark_phase) * a
		if sa > 0.08:
			draw_rect(Rect2(sx, sy, 2.0 if spark_phase < 0.4 else 1.0, 2.0 if spark_phase < 0.4 else 1.0),
				Color(1.0, 0.82, 0.32, sa))
