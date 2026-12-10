extends RefCounted
## Halaman menu yang dipakai ulang (menu utama, Game Over): Leaderboard, Statistik, Achievement.
## Tampilan dasar memakai ui_util.gd; versi final dirombak di Antigravity (docs/prompt_antigravity_visual.md V2, V3, V6).

const UI := preload("res://scripts/ui/ui_util.gd")
const SpriteLib := preload("res://scripts/components/sprite_lib.gd")

static var _px_icons := {}

static func _px_icon(key: String) -> Texture2D:
	if _px_icons.has(key):
		return _px_icons[key]
	var tex: Texture2D = null
	match key:
		"clock":
			tex = _build_px([
				"....xxxx....",
				"..xxggggxx..",
				".xgbbggbbgx.",
				".xbbbgbbbbx.",
				"xgbbbgbbbbgx",
				"xgbbggbbbbgx",
				"xgbbbbggbbgx",
				"xgbbbbbbgggx",
				".xbbbbbbbbx.",
				".xgbbbbbbgx.",
				"..xxggggxx..",
				"....xxxx....",
			], {"x": Color("0b0d14"), "g": Color("ffd36b"), "b": Color("1a2234")})
		"skull":
			tex = _build_px([
				"...xxxxxx...",
				"..xwwwwwwx..",
				".xwwwwwwwwx.",
				".xwwxwwxwwx.",
				".xwwxwwxwwx.",
				".xwwwwwwwwx.",
				"..xwwxxwwx..",
				"..xwwwwwwx..",
				"...xwxwxwx..",
				"...xxxxxxx..",
				"............",
				"............",
			], {"x": Color("0b0d14"), "w": Color("f0e6e8")})
		"crown":
			tex = _build_px([
				"............",
				".x...xx...x.",
				"xgx.xggx.xgx",
				"xggxxggxxggx",
				"xggggggggggx",
				"xgggrggrgggx",
				"xggggggggggx",
				".xggggggggx.",
				".xxxxxxxxxx.",
				"............",
				"............",
				"............",
			], {"x": Color("0b0d14"), "g": Color("ffd36b"), "r": Color("e6424c")})
		"endless":
			tex = _build_px([
				"................",
				"................",
				"................",
				"................",
				"..GGG......GGG..",
				".GoooG....GoooG.",
				"Go...oG..Go...oG",
				"Go....oGGo....oG",
				"ro....oGGo....or",
				"ro...oG..Go...or",
				".roooG....Gooor.",
				"..rrr......rrr..",
				"................",
				"................",
				"................",
				"................",
			], {"G": Color("ffd36b"), "o": Color("ff9340"), "r": Color("d94a26")})
		"trophy":
			tex = _build_px([
				"..xxxxxxxx..",
				".xggggggggx.",
				"xgxggggggxgx",
				"xgxggggggxgx",
				".xxggggggxx.",
				"..xggggggx..",
				"...xggggx...",
				"....xggx....",
				"....xggx....",
				"..xxggggxx..",
				".xxxxxxxxxx.",
				"............",
			], {"x": Color("0b0d14"), "g": Color("ffd36b")})
		"target":
			tex = _build_px([
				".....xx.....",
				"...xxrrxx...",
				"..xrrxxrrx..",
				".xrx.rr.xrx.",
				".xr.xrrx.rx.",
				"xrrxrwwrxrrx",
				"xrrxrwwrxrrx",
				".xr.xrrx.rx.",
				".xrx.rr.xrx.",
				"..xrrxxrrx..",
				"...xxrrxx...",
				".....xx.....",
			], {"x": Color("0b0d14"), "r": Color("e6424c"), "w": Color("fff2d6")})
		"kill":
			tex = _build_px([
				".........xx.",
				"........xwwx",
				".......xwwx.",
				"......xwwx..",
				".x...xwwx...",
				"..x.xwwx....",
				"...xggx.....",
				"..xggx.x....",
				".xggx...x...",
				"xggx........",
				"xxx.........",
				"............",
			], {"x": Color("0b0d14"), "w": Color("dce6f2"), "g": Color("ffd36b")})
		"shield_break":
			tex = _build_px([
				"..xxxxxxxx..",
				".xcccxxcccx.",
				".xccxccxccx.",
				".xccx.xxccx.",
				".xccxx.xccx.",
				"..xccx.xccx.",
				"..xccxxccx..",
				"...xccxccx..",
				"....xcccx...",
				".....xxx....",
				"............",
				"............",
			], {"x": Color("0b0d14"), "c": Color("ff7a82")})
		"rocket":
			tex = _build_px([
				".......xxx..",
				"......xrrrx.",
				".....xrrrrx.",
				"....xwwwwrx.",
				"...xwwwwrx..",
				"..xrrwwrx...",
				".xrrxwrx....",
				".xoxxrx.....",
				"xooxxx......",
				"xox.........",
				"xx..........",
				"............",
			], {"x": Color("0b0d14"), "r": Color("e6424c"), "w": Color("dce6f2"), "o": Color("ffd36b")})
		"check":
			tex = _build_px([
				"............",
				".........xx.",
				"........xggx",
				".......xgggx",
				".xx...xgggx.",
				"xggx.xgggx..",
				"xgggxgggx...",
				".xgggggx....",
				"..xgggx.....",
				"...xgx......",
				"....x.......",
				"............",
			], {"x": Color("0b0d14"), "g": Color("65e88c")})
		"check_off":
			tex = _build_px([
				"............",
				"............",
				"............",
				"............",
				"..xxxxxxxx..",
				".xddddddddx.",
				".xddddddddx.",
				"..xxxxxxxx..",
				"............",
				"............",
				"............",
				"............",
			], {"x": Color("0b0d14"), "d": Color("5b677d")})
		"bolt":
			tex = _build_px([
				".....xxxx...",
				"....xgggx...",
				"...xgggx....",
				"..xggggxxx..",
				".xgggggggx..",
				"..xxxxgggx..",
				".....xggx...",
				"....xggx....",
				"...xggx.....",
				"..xggx......",
				"..xxx.......",
				"............",
			], {"x": Color("0b0d14"), "g": Color("ffd36b")})
		"medal_1":
			tex = _build_px([
				"..xxx..xxx..",
				"..xrrxxrrx..",
				"...xrrrrx...",
				"...xxxxxx...",
				"..xGGGGggx..",
				".xGGggggggx.",
				".xGggGGgggx.",
				".xgggGGggyx.",
				".xggggggyyx.",
				"..xgggyyyx..",
				"...xxxxxx...",
				"............",
			], {"x": Color("0b0d14"), "r": Color("e6424c"), "G": Color("fff4c4"), "g": Color("ffd36b"), "y": Color("c98b24")})
		"medal_2":
			tex = _build_px([
				"..xxx..xxx..",
				"..xbbxxbbx..",
				"...xbbbbx...",
				"...xxxxxx...",
				"..xWWWWssx..",
				".xWWssssssx.",
				".xWssWWsssx.",
				".xsssWWssSx.",
				".xssssssSSx.",
				"..xsssSSSx..",
				"...xxxxxx...",
				"............",
			], {"x": Color("0b0d14"), "b": Color("4aa3f5"), "W": Color("f4f8ff"), "s": Color("b8c6dc"), "S": Color("6e7e98")})
		"medal_3":
			tex = _build_px([
				"..xxx..xxx..",
				"..xddxxddx..",
				"...xddddx...",
				"...xxxxxx...",
				"..xTTTTttx..",
				".xTTttttttx.",
				".xTttTTtttx.",
				".xtttTTttkx.",
				".xttttttkkx.",
				"..xtttkkkx..",
				"...xxxxxx...",
				"............",
			], {"x": Color("0b0d14"), "d": Color("7d3a46"), "T": Color("f0b47c"), "t": Color("c47a44"), "k": Color("7c4622")})
	_px_icons[key] = tex
	return tex

