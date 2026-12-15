extends RefCounted
## Renderer pixel-art & koreografi animasi serangan terpusat untuk seluruh 17 musuh & 10 boss.
## Menjaga 100% mekanik & telegraph asli tetap terbaca (kantung Queen, vent biru Furnace,
## inti Colossus, pelat emas Prime Warden, guard pip Duelist, titik lemah Architect, perisai Shield, dll),
## sekaligus menghadirkan gerakan halus, senjata berartikulasi, dan efek asal serangan yang jelas.

const SpriteLib := preload("res://scripts/components/sprite_lib.gd")

const PINK := Color("ff6ad5")
const RED := Color("ff3442")
const AMBER := Color("ff9a3c")
const GOLD := Color("ffd36b")
const CYAN := Color("6ee8ff")
const ACID := Color("94e83c")
const VOID := Color("b86bff")
const QUEEN_SAC_OFFSETS: Array[Vector2] = [Vector2(-34, -62), Vector2(6, -80), Vector2(42, -56)]

const WEAPON_TEX := {
	"handgun": "res://assets/visuals/weapons/weapon_handgun.png",
	"tmp": "res://assets/visuals/weapons/weapon_tmp.png",
	"shotgun": "res://assets/visuals/weapons/weapon_shotgun.png",
	"sniper": "res://assets/visuals/weapons/weapon_sniper.png",
}

const FOOT_ROWS := {
	"basic": 6, "ranged": 6, "armored": 6, "fast": 5, "heavy": 8,
	"bloater": 6, "phantom": 0, "medic": 6, "splitter": 6, "shield": 6,
	"spitter": 6, "hunter": 6, "summoner": 6, "berserker": 6, "decoy": 6,
	"warden": 10, "duelist": 8, "primewarden": 10,
	"sovereign": 8, "mirror": 6,
}

# ---------- klasifikasi gaya serangan untuk kinematika tubuh & VFX ----------
static func _atk_style(tid: String, kind: String) -> String:
	if kind in ["slam", "quake", "stomp", "rubble", "leap", "@perch"]:
		return "slam"
	if kind in ["charge", "lunge", "pounce", "dive", "dashthrust"]:
		return "rush"
	if kind == "thrust":
		return "thrust"
	if kind in ["c1", "c2", "c3", "c4", "c5"]:
		return "melee"   # tebasan combo Duelist: bahu ditarik (beda dari tusukan yang merunduk)
	if kind in ["whip"]:
		return "whip"
	if kind in ["bash"]:
		return "bash"
	if kind in ["swing", "swing2", "swipe", "slash", "sweep", "bite"]:
		return "melee"
	if kind in ["high", "low", "volley", "snipe", "laser", "lasers", "overcharge",
			"handgun", "tmp", "shotgun", "sniper", "grenade", "ring"]:
		return "ranged"
	if kind in ["spit", "acid", "acid_fan", "ball", "lanes", "wall", "meltdown"]:
		return "cast_fire"
	if kind in ["scream", "spawn", "heal", "portal", "summon", "clones", "rain", "bombrun", "bomb"]:
		return "cast"
	if kind in ["blink"]:
		return "blink"
	if kind == "boom" or tid == "bloater":
		return "boom"
	return "melee"

## Progres pose ancang-ancang 0..1 untuk SEMUA musuh: naik sampai puncak lalu DIAM selama
## ATTACK_READ.hold detik tepat sebelum memukul (tarik -> tahan -> lepas). Diam di puncak = saatnya
## angkat perisai / dash; ritmenya sama untuk semua musuh sehingga bisa dipelajari tanpa tanda UI.
static func windup_progress(e) -> float:
	var total: float = maxf(float(e.windup_total), 0.05)
	var left: float = float(e.state_t)
	var hold: float = minf(float(GameConfig.ATTACK_READ.hold), total * float(GameConfig.ATTACK_READ.hold_cap))
	return clampf((total - left) / maxf(total - hold, 0.01), 0.0, 1.0)

## True selama fase "tahan" (pose sudah di puncak, pukulan sebentar lagi).
static func in_windup_hold(e) -> bool:
	return String(e.state) == "windup" and windup_progress(e) >= 1.0

## Warna kilau ancang-ancang / jejak serangan. Tanpa bantuan tanda: serangan biasa berkilau netral
## (putih kebiruan); serangan berat tetap berpendar oranye & tak-bisa-diblok merah DI SENJATANYA
## (bagian dari tubuh musuh, bukan tanda UI) supaya aturannya tetap bisa dipelajari.
static func _neutral() -> Color:
	return PINK if Settings.attack_cues else Color("e4ecff")

static func _atk_color(e, tid: String, kind: String) -> Color:
	if tid in ["queen", "spitter"] and kind in ["spit", "acid", "acid_fan"]:
		return ACID
	if tid == "furnace" or kind in ["ball", "lanes", "wall", "meltdown"]:
		return Color("ff6e26")
	if tid == "medic" and kind == "heal":
		return Color("45eb7c")
	if tid in ["summoner", "architect", "phantom"] and kind in ["portal", "summon", "blink", "ring"]:
		return VOID
	if tid in ["duelist", "mulyono"]:
		if kind == "dashthrust":
			return RED   # tusukan kilat: tak bisa diblok
		return CYAN if kind in ["blink", "clones"] else _neutral()
	if tid == "hunter":
		return CYAN
	if tid == "shield":
		return GOLD
	var tel: int = int(e.telegraph)
	if tel == 2:
		return RED
	if tel == 3:
		return AMBER
	if kind in ["slam", "quake", "stomp", "rubble", "leap", "overcharge", "laser", "lasers", "rain", "bomb", "bombrun", "scream"]:
		return Color("ff5c38")
	return _neutral()

## Dipanggil tepat saat windup selesai & _execute() mulai berjalan: memunculkan VFX asal serangan yang jelas!
static func on_attack_execute(e, kind: String) -> void:
	if e == null or not is_instance_valid(e):
		return
	var tid: String = String(e.type_id)
	var f: int = e.facing if e.facing != 0 else 1
	var st := _atk_style(tid, kind)
	var col := _atk_color(e, tid, kind)
	var h: float = float(e.height)
	var w: float = float(e.width)
	var base: Vector2 = e.global_position

	match st:
		"melee":
			var reach: float = float(e.cfg.get("attack_range", w + 26.0))
			if tid == "warden" or tid == "primewarden":
				reach = 66.0
			elif tid == "colossus":
				reach = 110.0
			elif tid == "phantom":
				reach = 44.0
			var cvx := String(e.combo_variant(kind)) if tid in ["duelist", "mulyono"] else ""
			if cvx == "low":
				Fx.attack_fx(base + Vector2(float(f) * w * 0.35, -h * 0.28), "slash", f, reach, col, 0.20)
			elif cvx == "final":
				Fx.attack_fx(base + Vector2(float(f) * w * 0.35, -h * 0.6), "slash", f, reach * 1.35, col, 0.30)
			else:
				Fx.attack_fx(base + Vector2(float(f) * w * 0.35, -h * 0.54), "slash", f, reach, col, 0.24)
		"thrust":
			var r_th := 64.0 if tid == "duelist" else 46.0
			Fx.attack_fx(base + Vector2(float(f) * 12.0, -h * 0.54), "thrust", f, r_th, col, 0.22)
		"rush":
			var r_ru := 56.0 if e.is_boss else 36.0
			Fx.attack_fx(base + Vector2(float(f) * w * 0.4, -h * 0.45), "thrust", f, r_ru, col, 0.26)
		"slam":
			var r_sl := 78.0 if tid == "colossus" else (58.0 if e.is_boss else 38.0)
			Fx.attack_fx(base + Vector2(float(f) * (w * 0.55), 0.0), "slam", f, r_sl, col, 0.30)
		"whip":
			Fx.attack_fx(base + Vector2(float(f) * 44.0, -44.0), "whip", f, 128.0, Color("e63e62"), 0.28)
		"bash":
			Fx.attack_fx(base + Vector2(float(f) * 16.0, -h * 0.5), "bash", f, 38.0, GOLD, 0.22)
		"ranged":
			var m_off := _muzzle_offset(tid, kind, h, w)
			var m_pos := base + Vector2(m_off.x * float(f), m_off.y)
			var r_mz := 22.0 if e.is_boss else 14.0
			if kind == "overcharge":
				r_mz = 34.0
			Fx.attack_fx(m_pos, "muzzle", f, r_mz, col, 0.20)
		"cast_fire":
			var f_off := _muzzle_offset(tid, kind, h, w)
			var f_pos := base + Vector2(f_off.x * float(f), f_off.y)
			if kind == "meltdown":
				Fx.attack_fx(base + Vector2(0.0, -h * 0.5), "scream", f, 96.0, col, 0.36)
			else:
				Fx.attack_fx(f_pos, "muzzle", f, 28.0 if e.is_boss else 16.0, col, 0.24)
		"cast":
			if kind in ["scream", "rain"]:
				Fx.attack_fx(base + Vector2(float(f) * (24.0 if tid == "queen" else 0.0), -h * 0.55), "scream", f, 84.0, col, 0.34)
			elif kind in ["heal", "portal", "summon", "clones"]:
				Fx.attack_fx(base + Vector2(0.0, -h * 0.5), "scream", f, 54.0, col, 0.30)
			elif kind in ["bomb", "bombrun"]:
				Fx.attack_fx(base + Vector2(0.0, -6.0), "muzzle", f, 16.0, AMBER, 0.18)
		"blink":
			Fx.attack_fx(base + Vector2(0.0, -h * 0.5), "blink", f, h + 10.0, col, 0.24)

static func _muzzle_offset(tid: String, kind: String, h: float, w: float) -> Vector2:
	match tid:
		"ranged":
			return Vector2(16.0, -34.0 if kind == "high" else -16.0)
		"spitter":
			return Vector2(15.0, -28.0)
		"queen":
			return Vector2(48.0, -36.0)
		"furnace":
			return Vector2(36.0, -56.0)
		"sovereign":
			return Vector2(46.0, -35.0)
		"warden", "primewarden":
			return Vector2(34.0, -56.0)
		"matron":
			return Vector2(18.0, -20.0)
		"mirror":
			return Vector2(20.0, -30.0)
		"architect":
			return Vector2(0.0, -56.0)
	return Vector2(w * 0.5 + 4.0, -h * 0.55)

