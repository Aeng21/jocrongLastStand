extends RefCounted
## Navigasi permukaan untuk musuh darat. Permukaan = lantai + platform yang masih utuh.
## Musuh hanya boleh naik antar-permukaan yang selisih tingginya muat dalam lompatan pemain
## (jadi harus lewat tangga: lantai -> tingkat 1 -> tingkat 2 -> tingkat 3).

const MAX_RISE := 52.0     # lompatan pemain ~65px, sisakan margin
const MAX_UP_GAP := 25.0   # celah horizontal maksimal untuk melompat naik

## Indeks permukaan yang sedang diinjak pos (kaki), atau -1 bila di udara.
static func surface_at(surfs: Array, pos: Vector2) -> int:
	for i in surfs.size():
		var f: Dictionary = surfs[i]
		if absf(pos.y - float(f.y)) < 4.0 and pos.x >= float(f.x0) - 3.0 and pos.x <= float(f.x1) + 3.0:
			return i
	return -1

static func _gap(a: Dictionary, b: Dictionary) -> float:
	return maxf(maxf(float(a.x0), float(b.x0)) - minf(float(a.x1), float(b.x1)), 0.0)

static func _edge(a: Dictionary, b: Dictionary) -> bool:
	var rise: float = float(a.y) - float(b.y)
	if rise > 0.5:   # b lebih tinggi: harus muat dilompati
		return rise <= MAX_RISE and _gap(a, b) <= MAX_UP_GAP
	return _gap(a, b) <= 70.0   # sejajar / turun: jalan lalu jatuh

## Langkah pertama (indeks permukaan berikutnya) menuju 'to_i'; -1 bila tidak ada jalan.
static func next_step(surfs: Array, from_i: int, to_i: int) -> int:
	if from_i == to_i or from_i < 0 or to_i < 0:
		return -1
	var prev := {from_i: -1}
	var queue: Array[int] = [from_i]
	while not queue.is_empty():
		var cur: int = queue.pop_front()
		if cur == to_i:
			break
		for j in surfs.size():
			if prev.has(j):
				continue
			if _edge(surfs[cur], surfs[j]):
				prev[j] = cur
				queue.append(j)
	if not prev.has(to_i):
		return -1
	var step := to_i
	while prev[step] != from_i:
		step = prev[step]
	return step

## Titik berdiri untuk melompat dari permukaan c ke permukaan s (lebih tinggi).
## Mengembalikan {"x": titik, "dir": arah ayunan di udara (0 = lurus ke atas)}.
static func launch_point(c: Dictionary, s: Dictionary, from_x: float) -> Dictionary:
	var ov0: float = maxf(float(c.x0), float(s.x0))
	var ov1: float = minf(float(c.x1), float(s.x1))
	if ov1 - ov0 >= 8.0:   # ada bagian yang bertumpuk: lompat lurus dari bagian dalamnya
		var inset := minf(12.0, (ov1 - ov0) * 0.5 - 1.0)
		return {"x": clampf(from_x, ov0 + inset, ov1 - inset), "dir": 0}
	if float(s.x0) >= float(c.x1):
		return {"x": float(c.x1) - 6.0, "dir": 1}
	return {"x": float(c.x0) + 6.0, "dir": -1}
