extends Node2D
## Arena utama: lantai, dinding, platform (bisa dihancurkan boss), bahaya, atmosfer, wave, merchant.

const WAVE_MANAGER := preload("res://scripts/arena/wave_manager.gd")
const MERCHANT := preload("res://scripts/arena/merchant.gd")
const HAZARDS := preload("res://scripts/arena/hazards.gd")
const ATMOSPHERE := preload("res://scripts/arena/atmosphere.gd")
const SHOP := preload("res://scripts/ui/shop.gd")
const PAUSE := preload("res://scripts/ui/pause_menu.gd")
const DEV_PANEL := preload("res://scripts/ui/dev_panel.gd")
const GAME_OVER := preload("res://scripts/ui/game_over.gd")
const PERK_SELECT := preload("res://scripts/ui/perk_select.gd")
const ENDING := preload("res://scripts/ui/ending_screen.gd")
const TUTORIAL := preload("res://scripts/arena/tutorial.gd")
const AreaProfile := preload("res://scripts/arena/area_profile.gd")
const AREA_PROPS := preload("res://scripts/arena/area_props.gd")
const SpriteLib := preload("res://scripts/components/sprite_lib.gd")
const UI := preload("res://scripts/ui/ui_util.gd")
const PAGES := preload("res://scripts/ui/menu_pages.gd")
const ARENA_STATE := preload("res://scripts/arena/arena_state.gd")

const WIDTH := 1280   # sama dengan GameConfig.ARENA_W
const HEIGHT := 360
const FLOOR_Y := 320
const MERCHANT_X := 824.0   # sisi kanan arena, zona terbuka bebas platform (celah x=752..896)
const ENEMY_PROJ := preload("res://scripts/projectiles/enemy_projectile.gd")

# Denah platform dinamis per map (diperbarui lewat rebuild_platforms saat pindah map).
# Lompatan pemain ~65px -> tiap tingkat naik <= 45px & celah Merchant selalu bebas!
var PLATFORMS: Array[Rect2] = []

@onready var player = $Player
@onready var hud = $HUD

var waves
var merchant: Node2D = null
var hazards
var pause_menu: CanvasLayer = null
var _plat_body: StaticBody2D = null
var _left_wall_shape: CollisionShape2D = null
var _right_wall_shape: CollisionShape2D = null
var plat_shapes: Array[CollisionShape2D] = []
var plat_down: Array[float] = []
var _plat_debris: Array = []   # serpihan baja & percikan saat platform hancur
var _surf_dirty := true
var _surf_cache: Array = []
var _boss_beaten_wave := -1   # wave tempat boss terakhir benar-benar dikalahkan (syarat layar perk)
var atmosphere: Node2D
var area_props: Node2D
var area_id := "kota"
var current_time_id := ""
var current_weather_id := ""
var weather_left := 0.0
var _env_key := ""
var dev_area_override := ""      # Mode Develop (F3): paksa area tertentu ("" = ikut wave otomatis)
var dev_time_override := ""      # Mode Develop (F3): paksa waktu tertentu ("" = berurutan pagi->siang->sore->malam)
var dev_weather_override := ""   # Mode Develop (F3): paksa cuaca tertentu ("" = acak berdurasi)
var _transitioning := false
var _intro_played := false
var entering_wave := 0   # >0 saat tirai sudah buka & Jocrong sedang berjalan masuk ke wave ini (HUD langsung ganti!)
var _trans_rect: ColorRect = null
var _trans_title: Label = null
var _trans_sub: Label = null
var _exit_hint_root: Control = null
var _exit_hint_lbl: Label = null
var _exit_hint_sub: Label = null
var _exit_pulse := 0.0
var _area_haz_t := 3.5

## Permukaan yang bisa diinjak (lantai + platform utuh) untuk navigasi musuh.
func get_surfaces() -> Array:
	if _surf_dirty:
		_surf_cache = [{"x0": 0.0, "x1": float(WIDTH), "y": float(FLOOR_Y)}]
		for i in PLATFORMS.size():
			if plat_down[i] <= 0.0:
				var r: Rect2 = PLATFORMS[i]
				_surf_cache.append({"x0": r.position.x, "x1": r.end.x, "y": r.position.y})
		_surf_dirty = false
	return _surf_cache

func _ready() -> void:
	add_to_group("arena")
	Fx.root = self
	Engine.time_scale = 1.0
	Sfx.play_music(_base_music())
	_build_collision()
	player.camera.limit_left = 0
	player.camera.limit_right = WIDTH
	player.camera.limit_top = 0
	player.camera.limit_bottom = HEIGHT
	hazards = HAZARDS.new()
	hazards.floor_y = FLOOR_Y
	hazards.width = WIDTH
	add_child(hazards)
	var atm := ATMOSPHERE.new()
	add_child(atm)
	move_child(atm, 0)
	atm.setup(player, WIDTH, FLOOR_Y, self)
	atmosphere = atm
	area_props = AREA_PROPS.new()
	area_props.floor_y = FLOOR_Y
	area_props.width = WIDTH
	area_props.arena = self
	add_child(area_props)
	move_child(area_props, 1)
	hud.bind_player(player)
	Progress.apply_snapshot(player)   # pulihkan item/amunisi bila lanjut dari checkpoint
	waves = WAVE_MANAGER.new()
	waves.host = self
	waves.arena_width = WIDTH
	waves.floor_y = FLOOR_Y
	waves.wave = Progress.start_wave - 1
	add_child(waves)
	hud.bind_waves(waves)
	waves.wave_started.connect(_on_wave_started)
	waves.wave_cleared.connect(_on_wave_cleared)
	waves.boss_defeated.connect(_on_boss_defeated)
	waves.boss_spawned.connect(_on_boss_spawned)
	player.died.connect(_on_player_died)
	add_child(SHOP.new())
	pause_menu = PAUSE.new()
	add_child(pause_menu)
	if Progress.dev_mode:
		add_child(DEV_PANEL.new())
	var next := Settings.action_text("next_wave")
	if Progress.resume_suspend_pending:
		Progress.resume_suspend_pending = false
		var sd := Progress.load_suspend_data()
		Progress.delete_suspend()
		if ARENA_STATE.restore(self, sd):
			if Progress.perk_pending and not Progress.perk_offer.is_empty():
				_open_perk_select.call_deferred()
			elif waves.phase == "fighting":
				# Masuk dalam kondisi jeda agar pemain bisa melihat posisi musuh & proyektil sebelum melanjutkan
				pause_menu.open.call_deferred()
			else:
				hud.show_message("PROGRES TERAKHIR DIPULIHKAN  —  WAVE %d\nTekan [%s] untuk mulai" % [waves.wave + 1, next], 4.0)
			return
	match Progress.mode:
		"practice":
			_spawn_merchant(false, true)
			waves.auto_start_enabled = false
			hud.show_message("LATIHAN BOSS: %s\nPerlengkapan penuh (item, amunisi, Murka) · simpanan tidak berubah" % String(GameConfig.BOSS_NAMES.get(Progress.practice_boss, "")), 3.0)
			get_tree().create_timer(1.6, false).timeout.connect(func():
				if waves.phase == "intermission":
					waves.start_next_wave())
		"endless":
			_spawn_merchant(true, true)
			hud.show_message("MODE ENDLESS  [%s]\nSatu nyawa · merchant selalu buka · wave mulai otomatis" % Progress.difficulty_name(), 4.0)
		"tutorial":
			_spawn_merchant(true, true)
			waves.auto_start_enabled = false
			var tut: Node = TUTORIAL.new()
			tut.name = "Tutorial"
			add_child(tut)
		_:
			if Progress.retry_boss:   # "Coba lagi boss": jeda belanja tidak diulang
				_spawn_merchant(false, true)
				hud.show_message("COBA LAGI BOSS  —  WAVE %d\nJalan ke kanan layar → bila siap" % Progress.start_wave, 4.0)
				Progress.retry_boss = false
			else:
				_spawn_merchant(Progress.start_wave > 1, true)
				if Progress.dev_mode:
					hud.show_message("MODE DEVELOP (UJI COBA)\nTekan [F3] buka panel / spawn dummy", 3.0)
					if DisplayServer.get_name() != "headless" and Progress.start_wave <= 1:
						_play_intro_walk_in.call_deferred()
				elif Progress.start_wave > 1:   # lanjut dari checkpoint: belanja dulu, lalu jalan ke kanan
					hud.show_message("LANJUT DARI CHECKPOINT  [%s]\nBelanja dulu, lalu jalan ke kanan layar → untuk WAVE %d" % [Progress.difficulty_name(), Progress.start_wave], 4.0)
				else:
					hud.show_message("Kesulitan: %s\nBersiap..." % Progress.difficulty_name(), 2.0)
					if DisplayServer.get_name() != "headless":
						_play_intro_walk_in.call_deferred()
	_build_transition_ui()
	if Progress.perk_pending and not Progress.perk_offer.is_empty():   # keluar saat layar perk terbuka
		_open_perk_select.call_deferred()
	update_area_time(true)
	if area_id != "kota" and Progress.mode in ["campaign", "endless"]:
		hud.show_message("AREA: %s\n%s" % [AreaProfile.area_by_id(area_id).name, hud.message.text], 4.0)