static func draw_enemy(e) -> bool:
	var tid: String = String(e.type_id)
	var tex := SpriteLib.get_tex("res://assets/visuals/enemies/%s.png" % tid)
	if tex == null:
		return false

	var s := float(e.facing if e.facing != 0 else 1)
	var anim: float = float(e._anim)
	var dead: bool = bool(e.dead)
	var flash: bool = float(e._flash) > 0.0

	# Bayangan lantai halus (melebar saat squash/slam, meredup saat terbang)
	if not dead:
		var sh_w: float = clampf(float(e.width) * 0.58, 9.0, 56.0)
		SpriteLib.draw_shadow(e, sh_w, 0.16 if e.flying else 0.36)

	if dead:
		var dk: float = clampf(1.0 - float(e._dead_t) / 0.6, 0.0, 1.0)
		var death_tint := Color(2.3, 1.2, 1.2, 1.0) if dk < 0.14 else Color(0.88, 0.76, 0.78, 1.0)
		var pivot_y: float = -float(e.height) * 0.42
		e.draw_set_transform(Vector2(0.0, pivot_y), -s * dk * 1.48, Vector2(s, 1.0))
		var tsz := tex.get_size()
		e.draw_texture_rect(tex, Rect2(-tsz.x * 0.5, -tsz.y * 0.5, tsz.x, tsz.y), false, death_tint)
		e.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for i in 6:
			var a := -0.35 - float(i) * 0.5
			var dist := 6.0 + dk * 30.0
			var pp := Vector2(cos(a) * dist * s, pivot_y + sin(a) * dist + dk * dk * 16.0)
			e.draw_rect(Rect2(pp - Vector2(1.5, 1.5), Vector2(3, 3)), Color(0.95, 0.32, 0.34, 1.0 - dk))
		return true

	# ---------- hitung kinematika pose halus (napas, langkah, windup, hantaman, recover) ----------
	var sx := 1.0
	var sy := 1.0
	var lean := 0.0
	var ox := 0.0
	var oy := 2.0
	var wave_amp := 0.0
	var walk_phase: float = float(e._walk_phase)
	var walk_blend: float = float(e._walk_blend)
	var active_rush: bool = String(e.state) in ["charge", "lunge", "dive", "pounce", "bombrun", "dashthrust"]

	# 1. Idle / terbang / langkah halus kontinu
	if e.flying or tid == "architect":
		oy = 2.0 + sin(anim * 4.4) * 3.2
		if tid == "matron":
			# Kepakan sayap halus saat melayang
			sy = 1.0 + sin(anim * 8.5) * 0.06
			sx = 1.0 - sin(anim * 8.5) * 0.04
	elif walk_blend > 0.02:
		var bob := absf(sin(walk_phase)) * (1.2 if tid in ["colossus", "furnace", "queen"] else 2.2)
		oy = 2.0 - bob * walk_blend
		var base_lean := 1.2 if tid in ["colossus", "furnace", "queen"] else (3.6 if tid in ["fast", "hunter", "duelist"] else 2.6)
		lean = base_lean * walk_blend
		sy = 1.0 + sin(walk_phase * 2.0) * 0.028 * walk_blend
	else:
		# Napas halus organik saat diam
		var br := sin(anim * 3.1)
		sy = 1.0 + br * 0.024
		sx = 1.0 - br * 0.015

	# Kain/jubah hantu/warlock/architect melambai lembut
	if tid in ["phantom", "summoner", "architect", "ranged", "mirror"]:
		wave_amp = 1.4 if tid == "phantom" else 0.8

	# 2. Progres animasi serangan (windup -> strike peak -> follow-through)
	var wp := 0.0
	var st_kind := String(e.attack_kind) if e.state == "windup" else String(e.last_attack)
	var style := _atk_style(tid, st_kind)
	# Combo Duelist: "high" (dari atas), "low" (dari bawah), "final" (penutup besar)
	var cv := String(e.combo_variant(st_kind)) if tid in ["duelist", "mulyono"] else ""
	if e.state == "windup":
		wp = windup_progress(e)
		var we := wp * wp   # ease-in ketegangan sebelum meledak!
		match style:
			"slam":
				# Meringkuk sebentar lalu mengangkat badan tinggi-tinggi sebelum menghantam!
				if wp < 0.35:
					var c0 := wp / 0.35
					sy = 1.0 - 0.10 * c0
					sx = 1.0 + 0.08 * c0
				else:
					var c1 := (wp - 0.35) / 0.65
					sy = lerpf(0.90, 1.12, c1)
					sx = lerpf(1.08, 0.94, c1)
					lean = -5.5 * c1
					oy -= 3.5 * c1
			"melee", "whip", "bash" when cv == "low":
				# tebasan dari bawah: merunduk rendah, pedang diturunkan
				lean = -2.5 * we
				ox = -3.0 * we
				oy += 3.5 * we
				sy = 1.0 - 0.15 * we
				sx = 1.0 + 0.11 * we
			"melee", "whip", "bash" when cv == "final":
				# penutup: berdiri tinggi, pedang ditarik sangat jauh
				lean = -11.5 * we
				ox = -7.0 * we
				oy -= 2.5 * we
				sy = 1.0 + 0.06 * we
				sx = 1.0 - 0.03 * we
			"melee", "whip", "bash":
				# Menarik bahu jauh ke belakang sebelum mengayun ke depan
				lean = -7.5 * we
				ox = -4.0 * we
				sy = 1.0 - 0.06 * we
				sx = 1.0 + 0.06 * we
			"thrust", "rush":
				# Merunduk rendah seperti pegas siap melesat!
				sy = 1.0 - 0.16 * we
				sx = 1.0 + 0.14 * we
				lean = -4.5 * we
				ox = -5.0 * we
			"ranged", "cast_fire", "cast":
				lean = -3.8 * we
				sx = 1.0 + 0.05 * we
				sy = 1.0 - 0.04 * we
			"boom":
				# Bloater menggelembung & bergetar hebat sebelum meledak!
				sx = 1.0 + 0.34 * we + sin(anim * 44.0) * 0.04
				sy = 1.0 + 0.28 * we - sin(anim * 44.0) * 0.04
			"blink":
				sx = lerpf(1.0, 0.62, we)
				sy = lerpf(1.0, 1.24, we)
	elif active_rush:
		# Sedang menerjang / charge / dive / lunge!
		lean = 9.5
		sx = 1.15
		sy = 0.87
		ox = 4.0
	elif float(e.attack_fx_t) > 0.0:
		# Puncak hantaman & follow-through elastis tepat setelah _execute()!
		var sk := clampf(float(e.attack_fx_t) / maxf(float(e.attack_fx_total), 0.05), 0.0, 1.0)
		var strike := sin(sk * PI * 0.5)   # puncak tajam lalu kembali mulus
		match style:
			"slam":
				sy = 1.0 - 0.17 * strike
				sx = 1.0 + 0.16 * strike
				lean = 6.5 * strike
				ox = 3.5 * strike
			"melee" when cv == "low":
				lean = 3.5 * strike
				ox = 9.0 * strike
				oy += 2.0 * strike
				sx = 1.0 + 0.10 * strike
				sy = 1.0 - 0.10 * strike
			"melee" when cv == "final":
				lean = 12.0 * strike
				ox = 12.0 * strike
				sx = 1.0 + 0.12 * strike
				sy = 1.0 - 0.08 * strike
			"melee", "thrust", "whip", "bash":
				lean = 9.0 * strike
				ox = 9.0 * strike
				sx = 1.0 + 0.09 * strike
				sy = 1.0 - 0.06 * strike
			"ranged", "cast_fire":
				# Tendangan mundur (recoil) yang terasa mantap saat menembak/menyembur!
				ox = -5.5 * strike
				lean = -4.5 * strike
				sx = 1.0 - 0.05 * strike
				sy = 1.0 + 0.05 * strike
			"cast":
				sy = 1.0 + 0.08 * strike
				oy -= 2.5 * strike

	if e.state == "stagger" or e.state == "stun":
		lean = -3.0 + sin(anim * 22.0) * 1.8
		sy = 0.93
	elif float(e.flinch_left) > 0.0:
		# tersentak: badan tersentak ke belakang sesaat
		lean = -6.0
		ox -= 2.0
		sx = 1.04
		sy = 0.95

	# Fase "tahan": pose terkunci di puncak dengan getar tegang kecil (pukulan sebentar lagi!)
	if in_windup_hold(e):
		ox += sin(anim * 75.0) * (0.9 if e.is_boss else 0.6)

	# Hentakan pegas singkat saat terkena peluru pemain
	var jolt: float = float(e.hit_jolt)
	if jolt > 0.01:
		ox -= 3.0 * jolt
		lean -= 3.2 * jolt
		sx += 0.05 * jolt
		sy -= 0.05 * jolt

	var tint := Color.WHITE
	if flash:
		tint = Color(2.3, 2.3, 2.3, 1.0)
	elif tid == "phantom":
		tint = Color(0.88, 0.82, 1.0, 0.66 + 0.16 * sin(anim * 5.0))
	elif tid == "berserker" and bool(e.get("enraged")):
		tint = Color(1.25, 0.72, 0.68, 1.0)
	elif tid == "bloater" and e.state == "windup" and int(anim * 18.0) % 2 == 0:
		tint = Color(1.65, 0.65, 0.45, 1.0)
	elif e.state == "stagger" or e.state == "stun":
		tint = Color(1.0, 0.94, 0.74, 1.0)

	# ---------- gambar sprite utama (+ lengan belakang di balik tubuh & bayangan gerak saat menerjang) ----------
	e.draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, 1.0))

	if active_rush or (float(e.attack_fx_t) > 0.12 and style in ["thrust", "rush"]):
		var ghost_col := _atk_color(e, tid, st_kind)
		for g_i in 2:
			var gox := ox - float(g_i + 1) * 9.0
			SpriteLib.draw_rig(e, tex, {
				"sx": sx, "sy": sy, "lean": lean, "x": gox, "y": oy,
				"foot_rows": int(FOOT_ROWS.get(tid, 0)),
				"walk_phase": walk_phase, "walk_blend": walk_blend,
				"amp": 2.8 if e.is_boss else 2.1,
				"tint": Color(ghost_col.r, ghost_col.g, ghost_col.b, 0.28 - float(g_i) * 0.10),
			})

	# Kaki berartikulasi Colossus (di balik pinggul torso agar sambungan mulus — melangkah & menghentak pakai kaki yang sama!)
	if tid == "colossus":
		_draw_colossus_legs(e, anim, wp, st_kind, ox, oy, sx, sy, lean, walk_phase, walk_blend)
	# Lengan sisi belakang (jauh) digambar DI BELAKANG tubuh agar menyatu alami tanpa terlihat tempelan!
	_draw_far_arm(e, tid, anim, wp, st_kind, ox, oy, sx, sy, lean)

	SpriteLib.draw_rig(e, tex, {
		"sx": sx,
		"sy": sy,
		"lean": lean,
		"x": ox,
		"y": oy,
		"foot_rows": int(FOOT_ROWS.get(tid, 0)),
		"walk_phase": walk_phase,
		"walk_blend": walk_blend,
		"amp": 3.0 if e.is_boss else 2.2,
		"wave_amp": wave_amp,
		"wave_phase": anim * 5.0,
		"tint": tint,
	})

	# Senjata berartikulasi & lengan depan menyatu dari bawah pauldron bahu
	_draw_articulated_weapons_and_telegraphs(e, tid, anim, wp, st_kind, style, ox, oy, sx, sy, lean)
	_draw_special_overlays(e, tid, anim, ox, oy, sx, sy, lean)

	e.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Overlay ruang non-flip: telegraph serangan, guard pips Duelist, bintang stagger, bar HP
	_draw_world_overlays(e, tid, anim)
	return true


## Mengonversi titik lokal sprite (x, y) ke posisi tepat mengikuti rig tubuh (sx, sy, ox, oy, lean).
static func _rig_pt(p: Vector2, h: float, ox: float, oy: float, sx: float, sy: float, lean: float) -> Vector2:
	var t := clampf(-p.y / maxf(h, 1.0), 0.0, 1.0)
	return Vector2(p.x * sx + ox + lean * t, p.y * sy + oy)

