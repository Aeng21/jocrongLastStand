extends RefCounted
## Serialisasi & pemulihan status arena 100% (tengah wave maupun jeda antar-wave):
## posisi/kecepatan/HP/senjata/perisai/Murka/bazoka pemain, seluruh musuh & boss beserta fase/state/cooldown,
## seluruh proyektil pemain & musuh, granat/roket di udara, bahaya arena (laser/api/ledakan/hujan),
## portal, pickup di lantai, serta kondisi platform dan antrean spawn wave.

const BULLET_SCRIPT := preload("res://scripts/projectiles/bullet.gd")
const ENEMY_PROJ_SCRIPT := preload("res://scripts/projectiles/enemy_projectile.gd")
const GRENADE_SCRIPT := preload("res://scripts/projectiles/grenade.gd")
const ROCKET_SCRIPT := preload("res://scripts/projectiles/rocket.gd")
const PORTAL_SCRIPT := preload("res://scripts/enemies/portal.gd")
const PICKUP_SCRIPT := preload("res://scripts/items/pickup.gd")

static func _v2(v: Vector2) -> Array:
	return [v.x, v.y]

static func _to_v2(a, fallback := Vector2.ZERO) -> Vector2:
	if a is Array and a.size() >= 2:
		return Vector2(float(a[0]), float(a[1]))
	return fallback

static func _is_script(n: Node, script_res: Script) -> bool:
	return n != null and n.get_script() == script_res

