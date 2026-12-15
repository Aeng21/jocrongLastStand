extends Control
## HUD Tactical Neo-Noir (640x360): panel berbevel tajam, ikon senjata & item pixel-art asli,
## bar nyawa bergaya RE (FINE/CAUTION/DANGER + denyut bahaya rendah), perisai, dash,
## 4-slot loadout cepat, info wave, uang, dan bar boss megah.

const SpriteLib := preload("res://scripts/components/sprite_lib.gd")

const BG := Color(0.045, 0.052, 0.082, 0.88)
const BG_INNER := Color(0.085, 0.098, 0.145, 0.92)
const EDGE := Color(0.28, 0.34, 0.46, 0.95)
const EDGE_HI := Color(0.55, 0.64, 0.80, 0.45)
const GOLD := Color("ffd36b")
const CRIMSON := Color("e63d48")
const CYAN := Color("6ee8ff")

const WEAPON_TEX := {
	"handgun": "res://assets/visuals/weapons/weapon_handgun.png",
	"tmp": "res://assets/visuals/weapons/weapon_tmp.png",
	"shotgun": "res://assets/visuals/weapons/weapon_shotgun.png",
	"sniper": "res://assets/visuals/weapons/weapon_sniper.png",
}

const ITEM_TEX := {
	"heal": "res://assets/visuals/items/pickup_heal.png",
	"frag": "res://assets/visuals/items/pickup_frag.png",
	"flash": "res://assets/visuals/items/pickup_flash.png",
}

const FURY_ICON_TEX := "res://assets/visuals/effects/fury/fury_blade.png"

const SHORT_NAME := {
	"handgun": "HG", "tmp": "TMP", "shotgun": "SG", "sniper": "SNP",
}

var player
var waves
var boss
var _font: Font
var _last_endless_score := -1
var _score_pop := 0.0
var _score_delta := 0

func _ready() -> void:
	_font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if Progress.mode == "endless":
		var sc: int = Progress.endless_score
		if _last_endless_score >= 0 and sc > _last_endless_score:
			_score_delta = sc - _last_endless_score
			_score_pop = 1.0
		_last_endless_score = sc
		if _score_pop > 0.0:
			_score_pop = maxf(0.0, _score_pop - delta * 2.2)
	queue_redraw()

# ---------- helper gambar ----------
func _text(pos: Vector2, s: String, size: int, col := Color.WHITE, width := -1.0,
		align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(_font, pos + Vector2(1, 1), s, align, width, size, Color(0, 0, 0, 0.92))
	draw_string(_font, pos, s, align, width, size, col)

func _panel(r: Rect2, accent := Color(0, 0, 0, 0)) -> void:
	# Bayangan lembut + badan kaca gelap + highlight tepi atas + sudut paku
	draw_rect(Rect2(r.position + Vector2(1, 2), r.size), Color(0, 0, 0, 0.42))
	draw_rect(r, BG)
	draw_rect(Rect2(r.position.x + 1, r.position.y + 1, r.size.x - 2, 1), EDGE_HI)
	draw_rect(r, EDGE, false, 1.0)
	if accent.a > 0.0:
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 2), accent)
	# Aksen sudut kecil
	draw_rect(Rect2(r.position.x, r.position.y, 2, 2), Color(0.75, 0.82, 0.95, 0.6))
	draw_rect(Rect2(r.end.x - 2, r.position.y, 2, 2), Color(0.75, 0.82, 0.95, 0.6))

func _bar(r: Rect2, ratio: float, col: Color, back := Color(0.08, 0.09, 0.12)) -> void:
	draw_rect(r, back)
	var w := r.size.x * clampf(ratio, 0.0, 1.0)
	if w > 0.5:
		draw_rect(Rect2(r.position, Vector2(w, r.size.y)), col)
		if r.size.y >= 4.0:
			draw_rect(Rect2(r.position, Vector2(w, 2.0)), col.lightened(0.38))
			draw_rect(Rect2(r.position.x, r.end.y - 1.0, w, 1.0), col.darkened(0.32))

func _draw() -> void:
	if player == null or not is_instance_valid(player):
		return
	_draw_low_hp_pulse()
	_draw_fury_vignette()
	_draw_vitals()
	_draw_fury()
	_draw_wave()
	_draw_money()
	_draw_boss()
	_draw_weapon()
	_draw_items()
	_draw_extras()
	_draw_weapon_wheel()

