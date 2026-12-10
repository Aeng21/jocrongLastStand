extends SceneTree
## Tes otomatis sistem reload progresif saat ganti senjata & animasi reload Agen/Ayam untuk tiap senjata.
## Jalankan: Godot --headless --path . --script res://tests/reload.gd

var fails := 0
var arena
var player

func check(name: String, cond: bool) -> void:
	print(("PASS  " if cond else "FAIL  ") + name)
	if not cond:
		fails += 1

func wait(t: float) -> void:
	await create_timer(t).timeout

func _initialize() -> void:
	arena = load("res://scenes/arena/arena.tscn").instantiate()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	player = arena.get_node("Player")
	root.get_node("Settings").save_path = "user://test_reload_settings.cfg"
	root.get_node("Progress").save_path = "user://test_reload_checkpoint.json"
	root.get_node("Settings").slots = ["handgun", "tmp", "shotgun", "sniper"]
	player.weapons.setup()

	await test_progressive_reload()
	await test_reload_animations()

	await wait(0.6)
	for f in ["user://test_reload_settings.cfg", "user://test_reload_checkpoint.json"]:
		DirAccess.remove_absolute(f)
	print("SELESAI, gagal = %d" % fails)
	quit(1 if fails > 0 else 0)

func test_progressive_reload() -> void:
	print("--- reload progresif saat ganti senjata ---")
	var w = player.weapons

	# 1. Kasus utama: Sniper 0/4 (reload 2.4 dtk), sempat masuk 3 peluru (~75%), lalu ganti ke handgun
	w.switch_to(3) # sniper
	w.mags["sniper"] = 0
	w.reserves["sniper"] = 12
	w.cooldown = 0.0
	w.start_reload()
	check("sniper mulai reload 4 peluru", w.reloading and w.reload_target() == 4)
	await wait(1.88) # ~78% dari 2.4 dtk -> 3 peluru sudah masuk
	w.switch_to(0) # ganti ke handgun
	check("ganti ke handgun menghentikan reload", not w.reloading and w.current_id() == "handgun")
	check("sniper menyimpan 3 peluru yang sudah masuk (bukan 0)", w.mags["sniper"] == 3 and w.reserves["sniper"] == 9)

	# Kembali ke sniper: peluru tetap 3, dan reload lanjutan hanya mengisi 1 peluru sisanya (~0.6 dtk)
	w.switch_to(3)
	check("kembali ke sniper: mag tetap 3", w.mag() == 3)
	w.start_reload()
	check("reload lanjutan sniper hanya butuh 1 peluru (durasi ~0.6 dtk)", w.reload_target() == 1 and w._reload_total_time < 0.8)
	await wait(0.75)
	check("reload lanjutan selesai cepat: mag 4, cadangan 8", not w.reloading and w.mag() == 4 and w.reserve() == 8)

	# 2. Shotgun 0/6 (reload 2.2 dtk), pindah di ~54% -> masuk 3 peluru
	w.switch_to(2) # shotgun
	w.mags["shotgun"] = 0
	w.reserves["shotgun"] = 18
	w.start_reload()
	await wait(1.18) # ~53.6% -> 3 dari 6 peluru
	w.switch_to(1) # ganti ke TMP
	check("shotgun simpan 3 peluru saat ganti senjata di ~54%", not w.reloading and w.mags["shotgun"] == 3 and w.reserves["shotgun"] == 15)
	w.switch_to(2)
	w.start_reload()
	check("reload lanjutan shotgun hanya 3 peluru (~1.1 dtk)", w.reload_target() == 3 and w._reload_total_time < 1.3)
	await wait(1.25)
	check("shotgun penuh 6/6, cadangan 12", not w.reloading and w.mag() == 6 and w.reserve() == 12)

	# 3. Handgun 0/12 (reload 1.3 dtk), pindah di ~54% -> masuk 6 peluru
	w.switch_to(0) # handgun
	w.mags["handgun"] = 0
	w.reserves["handgun"] = 36
	w.start_reload()
	await wait(0.70) # ~53.8% -> 6 peluru
	w.switch_to(3)
	check("handgun simpan >=6 peluru saat ganti senjata di ~54% & total amunisi utuh",
		not w.reloading and w.mags["handgun"] >= 6 and w.mags["handgun"] <= 7 and w.mags["handgun"] + w.reserves["handgun"] == 36)

	# 4. TMP 0/30 (reload 1.8 dtk), pindah di ~42% -> masuk ~12 peluru, total amunisi tetap 60
	w.switch_to(1) # tmp
	w.mags["tmp"] = 0
	w.reserves["tmp"] = 60
	w.start_reload()
	await wait(0.76) # ~42% -> ~12 peluru
	w.switch_to(0)
	check("TMP simpan peluru sesuai persentase (~12) & total amunisi utuh",
		not w.reloading and w.mags["tmp"] >= 11 and w.mags["tmp"] <= 15 and w.mags["tmp"] + w.reserves["tmp"] == 60)

	# 5. Cadangan tipis: Sniper 0/4, cadangan cuma 2 -> durasi proporsional (~1.2 dtk)
	w.switch_to(3)
	w.mags["sniper"] = 0
	w.reserves["sniper"] = 2
	w.start_reload()
	check("cadangan tipis sniper: target=2, durasi ~1.2 dtk", w.reload_target() == 2 and is_equal_approx(w._reload_total_time, 1.2))
	await wait(0.68) # >50% -> 1 peluru masuk
	w.switch_to(0)
	check("cadangan tipis batal di >50%: mag=1, cadangan=1", w.mags["sniper"] == 1 and w.reserves["sniper"] == 1)
	w.switch_to(3)
	w.start_reload()
	await wait(0.75)
	check("cadangan tipis lanjut selesai: mag=2, cadangan=0", not w.reloading and w.mag() == 2 and w.reserve() == 0)

	# 6. Ganti senjata seketika di 0% -> tidak ada peluru tambahan yang bocor
	w.switch_to(0)
	w.mags["handgun"] = 2
	w.reserves["handgun"] = 20
	w.start_reload()
	w.switch_to(1)
	check("ganti senjata seketika (0%): mag tetap 2, cadangan tetap 20", not w.reloading and w.mags["handgun"] == 2 and w.reserves["handgun"] == 20)

