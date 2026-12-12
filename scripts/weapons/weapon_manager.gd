extends Node
## Mengelola senjata pemain: tembak, amunisi (magasin + cadangan terpisah), reload
## (tetap bisa jalan), ganti senjata cepat. Slot 1-4 diatur pemain lewat Settings.slots.
## Statistik senjata = GameConfig.WEAPONS + upgrade (Progress.effective).

signal changed        # amunisi / senjata berubah (untuk HUD)
signal fired
signal dry_fire

const BULLET := preload("res://scripts/projectiles/bullet.gd")

var ids: Array[String] = []
var mags := {}        # id -> peluru di magasin
var reserves := {}    # id -> cadangan amunisi
var index := 0
var prev_id := ""     # senjata yang dipegang sebelum ganti terakhir (ketuk Spasi = kembali ke sini)
var cur: Dictionary = {}
var cooldown := 0.0
var _weapon_cds := {}          # id -> sisa jeda tembak per senjata (ganti senjata TIDAK menunggu jeda senjata lama!)
var _cycle_wid := ""           # senjata yang sedang animasi kokang/pompa pasca-tembak (murni visual)
var _cycle_total := 0.0
var _cycle_left := 0.0
var cycle_seq := 0
var reloading := false
var reload_left := 0.0
var _reload_id := ""          # id senjata yang sedang di-reload
var _reload_total_time := 0.0 # durasi total sesi reload saat ini
var _reload_target := 0       # jumlah peluru yang direncanakan masuk di sesi ini
var _reload_loaded := 0       # jumlah peluru yang sudah benar-benar masuk di sesi ini
var _reload_sfx_cd := 0.0     # pembatas jeda SFX tiap butir peluru (agar TMP tidak spam)
var reload_seq := 0           # naik tiap sesi reload baru dimulai (untuk sinkronisasi visual)
var flash_left := 0.0
var _regen_t := 0.0   # jaring pengaman: detik sejak senjata ber-regen_delay kosong total
var _player: CharacterBody2D
var _quick_window := 0.0   # perk Tangan Cepat: sisa jendela setelah ganti senjata
var _quick_cd := 0.0
var _quick_bonus := 0.0

func _ready() -> void:
	_player = get_parent()
	setup()
	Settings.slots_changed.connect(setup)
	Progress.changed.connect(_on_progress)

func _on_progress() -> void:
	if not ids.is_empty():
		cur = Progress.effective(ids[index])
		changed.emit()

## Dipanggil ulang bila susunan slot berubah. Amunisi tiap senjata dipertahankan.
func setup() -> void:
	var keep := ""
	if not ids.is_empty():
		keep = ids[index]
	ids.clear()
	for id in Settings.slots:
		if GameConfig.WEAPONS.has(id) and not ids.has(id):
			ids.append(id)
			if not mags.has(id):
				var s := Progress.effective(id)
				mags[id] = int(s.mag_size)
				reserves[id] = int(s.start_reserve)
	index = ids.find(keep) if keep != "" else 0
	index = clampi(index, 0, maxi(ids.size() - 1, 0))
	if keep != "" and keep != ids[index]:
		cancel_reload()
	_refresh()

func current_id() -> String:
	return ids[index]

func weapon_name() -> String:
	return String(cur.get("name", "-"))

func mag() -> int:
	return int(mags[current_id()])

func reserve() -> int:
	return int(reserves[current_id()])

func reload_ratio() -> float:
	if not reloading or _reload_total_time <= 0.0:
		return 0.0
	return clampf(1.0 - reload_left / _reload_total_time, 0.0, 1.0)

func reload_target() -> int:
	return _reload_target if reloading else 0

func reload_loaded() -> int:
	return _reload_loaded if reloading else 0

## True selama animasi pasca-tembak (kokang sniper / pompa shotgun) sedang berlangsung (tidak memblokir ganti senjata).
func is_cycling() -> bool:
	return not reloading and _cycle_wid != "" and not ids.is_empty() and _cycle_wid == current_id() and _cycle_left > 0.0

func cycle_progress() -> float:
	if not is_cycling() or _cycle_total <= 0.0:
		return 0.0
	return clampf(1.0 - _cycle_left / _cycle_total, 0.0, 1.0)