## Ikon perk pixel-art di bawah panel HP/Murka, skor & hitung mundur Endless, dan kotak ikon bazoka.
func _draw_extras() -> void:
	var base_y := 74.0 if player.get("fury") != null else 58.0
	for i in Progress.perks.size():
		var id := String(Progress.perks[i])
		var col_i := i % 8
		var row_i := i / 8
		var r := Rect2(6.0 + float(col_i) * 17.0, base_y + float(row_i) * 17.0, 15.0, 15.0)
		draw_rect(Rect2(r.position + Vector2(1, 1), r.size), Color(0, 0, 0, 0.48))
		draw_rect(r, Color(0.06, 0.072, 0.112, 0.94))
		draw_rect(r, Color(0.95, 0.78, 0.38, 0.85), false, 1.0)
		var ptex := SpriteLib.get_tex("res://assets/visuals/ui/perks/%s.png" % id)
		if ptex != null:
			draw_texture_rect(ptex, Rect2(r.position + Vector2(1, 1), Vector2(13, 13)), false, Color.WHITE)
		else:
			var nm := String(GameConfig.PERKS[id].name)
			_text(r.position + Vector2(3, 11), nm.substr(0, 1), 9, GOLD)
	if Progress.mode == "endless" and waves != null:
		var pop := _score_pop
		var accent_e := Color("ff9340").lerp(GOLD, pop)
		var sr := Rect2(508, 30, 126, 22)
		_panel(sr, accent_e)
		if pop > 0.01:
			draw_rect(sr.grow(-1.0), Color(1.0, 0.78, 0.28, 0.24 * pop))
		# Ikon infinity mini di kiri panel skor
		draw_rect(Rect2(513, 38, 4, 5), accent_e, false, 1.0)
		draw_rect(Rect2(517, 38, 4, 5), accent_e, false, 1.0)
		_text(Vector2(525, 44), "SKOR", 7, Color("c4a882"))
		var sc_sz := 12 if pop > 0.35 else 10
		var sc_col := Color("fff4c4") if pop > 0.2 else Color("ffb870")
		_text(Vector2(548, 45 - pop * 1.5), "%d" % Progress.endless_score, sc_sz, sc_col, 82.0, HORIZONTAL_ALIGNMENT_RIGHT)
		if pop > 0.05 and _score_delta > 0:
			_text(Vector2(508, 62 - (1.0 - pop) * 6.0), "+%d" % _score_delta, 8, Color(GOLD.r, GOLD.g, GOLD.b, pop), 122.0, HORIZONTAL_ALIGNMENT_RIGHT)
		var cd: float = waves.endless_countdown()
		if cd >= 0.0 and not Progress.perk_pending:
			var max_cd := maxf(float(GameConfig.ENDLESS.intermission), 1.0)
			var urgent := cd <= 3.0
			var c_col := CRIMSON if urgent else Color("ff9340")
			var cr := Rect2(220, 40, 200, 18)
			_panel(cr, c_col)
			var blink := 0.72 + 0.28 * sin(Time.get_ticks_msec() / (120.0 if urgent else 260.0))
			_text(Vector2(cr.position.x, cr.position.y + 11.5), "WAVE BERIKUTNYA: %d DTK" % int(ceil(cd)), 8, Color(c_col.lightened(0.35), blink), cr.size.x, HORIZONTAL_ALIGNMENT_CENTER)
			var bar_r := Rect2(cr.position.x + 6.0, cr.end.y - 4.0, cr.size.x - 12.0, 2.0)
			draw_rect(bar_r, Color(0.10, 0.06, 0.05))
			draw_rect(Rect2(bar_r.position, Vector2(bar_r.size.x * clampf(cd / max_cd, 0.0, 1.0), bar_r.size.y)), c_col)
	if Progress.has_bazooka():
		var bz = player.get("bazooka")
		var aiming_bz: bool = bz != null and bool(bz.aiming)
		var cd_bz: float = float(bz.cooldown) if bz != null else 0.0
		var br := Rect2(150, 316, 60, 38)
		var acc := CRIMSON if (aiming_bz and bz.ready_to_fire()) else (GOLD if aiming_bz else Color("8fd13a"))
		_panel(br, acc)
		if aiming_bz:
			draw_rect(br.grow(-1.0), Color(acc.r, acc.g, acc.b, 0.16))
		var btex := SpriteLib.get_tex("res://assets/visuals/weapons/bazooka.png")
		var btint := Color(0.55, 0.58, 0.62, 0.78) if cd_bz > 0.05 else Color.WHITE
		if btex != null:
			draw_texture_rect(btex, Rect2(br.position.x + 8.0, br.position.y + 6.0, 44.0, 16.5), false, btint)
		else:
			_text(Vector2(154, 332), "BAZOKA", 8, Color("b8f070"))
		var key := _short_key(Settings.action_text("bazooka") if InputMap.has_action("bazooka") else "G")
		var cnt_txt := ("%.1fs" % cd_bz) if cd_bz > 0.05 else ("∞ [%s]" % key if Progress.bazooka_unlimited() else "x%d [%s]" % [Progress.bazooka, key])
		var cnt_col := Color("ff9e5a") if cd_bz > 0.05 else (Color("d8ff8a") if aiming_bz else Color.WHITE)
		_text(Vector2(br.position.x, br.end.y - 4.0), cnt_txt, 8, cnt_col, br.size.x, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_low_hp_pulse() -> void:
	var pct: float = player.health.current / maxf(player.health.max_health, 1.0)
	if pct > 0.25 or player.health.dead:
		return
	var pulse := 0.10 + 0.12 * absf(sin(Time.get_ticks_msec() / 220.0))
	var c := Color(0.85, 0.08, 0.12, pulse)
	draw_rect(Rect2(0, 0, 640, 14), c)
	draw_rect(Rect2(0, 346, 640, 14), c)
	draw_rect(Rect2(0, 14, 14, 332), c)
	draw_rect(Rect2(626, 14, 14, 332), c)

func _draw_fury_vignette() -> void:
	var f = player.get("fury")
	if f == null or not f.is_on() or player.health.dead:
		return
	var ms := Time.get_ticks_msec() / 1000.0
	var low_warn: bool = f.is_active() and float(f.time_left) < 2.0 and not (Progress.dev_mode and Progress.dev_fury)
	var pulse := 0.5 + 0.5 * sin(ms * (18.0 if low_warn else 6.5))
	var alpha := (0.04 + 0.14 * pulse) if low_warn else (0.10 + 0.06 * pulse)
	var c_out := Color(0.85, 0.10, 0.08, alpha)
	var c_in := Color(1.0, 0.36, 0.12, alpha * 0.45)
	# Lapisan vignette tepi layar tipis bergaya piksel (tidak menutupi HUD)
	draw_rect(Rect2(0, 0, 640, 8), c_out)
	draw_rect(Rect2(0, 352, 640, 8), c_out)
	draw_rect(Rect2(0, 8, 8, 344), c_out)
	draw_rect(Rect2(632, 8, 8, 344), c_out)
	draw_rect(Rect2(8, 8, 624, 5), c_in)
	draw_rect(Rect2(8, 347, 624, 5), c_in)
	draw_rect(Rect2(8, 13, 5, 334), c_in)
	draw_rect(Rect2(627, 13, 5, 334), c_in)

# ---------- nyawa, perisai, dash ----------
func _draw_vitals() -> void:
	var pct: float = clampf(player.health.current / maxf(player.health.max_health, 1.0), 0.0, 1.0)
	var hc := Color("45d174") if pct > 0.5 else (Color("f0bf3c") if pct > 0.25 else CRIMSON)
	var cond := "FINE" if pct > 0.5 else ("CAUTION" if pct > 0.25 else "DANGER")
	_panel(Rect2(6, 6, 174, 48), hc)
	# Ikon palang medis
	draw_rect(Rect2(12, 16, 9, 3), CRIMSON)
	draw_rect(Rect2(15, 13, 3, 9), CRIMSON)
	# Bar HP bersegmen
	var bar := Rect2(26, 13, 114, 10)
	_bar(bar, pct, hc, Color(0.14, 0.04, 0.05))
	for i in range(1, 10):
		draw_rect(Rect2(bar.position.x + bar.size.x * i / 10.0 - 0.5, bar.position.y, 1, bar.size.y), Color(0, 0, 0, 0.35))
	draw_rect(bar, Color(0.35, 0.42, 0.54, 0.85), false, 1.0)
	_text(Vector2(144, 21), "%d%%" % int(round(pct * 100.0)), 10, hc.lightened(0.28))
	_text(Vector2(144, 31), cond, 6, hc)

	# Bar Perisai
	var locked: bool = player.shield_lock > 0.0
	var sc := Color("f07a4a") if locked else Color("5aa8f5")
	draw_colored_polygon(PackedVector2Array([
		Vector2(12, 28), Vector2(20, 28), Vector2(20, 33), Vector2(16, 37), Vector2(12, 33)
	]), sc)
	var sbar := Rect2(26, 29, 114, 6)
	_bar(sbar, player.shield_ratio(), sc, Color(0.05, 0.08, 0.14))
	draw_rect(sbar, Color(0.26, 0.35, 0.48, 0.7), false, 1.0)
	if locked and int(Time.get_ticks_msec() / 180) % 2 == 0:
		_text(Vector2(144, 38), "PECAH", 6, Color("ff8060"))
	elif not locked and player.has_method("perfect_ready"):
		# Penanda blok sempurna: terang = angkat perisai sekarang bisa SEMPURNA; redup = belum siap (habis spam/meleset)
		var pr: bool = player.perfect_ready()
		var pulse := 0.75 + 0.25 * sin(float(Time.get_ticks_msec()) / 140.0)
		var pc := Color(0.50, 0.88, 1.0, pulse) if pr else Color(0.36, 0.42, 0.52, 0.7)
		var cx := 147.0
		draw_colored_polygon(PackedVector2Array([Vector2(cx, 32), Vector2(cx + 3, 35), Vector2(cx, 38), Vector2(cx - 3, 35)]), pc)
		_text(Vector2(152, 38), "PARRY", 6, pc)
		if pr:
			draw_rect(Rect2(sbar.position.x, sbar.position.y, sbar.size.x, 1), Color(0.75, 0.95, 1.0, 0.55 * pulse))

	# Bar Dash
	var ready: float = 1.0 - player.dash_cooldown_ratio()
	var dc := CYAN if ready >= 1.0 else Color("4a6b7a")
	draw_colored_polygon(PackedVector2Array([Vector2(12, 41), Vector2(16, 44), Vector2(12, 47)]), dc)
	draw_colored_polygon(PackedVector2Array([Vector2(16, 41), Vector2(20, 44), Vector2(16, 47)]), dc)
	var dbar := Rect2(26, 42, 114, 5)
	_bar(dbar, ready, dc, Color(0.05, 0.09, 0.12))
	draw_rect(dbar, Color(0.24, 0.34, 0.44, 0.65), false, 1.0)
	_text(Vector2(144, 47), "READY" if ready >= 1.0 else "...", 6, dc)

# ---------- bar Mode Murka (ulti) ----------
func _draw_fury() -> void:
	var f = player.get("fury")
	if f == null:
		return
	var ms := Time.get_ticks_msec()
	var t_sec := float(ms) / 1000.0
	var full: bool = f.is_full() and f.state == "idle"
	var ready: bool = f.can_activate()   # bisa dinyalakan (>= batas minimal, jeda selesai)
	var on: bool = f.is_on()
	var exh: bool = f.is_exhausted()
	var low_warn: bool = f.is_active() and float(f.time_left) < 2.0 and not (Progress.dev_mode and Progress.dev_fury)
	var col := Color("ff4824") if on else (Color("ff3a2a") if ready else (Color("6f7682") if exh else Color("c8402e")))
	if low_warn and int(ms / 110) % 2 == 0:
		col = Color("ff9e44")
	var panel_r := Rect2(6, 57, 132, 15)
	_panel(panel_r, col)
	if full:
		var glow_a := 0.14 + 0.12 * sin(t_sec * 8.0)
		draw_rect(panel_r.grow(-1.0), Color(1.0, 0.42, 0.14, glow_a))

	# Ikon pedang Mode Murka asli (fury_blade.png, rasio persis 2:1)
	var itex := SpriteLib.get_tex(FURY_ICON_TEX)
	if itex != null:
		var itint := Color(0.55, 0.58, 0.64) if exh else (Color(1.12, 1.04, 0.96) if (full or on) else Color.WHITE)
		draw_texture_rect(itex, Rect2(8, 59, 24, 12), false, itint)
	else:
		draw_line(Vector2(11, 61), Vector2(19, 69), Color("c9ced6"), 2.0)
		draw_line(Vector2(19, 61), Vector2(11, 69), Color("c9ced6"), 2.0)

	var bar := Rect2(35, 61, 65, 7)
	var back_col := Color(0.08, 0.08, 0.10) if exh else Color(0.14, 0.04, 0.04)
	_bar(bar, f.ratio(), col, back_col)
	# Garis batas minimal untuk menyalakan
	var min_x: float = bar.position.x + bar.size.x * float(GameConfig.FURY.min_activate) / float(GameConfig.FURY.max)
	draw_rect(Rect2(min_x, bar.position.y - 1.0, 1.0, bar.size.y + 2.0), Color(1.0, 0.85, 0.55, 0.75))

	# Bayangan sisa kapasitas wave_room() saat mengisi
	if f.state == "idle" and not full:
		var room: float = f.wave_room() / float(GameConfig.FURY.max)
		var x0: float = bar.position.x + bar.size.x * f.ratio()
		var w: float = minf(bar.size.x * room, bar.end.x - x0)
		if w > 0.5:
			draw_rect(Rect2(x0, bar.position.y + 2, w, bar.size.y - 4), Color(1.0, 0.35, 0.2, 0.24))

	# Kilau bara mengalir di dalam bar saat penuh atau aktif!
	if full or on:
		var fill_w: float = bar.size.x * float(f.ratio())
		if fill_w > 6.0:
			var sx := bar.position.x + fmod(t_sec * 64.0, maxf(fill_w - 4.0, 1.0))
			var sw := minf(10.0, bar.position.x + fill_w - sx)
			draw_rect(Rect2(sx, bar.position.y + 1.0, sw, bar.size.y - 2.0), Color(1.0, 0.88, 0.45, 0.55))

	if full and int(ms / 180) % 2 == 0:
		draw_rect(bar.grow(1.0), Color(1.0, 0.78, 0.32, 0.95), false, 1.0)
	elif on:
		draw_rect(bar, Color(1.0, 0.65, 0.28, 0.9), false, 1.0)
	else:
		draw_rect(bar, Color(0.45, 0.28, 0.28, 0.8) if not exh else Color(0.32, 0.34, 0.40, 0.8), false, 1.0)

	var label := "%d%%" % int(f.ratio() * 100.0)
	var lcol := col.lightened(0.35)
	if full:
		label = "[%s]" % Settings.action_text("ulti")
		lcol = GOLD if int(ms / 220) % 2 == 0 else Color("ff9e5a")
	elif ready:
		lcol = GOLD
	elif on:
		label = "MURKA" if (Progress.dev_mode and Progress.dev_fury) else ("%.1fs" % maxf(float(f.time_left), 0.0))
		lcol = GOLD if not low_warn else (Color("ff5a4a") if int(ms / 110) % 2 == 0 else GOLD)
	elif exh:
		label = "LELAH"
		lcol = Color("a2a8b4")
	_text(Vector2(103, 68), label, 7, lcol)

# ---------- wave ----------
func _draw_wave() -> void:
	if waves == null:
		return
	if Progress.mode == "tutorial":
		_panel(Rect2(206, 6, 228, 30), CYAN)
		_text(Vector2(206, 24), "TUTORIAL", 12, CYAN, 228.0, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var is_inter: bool = waves.phase == "intermission"
	# Nama wave tetap di wave lama selama jeda, lalu LANGSUNG berganti ke wave baru begitu tirai transisi
	# dibuka & Jocrong mulai berjalan masuk dari sisi kiri (tanpa menunggu animasi jalan selesai).
	var enter_w: int = int(waves.host.get("entering_wave")) if (waves.host != null and waves.host.get("entering_wave") != null) else 0
	var entering := is_inter and enter_w > 0
	var shown_w: int = enter_w if entering else maxi(int(waves.wave), 1)
	var is_boss_now: bool = (not is_inter or entering) and waves.is_boss_wave(shown_w)
	var accent := CRIMSON if is_boss_now else GOLD
	_panel(Rect2(206, 6, 228, 30), accent)
	if is_inter:
		var title := "BOSS FINAL" if waves.is_final_wave(shown_w) else ("%s %d" % ["BOSS WAVE" if is_boss_now else "WAVE", shown_w])
		_text(Vector2(206, 20), title, 12, Color("ff8085") if is_boss_now else Color.WHITE, 228.0, HORIZONTAL_ALIGNMENT_CENTER)
		var blink := 0.68 + 0.32 * sin(Time.get_ticks_msec() / 220.0)
		var prompt_txt := "Tekan [%s] untuk mulai" % Settings.action_text("next_wave")
		if entering:
			prompt_txt = "Bersiap menghadapi musuh..."
		elif Progress.mode == "campaign":
			prompt_txt = "Bersiap menghadapi musuh..." if (waves.wave <= 0 and Progress.start_wave <= 1) else "Jalan ke kanan layar → untuk lanjut"
		_text(Vector2(206, 32), prompt_txt, 8, Color(GOLD, blink), 228.0, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var fight_title := "BOSS FINAL" if waves.is_final_wave(shown_w) else ("%s %d" % ["BOSS WAVE" if is_boss_now else "WAVE", shown_w])
		_text(Vector2(206, 20), fight_title, 12, Color("ff8085") if is_boss_now else Color.WHITE, 228.0, HORIZONTAL_ALIGNMENT_CENTER)
		_text(Vector2(206, 32), "Sisa musuh: %d" % waves.remaining(), 8, Color("a6b4c8"), 228.0, HORIZONTAL_ALIGNMENT_CENTER)

# ---------- uang ----------
func _draw_money() -> void:
	_panel(Rect2(508, 6, 126, 22), GOLD)
	var ctex := SpriteLib.get_tex("res://assets/visuals/items/pickup_cash.png")
	if ctex != null:
		draw_texture_rect(ctex, Rect2(511, 10, 18, 13), false, Color.WHITE)
	else:
		draw_circle(Vector2(520, 17), 4.5, GOLD)
	_text(Vector2(533, 21), Progress.rp(Progress.money), 10, GOLD, 98.0, HORIZONTAL_ALIGNMENT_RIGHT)

# ---------- boss ----------
func _draw_boss() -> void:
	if boss == null or not is_instance_valid(boss) or boss.dead:
		return
	_panel(Rect2(142, 41, 356, 26), CRIMSON)
	_text(Vector2(150, 53), String(boss.boss_name).to_upper(), 10, Color("ff9fa4"))
	_text(Vector2(142, 53), "FASE %d / %d" % [boss.phase, boss.max_phase], 8, GOLD, 348.0, HORIZONTAL_ALIGNMENT_RIGHT)
	var r := Rect2(150, 57, 340, 7)
	_bar(r, float(boss.health.current) / maxf(float(boss.health.max_health), 1.0), Color("de333e"), Color(0.16, 0.04, 0.05))
	for i in range(1, int(boss.max_phase)):
		var tx: float = r.position.x + r.size.x * (1.0 - float(i) / float(boss.max_phase))
		draw_rect(Rect2(tx - 1, r.position.y - 1, 2, r.size.y + 2), Color(1.0, 0.92, 0.65, 0.85))
	draw_rect(r, Color(0.55, 0.32, 0.38, 0.9), false, 1.0)
	# Penunjuk arah tepi layar bila boss berada di luar kamera (arena lebar 1280px)
	var cam := get_viewport().get_camera_2d()
	if cam != null:
		var cam_c: Vector2 = cam.get_screen_center_position()
		var sx: float = boss.global_position.x - (cam_c.x - 320.0)
		var sy: float = clampf(boss.global_position.y - float(boss.height) * 0.5 - (cam_c.y - 180.0), 82.0, 290.0)
		if sx < 10.0 or sx > 630.0:
			var left_side := sx < 10.0
			var pulse := 0.65 + 0.35 * sin(Time.get_ticks_msec() / 160.0)
			var bx := 8.0 if left_side else 578.0
			var br := Rect2(bx, sy - 9.0, 54.0, 18.0)
			draw_rect(br.grow(1.0), Color(0.05, 0.03, 0.06, 0.95))
			draw_rect(br, Color(0.24, 0.04, 0.08, 0.92))
			draw_rect(br, Color(GOLD.r, GOLD.g, GOLD.b, pulse), false, 1.0)
			var txt := "< BOSS" if left_side else "BOSS >"
			_text(Vector2(br.position.x, br.position.y + 12.5), txt, 9, Color("fff3c8"), br.size.x, HORIZONTAL_ALIGNMENT_CENTER)

# ---------- senjata & slot cepat (kompak, sejajar lantai FLOOR_Y=320 & panel item kiri) ----------
func _draw_weapon() -> void:
	var f = player.get("fury")
	if f != null and f.is_on():
		_draw_fury_skills_panel(f)
		return
	var w = player.weapons
	if w.ids.is_empty():
		return
	var id: String = w.current_id()
	var mag: int = w.mag()
	var mag_size: int = int(w.cur.get("mag_size", 12))
	var delay_r: float = float(w.shot_delay_ratio()) if w.has_method("shot_delay_ratio") else 0.0

	# Panel tunggal kompak tepat di y=316..354 (tinggi 38px, sejajar panel item kiri & lantai!)
	var accent := CYAN if w.reloading else ((CYAN if id == "sniper" else GOLD) if delay_r > 0.01 else GOLD)
	_panel(Rect2(464, 316, 170, 38), accent)

	# Baris atas (y=318..328): nama senjata + 4 pil slot kecil (urut 1 2 3 4; posisi senjata ikut tombol yang di-bind)
	_text(Vector2(470, 326), String(w.weapon_name()).to_upper(), 7, Color("c4d0e2"))
	var pills := _weapon_pills()
	for i in pills.size():
		var p: Dictionary = pills[i]
		var active: bool = String(p.sid) == id
		var sr := Rect2(534 + i * 24, 319, 22, 9)
		draw_rect(sr, Color(0.18, 0.21, 0.30, 0.95) if active else Color(0.06, 0.07, 0.11, 0.85))
		draw_rect(sr, GOLD if active else Color(0.24, 0.29, 0.38, 0.8), false, 1.0)
		_text(Vector2(sr.position.x, sr.position.y + 8), String(p.lbl), 7, GOLD if active else Color("7e8a9e"), sr.size.x, HORIZONTAL_ALIGNMENT_CENTER)

	# Kotak pajangan senjata pixel-art kompak di kiri bawah panel
	var box := Rect2(469, 330, 54, 21)
	draw_rect(box, BG_INNER)
	draw_rect(box, Color(0.30, 0.36, 0.48, 0.78), false, 1.0)
	var wtex := SpriteLib.get_tex(WEAPON_TEX.get(id, WEAPON_TEX["handgun"]))
	if wtex != null:
		var sz := wtex.get_size()
		var sc := minf(48.0 / maxf(sz.x, 1.0), 17.0 / maxf(sz.y, 1.0))
		var dw := sz.x * sc
		var dh := sz.y * sc
		draw_texture_rect(wtex, Rect2(box.get_center() - Vector2(dw * 0.5, dh * 0.5), Vector2(dw, dh)), false, Color.WHITE)

	# Counter magasin & cadangan kompak
	var sultan := Progress.has_mutator("sultan_arsenal")
	var no_rel := sultan and bool(Progress.mutator_cfg().sultan_no_reload)
	var low: bool = (not no_rel) and mag <= maxi(1, int(mag_size * 0.25))
	var mc := GOLD if no_rel else (Color("ff626a") if low else Color.WHITE)
	_text(Vector2(529, 344), "∞" if no_rel else ("%d" % mag), 15, mc)
	_text(Vector2(560, 344), "/ ∞" if sultan else ("/ %d" % w.reserve()), 9, GOLD if sultan else Color("9aa8bd"))
	if delay_r > 0.01 and not w.reloading:
		var dtxt := "KOKANG" if id == "sniper" else "POMPA"
		_text(Vector2(592, 343), dtxt, 6, CYAN if id == "sniper" else GOLD)

	# Indikator butir peluru tipis di bawah counter
	var pw: float = minf(4.0, 98.0 / float(maxi(mag_size, 1)))
	var bullet_col := CYAN if id == "sniper" else GOLD
	for i in mag_size:
		var col := bullet_col if i < mag else Color(0.18, 0.20, 0.26)
		draw_rect(Rect2(529 + i * pw, 347, maxf(pw - 1.0, 1.0), 4), col)

	# Bar progress reload / jeda kokang menempel rapi di sisi paling bawah panel
	if w.reloading:
		var rr := Rect2(469, 351, 160, 2)
		draw_rect(rr, Color(0.08, 0.1, 0.14))
		draw_rect(Rect2(rr.position, Vector2(rr.size.x * float(w.reload_ratio()), rr.size.y)), CYAN)
	elif delay_r > 0.01:
		var dr := Rect2(469, 351, 160, 2)
		draw_rect(dr, Color(0.08, 0.1, 0.14))
		draw_rect(Rect2(dr.position, Vector2(dr.size.x * (1.0 - delay_r), dr.size.y)), CYAN if id == "sniper" else GOLD)

## Panel cooldown skill Mode Murka (Tarik Rantai & Putaran 360°) menggantikan panel senjata api selama Murka aktif.
func _draw_fury_skills_panel(f) -> void:
	_panel(Rect2(464, 316, 170, 38), Color("ff5a2a"))
	_text(Vector2(470, 326), "SKILL MURKA", 7, GOLD)
	var k_l := _short_key(Settings.action_text("shoot"))
	var k_r := _short_key(Settings.action_text("block"))
	_text(Vector2(540, 326), "[%s] TEBAS" % k_l, 6, Color("c4d0e2"))

	var c_r := float(f.chain_cd_ratio()) if f.has_method("chain_cd_ratio") else 0.0
	var c_left := float(f.chain_cd_left()) if f.has_method("chain_cd_left") else 0.0
	var s_r := float(f.spin_cd_ratio()) if f.has_method("spin_cd_ratio") else 0.0
	var s_left := float(f.spin_cd_left()) if f.has_method("spin_cd_left") else 0.0

	# Baris 1: Tarik Rantai (tombol perisai, bawaan klik kanan)
	var c_ready := c_r <= 0.01
	_text(Vector2(470, 338), "[%s] RANTAI" % k_r, 6, GOLD if c_ready else Color("8a96aa"))
	var cb := Rect2(534, 333, 62, 5)
	_bar(cb, 1.0 - c_r, Color("ffb24a") if c_ready else Color("9e5a24"), Color(0.12, 0.06, 0.04))
	draw_rect(cb, GOLD if c_ready else Color(0.36, 0.24, 0.18, 0.8), false, 1.0)
	_text(Vector2(599, 338), "SIAP" if c_ready else ("%.1fs" % c_left), 6, GOLD if c_ready else Color("ff9e5a"))

	# Baris 2: Putaran 360° (tembak + perisai)
	var s_ready := s_r <= 0.01
	var k_both := "L+R" if (k_l == "LMB" and k_r == "RMB") else "%s+%s" % [k_l, k_r]
	_text(Vector2(470, 349), "[%s] PUTAR" % k_both, 6, Color("ff7a4a") if s_ready else Color("8a96aa"))
	var sb := Rect2(534, 344, 62, 5)
	_bar(sb, 1.0 - s_r, Color("ff5a3a") if s_ready else Color("8a2e24"), Color(0.12, 0.04, 0.04))
	draw_rect(sb, Color("ff7a4a") if s_ready else Color(0.36, 0.20, 0.20, 0.8), false, 1.0)
	_text(Vector2(599, 349), "SIAP" if s_ready else ("%.1fs" % s_left), 6, Color("ff9e5a") if s_ready else Color("c97060"))

# ---------- item belt ----------
func _slot(x: float, kind: String, count: int, selected: bool) -> void:
	var r := Rect2(x, 322, 42, 28)
	draw_rect(r, Color(0.13, 0.16, 0.23, 0.96) if selected else Color(0.06, 0.07, 0.11, 0.88))
	draw_rect(r, GOLD if selected else Color(0.25, 0.30, 0.40, 0.88), false, 1.0)
	if selected:
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 2), GOLD)
	var tex := SpriteLib.get_tex(ITEM_TEX.get(kind, ""))
	var tint := Color.WHITE if (count > 0 and selected) else (Color(0.85, 0.88, 0.95, 0.85) if count > 0 else Color(0.45, 0.45, 0.5, 0.55))
	if tex != null:
		draw_texture_rect(tex, Rect2(x + 4, 327, 18, 18), false, tint)
	var cc := Color("ff6a6a") if count <= 0 else (GOLD if selected else Color("e0e8f5"))
	_text(Vector2(x + 25, 344), "%d" % count, 12, cc)

func _draw_items() -> void:
	var inv = player.inventory
	_panel(Rect2(6, 316, 140, 38), Color(0.42, 0.52, 0.68, 0.65))
	var sel: String = player.grenade_type
	var other: String = "flash" if sel == "frag" else "frag"
	_slot(10, "heal", inv.count("heal"), false)
	_slot(55, sel, inv.count(sel), true)
	_slot(100, other, inv.count(other), false)

# ---------- roda pilih senjata 4 arah (tahan Spasi + geser mouse) ----------
func _draw_weapon_wheel() -> void:
	if not bool(player.get("weapon_wheel_open")):
		return
	var w = player.weapons
	if w == null or w.ids.is_empty():
		return
	var center: Vector2 = player.weapon_wheel_origin
	var pop := clampf(float(player.weapon_wheel_t) / 0.075, 0.35, 1.0)
	var ease_pop := 1.0 - pow(1.0 - pop, 2.0)
	var active_dir: int = int(player.weapon_wheel_dir)
	var cur_id: String = w.current_id()
	var drag: Vector2 = player.weapon_wheel_drag

	# Halo gelap lembut di sekitar roda agar jelas di tengah hujan/pertempuran
	draw_circle(center, 96.0 * ease_pop, Color(0.02, 0.03, 0.06, 0.42 * ease_pop))
	draw_arc(center, 46.0 * ease_pop, 0.0, TAU, 36, Color(0.32, 0.40, 0.56, 0.38 * ease_pop), 1.0)

	# 4 arah sesuai Settings.slots: 0=Atas, 1=Bawah, 2=Kanan, 3=Kiri
	var offsets: Array[Vector2] = [
		Vector2(0.0, -50.0),
		Vector2(0.0, 50.0),
		Vector2(74.0, 0.0),
		Vector2(-74.0, 0.0),
	]
	var dir_names: Array[String] = ["^ ATAS", "v BAWAH", "> KANAN", "< KIRI"]
	var card_size := Vector2(78.0, 34.0)

	# Garis konektor dari pusat ke tiap kartu
	for i in 4:
		var pos := center + offsets[i] * ease_pop
		var wid: String = String(Settings.slots[i]) if i < Settings.slots.size() else ""
		var is_drag := (i == active_dir)
		var is_cur := (wid == cur_id)
		var lcol := Color(GOLD, 0.90) if is_drag else (Color(CYAN, 0.55) if is_cur else Color(0.32, 0.38, 0.52, 0.42))
		draw_line(center, pos, lcol, 2.0 if is_drag else 1.0)

	# Kartu senjata pada 4 arah
	for i in 4:
		if i >= Settings.slots.size():
			continue
		var wid := String(Settings.slots[i])
		var pos := center + offsets[i] * ease_pop
		var r := Rect2(pos - card_size * 0.5, card_size)
		var is_drag := (i == active_dir)
		var is_cur := (wid == cur_id)
		var bg_col := Color(0.18, 0.15, 0.09, 0.96) if is_drag else (Color(0.08, 0.13, 0.19, 0.94) if is_cur else Color(0.045, 0.055, 0.09, 0.90))
		var bd_col := GOLD if is_drag else (CYAN if is_cur else EDGE)

		# Bayangan & kotak kartu
		draw_rect(Rect2(r.position + Vector2(1, 2), r.size), Color(0, 0, 0, 0.50 * ease_pop))
		draw_rect(r, bg_col)
		draw_rect(r, bd_col, false, 2.0 if is_drag else 1.0)
		if is_drag or is_cur:
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 2), bd_col)

		# Baris atas: label arah + info amunisi
		var mag_v: int = int(w.mags.get(wid, 0))
		var res_v: int = int(w.reserves.get(wid, 0))
		var sultan_w := Progress.has_mutator("sultan_arsenal")
		var no_rel_w := sultan_w and bool(Progress.mutator_cfg().sultan_no_reload)
		var empty := (not sultan_w) and (mag_v <= 0 and res_v <= 0)
		_text(Vector2(r.position.x + 4, r.position.y + 9), dir_names[i], 6, GOLD if is_drag else Color("a8b8d0"))
		var ammo_col := Color("ff626a") if empty else (GOLD if sultan_w else (Color.WHITE if is_drag else Color("9cb0c8")))
		var ammo_txt := "∞" if no_rel_w else (("%d/∞" % mag_v) if sultan_w else ("%d/%d" % [mag_v, res_v]))
		_text(Vector2(r.position.x, r.position.y + 9), ammo_txt, 6, ammo_col, r.size.x - 4.0, HORIZONTAL_ALIGNMENT_RIGHT)

		# Ikon pixel-art senjata
		var wtex := SpriteLib.get_tex(WEAPON_TEX.get(wid, WEAPON_TEX["handgun"]))
		if wtex != null:
			var sz := wtex.get_size()
			var sc := minf(40.0 / maxf(sz.x, 1.0), 13.0 / maxf(sz.y, 1.0))
			var dw := sz.x * sc
			var dh := sz.y * sc
			var ic := Vector2(r.position.x + r.size.x * 0.5, r.position.y + 18.0)
			var tint := Color(0.55, 0.55, 0.62, 0.85) if empty else Color.WHITE
			draw_texture_rect(wtex, Rect2(ic - Vector2(dw * 0.5, dh * 0.5), Vector2(dw, dh)), false, tint)

		# Nama senjata di bawah kartu
		var wname := String(GameConfig.WEAPONS[wid].name).to_upper() if GameConfig.WEAPONS.has(wid) else wid.to_upper()
		_text(Vector2(r.position.x, r.end.y - 3), wname, 6, GOLD if is_drag else (CYAN if is_cur else Color("dce4f2")), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)

	# Lingkaran pusat + penunjuk arah pada tepi cincin (tidak menutupi teks pusat)
	var hub_r := 19.0 * ease_pop
	draw_circle(center, hub_r, Color(0.04, 0.05, 0.08, 0.94))
	draw_arc(center, hub_r, 0.0, TAU, 28, GOLD if active_dir >= 0 else EDGE, 1.5)
	if drag.length() > 3.0:
		var ddir := drag.normalized()
		var tip := center + ddir * (hub_r + 3.0)
		var base := center + ddir * (hub_r - 3.0)
		var perp := Vector2(-ddir.y, ddir.x) * 3.5
		draw_colored_polygon(PackedVector2Array([tip, base + perp, base - perp]), GOLD if active_dir >= 0 else CYAN)
	var hub_lbl := String(SHORT_NAME.get(cur_id, cur_id.to_upper())) if active_dir >= 0 else "GESER"
	_text(Vector2(center.x - 18.0, center.y + 3.0), hub_lbl, 6, GOLD if active_dir >= 0 else Color("a8b8d0"), 36.0, HORIZONTAL_ALIGNMENT_CENTER)

## Urutkan 4 pil shortcut senjata berdasarkan angka tombolnya (tetap 1-2-3-4),
## sementara senjata yang di-highlight mengikuti tombol yang di-bind pemain.
func _weapon_pills() -> Array:
	var pills: Array = []
	for i in GameConfig.WEAPON_ORDER.size():
		var sid := String(GameConfig.WEAPON_ORDER[i])
		var lbl := _short_key(Settings.action_text("weapon_%d" % (i + 1)))
		var rank := int(lbl) if (lbl.is_valid_int() and int(lbl) >= 1 and int(lbl) <= 9) else (100 + i)
		pills.append({"sid": sid, "lbl": lbl, "rank": rank, "idx": i})
	pills.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.rank) < int(b.rank) if int(a.rank) != int(b.rank) else int(a.idx) < int(b.idx))
	return pills

func _short_key(t: String) -> String:
	match t:
		"Klik Kiri": return "LMB"
		"Klik Kanan": return "RMB"
		"Klik Tengah": return "MMB"
		"Mouse 4": return "M4"
		"Mouse 5": return "M5"
		"Space": return "SPC"
	return t.substr(0, 3).to_upper() if t.length() > 3 else t.to_upper()