static func _build_px(rows: Array, pal: Dictionary) -> ImageTexture:
	var h := rows.size()
	var w := String(rows[0]).length()
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		var line := String(rows[y])
		for x in w:
			var ch := line.substr(x, 1)
			if pal.has(ch):
				img.set_pixel(x, y, pal[ch])
	return ImageTexture.create_from_image(img)

static func _icon_frame(parent: Node, tex: Texture2D, box_sz := 18.0, border := Color(0.28, 0.34, 0.46, 0.8), tint := Color.WHITE) -> PanelContainer:
	var f := PanelContainer.new()
	f.custom_minimum_size = Vector2(box_sz, box_sz)
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.add_theme_stylebox_override("panel", UI._make_box(Color(0.038, 0.044, 0.074, 0.96), border, 1, 2, 2, 2))
	parent.add_child(f)
	var inner_sz := maxf(8.0, box_sz - 6.0)
	var tr := TextureRect.new()
	tr.texture = tex
	tr.modulate = tint
	tr.custom_minimum_size = Vector2(inner_sz, inner_sz)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_child(tr)
	return f

static func _style_tab_btn(b: Button, active: bool) -> void:
	if active:
		var sb := UI._make_box(Color(0.18, 0.15, 0.07, 0.98), UI.COL_ACCENT, 1, 2, 10, 3)
		sb.border_width_bottom = 2
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("focus", sb)
		b.add_theme_color_override("font_color", UI.COL_ACCENT)
	else:
		UI._style_button(b)
		b.add_theme_color_override("font_color", Color("a8b5ca"))

static func _stat_row(parent: Node, icon_tex: Texture2D, title: String, value: String, val_col := Color.WHITE, alt := false, icon_tint := Color.WHITE) -> HBoxContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg := Color(0.078, 0.092, 0.136, 0.92) if alt else Color(0.062, 0.072, 0.110, 0.92)
	card.add_theme_stylebox_override("panel", UI._make_box(bg, Color(0.20, 0.25, 0.35, 0.7), 1, 2, 6, 3))
	parent.add_child(card)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 7)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(h)
	_icon_frame(h, icon_tex, 18.0, Color(0.30, 0.36, 0.48, 0.8), icon_tint)
	var a := UI.label(h, title, 10, Color("b8c4d8"))
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if value != "":
		var v := UI.label(h, value, 10, val_col)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return h

static func _pill(parent: Node, text: String, col: Color, bg := Color(0.09, 0.11, 0.16, 0.95), border := Color(0.28, 0.34, 0.46, 0.85), font_sz := 8) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", UI._make_box(bg, border, 1, 2, 5, 1))
	parent.add_child(p)
	UI.label(p, text, font_sz, col)
	return p

static func _summary_tile(parent: Node, icon_tex: Texture2D, label_txt: String, val_txt: String, accent: Color, sub_txt := "") -> PanelContainer:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := UI._make_box(Color(0.075, 0.088, 0.132, 0.96), Color(accent.r, accent.g, accent.b, 0.55), 1, 2, 6, 4)
	sb.border_width_top = 2
	pc.add_theme_stylebox_override("panel", sb)
	parent.add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	pc.add_child(vb)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	vb.add_child(top)
	var ic := TextureRect.new()
	ic.texture = icon_tex
	ic.custom_minimum_size = Vector2(11, 11)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	top.add_child(ic)
	UI.label(top, label_txt, 8, Color("9aa8bd"))
	var vl := UI.label(vb, val_txt, 12, accent)
	vl.add_theme_font_override("font", UI.title_font())
	if sub_txt != "":
		UI.label(vb, sub_txt, 8, Color("7e8da3"))
	return pc

static func _skin_tex(sk: String) -> Texture2D:
	var p := String(UI.SKIN_PORTRAITS.get(sk, UI.SKIN_PORTRAITS["chicken"]))
	var t := SpriteLib.get_tex(p)
	return t if t != null else SpriteLib.get_tex(UI.SKIN_PORTRAITS["chicken"])

static func _enemy_label(id: String) -> String:
	if GameConfig.BOSS_NAMES.has(id):
		return String(GameConfig.BOSS_NAMES[id])
	return id.capitalize()

static func _title(page: Node, text: String) -> void:
	var t := UI.label(page, text, 13, UI.COL_ACCENT)
	t.add_theme_font_override("font", UI.title_font())
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.divider(page, Color(1.0, 0.82, 0.42, 0.45))

static func _scroll(page: Node, h := 196.0) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(396, h)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(sc)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 10)
	sc.add_child(pad)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 2)
	pad.add_child(inner)
	return inner