## Ambil seluruh snapshot arena saat ini sebagai Dictionary siap-JSON.
static func capture(arena: Node) -> Dictionary:
	var p = arena.player
	var wm = arena.waves
	var d := {
		"version": 1,
		"display_wave": int(wm.wave if wm.phase == "fighting" else wm.wave + 1),
		"progress": Progress._state_dict(),
		"full_heal_used": Progress.full_heal_used,
		"bazooka_bought_wave": Progress.bazooka_bought_wave,
		"boss_losses": Progress.boss_losses.duplicate(true),
		"boss_beaten_wave": int(arena._boss_beaten_wave),
		"waves": {
			"wave": int(wm.wave),
			"phase": String(wm.phase),
			"queue": Array(wm.queue),
			"alive": int(wm.alive),
			"boss_alive": bool(wm.boss_alive),
			"current_boss_id": String(wm.current_boss_id),
			"spawn_cd": float(wm._spawn_cd),
			"intermission_t": float(wm._intermission_t),
			"boss_max_phase": int(wm._boss_max_phase),
			"boss_mult": float(wm._boss_mult),
			"no_ammo_kills": int(wm._no_ammo_kills),
			"dmg_taken": float(wm._dmg_taken),
			"enemy_dmg_mult": float(Balance.enemy_dmg_mult),
		},
		"plat_down": Array(arena.plat_down),
		"area_id": String(arena.area_id),
		"time_id": String(arena.current_time_id),
		"weather_id": String(arena.current_weather_id),
		"weather_left": float(arena.weather_left),
		"merchant_open": is_instance_valid(arena.merchant) and bool(arena.merchant.is_open),
		"player": _capture_player(p),
		"enemies": [],
		"enemy_projectiles": [],
		"bullets": [],
		"grenades": [],
		"rockets": [],
		"hazards": _capture_hazards(arena.hazards),
		"portals": [],
		"pickups": [],
	}

	var enemy_list: Array = d["enemies"]
	var enemy_index_by_id := {}
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or bool(e.get("dead")) or bool(e.get("is_dummy")):
			continue
		var idx := enemy_list.size()
		enemy_index_by_id[e.get_instance_id()] = idx
		enemy_list.append(_capture_enemy(e))

	var ep_list: Array = d["enemy_projectiles"]
	for pr in arena.get_tree().get_nodes_in_group("enemy_projectiles"):
		if not is_instance_valid(pr) or pr.is_queued_for_deletion() or bool(pr.get("reflected")):
			continue   # peluru pantulan singkat: tidak disimpan
		var owner_idx := -1
		var oe = pr.get("owner_enemy")
		if oe != null and is_instance_valid(oe) and enemy_index_by_id.has(oe.get_instance_id()):
			owner_idx = int(enemy_index_by_id[oe.get_instance_id()])
		ep_list.append({
			"pos": _v2(pr.global_position),
			"vel": _v2(pr.velocity),
			"damage": float(pr.damage),
			"blockable": bool(pr.blockable),
			"kind": String(pr.kind),
			"life": float(pr.life),
			"travelled": float(pr.travelled),
			"max_dist": float(pr.max_dist),
			"size": _v2(pr.size),
			"tint": (pr.tint as Color).to_html(),
			"pool_w": float(pr.pool_w),
			"pool_burn": float(pr.pool_burn),
			"pool_dmg": float(pr.pool_dmg),
			"pool_color": (pr.pool_color as Color).to_html(),
			"owner_idx": owner_idx,
		})

	var port_list: Array = d["portals"]
	for pt in arena.get_tree().get_nodes_in_group("portals"):
		if not is_instance_valid(pt) or pt.is_queued_for_deletion():
			continue
		var owner_idx := -1
		var oe = pt.get("owner_enemy")
		if oe != null and is_instance_valid(oe) and enemy_index_by_id.has(oe.get_instance_id()):
			owner_idx = int(enemy_index_by_id[oe.get_instance_id()])
		port_list.append({
			"pos": _v2(pt.global_position),
			"hp": float(pt.hp),
			"t": float(pt._t),
			"life": float(pt._life),
			"owner_idx": owner_idx,
		})

	for c in arena.get_children():
		if not is_instance_valid(c) or c.is_queued_for_deletion():
			continue
		if _is_script(c, BULLET_SCRIPT):
			d["bullets"].append({
				"pos": _v2(c.global_position),
				"vel": _v2(c.velocity),
				"damage": float(c.damage),
				"max_dist": float(c.max_dist),
				"knockback": float(c.knockback),
				"pierce": int(c.pierce),
				"tint": (c.tint as Color).to_html(),
				"armor_pierce": float(c.armor_pierce),
				"crit_mult": float(c.crit_mult),
				"interrupt": float(c.interrupt),
				"weapon_id": String(c.weapon_id),
				"travelled": float(c._travelled),
			})
		elif _is_script(c, GRENADE_SCRIPT):
			d["grenades"].append({
				"pos": _v2(c.global_position),
				"vel": _v2(c.vel),
				"kind": String(c.kind),
				"hostile": bool(c.hostile),
				"fuse": float(c.fuse),
			})
		elif _is_script(c, ROCKET_SCRIPT):
			d["rockets"].append({
				"pos": _v2(c.global_position),
				"vel": _v2(c.velocity),
				"travelled": float(c._travelled),
			})
		elif _is_script(c, PICKUP_SCRIPT):
			d["pickups"].append({
				"pos": _v2(c.global_position),
				"type": String(c.type),
				"weapon": String(c.weapon),
				"value": int(c.value),
				"life": float(c.life),
			})

	return d