## Sisa jeda tembak (detik) untuk senjata lambat yang tidak bisa dispam (sniper / shotgun).
func shot_delay_left() -> float:
	if ids.is_empty() or reloading:
		return 0.0
	var iv := float(cur.get("fire_interval", 0.0))
	if iv < 0.45:
		return 0.0
	return float(_weapon_cds.get(current_id(), 0.0))

## Rasio sisa jeda tembak 0..1 (1 = baru menembak, 0 = siap tembak lagi).
func shot_delay_ratio() -> float:
	var left := shot_delay_left()
	if left <= 0.0:
		return 0.0
	var iv := maxf(float(cur.get("fire_interval", 0.01)), 0.01)
	return clampf(left / iv, 0.0, 1.0)

func _refresh() -> void:
	cur = Progress.effective(ids[index])
	changed.emit()

func _physics_process(delta: float) -> void:
	if _player.health.dead:
		return
	cooldown = maxf(cooldown - delta, 0.0)
	_quick_window = maxf(_quick_window - delta, 0.0)
	_quick_cd = maxf(_quick_cd - delta, 0.0)
	for k in _weapon_cds:
		_weapon_cds[k] = maxf(float(_weapon_cds[k]) - delta, 0.0)
	if _cycle_left > 0.0:
		_cycle_left = maxf(_cycle_left - delta, 0.0)
		if _cycle_left <= 0.0:
			_cycle_wid = ""
	flash_left = maxf(flash_left - delta, 0.0)
	_reload_sfx_cd = maxf(_reload_sfx_cd - delta, 0.0)
	if reloading:
		reload_left = maxf(reload_left - delta, 0.0)
		_apply_reload_progress()
		if reload_left <= 0.0:
			_finish_reload()

	_update_safety_net(delta)
	_handle_switch_input()
	if Input.is_action_just_pressed("reload") and not _player.attack_blocked():
		start_reload()
	if Progress.dev_mode and Input.is_action_just_pressed("debug_ammo"):
		add_ammo(15)

	var is_auto: bool = cur.auto
	var want: bool = Input.is_action_pressed("shoot") if is_auto else Input.is_action_just_pressed("shoot")
	if want and not _player.attack_blocked():   # bertahan/terhuyung/klik kanan: tidak menembak
		try_fire()

## Senjata dengan "regen_delay" (handgun) yang kosong total (magasin + cadangan) diisi 1 magasin
## setelah jeda tanpa menembak, supaya pemain tidak pernah macet tanpa senjata.
func _update_safety_net(delta: float) -> void:
	for id in ids:
		var s := Progress.effective(id)
		if not s.has("regen_delay"):
			continue
		if int(mags[id]) > 0 or int(reserves[id]) > 0:
			_regen_t = 0.0
			continue
		_regen_t += delta
		if _regen_t >= float(s.regen_delay):
			_regen_t = 0.0
			reserves[id] = int(s.mag_size)
			Fx.popup(_player.global_position + Vector2(0.0, -64.0), "+%s darurat" % s.name, Color("ffd36b"))
			changed.emit()

## Tombol 1 = handgun <-> TMP, tombol 2 = shotgun <-> sniper (tekan lagi untuk bolak-balik;
## dari pasangan lain langsung ke senjata pertama pasangan). Tombol 3 = TMP, 4 = sniper langsung.
## Tetap berlaku berapa pun susunan slot (slot hanya mengatur urutan roda mouse).
const PAIRS := [["handgun", "tmp"], ["shotgun", "sniper"]]
const DIRECT := {2: "tmp", 3: "sniper"}

func _handle_switch_input() -> void:
	for n in 4:
		if Input.is_action_just_pressed("weapon_%d" % (n + 1)):
			if n < PAIRS.size():
				toggle_pair(PAIRS[n])
			else:
				switch_to(ids.find(DIRECT[n]))
			return
	if Input.is_action_just_pressed("weapon_next"):
		switch_to((index + 1) % ids.size())
	elif Input.is_action_just_pressed("weapon_prev"):
		switch_to((index - 1 + ids.size()) % ids.size())

func toggle_pair(pair: Array) -> void:
	var cur_id := current_id()
	var a: int = ids.find(pair[0])
	var b: int = ids.find(pair[1])
	if a < 0 or b < 0:
		return
	var had_bazooka: bool = _player != null and _player.get("bazooka") != null and _player.bazooka.aiming
	if had_bazooka:
		# Sedang pegang bazoka: tekan 1/2 langsung lepas bazoka & keluarkan senjata utama pasangan ini
		switch_to(a)
		return
	switch_to(b if cur_id == pair[0] else a)

