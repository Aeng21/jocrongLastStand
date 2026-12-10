extends SceneTree
## Tes UI: main menu, toko, jeda, game over, layar penuh.
var fails := 0
func check(n: String, c: bool) -> void:
	print(("PASS  " if c else "FAIL  ") + n)
	if not c: fails += 1

func _initialize() -> void:
	root.get_node("Settings").save_path = "user://test_settings.cfg"
	root.get_node("Progress").save_path = "user://test_checkpoint.json"
	var menu = load("res://scenes/ui/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	check("main menu terbentuk dengan tombol", menu.find_children("*", "Button", true, false).size() >= 4)
	menu.queue_free()
	await process_frame

	var arena = load("res://scenes/arena/arena.tscn").instantiate()
	root.add_child(arena)
	await physics_frame
	var player = arena.get_node("Player")
	var pg = root.get_node("Progress")
	pg.new_game()
	pg.add_money(2000)
	var shop = get_first_node_in_group("shop")
	check("toko ada di arena", shop != null)
	shop.open()
	await process_frame
	check("toko terbuka & game berhenti", shop.visible and paused)
	var buttons := shop.find_children("*", "Button", true, false)
	check("toko berisi banyak tawaran (>= 18 tombol)", buttons.size() >= 18)
	var money0: int = pg.money
	var buy: Button = null
	for b in buttons:
		if b is Button and b.text.begins_with("Rp") and not b.disabled:
			buy = b
			break
	buy.pressed.emit()
	await process_frame
	check("klik beli di toko mengurangi uang", pg.money < money0)
	shop.close()
	check("toko tutup & game lanjut", not shop.visible and not paused)

	var pause = arena.get_children().filter(func(n): return n.get_script() != null and str(n.get_script().resource_path).ends_with("pause_menu.gd"))[0]
	pause.open()
	await process_frame
	check("menu jeda membekukan game", paused and pause.visible)
	check("menu jeda punya 4 pilihan slot senjata", pause.find_children("*", "OptionButton", true, false).size() == 4)
	pause.close()
	check("menu jeda menutup", not paused)

	var mer = arena.MERCHANT.new()
	arena.add_child(mer)
	mer.global_position = player.global_position
	await physics_frame
	await physics_frame
	await physics_frame
	check("merchant mendeteksi pemain di dekatnya", mer.near)

	var s = root.get_node("Settings")
	var before: bool = s.is_fullscreen()
	s.toggle_fullscreen()
	s.toggle_fullscreen()
	check("toggle layar penuh tidak error", s.is_fullscreen() == before)

	pg.new_game()
	player.health.take_damage(1000.0)
	await create_timer(1.6).timeout
	var go = arena.get_children().filter(func(n): return n.get_script() != null and str(n.get_script().resource_path).ends_with("game_over.gd"))
	check("game over muncul setelah pemain mati", go.size() == 1 and paused)
	paused = false
	for f in ["user://test_settings.cfg", "user://test_checkpoint.json"]:
		DirAccess.remove_absolute(f)
	print("SELESAI UI, gagal = %d" % fails)
	quit(1 if fails > 0 else 0)