static func _small_button(parent: Node, text: String, cb: Callable) -> Button:
	var b := UI.button(parent, text, cb, 10)
	b.add_theme_font_override("font", UI.title_font())
	return b

static func fmt_time(sec: float) -> String:
	var s := int(sec)
	if s >= 3600:
		return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	return "%d:%02d" % [s / 60, s % 60]

static func diff_short(d: String) -> String:
	return String(GameConfig.DIFFICULTY.get(d, GameConfig.DIFFICULTY.normal).short)

static func _style_diff_btn(b: Button, diff_id: String, active: bool) -> void:
	if active:
		var col := Color("65e88c") if diff_id == "easy" else (UI.COL_CRIMSON if diff_id == "hard" else UI.COL_ACCENT)
		var bg := Color(col.r * 0.20, col.g * 0.20, col.b * 0.20, 0.96)
		var sb := UI._make_box(bg, col, 1, 2, 8, 2)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("focus", sb)
		b.add_theme_color_override("font_color", col)
	else:
		UI._style_button(b)
		b.add_theme_color_override("font_color", Color("8a96aa"))

# =============================== STATISTIK ===============================
static func build_stats(parent: Node, on_back: Callable) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = "StatsPage"
	page.add_theme_constant_override("separation", 4)
	parent.add_child(page)
	_title(page, "STATISTIK")
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 6)
	page.add_child(tabs)
	var list := _scroll(page, 206.0)
	list.add_theme_constant_override("separation", 4)
	var state := {"tab": "umum"}
	var tab_btns := {}
	var refresh := func(): pass
	refresh = func():
		for k in tab_btns:
			_style_tab_btn(tab_btns[k], String(k) == String(state.tab))
		UI.clear(list)
		if not Profiles.has_active():
			UI.label(list, "Belum ada profil aktif.", 11, Color("9aa8bd"))
			return
		var st := func(k: String) -> int: return int(Profiles.stat(k))
		match String(state.tab):
			"umum":
				var sk := String(Profiles.data.get("skin", "chicken"))
				var ach_n: int = (Profiles.data.get("achievements", {}) as Dictionary).size()
				var ach_tot: int = GameConfig.ACHIEVEMENTS.size()
				var ach_ratio := float(ach_n) / float(maxi(1, ach_tot))
				# Kartu profil & ringkasan waktu / achievement
				var hero := PanelContainer.new()
				hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var hsb := UI._make_box(Color(0.095, 0.095, 0.135, 0.96), Color(0.95, 0.78, 0.38, 0.65), 1, 2, 7, 5)
				hsb.border_width_left = 3
				hero.add_theme_stylebox_override("panel", hsb)
				list.add_child(hero)
				var hrow := HBoxContainer.new()
				hrow.add_theme_constant_override("separation", 8)
				hrow.alignment = BoxContainer.ALIGNMENT_CENTER
				hero.add_child(hrow)
				_icon_frame(hrow, _skin_tex(sk), 32.0, UI.COL_ACCENT)
				var hcol := VBoxContainer.new()
				hcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				hcol.add_theme_constant_override("separation", 2)
				hrow.add_child(hcol)
				var nm_l := UI.label(hcol, Profiles.active_name().to_upper(), 11, UI.COL_ACCENT)
				nm_l.add_theme_font_override("font", UI.title_font())
				var bar_r := HBoxContainer.new()
				bar_r.add_theme_constant_override("separation", 6)
				hcol.add_child(bar_r)
				UI.label(bar_r, "Achievement %d/%d" % [ach_n, ach_tot], 8, Color("c4d0e3"))
				var bar_bg := ColorRect.new()
				bar_bg.color = Color(0.03, 0.035, 0.06, 0.95)
				bar_bg.custom_minimum_size = Vector2(0, 6)
				bar_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				bar_bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				bar_r.add_child(bar_bg)
				var bar_fill := ColorRect.new()
				bar_fill.color = UI.COL_ACCENT
				bar_fill.anchor_right = clampf(ach_ratio, 0.0, 1.0)
				bar_fill.anchor_bottom = 1.0
				bar_bg.add_child(bar_fill)

				_stat_row(list, _px_icon("clock"), "Waktu main", fmt_time(Profiles.stat("play_time")), Color("eef3fb"), false)
				_stat_row(list, _px_icon("skull"), "Total mati", str(st.call("deaths")), Color("ff8088"), true)

				# Baris Wave terbaik per tingkat kesulitan (3 pil warna)
				var w_row := _stat_row(list, _px_icon("crown"), "Wave terbaik", "", Color.WHITE, false)
				var wb: Dictionary = Profiles.data.get("wave_best", {})
				_pill(w_row, "E: %d" % int(wb.get("easy", 0)), Color("7fe08a"), Color(0.07, 0.14, 0.10, 0.95), Color(0.32, 0.65, 0.42, 0.8))
				_pill(w_row, "N: %d" % int(wb.get("normal", 0)), UI.COL_ACCENT, Color(0.16, 0.13, 0.06, 0.95), Color(0.75, 0.60, 0.25, 0.85))
				_pill(w_row, "H: %d" % int(wb.get("hard", 0)), Color("ff7a82"), Color(0.18, 0.07, 0.09, 0.95), Color(0.78, 0.26, 0.30, 0.85))

				var e_row := _stat_row(list, _px_icon("endless"), "Endless terbaik", "", Color.WHITE, true)
				_pill(e_row, "W%d" % st.call("endless_best_wave"), Color("ffb36b"), Color(0.18, 0.10, 0.05, 0.95), Color(0.82, 0.45, 0.20, 0.85))
				_pill(e_row, "%d pts" % st.call("endless_best_score"), Color("ffe5b4"), Color(0.12, 0.09, 0.06, 0.95), Color(0.55, 0.42, 0.25, 0.8))

				var cash_tex := SpriteLib.get_tex("res://assets/visuals/currency/rupiah_stack.png")
				if cash_tex == null:
					cash_tex = SpriteLib.get_tex("res://assets/visuals/items/pickup_cash.png")
				_stat_row(list, cash_tex, "Uang dikumpulkan", Progress.rp(st.call("money_earned")), Color("7fe08a"), false)
				_stat_row(list, cash_tex, "Uang dibelanjakan", Progress.rp(st.call("money_spent")), Color("ffd36b"), true, Color(0.85, 0.80, 0.72))
				_stat_row(list, SpriteLib.get_tex("res://assets/visuals/env/merchant.png"), "Toko dibuka", "%dx" % st.call("shop_opens"), Color("a8d8ff"), false)
				_stat_row(list, _px_icon("trophy"), "Achievement terbuka", "%d / %d" % [ach_n, ach_tot], UI.COL_ACCENT, true)

			"tempur":
				var kills: int = st.call("kills")
				var hs: int = st.call("headshots")
				var blocks: int = st.call("blocks")
				var pblocks: int = st.call("perfect_blocks")
				var hs_pct := ("%d%% HS" % int(round(100.0 * float(hs) / float(kills)))) if kills > 0 else "—"
				var pb_pct := ("%d%% blok" % int(round(100.0 * float(pblocks) / float(blocks)))) if blocks > 0 else "—"

				# 3 kartu ringkasan tempur di atas
				var top_g := HBoxContainer.new()
				top_g.add_theme_constant_override("separation", 5)
				list.add_child(top_g)
				_summary_tile(top_g, _px_icon("kill"), "TOTAL KILL", str(kills), Color("eef3fb"))
				_summary_tile(top_g, _px_icon("target"), "HEADSHOT", str(hs), Color("ff7a82"), hs_pct)
				_summary_tile(top_g, SpriteLib.get_tex("res://assets/visuals/weapons/player_shield.png"), "BLOK SEMPURNA", str(pblocks), UI.COL_ACCENT, pb_pct)

				var knife_tex := SpriteLib.get_tex("res://assets/visuals/weapons/weapon_knife.png")
				var shield_tex := SpriteLib.get_tex("res://assets/visuals/weapons/player_shield.png")
				var fury_tex := SpriteLib.get_tex("res://assets/visuals/effects/fury/fury_blade.png")
				var heal_tex := SpriteLib.get_tex("res://assets/visuals/items/pickup_heal.png")
				var frag_tex := SpriteLib.get_tex("res://assets/visuals/items/pickup_frag.png")

				_stat_row(list, knife_tex, "Kill pisau", str(st.call("knife_kills")), Color("eef3fb"), false)
				_stat_row(list, shield_tex, "Total blok", str(blocks), Color("7ec8ff"), true)
				_stat_row(list, _px_icon("shield_break"), "Perisai pecah", str(st.call("shield_breaks")), Color("ff8088"), false)
				_stat_row(list, fury_tex, "Mode Murka diaktifkan", "%dx" % st.call("fury_activations"), Color("ff9340"), true)
				_stat_row(list, fury_tex, "Kill saat Mode Murka", str(st.call("fury_kills")), UI.COL_ACCENT, false)
				_stat_row(list, heal_tex, "Heal dipakai", str(st.call("heals")), Color("7fe08a"), true)
				_stat_row(list, frag_tex, "Granat Frag / Flash", "%d / %d" % [st.call("frags"), st.call("flashes")], Color("dce6f2"), false)
				_stat_row(list, _px_icon("rocket"), "Bazoka ditembakkan", str(st.call("bazookas")), Color("ff7a82"), true)

				var by: Dictionary = Profiles.data.stats.get("kills_by", {})
				if not by.is_empty():
					var sec_h := HBoxContainer.new()
					sec_h.add_theme_constant_override("separation", 6)
					list.add_child(sec_h)
					var sec_l := UI.label(sec_h, "MUSUH DIKALAHKAN", 9, UI.COL_ACCENT)
					sec_l.add_theme_font_override("font", UI.title_font())
					var pairs: Array = []
					var max_k := 1
					for t in by:
						var n: int = int(by[t])
						if n > 0:
							pairs.append([String(t), n])
							max_k = maxi(max_k, n)
					pairs.sort_custom(func(a, b): return int(a[1]) > int(b[1]))
					var grid := GridContainer.new()
					grid.columns = 2
					grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					grid.add_theme_constant_override("h_separation", 4)
					grid.add_theme_constant_override("v_separation", 4)
					list.add_child(grid)
					for pair in pairs:
						var eid := String(pair[0])
						var cnt: int = int(pair[1])
						var ec := PanelContainer.new()
						ec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
						ec.add_theme_stylebox_override("panel", UI._make_box(Color(0.068, 0.078, 0.118, 0.94), Color(0.22, 0.27, 0.38, 0.8), 1, 2, 5, 3))
						grid.add_child(ec)
						var eh := HBoxContainer.new()
						eh.add_theme_constant_override("separation", 6)
						ec.add_child(eh)
						var etex := UI.boss_portrait_tex(eid)
						if etex == null:
							etex = _px_icon("kill")
						_icon_frame(eh, etex, 20.0, Color(0.30, 0.36, 0.48, 0.8))
						var ev := VBoxContainer.new()
						ev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
						ev.add_theme_constant_override("separation", 2)
						eh.add_child(ev)
						var etop := HBoxContainer.new()
						ev.add_child(etop)
						var enl := UI.label(etop, _enemy_label(eid), 9, Color("d4deec"))
						enl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
						enl.clip_text = true
						UI.label(etop, str(cnt), 9, UI.COL_ACCENT)
						var ebg := ColorRect.new()
						ebg.color = Color(0.03, 0.035, 0.06, 0.95)
						ebg.custom_minimum_size = Vector2(0, 3)
						ev.add_child(ebg)
						var efill := ColorRect.new()
						efill.color = Color("e6424c") if GameConfig.BOSS_NAMES.has(eid) else Color("6eb8ff")
						efill.anchor_right = clampf(float(cnt) / float(max_k), 0.05, 1.0)
						efill.anchor_bottom = 1.0
						ebg.add_child(efill)

			_:
				var beaten := 0
				var nohit_cnt := 0
				for bid in GameConfig.BOSS_ORDER:
					var br: Dictionary = Profiles.data.bosses.get(bid, {})
					if int(br.get("wins", 0)) > 0:
						beaten += 1
					if bool(br.get("nohit", false)):
						nohit_cnt += 1
				# Strip ringkasan penguasaan boss
				var bsum := PanelContainer.new()
				bsum.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				bsum.add_theme_stylebox_override("panel", UI._make_box(Color(0.085, 0.095, 0.140, 0.96), Color(0.95, 0.78, 0.38, 0.55), 1, 2, 8, 4))
				list.add_child(bsum)
				var bs_row := HBoxContainer.new()
				bs_row.add_theme_constant_override("separation", 10)
				bs_row.alignment = BoxContainer.ALIGNMENT_CENTER
				bsum.add_child(bs_row)
				var bl1 := UI.label(bs_row, "DIKALAHKAN: %d / %d" % [beaten, GameConfig.BOSS_ORDER.size()], 9, UI.COL_ACCENT)
				bl1.add_theme_font_override("font", UI.title_font())
				bl1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var nh_box := HBoxContainer.new()
				nh_box.add_theme_constant_override("separation", 4)
				bs_row.add_child(nh_box)
				var chk_ic := TextureRect.new()
				chk_ic.texture = _px_icon("check")
				chk_ic.custom_minimum_size = Vector2(10, 10)
				chk_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				chk_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				chk_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				nh_box.add_child(chk_ic)
				var bl2 := UI.label(nh_box, "TANPA HIT: %d / %d" % [nohit_cnt, GameConfig.BOSS_ORDER.size()], 9, Color("65e88c"))
				bl2.add_theme_font_override("font", UI.title_font())

				for idx in GameConfig.BOSS_ORDER.size():
					var id := String(GameConfig.BOSS_ORDER[idx])
					var wave_num := (idx + 1) * 5
					var r: Dictionary = Profiles.data.bosses.get(id, {})
					var nm := String(GameConfig.BOSS_NAMES[id])
					var fought := not r.is_empty()
					var att: int = int(r.get("attempts", 0))
					var wins: int = int(r.get("wins", 0))
					var losses: int = int(r.get("losses", 0))
					var best: float = float(r.get("best_time", 0.0))
					var nohit := bool(r.get("nohit", false))
					var bskip: int = int(r.get("bazooka_skips", 0))

					var bcard := PanelContainer.new()
					bcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					var bborder := Color(0.42, 0.85, 0.56, 0.75) if nohit else (Color(0.95, 0.78, 0.38, 0.55) if wins > 0 else Color(0.22, 0.27, 0.38, 0.82))
					var bbg := Color(0.088, 0.095, 0.132, 0.95) if fought else Color(0.052, 0.058, 0.090, 0.88)
					var bsb := UI._make_box(bbg, bborder, 1, 2, 6, 4)
					if wins > 0:
						bsb.border_width_left = 3
					bcard.add_theme_stylebox_override("panel", bsb)
					list.add_child(bcard)

					var brow := HBoxContainer.new()
					brow.add_theme_constant_override("separation", 8)
					brow.alignment = BoxContainer.ALIGNMENT_CENTER
					bcard.add_child(brow)

					var btex := UI.boss_portrait_tex(id)
					var btint := Color.WHITE if fought else Color(0.26, 0.30, 0.38, 0.85)
					_icon_frame(brow, btex, 36.0, bborder, btint)

					var bcol := VBoxContainer.new()
					bcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					bcol.add_theme_constant_override("separation", 3)
					brow.add_child(bcol)

					# Baris 1: Nama boss + Wave + Lencana Tanpa Hit (ikon centang) + Bazoka
					var r1 := HBoxContainer.new()
					r1.add_theme_constant_override("separation", 5)
					bcol.add_child(r1)
					var bnm := UI.label(r1, nm, 10, UI.COL_ACCENT if wins > 0 else (Color("e0e6f0") if fought else Color("778399")))
					bnm.add_theme_font_override("font", UI.title_font())
					_pill(r1, "W%d" % wave_num, Color("9aa8bd"), Color(0.04, 0.05, 0.08, 0.9), Color(0.25, 0.30, 0.42, 0.75), 7)
					var sp := Control.new()
					sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					r1.add_child(sp)
					if bskip > 0:
						_pill(r1, "BAZOKA %dx" % bskip, Color("ff9340"), Color(0.18, 0.09, 0.04, 0.95), Color(0.75, 0.38, 0.16, 0.8), 7)
					# Lencana centang Tanpa Hit
					var nh_pill := PanelContainer.new()
					nh_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
					nh_pill.add_theme_stylebox_override("panel", UI._make_box(
						Color(0.07, 0.20, 0.12, 0.96) if nohit else Color(0.06, 0.07, 0.10, 0.82),
						Color("65e88c") if nohit else Color(0.24, 0.28, 0.38, 0.7),
						1, 2, 4, 1))
					r1.add_child(nh_pill)
					var nh_in := HBoxContainer.new()
					nh_in.add_theme_constant_override("separation", 3)
					nh_pill.add_child(nh_in)
					var c_ic := TextureRect.new()
					c_ic.texture = _px_icon("check") if nohit else _px_icon("check_off")
					c_ic.custom_minimum_size = Vector2(9, 9)
					c_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					c_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					c_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					nh_in.add_child(c_ic)
					UI.label(nh_in, "TANPA HIT", 7, Color("65e88c") if nohit else Color("68748a"))

					if not fought:
						UI.label(bcol, "Belum dilawan — muncul di Wave %d" % wave_num, 8, Color("6a768d"))
						continue

					# Baris 2: Bar visual proporsi Menang / Kalah / Coba
					var total_bar := maxi(1, maxi(att, wins + losses))
					var other := maxi(0, total_bar - wins - losses)
					var bar_wrap := PanelContainer.new()
					bar_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					bar_wrap.add_theme_stylebox_override("panel", UI._make_box(Color(0.03, 0.035, 0.06, 0.98), Color(0.22, 0.26, 0.36, 0.8), 1, 1, 1, 1))
					bcol.add_child(bar_wrap)
					var segs := HBoxContainer.new()
					segs.add_theme_constant_override("separation", 1)
					segs.custom_minimum_size = Vector2(0, 6)
					bar_wrap.add_child(segs)
					if wins > 0:
						var sw := ColorRect.new()
						sw.color = Color("57d67a")
						sw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
						sw.size_flags_stretch_ratio = float(wins)
						segs.add_child(sw)
					if losses > 0:
						var sl := ColorRect.new()
						sl.color = Color("e6424c")
						sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
						sl.size_flags_stretch_ratio = float(losses)
						segs.add_child(sl)
					if other > 0:
						var so := ColorRect.new()
						so.color = Color("475670")
						so.size_flags_horizontal = Control.SIZE_EXPAND_FILL
						so.size_flags_stretch_ratio = float(other)
						segs.add_child(so)

					# Baris 3: Legenda angka + waktu tercepat
					var r3 := HBoxContainer.new()
					r3.add_theme_constant_override("separation", 6)
					bcol.add_child(r3)
					UI.label(r3, "Coba %d" % att, 8, Color("9aa8bd"))
					UI.label(r3, "Menang %d" % wins, 8, Color("65e88c") if wins > 0 else Color("68748a"))
					UI.label(r3, "Kalah %d" % losses, 8, Color("ff7a82") if losses > 0 else Color("68748a"))
					var sp2 := Control.new()
					sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					r3.add_child(sp2)
					var bt_txt := "Tercepat: %s" % (fmt_time(best) if best > 0.0 else "-")
					UI.label(r3, bt_txt, 8, Color("6ee8ff") if best > 0.0 else Color("68748a"))

	for t in [["umum", "Umum"], ["tempur", "Tempur"], ["boss", "Boss"]]:
		var tb := _small_button(tabs, t[1], func():
			state.tab = t[0]
			refresh.call())
		tb.custom_minimum_size.x = 86.0
		tab_btns[t[0]] = tb
	UI.divider(page)
	_small_button(page, "Kembali", on_back)
	page.visibility_changed.connect(func():
		if page.visible:
			refresh.call())
	refresh.call()
	return page