# ---------- senjata berartikulasi & efek isi daya serangan (tampak jelas serangan berasal dari mana!) ----------
static func _draw_articulated_weapons_and_telegraphs(e, tid: String, anim: float, wp: float, kind: String, style: String, ox: float, oy: float, sx := 1.0, sy := 1.0, lean := 0.0) -> void:
	var sk := clampf(float(e.attack_fx_t) / maxf(float(e.attack_fx_total), 0.05), 0.0, 1.0)
	var strike := sin(sk * PI * 0.5)
	var is_wind: bool = (String(e.state) == "windup")
	var col := _atk_color(e, tid, kind)
	var eh: float = maxf(float(e.height), 1.0)

	match tid:
		"warden":
			_draw_warden_hammer(e, anim, is_wind, wp, strike, kind, col, ox, oy, sx, sy, lean, false)
		"primewarden":
			_draw_warden_hammer(e, anim, is_wind, wp, strike, kind, col, ox, oy, sx, sy, lean, true)
		"duelist":
			_draw_duelist_rapier(e, anim, is_wind, wp, strike, kind, col, ox, oy, sx, sy, lean)
		"sovereign":
			_draw_sovereign_railgun(e, anim, is_wind, wp, strike, kind, col, ox, oy, sx, sy, lean)
		"colossus":
			_draw_colossus_arm_fx(e, anim, is_wind, wp, strike, kind, col, ox, oy, sx, sy, lean)
		"queen":
			_draw_queen_attack_fx(e, anim, is_wind, wp, strike, kind, col, ox, oy, sx, sy, lean)
		"furnace":
			_draw_furnace_attack_fx(e, anim, is_wind, wp, strike, kind, ox, oy, sx, sy, lean)
		"matron":
			_draw_matron_attack_fx(e, anim, is_wind, wp, strike, kind, col, ox, oy, sx, sy, lean)
		"architect":
			_draw_architect_attack_fx(e, anim, is_wind, wp, strike, kind, col, ox, oy, sx, sy, lean)
		_:
			# Untuk semua 17 kroco & Mirror: kilau isi daya tepat di senjata/cakar/mulut/tongkat saat windup!
			if is_wind and wp > 0.05:
				var p_origin := _rig_pt(_mob_charge_origin(tid, kind, eh, float(e.width)), eh, ox, oy, sx, sy, lean)
				var rr := (3.0 + 5.5 * wp) * (0.85 + 0.25 * absf(sin(anim * 24.0)))
				e.draw_circle(p_origin, rr + 2.5, Color(col, 0.28 + 0.25 * wp))
				e.draw_circle(p_origin, rr * 0.65, Color(col, 0.85))
				e.draw_circle(p_origin, maxf(rr * 0.3, 1.4), Color.WHITE)
				# Partikel energi tersedot masuk ke titik serang
				for i in 3:
					var a := anim * 7.0 + float(i) * TAU / 3.0
					var d := (1.0 - wp) * 14.0 + 3.0
					var sp := p_origin + Vector2.from_angle(a) * d
					e.draw_rect(Rect2(sp - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), Color(col.lightened(0.35), 0.85))
				# Kepulan debu kaki saat musuh bersiap menerjang
				if style in ["rush", "thrust"]:
					var dp := Vector2(-float(e.width) * 0.45 - wp * 8.0, -2.0)
					e.draw_circle(dp, 2.5 + wp * 3.0, Color(0.65, 0.68, 0.78, 0.35 * wp))

static func _mob_charge_origin(tid: String, kind: String, h: float, w: float) -> Vector2:
	match tid:
		"basic": return Vector2(14.0, -22.0)
		"ranged": return Vector2(14.0, -24.0)
		"armored": return Vector2(16.0, -24.0)
		"fast": return Vector2(14.0, -16.0)
		"heavy": return Vector2(20.0, -34.0 if kind == "slam" else -26.0)
		"flyer": return Vector2(0.0, -4.0)
		"bloater": return Vector2(2.0, -20.0)
		"phantom": return Vector2(16.0, -24.0)
		"medic": return Vector2(10.0, -24.0)
		"splitter": return Vector2(12.0, -24.0)
		"shield": return Vector2(16.0, -24.0)
		"spitter": return Vector2(14.0, -28.0)
		"hunter": return Vector2(16.0, -20.0)
		"summoner": return Vector2(12.0, -38.0)
		"berserker": return Vector2(18.0, -28.0)
		"crawler": return Vector2(10.0, -8.0)
		"decoy": return Vector2(18.0, -24.0)
		"mirror": return Vector2(18.0, -30.0)
	return Vector2(w * 0.5, -h * 0.55)

# ---------- helper lengan & kepalan bergaya pixel-art murni (tanpa lingkaran kartun tempelan!) ----------
static func _draw_px_limb(e, a: Vector2, b: Vector2, half_w: float, col: Color, hi: Color, sh: Color, out: Color) -> void:
	var d := b - a
	var dist := maxf(d.length(), 0.001)
	var dir := d / dist
	var n := Vector2(-dir.y, dir.x)
	var ow := half_w + 1.1
	# Kontur gelap 1px kotak-tajam bergaya pixel art
	var o_pts := PackedVector2Array([
		a - dir * 1.0 + n * ow, b + dir * 1.0 + n * ow,
		b + dir * 1.0 - n * ow, a - dir * 1.0 - n * ow,
	])
	e.draw_colored_polygon(o_pts, out)
	# Badan lengan matte sewarna zirah
	var m_pts := PackedVector2Array([
		a + n * half_w, b + n * half_w, b - n * half_w, a - n * half_w,
	])
	e.draw_colored_polygon(m_pts, col)
	# Highlight tipis sisi atas & bayangan tipis sisi bawah
	var top_n := n if n.y < 0.0 else -n
	var bot_n := -top_n
	e.draw_line(a + top_n * (half_w - 0.8), b + top_n * (half_w - 0.8), hi, 1.2)
	e.draw_line(a + bot_n * (half_w - 0.8), b + bot_n * (half_w - 0.8), sh, 1.2)

static func _warden_pose(e, anim: float, is_wind: bool, wp: float, strike: float, kind: String, ox: float, oy: float, sx: float, sy: float, lean: float, gilded: bool) -> Dictionary:
	# Mengembalikan posisi 2 tangan (hand_back & hand_front) yang terkunci persis pada gerak rig tubuh!
	var eh: float = maxf(float(e.height), 1.0)
	var base_y := -42.0 if not gilded else -45.0
	var base_pt := _rig_pt(Vector2(10.0, base_y), eh, ox, oy, sx, sy, lean)
	var pivot := base_pt
	var ang := deg_to_rad(-28.0) + sin(anim * 3.0) * 0.04
	var charge_glow := 0.0

	if String(e.state) == "charge":
		pivot = base_pt + Vector2(12.0, 2.0)
		ang = deg_to_rad(4.0)
		charge_glow = 0.9
	elif is_wind:
		var we := wp * wp
		charge_glow = wp
		if kind in ["slam", "quake", "leap", "@perch"]:
			# Kedua tangan terangkat TINGGI di atas kepala memegang gada/halberd!
			pivot = base_pt.lerp(base_pt + Vector2(-4.0, -32.0), we)
			ang = lerpf(deg_to_rad(-28.0), deg_to_rad(-118.0), we)
		elif kind == "swipe":
			# Kedua tangan menarik palu jauh ke bahu kiri belakang sebelum menebas ke depan!
			pivot = base_pt.lerp(base_pt + Vector2(-18.0, -14.0), we)
			ang = lerpf(deg_to_rad(-28.0), deg_to_rad(-146.0), we)
		elif kind == "charge":
			pivot = base_pt.lerp(base_pt + Vector2(8.0, 3.0), we)
			ang = lerpf(deg_to_rad(-28.0), deg_to_rad(8.0), we)
		elif kind == "volley":
			pivot = base_pt.lerp(base_pt + Vector2(4.0, -18.0), we)
			ang = lerpf(deg_to_rad(-28.0), deg_to_rad(-82.0), we)
	elif strike > 0.01:
		if kind in ["slam", "quake", "leap", "@perch"]:
			# Kedua tangan mengayun penuh membanting palu keras ke tanah di depan!
			pivot = base_pt.lerp(base_pt + Vector2(12.0, 18.0), strike)
			ang = lerpf(deg_to_rad(-28.0), deg_to_rad(50.0), strike)
		elif kind == "swipe":
			pivot = base_pt.lerp(base_pt + Vector2(14.0, 6.0), strike)
			ang = lerpf(deg_to_rad(-28.0), deg_to_rad(40.0), strike)
		elif kind == "volley":
			pivot = base_pt.lerp(base_pt + Vector2(6.0, -8.0), strike)
			ang = lerpf(deg_to_rad(-28.0), deg_to_rad(-44.0), strike)

	var dir := Vector2.from_angle(ang)
	var hand_back := pivot - dir * 5.0    # tangan kiri (belakang/dekat) di gagang bawah
	var hand_front := pivot + dir * 12.0  # tangan kanan (depan) di gagang atas
	return {
		"pivot": pivot, "ang": ang, "dir": dir,
		"hand_back": hand_back, "hand_front": hand_front,
		"charge_glow": charge_glow,
	}

static func _colossus_angles(e, anim: float, is_wind: bool, wp: float, strike: float, kind: String) -> Dictionary:
	var walk_sw := sin(float(e._walk_phase)) * 0.22 * float(e._walk_blend)
	var near_ang := deg_to_rad(72.0) + walk_sw
	var far_ang := deg_to_rad(66.0) - walk_sw
	if is_wind:
		var we := wp * wp
		if kind in ["stomp", "rubble"]:
			# Saat menginjak/menggertak tanah pakai kaki: kedua lengan merentang menjaga keseimbangan!
			near_ang = lerpf(deg_to_rad(72.0), deg_to_rad(126.0), we)
			far_ang = lerpf(deg_to_rad(66.0), deg_to_rad(18.0), we)
		elif kind == "slam":
			# Kedua lengan pengepungan terangkat tinggi ke langit sebelum menghantam lantai!
			near_ang = lerpf(deg_to_rad(72.0), deg_to_rad(-112.0), we)
			far_ang = lerpf(deg_to_rad(66.0), deg_to_rad(-100.0), we)
		elif kind == "sweep":
			near_ang = lerpf(deg_to_rad(72.0), deg_to_rad(-148.0), we)
			far_ang = lerpf(deg_to_rad(66.0), deg_to_rad(40.0), we)
	elif strike > 0.01:
		if kind in ["stomp", "rubble"]:
			near_ang = lerpf(deg_to_rad(72.0), deg_to_rad(108.0), strike)
			far_ang = lerpf(deg_to_rad(66.0), deg_to_rad(36.0), strike)
		elif kind == "slam":
			near_ang = lerpf(deg_to_rad(72.0), deg_to_rad(78.0), strike)
			far_ang = lerpf(deg_to_rad(66.0), deg_to_rad(74.0), strike)
		elif kind == "sweep":
			near_ang = lerpf(deg_to_rad(72.0), deg_to_rad(6.0), strike)
			far_ang = lerpf(deg_to_rad(66.0), deg_to_rad(95.0), strike)
	return {"near": near_ang, "far": far_ang}