static func _capture_player(p: Node) -> Dictionary:
	var w = p.weapons
	var f = p.fury
	var bz = p.bazooka
	var items := {}
	for k in p.inventory.items:
		items[k] = int(p.inventory.items[k])
	var mags := {}
	var reserves := {}
	var wcds := {}
	for id in w.ids:
		mags[id] = int(w.mags.get(id, 0))
		reserves[id] = int(w.reserves.get(id, 0))
	for k in w._weapon_cds:
		wcds[k] = float(w._weapon_cds[k])
	return {
		"pos": _v2(p.global_position),
		"vel": _v2(p.velocity),
		"facing": int(p.facing),
		"crouching": bool(p.crouching),
		"dashing": bool(p.dashing),
		"dash_dir": int(p.dash_dir),
		"dash_left": float(p._dash_left),
		"dash_cd": float(p._dash_cd),
		"drop_left": float(p._drop_left),
		"aim_angle": float(p.aim_angle),
		"hp": float(p.health.current),
		"max_hp": float(p.health.max_health),
		"invuln_left": float(p.health._invuln_left),
		"shield_meter": float(p.shield_meter),
		"shield_lock": float(p.shield_lock),
		"stun_t": float(p.stun_t),
		"regen_delay": float(p._regen_delay),
		"grenade_type": String(p.grenade_type),
		"throw_cd": float(p._throw_cd),
		"melee_cd": float(p._melee_cd),
		"acid_coat_left": float(p.acid_coat_left),
		"second_wind_used": bool(p.second_wind_used),
		"items": items,
		"weapons": {
			"current_id": String(w.current_id()) if not w.ids.is_empty() else "",
			"mags": mags,
			"reserves": reserves,
			"cooldown": float(w.cooldown),
			"weapon_cds": wcds,
			"reloading": bool(w.reloading),
			"reload_left": float(w.reload_left),
			"reload_id": String(w._reload_id),
			"reload_total_time": float(w._reload_total_time),
			"reload_target": int(w._reload_target),
			"reload_loaded": int(w._reload_loaded),
			"quick_window": float(w._quick_window),
			"quick_cd": float(w._quick_cd),
		},
		"fury": {
			"meter": float(f.meter),
			"state": String(f.state),
			"state_t": float(f.state_t),
			"time_left": float(f.time_left),
			"extend_used": float(f.extend_used),
			"rearm": float(f.rearm),
			"exhaust_len": float(f.exhaust_len),
			"wave": int(f._wave),
			"wave_gain": float(f._wave_gain),
			"slash_cd": float(f._slash_cd),
			"spin_cd": float(f._spin_cd),
			"chain_cd": float(f._chain_cd),
			"slam_cd": float(f._slam_cd),
			"combo_step": int(f.combo_step),
			"slamming": bool(f.slamming),
		},
		"bazooka": {
			"aiming": bool(bz.aiming),
			"aim_t": float(bz.aim_t),
			"cooldown": float(bz.cooldown),
		},
	}

static func _capture_enemy(e: Node) -> Dictionary:
	var tid := String(e.type_id)
	var d := {
		"type_id": tid,
		"is_boss": bool(e.is_boss),
		"in_boss_minions": e.is_in_group("boss_minions"),
		"pos": _v2(e.global_position),
		"vel": _v2(e.velocity),
		"facing": int(e.facing),
		"hp": float(e.health.current),
		"max_hp": float(e.health.max_health),
		"hp_mult": float(e.hp_mult),
		"speed_mult": float(e.speed_mult),
		"aggression": float(e.aggression),
		"state": String(e.state),
		"state_t": float(e.state_t),
		"cd": float(e.cd),
		"attack_kind": String(e.attack_kind),
		"telegraph": int(e.telegraph),
		"stagger_left": float(e.stagger_left),
		"stun_left": float(e.stun_left),
		"flying": bool(e.flying),
		"dropping": bool(e._dropping),
		"knock_x": float(e._knock_x),
		"windup_total": float(e.windup_total),
		"recover_total": float(e.recover_total),
		"last_attack": String(e.last_attack),
	}
	if bool(e.is_boss):
		d["boss"] = {
			"phase": int(e.phase),
			"max_phase": int(e.max_phase),
			"invuln": float(e._invuln),
			"charge_dir": int(e._charge_dir),
			"hit_done": bool(e._hit_done),
			"turn_t": float(e._turn_t),
			"blasts": Array(e.blasts).duplicate(true),
			"bag": Array(e._bag),
			"hist": Array(e._hist),
			"since_opener": int(e._since_opener),
			"intro": String(e._intro),
			"card": String(e._card),
			"card_intro": bool(e._card_intro),
			"card_wait": float(e._card_wait),
			"perch_t": float(e._perch_t),
			"perch_cd": float(e._perch_cd),
			"drop_t": float(e._drop_t),
		}
		var ex := {}
		match tid:
			"matron":
				ex = {"run_dir": int(e._run_dir), "target_y": float(e._target_y),
					"bomb_t": float(e._bomb_t), "dive_vec": _v2(e._dive_vec)}
			"duelist":
				ex = {"guard": int(e.guard), "guard_broken": bool(e._guard_broken)}
			"queen":
				ex = {"sac_hp": Array(e.sac_hp), "sac_regrow": Array(e.sac_regrow)}
			"furnace":
				ex = {"vent_open": bool(e.vent_open), "vent_t": float(e._vent_t)}
			"primewarden":
				ex = {"armor_front": bool(e.armor_front), "armor_t": float(e._armor_t), "leap_t": float(e._leap_t)}
			"sovereign":
				ex = {"oc": float(e._oc)}
			"mirror":
				ex = {"mirrored": String(e.mirrored), "shots": int(e._shots),
					"burst": int(e._burst), "burst_t": float(e._burst_t), "perfects": int(e._perfects)}
			"architect":
				ex = {"t": float(e._t)}
		d["boss_extra"] = ex
	else:
		var ex := {}
		if tid == "shield" and e.get("shield_t") != null:
			ex["shield_t"] = float(e.shield_t)
		elif tid == "berserker" and e.get("enraged") != null:
			ex["enraged"] = bool(e.enraged)
		if not ex.is_empty():
			d["extra"] = ex
	return d