static func _pill_btn(parent: Node, text: String, col: Color, bg: Color, border: Color, cb: Callable, font_sz := 9) -> Button:
	var b := Button.new()
	b.text = text
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", font_sz)
	var n_sb := UI._make_box(bg, border, 1, 2, 6, 2)
	var h_sb := UI._make_box(bg.lightened(0.16), border.lightened(0.25), 1, 2, 6, 2)
	b.add_theme_stylebox_override("normal", n_sb)
	b.add_theme_stylebox_override("hover", h_sb)
	b.add_theme_stylebox_override("pressed", h_sb)
	b.add_theme_stylebox_override("focus", h_sb)
	b.add_theme_color_override("font_color", col)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.pressed.connect(func():
		Sfx.play("switch", -8.0, 1.15)
		cb.call())
	parent.add_child(b)
	return b

static func _ach_skin_id(aid: String) -> String:
	for sk in GameConfig.SKIN_UNLOCKS:
		if String(GameConfig.SKIN_UNLOCKS[sk]) == aid:
			return String(sk)
	return ""

static func _ach_mutator_id(aid: String) -> String:
	for mid in GameConfig.MUTATORS:
		if String(GameConfig.MUTATORS[mid].get("unlock", "")) == aid:
			return String(mid)
	return ""

static func _skin_idle_path(sk: String) -> String:
	if sk == "chicken":
		return "res://assets/visuals/player/chicken_idle.png"
	return "res://assets/visuals/player/skins/%s/%s_idle.png" % [sk, sk]