## Kaki berartikulasi asli Colossus: kedua kaki melangkah alami saat jalan, & kaki depan yang SAMA mengangkat lalu menghentak saat stomp/rubble!
static func _draw_colossus_legs(e, anim: float, wp: float, kind: String, ox: float, oy: float, sx: float, sy: float, lean: float, walk_phase: float, walk_blend: float) -> void:
	var sk := clampf(float(e.attack_fx_t) / maxf(float(e.attack_fx_total), 0.05), 0.0, 1.0)
	var strike := sin(sk * PI * 0.5)
	var is_wind: bool = (String(e.state) == "windup")
	var is_stomp: bool = kind in ["stomp", "rubble"] and (is_wind or strike > 0.01)
	var col := _atk_color(e, "colossus", kind)
	var eh: float = maxf(float(e.height), 1.0)
	var out := Color("0d0c16")

	# Helper gambar 1 kaki lengkap (paha, pelindung lutut kotak khas Colossus, betis, sepatu baja)
	var draw_leg := func(hip: Vector2, foot: Vector2, knee_fwd: float, thigh_c: Color, thigh_hi: Color, thigh_sh: Color, shin_c: Color, pad_c: Color, pad_hi: Color):
		var mid := hip.lerp(foot, 0.48)
		var bend := clampf(maxf(0.0, (-foot.y) * 0.36) + knee_fwd, 2.0, 20.0)
		var knee := Vector2(mid.x + bend, mid.y - maxf(0.0, (-foot.y) * 0.14))
		_draw_px_limb(e, hip, knee, 10.5, thigh_c, thigh_hi, thigh_sh, out)
		_draw_px_limb(e, knee, foot + Vector2(0.0, -5.0), 9.5, shin_c, thigh_hi, thigh_sh, out)
		# Pelindung lutut kotak khas Colossus (ikut bergerak bersama lutut!)
		var kp := Rect2(knee.x - 8.5, knee.y - 7.0, 17.0, 14.0)
		e.draw_rect(Rect2(kp.position - Vector2(1.2, 1.2), kp.size + Vector2(2.4, 2.4)), out)
		e.draw_rect(kp, pad_c)
		e.draw_rect(Rect2(kp.position, Vector2(kp.size.x, 2.5)), pad_hi)
		# Sepatu baja berat dengan ujung kaki menapak rata
		var boot := Rect2(foot.x - 11.0, foot.y - 8.0, 24.0, 8.5)
		e.draw_rect(Rect2(boot.position - Vector2(1.2, 1.2), boot.size + Vector2(2.4, 2.4)), out)
		e.draw_rect(boot, thigh_c)
		e.draw_rect(Rect2(boot.position + Vector2(3.0, 1.0), Vector2(16.0, 3.0)), pad_c)
		e.draw_rect(Rect2(boot.position + Vector2(3.0, 1.0), Vector2(16.0, 1.2)), pad_hi)

	# 1. Kaki BELAKANG (kiri / -x): menapak mantap saat stomp, melangkah bergantian saat jalan
	var hip_back := _rig_pt(Vector2(-12.0, -56.0), eh, ox, oy, sx, sy, lean)
	var ph_b := walk_phase + PI
	var stride_b := cos(ph_b) * 16.0 * walk_blend
	var lift_b := maxf(0.0, sin(ph_b)) * 13.0 * walk_blend
	var foot_back := Vector2(-13.0 + stride_b, -lift_b)
	if is_stomp:
		foot_back = Vector2(-16.0, 0.0)
	draw_leg.call(hip_back, foot_back, 3.0 + lift_b * 0.4, Color("23242e"), Color("434657"), Color("14151c"), Color("282a36"), Color("484a5c"), Color("787c94"))

	# 2. Kaki DEPAN (kanan / +x): melangkah bergantian saat jalan, & KAKI YANG SAMA ini mengangkat tinggi lalu menghentak saat stomp/rubble!
	var hip_front := _rig_pt(Vector2(10.0, -56.0), eh, ox, oy, sx, sy, lean)
	var stride_f := cos(walk_phase) * 16.0 * walk_blend
	var lift_f := maxf(0.0, sin(walk_phase)) * 13.0 * walk_blend
	var foot_front := Vector2(12.0 + stride_f, -lift_f)
	if is_stomp:
		var stomp_lift := (wp * wp * 34.0) if is_wind else (maxf(1.0 - strike * 2.2, 0.0) * 34.0)
		foot_front = Vector2(16.0 + stomp_lift * 0.14, -stomp_lift)
	draw_leg.call(hip_front, foot_front, 4.0 + (-foot_front.y) * 0.35, Color("3c3e4d"), Color("6c7087"), Color("22232b"), Color("454759"), Color("5a5d70"), Color("9498ad"))

	# Efek peringatan & gelombang hentakan tepat di bawah kaki depan saat stomp/rubble
	if is_stomp:
		if is_wind and wp > 0.05:
			var r_c := 10.0 + 10.0 * wp + sin(anim * 22.0) * 2.0
			e.draw_circle(foot_front + Vector2(1.0, 0.0), r_c, Color(col, 0.28 * wp))
			e.draw_rect(Rect2(foot_front.x - 16.0 * wp, -2.5, 34.0 * wp, 3.0), Color(col, 0.65 * wp))
		elif strike > 0.01:
			var sw := (1.0 - strike) * 44.0 + 16.0
			e.draw_rect(Rect2(foot_front.x - sw, -3.0, sw * 2.0, 4.0), Color(col, 0.55 * strike))

static func _draw_far_arm(e, tid: String, anim: float, wp: float, kind: String, ox: float, oy: float, sx: float, sy: float, lean: float) -> void:
	var sk := clampf(float(e.attack_fx_t) / maxf(float(e.attack_fx_total), 0.05), 0.0, 1.0)
	var strike := sin(sk * PI * 0.5)
	var is_wind: bool = (String(e.state) == "windup")
	var eh: float = maxf(float(e.height), 1.0)
	var out := Color("0d0c16")

	# Lengan kanan Warden/Prime Warden sekarang digambar jelas di depan torso dalam _draw_warden_hammer agar tidak tertutup dada!
	if tid == "colossus":
		var angs := _colossus_angles(e, anim, is_wind, wp, strike, kind)
		var far_sh := _rig_pt(Vector2(26.0, -108.0), eh, ox, oy, sx, sy, lean)
		var d := Vector2.from_angle(float(angs["far"]))
		var mid := far_sh + d * 24.0
		var fist := far_sh + d * 46.0
		_draw_px_limb(e, far_sh, mid, 7.5, Color("3c3d47"), Color("5a5c6b"), Color("222229"), out)
		_draw_px_limb(e, mid, fist, 9.5, Color("474854"), Color("6c6e80"), Color("262730"), out)

static func _draw_warden_hammer(e, anim: float, is_wind: bool, wp: float, strike: float, kind: String, col: Color, ox: float, oy: float, sx: float, sy: float, lean: float, gilded: bool) -> void:
	# DUA TANGAN berzirah menggenggam palu/halberd bersama-sama, terkunci rapat ke rig bahu tubuh!
	var eh: float = maxf(float(e.height), 1.0)
	var pose := _warden_pose(e, anim, is_wind, wp, strike, kind, ox, oy, sx, sy, lean, gilded)
	var hand_back: Vector2 = pose["hand_back"]
	var hand_front: Vector2 = pose["hand_front"]
	var ang: float = float(pose["ang"])
	var charge_glow: float = float(pose["charge_glow"])

	var shaft_len := 42.0 if not gilded else 50.0
	var out := Color("0d0c16")
	var arm_col := Color("444c61") if not gilded else Color("31364a")
	var arm_hi := Color("697696") if not gilded else Color("5e688c")
	var arm_sh := Color("232836") if not gilded else Color("191c29")
	var far_fist := Color("343b4d") if not gilded else Color("25293b")
	var metal := Color("697594") if not gilded else Color("d9a843")
	var metal_hi := Color("b4c4e8") if not gilded else Color("fff2a6")
	var accent := Color("ff3b48") if not gilded else Color("ff7a2a")

	var sf := float(e.facing if e.facing != 0 else 1)
	var sh_y0 := -55.0 if not gilded else -59.0
	var right_sh := _rig_pt(Vector2(15.0, sh_y0), eh, ox, oy, sx, sy, lean)
	var near_sh := _rig_pt(Vector2(-13.0, sh_y0), eh, ox, oy, sx, sy, lean)
	var sh_y := right_sh.y

	# 1. Lengan KANAN (sisi depan/+x): saat mengayun ke atas, bahu digambar DI BELAKANG lengan agar lengan tidak terhalang!
	var r_p_out := PackedVector2Array([
		Vector2(right_sh.x - 6, right_sh.y - 5), Vector2(right_sh.x + 4, right_sh.y - 8),
		Vector2(right_sh.x + 9, right_sh.y + 2), Vector2(right_sh.x + 5, right_sh.y + 7), Vector2(right_sh.x - 5, right_sh.y + 6)
	])
	var r_p_in := PackedVector2Array([
		Vector2(right_sh.x - 5, right_sh.y - 4), Vector2(right_sh.x + 4, right_sh.y - 7),
		Vector2(right_sh.x + 8, right_sh.y + 1), Vector2(right_sh.x + 4, right_sh.y + 6), Vector2(right_sh.x - 4, right_sh.y + 5)
	])
	var r_raised := hand_front.y < sh_y - 2.0
	if r_raised:
		e.draw_colored_polygon(r_p_out, out)
		e.draw_colored_polygon(r_p_in, Color("48526b") if not gilded else Color("343a52"))
		e.draw_line(Vector2(right_sh.x - 4, right_sh.y - 4), Vector2(right_sh.x + 4, right_sh.y - 6), Color("93a6cf") if not gilded else GOLD, 1.4)
	var r_elb_bend := Vector2(8.0, -3.0) if hand_front.y < sh_y else Vector2(7.0, 5.0)
	var right_elb := right_sh.lerp(hand_front, 0.52) + r_elb_bend
	_draw_px_limb(e, right_sh, right_elb, 3.8, far_fist, arm_hi, arm_sh, out)
	_draw_px_limb(e, right_elb, hand_front, 3.4, far_fist, arm_hi, arm_sh, out)
	if not r_raised:
		e.draw_colored_polygon(r_p_out, out)
		e.draw_colored_polygon(r_p_in, Color("48526b") if not gilded else Color("343a52"))
		e.draw_line(Vector2(right_sh.x - 4, right_sh.y - 4), Vector2(right_sh.x + 4, right_sh.y - 6), Color("93a6cf") if not gilded else GOLD, 1.4)

	# 2. Senjata (gagang & kepala palu/halberd) tepat di garis kedua kepalan tangan
	e.draw_set_transform(Vector2(hand_back.x * sf, hand_back.y), ang * sf, Vector2(sf, 1.0))
	e.draw_rect(Rect2(-9.0, -2.5, shaft_len + 9.0, 5.0), out)
	e.draw_rect(Rect2(-8.0, -1.5, shaft_len + 7.0, 3.0), Color("5c4230") if not gilded else Color("2b2f40"))
	e.draw_rect(Rect2(-8.0, -1.5, shaft_len + 7.0, 1.0), Color("946f53") if not gilded else Color("7582a8"))
	e.draw_rect(Rect2(-10.0, -3.0, 3.0, 6.0), out)
	e.draw_rect(Rect2(-9.5, -2.0, 2.0, 4.0), metal_hi)

	var head_x := shaft_len - 5.0
	if not gilded:
		e.draw_rect(Rect2(head_x - 3, -13, 15, 26), out)
		e.draw_rect(Rect2(head_x - 2, -12, 13, 24), metal)
		e.draw_rect(Rect2(head_x - 2, -12, 13, 4), metal_hi)
		e.draw_rect(Rect2(head_x + 2, -6, 5, 12), Color("241218"))
		e.draw_rect(Rect2(head_x + 3, -4, 3, 8), accent)
		e.draw_colored_polygon(PackedVector2Array([Vector2(head_x + 11, -7), Vector2(head_x + 17, 0), Vector2(head_x + 11, 7)]), metal_hi)
	else:
		var blade := PackedVector2Array([
			Vector2(head_x - 4, -5), Vector2(head_x + 6, -16), Vector2(head_x + 15, -10),
			Vector2(head_x + 21, 0), Vector2(head_x + 15, 10), Vector2(head_x + 6, 16), Vector2(head_x - 4, 5)
		])
		e.draw_colored_polygon(blade, out)
		var b_in := PackedVector2Array([
			Vector2(head_x - 2, -3), Vector2(head_x + 6, -14), Vector2(head_x + 13, -8),
			Vector2(head_x + 18, 0), Vector2(head_x + 13, 8), Vector2(head_x + 6, 14), Vector2(head_x - 2, 3)
		])
		e.draw_colored_polygon(b_in, metal)
		e.draw_line(Vector2(head_x + 6, -13), Vector2(head_x + 17, 0), metal_hi, 2.0)
		e.draw_circle(Vector2(head_x + 6, 0), 3.0, accent)

	# Kepalan tangan kanan membungkus gagang atas (x = +17 dari hand_back)
	e.draw_rect(Rect2(13.0, -4.5, 8.0, 9.0), out)
	e.draw_rect(Rect2(14.0, -3.5, 6.0, 7.0), far_fist)
	e.draw_rect(Rect2(14.0, -3.5, 6.0, 2.0), arm_hi)

	# Cahaya muatan energi di kepala senjata saat windup / charge!
	if charge_glow > 0.05:
		var cr := 7.0 + 9.0 * charge_glow + sin(anim * 26.0) * 1.8
		e.draw_circle(Vector2(head_x + 6.0, 0.0), cr, Color(col, 0.32 * charge_glow))
		e.draw_arc(Vector2(head_x + 6.0, 0.0), cr * 0.85, 0.0, TAU, 18, Color(col.lightened(0.35), 0.8 * charge_glow), 1.5)
		e.draw_circle(Vector2(head_x + 6.0, 0.0), 3.0 * charge_glow, Color.WHITE)

	# 3. Lengan KIRI (sisi dekat/-x): saat mengayun ke atas, bahu kiri di belakang lengan agar lengan tampil utuh di depan!
	e.draw_set_transform(Vector2.ZERO, 0.0, Vector2(sf, 1.0))
	var px0 := near_sh.x
	var py0 := near_sh.y
	var p_out := PackedVector2Array([
		Vector2(px0 - 8, py0 + 2), Vector2(px0 - 3, py0 - 8), Vector2(px0 + 8, py0 - 5),
		Vector2(px0 + 6, py0 + 7), Vector2(px0 - 6, py0 + 7)
	])
	var p_in := PackedVector2Array([
		Vector2(px0 - 7, py0 + 1), Vector2(px0 - 3, py0 - 7), Vector2(px0 + 7, py0 - 4),
		Vector2(px0 + 5, py0 + 6), Vector2(px0 - 5, py0 + 6)
	])
	var l_raised := hand_back.y < sh_y - 2.0
	if l_raised:
		e.draw_colored_polygon(p_out, out)
		e.draw_colored_polygon(p_in, Color("525d78") if not gilded else Color("3c435c"))
		e.draw_line(Vector2(px0 - 3, py0 - 6), Vector2(px0 + 6, py0 - 4), Color("93a6cf") if not gilded else GOLD, 1.5)
	var l_elb_bend := Vector2(-6.0, -2.0) if hand_back.y < sh_y else Vector2(-5.0, 6.0)
	var near_elb := near_sh.lerp(hand_back, 0.50) + l_elb_bend
	_draw_px_limb(e, near_sh, near_elb, 4.0, arm_col, arm_hi, arm_sh, out)
	_draw_px_limb(e, near_elb, hand_back, 3.6, arm_col, arm_hi, arm_sh, out)
	if not l_raised:
		e.draw_colored_polygon(p_out, out)
		e.draw_colored_polygon(p_in, Color("525d78") if not gilded else Color("3c435c"))
		e.draw_line(Vector2(px0 - 3, py0 - 6), Vector2(px0 + 6, py0 - 4), Color("93a6cf") if not gilded else GOLD, 1.5)

	# 3. Kepalan tangan depan (gauntlet kotak pixel-art) membungkus rapat gagang bawah!
	e.draw_set_transform(Vector2(hand_back.x * sf, hand_back.y), ang * sf, Vector2(sf, 1.0))
	e.draw_rect(Rect2(-4.5, -4.5, 9.0, 9.0), out)
	e.draw_rect(Rect2(-3.5, -3.5, 7.0, 7.0), arm_col)
	e.draw_rect(Rect2(-3.0, -3.5, 6.0, 2.0), arm_hi)
	e.draw_set_transform(Vector2.ZERO, 0.0, Vector2(sf, 1.0))

