extends RefCounted
## Profil area per boss (5 wave = 1 map boss) + map eksklusif "pedesaan" untuk Mbah Mulyono (wave 51 / Latihan)
## + "pasar" untuk Tutorial.
## WAKTU selalu berurutan realistis per wave: pagi -> siang -> sore -> malam -> pagi.
## CUACA terpisah dari waktu: diacak & bertahan mengikuti durasi timer (~2-3 menit) lintas wave!

## Nomor wave yang "sedang ditampilkan": saat bertarung = wave berjalan, saat jeda = wave berikutnya.
static func display_wave(waves) -> int:
	if waves == null:
		return maxi(Progress.start_wave, 1)
	return maxi(int(waves.wave) if waves.phase == "fighting" else int(waves.wave) + 1, 1)

## ID area untuk wave n (mempertimbangkan mode Tutorial, Latihan Boss, & Boss Final wave 51).
static func area_id_for_wave(n: int) -> String:
	if Progress.mode == "tutorial":
		return "pasar"
	if Progress.mode == "practice":
		return String(GameConfig.BOSS_AREAS.get(String(Progress.practice_boss), "kota"))
	if Progress.mode == "campaign" and n == int(GameConfig.FINAL_BOSS.wave):
		return String(GameConfig.BOSS_AREAS.get(String(GameConfig.FINAL_BOSS.id), "pedesaan"))
	var order: Array = GameConfig.BOSS_ORDER
	var idx := int((maxi(n, 1) - 1) / 5) % order.size()
	return String(GameConfig.BOSS_AREAS.get(String(order[idx]), "kota"))

static func area_by_id(id: String) -> Dictionary:
	for a in GameConfig.AREAS:
		if String(a.id) == id:
			return a
	return GameConfig.AREAS[0]

static func area_index(n: int) -> int:
	var id := area_id_for_wave(n)
	for i in GameConfig.AREAS.size():
		if String(GameConfig.AREAS[i].id) == id:
			return i
	return 0

static func area(n: int) -> Dictionary:
	return area_by_id(area_id_for_wave(n))

## WAKTU berurutan realistis: wave 1 = pagi, 2 = siang, 3 = sore, 4 = malam, 5 = pagi, dst.
static func time_id(n: int) -> String:
	if Progress.mode == "tutorial":
		return "sore"
	var order: Array = GameConfig.TIME_ORDER
	return String(order[(maxi(n, 1) - 1) % order.size()])

static func time_of_day(tid: String) -> Dictionary:
	return GameConfig.TIME_OF_DAY.get(tid, GameConfig.TIME_OF_DAY["pagi"])

static func weather_data(wid: String) -> Dictionary:
	return GameConfig.WEATHERS.get(wid, GameConfig.WEATHERS["cerah"])

## Acak cuaca baru (tidak langsung mengulang cuaca sebelumnya).
static func roll_weather_id(prev := "") -> String:
	if Progress.mode == "tutorial":
		return "cerah"
	var keys: Array = GameConfig.WEATHERS.keys()
	var pool: Array = []
	for k in keys:
		if String(k) != prev:
			pool.append(String(k))
	if pool.is_empty():
		pool = keys
	return String(pool[randi() % pool.size()])

## Durasi acak realistis untuk cuaca `wid` dalam detik (mis. hujan ~3 menit).
static func roll_weather_duration(wid: String) -> float:
	var wd := weather_data(wid)
	return randf_range(float(wd.get("min_sec", 120.0)), float(wd.get("max_sec", 180.0)))

## Faktor terang siang 0..1 dari preset waktu.
static func day_factor_for(tid: String) -> float:
	return float(time_of_day(tid).get("day", 0.0))

static func morning_factor_for(tid: String) -> float:
	return float(time_of_day(tid).get("morning", 0.0))

static func dusk_factor_for(tid: String) -> float:
	return float(time_of_day(tid).get("dusk", 0.0))

static func day_factor(n: int) -> float:
	return day_factor_for(time_id(n))

## Denah platform unik untuk map `aid` (semua dalam jangkauan lompatan & bebas bentrok Merchant).
static func platforms_for(aid: String) -> Array[Rect2]:
	var raw: Array = GameConfig.AREA_PLATFORMS.get(aid, GameConfig.AREA_PLATFORMS["kota"])
	var out: Array[Rect2] = []
	for r in raw:
		out.append(r)
	return out

## Ambient yang dijamin tidak lebih gelap dari GameConfig.AMBIENT_FLOOR (tanda serangan tetap terbaca).
static func safe_ambient(c: Color) -> Color:
	var f := float(GameConfig.AMBIENT_FLOOR)
	return Color(maxf(c.r, f), maxf(c.g, f), maxf(c.b, f), 1.0)