static func _mutator_icon_path(mid: String) -> String:
	match mid:
		"bazooka_unlimited": return "res://assets/visuals/weapons/bazooka.png"
		"blade_fury": return "res://assets/visuals/effects/fury/fury_blade.png"
		"god_shield": return "res://assets/visuals/weapons/player_shield.png"
		"sultan_arsenal": return "res://assets/visuals/currency/100000.png"
		"baby_chick": return "res://assets/visuals/player/skins/pitik/pitik_portrait.png"
	return "res://assets/visuals/weapons/bazooka.png"

static func _open_preview_modal(owner: Node, title_txt: String, accent: Color) -> Dictionary:
	var old := owner.get_node_or_null("RewardPreviewLayer")
	if old != null:
		old.queue_free()
	var cl := CanvasLayer.new()
	cl.name = "RewardPreviewLayer"
	cl.layer = 55
	owner.add_child(cl)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.024, 0.045, 0.80)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			cl.queue_free())
	cl.add_child(dim)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(cc)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 0)
	var psb := UI._make_box(Color(0.060, 0.068, 0.108, 0.98), accent, 2, 4, 14, 10, 12)
	panel.add_theme_stylebox_override("panel", psb)
	cc.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	var ttl := UI.label(vb, title_txt, 13, accent)
	ttl.add_theme_font_override("font", UI.title_font())
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.divider(vb, Color(accent.r, accent.g, accent.b, 0.45))

	return {"layer": cl, "body": vb}