static func _draw_duelist_rapier(e, anim: float, is_wind: bool, wp: float, strike: float, kind: String, col: Color, ox: float, oy: float, sx: float, sy: float, lean: float) -> void:
	var eh: float = maxf(float(e.height), 1.0)
	var shoulder := _rig_pt(Vector2(5.0, -33.0), eh, ox, oy, sx, sy, lean)
	var arm_ang := deg_to_rad(14.0) + sin(anim * 4.0) * 0.04
	var wep_ang := deg_to_rad(-8.0) + sin(anim * 4.0) * 0.04
	var arm_len := 13.0
	if is_wind:
		var we := wp * wp
		# Tiap jenis serangan punya pose sendiri: tebasan ganjil = pedang diangkat TINGGI,
		# tebasan genap = pedang RENDAH, tusukan = pedang ditarik LURUS ke belakang.
		var cn := int(kind.substr(1)) if kind.begins_with("c") else 0
		if cn > 0 and cn % 2 == 1:
			arm_ang = lerpf(deg_to_rad(14.0), deg_to_rad(-52.0), we)
			wep_ang = lerpf(deg_to_rad(-8.0), deg_to_rad(-65.0), we)
		elif cn > 0:
			arm_ang = lerpf(deg_to_rad(14.0), deg_to_rad(46.0), we)
			wep_ang = lerpf(deg_to_rad(-8.0), deg_to_rad(42.0), we)
		else:
			arm_ang = lerpf(deg_to_rad(14.0), deg_to_rad(36.0), we)
			wep_ang = lerpf(deg_to_rad(-8.0), deg_to_rad(-12.0), we)
			arm_len = lerpf(13.0, 8.0, we)
	elif strike > 0.01:
		arm_ang = deg_to_rad(2.0) * strike
		wep_ang = deg_to_rad(3.0) * strike
		arm_len = lerpf(13.0, 24.0, strike)

	var hand_pos := shoulder + Vector2.from_angle(arm_ang) * arm_len
	var elbow_pos := shoulder.lerp(hand_pos, 0.5) + Vector2(-2.0, 2.5)
	var out := Color("0d0c16")
	# Lengan anggar bergaya pixel-art kotak tajam sewarna jas putih Duelist
	_draw_px_limb(e, shoulder, elbow_pos, 2.3, Color("cbd4e3"), Color.WHITE, Color("7d899e"), out)
	_draw_px_limb(e, elbow_pos, hand_pos, 2.0, Color("dce3f0"), Color.WHITE, Color("8a96ab"), out)

	var sf := float(e.facing if e.facing != 0 else 1)
	e.draw_set_transform(Vector2(hand_pos.x * sf, hand_pos.y), wep_ang * sf, Vector2(sf, 1.0))
	e.draw_line(Vector2(-3, 0), Vector2(31, 0), out, 4.0)
	e.draw_line(Vector2(3, 0), Vector2(30, 0), Color("8ae8ff"), 2.2)
	e.draw_line(Vector2(4, -0.5), Vector2(31, -0.5), Color.WHITE, 1.0)
	e.draw_rect(Rect2(2, -4, 3, 8), out)
	e.draw_rect(Rect2(2.5, -3, 2, 6), GOLD)
	e.draw_rect(Rect2(-3, -2.5, 5, 5), out)
	e.draw_rect(Rect2(-2, -1.5, 3, 3), Color("38425e"))
	if is_wind and wp > 0.08:
		var tip := Vector2(31, 0)
		var gr := 3.5 + 5.5 * wp
		e.draw_circle(tip, gr, Color(col, 0.42 * wp))
		e.draw_line(tip + Vector2(-gr, 0), tip + Vector2(gr, 0), Color.WHITE, 1.2)
		e.draw_line(tip + Vector2(0, -gr), tip + Vector2(0, gr), Color.WHITE, 1.2)
	e.draw_set_transform(Vector2.ZERO, 0.0, Vector2(sf, 1.0))

static func _draw_sovereign_railgun(e, anim: float, is_wind: bool, wp: float, strike: float, kind: String, col: Color, ox: float, oy: float, sx: float, sy: float, lean: float) -> void:
	var eh: float = maxf(float(e.height), 1.0)
	var shoulder := _rig_pt(Vector2(5.0, -35.0), eh, ox, oy, sx, sy, lean)
	var recoil_x := -7.0 * strike
	var pitch := -0.16 * strike if strike > 0.01 else (0.0 if not is_wind else sin(anim * 3.0) * 0.02)
	var sf := float(e.facing if e.facing != 0 else 1)
	var tp := shoulder + Vector2(recoil_x, 0.0)
	e.draw_set_transform(Vector2(tp.x * sf, tp.y), pitch * sf, Vector2(sf, 1.0))
	# Laras railgun elektromagnetik panjang + rel cahaya merah-cyan
	e.draw_rect(Rect2(-6, -4, 48, 8), Color("0e1018"))
	e.draw_rect(Rect2(-5, -3, 46, 6), Color("363f57"))
	e.draw_rect(Rect2(5, -3, 36, 2), Color("67769e"))
	e.draw_rect(Rect2(9, -1, 30, 2), Color("140a10"))
	var rail_col := Color("ff3b48") if (is_wind and kind in ["laser", "overcharge"]) else PINK
	e.draw_line(Vector2(11, 0), Vector2(39, 0), Color(rail_col, 0.45 + 0.55 * (wp if is_wind else 0.3)), 1.4)
	# Dua tangan taktis pixel-art menopang popor & laras railgun
	_draw_px_limb(e, Vector2(-4, 2), Vector2(4, 5), 2.2, Color("323a52"), Color("5a6891"), Color("1a1f2e"), Color("0e1018"))
	e.draw_rect(Rect2(1, 1, 6, 5), Color("0e1018"))
	e.draw_rect(Rect2(2, 2, 4, 3), Color("5a6891"))
	e.draw_rect(Rect2(16, 1, 6, 5), Color("0e1018"))
	e.draw_rect(Rect2(17, 2, 4, 3), Color("5a6891"))
	var tip := Vector2(42.0, 0.0)
	if is_wind:
		if kind == "overcharge":
			var r_oc := 6.0 + 14.0 * wp
			e.draw_circle(tip, r_oc, Color(1.0, 0.2, 0.25, 0.35 + 0.35 * wp))
			e.draw_arc(tip, r_oc * 0.9, anim * 6.0, anim * 6.0 + PI * 1.4, 16, Color(1.0, 0.7, 0.5, 0.9), 2.0)
			e.draw_circle(tip, 3.0 + 4.5 * wp, Color.WHITE)
		elif kind in ["snipe", "laser"]:
			e.draw_circle(tip, 4.0 + 5.0 * wp, Color(col, 0.45 * wp))
			e.draw_circle(tip, 2.0 + 2.0 * wp, Color.WHITE)
			if kind == "snipe":
				e.draw_line(tip, tip + Vector2(180.0, 0.0), Color(PINK, 0.18 + 0.32 * wp), 1.0)
	e.draw_set_transform(Vector2.ZERO, 0.0, Vector2(sf, 1.0))