static func _capture_hazards(hz: Node) -> Array:
	var out: Array = []
	if hz == null:
		return out
	for it in hz.items:
		var c: Dictionary = it.duplicate(true)
		if c.has("color") and c["color"] is Color:
			c["color"] = (c["color"] as Color).to_html()
		out.append(c)
	return out

## Pulihkan snapshot arena ke scene Arena yang baru dimuat. Mengembalikan true bila sukses.
static func restore(arena: Node, d: Dictionary) -> bool:
	if d.is_empty() or not d.has("waves") or not d.has("player"):
		return false
	var p = arena.player
	var wm = arena.waves

	# 1. Status Progress & arena
	Progress._apply_state(d.get("progress", {}))
	Progress.full_heal_used = bool(d.get("full_heal_used", false))
	Progress.bazooka_bought_wave = int(d.get("bazooka_bought_wave", -1))
	var bl: Dictionary = d.get("boss_losses", {})
	for k in bl:
		Progress.boss_losses[k] = maxi(int(Progress.boss_losses.get(k, 0)), int(bl[k]))
	arena._boss_beaten_wave = int(d.get("boss_beaten_wave", -1))
	Progress.changed.emit()

	# 2. Platform rusak / utuh
	var pdown: Array = d.get("plat_down", [])
	for i in mini(pdown.size(), arena.plat_down.size()):
		arena.plat_down[i] = float(pdown[i])
		arena.plat_shapes[i].disabled = arena.plat_down[i] > 0.0
	arena._surf_dirty = true
	arena.queue_redraw()

	# 3. WaveManager
	var wd: Dictionary = d["waves"]
	wm.wave = int(wd.get("wave", 0))
	wm.phase = String(wd.get("phase", "intermission"))
	wm.queue.clear()
	for qid in wd.get("queue", []):
		wm.queue.append(String(qid))
	wm.boss_alive = bool(wd.get("boss_alive", false))
	wm.current_boss_id = String(wd.get("current_boss_id", ""))
	wm._spawn_cd = float(wd.get("spawn_cd", 0.3))
	wm._intermission_t = float(wd.get("intermission_t", 0.0))
	wm._boss_max_phase = int(wd.get("boss_max_phase", 3))
	wm._boss_mult = float(wd.get("boss_mult", 1.0))
	wm._no_ammo_kills = int(wd.get("no_ammo_kills", 0))
	wm._dmg_taken = float(wd.get("dmg_taken", 0.0))
	Balance.enemy_dmg_mult = float(wd.get("enemy_dmg_mult", 1.0))
	wm._hook_player()

	# 4. Merchant
	arena._spawn_merchant(bool(d.get("merchant_open", wm.phase == "intermission")), true)

	# 5. Player
	_restore_player(p, d["player"])

	# 6. Musuh & boss
	var spawned_enemies: Array = []
	var counted_alive := 0
	var restored_boss: Node = null
	for ed in d.get("enemies", []):
		var e := _restore_enemy(arena, wm, ed)
		spawned_enemies.append(e)
		if e != null:
			if not bool(ed.get("in_boss_minions", false)):
				counted_alive += 1
			if bool(ed.get("is_boss", false)):
				restored_boss = e
	wm.alive = counted_alive
	if restored_boss != null:
		wm.boss_alive = true
		wm.current_boss_id = String(restored_boss.type_id)
		arena.hud.bind_boss(restored_boss)
		Sfx.play_music("boss_final" if String(restored_boss.type_id) in ["architect", String(GameConfig.FINAL_BOSS.id)] else "boss")
	else:
		wm.boss_alive = false
		wm.current_boss_id = ""

	# 7. Proyektil musuh
	for pd in d.get("enemy_projectiles", []):
		var pr: Node2D = ENEMY_PROJ_SCRIPT.new()
		arena.add_child(pr)
		pr.global_position = _to_v2(pd.get("pos"))
		pr.setup(Vector2.RIGHT, 0.0, float(pd.get("damage", 10.0)), bool(pd.get("blockable", false)), String(pd.get("kind", "orb")))
		pr.velocity = _to_v2(pd.get("vel"))
		pr.life = float(pd.get("life", 2.0))
		pr.travelled = float(pd.get("travelled", 0.0))
		pr.max_dist = float(pd.get("max_dist", 99999.0))
		pr.size = _to_v2(pd.get("size"), pr.size)
		if pd.has("tint"):
			pr.tint = Color(String(pd["tint"]))
		pr.pool_w = float(pd.get("pool_w", 60.0))
		pr.pool_burn = float(pd.get("pool_burn", 4.0))
		pr.pool_dmg = float(pd.get("pool_dmg", 8.0))
		if pd.has("pool_color"):
			pr.pool_color = Color(String(pd["pool_color"]))
		var oi := int(pd.get("owner_idx", -1))
		if oi >= 0 and oi < spawned_enemies.size() and spawned_enemies[oi] != null:
			pr.owner_enemy = spawned_enemies[oi]

	# 8. Peluru pemain
	for bd in d.get("bullets", []):
		var b: Node2D = BULLET_SCRIPT.new()
		arena.add_child(b)
		b.global_position = _to_v2(bd.get("pos"))
		var vel := _to_v2(bd.get("vel"), Vector2.RIGHT)
		var spd := maxf(vel.length(), 1.0)
		b.setup(vel / spd, spd, float(bd.get("damage", 25.0)), float(bd.get("max_dist", 500.0)),
			float(bd.get("knockback", 0.0)), int(bd.get("pierce", 0)),
			Color(String(bd.get("tint", "ffffff"))), float(bd.get("armor_pierce", 0.0)),
			float(bd.get("crit_mult", 1.5)), float(bd.get("interrupt", 0.0)))
		b.weapon_id = String(bd.get("weapon_id", ""))
		b._travelled = float(bd.get("travelled", 0.0))

	# 9. Granat di udara
	for gd in d.get("grenades", []):
		var g: Node2D = GRENADE_SCRIPT.new()
		arena.add_child(g)
		g.global_position = _to_v2(gd.get("pos"))
		g.hostile = bool(gd.get("hostile", false))
		g.setup(String(gd.get("kind", "frag")), _to_v2(gd.get("vel")))
		g.fuse = float(gd.get("fuse", 0.5))

	# 10. Roket bazoka di udara
	for rd in d.get("rockets", []):
		var r: Node2D = ROCKET_SCRIPT.new()
		arena.add_child(r)
		r.global_position = _to_v2(rd.get("pos"))
		var vel := _to_v2(rd.get("vel"), Vector2.RIGHT)
		r.setup(vel)
		r.velocity = vel
		r._travelled = float(rd.get("travelled", 0.0))

	# 11. Bahaya arena (api, laser, ledakan, hujan bom)
	arena.hazards.items.clear()
	for hd in d.get("hazards", []):
		var item: Dictionary = hd.duplicate(true)
		if item.has("color") and item["color"] is String:
			item["color"] = Color(String(item["color"]))
		arena.hazards.items.append(item)
	arena.hazards.queue_redraw()

	# 12. Portal Summoner
	for ptd in d.get("portals", []):
		var pt: Node2D = PORTAL_SCRIPT.new()
		arena.add_child(pt)
		pt.global_position = _to_v2(ptd.get("pos"))
		var oi := int(ptd.get("owner_idx", -1))
		var owner_n: Node = spawned_enemies[oi] if (oi >= 0 and oi < spawned_enemies.size()) else null
		pt.setup(owner_n, float(ptd.get("life", 2.0)))
		pt._t = float(ptd.get("t", 1.0))
		pt.hp = float(ptd.get("hp", 30.0))

	# 13. Pickup di lantai (uang, amunisi, heal, granat)
	for pkd in d.get("pickups", []):
		var pk: Node2D = PICKUP_SCRIPT.new()
		arena.add_child(pk)
		pk.global_position = _to_v2(pkd.get("pos"))
		pk.setup(String(pkd.get("type", "ammo")), String(pkd.get("weapon", "")), int(pkd.get("value", 0)))
		pk.life = float(pkd.get("life", float(GameConfig.PICKUP_LIFE.item)))

	# 14. Area, waktu & cuaca sesuai wave sekarang (+ pulihkan plat_down bila map sempat dibangun ulang)
	var saved_tid := String(d.get("time_id", ""))
	if saved_tid != "" and GameConfig.TIME_OF_DAY.has(saved_tid):
		arena.current_time_id = saved_tid
	var saved_wid := String(d.get("weather_id", ""))
	if saved_wid != "" and GameConfig.WEATHERS.has(saved_wid):
		arena.current_weather_id = saved_wid
		arena.weather_left = maxf(float(d.get("weather_left", 90.0)), 1.0)
	arena.update_area_time(true)
	var pdown2: Array = d.get("plat_down", [])
	for i in mini(pdown2.size(), arena.plat_down.size()):
		arena.plat_down[i] = float(pdown2[i])
		arena.plat_shapes[i].disabled = arena.plat_down[i] > 0.0
	arena._surf_dirty = true
	return true