static func _show_skin_preview(owner: Node, sk: String, aid: String, on_refresh: Callable) -> void:
	var a: Dictionary = GameConfig.ACHIEVEMENTS.get(aid, {})
	var unlocked := Settings.skin_unlocked(sk)
	var label_nm := Settings.skin_label(sk)
	var m := _open_preview_modal(owner, "PRATINJAU KOSTUM: %s" % label_nm.to_upper(), UI.COL_ACCENT)
	var cl: CanvasLayer = m["layer"]
	var vb: VBoxContainer = m["body"]

	# Dua panel tampilan sejajar: Potret Lemari & Tampilan In-Game
	var prev_row := HBoxContainer.new()
	prev_row.alignment = BoxContainer.ALIGNMENT_CENTER
	prev_row.add_theme_constant_override("separation", 14)
	vb.add_child(prev_row)

	for item in [
		{"cap": "POTRET LEMARI", "tex": _skin_tex(sk), "w": 84.0, "h": 84.0},
		{"cap": "DI DALAM GAME", "tex": SpriteLib.get_tex(_skin_idle_path(sk)), "w": 84.0, "h": 96.0},
	]:
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 3)
		prev_row.add_child(col)
		var frame := PanelContainer.new()
		frame.custom_minimum_size = Vector2(98, 104)
		frame.add_theme_stylebox_override("panel", UI._make_box(Color(0.036, 0.042, 0.072, 0.96), Color(0.95, 0.78, 0.38, 0.55), 1, 3, 4, 4))
		col.add_child(frame)
		var cc := CenterContainer.new()
		frame.add_child(cc)
		var tr := TextureRect.new()
		tr.texture = item["tex"]
		tr.custom_minimum_size = Vector2(float(item["w"]), float(item["h"]))
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cc.add_child(tr)
		var cap := UI.label(col, String(item["cap"]), 8, Color("9fb0c8"))
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var st_col := Color("65e88c") if unlocked else Color("ff8a8a")
	var st_txt := "STATUS: TERBUKA" if unlocked else ("STATUS: TERKUNCI — %s" % String(a.get("desc", "")))
	var st_l := UI.label(vb, st_txt, 10, st_col)
	st_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 8)
	vb.add_child(btns)
	if unlocked:
		var equipped := Settings.player_skin == sk
		var eq_b := _small_button(btns, "Sedang Dipakai" if equipped else "Pakai Kostum", func():
			Settings.set_player_skin(sk)
			cl.queue_free()
			on_refresh.call())
		eq_b.disabled = equipped
	_small_button(btns, "Tutup", func(): cl.queue_free())