static func _draw_colossus_arm_fx(e, anim: float, is_wind: bool, wp: float, strike: float, kind: String, col: Color, ox: float, oy: float, sx: float, sy: float, lean: float) -> void:
	# Lengan pengepungan raksasa sisi DEPAN (pasangan lengan jauh sudah digambar di balik tubuh!)
	var eh: float = maxf(float(e.height), 1.0)
	var angs := _colossus_angles(e, anim, is_wind, wp, strike, kind)
	var is_stomp: bool = kind in ["stomp", "rubble"]
	var is_slam_down: bool = kind == "slam" and (strike > 0.01 or String(e.state) == "stagger")
	var near_sh := _rig_pt(Vector2(-14.0, -110.0), eh, ox, oy, sx, sy, lean)
	var ang: float = float(angs["near"])
	var d := Vector2.from_angle(ang)
	var arm_len := 48.0
	if is_slam_down:
		# Saat menghantam tanah (slam / kepalan tersangkut): bungkukkan bahu & panjangkan lengan agar kepalan BENAR-BENAR menumbuk lantai (y=0)!
		var reach_k: float = 1.0 if String(e.state) == "stagger" else clampf(strike * 1.4, 0.0, 1.0)
		near_sh.x += 18.0 * reach_k
		near_sh.y += 38.0 * reach_k
		arm_len = lerpf(48.0, 68.0, reach_k)
	var elb := near_sh + d * (arm_len * 0.5)
	var fist := near_sh + d * arm_len
	if is_slam_down:
		fist.y = minf(fist.y, -4.0)
	var out := Color("0d0c16")
	var sh_pts := PackedVector2Array([
		Vector2(near_sh.x - 12, near_sh.y - 10), Vector2(near_sh.x + 10, near_sh.y - 12),
		Vector2(near_sh.x + 12, near_sh.y + 8), Vector2(near_sh.x - 10, near_sh.y + 10)
	])
	var sh_in := PackedVector2Array([
		Vector2(near_sh.x - 11, near_sh.y - 9), Vector2(near_sh.x + 9, near_sh.y - 11),
		Vector2(near_sh.x + 11, near_sh.y + 7), Vector2(near_sh.x - 9, near_sh.y + 9)
	])
	var col_raised := fist.y < near_sh.y - 4.0
	if col_raised:
		e.draw_colored_polygon(sh_pts, out)
		e.draw_colored_polygon(sh_in, Color("61606e"))
		e.draw_line(Vector2(near_sh.x - 10, near_sh.y - 9), Vector2(near_sh.x + 9, near_sh.y - 10), Color("9e9db3"), 2.0)
	_draw_px_limb(e, near_sh, elb, 8.0, Color("565866"), Color("9498ad"), Color("2c2d36"), out)
	_draw_px_limb(e, elb, fist, 10.5, Color("666878"), Color("b0b4cc"), Color("343540"), out)
	if not col_raised:
		e.draw_colored_polygon(sh_pts, out)
		e.draw_colored_polygon(sh_in, Color("61606e"))
		e.draw_line(Vector2(near_sh.x - 10, near_sh.y - 9), Vector2(near_sh.x + 9, near_sh.y - 10), Color("9e9db3"), 2.0)
	if not is_stomp and is_wind and wp > 0.05:
		var r_c := 10.0 + 12.0 * wp + sin(anim * 22.0) * 2.0
		e.draw_circle(fist, r_c, Color(col, 0.34 * wp))
		e.draw_arc(fist, r_c * 0.85, 0.0, TAU, 18, Color(col.lightened(0.35), 0.85 * wp), 2.0)

static func _draw_queen_attack_fx(e, anim: float, is_wind: bool, wp: float, strike: float, kind: String, col: Color, ox: float, oy: float, sx: float, sy: float, lean: float) -> void:
	var eh: float = maxf(float(e.height), 1.0)
	var mouth := _rig_pt(Vector2(48.0, -36.0), eh, ox, oy, sx, sy, lean)
	if is_wind and wp > 0.05:
		if kind in ["acid", "acid_fan"]:
			var r_a := 5.0 + 8.0 * wp + sin(anim * 20.0) * 1.5
			e.draw_circle(mouth, r_a, Color(ACID, 0.42 * wp))
			e.draw_circle(mouth, r_a * 0.55, Color("ecffc4"))
		elif kind == "whip":
			# Tentakel cambuk berduri menggulung siap menyabet!
			var pts := PackedVector2Array()
			for i in 7:
				var u := float(i) / 6.0
				var a := -2.2 + u * (2.6 * wp)
				pts.append(mouth + Vector2(cos(a) * (10.0 + u * 22.0), sin(a) * (10.0 + u * 18.0)))
			e.draw_polyline(pts, Color("611428"), 5.5)
			e.draw_polyline(pts, Color("e63e62"), 3.0)
			e.draw_circle(pts[pts.size() - 1], 4.0 * wp, Color(AMBER, 0.85))
		elif kind in ["scream", "spawn"]:
			var rs := 8.0 + 18.0 * wp
			e.draw_arc(mouth, rs, 0.0, TAU, 20, Color(col, 0.65 * wp), 2.0)

static func _draw_furnace_attack_fx(e, anim: float, is_wind: bool, wp: float, strike: float, kind: String, ox: float, oy: float, bsx: float, bsy: float, lean: float) -> void:
	var boost := (wp if is_wind else 0.0) + strike * 0.8
	if boost <= 0.05:
		return
	var eh: float = maxf(float(e.height), 1.0)
	# Semburan api bertekanan tinggi dari kedua cerobong & nosel samping (terkunci ke rig tubuh!)
	for cx in [-13.0, 14.0]:
		var stack_top := _rig_pt(Vector2(cx, -106.0 if cx < 0.0 else -100.0), eh, ox, oy, bsx, bsy, lean)
		var fh := (14.0 + 22.0 * boost) * (0.85 + 0.25 * absf(sin(anim * 28.0 + cx)))
		var pts := PackedVector2Array([
			Vector2(stack_top.x - 6.0, stack_top.y), Vector2(stack_top.x, stack_top.y - fh), Vector2(stack_top.x + 6.0, stack_top.y)
		])
		e.draw_colored_polygon(pts, Color(1.0, 0.42, 0.12, 0.85 * clampf(boost, 0.0, 1.0)))
		var inner := PackedVector2Array([
			Vector2(stack_top.x - 3.0, stack_top.y), Vector2(stack_top.x, stack_top.y - fh * 0.6), Vector2(stack_top.x + 3.0, stack_top.y)
		])
		e.draw_colored_polygon(inner, Color(1.0, 0.94, 0.62, 0.92 * clampf(boost, 0.0, 1.0)))
	if kind in ["wall", "ball", "lanes", "meltdown"]:
		var nz := _rig_pt(Vector2(36.0, -52.0), eh, ox, oy, bsx, bsy, lean)
		e.draw_circle(nz, 6.0 + 10.0 * boost, Color(1.0, 0.45, 0.12, 0.45))
		e.draw_circle(nz, 3.0 + 4.0 * boost, Color("fff4b0"))

static func _draw_matron_attack_fx(e, anim: float, is_wind: bool, wp: float, _strike: float, kind: String, col: Color, ox: float, oy: float, sx: float, sy: float, lean: float) -> void:
	if not is_wind or wp <= 0.05:
		return
	var eh: float = maxf(float(e.height), 1.0)
	var origin := _rig_pt(Vector2(12.0, -22.0), eh, ox, oy, sx, sy, lean)
	if kind == "volley":
		# 3 bulu energi pink berputar siap diluncurkan!
		for i in 3:
			var a := -0.45 + float(i) * 0.45
			var pt := origin + Vector2.from_angle(a) * (12.0 + 6.0 * wp)
			e.draw_circle(pt, 4.5 * wp, Color(PINK, 0.5))
			e.draw_circle(pt, 2.2 * wp, Color.WHITE)
	elif kind == "dive":
		e.draw_arc(_rig_pt(Vector2(0.0, -28.0), eh, ox, oy, sx, sy, lean), 26.0 * (1.2 - wp * 0.4), -0.8, 0.8, 12, Color(col, 0.8 * wp), 2.0)
	elif kind == "bombrun":
		e.draw_circle(_rig_pt(Vector2(0.0, -6.0), eh, ox, oy, sx, sy, lean), 5.0 + 5.0 * wp, Color(AMBER, 0.6 * wp))

static func _draw_architect_attack_fx(e, anim: float, is_wind: bool, wp: float, strike: float, _kind: String, col: Color, ox: float, oy: float, sx: float, sy: float, lean: float) -> void:
	var power := (wp if is_wind else 0.0) + strike * 0.7
	if power <= 0.05:
		return
	var eh: float = maxf(float(e.height), 1.0)
	var center := _rig_pt(Vector2(0.0, -56.0), eh, ox, oy, sx, sy, lean)
	var r := 22.0 + 20.0 * power
	e.draw_arc(center, r, anim * 4.0, anim * 4.0 + TAU * 0.75, 24, Color(col, 0.75 * power), 2.0)
	e.draw_arc(center, r * 0.65, -anim * 5.0, -anim * 5.0 + TAU * 0.75, 18, Color(GOLD, 0.85 * power), 1.5)