## Mode Develop (F3): ganti latar tempat, waktu, & cuaca secara instan untuk inspeksi visual.
func set_dev_environment(a_id: String, t_id: String, w_id := "") -> void:
	dev_area_override = a_id
	dev_time_override = t_id
	dev_weather_override = w_id
	_env_key = ""
	update_area_time(true)

func _resolve_area_id(wave_n: int) -> String:
	if Progress.dev_mode and dev_area_override != "":
		return dev_area_override
	return AreaProfile.area_id_for_wave(wave_n)

func _resolve_time_id(wave_n: int) -> String:
	if Progress.dev_mode and dev_time_override != "" and GameConfig.TIME_OF_DAY.has(dev_time_override):
		return dev_time_override
	return AreaProfile.time_id(wave_n)

func _resolve_weather_id() -> String:
	if Progress.dev_mode and dev_weather_override != "" and GameConfig.WEATHERS.has(dev_weather_override):
		return dev_weather_override
	if Progress.mode == "tutorial":
		return "cerah"
	if current_weather_id == "" or not GameConfig.WEATHERS.has(current_weather_id):
		current_weather_id = "cerah"
		if weather_left <= 0.0:
			weather_left = randf_range(45.0, 85.0)
	return current_weather_id

func _apply_environment(aid: String, tid: String, wid: String, instant: bool) -> void:
	var a := AreaProfile.area_by_id(aid)
	var td := AreaProfile.time_of_day(tid)
	var wd := AreaProfile.weather_data(wid)
	current_time_id = tid
	current_weather_id = wid
	_env_key = "%s/%s/%s" % [aid, tid, wid]
	if aid != area_id or PLATFORMS.is_empty():
		area_id = aid
		rebuild_platforms(area_id)
		if is_instance_valid(area_props):
			area_props.set_area(area_id)
		queue_redraw()
	if is_instance_valid(atmosphere):
		atmosphere.apply_environment(td, wd, a, instant)

## F10: Waktu berurutan realistis per wave (pagi -> siang -> sore -> malam -> pagi),
## sedangkan cuaca acak dengan durasi waktu nyata (~2-3 menit) yang bertahan lintas wave.
func update_area_time(instant := false) -> void:
	var n := AreaProfile.display_wave(waves)
	var aid := _resolve_area_id(n)
	var tid := _resolve_time_id(n)
	var wid := _resolve_weather_id()
	var key := "%s/%s/%s" % [aid, tid, wid]
	if key == _env_key and not instant:
		return
	_apply_environment(aid, tid, wid, instant)

## Hitung mundur durasi cuaca (waktu nyata). Saat habis, ganti ke cuaca acak baru secara mulus (~3 detik)
## tanpa menunggu ganti wave; dan saat ganti wave sebelum timer habis, cuaca tetap berlanjut!
func _step_weather(delta: float) -> void:
	if _transitioning or Progress.mode == "tutorial" or player == null or player.health.dead:
		return
	if Progress.dev_mode and dev_weather_override != "":
		return
	if current_weather_id == "" or not GameConfig.WEATHERS.has(current_weather_id):
		_resolve_weather_id()
		return
	weather_left -= delta
	if weather_left <= 0.0:
		var next_w := AreaProfile.roll_weather_id(current_weather_id)
		weather_left = AreaProfile.roll_weather_duration(next_w)
		_apply_environment(area_id, current_time_id if current_time_id != "" else _resolve_time_id(AreaProfile.display_wave(waves)), next_w, false)

func _build_transition_ui() -> void:
	var cl := CanvasLayer.new()
	cl.name = "TransitionLayer"
	cl.layer = 25
	add_child(cl)
	_trans_rect = ColorRect.new()
	_trans_rect.color = Color(0.02, 0.02, 0.05, 0.0)
	_trans_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_trans_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_trans_rect)
	var cen := CenterContainer.new()
	cen.set_anchors_preset(Control.PRESET_FULL_RECT)
	cen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(cen)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 3)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cen.add_child(vb)
	_trans_sub = UI.label(vb, "", 10, Color("ffd36b"))
	_trans_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_trans_sub.modulate.a = 0.0
	_trans_title = UI.label(vb, "", 20, Color("fff4d6"))
	_trans_title.add_theme_font_override("font", UI.title_font())
	_trans_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_trans_title.modulate.a = 0.0

	# Penanda arcade "LANJUT ->" di tepi kanan viewport saat jeda wave
	var hl := CanvasLayer.new()
	hl.name = "ExitHintLayer"
	hl.layer = 12
	add_child(hl)
	_exit_hint_root = Control.new()
	_exit_hint_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_exit_hint_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_exit_hint_root.visible = false
	hl.add_child(_exit_hint_root)
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = Vector2(476.0, 142.0)
	box.custom_minimum_size = Vector2(154.0, 42.0)
	box.add_theme_stylebox_override("panel", UI._make_box(Color(0.05, 0.04, 0.08, 0.84), Color("ffd36b"), 1, 3, 6, 4))
	_exit_hint_root.add_child(box)
	var evb := VBoxContainer.new()
	evb.alignment = BoxContainer.ALIGNMENT_CENTER
	evb.add_theme_constant_override("separation", 1)
	evb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(evb)
	_exit_hint_lbl = UI.label(evb, "LANJUT  ▶▶", 11, Color("ffd36b"))
	_exit_hint_lbl.add_theme_font_override("font", UI.title_font())
	_exit_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_exit_hint_sub = UI.label(evb, "Jalan ke kanan layar", 8, Color("dce6f5"))
	_exit_hint_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _exit_gate_open() -> bool:
	if _transitioning or waves == null or player == null or player.health.dead:
		return false
	if waves.phase != "intermission":
		return false
	if not waves.auto_start_enabled or Progress.perk_pending:
		return false
	if Progress.mode in ["tutorial", "practice"]:
		return false
	if waves.wave <= 0 and Progress.start_wave <= 1 and not _intro_played:
		return false   # game baru langsung main Wave 1 dulu; baru jalan ke kanan setelah wave selesai!
	if waves._intermission_t < 1.2:
		return false
	return true

## Animasi masuk dari balik layar kiri: dipakai di awal Wave 1 DAN tiap selesai pindah layar ke kanan!
func _walk_enter_from_left(target_x := 155.0) -> void:
	if not is_inside_tree() or player == null:
		return
	if is_instance_valid(_left_wall_shape):
		_left_wall_shape.disabled = true
	player.cutscene_locked = true
	player.cutscene_walk = 1.05
	var t_in := 0.0
	while t_in < 1.8 and is_inside_tree() and player.global_position.x < target_x:
		await get_tree().physics_frame
		t_in += get_physics_process_delta_time()
	if not is_inside_tree():
		return
	# Pastikan karakter berhenti rapi di dalam layar sebelum tembok kiri ditutup & kontrol dibuka
	player.global_position = Vector2(maxf(player.global_position.x, target_x), minf(player.global_position.y, float(FLOOR_Y)))
	player.cutscene_walk = 0.0
	player.velocity.x = 0.0
	player.cutscene_locked = false
	if is_instance_valid(_left_wall_shape):
		_left_wall_shape.disabled = false