func switch_to(i: int) -> void:
	if i < 0 or i >= ids.size():
		return
	var had_bazooka: bool = _player != null and _player.get("bazooka") != null and _player.bazooka.aiming
	if i == index and not had_bazooka:
		return
	if had_bazooka:
		_player.bazooka.cancel()
	cancel_reload()
	_cycle_wid = ""
	_cycle_left = 0.0
	Sfx.play("switch", -6.0)
	if i != index:
		prev_id = ids[index]
	index = i
	_quick_window = float(GameConfig.PERKS.quick_hands.window)
	# Jeda senjata lama (mis. kokang sniper) TIDAK menahan senjata baru; pakai sisa jeda senjata baru sendiri.
	var new_cd: float = float(_weapon_cds.get(ids[index], 0.0))
	cooldown = maxf(new_cd, GameConfig.SWITCH_DELAY)
	_refresh()

## Ketuk tombol ganti senjata: kembali ke senjata sebelum ganti terakhir (bolak-balik 2 senjata).
## Belum pernah ganti = ke senjata berikutnya di slot. Sedang pegang bazoka = simpan bazoka saja.
func swap_to_previous() -> void:
	if ids.is_empty():
		return
	if _player != null and _player.get("bazooka") != null and _player.bazooka.aiming:
		switch_to(index)
		return
	var i := ids.find(prev_id)
	if i < 0 or i == index:
		i = (index + 1) % ids.size()
	switch_to(i)

func try_fire() -> bool:
	if reloading or cooldown > 0.0:
		return false
	var id := current_id()
	var per: int = int(cur.ammo_per_shot)
	var sultan := Progress.has_mutator("sultan_arsenal")
	var no_reload := sultan and bool(Progress.mutator_cfg().sultan_no_reload)
	if int(mags[id]) < per:
		if no_reload:
			mags[id] = maxi(int(cur.mag_size), per)
		else:
			cooldown = 0.25
			if int(reserves[id]) > 0 or sultan:
				start_reload()
			else:
				dry_fire.emit()
				Sfx.play("empty")
			return false
	if not no_reload:
		mags[id] = int(mags[id]) - per
	_regen_t = 0.0
	var iv := float(cur.fire_interval)
	cooldown = iv
	_weapon_cds[id] = iv
	if id == "sniper" or id == "shotgun":
		_cycle_wid = id
		_cycle_total = iv
		_cycle_left = iv
		cycle_seq += 1
	else:
		_cycle_wid = ""
		_cycle_left = 0.0
	flash_left = float(cur.flash_time)
	var origin: Vector2 = _player.get_muzzle_position()
	var spread: float = float(cur.spread_deg)
	# Perk Tangan Cepat: tembakan pertama sesaat setelah ganti senjata lebih sakit
	_quick_bonus = 0.0
	if _quick_window > 0.0 and _quick_cd <= 0.0 and Progress.has_perk("quick_hands"):
		_quick_bonus = float(GameConfig.PERKS.quick_hands.value)
		_quick_cd = float(GameConfig.PERKS.quick_hands.cooldown)
		_quick_window = 0.0
		Fx.popup(_player.global_position + Vector2(0.0, -56.0), "TANGAN CEPAT", Color("ffd36b"))
	for i in int(cur.pellets):
		var a: float = _player.aim_angle + deg_to_rad(randf_range(-spread, spread))
		_spawn_bullet(origin, Vector2.from_angle(a))
	_quick_bonus = 0.0
	changed.emit()
	fired.emit()
	Stats.on_weapon_fired(id)
	Sfx.play("shot_" + id, -4.0)
	return true

func _spawn_bullet(origin: Vector2, dir: Vector2) -> void:
	var b: Node2D = BULLET.new()
	_player.get_parent().add_child(b)
	b.global_position = origin
	b.weapon_id = current_id()
	b.setup(dir, float(cur.bullet_speed), float(cur.damage) * (1.0 + _quick_bonus), float(cur["range"]),
		float(cur.knockback), int(cur.pierce), cur.bullet_color,
		float(cur.armor_pierce), float(cur.crit_mult),
		float(cur.get("interrupt_stagger", 0.0)) if bool(cur.get("interrupt", false)) else 0.0)