static func _draw_special_overlays(e, tid: String, anim: float, ox := 0.0, oy := 0.0, bsx := 1.0, bsy := 1.0, lean := 0.0) -> void:
	var sf: float = float(e.facing) if int(e.facing) != 0 else 1.0
	var eh: float = maxf(float(e.height), 1.0)
	match tid:
		"ranged":
			if e.state == "windup":
				var shots: int = int(e.get("_shots"))
				var c := PINK if shots % 3 == 2 else RED
				var pulse := 3.0 + 2.0 * absf(sin(anim * 18.0))
				e.draw_circle(Vector2(14, -24), pulse + 2.5, Color(c, 0.35))
				e.draw_circle(Vector2(14, -24), pulse, c)
				e.draw_circle(Vector2(14, -24), 1.5, Color.WHITE)
		"shield":
			var broken: bool = float(e.get("shield_t")) > 0.0
			if broken:
				e.draw_rect(Rect2(10, -4, 12, 4), Color("5a6a8a"))
				e.draw_rect(Rect2(12, -5, 6, 2), Color("9fb4d8"))
			else:
				var sk := clampf(float(e.attack_fx_t) / maxf(float(e.attack_fx_total), 0.05), 0.0, 1.0)
				var bash := -4.0 if e.state == "windup" else (11.0 * sin(sk * PI * 0.5))
				var stex := SpriteLib.get_tex("res://assets/visuals/weapons/player_shield.png")
				if stex != null:
					e.draw_texture_rect(stex, Rect2(8 + bash, -43, 13, 38), false, Color(0.95, 0.98, 1.0))
				e.draw_rect(Rect2(11 + bash, -30, 5, 10), GOLD)
		"medic":
			if e.state == "windup":
				var r := 12.0 + 10.0 * absf(sin(anim * 10.0))
				e.draw_circle(Vector2(0, -24), r, Color(0.28, 0.96, 0.52, 0.22))
				e.draw_arc(Vector2(0, -24), r, 0.0, TAU, 20, Color(0.45, 1.0, 0.65, 0.75), 1.5)
		"berserker":
			if bool(e.get("enraged")):
				var pulse := 0.22 + 0.14 * sin(anim * 14.0)
				e.draw_circle(Vector2(0, -24), 22.0, Color(1.0, 0.18, 0.15, pulse))
		"flyer":
			if e.state == "windup" and int(anim * 14.0) % 2 == 0:
				e.draw_circle(Vector2(0, -4), 4.0, Color(1.0, 0.28, 0.22, 0.8))
		"queen":
			# 3 kantung asam organik tumbuh dari cangkang Queen (koordinat identik dengan queen_boss.gd)
			var hp_arr = e.get("sac_hp")
			if hp_arr != null:
				var shell_dark := Color("3b0e1a")
				var shell_mid := Color("6e1c2e")
				var shell_rim := Color("942a3e")
				var out_col := Color("120a10")
				for i in mini(QUEEN_SAC_OFFSETS.size(), hp_arr.size()):
					var pos: Vector2 = QUEEN_SAC_OFFSETS[i]
					# Ikut persis gerak napas, bob, squash/stretch, lean, & arah hadap tubuh Queen!
					var bx: float = pos.x * bsx + ox + lean * clampf(-pos.y / eh, 0.0, 1.0)
					var by: float = pos.y * bsy + oy
					var tilt := -0.35 if i == 0 else (0.0 if i == 1 else 0.35)
					e.draw_set_transform(Vector2(bx * sf, by), tilt * sf, Vector2(sf * bsx, bsy))
					if float(hp_arr[i]) > 0.0:
						var g := 0.5 + 0.5 * sin(anim * 5.2 + float(i) * 1.7)
						var sx := 1.0 + 0.08 * sin(anim * 5.2 + float(i) * 1.7)
						var sy := 1.0 - 0.06 * sin(anim * 5.2 + float(i) * 1.7)
						# Pendar beracun lembut di sekitar kantung
						e.draw_circle(Vector2(0.0, -2.0), 14.0 + g * 2.5, Color(0.48, 0.96, 0.24, 0.20 + 0.08 * g))
						# Kantung telur/asam organik meruncing (bukan lingkaran polos!)
						var pod_out := PackedVector2Array([
							Vector2(-9.5 * sx, 5.0), Vector2(-10.5 * sx, -1.5), Vector2(-6.5 * sx, -9.5 * sy),
							Vector2(0.0, -12.0 * sy), Vector2(6.5 * sx, -9.5 * sy), Vector2(10.5 * sx, -1.5),
							Vector2(9.5 * sx, 5.0), Vector2(4.0 * sx, 8.5), Vector2(-4.0 * sx, 8.5)
						])
						e.draw_colored_polygon(pod_out, out_col)
						var pod_dark := PackedVector2Array([
							Vector2(-8.0 * sx, 4.5), Vector2(-9.0 * sx, -1.0), Vector2(-5.5 * sx, -8.0 * sy),
							Vector2(0.0, -10.5 * sy), Vector2(5.5 * sx, -8.0 * sy), Vector2(9.0 * sx, -1.0),
							Vector2(8.0 * sx, 4.5), Vector2(3.5 * sx, 7.2), Vector2(-3.5 * sx, 7.2)
						])
						e.draw_colored_polygon(pod_dark, Color("26581e"))
						var pod_mid := PackedVector2Array([
							Vector2(-6.0 * sx, 2.5), Vector2(-6.8 * sx, -2.0), Vector2(-4.0 * sx, -7.0 * sy),
							Vector2(0.5, -8.5 * sy), Vector2(4.5 * sx, -6.5 * sy), Vector2(6.2 * sx, -1.0),
							Vector2(5.0 * sx, 3.0), Vector2(0.0, 4.5)
						])
						e.draw_colored_polygon(pod_mid, Color(0.46 + 0.22 * g, 0.92, 0.28))
						# Inti embrio berpendar + kilau basah di kiri atas
						e.draw_circle(Vector2(-1.5, -3.5), 3.4 + g * 0.6, Color("d8ff8a"))
						e.draw_rect(Rect2(-4.0, -6.5, 2.2, 2.2), Color("f6ffe0"))
						# Urat gelap halus memeluk permukaan kantung
						e.draw_line(Vector2(-6.5, 4.0), Vector2(-3.0, -2.5), Color(0.14, 0.30, 0.12, 0.72), 1.2)
						e.draw_line(Vector2(6.0, 3.5), Vector2(2.5, -3.0), Color(0.14, 0.30, 0.12, 0.72), 1.2)
						# Kelopak daging/cangkang merah Queen memeluk pangkal kantung (menyatu ke tubuh!)
						var collar := PackedVector2Array([
							Vector2(-11.5, 9.0), Vector2(-10.5, 2.5), Vector2(-6.5, 5.5),
							Vector2(-2.0, 2.0), Vector2(2.0, 5.5), Vector2(6.5, 2.0),
							Vector2(10.5, 4.0), Vector2(11.5, 9.0), Vector2(0.0, 11.5)
						])
						e.draw_colored_polygon(collar, shell_mid)
						e.draw_polyline(PackedVector2Array([
							Vector2(-10.5, 2.5), Vector2(-6.5, 5.5), Vector2(-2.0, 2.0),
							Vector2(2.0, 5.5), Vector2(6.5, 2.0), Vector2(10.5, 4.0)
						]), shell_rim, 1.4)
					else:
						# Kawah cangkang pecah/kempis saat kantung sudah ditembak hancur
						var crater := PackedVector2Array([
							Vector2(-10.0, 7.0), Vector2(-8.5, 1.5), Vector2(-4.0, 3.5),
							Vector2(0.0, 1.0), Vector2(4.5, 3.5), Vector2(8.5, 1.5),
							Vector2(10.0, 7.0), Vector2(0.0, 9.5)
						])
						e.draw_colored_polygon(crater, shell_dark)
						e.draw_circle(Vector2(0.0, 4.5), 4.2, Color("1a070e"))
						e.draw_rect(Rect2(-1.5, 4.0, 3.0, 2.0), Color(0.45, 0.82, 0.22, 0.55))
					e.draw_set_transform(Vector2.ZERO, 0.0, Vector2(sf, 1.0))
		"colossus":
			# Inti reaktor punggung menyatu dengan cangkang baja belakang (-x) & ikut gerak tubuh!
			e.draw_set_transform(Vector2((ox + lean * 0.58) * sf, oy), 0.0, Vector2(sf * bsx, bsy))
			var glow := 0.55 + 0.45 * sin(anim * 6.0)
			var out_c := Color("0d0c16")
			# Pendar hangat lembut di celah reaktor
			e.draw_circle(Vector2(-37.0, -92.0), 15.0 + glow * 3.5, Color(1.0, 0.30, 0.10, 0.22))
			# Rumah reaktor baja miring menempel rapat ke punggung Colossus
			var housing := PackedVector2Array([
				Vector2(-32.0, -113.0), Vector2(-43.0, -108.0), Vector2(-45.0, -92.0),
				Vector2(-43.0, -76.0), Vector2(-32.0, -71.0)
			])
			e.draw_colored_polygon(housing, out_c)
			var h_in := PackedVector2Array([
				Vector2(-32.0, -111.0), Vector2(-41.5, -107.0), Vector2(-43.5, -92.0),
				Vector2(-41.5, -77.0), Vector2(-32.0, -73.0)
			])
			e.draw_colored_polygon(h_in, Color("3c404f"))
			# Pipa pengait baja atas & bawah menyambung ke zirah punggung
			e.draw_rect(Rect2(-38.0, -110.0, 9.0, 4.0), Color("5d6278"))
			e.draw_rect(Rect2(-38.0, -78.0, 9.0, 4.0), Color("5d6278"))
			# Ruang inti plasma menyala di tengah rumah reaktor + kisi pengaman baja
			e.draw_rect(Rect2(-42.0, -104.0, 8.0, 24.0), Color("280a06"))
			e.draw_rect(Rect2(-41.0, -103.0, 6.0, 22.0), Color(1.0, 0.38 + 0.32 * glow, 0.12))
			e.draw_rect(Rect2(-39.5, -100.0, 3.0, 16.0), Color("ffeaa0"))
			for ry in [-98.0, -92.0, -86.0]:
				e.draw_rect(Rect2(-42.5, ry, 9.0, 2.0), Color("262834"))
			e.draw_set_transform(Vector2.ZERO, 0.0, Vector2(sf, 1.0))
		"furnace":
			e.draw_set_transform(Vector2((ox + lean * 0.55) * sf, oy), 0.0, Vector2(sf * bsx, bsy))
			var pulse := sin(anim * 7.0)
			# Asap cerobong bahu
			for i in 3:
				var py := -112.0 - float(i) * 11.0 - fmod(anim * 16.0, 11.0)
				e.draw_circle(Vector2(-13 + float(i) * 3.0, py), 5.0 + float(i) * 1.5, Color(0.35, 0.36, 0.42, 0.38 - float(i) * 0.1))
			# Api tungku hidup menyatu di dalam bingkai perut robot (x=-19..+9, y=-65..-46)
			e.draw_rect(Rect2(-19.0, -65.0, 28.0, 19.0), Color("280a04"))
			e.draw_rect(Rect2(-19.0, -52.0, 28.0, 6.0), Color(0.95, 0.36 + 0.12 * pulse, 0.08))
			for fi in 5:
				var fx := -16.0 + float(fi) * 5.5
				var fh := 7.0 + 5.5 * (0.5 + 0.5 * sin(anim * 13.0 + float(fi) * 1.9))
				var fl := PackedVector2Array([
					Vector2(fx - 3.2, -46.0), Vector2(fx, -46.0 - fh), Vector2(fx + 3.2, -46.0)
				])
				e.draw_colored_polygon(fl, Color(1.0, 0.48 + 0.18 * pulse, 0.10))
				var fc := PackedVector2Array([
					Vector2(fx - 1.6, -46.0), Vector2(fx, -46.0 - fh * 0.62), Vector2(fx + 1.6, -46.0)
				])
				e.draw_colored_polygon(fc, Color("ffe888"))
			# Jeruji besi baja di depan api tungku agar menyatu 100% dengan badan robot
			for gx in [-12.0, -5.0, 2.0]:
				e.draw_rect(Rect2(gx, -65.0, 2.0, 19.0), Color("181a22"))
				e.draw_rect(Rect2(gx, -65.0, 1.0, 19.0), Color("3c4252"))
			# Ventilasi reaktor menyatu rata di sisi kanan torso (x=14..21, y=-65..-46):
			# Saat tertutup menyatu dengan kisi-kisi baja sprite; saat terbuka berpendar cyan terang (titik lemah x3!)
			var vopen: bool = bool(e.get("vent_open"))
			if vopen:
				e.draw_circle(Vector2(17.5, -55.5), 14.0 + 2.5 * pulse, Color(0.35, 0.9, 1.0, 0.34))
				e.draw_rect(Rect2(14.0, -65.0, 7.0, 19.0), CYAN)
				e.draw_rect(Rect2(16.0, -62.0, 3.0, 13.0), Color.WHITE)
			e.draw_set_transform(Vector2.ZERO, 0.0, Vector2(sf, 1.0))
		"primewarden":
			e.draw_set_transform(Vector2((ox + lean * 0.55) * sf, oy), 0.0, Vector2(sf * bsx, bsy))
			var af: bool = bool(e.get("armor_front"))
			var plate_x := 11.0 if af else -31.0
			var core_x := -31.0 if af else 11.0
			e.draw_rect(Rect2(plate_x, -66, 20, 40), Color("8c6618"))
			e.draw_rect(Rect2(plate_x + 2, -64, 16, 36), GOLD)
			e.draw_rect(Rect2(plate_x + 2, -64, 16, 4), Color("fff2ad"))
			e.draw_circle(Vector2(core_x + 10.0, -46.0), 15.0, Color(1.0, 0.42, 0.12, 0.26))
			e.draw_rect(Rect2(core_x + 2, -58, 16, 24), Color("4a140a"))
			e.draw_rect(Rect2(core_x + 5, -54, 10, 16), Color("ff7a2a"))
			e.draw_rect(Rect2(core_x + 7, -50, 6, 8), Color("ffe89e"))
			e.draw_set_transform(Vector2.ZERO, 0.0, Vector2(sf, 1.0))
		"mirror":
			var mid: String = String(e.get("mirrored"))
			var wtex := SpriteLib.get_tex(WEAPON_TEX.get(mid, WEAPON_TEX["handgun"]))
			if wtex != null:
				var wsz := wtex.get_size()
				var rec := -4.0 * clampf(float(e.attack_fx_t) / 0.25, 0.0, 1.0)
				var gp := _rig_pt(Vector2(2.0 + rec, -30.0), eh, ox, oy, bsx, bsy, lean)
				e.draw_texture_rect(wtex, Rect2(gp.x, gp.y - wsz.y * 0.5, wsz.x, wsz.y), false, Color(0.95, 0.85, 1.0))
		"architect":
			e.draw_set_transform(Vector2((ox + lean * 0.5) * sf, oy), 0.0, Vector2(sf * bsx, bsy))
			var t_val: float = float(e.get("_t"))
			var bob := sin(t_val * 2.0) * 3.0
			var spin_mult := 2.4 if e.state == "windup" else 1.0
			for i in 4:
				var a := t_val * 1.4 * spin_mult + float(i) * TAU / 4.0
				var op := Vector2(cos(a) * 42.0, -56.0 + sin(a) * 18.0 + bob)
				e.draw_circle(op, 6.5, Color(0.7, 0.45, 1.0, 0.28))
				var prism := PackedVector2Array([
					op + Vector2(0, -6), op + Vector2(4.5, 0), op + Vector2(0, 6), op + Vector2(-4.5, 0)
				])
				e.draw_colored_polygon(prism, Color("4a486e"))
				e.draw_circle(op, 2.2, Color("e6c8ff"))
			if e.has_method("_weak_rect"):
				var r: Rect2 = e.call("_weak_rect")
				var pulse := 0.5 + 0.5 * sin(t_val * 7.0)
				e.draw_rect(r, Color(1.0, 0.3 + 0.4 * pulse, 0.2, 0.45))
				e.draw_rect(r, Color(1.0, 0.9, 0.5, 0.9), false, 1.5)
				e.draw_rect(r.grow(-6.0), Color(1.0, 0.95, 0.72, 0.85))
			e.draw_set_transform(Vector2.ZERO, 0.0, Vector2(sf, 1.0))
		"warden", "matron":
			if e.state == "transition":
				e.draw_circle(_rig_pt(Vector2(0.0, -eh * 0.5), eh, ox, oy, bsx, bsy, lean), float(e.width) * 0.8, Color(1.0, 0.25, 0.22, 0.25))