## Intro Wave 1 (Game Baru): karakter muncul berjalan dari balik layar kiri -> berhenti di posisi pas -> Wave 1 dimulai!
func _play_intro_walk_in() -> void:
	if _transitioning or not is_inside_tree() or waves == null or waves.wave != 0 or waves.phase != "intermission":
		return
	_transitioning = true
	if is_instance_valid(_left_wall_shape):
		_left_wall_shape.disabled = true
	player.cutscene_locked = true
	player.cutscene_walk = 0.0
	player.global_position = Vector2(-28.0, float(FLOOR_Y))
	player.velocity = Vector2.ZERO
	if player.camera != null:
		player.camera.reset_smoothing()
	await get_tree().create_timer(0.18, false).timeout
	if not is_inside_tree():
		return
	await _walk_enter_from_left(155.0)
	if not is_inside_tree():
		return
	_transitioning = false
	_intro_played = true
	if waves.phase == "intermission" and waves.wave == 0:
		waves.start_next_wave()

## Sekuens pindah tempat mulus: Jocrong jalan menghilang ke sisi kanan -> tirai gelap (+ judul area baru)
## -> tukar map/platform/cuaca di balik layar -> tirai buka -> Jocrong jalan masuk dari balik layar kiri -> mulai wave!
func _begin_walk_transition() -> void:
	if _transitioning:
		return
	_transitioning = true
	if is_instance_valid(_exit_hint_root):
		_exit_hint_root.visible = false
	if is_instance_valid(merchant) and Progress.mode != "endless":
		merchant.set_open(false)
	if is_instance_valid(hazards):
		hazards.clear()
	var next_w: int = int(waves.wave) + 1
	var next_aid := _resolve_area_id(next_w)
	var changing_map := next_aid != area_id
	var next_area := AreaProfile.area_by_id(next_aid)
	var next_tid := _resolve_time_id(next_w)
	var keep_wid := _resolve_weather_id()

	if DisplayServer.get_name() == "headless":
		_apply_environment(next_aid, next_tid, keep_wid, true)
		player.global_position = Vector2(150.0, float(FLOOR_Y))
		player.velocity = Vector2.ZERO
		if is_instance_valid(_right_wall_shape):
			_right_wall_shape.disabled = false
		_transitioning = false
		waves.start_next_wave()
		return

	# 1. Jocrong berjalan terus ke kanan sampai menghilang di balik tepi layar
	player.cutscene_locked = true
	player.cutscene_walk = 1.25
	var t_walk := 0.0
	while t_walk < 0.65 and is_inside_tree() and player.global_position.x < float(WIDTH) + 46.0:
		await get_tree().physics_frame
		t_walk += get_physics_process_delta_time()
	if not is_inside_tree():
		return
	player.cutscene_walk = 0.0
	player.velocity = Vector2.ZERO

	# 2. Tirai gelap menutup mulus (+ judul area bila pindah map)
	if changing_map:
		_trans_sub.text = "BOSS FINAL" if next_aid == "pedesaan" else "AREA BARU"
		_trans_title.text = String(next_area.name).to_upper()
	else:
		_trans_sub.text = ""
		_trans_title.text = ""
	var tw_in := create_tween()
	tw_in.tween_property(_trans_rect, "color:a", 1.0, 0.28).set_ease(Tween.EASE_IN_OUT)
	if changing_map:
		tw_in.parallel().tween_property(_trans_sub, "modulate:a", 1.0, 0.24)
		tw_in.parallel().tween_property(_trans_title, "modulate:a", 1.0, 0.24)
	await tw_in.finished
	if not is_inside_tree():
		return

	# 3. Di balik layar gelap: tukar map & platform dinamis; waktu maju berurutan, cuaca tetap sesuai timer!
	entering_wave = next_w
	_apply_environment(next_aid, next_tid, keep_wid, changing_map)
	if is_instance_valid(_left_wall_shape):
		_left_wall_shape.disabled = true   # buka tembok kiri sementara agar Jocrong bisa berjalan masuk dari kiri!
	if is_instance_valid(_right_wall_shape):
		_right_wall_shape.disabled = false
	player.global_position = Vector2(-28.0, float(FLOOR_Y))
	player.velocity = Vector2.ZERO
	if player.camera != null:
		player.camera.reset_smoothing()
	if changing_map:
		await get_tree().create_timer(0.52, false).timeout
		if not is_inside_tree():
			return

	# 4. Tirai terbuka mulus, lalu Jocrong terlihat jelas berjalan masuk dari balik layar kiri ke dalam arena!
	var tw_out := create_tween()
	tw_out.tween_property(_trans_rect, "color:a", 0.0, 0.28).set_ease(Tween.EASE_OUT)
	tw_out.parallel().tween_property(_trans_sub, "modulate:a", 0.0, 0.20)
	tw_out.parallel().tween_property(_trans_title, "modulate:a", 0.0, 0.20)
	await get_tree().create_timer(0.14, false).timeout
	if not is_inside_tree():
		return
	await _walk_enter_from_left(150.0)
	if not is_inside_tree():
		return
	entering_wave = 0
	_transitioning = false
	waves.start_next_wave()

func _exit_tree() -> void:
	Stats.flush()
	Fx.reset_time()

func _process(delta: float) -> void:
	var redraw := false
	_exit_pulse += delta
	# Buka gerbang sisi kanan & tampilkan panah LANJUT -> saat jeda wave siap dilanjut
	var gate := _exit_gate_open()
	if is_instance_valid(_right_wall_shape):
		_right_wall_shape.disabled = gate or _transitioning
	if is_instance_valid(_exit_hint_root):
		_exit_hint_root.visible = gate
		if gate:
			var next_aid := _resolve_area_id(int(waves.wave) + 1)
			var next_nm := String(AreaProfile.area_by_id(next_aid).name)
			_exit_hint_lbl.text = "PINDAH AREA  ▶▶" if next_aid != area_id else "LANJUT WAVE  ▶▶"
			_exit_hint_sub.text = ("Menuju: %s" % next_nm) if next_aid != area_id else "Jalan ke kanan layar →"
			_exit_hint_root.modulate.a = 0.72 + 0.28 * absf(sin(_exit_pulse * 4.2))
			redraw = true
	if gate and player.global_position.x >= float(WIDTH) - 18.0:
		_begin_walk_transition()
	_step_weather(delta)
	_step_area_hazard(delta)
	for i in plat_down.size():
		if plat_down[i] > 0.0:
			redraw = true
			plat_down[i] -= delta
			if plat_down[i] <= 0.0:
				plat_shapes[i].set_deferred("disabled", false)
				_surf_dirty = true
				Fx.ring(PLATFORMS[i].get_center(), Color("6ee8ff"))
	if not _plat_debris.is_empty():
		redraw = true
		var keep: Array = []
		for d in _plat_debris:
			d["life"] = float(d["life"]) - delta
			if float(d["life"]) <= 0.0:
				continue
			var v: Vector2 = d["vel"]
			v.y += 560.0 * delta
			var pos: Vector2 = d["pos"] + v * delta
			if pos.y >= float(FLOOR_Y) - 1.0:
				pos.y = float(FLOOR_Y) - 1.0
				v.y = -absf(v.y) * 0.28
				v.x *= 0.65
			d["pos"] = pos
			d["vel"] = v
			d["rot"] = float(d["rot"]) + float(d["spin"]) * delta
			keep.append(d)
		_plat_debris = keep
	if redraw:
		queue_redraw()

