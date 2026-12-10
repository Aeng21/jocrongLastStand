extends RefCounted
## Area & waktu (F10). Tiap area 10 wave (2 boss); di dalam area waktunya berjalan
## siang (wave ke-1..3) -> senja (4..5, boss) -> malam (6..8) -> malam badai (9..10, boss).
## Denah arena SAMA PERSIS di semua area (boss bergantung pada platform); yang berubah hanya tampilan.
## Angka & warna: GameConfig.AREAS / TIME_OF_DAY.

## Nomor wave yang "sedang ditampilkan": saat bertarung = wave berjalan, saat jeda = wave berikutnya.
static func display_wave(waves) -> int:
	if waves == null:
		return maxi(Progress.start_wave, 1)
	return maxi(int(waves.wave) if waves.phase == "fighting" else int(waves.wave) + 1, 1)

static func area_index(n: int) -> int:
	if Progress.mode == "tutorial":
		return 0
	return int((maxi(n, 1) - 1) / 10) % GameConfig.AREAS.size()

static func area(n: int) -> Dictionary:
	return GameConfig.AREAS[area_index(n)]

static func time_id(n: int) -> String:
	if Progress.mode == "tutorial":
		return "senja"
	var pos := (maxi(n, 1) - 1) % 10 + 1
	if pos <= 3:
		return "siang"
	if pos <= 5:
		return "senja"
	if pos <= 8:
		return "malam"
	return "badai"

static func time_of_day(n: int) -> Dictionary:
	return GameConfig.TIME_OF_DAY[time_id(n)]

## Faktor "terang siang" 0..1 (dipakai latar untuk mencerahkan langit).
static func day_factor(n: int) -> float:
	match time_id(n):
		"siang": return 1.0
		"senja": return 0.45
	return 0.0

## Ambient yang dijamin tidak lebih gelap dari GameConfig.AMBIENT_FLOOR (tanda serangan tetap terbaca).
static func safe_ambient(c: Color) -> Color:
	var f := float(GameConfig.AMBIENT_FLOOR)
	return Color(maxf(c.r, f), maxf(c.g, f), maxf(c.b, f), 1.0)
