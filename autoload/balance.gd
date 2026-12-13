extends Node
## Rumus balance terpusat: skala musuh per wave, ekonomi, amunisi, dan tingkat kesulitan.
## Angka mentahnya ada di GameConfig.SCALING dan GameConfig.DIFFICULTY.
## Simulasi kasar tanpa Godot: python tools/balance_sim.py [easy|normal|hard]

## Pengali damage musuh untuk wave yang SEDANG berjalan (diatur WaveManager di awal wave).
## Dipakai Player.receive_attack, jadi semua sumber damage (pukulan, peluru, bahaya arena) ikut terskala.
var enemy_dmg_mult := 1.0

func _s() -> Dictionary:
	return GameConfig.SCALING

## Profil kesulitan yang sedang dipakai.
func diff() -> Dictionary:
	return GameConfig.DIFFICULTY.get(Progress.difficulty, GameConfig.DIFFICULTY["normal"])

func d(key: String) -> float:
	return float(diff()[key])

## Siklus setelah wave 50 (0 = wave 1-50, 1 = wave 51-100, ...).
func cycle(n: int) -> int:
	return maxi(int((n - 1) / 50.0), 0)

# ---------- musuh kroco ----------
func hp_mult(n: int) -> float:
	return (1.0 + float(_s().hp_per_wave) * (n - 1)) * d("enemy_hp")

func dmg_mult(n: int) -> float:
	return (1.0 + float(_s().dmg_per_wave) * (n - 1)) * d("enemy_dmg")

func speed_mult(n: int) -> float:
	return minf(float(_s().speed_cap), 1.0 + float(_s().speed_per_wave) * (n - 1))

## <1 = windup & cooldown lebih singkat. Cepat sampai wave 10 (ritme lama), lalu terus turun pelan sampai batas.
func aggression(n: int) -> float:
	var until := int(_s().aggr_early_until)
	var a := 1.0 - float(_s().aggr_early) * (mini(n, until) - 1)
	if n > until:
		a -= float(_s().aggr_per_wave) * (n - until)
	return maxf(float(_s().aggr_floor), a) * d("windup")

## Boss punya kurva sendiri yang lebih lunak supaya polanya tetap terbaca.
func boss_aggression(n: int) -> float:
	return maxf(float(_s().boss_aggr_floor), 1.0 - float(_s().boss_aggr_per_wave) * (n - 1)) * d("windup")

## HP boss wave 1-50 sudah ditulis per boss di ENEMIES; ini hanya kesulitan + siklus.
func boss_hp_mult(n: int) -> float:
	return d("boss_hp") * pow(float(_s().cycle_hp), cycle(n))

func boss_dmg_mult(n: int) -> float:
	return d("boss_dmg") * pow(float(_s().cycle_dmg), cycle(n))

## Waktu windup minimum (detik) supaya serangan selalu bisa direaksi, berapa pun agresinya.
## fatal = serangan berat / besar (lihat EnemyBase._begin_windup): ancang-ancang minimum lebih panjang.
func windup_floor(is_boss: bool, telegraph: int, fatal := false) -> float:
	var f: Dictionary = _s().windup_floor_boss if is_boss else _s().windup_floor
	if fatal:
		return float(f.fatal)
	return float(f.red) if telegraph == 2 else float(f.block)

# ---------- jumlah musuh ----------
## Target jumlah musuh wave biasa: naik pelan, bentuk gigi gergaji
## (wave setelah boss lebih ringan, wave sebelum boss paling berat).
func target_count(n: int) -> int:
	var t := float(_s().count_base) + float(_s().count_per_wave) * n
	if n % 5 == 1:
		t *= float(_s().count_after_boss)
	elif n % 5 == 4:
		t *= float(_s().count_before_boss)
	var k := d("count")
	var cap := mini(int(_s().count_cap_max), int(round(float(_s().count_cap) * k)))
	return mini(cap, int(round(t * k)))

func max_alive(n: int) -> int:
	return int(_s().alive_base) + int(n / float(_s().alive_every))

# ---------- ekonomi ----------
func cash_mult(n: int) -> float:
	return (1.0 + float(_s().cash_per_wave) * n) * float(_s().kill_cash) * d("cash")

func wave_bonus(n: int) -> int:
	return int((float(_s().bonus_base) + float(_s().bonus_per_wave) * n) * d("cash"))

## Harga item merchant ikut naik per wave (income juga naik), dikali kesulitan.
func price(base: float, n: int) -> int:
	return int(round(base * (1.0 + float(_s().price_per_wave) * (maxi(n, 1) - 1)) * d("price")))

# ---------- amunisi & drop ----------
func ammo_pickup_mags(n: int) -> float:
	return 1.0 + float(_s().ammo_mags_per_wave) * (maxi(n, 1) - 1)

## Isi satu kotak amunisi untuk senjata dengan statistik efektif s. Peluru umum = porsi magasin
## (pickup_mags); peluru langka = sekian butir (pickup_rounds). Keduanya naik pelan per wave.
func ammo_pickup_amount(s: Dictionary) -> int:
	var scale := ammo_pickup_mags(current_wave())
	if s.has("pickup_rounds"):
		return maxi(1, int(round(float(s.pickup_rounds) * scale)))
	var mags: float = float(GameConfig.AMMO_PICKUP_MAGS) * scale * float(s.get("pickup_mags", 1.0))
	return maxi(1, int(float(s.mag_size) * mags))

func ammo_drop_chance(low: bool) -> float:
	var base: float = float(GameConfig.WAVE.ammo_drop_chance_low if low else GameConfig.WAVE.ammo_drop_chance)
	return clampf(base + d("ammo_bonus"), 0.05, 0.95)

func item_drop_chance() -> float:
	return float(GameConfig.WAVE.drop_chance) * d("item_drop")

func supply_ammo(n: int) -> int:
	return int(GameConfig.WAVE.supply_ammo) + int(n / float(_s().supply_every))

## Damage frag ikut HP kroco supaya tetap "kroco langsung mati" di semua wave.
func frag_damage(n: int) -> float:
	return float(GameConfig.ITEMS.frag.damage) * hp_mult(maxi(n, 1))

## Wave yang sedang/terakhir berjalan (0 bila belum ada arena).
func current_wave() -> int:
	var a := get_tree().get_first_node_in_group("arena")
	if a and a.get("waves") and a.waves:
		return maxi(int(a.waves.wave), 1)
	return maxi(Progress.start_wave, 1)
