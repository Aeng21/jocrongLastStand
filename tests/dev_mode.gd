extends SceneTree
## Tes Mode Develop: Godot --headless --path . --script res://tests/dev_mode.gd
var fails := 0
func check(n: String, c: bool) -> void:
	print(("PASS  " if c else "FAIL  ") + n)
	if not c: fails += 1

func _initialize() -> void:
	var P = root.get_node("Progress")
	P.save_path = "user://test_checkpoint.json"
	P.new_game("normal")
	P.dev_mode = true
	var arena = load("res://scenes/arena/arena.tscn").instantiate()
	root.add_child(arena)
	for i in 5: await process_frame
	var pl = arena.player
	check("uang besar", P.money >= 999999)
	var m0: int = P.money
	P.buy_upgrade("handgun", "damage")
	check("belanja tidak habiskan uang", P.money >= m0 - 0 or P.money >= 999999)
	pl.inventory.items["frag"] = 0
	for i in 3: await process_frame
	check("granat terisi lagi", pl.inventory.count("frag") > 0)
	var dp = null
	for c in arena.get_children():
		if c.get_script() and String(c.get_script().resource_path).ends_with("dev_panel.gd"): dp = c
	dp.open()
	await process_frame
	check("panel terbuka", dp.visible and paused)
	dp._jump(7)
	check("panel lompat wave 7", arena.waves.wave == 6 and not paused)
	arena.waves.jump_to_wave(25)
	check("lompat wave 25", arena.waves.wave == 24 and arena.waves.phase == "intermission")
	arena.waves.start_next_wave()
	check("mulai wave 25 (boss)", arena.waves.wave == 25 and arena.waves.boss_alive == false)
	await process_frame
	arena.waves.jump_to_wave(3)
	check("mundur ke wave 3", arena.waves.wave == 2 and arena.waves.alive == 0)
	dp.open()
	dp._set_level("handgun", "damage", 8)
	check("upgrade naik", P.level("handgun", "damage") == 8)
	dp._set_level("handgun", "damage", 2)
	check("upgrade turun", P.level("handgun", "damage") == 2)
	dp._jump_boss(10)
	await create_timer(1.5).timeout
	check("boss only: hanya 1 musuh", get_nodes_in_group("enemies").size() == 1 and arena.waves.boss_alive)
	P.save_checkpoint(7, pl)
	check("checkpoint tidak ditulis", not P.has_checkpoint() or P.checkpoint_wave() != 7)
	quit(1 if fails else 0)
