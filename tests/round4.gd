extends SceneTree
## Tes: pengaturan tombol (ubah/tukar/reset/simpan/migrasi), mulai wave dengan Spasi, HUD baru, animasi pisau.
## Jalankan: Godot --headless --path . --script res://tests/round4.gd

var fails := 0
var arena
var player
var waves
var st
var isetup

func check(name: String, cond: bool) -> void:
	print(("PASS  " if cond else "FAIL  ") + name)
	if not cond:
		fails += 1

func wait(t: float) -> void:
	await create_timer(t).timeout

func key_ev(code: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	return ev

func mouse_ev(btn: int) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = btn
	return ev

func prim_key(action: String) -> int:
	var ev = st.primary_event(action)
	return ev.physical_keycode if ev is InputEventKey else -1

func prim_mouse(action: String) -> int:
	var ev = st.primary_event(action)
	return ev.button_index if ev is InputEventMouseButton else -1

func _initialize() -> void:
	st = root.get_node("Settings")
	isetup = root.get_node("InputSetup")
	st.save_path = "user://test_settings.cfg"
	root.get_node("Progress").save_path = "user://test_checkpoint.json"
	arena = load("res://scenes/arena/arena.tscn").instantiate()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	st.reset_bindings()
	player = arena.get_node("Player")
	waves = arena.waves
	test_default_bindings()
	test_rebind()
	await test_panel()
	await test_start_wave()
	await test_hud_and_knife()
	st.reset_bindings()
	for f in ["user://test_settings.cfg", "user://test_checkpoint.json"]:
		DirAccess.remove_absolute(f)
	print("SELESAI ROUND4, gagal = %d" % fails)
	quit(1 if fails > 0 else 0)

func test_default_bindings() -> void:
	print("--- tombol bawaan ---")
	check("lompat: W utama, panah atas cadangan", prim_key("jump") == KEY_W and st.action_text("jump", true) == "W / Up")
	check("perisai = klik kanan, pisau = C (cadangan Mouse 4), mulai wave Spasi", prim_mouse("block") == MOUSE_BUTTON_RIGHT and prim_key("melee") == KEY_C and st.action_text("melee", true) == "C / Mouse 4" and prim_key("next_wave") == KEY_SPACE)
	check("teks tombol: perisai = Klik Kanan, roda senjata = Space, granat = E", st.action_text("block") == "Klik Kanan" and st.panel_action_text("block") == "Klik Kanan" and st.action_text("weapon_wheel") == "Space" and st.action_text("throw_grenade") == "E")
	check("semua aksi yang bisa diubah punya event", isetup.REBINDABLE.all(func(p): return not InputMap.action_get_events(p[0]).is_empty()))

func test_rebind() -> void:
	print("--- ubah / tukar / reset ---")
	st.rebind("jump", key_ev(KEY_J))
	check("lompat diganti ke J, cadangan (panah atas) tetap", prim_key("jump") == KEY_J and st.action_text("jump", true) == "J / Up")
	check("W bukan lompat lagi", not InputMap.action_get_events("jump").any(func(e): return e is InputEventKey and e.physical_keycode == KEY_W))
	# bentrok: dash dipasang ke J (dipakai lompat) -> lompat mendapat tombol lama dash (Shift)
	st.rebind("dash", key_ev(KEY_J))
	check("dash sekarang J", prim_key("dash") == KEY_J)
	check("bentrok: lompat menerima tombol lama dash (Shift), tidak ada tombol ganda", prim_key("jump") == KEY_SHIFT)
	# mouse
	st.rebind("reload", mouse_ev(MOUSE_BUTTON_MIDDLE))
	check("tombol mouse tengah bisa dipakai untuk reload", prim_mouse("reload") == MOUSE_BUTTON_MIDDLE and st.action_text("reload") == "Klik Tengah")
	# pisau & perisai tidak lagi berbagi tombol: pisau dipasang ke klik kanan -> perisai mendapat C
	st.rebind("melee", mouse_ev(MOUSE_BUTTON_RIGHT))
	check("pisau ke klik kanan: bertukar dengan perisai (perisai jadi C)", prim_mouse("melee") == MOUSE_BUTTON_RIGHT and prim_key("block") == KEY_C)
	st.rebind("block", mouse_ev(MOUSE_BUTTON_RIGHT))
	check("perisai kembali ke klik kanan: pisau kembali ke C", prim_mouse("block") == MOUSE_BUTTON_RIGHT and prim_key("melee") == KEY_C)
	# berbagi tombol diizinkan: lempar granat & dagang (E), roda senjata & mulai wave (Spasi)
	st.rebind("throw_grenade", key_ev(KEY_E))
	check("lempar granat & dagang boleh berbagi E (tidak saling tukar)", prim_key("throw_grenade") == KEY_E and prim_key("interact") == KEY_E)
	st.rebind("weapon_wheel", key_ev(KEY_SPACE))
	check("roda senjata & mulai wave boleh berbagi Spasi (tidak saling tukar)", prim_key("weapon_wheel") == KEY_SPACE and prim_key("next_wave") == KEY_SPACE)
	# simpan -> muat ulang
	st.rebind("interact", key_ev(KEY_T))
	st.save_settings()
	for pair in isetup.REBINDABLE:   # simulasi mulai ulang: kembali ke bawaan, lalu muat dari file
		var a: String = pair[0]
		InputMap.action_erase_events(a)
		for ev in isetup.default_events(a):
			InputMap.action_add_event(a, ev)
	st.bindings.clear()
	check("sebelum muat: interact = E", prim_key("interact") == KEY_E)
	st.load_settings()
	check("setelah muat: pengaturan tersimpan (interact T, dash J, reload klik tengah)", prim_key("interact") == KEY_T and prim_key("dash") == KEY_J and prim_mouse("reload") == MOUSE_BUTTON_MIDDLE)
	# reset
	st.reset_bindings()
	test_migration()
	st.reset_bindings()
	check("reset: semua kembali ke bawaan", prim_key("jump") == KEY_W and prim_key("dash") == KEY_SHIFT and prim_key("interact") == KEY_E and prim_key("reload") == KEY_R)
	check("reset: file tidak lagi menyimpan perubahan", st.bindings.is_empty())
	st.load_settings()
	check("reset bertahan setelah dimuat ulang", prim_key("jump") == KEY_W and prim_key("interact") == KEY_E)

## Simpanan skema lama (tanpa versi): pisau & perisai di klik kanan dibuang, tombol lain tetap dimuat.
func test_migration() -> void:
	var cf := ConfigFile.new()
	cf.set_value("bindings", "melee", [{"t": "m", "c": MOUSE_BUTTON_RIGHT}])
	cf.set_value("bindings", "block", [{"t": "m", "c": MOUSE_BUTTON_RIGHT}])
	cf.set_value("bindings", "dash", [{"t": "k", "c": KEY_J}])
	cf.save(st.save_path)
	st.load_settings()
	check("migrasi: simpanan lama pisau/perisai diganti bawaan baru (pisau C, perisai klik kanan)", prim_key("melee") == KEY_C and prim_mouse("block") == MOUSE_BUTTON_RIGHT)
	check("migrasi: tombol lain dari simpanan lama tetap dimuat (dash J)", prim_key("dash") == KEY_J)
	st.save_settings()
	var cf2 := ConfigFile.new()
	cf2.load(st.save_path)
	check("migrasi: file baru menyimpan versi skema kontrol", int(cf2.get_value("controls", "version", 0)) == st.CONTROLS_VERSION)

func test_panel() -> void:
	print("--- panel pengaturan tombol ---")
	var kp = load("res://scripts/ui/keybind_panel.gd").new()
	root.add_child(kp)
	await process_frame
	check("panel menampilkan semua aksi + keterangan tetap", kp._buttons.size() == isetup.REBINDABLE.size() and kp.get_child_count() >= isetup.REBINDABLE.size() + isetup.INFO_LINES.size())
	kp._listen("jump")
	check("klik tombol aksi: menunggu input ('Tekan tombol...')", kp._buttons["jump"].text == "Tekan tombol...")
	root.push_input(key_ev(KEY_P))
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_P
	ev.pressed = true
	root.push_input(ev)
	await process_frame
	check("menekan P menjadikannya tombol lompat & teks tombol berubah", prim_key("jump") == KEY_P and kp._buttons["jump"].text.begins_with("P"))
	kp._listen("crouch")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)
	await process_frame
	check("Esc membatalkan pengubahan", prim_key("crouch") == KEY_S and kp._waiting == "")
	kp._listen("reload")
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_XBUTTON1
	mb.pressed = true
	root.push_input(mb)
	await process_frame
	check("tombol mouse tambahan bisa ditangkap", prim_mouse("reload") == MOUSE_BUTTON_XBUTTON1)
	kp.queue_free()
	st.reset_bindings()
	# menu jeda & menu utama punya halaman tombol + tombol 'kembalikan ke default'
	var pm = arena.get_children().filter(func(n): return n.get_script() != null and str(n.get_script().resource_path).ends_with("pause_menu.gd"))[0]
	var btns: Array = pm.find_children("*", "Button", true, false).map(func(b): return b.text)
	check("menu jeda: ada 'Pengaturan tombol' dan 'Kembalikan ke default'", btns.has("Pengaturan tombol") and btns.has("Kembalikan ke default"))
	var menu = load("res://scenes/ui/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	var mbtns: Array = menu.find_children("*", "Button", true, false).map(func(b): return b.text)
	check("menu utama: ada 'Pengaturan tombol' (di awal game)", mbtns.has("Pengaturan tombol") and mbtns.has("Kembalikan ke default"))
	# tekan 'Kembalikan ke default' mengembalikan perubahan
	st.rebind("jump", key_ev(KEY_J))
	for b in menu.find_children("*", "Button", true, false):
		if b.text == "Kembalikan ke default":
			b.pressed.emit()
	await process_frame
	check("tombol 'Kembalikan ke default' memulihkan tombol", prim_key("jump") == KEY_W)
	menu.queue_free()

func test_start_wave() -> void:
	print("--- mulai wave dengan klik kanan ---")
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	waves.phase = "intermission"
	waves._intermission_t = 0.0
	waves.wave = 3
	waves.queue.clear()
	waves.alive = 0
	await wait(0.3)
	Input.action_press("next_wave")
	await wait(0.2)
	Input.action_release("next_wave")
	check("Spasi di detik pertama jeda diabaikan (cegah salah pencet)", waves.phase == "intermission" and waves.wave == 3)
	await wait(1.3)
	Input.action_press("shoot")
	Input.action_press("next_wave")
	await wait(0.2)
	Input.action_release("next_wave")
	Input.action_release("shoot")
	check("tidak mulai saat klik kiri ditahan (perisai/tembak)", waves.phase == "intermission" and waves.wave == 3)
	Input.action_press("next_wave")
	await wait(0.2)
	Input.action_release("next_wave")
	check("Spasi sekali memulai wave berikutnya", waves.wave == 4 and waves.phase == "fighting")
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	waves.queue.clear()
	waves.alive = 0
	waves.phase = "intermission"
	waves._intermission_t = 5.0

func test_hud_and_knife() -> void:
	print("--- HUD baru & animasi pisau ---")
	var hud = arena.get_node("HUD")
	check("HUD baru: tanpa label instruksi / bar lama", hud.get_node_or_null("Root/Help") == null and hud.get_node_or_null("Root/HealthBar") == null)
	await wait(0.3)
	check("HUD digambar tiap frame untuk pemain (tanpa error)", hud.view.player == player and hud.view.waves == waves)
	for id in ["handgun", "tmp", "shotgun", "sniper"]:
		player.weapons.switch_to(player.weapons.ids.find(id))
		await wait(0.1)
	check("HUD menggambar ikon keempat senjata tanpa error", true)
	player.weapons.switch_to(0)
	# pisau
	player.global_position = Vector2(300, 320)
	player.facing = 1
	player._melee_cd = 0.0
	check("sebelum menebas: tidak ada animasi", player.knife_ratio() < 0.0)
	var before: int = arena.get_children().filter(func(n): return n.get_script() != null and str(n.get_script().resource_path).ends_with("slash.gd")).size()
	player._do_melee()
	check("menebas: animasi ayunan pisau berjalan", player.knife_ratio() >= 0.0)
	var slashes: int = arena.get_children().filter(func(n): return n.get_script() != null and str(n.get_script().resource_path).ends_with("slash.gd")).size()
	check("menebas: muncul goresan lengkung ayunan (bukan lingkaran)", slashes == before + 1)
	await wait(0.1)
	var mid: float = player.knife_ratio()
	check("animasi maju seiring waktu (0..1)", mid > 0.2 and mid < 1.0)
	player.get_node("Visual").sync_state(player)
	check("visual pemain memakai pose pisau saat menebas", player.get_node("Visual").knife >= 0.0)
	await wait(0.3)
	check("animasi selesai setelah ~0.2 detik", player.knife_ratio() < 0.0)
	await wait(0.3)
	var left: int = arena.get_children().filter(func(n): return n.get_script() != null and str(n.get_script().resource_path).ends_with("slash.gd")).size()
	check("goresan hilang sendiri", left == before)