## Rintangan kecil khas tiap map (aktif HANYA saat bertarung, mulai map wave 11+ / non-tutorial).
func _step_area_hazard(delta: float) -> void:
	if _transitioning or waves == null or waves.phase != "fighting" or hazards == null:
		return
	if player == null or player.health.dead or Progress.mode == "tutorial":
		return
	if not GameConfig.AREA_HAZARDS.has(area_id):
		return
	if not Settings.is_area_hazard_enabled(area_id):
		return
	_area_haz_t -= delta
	if _area_haz_t > 0.0:
		return
	var hc: Dictionary = GameConfig.AREA_HAZARDS[area_id]
	_area_haz_t = float(hc.interval) * randf_range(0.88, 1.15)
	var kind := String(hc.kind)
	var dmg := float(hc.dmg) * Balance.enemy_dmg_mult
	var warn := float(hc.warn)
	var cnt := int(hc.get("count", 1))
	var px := clampf(player.global_position.x, 90.0, float(WIDTH) - 90.0)
	match kind:
		"acid_drip":
			for i in cnt:
				var tx := clampf(px + randf_range(-170.0, 170.0), 70.0, float(WIDTH) - 70.0)
				hazards.add_fire(tx, float(hc.w), warn, float(hc.burn), dmg, Color("8fd13a"))
		"rockfall":
			for i in cnt:
				var tx := clampf(px + randf_range(-200.0, 200.0), 60.0, float(WIDTH) - 60.0)
				var is_big := randf() < 0.42
				hazards.add_rain(tx, warn + 0.22 * float(i), dmg * (1.25 if is_big else 1.0), "puing" if is_big else "batu")
		"fire_vent":
			for i in cnt:
				var tx := clampf(px + (randf_range(-190.0, 190.0) if i == 0 else randf_range(-340.0, 340.0)), 70.0, float(WIDTH) - 70.0)
				hazards.add_fire(tx, float(hc.w), warn, float(hc.burn), dmg, Color("ff6a2a"))
		"lightning":
			var tx := clampf(px + randf_range(-120.0, 120.0), 70.0, float(WIDTH) - 70.0)
			hazards.add_blast(tx, warn, dmg, float(hc.w), 240.0, Color("7fdcff"))
			if is_instance_valid(atmosphere):
				atmosphere.trigger_lightning(false)
		"searchlight":
			var tx := clampf(px + randf_range(-80.0, 80.0), 70.0, float(WIDTH) - 70.0)
			hazards.add_blast(tx, warn, dmg, float(hc.w), 180.0, Color("ffd36b"))
		"sec_laser":
			var lk: String = String(["head", "low", "vert"].pick_random())
			hazards.add_laser(lk, px, warn, dmg)
		"mirror_shard":
			for i in cnt:
				var side := -1.0 if i % 2 == 0 else 1.0
				var sp := Vector2(clampf(px + side * randf_range(180.0, 290.0), 50.0, float(WIDTH) - 50.0), randf_range(120.0, 230.0))
				var pr: Node2D = ENEMY_PROJ.new()
				add_child(pr)
				pr.global_position = sp
				var ppos: Vector2 = player.global_position
				var dir: Vector2 = (ppos + Vector2(0.0, -22.0) - sp).normalized()
				pr.setup(dir, 165.0, dmg, true, "orb")
				pr.skin = "pecahan_kaca"
				Fx.ring(sp, Color("b86bff"))
		"panel_shock":
			for i in cnt:
				var tx := clampf(px + randf_range(-180.0, 180.0), 70.0, float(WIDTH) - 70.0)
				hazards.add_blast(tx, warn + 0.15 * float(i), dmg, float(hc.w), 120.0, Color("ff3a4a"))
		"coconut_drop":
			var tx := clampf(px + randf_range(-140.0, 140.0), 70.0, float(WIDTH) - 70.0)
			hazards.add_rain(tx, warn, dmg, "kelapa")
			if randf() < 0.42:
				var fx := clampf(px + (180.0 if randf() < 0.5 else -180.0), 80.0, float(WIDTH) - 80.0)
				hazards.add_fire(fx, float(hc.w), warn + 0.2, float(hc.burn), dmg * 0.65, Color("ff7a2a"))

# ---------- platform bisa dihancurkan (dipakai boss) ----------
## Hancurkan platform terdekat dari x selama secs detik. Mengembalikan indeksnya.
func break_platform_near(x: float, secs: float) -> int:
	var best := -1
	var best_d := 1e9
	for i in PLATFORMS.size():
		if plat_down[i] > 0.0:
			continue
		var d := absf(PLATFORMS[i].get_center().x - x)
		if d < best_d:
			best_d = d
			best = i
	if best >= 0:
		_break(best, secs)
	return best

## Indeks platform yang sedang diinjak pos (kaki), atau -1.
func platform_under(pos: Vector2) -> int:
	for i in PLATFORMS.size():
		var r: Rect2 = PLATFORMS[i]
		if plat_down[i] <= 0.0 and absf(pos.y - r.position.y) < 6.0 				and pos.x >= r.position.x - 4.0 and pos.x <= r.end.x + 4.0:
			return i
	return -1

## Hancurkan platform yang sedang diinjak pos. Mengembalikan indeksnya, -1 bila tidak menginjak platform.
func break_platform_under(pos: Vector2, secs: float) -> int:
	var i := platform_under(pos)
	if i >= 0:
		_break(i, secs)
	return i

func break_all_platforms(secs: float) -> void:
	for i in PLATFORMS.size():
		_break(i, secs)

func _break(i: int, secs: float) -> void:
	plat_down[i] = secs
	_surf_dirty = true
	plat_shapes[i].set_deferred("disabled", true)
	var r: Rect2 = PLATFORMS[i]
	Fx.explosion(r.get_center(), 22.0, Color("8a7a6a"))
	Sfx.play("explosion", -8.0, 1.4)
	# Serpihan baja & percikan las berhamburan turun saat catwalk roboh
	var chunks := clampi(int(r.size.x / 14.0), 6, 14)
	for k in chunks:
		var px := lerpf(r.position.x + 12.0, r.end.x - 12.0, float(k) / float(maxi(chunks - 1, 1)))
		_plat_debris.append({
			"pos": Vector2(px + randf_range(-4.0, 4.0), r.position.y + randf_range(0.0, 6.0)),
			"vel": Vector2(randf_range(-65.0, 65.0), randf_range(-90.0, -15.0)),
			"sz": Vector2(randf_range(4.0, 9.0), randf_range(2.0, 4.0)),
			"rot": randf_range(0.0, TAU),
			"spin": randf_range(-7.0, 7.0),
			"life": randf_range(0.7, 1.35),
			"max_life": 1.35,
			"spark": k % 3 == 0,
		})
	queue_redraw()

func _on_wave_started(n: int, boss: bool) -> void:
	if is_instance_valid(merchant) and Progress.mode != "endless":   # Endless: merchant selalu buka
		merchant.set_open(false)
	player.second_wind_used = false
	# Checkpoint diperbarui di AWAL wave setelah boss (6, 11, 16, ...): uang, upgrade, amunisi, dan
	# item dipatok pada kondisi saat wave itu dimulai, jadi mati di wave berikutnya mengembalikan ke sini.
	if n > 1 and (n - 1) % 5 == 0:
		Progress.save_checkpoint(n, player)
	if boss:   # sampai di boss = checkpoint ikut maju ke boss (Lanjutkan tidak mengulang dari wave setelah boss sebelumnya)
		Progress.save_checkpoint(n, player)
		# "Coba lagi boss": kondisi persis saat boss dimulai (harus setelah save_checkpoint, yang menghapus boss_ckpt lama)
		Progress.save_boss_checkpoint(n, player)
	if waves.is_final_wave(n):
		hud.show_message("BOSS FINAL\n%s" % String(GameConfig.BOSS_NAMES.get(GameConfig.FINAL_BOSS.id, "")), 3.0)
	else:
		hud.show_message("BOSS WAVE %d" % n if boss else "WAVE %d" % n, 2.0)
	_area_haz_t = 3.5
	update_area_time(false)

