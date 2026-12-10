extends RefCounted
## Pemuat sprite dengan cadangan: kalau file PNG belum ada, hasilnya null dan pemanggil memakai gambar kode lama.

static var _cache := {}
static var _warmup_queue: Array[String] = []
static var _warmup_idx := 0
static var _warmup_init := false

static func get_tex(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_cache[path] = tex
	return tex

static func _collect_pngs(dir_path: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var fn := d.get_next()
	while fn != "":
		if not fn.begins_with("."):
			var full := dir_path.path_join(fn)
			if d.current_is_dir():
				_collect_pngs(full, out)
			elif fn.ends_with(".png") or fn.ends_with(".png.import"):
				var png := full.trim_suffix(".import")
				if not _cache.has(png) and not out.has(png):
					out.append(png)
		fn = d.get_next()
	d.list_dir_end()

## Memuat tekstur gameplay secara bertahap (maks `budget` file per frame) saat layar MEMUAT
## agar tidak terjadi stutter/mendet saat musuh/boss/efek pertama kali muncul di tengah pertempuran.
static func warmup_step(budget := 4) -> float:
	if not _warmup_init:
		_warmup_init = true
		_warmup_queue.clear()
		_warmup_idx = 0
		for sub in [
			"res://assets/visuals/enemies",
			"res://assets/visuals/weapons",
			"res://assets/visuals/items",
			"res://assets/visuals/currency",
			"res://assets/visuals/effects",
			"res://assets/visuals/player",
			"res://assets/visuals/ui/boss_portraits",
		]:
			_collect_pngs(sub, _warmup_queue)
	if _warmup_queue.is_empty() or _warmup_idx >= _warmup_queue.size():
		return 1.0
	var end_i := mini(_warmup_idx + maxi(budget, 1), _warmup_queue.size())
	while _warmup_idx < end_i:
		get_tex(_warmup_queue[_warmup_idx])
		_warmup_idx += 1
	return float(_warmup_idx) / float(_warmup_queue.size())

## Menggambar sprite statis dengan "rig" sederhana supaya terasa hidup, tetap pixel-perfect:
##  - miring (lean): tiap strip 3px digeser horizontal sebanding tinggi (bukan diputar, jadi piksel tidak rusak)
##  - squash/stretch (sx, sy) dengan jangkar di telapak kaki
##  - kaki dipisah kiri/kanan (foot_rows baris bawah) untuk langkah bergantian
## Titik asal (0,0) = tengah-bawah sprite (telapak kaki). p: lean, sx, sy, x, y, foot_rows, step (-1 = diam, 0/1), amp, tint.
static func draw_rig(ci: CanvasItem, tex: Texture2D, p: Dictionary) -> void:
	var w := int(tex.get_size().x)
	var h := int(tex.get_size().y)
	var tint: Color = p.get("tint", Color.WHITE)
	var sx: float = p.get("sx", 1.0)
	var sy: float = p.get("sy", 1.0)
	var lean: float = p.get("lean", 0.0)
	var ox: float = p.get("x", 0.0)
	var oy: float = p.get("y", 0.0)
	var fr: int = int(p.get("foot_rows", 0))
	var step: int = int(p.get("step", -1))
	var use_smooth_walk: bool = p.has("walk_phase") and float(p.get("walk_blend", 0.0)) > 0.01
	var walk_phase: float = float(p.get("walk_phase", 0.0))
	var walk_blend: float = clampf(float(p.get("walk_blend", 0.0)), 0.0, 1.0)
	var amp: float = p.get("amp", 2.0)
	var wave_amp: float = float(p.get("wave_amp", 0.0))
	var wave_phase: float = float(p.get("wave_phase", 0.0))
	var left := floorf(-w * sx * 0.5 + ox)
	var dw := roundf(w * sx)
	var cut: int = int(p.get("cut", 0))            # baris tengah yang dibuang (jongkok tanpa gepeng)
	var cut_at: int = int(p.get("cut_at", 0))
	var vh := h - cut                               # tinggi "virtual" setelah dipotong
	var body_h := h - fr
	var segs := [[0, mini(cut_at, body_h)]] if cut > 0 else [[0, body_h]]
	if cut > 0:
		segs.append([cut_at + cut, body_h])
	var flat_body := absf(lean) < 0.25 and wave_amp <= 0.001
	for seg in segs:
		var y: int = seg[0]
		if flat_body:
			var sh := int(seg[1]) - y
			if sh > 0:
				var vy := y if y < cut_at + cut or cut == 0 else y - cut
				var d0 := oy - (vh - vy) * sy
				var d1 := oy - (vh - (vy + sh)) * sy
				ci.draw_texture_rect_region(tex, Rect2(left, d0, dw, maxf(d1 - d0, 1.0)),
						Rect2(0, y, w, sh), tint)
			continue
		while y < seg[1]:
			var bh := mini(3, seg[1] - y)          # strip 3px untuk lean & gelombang jubah (hemat draw call)
			var vy := y if y < cut_at + cut or cut == 0 else y - cut     # posisi virtual baris ini
			var t := 1.0 - (vy + bh * 0.5) / float(vh)      # 0 di kaki, 1 di kepala
			var d0 := oy - (vh - vy) * sy
			var d1 := oy - (vh - (vy + bh)) * sy
			var w_off := sin(wave_phase + float(vy) * 0.16) * wave_amp * (1.0 - t * 0.5) if wave_amp > 0.0 else 0.0
			ci.draw_texture_rect_region(tex, Rect2(left + lean * t + w_off, d0, dw, maxf(d1 - d0, 1.0)),
					Rect2(0, y, w, bh), tint)
			y += bh
	if fr > 0:
		var half := w / 2
		for side in 2:
			var lift := 0.0
			var shift := 0.0
			if use_smooth_walk:
				var ph := walk_phase + (PI if side == 1 else 0.0)
				lift = maxf(0.0, sin(ph)) * amp * walk_blend
				shift = cos(ph) * (amp * 0.95) * walk_blend
			elif step >= 0 and step == side:
				lift = amp
				shift = 1.0 if side == 1 else -1.0
			var sw := half if side == 0 else w - half
			var dx := left + side * half * sx + shift
			ci.draw_texture_rect_region(tex, Rect2(dx, oy - fr * sy - lift, maxf(sw * sx, 1.0), maxf(fr * sy, 1.0)),
					Rect2(side * half, body_h, sw, fr), tint)

static func draw_shadow(ci: CanvasItem, half_w: float, alpha := 0.28) -> void:
	ci.draw_rect(Rect2(-half_w, -1, half_w * 2.0, 2), Color(0, 0, 0, alpha))
	ci.draw_rect(Rect2(-half_w + 2, -2, half_w * 2.0 - 4, 1), Color(0, 0, 0, alpha))