static func _show_mutator_preview(owner: Node, mid: String, aid: String) -> void:
	var mc: Dictionary = GameConfig.MUTATORS.get(mid, {})
	if mc.is_empty():
		return
	var a: Dictionary = GameConfig.ACHIEVEMENTS.get(aid, {})
	var unlocked := Stats.mutator_unlocked(mid)
	var m := _open_preview_modal(owner, "PRATINJAU MUTATOR: %s" % String(mc.name).to_upper(), Color("7fe08a"))
	var cl: CanvasLayer = m["layer"]
	var vb: VBoxContainer = m["body"]

	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 10)
	vb.add_child(top)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(68, 68)
	frame.add_theme_stylebox_override("panel", UI._make_box(Color(0.036, 0.044, 0.074, 0.96), Color("7fe08a"), 1, 3, 4, 4))
	top.add_child(frame)
	var tr := TextureRect.new()
	tr.texture = SpriteLib.get_tex(_mutator_icon_path(mid))
	tr.custom_minimum_size = Vector2(56, 56)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.add_child(tr)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 3)
	top.add_child(info)
	var st_l := UI.label(info, "TERBUKA — aktifkan di menu Game Baru" if unlocked else "TERKUNCI", 10,
		Color("65e88c") if unlocked else Color("ff8a8a"))
	st_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var req_l := UI.label(info, "Syarat: %s (%s)" % [String(a.get("name", "")), String(a.get("desc", ""))], 9, Color("b4c2d8"))
	req_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# Dua kartu efek: Mode Seimbang & Mode Seru-seruan
	for tier_item in [
		{"ttl": "MODE SEIMBANG (Tetap catat rekor & achievement)", "txt": String(mc.get("desc_balanced", mc.desc)), "col": Color("6ee8ff"), "bg": Color(0.05, 0.11, 0.16, 0.95)},
		{"ttl": "MODE SERU-SERUAN (Khusus pelampiasan, tanpa rekor)", "txt": String(mc.get("desc_chaos", mc.desc)), "col": Color("ffd36b"), "bg": Color(0.15, 0.09, 0.05, 0.95)},
	]:
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tc: Color = tier_item["col"]
		box.add_theme_stylebox_override("panel", UI._make_box(tier_item["bg"], Color(tc.r, tc.g, tc.b, 0.65), 1, 2, 8, 5))
		vb.add_child(box)
		var bvb := VBoxContainer.new()
		bvb.add_theme_constant_override("separation", 2)
		box.add_child(bvb)
		var tl := UI.label(bvb, String(tier_item["ttl"]), 9, tc)
		tl.add_theme_font_override("font", UI.title_font())
		var dl := UI.label(bvb, String(tier_item["txt"]), 9, Color("edf3fc"))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(btns)
	_small_button(btns, "Tutup", func(): cl.queue_free())

static func _show_title_preview(owner: Node, aid: String, on_refresh: Callable) -> void:
	var a: Dictionary = GameConfig.ACHIEVEMENTS.get(aid, {})
	var t_name := String(a.get("title", ""))
	if t_name == "":
		return
	var got := Profiles.has_achievement(aid)
	var cur := String(Profiles.data.get("title", ""))
	var m := _open_preview_modal(owner, "GELAR: «%s»" % t_name.to_upper(), Color("d4b2ff"))
	var cl: CanvasLayer = m["layer"]
	var vb: VBoxContainer = m["body"]

	var badge_wrap := CenterContainer.new()
	vb.add_child(badge_wrap)
	_pill(badge_wrap, "«%s»" % t_name, Color("f0dcff"), Color(0.16, 0.10, 0.28, 0.96), Color("c496ff"), 13)

	var req := UI.label(vb, "Diperoleh dari: %s — %s" % [String(a.get("name", "")), String(a.get("desc", ""))], 10, Color("d4dff0"))
	req.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	req.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 6)
	vb.add_child(btns)
	if got:
		var equipped := cur == t_name
		_small_button(btns, "Lepas Gelar" if equipped else "Pasang Gelar", func():
			Profiles.data["title"] = "" if equipped else t_name
			Profiles.save_data()
			cl.queue_free()
			on_refresh.call())
	var sk := _ach_skin_id(aid)
	if sk != "":
		_small_button(btns, "Lihat Kostum", func():
			cl.queue_free()
			_show_skin_preview(owner, sk, aid, on_refresh))
	var mid := _ach_mutator_id(aid)
	if mid != "":
		_small_button(btns, "Lihat Mutator", func():
			cl.queue_free()
			_show_mutator_preview(owner, mid, aid))
	_small_button(btns, "Tutup", func(): cl.queue_free())