func _on_wave_cleared(n: int) -> void:
	if is_instance_valid(hazards):
		hazards.clear()
	var bonus := Balance.wave_bonus(n)
	Progress.add_money(bonus)
	Progress.full_heal_used = false   # HP penuh boleh dibeli lagi di jeda ini
	Stats.on_wave_cleared(n)
	if Progress.mode == "practice":
		return
	_spawn_merchant(true, false)
	var go_txt := "Jalan ke kanan layar → untuk lanjut" if Progress.mode == "campaign" else ("Siap lanjut: [%s] / jalan kanan →" % Settings.action_text("next_wave"))
	var msg := "WAVE %d CLEAR  +%s\nMerchant: [%s]   |   %s" % [n, Progress.rp(bonus), Settings.action_text("interact"), go_txt]
	var boss_wave: bool = n % 5 == 0 or waves.is_final_wave(n)
	# Perk setelah tiap boss (kampanye & Endless): kartu diacak dulu dan ikut tersimpan di checkpoint
	if boss_wave and _boss_beaten_wave == n and not waves.is_final_wave(n) and not Progress.dev_mode and Progress.mode in ["campaign", "endless"]:
		Progress.roll_perk_offer(n)
	if boss_wave and not Progress.dev_mode and Progress.is_campaign():   # checkpoint setelah tiap boss
		Progress.save_checkpoint(n + 1, player)
		Sfx.play("pickup", -2.0, 0.6)
		msg = "CHECKPOINT  (wave %d tersimpan)\n" % (n + 1) + msg
	# Jangan langsung loncat map saat boss baru mati — map baru dimuat mulus saat pemain berjalan ke kanan!
	var next_aid := _resolve_area_id(n + 1)
	if next_aid != area_id:
		msg = "MENUJU AREA BARU — %s →\n" % AreaProfile.area_by_id(next_aid).name + msg
	if Progress.mode == "endless":
		msg = "WAVE %d CLEAR  +%s   ·   SKOR %d\nWave berikutnya mulai otomatis  |  [%s] / jalan kanan →" % [n, Progress.rp(bonus), Progress.endless_score, Settings.action_text("next_wave")]
	hud.show_message(msg, 4.5)
	if Progress.perk_pending:
		waves.auto_start_enabled = false
		get_tree().create_timer(2.5, false).timeout.connect(_open_perk_select)

## Layar pilih perk (game dijeda). Wave berikutnya baru bisa dimulai setelah memilih.
func _open_perk_select() -> void:
	if not Progress.perk_pending or get_tree().get_first_node_in_group("perk_select") != null:
		return
	if player.health.dead:
		return
	waves.auto_start_enabled = false
	var ps: CanvasLayer = PERK_SELECT.new()
	ps.chosen.connect(func(id: String):
		waves.auto_start_enabled = Progress.mode != "tutorial"
		waves._intermission_t = 0.0
		hud.show_message("PERK: %s\n%s" % [GameConfig.PERKS[id].name, GameConfig.PERKS[id].desc], 3.5))
	add_child(ps)

## Musik dasar mode ini (F12). Lagu yang belum ada filenya otomatis memakai cadangan (Sfx.MUSIC_FALLBACK).
func _base_music() -> String:
	match Progress.mode:
		"tutorial": return "tutorial"
		"endless": return "endless"
	return "fight"

func _on_boss_spawned(b) -> void:
	Sfx.play_music("boss_final" if String(b.type_id) in ["architect", String(GameConfig.FINAL_BOSS.id)] else "boss")

## Ringkasan saat boss dikalahkan (F2) + hasil Latihan Boss.
func _on_boss_defeated(boss_node, summary: Dictionary) -> void:
	_boss_beaten_wave = waves.wave
	Sfx.play_jingle("victory")
	Sfx.play_music(_base_music())
	_show_boss_defeated_banner(String(boss_node.type_id), summary)
	if Progress.mode == "campaign" and String(boss_node.type_id) == String(GameConfig.FINAL_BOSS.id):
		# boss final kalah (ketiduran) -> layar TAMAT
		await get_tree().create_timer(3.0, true, false, true).timeout
		if is_inside_tree() and not player.health.dead and get_node_or_null("Ending") == null:
			add_child(ENDING.new())
		return
	if Progress.mode == "practice":
		await get_tree().create_timer(2.2, true, false, true).timeout
		if not is_inside_tree() or player.health.dead:
			return
		var go := GAME_OVER.new()
		go.practice_win = true
		go.summary = summary
		go.wave_reached = waves.wave
		add_child(go)