func start_reload() -> void:
	var id := current_id()
	var mag_size := int(cur.mag_size)
	var inf_res := Progress.has_mutator("sultan_arsenal")
	var miss := maxi(mag_size - int(mags[id]), 0)
	var need := miss if inf_res else mini(miss, maxi(int(reserves[id]), 0))
	if reloading or need <= 0:
		return
	var full_time := float(cur.reload_time)
	# Durasi sebanding dengan sisa peluru yang kurang, sehingga melanjutkan reload
	# setelah ganti senjata tidak mengulang dari awal (diberi durasi minimum singkat).
	var ratio_need := float(need) / float(maxi(mag_size, 1))
	_reload_id = id
	_reload_target = need
	_reload_loaded = 0
	_reload_total_time = maxf(full_time * ratio_need, minf(full_time, 0.25))
	reload_left = _reload_total_time
	reloading = true
	_cycle_wid = ""
	_cycle_left = 0.0
	reload_seq += 1
	_reload_sfx_cd = 0.08
	Stats.tutorial("reload")
	Sfx.play("reload")
	changed.emit()

func _apply_reload_progress() -> void:
	if not reloading or _reload_target <= 0 or _reload_id == "":
		return
	var ratio := reload_ratio()
	var should_have := mini(_reload_target, int(floor(ratio * float(_reload_target) + 0.0001)))
	var add := should_have - _reload_loaded
	if add <= 0:
		return
	var s := Progress.effective(_reload_id)
	var inf_res := Progress.has_mutator("sultan_arsenal")
	var room := maxi(int(s.mag_size) - int(mags[_reload_id]), 0)
	var avail := room if inf_res else maxi(int(reserves[_reload_id]), 0)
	var actual := mini(add, mini(room, avail))
	if actual > 0:
		mags[_reload_id] = int(mags[_reload_id]) + actual
		if not inf_res:
			reserves[_reload_id] = int(reserves[_reload_id]) - actual
		_reload_loaded += actual
		changed.emit()
		if reload_left > 0.0 and _reload_sfx_cd <= 0.0:
			Sfx.play("reload_step", -7.0, 0.92 + 0.22 * ratio)
			_reload_sfx_cd = 0.14

func cancel_reload() -> void:
	if not reloading:
		return
	_apply_reload_progress()
	var prev_id := _reload_id
	var loaded := _reload_loaded
	reloading = false
	reload_left = 0.0
	_reload_id = ""
	_reload_total_time = 0.0
	_reload_target = 0
	_reload_loaded = 0
	if loaded > 0 and prev_id != "" and mags.has(prev_id):
		var s := Progress.effective(prev_id)
		Fx.popup(_player.global_position + Vector2(0.0, -56.0),
			"%s %d/%d" % [s.name, int(mags[prev_id]), int(s.mag_size)], Color("6ee8ff"))
	changed.emit()

func _finish_reload() -> void:
	var id := _reload_id if _reload_id != "" else current_id()
	var s := Progress.effective(id)
	var inf_res := Progress.has_mutator("sultan_arsenal")
	var remaining_target := maxi(_reload_target - _reload_loaded, 0)
	var room := maxi(int(s.mag_size) - int(mags[id]), 0)
	var avail := room if inf_res else maxi(int(reserves[id]), 0)
	var n := mini(remaining_target, mini(room, avail))
	if n > 0:
		mags[id] = int(mags[id]) + n
		if not inf_res:
			reserves[id] = int(reserves[id]) - n
	reloading = false
	reload_left = 0.0
	_reload_id = ""
	_reload_total_time = 0.0
	_reload_target = 0
	_reload_loaded = 0
	Sfx.play("reload_rack", -5.0)
	changed.emit()

## Tambah cadangan amunisi senjata tertentu. Mengembalikan jumlah yang benar-benar masuk.
func add_ammo_to(id: String, amount: int) -> int:
	if not reserves.has(id):
		return 0
	var s := Progress.effective(id)
	var room: int = int(s.max_reserve) - int(reserves[id])
	var n := clampi(amount, 0, maxi(room, 0))
	reserves[id] = int(reserves[id]) + n
	if n > 0:
		changed.emit()
	return n

func add_ammo(amount: int) -> void:
	add_ammo_to(current_id(), amount)