static func _restore_player(p: Node, pd: Dictionary) -> void:
	p.global_position = _to_v2(pd.get("pos"), p.global_position)
	p.velocity = _to_v2(pd.get("vel"))
	p.facing = int(pd.get("facing", 1))
	p.crouching = bool(pd.get("crouching", false))
	p._set_height(p._crouch_h() if p.crouching else p._stand_h())
	p.dashing = bool(pd.get("dashing", false))
	p.dash_dir = int(pd.get("dash_dir", 1))
	p._dash_left = float(pd.get("dash_left", 0.0))
	p._dash_cd = float(pd.get("dash_cd", 0.0))
	p._drop_left = float(pd.get("drop_left", 0.0))
	p.collision_mask = 1 if p._drop_left > 0.0 else 17
	p.aim_angle = float(pd.get("aim_angle", 0.0))
	p.health.max_health = float(pd.get("max_hp", GameConfig.PLAYER.max_health))
	p.health.current = clampf(float(pd.get("hp", p.health.max_health)), 1.0, p.health.max_health)
	p.health.dead = false
	p.health._invuln_left = float(pd.get("invuln_left", 0.0))
	p.shield_meter = float(pd.get("shield_meter", Progress.shield_stats().max))
	p.shield_lock = float(pd.get("shield_lock", 0.0))
	p.stun_t = float(pd.get("stun_t", 0.0))
	p._regen_delay = float(pd.get("regen_delay", 0.0))
	p.grenade_type = String(pd.get("grenade_type", "frag"))
	p._throw_cd = float(pd.get("throw_cd", 0.0))
	p._melee_cd = float(pd.get("melee_cd", 0.0))
	p.acid_coat_left = float(pd.get("acid_coat_left", 0.0))
	p.second_wind_used = bool(pd.get("second_wind_used", false))

	var items: Dictionary = pd.get("items", {})
	for k in p.inventory.items:
		if items.has(k):
			p.inventory.items[k] = mini(int(items[k]), p.inventory.capacity(k))
	p.inventory.changed.emit()

	var wd: Dictionary = pd.get("weapons", {})
	var w = p.weapons
	var mags: Dictionary = wd.get("mags", {})
	var reserves: Dictionary = wd.get("reserves", {})
	for id in w.ids:
		if mags.has(id):
			w.mags[id] = int(mags[id])
		if reserves.has(id):
			w.reserves[id] = int(reserves[id])
	var cur_id := String(wd.get("current_id", ""))
	if cur_id != "" and w.ids.has(cur_id):
		w.index = w.ids.find(cur_id)
	w.cooldown = float(wd.get("cooldown", 0.0))
	w._weapon_cds.clear()
	for k in wd.get("weapon_cds", {}):
		w._weapon_cds[k] = float(wd["weapon_cds"][k])
	w.reloading = bool(wd.get("reloading", false))
	w.reload_left = float(wd.get("reload_left", 0.0))
	w._reload_id = String(wd.get("reload_id", ""))
	w._reload_total_time = float(wd.get("reload_total_time", 0.0))
	w._reload_target = int(wd.get("reload_target", 0))
	w._reload_loaded = int(wd.get("reload_loaded", 0))
	w._quick_window = float(wd.get("quick_window", 0.0))
	w._quick_cd = float(wd.get("quick_cd", 0.0))
	w._refresh()

	var fd: Dictionary = pd.get("fury", {})
	var f = p.fury
	f.meter = float(fd.get("meter", 0.0))
	f.state = String(fd.get("state", "idle"))
	f.state_t = float(fd.get("state_t", 0.0))
	f.time_left = float(fd.get("time_left", 0.0))
	f.extend_used = float(fd.get("extend_used", 0.0))
	if f.is_on() and f.meter <= 0.0 and f.time_left > 0.0:   # simpanan versi lama: durasi tetap -> isi bar
		f.meter = minf(f.time_left * f.drain_rate(), float(GameConfig.FURY.max))
	f.rearm = float(fd.get("rearm", 0.0))
	f.exhaust_len = float(fd.get("exhaust_len", f.exhaust_time()))
	f._wave = int(fd.get("wave", -1))
	f._wave_gain = float(fd.get("wave_gain", 0.0))
	f._slash_cd = float(fd.get("slash_cd", 0.0))
	f._spin_cd = float(fd.get("spin_cd", 0.0))
	f._chain_cd = float(fd.get("chain_cd", 0.0))
	f._slam_cd = float(fd.get("slam_cd", 0.0))
	f.combo_step = int(fd.get("combo_step", 0))
	f.slamming = bool(fd.get("slamming", false))

	var bzd: Dictionary = pd.get("bazooka", {})
	var bz = p.bazooka
	bz.aiming = bool(bzd.get("aiming", false))
	bz.aim_t = float(bzd.get("aim_t", 0.0))
	bz.cooldown = float(bzd.get("cooldown", 0.0))

	if p.get("camera") != null:
		p.camera.reset_smoothing()
	if p.get("visual") != null:
		p.visual.sync_state(p)