func _show_boss_defeated_banner(boss_id: String, summary: Dictionary) -> void:
	var old := get_node_or_null("BossDefeatedBanner")
	if old != null:
		old.queue_free()
	var cl := CanvasLayer.new()
	cl.name = "BossDefeatedBanner"
	cl.layer = 18
	add_child(cl)

	var holder := CenterContainer.new()
	holder.position = Vector2(0.0, 24.0)
	holder.size = Vector2(640.0, 72.0)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(holder)

	var is_new := bool(summary.get("new_best", false))
	var is_baz := bool(summary.get("bazooka", false))
	var hits: int = int(summary.get("hits", 0))
	var nohit := (hits == 0 and not is_baz)
	var border_col := UI.COL_ACCENT if is_new else (Color("65e88c") if nohit else Color(0.95, 0.78, 0.38, 0.85))

	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(304.0, 56.0)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UI._make_box(Color(0.048, 0.054, 0.090, 0.94), border_col, 1, 3, 10, 6, 8)
	sb.border_width_top = 2
	sb.border_width_left = 3
	pc.add_theme_stylebox_override("panel", sb)
	holder.add_child(pc)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(row)

	# Potret boss yang baru ditumbangkan
	var btex := SpriteLib.get_tex("res://assets/visuals/enemies/%s.png" % boss_id)
	var f := PanelContainer.new()
	f.custom_minimum_size = Vector2(38, 38)
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_theme_stylebox_override("panel", UI._make_box(Color(0.03, 0.035, 0.06, 0.98), border_col, 1, 2, 2, 2))
	row.add_child(f)
	var pic := TextureRect.new()
	pic.texture = btex
	pic.custom_minimum_size = Vector2(32, 32)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_child(pic)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)

	# Baris atas: ikon mahkota + "BOSS DIKALAHKAN" + lencana REKOR / BAZOKA
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 5)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	var cr := TextureRect.new()
	cr.texture = PAGES._px_icon("crown")
	cr.custom_minimum_size = Vector2(10, 10)
	cr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(cr)
	var hdr := UI.label(top, "BOSS DIKALAHKAN", 9, UI.COL_ACCENT)
	hdr.add_theme_font_override("font", UI.title_font())
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(sp)
	var rec_badge: PanelContainer = null
	if is_baz:
		var bz := PAGES._pill(top, "BAZOKA", Color("ff9340"), Color(0.20, 0.09, 0.04, 0.96), Color("ff9340"), 7)
		bz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	elif is_new:
		rec_badge = PAGES._pill(top, "★ REKOR BARU!", UI.COL_ACCENT, Color(0.24, 0.17, 0.04, 0.98), UI.COL_ACCENT, 7)
		rec_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Nama boss
	var nm := String(GameConfig.BOSS_NAMES.get(boss_id, "BOSS")).to_upper()
	var nml := UI.label(col, nm, 14, Color("fff4d6"))
	nml.add_theme_font_override("font", UI.title_font())
	nml.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.02, 0.95))
	nml.add_theme_constant_override("outline_size", 3)
	nml.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Baris metrik: waktu, kena hit, + lencana TANPA HIT
	var bot := HBoxContainer.new()
	bot.add_theme_constant_override("separation", 8)
	bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bot)
	var t_lbl := UI.label(bot, "Waktu: %s" % _fmt_time(float(summary.get("time", 0.0))), 9, Color("6ee8ff"))
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h_lbl := UI.label(bot, "Kena hit: %dx" % hits, 9, Color("65e88c") if nohit else Color("ffb4a2"))
	h_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if nohit:
		var nh := PanelContainer.new()
		nh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nh.add_theme_stylebox_override("panel", UI._make_box(Color(0.07, 0.20, 0.12, 0.96), Color("65e88c"), 1, 2, 4, 1))
		bot.add_child(nh)
		var nhr := HBoxContainer.new()
		nhr.add_theme_constant_override("separation", 3)
		nhr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nh.add_child(nhr)
		var ci := TextureRect.new()
		ci.texture = PAGES._px_icon("check")
		ci.custom_minimum_size = Vector2(9, 9)
		ci.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ci.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ci.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ci.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nhr.add_child(ci)
		var nhl := UI.label(nhr, "TANPA HIT", 7, Color("65e88c"))
		nhl.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Animasi masuk -> tahan (±3 dtk total) -> keluar
	holder.modulate.a = 0.0
	var tw := cl.create_tween()
	tw.tween_property(holder, "position:y", 46.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(holder, "modulate:a", 1.0, 0.22)
	tw.tween_interval(2.55)
	tw.tween_property(holder, "position:y", 30.0, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(holder, "modulate:a", 0.0, 0.34)
	tw.tween_callback(cl.queue_free)
	if rec_badge != null:
		var rtw := cl.create_tween().set_loops(5)
		rtw.tween_property(rec_badge, "modulate", Color(1.22, 1.12, 0.85, 1.0), 0.26)
		rtw.tween_property(rec_badge, "modulate", Color(0.92, 0.92, 0.92, 1.0), 0.26)

static func _fmt_time(sec: float) -> String:
	var s := int(sec)
	return "%d:%02d" % [s / 60, s % 60]

func _spawn_merchant(open := true, instant := false) -> void:
	if not is_instance_valid(merchant):
		merchant = MERCHANT.new()
		add_child(merchant)
		var idx := area_props.get_index() + 1 if is_instance_valid(area_props) else 1
		move_child(merchant, idx)
		merchant.global_position = Vector2(MERCHANT_X, FLOOR_Y)
	merchant.set_open(open, instant)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_suspend_if_eligible()
		Stats.flush()

## Simpan snapshot penuh progres saat ini jika pemain sedang hidup di Kampanye (bukan dev/tutorial/practice/mati).
func save_suspend_if_eligible() -> bool:
	if not Progress.is_campaign() or Progress.dev_mode:
		return false
	if player == null or not is_instance_valid(player) or player.health.dead:
		return false
	if get_node_or_null("GameOver") != null:
		return false
	Progress.save_suspend(ARENA_STATE.capture(self))
	return true

func _on_player_died() -> void:
	Progress.delete_suspend()
	var boss_id := ""
	var in_boss_wave: bool = waves.phase == "fighting" and waves.is_boss_wave(waves.wave)
	if waves.boss_alive:   # kalah dari boss: catat; setelah 3x muncul petunjuk
		boss_id = waves.current_boss_id
		Progress.record_boss_loss(boss_id)
	Stats.on_player_died(waves.wave)
	Sfx.play_jingle("gameover")
	var summary := {}
	if Progress.mode == "endless":   # satu nyawa: run selesai, simpanan dihapus, skor ke leaderboard
		Progress.delete_endless()
		summary["new_record"] = Stats.on_endless_over(waves.wave)
	await get_tree().create_timer(1.2, true, false, true).timeout
	if get_tree().get_first_node_in_group("perk_select"):
		get_tree().get_first_node_in_group("perk_select").queue_free()
	var go := GAME_OVER.new()
	go.wave_reached = waves.wave
	go.died_in_boss = in_boss_wave
	go.summary = summary
	go.hint = Progress.boss_hint(boss_id) if boss_id != "" else ""
	add_child(go)

func _build_collision() -> void:
	var body := StaticBody2D.new()
	add_child(body)
	# Lantai diperpanjang 120px ke kiri & kanan agar karakter tidak jatuh ke jurang saat jalan keluar/masuk layar!
	_add_rect(body, Rect2(-120, FLOOR_Y, WIDTH + 240, 40), false)
	_left_wall_shape = _add_rect(body, Rect2(-20, 0, 20, HEIGHT + 40), false)
	_right_wall_shape = _add_rect(body, Rect2(WIDTH, 0, 20, HEIGHT + 40), false)
	# platform one-way di layer terpisah (16): peluru menembus, pemain bisa turun
	_plat_body = StaticBody2D.new()
	_plat_body.collision_layer = 16
	_plat_body.collision_mask = 0
	add_child(_plat_body)
	rebuild_platforms(area_id)

## Bangun ulang kolisi platform sesuai denah map `aid` (aman untuk lompatan & zona Merchant).
func rebuild_platforms(aid: String) -> void:
	PLATFORMS = AreaProfile.platforms_for(aid)
	for s in plat_shapes:
		if is_instance_valid(s):
			s.queue_free()
	plat_shapes.clear()
	plat_down.clear()
	_plat_debris.clear()
	if _plat_body != null:
		for r in PLATFORMS:
			plat_shapes.append(_add_rect(_plat_body, r, true))
			plat_down.append(0.0)
	_surf_dirty = true
	queue_redraw()
	if is_instance_valid(area_props):
		area_props.queue_redraw()

func _add_rect(body: StaticBody2D, r: Rect2, one_way: bool) -> CollisionShape2D:
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	cs.shape = shape
	cs.position = r.position + r.size * 0.5
	cs.one_way_collision = one_way
	body.add_child(cs)
	return cs

func _draw() -> void:
	if not bool(GameConfig.ATMOSPHERE.enabled):
		for i in 12:
			var t := float(i) / 11.0
			draw_rect(Rect2(0, i * 30, WIDTH, 30), Color("0a0c14").lerp(Color("2a1a26"), t))

	# 1. Tiang & rangka penyangga bayangan di belakang platform agar platform baja terasa menyatu dengan kota
	for i in PLATFORMS.size():
		var r: Rect2 = PLATFORMS[i]
		var broken := plat_down.size() > i and plat_down[i] > 0.0
		var lx := r.position.x + 12.0
		var rx := r.end.x - 16.0
		# Kolom besi latar gelap menancap ke jalanan (tetap berdiri walau dek tengah hancur!)
		draw_rect(Rect2(lx, r.end.y, 4.0, FLOOR_Y - r.end.y), Color(0.08, 0.10, 0.16, 0.72))
		draw_rect(Rect2(lx + 1.0, r.end.y, 1.0, FLOOR_Y - r.end.y), Color(0.16, 0.20, 0.30, 0.55))
		draw_rect(Rect2(rx, r.end.y, 4.0, FLOOR_Y - r.end.y), Color(0.08, 0.10, 0.16, 0.72))
		draw_rect(Rect2(rx + 1.0, r.end.y, 1.0, FLOOR_Y - r.end.y), Color(0.16, 0.20, 0.30, 0.55))
		if not broken:
			# Siku penyangga diagonal di bawah kedua ujung platform
			draw_line(Vector2(lx + 4.0, r.end.y + 14.0), Vector2(lx + 18.0, r.end.y + 1.0), Color(0.12, 0.15, 0.23, 0.78), 2.0)
			draw_line(Vector2(rx, r.end.y + 14.0), Vector2(rx - 14.0, r.end.y + 1.0), Color(0.12, 0.15, 0.23, 0.78), 2.0)
			# Kabel utilitas tipis menggantung melengkung di bawah platform
			var xm := r.get_center().x
			draw_line(Vector2(lx + 4.0, r.end.y + 4.0), Vector2(xm, r.end.y + 13.0), Color(0.05, 0.06, 0.10, 0.75), 1.0)
			draw_line(Vector2(xm, r.end.y + 13.0), Vector2(rx, r.end.y + 4.0), Color(0.05, 0.06, 0.10, 0.75), 1.0)

	# 2. Lampu jalan kota + sorotan kabut cahaya lembut (hanya area Jalan Kota; area lain: area_props.gd)
	var lamp_tex := SpriteLib.get_tex("res://assets/visuals/env/streetlamp.png")
	for x in (range(100, WIDTH, 260) if area_id == "kota" else []):
		# Kerucut kabut cahaya lampu malam
		draw_colored_polygon(PackedVector2Array([
			Vector2(x + 2.0, 102.0), Vector2(x + 16.0, 102.0),
			Vector2(x + 68.0, FLOOR_Y), Vector2(x - 50.0, FLOOR_Y)
		]), Color(1.0, 0.76, 0.42, 0.032))
		if lamp_tex != null:
			draw_texture(lamp_tex, Vector2(x - 9.0, 54.0))
		else:
			draw_rect(Rect2(x, 60, 18, FLOOR_Y - 60), Color("1d2028"))
			draw_rect(Rect2(x + 4, 90, 10, 14), Color("ffb860"))

	# 3. Detail jalanan kota di tepi trotoar (barikade beton, hidran, tong sampah, rambu, grate uap)
	if area_id == "kota":
		_draw_city_street_props()

	# 4. Lantai aspal kota malam basah bertekstur
	var floor_tex := SpriteLib.get_tex("res://assets/visuals/env/floor_tile.png")
	if floor_tex != null:
		var tw := int(floor_tex.get_size().x)
		for fx in range(0, WIDTH, tw):
			draw_texture(floor_tex, Vector2(fx, FLOOR_Y))
	else:
		draw_rect(Rect2(0, FLOOR_Y, WIDTH, 40), Color("181b26"))
		draw_rect(Rect2(0, FLOOR_Y, WIDTH, 3), Color("3c455c"))

	# Saluran got (storm drain) & genangan air hujan memantulkan lampu kota di aspal
	for gx in [175, 382, 775, 1095]:
		draw_rect(Rect2(gx, FLOOR_Y + 2, 24, 5), Color("0a0b12"))
		for sx in range(gx + 3, gx + 22, 4):
			draw_rect(Rect2(sx, FLOOR_Y + 3, 2, 3), Color("24293b"))
	for x in range(100, WIDTH, 260):
		draw_rect(Rect2(x - 28.0, FLOOR_Y + 5.0, 74.0, 4.0), Color(1.0, 0.78, 0.42, 0.14))
		draw_rect(Rect2(x - 14.0, FLOOR_Y + 9.0, 46.0, 2.0), Color(1.0, 0.84, 0.56, 0.10))
	for px in [295, 585, 895, 1180]:
		var pc := Color(0.28, 0.82, 1.0, 0.13) if px % 2 == 1 else Color(1.0, 0.32, 0.58, 0.12)
		draw_rect(Rect2(px, FLOOR_Y + 6.0, 44.0, 4.0), Color(0.10, 0.14, 0.24, 0.55))
		draw_rect(Rect2(px + 6.0, FLOOR_Y + 7.0, 30.0, 2.0), pc)

	# 5. Platform catwalk baja kota bertingkat (yang hancur tampil sebagai ujung girder patah + kabel berpercik)
	var plat_tex := SpriteLib.get_tex("res://assets/visuals/env/platform_tile.png")
	var now_s := Time.get_ticks_msec() / 1000.0
	for i in PLATFORMS.size():
		var r: Rect2 = PLATFORMS[i]
		if plat_down.size() > i and plat_down[i] > 0.0:
			_draw_broken_platform(r, plat_down[i], i, now_s)
			continue
		if plat_tex != null:
			var ptw := plat_tex.get_size().x
			var px := r.position.x
			while px < r.end.x:
				var seg_w := minf(ptw, r.end.x - px)
				draw_texture_rect_region(plat_tex, Rect2(px, r.position.y, seg_w, 12.0), Rect2(0, 0, seg_w, 12.0))
				px += seg_w
			# Penutup ujung baja gelap dengan lampu penanda kuning redup (menyatu dengan malam)
			draw_rect(Rect2(r.position.x, r.position.y, 4, 6), Color("1c2130"))
			draw_rect(Rect2(r.end.x - 4, r.position.y, 4, 6), Color("1c2130"))
			draw_rect(Rect2(r.position.x + 1, r.position.y + 1, 2, 2), Color("d99b38"))
			draw_rect(Rect2(r.end.x - 3, r.position.y + 1, 2, 2), Color("d99b38"))
		else:
			draw_rect(r, Color("2a3142"))
			draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Color("556482"))

	# 5b. Serpihan baja & percikan api yang jatuh dari platform yang baru hancur
	for d in _plat_debris:
		var a := clampf(float(d["life"]) / float(d["max_life"]), 0.0, 1.0)
		var pos: Vector2 = d["pos"]
		if bool(d["spark"]):
			draw_circle(pos, 2.2 * a, Color(1.0, 0.65, 0.22, 0.85 * a))
			draw_rect(Rect2(pos.x - 0.5, pos.y - 0.5, 1.5, 1.5), Color(1.0, 0.95, 0.75, a))
		else:
			var sz: Vector2 = d["sz"]
			draw_set_transform(pos, float(d["rot"]), Vector2.ONE)
			draw_rect(Rect2(-sz * 0.5, sz), Color(0.16, 0.20, 0.28, a))
			draw_rect(Rect2(-sz.x * 0.5, -sz.y * 0.5, sz.x, 1.0), Color(0.42, 0.49, 0.64, a))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 6. Dinding pembatas kiri & kanan (sisi kanan terbuka saat gerbang lanjut wave aktif!)
	draw_rect(Rect2(-20, 0, 20, HEIGHT), Color("0d0f18"))
	draw_rect(Rect2(-2, 0, 3, FLOOR_Y), Color("283047"))
	if _exit_gate_open():
		var ep := 0.55 + 0.45 * absf(sin(_exit_pulse * 5.0))
		draw_rect(Rect2(WIDTH - 42, FLOOR_Y - 82, 42, 82), Color(1.0, 0.82, 0.36, 0.08 * ep))
		for ci in 3:
			var cx := float(WIDTH) - 36.0 + float(ci) * 11.0 + fmod(_exit_pulse * 22.0, 10.0)
			var cy := float(FLOOR_Y) - 34.0
			draw_polyline(PackedVector2Array([
				Vector2(cx - 5.0, cy - 8.0), Vector2(cx + 2.0, cy), Vector2(cx - 5.0, cy + 8.0)
			]), Color(1.0, 0.85, 0.38, (0.45 + 0.45 * ep)), 2.2)
	else:
		draw_rect(Rect2(WIDTH, 0, 20, HEIGHT), Color("0d0f18"))
		draw_rect(Rect2(WIDTH - 1, 0, 3, FLOOR_Y), Color("283047"))

func _draw_city_street_props() -> void:
	# Barikade beton jalan (Jersey barriers) dengan strip bahaya usang
	for bx in [335.0, 945.0]:
		draw_colored_polygon(PackedVector2Array([
			Vector2(bx, FLOOR_Y), Vector2(bx + 36, FLOOR_Y),
			Vector2(bx + 32, FLOOR_Y - 14), Vector2(bx + 4, FLOOR_Y - 14)
		]), Color("252936"))
		draw_rect(Rect2(bx + 4, FLOOR_Y - 14, 28, 2), Color("464e66"))
		for sx in range(6, 28, 8):
			draw_rect(Rect2(bx + sx, FLOOR_Y - 11, 4, 3), Color("b88732"))
		draw_rect(Rect2(bx, FLOOR_Y - 2, 36, 2), Color("141720"))

	# Hidran pemadam kebakaran merah pudar
	for hx in [148.0, 762.0]:
		draw_rect(Rect2(hx - 4, FLOOR_Y - 13, 8, 13), Color("6e242c"))
		draw_rect(Rect2(hx - 5, FLOOR_Y - 11, 10, 3), Color("8a2e38"))
		draw_rect(Rect2(hx - 3, FLOOR_Y - 15, 6, 3), Color("521b22"))
		draw_rect(Rect2(hx - 2, FLOOR_Y - 12, 2, 10), Color("a33e48"))

	# Kontainer sampah besi (dumpster) di pinggir gang
	for dx in [555.0, 1152.0]:
		draw_rect(Rect2(dx, FLOOR_Y - 22, 34, 22), Color("1a2628"))
		draw_rect(Rect2(dx + 1, FLOOR_Y - 22, 32, 3), Color("2d4245"))
		draw_rect(Rect2(dx - 1, FLOOR_Y - 25, 36, 4), Color("12191c"))
		draw_rect(Rect2(dx + 6, FLOOR_Y - 17, 2, 13), Color("121b1d"))
		draw_rect(Rect2(dx + 26, FLOOR_Y - 17, 2, 13), Color("121b1d"))

	# Kerucut lalu lintas oranye redup
	for cx in [378.0, 990.0]:
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - 4, FLOOR_Y), Vector2(cx + 4, FLOOR_Y),
			Vector2(cx + 1, FLOOR_Y - 10), Vector2(cx - 1, FLOOR_Y - 10)
		]), Color("a84d22"))
		draw_rect(Rect2(cx - 2, FLOOR_Y - 6, 4, 2), Color("d6dde8"))
		draw_rect(Rect2(cx - 5, FLOOR_Y - 1, 10, 2), Color("1a1b24"))

	# Rambu jalan kota
	for rx in [46.0, 825.0]:
		draw_rect(Rect2(rx, FLOOR_Y - 46, 2, 46), Color("232838"))
		draw_rect(Rect2(rx - 7, FLOOR_Y - 52, 16, 9), Color("1a2c38"))
		draw_rect(Rect2(rx - 7, FLOOR_Y - 52, 16, 9), Color("4f788f"), false, 1.0)
		draw_rect(Rect2(rx - 4, FLOOR_Y - 48, 10, 2), Color("8ebad4"))

	# Tong besi tempat kobaran api (kobaran apinya digambar hidup di atmosphere.gd!)
	for fx in [225.0, 645.0, 1065.0]:
		draw_rect(Rect2(fx - 7, FLOOR_Y - 18, 14, 18), Color("22242e"))
		draw_rect(Rect2(fx - 8, FLOOR_Y - 18, 16, 2), Color("3c3f50"))
		draw_rect(Rect2(fx - 8, FLOOR_Y - 11, 16, 2), Color("161820"))
		draw_rect(Rect2(fx - 8, FLOOR_Y - 4, 16, 2), Color("161820"))
		draw_rect(Rect2(fx - 5, FLOOR_Y - 16, 3, 14), Color("363a4a"))
		# Celah bara menyala di dinding tong
		draw_rect(Rect2(fx - 2, FLOOR_Y - 14, 4, 2), Color("ff7b29"))
		draw_rect(Rect2(fx - 1, FLOOR_Y - 8, 3, 2), Color("ff5722"))

	# Puing kayu / rongsokan terbakar kecil
	for rx in [310.0, 858.0]:
		draw_rect(Rect2(rx - 10, FLOOR_Y - 4, 20, 4), Color("1a171c"))
		draw_rect(Rect2(rx - 7, FLOOR_Y - 7, 13, 3), Color("292124"))
		draw_rect(Rect2(rx - 4, FLOOR_Y - 5, 8, 2), Color("d94c1a"))