static func _draw_world_overlays(e, tid: String, anim: float) -> void:
	var h: float = float(e.height)

	# Duelist 3 guard pips (jelas terbaca kapan guard pecah!)
	if tid == "duelist":
		var g: int = int(e.get("guard"))
		for i in 3:
			var cx := -12.0 + float(i) * 12.0
			var cy := -h - 24.0
			var active := i < g
			var pts := PackedVector2Array([
				Vector2(cx, cy - 5), Vector2(cx + 4.5, cy),
				Vector2(cx, cy + 5), Vector2(cx - 4.5, cy),
			])
			e.draw_colored_polygon(pts, Color("10131c"))
			var inner := PackedVector2Array([
				Vector2(cx, cy - 3.5), Vector2(cx + 3.2, cy),
				Vector2(cx, cy + 3.5), Vector2(cx - 3.2, cy),
			])
			e.draw_colored_polygon(inner, CYAN if active else Color("2a3040"))

	# Telegraph serangan (Pink = bisa diblok perisai; Oranye = blok berat x3; Merah = wajib hindar!)
	# Hanya bila pemain menyalakan "Bantuan tanda serangan" (bawaan: mati, baca gerakan musuh).
	if int(e.telegraph) > 0 and Settings.attack_cues:
		var is_pink: bool = int(e.telegraph) != 2
		var c := AMBER if int(e.telegraph) == 3 else (PINK if is_pink else RED)
		var pulse := 1.0 + 0.16 * sin(anim * 22.0)
		var ty := -h - 18.0
		e.draw_circle(Vector2(0, ty), 8.5 * pulse, Color(c, 0.26))
		if is_pink:
			var dp := PackedVector2Array([
				Vector2(0, ty - 7), Vector2(6, ty), Vector2(0, ty + 7), Vector2(-6, ty)
			])
			e.draw_colored_polygon(dp, Color("140a14"))
			e.draw_rect(Rect2(-1.5, ty - 4.5, 3, 5.5), c)
			e.draw_rect(Rect2(-1.5, ty + 2, 3, 2.5), Color.WHITE)
		else:
			var tp := PackedVector2Array([
				Vector2(0, ty - 8), Vector2(7, ty + 5), Vector2(-7, ty + 5)
			])
			e.draw_colored_polygon(tp, Color("1a080a"))
			e.draw_polyline(PackedVector2Array([tp[0], tp[1], tp[2], tp[0]]), c, 1.5)
			e.draw_rect(Rect2(-1.2, ty - 4.0, 2.4, 4.5), c)
			e.draw_rect(Rect2(-1.2, ty + 1.5, 2.4, 2.0), Color.WHITE)

	# Bintang stagger / stun berputar
	if float(e.stagger_left) > 0.0 or float(e.stun_left) > 0.0:
		for i in 3:
			var a := anim * 6.5 + float(i) * TAU / 3.0
			var p := Vector2(cos(a) * 11.0, -h - 9.0 + sin(a) * 3.2)
			e.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color("12101a"))
			e.draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), GOLD if float(e.stagger_left) > 0.0 else CYAN)

	# Bar HP rapi di atas musuh biasa (muncul setelah terluka)
	if e.health and e.health.current < e.health.max_health and e.health.max_health < 500.0 and not bool(e.is_boss):
		var bw: float = maxf(float(e.width) + 6.0, 24.0)
		var by := -h - 11.0
		var ratio: float = clampf(e.health.current / e.health.max_health, 0.0, 1.0)
		e.draw_rect(Rect2(-bw * 0.5 - 1, by - 1, bw + 2, 5), Color(0.05, 0.05, 0.08, 0.9))
		e.draw_rect(Rect2(-bw * 0.5, by, bw * ratio, 3), Color("d93d46"))
		e.draw_rect(Rect2(-bw * 0.5, by, bw * ratio, 1), Color("ff7878"))

	# Penanda khusus di atas kepala BOSS (mahkota emas + lencana "BOSS" + panah bawah agar langsung terlihat di keramaian!)
	if bool(e.is_boss):
		draw_boss_marker(e, tid, anim)
	elif bool(e.get("is_dummy")):
		draw_dummy_marker(e, anim)

static func draw_boss_marker(e, tid: String, anim: float) -> void:
	var h: float = float(e.height)
	var bob := roundf(sin(anim * 4.8) * 2.0)
	var extra_y := 12.0 if tid == "duelist" else (8.0 if (int(e.telegraph) > 0 and Settings.attack_cues) else 0.0)
	var cy := -h - 24.0 - extra_y + bob
	var pulse := 0.5 + 0.5 * sin(anim * 7.5)
	var out := Color(0.05, 0.03, 0.07, 0.96)
	var bg := Color(0.24, 0.04, 0.08, 0.94)
	var rim := GOLD.lerp(Color("ff524a"), pulse * 0.45)

	# Pendar merah-emas lembut di belakang lencana
	e.draw_circle(Vector2(0.0, cy - 3.0), 18.0 + pulse * 2.5, Color(0.95, 0.18, 0.16, 0.18 + 0.10 * pulse))

	# Mahkota pixel-art di atas lencana BOSS
	var ky := cy - 12.0
	var crown_pts := PackedVector2Array([
		Vector2(-6, ky + 4), Vector2(-7, ky - 2), Vector2(-3, ky + 1),
		Vector2(0, ky - 4), Vector2(3, ky + 1), Vector2(7, ky - 2), Vector2(6, ky + 4)
	])
	for off in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		var op := PackedVector2Array()
		for pt in crown_pts:
			op.append(pt + off)
		e.draw_colored_polygon(op, out)
	e.draw_colored_polygon(crown_pts, GOLD)
	e.draw_rect(Rect2(-5, ky + 2, 10, 2), Color("d98c24"))
	e.draw_rect(Rect2(-1, ky - 2, 2, 2), RED)
	e.draw_rect(Rect2(-5, ky, 2, 2), RED)
	e.draw_rect(Rect2(3, ky, 2, 2), RED)

	# Lencana pil "BOSS" berbingkai emas
	var pill := Rect2(-18.0, cy - 7.0, 36.0, 11.0)
	e.draw_rect(pill.grow(1.0), out)
	e.draw_rect(pill, bg)
	e.draw_rect(Rect2(pill.position.x, pill.position.y, pill.size.x, 1.5), Color(1.0, 0.42, 0.36, 0.65))
	e.draw_rect(pill, rim, false, 1.0)
	var fnt: Font = ThemeDB.fallback_font
	e.draw_string(fnt, Vector2(-18.0, cy + 1.5) + Vector2(1, 1), "BOSS", HORIZONTAL_ALIGNMENT_CENTER, 36.0, 8, Color(0, 0, 0, 0.95))
	e.draw_string(fnt, Vector2(-18.0, cy + 1.5), "BOSS", HORIZONTAL_ALIGNMENT_CENTER, 36.0, 8, Color("fff3c8"))

	# Panah penunjuk ke bawah tepat di bawah lencana
	var ay := cy + 5.0
	var tri := PackedVector2Array([Vector2(-4, ay), Vector2(4, ay), Vector2(0, ay + 4.5)])
	var tri_out := PackedVector2Array([Vector2(-5.5, ay - 0.5), Vector2(5.5, ay - 0.5), Vector2(0, ay + 6.0)])
	e.draw_colored_polygon(tri_out, out)
	e.draw_colored_polygon(tri, rim)

static func draw_dummy_marker(e, anim: float) -> void:
	var h: float = float(e.height)
	var bob := roundf(sin(anim * 3.2) * 1.2)
	var imm: bool = bool(e.get("dummy_immortal"))
	var out := Color(0.05, 0.04, 0.06, 0.95)
	var wood := Color("7d5232")
	var wood_hi := Color("a87246")
	var straw := Color("e6c25a")

	# Tiang kayu orang-orangan sawah + ikatan jerami di bahu boneka latihan
	e.draw_rect(Rect2(-2.0, -h - 14.0, 4.0, 12.0), out)
	e.draw_rect(Rect2(-1.0, -h - 13.0, 2.0, 10.0), wood)
	# Palang jerami mencuat di kiri & kanan bahu
	e.draw_line(Vector2(-15.0, -h * 0.68), Vector2(-9.0, -h * 0.64), straw, 2.0)
	e.draw_line(Vector2(-14.0, -h * 0.62), Vector2(-9.0, -h * 0.62), Color("c49838"), 1.5)
	e.draw_line(Vector2(15.0, -h * 0.68), Vector2(9.0, -h * 0.64), straw, 2.0)
	e.draw_line(Vector2(14.0, -h * 0.62), Vector2(9.0, -h * 0.62), Color("c49838"), 1.5)

	# Sasaran tembak bullseye merah-putih di atas kepala boneka!
	var ty := -h - 24.0 + bob
	e.draw_circle(Vector2(0.0, ty), 7.5, out)
	e.draw_circle(Vector2(0.0, ty), 6.5, RED)
	e.draw_circle(Vector2(0.0, ty), 4.2, Color("f6f2ec"))
	e.draw_circle(Vector2(0.0, ty), 2.1, RED)

	# Papan kayu kecil "LATIHAN" / "DUMMY" di atas bullseye
	var by := ty - 12.0
	var pill := Rect2(-21.0, by - 4.0, 42.0, 9.0)
	e.draw_rect(pill.grow(1.0), out)
	e.draw_rect(pill, Color(0.16, 0.11, 0.07, 0.94))
	e.draw_rect(Rect2(pill.position.x, pill.position.y, pill.size.x, 1.5), wood_hi)
	e.draw_rect(pill, Color("7fe08a") if imm else GOLD, false, 1.0)
	var fnt: Font = ThemeDB.fallback_font
	var txt := "LATIHAN" if imm else "TARGET"
	e.draw_string(fnt, Vector2(-21.0, by + 3.0) + Vector2(1, 1), txt, HORIZONTAL_ALIGNMENT_CENTER, 42.0, 7, Color(0, 0, 0, 0.9))
	e.draw_string(fnt, Vector2(-21.0, by + 3.0), txt, HORIZONTAL_ALIGNMENT_CENTER, 42.0, 7, Color("a6ffb2") if imm else Color("ffe89e"))