func test_reload_animations() -> void:
	print("--- animasi reload Agen & Ayam per senjata ---")
	var v = player.visual
	var expected_props := {
		"handgun": "pistol_mag",
		"tmp": "tmp_mag",
		"shotgun": "shell",
		"sniper": "sniper_round",
	}

	for wid in ["handgun", "tmp", "shotgun", "sniper"]:
		var target_n := 4 if wid == "sniper" else (6 if wid == "shotgun" else 12)
		var saw_prop := {"agent": false, "chicken": false}
		var saw_mech := {"agent": false, "chicken": false}
		var max_pitch := {"agent": 0.0, "chicken": 0.0}
		var diff_between_skins := 0.0

		for step in 51:
			var r := float(step) / 50.0
			var pa: Dictionary = v.compute_reload_pose(wid, r, target_n, false)
			var pc: Dictionary = v.compute_reload_pose(wid, r, target_n, true)

			for pair in [["agent", pa], ["chicken", pc]]:
				var sk: String = pair[0]
				var p: Dictionary = pair[1]
				if String(p["prop_kind"]) == expected_props[wid]:
					saw_prop[sk] = true
				max_pitch[sk] = maxf(max_pitch[sk], float(p["gun_pitch_deg"]))
				match wid:
					"handgun", "tmp":
						if float(p["slide_pull"]) > 0.5:
							saw_mech[sk] = true
					"shotgun":
						if float(p["pump_shift_x"]) < -2.0:
							saw_mech[sk] = true
					"sniper":
						if float(p["bolt_pull"]) > 0.8:
							saw_mech[sk] = true

			diff_between_skins += absf(float(pa["gun_pitch_deg"]) - float(pc["gun_pitch_deg"]))
			diff_between_skins += Vector2(pa["body_offset"]).distance_to(Vector2(pc["body_offset"]))
			diff_between_skins += Vector2(pa["body_scale"]).distance_to(Vector2(pc["body_scale"])) * 10.0

		check("%s Agen & Ayam tampilkan prop %s" % [wid, expected_props[wid]], saw_prop["agent"] and saw_prop["chicken"])
		check("%s Agen & Ayam jalankan mekanik khas (slide/pump/bolt)" % wid, saw_mech["agent"] and saw_mech["chicken"])
		check("%s punya karakterisasi berbeda antara Agen dan Ayam" % wid, diff_between_skins > 100.0 and max_pitch["chicken"] > max_pitch["agent"])

	# Uji simulasi langsung: properti ejeksi jatuh (magasin/selongsong/bulu ayam) & reset blend saat ganti senjata
	var st = root.get_node("Settings")
	var w = player.weapons
	for skin in ["agent", "chicken"]:
		st.player_skin = skin
		v._reload_props.clear()
		w.switch_to(3) # sniper
		w.mags["sniper"] = 0
		w.reserves["sniper"] = 12
		w.start_reload()
		await wait(0.35) # cukup untuk ejeksi selongsong sniper (+ bulu untuk ayam)
		var has_casing := false
		var has_feather := false
		for pr in v._reload_props:
			if String(pr["kind"]) == "sniper_casing":
				has_casing = true
			if String(pr["kind"]) == "feather":
				has_feather = true
		check("simulasi %s sniper: selongsong kuningan terlontar" % skin, has_casing)
		if skin == "chicken":
			check("simulasi chicken sniper: bulu mungil ikut melayang", has_feather)
		else:
			check("simulasi agent sniper: tidak memunculkan bulu ayam", not has_feather)
		w.switch_to(0) # ganti senjata di tengah reload
		await physics_frame
		await physics_frame
		check("simulasi %s: pose reload langsung reset saat ganti senjata" % skin, is_equal_approx(v._reload_blend, 0.0))

	# Verifikasi seluruh aset skin resmi di Settings.SKINS tersedia & valid di SKIN_SETS
	st.player_skin = "chicken"
	for sk in st.SKINS:
		check("SKIN_SETS memiliki entri '%s'" % sk, v.SKIN_SETS.has(sk))
		if not v.SKIN_SETS.has(sk):
			continue
		var sdata: Dictionary = v.SKIN_SETS[sk]
		var all_ok := true
		for k in ["idle", "jump", "fall", "crouch", "dash", "hurt", "ko", "dead", "wing"]:
			if not sdata.has(k) or not ResourceLoader.exists(String(sdata[k])):
				all_ok = false
		var runs: Array = sdata.get("run", [])
		if runs.size() != 4:
			all_ok = false
		for rp in runs:
			if not ResourceLoader.exists(String(rp)):
				all_ok = false
		check("semua aset sprite skin '%s' dapat dimuat" % sk, all_ok)