func _draw_broken_platform(r: Rect2, time_left: float, idx: int, now_s: float) -> void:
	var y0 := r.position.y
	var lx := r.position.x
	var rx := r.end.x
	var stub := 18.0
	var sway_l := sin(now_s * 3.8 + float(idx) * 1.7) * 3.5
	var sway_r := sin(now_s * 4.2 + float(idx) * 2.3 + 1.1) * 3.5

	# 1. Sisa girder baja patah di sisi KIRI (miring melengkung turun + tepi sobek bergerigi)
	var left_pts := PackedVector2Array([
		Vector2(lx, y0), Vector2(lx + stub, y0 + 2.0),
		Vector2(lx + stub - 4.0, y0 + 5.0), Vector2(lx + stub + 2.0, y0 + 8.0),
		Vector2(lx + stub - 5.0, y0 + 10.0), Vector2(lx, y0 + 8.0)
	])
	draw_colored_polygon(left_pts, Color("1d2332"))
	draw_line(Vector2(lx, y0 + 1.0), Vector2(lx + stub - 1.0, y0 + 2.5), Color("4e5b78"), 1.5)
	draw_line(Vector2(lx + stub, y0 + 2.0), Vector2(lx + stub - 5.0, y0 + 10.0), Color("7a8aad"), 1.0)
	# Besi tulangan mencuat di ujung patahan kiri
	draw_line(Vector2(lx + stub - 2.0, y0 + 4.0), Vector2(lx + stub + 7.0, y0 + 6.5), Color("586480"), 1.0)
	draw_line(Vector2(lx + stub - 3.0, y0 + 8.0), Vector2(lx + stub + 5.0, y0 + 11.0), Color("3c455c"), 1.0)
	# Penutup ujung kiri & lampu penanda berkedip merah redup (rusak)
	draw_rect(Rect2(lx, y0, 4, 6), Color("161a26"))
	if int(now_s * 5.0 + idx) % 3 != 0:
		draw_rect(Rect2(lx + 1, y0 + 1, 2, 2), Color("d94838"))

	# 2. Sisa girder baja patah di sisi KANAN
	var right_pts := PackedVector2Array([
		Vector2(rx, y0), Vector2(rx - stub, y0 + 2.0),
		Vector2(rx - stub + 4.0, y0 + 5.0), Vector2(rx - stub - 2.0, y0 + 8.0),
		Vector2(rx - stub + 5.0, y0 + 10.0), Vector2(rx, y0 + 8.0)
	])
	draw_colored_polygon(right_pts, Color("1d2332"))
	draw_line(Vector2(rx, y0 + 1.0), Vector2(rx - stub + 1.0, y0 + 2.5), Color("4e5b78"), 1.5)
	draw_line(Vector2(rx - stub, y0 + 2.0), Vector2(rx - stub + 5.0, y0 + 10.0), Color("7a8aad"), 1.0)
	draw_line(Vector2(rx - stub + 2.0, y0 + 4.0), Vector2(rx - stub - 7.0, y0 + 7.0), Color("586480"), 1.0)
	draw_line(Vector2(rx - stub + 3.0, y0 + 8.0), Vector2(rx - stub - 5.0, y0 + 11.5), Color("3c455c"), 1.0)
	draw_rect(Rect2(rx - 4, y0, 4, 6), Color("161a26"))
	if int(now_s * 5.0 + idx + 1) % 3 != 0:
		draw_rect(Rect2(rx - 3, y0 + 1, 2, 2), Color("d94838"))

	# 3. Kabel putus menjuntai bergoyang di angin & percikan korsleting sesekali
	var wl0 := Vector2(lx + stub - 2.0, y0 + 8.0)
	var wl1 := wl0 + Vector2(sway_l * 0.5, 9.0)
	var wl2 := wl0 + Vector2(sway_l, 17.0)
	draw_line(wl0, wl1, Color("0d1018"), 1.2)
	draw_line(wl1, wl2, Color("1a2030"), 1.0)

	var wr0 := Vector2(rx - stub + 2.0, y0 + 8.0)
	var wr1 := wr0 + Vector2(sway_r * 0.5, 8.0)
	var wr2 := wr0 + Vector2(sway_r, 15.0)
	draw_line(wr0, wr1, Color("0d1018"), 1.2)
	draw_line(wr1, wr2, Color("1a2030"), 1.0)

	# Percikan listrik korsleting dari ujung kabel putus
	var sp_l := fmod(now_s * 2.6 + float(idx) * 0.73, 1.0)
	if sp_l < 0.16:
		var sa := 1.0 - sp_l / 0.16
		draw_circle(wl2, 5.0 * sa, Color(0.45, 0.85, 1.0, 0.28 * sa))
		draw_line(wl2, wl2 + Vector2(-4.0, 4.0) * sa, Color(1.0, 0.92, 0.65, sa), 1.0)
		draw_line(wl2, wl2 + Vector2(5.0, 3.0) * sa, Color(0.65, 0.94, 1.0, sa), 1.0)
		draw_circle(wl2, 1.6, Color.WHITE)
	var sp_r := fmod(now_s * 2.2 + float(idx) * 1.19 + 0.45, 1.0)
	if sp_r < 0.16:
		var sb := 1.0 - sp_r / 0.16
		draw_circle(wr2, 5.0 * sb, Color(1.0, 0.72, 0.32, 0.26 * sb))
		draw_line(wr2, wr2 + Vector2(4.0, 4.0) * sb, Color(1.0, 0.85, 0.45, sb), 1.0)
		draw_line(wr2, wr2 + Vector2(-4.0, 2.5) * sb, Color(0.65, 0.94, 1.0, sb), 1.0)
		draw_circle(wr2, 1.5, Color.WHITE)

	# 4. Indikator pemulihan halus pada 2 detik terakhir (garis las biru merambat dari kedua sisi)
	if time_left < 2.0:
		var p := clampf(1.0 - time_left / 2.0, 0.0, 1.0)
		var half_span := (r.size.x * 0.5 - stub) * p
		var glow_a := 0.35 + 0.35 * absf(sin(now_s * 14.0))
		if half_span > 1.0:
			var l_tip := lx + stub + half_span
			var r_tip := rx - stub - half_span
			draw_line(Vector2(lx + stub, y0 + 3.0), Vector2(l_tip, y0 + 3.0), Color(0.42, 0.88, 1.0, glow_a), 2.0)
			draw_line(Vector2(rx - stub, y0 + 3.0), Vector2(r_tip, y0 + 3.0), Color(0.42, 0.88, 1.0, glow_a), 2.0)
			draw_circle(Vector2(l_tip, y0 + 3.0), 3.0, Color(0.75, 0.96, 1.0, 0.85))
			draw_circle(Vector2(r_tip, y0 + 3.0), 3.0, Color(0.75, 0.96, 1.0, 0.85))