static func _restore_enemy(arena: Node, wm: Node, ed: Dictionary) -> Node:
	var tid := String(ed.get("type_id", ""))
	if not wm.SCRIPTS.has(tid):
		return null
	var e: Node2D = wm.SCRIPTS[tid].new()
	e.hp_mult = float(ed.get("hp_mult", 1.0))
	e.speed_mult = float(ed.get("speed_mult", 1.0))
	e.aggression = float(ed.get("aggression", 1.0))
	if bool(ed.get("is_boss", false)):
		var bd: Dictionary = ed.get("boss", {})
		e.max_phase = int(bd.get("max_phase", 3))
		e.phase_changed.connect(wm._on_boss_phase)
	if e.has_signal("summon_request"):
		e.summon_request.connect(wm._on_summon)
	arena.add_child(e)
	e.global_position = _to_v2(ed.get("pos"))
	e.velocity = _to_v2(ed.get("vel"))
	e.facing = int(ed.get("facing", -1))
	e.health.max_health = float(ed.get("max_hp", e.health.max_health))
	e.health.current = clampf(float(ed.get("hp", e.health.max_health)), 1.0, e.health.max_health)
	e.state = String(ed.get("state", "idle"))
	e.state_t = float(ed.get("state_t", 0.0))
	e.cd = float(ed.get("cd", 0.5))
	e.attack_kind = String(ed.get("attack_kind", ""))
	e.telegraph = int(ed.get("telegraph", 0))
	e.stagger_left = float(ed.get("stagger_left", 0.0))
	e.stun_left = float(ed.get("stun_left", 0.0))
	e.flying = bool(ed.get("flying", e.flying))
	e._dropping = bool(ed.get("dropping", false))
	e._knock_x = float(ed.get("knock_x", 0.0))
	e.windup_total = float(ed.get("windup_total", 0.5))
	e.recover_total = float(ed.get("recover_total", 0.4))
	e.last_attack = String(ed.get("last_attack", ""))
	if not bool(ed.get("in_boss_minions", false)):
		e.died.connect(wm._on_died)
	if bool(ed.get("is_boss", false)):
		var bd: Dictionary = ed.get("boss", {})
		e.phase = int(bd.get("phase", 1))
		e._invuln = float(bd.get("invuln", 0.0))
		e._charge_dir = int(bd.get("charge_dir", 1))
		e._hit_done = bool(bd.get("hit_done", false))
		e._turn_t = float(bd.get("turn_t", 0.0))
		e.blasts = Array(bd.get("blasts", [])).duplicate(true)
		e._bag.clear()
		for c in bd.get("bag", []):
			e._bag.append(String(c))
		e._hist.clear()
		for c in bd.get("hist", []):
			e._hist.append(String(c))
		e._since_opener = int(bd.get("since_opener", 0))
		e._intro = String(bd.get("intro", ""))
		e._card = String(bd.get("card", ""))
		e._card_intro = bool(bd.get("card_intro", false))
		e._card_wait = float(bd.get("card_wait", 0.0))
		e._perch_t = float(bd.get("perch_t", 0.0))
		e._perch_cd = float(bd.get("perch_cd", 0.0))
		e._drop_t = float(bd.get("drop_t", 0.0))
		if e._drop_t > 0.0:
			e.collision_mask = 1
		var ex: Dictionary = ed.get("boss_extra", {})
		match tid:
			"matron":
				e._run_dir = int(ex.get("run_dir", 1))
				e._target_y = float(ex.get("target_y", 0.0))
				e._bomb_t = float(ex.get("bomb_t", 0.0))
				e._dive_vec = _to_v2(ex.get("dive_vec"))
			"duelist":
				e.guard = int(ex.get("guard", 3))
				e._guard_broken = bool(ex.get("guard_broken", false))
			"queen":
				var shp: Array = ex.get("sac_hp", [])
				var srg: Array = ex.get("sac_regrow", [])
				for i in mini(3, shp.size()):
					e.sac_hp[i] = float(shp[i])
				for i in mini(3, srg.size()):
					e.sac_regrow[i] = float(srg[i])
			"furnace":
				e.vent_open = bool(ex.get("vent_open", false))
				e._vent_t = float(ex.get("vent_t", 5.0))
			"primewarden":
				e.armor_front = bool(ex.get("armor_front", true))
				e._armor_t = float(ex.get("armor_t", 7.0))
				e._leap_t = float(ex.get("leap_t", 0.0))
			"sovereign":
				e._oc = float(ex.get("oc", 0.0))
			"mirror":
				e.mirrored = String(ex.get("mirrored", ""))
				e._shots = int(ex.get("shots", 0))
				e._burst = int(ex.get("burst", 0))
				e._burst_t = float(ex.get("burst_t", 0.0))
				e._perfects = int(ex.get("perfects", 0))
			"architect":
				e._t = float(ex.get("t", 0.0))
	else:
		var ex: Dictionary = ed.get("extra", {})
		if tid == "shield" and ex.has("shield_t"):
			e.shield_t = float(ex["shield_t"])
		elif tid == "berserker" and ex.has("enraged"):
			e.enraged = bool(ex["enraged"])
	e._sync_hurtbox()
	e.queue_redraw()
	return e
