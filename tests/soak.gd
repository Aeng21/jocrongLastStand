extends SceneTree
## Tes ketahanan: jalankan wave 5 (mini-boss) dan 6 otomatis, cari error runtime.
func _initialize() -> void:
	var arena = load("res://scenes/arena/arena.tscn").instantiate()
	root.add_child(arena)
	await physics_frame
	var p = arena.get_node("Player")
	p.health.max_health = 1e9
	p.health.current = 1e9
	var w = arena.waves
	w.wave = 49
	w.start_next_wave()
	var peak := 0
	var types := {}
	for i in 600:
		await create_timer(0.1).timeout
		var en := get_nodes_in_group("enemies")
		peak = maxi(peak, en.size())
		for e in en:
			types[e.type_id] = true
			if i % 25 == 0 and e.type_id != "warden":
				e.take_hit(40.0, Vector2.RIGHT)   # player "membantu" agar wave maju
	print("wave akhir=%d  puncak musuh=%d  tipe=%s" % [w.wave, peak, types.keys()])
	quit(0)