# =============================== ACHIEVEMENT ===============================
static func build_achievements(parent: Node, on_back: Callable) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = "AchievementsPage"
	page.add_theme_constant_override("separation", 4)
	parent.add_child(page)
	_title(page, "ACHIEVEMENT")

	# Strip progres total achievement
	var prog_bar_wrap := PanelContainer.new()
	prog_bar_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prog_bar_wrap.add_theme_stylebox_override("panel", UI._make_box(Color(0.072, 0.080, 0.122, 0.95), Color(0.95, 0.78, 0.38, 0.55), 1, 2, 7, 4))
	page.add_child(prog_bar_wrap)
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 8)
	ph.alignment = BoxContainer.ALIGNMENT_CENTER
	prog_bar_wrap.add_child(ph)
	var head := UI.label(ph, "", 10, UI.COL_ACCENT)
	head.add_theme_font_override("font", UI.title_font())
	var pbg := ColorRect.new()
	pbg.color = Color(0.03, 0.035, 0.06, 0.95)
	pbg.custom_minimum_size = Vector2(0, 8)
	pbg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pbg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(pbg)
	var pfill := ColorRect.new()
	pfill.color = UI.COL_ACCENT
	pfill.anchor_bottom = 1.0
	pbg.add_child(pfill)
	var pct_l := UI.label(ph, "0%", 10, Color("c4d0e3"))

	var list := _scroll(page, 184.0)
	list.add_theme_constant_override("separation", 5)
	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 6)
	page.add_child(title_row)
	var title_btn := _small_button(title_row, "", Callable())
	title_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var back_b := _small_button(title_row, "Kembali", on_back)
	back_b.custom_minimum_size.x = 88.0

	var refresh := func(): pass
	refresh = func():
		UI.clear(list)
		if not Profiles.has_active():
			return
		var got_n: int = (Profiles.data.get("achievements", {}) as Dictionary).size()
		var tot_n: int = GameConfig.ACHIEVEMENTS.size()
		var ratio := float(got_n) / float(maxi(1, tot_n))
		head.text = "%d / %d TERBUKA" % [got_n, tot_n]
		pfill.anchor_right = clampf(ratio, 0.0, 1.0)
		pct_l.text = "%d%%" % int(round(ratio * 100.0))

		for id in GameConfig.ACHIEVEMENTS:
			var aid := String(id)
			var a: Dictionary = GameConfig.ACHIEVEMENTS[aid]
			var got := Profiles.has_achievement(aid)
			var prog: Array = Stats.achievement_progress(aid)

			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var csb := UI._make_box(
				Color(0.105, 0.095, 0.068, 0.96) if got else Color(0.056, 0.064, 0.098, 0.92),
				Color(0.95, 0.78, 0.38, 0.72) if got else Color(0.20, 0.24, 0.34, 0.80),
				1, 2, 7, 5)
			if got:
				csb.border_width_left = 3
			card.add_theme_stylebox_override("panel", csb)
			list.add_child(card)

			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 8)
			h.alignment = BoxContainer.ALIGNMENT_CENTER
			card.add_child(h)

			var atex := SpriteLib.get_tex("res://assets/visuals/ui/achievements/%s.png" % aid)
			if atex == null:
				atex = _px_icon("trophy")
			var tint := Color.WHITE if got else Color(0.20, 0.23, 0.30, 0.78)
			# 38px frame - 6px (2px pad + 1px border tiap sisi) = persis 32x32 piksel 1:1 (angka tidak pecah!)
			_icon_frame(h, atex, 38.0, UI.COL_ACCENT if got else Color(0.24, 0.28, 0.38, 0.75), tint)

			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_theme_constant_override("separation", 3)
			h.add_child(col)

			var top := HBoxContainer.new()
			top.add_theme_constant_override("separation", 6)
			top.alignment = BoxContainer.ALIGNMENT_CENTER
			col.add_child(top)
			var nml := UI.label(top, String(a.name), 11, UI.COL_ACCENT if got else Color("9aa6bc"))
			nml.add_theme_font_override("font", UI.title_font())
			nml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nml.clip_text = true
			nml.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			if got:
				var ck := TextureRect.new()
				ck.texture = _px_icon("check")
				ck.custom_minimum_size = Vector2(12, 12)
				ck.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ck.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				ck.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				top.add_child(ck)

			var dl := UI.label(col, String(a.desc), 10, Color("e6edf7") if got else Color("8a96ad"))
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			dl.custom_minimum_size.x = 320.0

			# Bar kemajuan untuk achievement penghitung (yang belum selesai)
			if not got and String(prog[1]) != "":
				var pr := HBoxContainer.new()
				pr.add_theme_constant_override("separation", 6)
				col.add_child(pr)
				var bg := ColorRect.new()
				bg.color = Color(0.03, 0.035, 0.06, 0.95)
				bg.custom_minimum_size = Vector2(0, 6)
				bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				pr.add_child(bg)
				var fl := ColorRect.new()
				fl.color = Color("6ee8ff")
				fl.anchor_right = clampf(float(prog[0]), 0.0, 1.0)
				fl.anchor_bottom = 1.0
				bg.add_child(fl)
				UI.label(pr, String(prog[1]), 9, Color("8ccbe0"))

			# Lencana Hadiah / Gelar (bisa diklik untuk pratinjau kostum, info mutator, atau pasang gelar!)
			if a.has("reward") or a.has("title"):
				var tags := HBoxContainer.new()
				tags.add_theme_constant_override("separation", 5)
				col.add_child(tags)
				if a.has("reward"):
					var sk_id := _ach_skin_id(aid)
					var mut_id := _ach_mutator_id(aid)
					var r_txt := String(a.reward)
					var r_col := Color("7fe08a") if got else Color("85a890")
					var r_bg := Color(0.06, 0.16, 0.10, 0.95)
					var r_bd := Color(0.32, 0.68, 0.42, 0.85)
					if sk_id != "":
						_pill_btn(tags, r_txt + "  [Lihat]", r_col, r_bg, r_bd,
							func(): _show_skin_preview(page, sk_id, aid, refresh), 9)
					elif mut_id != "":
						_pill_btn(tags, r_txt + "  [Info]", r_col, r_bg, r_bd,
							func(): _show_mutator_preview(page, mut_id, aid), 9)
					else:
						_pill(tags, r_txt, r_col, r_bg, r_bd, 9)
				if a.has("title"):
					_pill_btn(tags, "«%s»" % String(a.title),
						Color("d4b2ff") if got else Color("9e8ab8"),
						Color(0.12, 0.08, 0.20, 0.94),
						Color(0.52, 0.38, 0.78, 0.82),
						func(): _show_title_preview(page, aid, refresh), 9)

		var cur := String(Profiles.data.get("title", ""))
		title_btn.text = "Gelar profil: %s" % (("«%s»" % cur) if cur != "" else "(tanpa gelar)")
	title_btn.pressed.connect(func():
		var opts: Array = [""] + Profiles.titles()
		var i := opts.find(String(Profiles.data.get("title", "")))
		Profiles.data["title"] = opts[(i + 1) % opts.size()]
		Profiles.save_data()
		refresh.call())
	page.visibility_changed.connect(func():
		if page.visible:
			refresh.call())
	refresh.call()
	return page
