extends Node2D
## Crosshair taktis ber-outline gelap agar selalu tajam di latar terang maupun gelap,
## dilengkapi indikator jeda tembak (Sniper/Shotgun) & cooldown skill Mode Murka (Tarik Rantai / Putaran).

var _font: Font

func _ready() -> void:
	_font = ThemeDB.fallback_font
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_lift_to_top.call_deferred()

## Pindah ke lapisan kanvas sendiri paling atas, supaya kursor selalu tergambar DI ATAS
## kartu tutorial, toast, dll. (sebelumnya ikut lapisan HUD dan tertutup kartu tutorial).
func _lift_to_top() -> void:
	var parent := get_parent()
	if parent == null or parent.name == "CrosshairLayer":
		return
	var cl := CanvasLayer.new()
	cl.name = "CrosshairLayer"
	cl.layer = 100
	cl.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(cl)
	reparent(cl)

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(_delta: float) -> void:
	var menu_open := get_tree().paused
	visible = not menu_open
	var p := get_tree().get_first_node_in_group("player")
	if not menu_open and p != null and bool(p.get("weapon_wheel_open")):
		return   # roda senjata: mouse dikunci pemain, kursor diam di tempat (jangan diubah di sini)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu_open else Input.MOUSE_MODE_HIDDEN
	# tahan E (bidik granat): crosshair dipudarkan supaya hanya cincin granat yang menonjol
	modulate.a = 0.25 if (not menu_open and p != null and bool(p.get("grenade_aiming"))) else 1.0
	position = get_viewport().get_mouse_position()
	queue_redraw()

func _draw() -> void:
	var out := Color(0.04, 0.04, 0.08, 0.92)
	var hi := Color("f5f8ff")
	var p := get_tree().get_first_node_in_group("player")
	var spread_extra := 0.0
	var cd_ratio := 0.0
	var cd_col := Color("6ee8ff")
	var cd_lbl := ""
	var sub_ratio := 0.0
	var sub_col := Color("ff6e40")

	if p != null and is_instance_valid(p) and not p.health.dead:
		var f = p.get("fury")
		if f != null and f.is_active():
			if f.has_method("chain_cd_ratio") and float(f.chain_cd_ratio()) > 0.01:
				cd_ratio = float(f.chain_cd_ratio())
				cd_col = Color("ffb24a")
				cd_lbl = "RANTAI %.1fs" % float(f.chain_cd_left())
			if f.has_method("spin_cd_ratio") and float(f.spin_cd_ratio()) > 0.01:
				sub_ratio = float(f.spin_cd_ratio())
				sub_col = Color("ff4c44")
		elif p.get("weapons") != null and p.weapons.has_method("shot_delay_ratio"):
			var sr: float = float(p.weapons.shot_delay_ratio())
			if sr > 0.01:
				cd_ratio = sr
				spread_extra = 2.5 * sr
				var wid: String = p.weapons.current_id()
				cd_col = Color("6ee8ff") if wid == "sniper" else Color("ffd36b")
				cd_lbl = "KOKANG" if wid == "sniper" else "POMPA"

	var g0 := 3.0 + spread_extra
	var g1 := 9.0 + spread_extra
	# Outline gelap 3px di belakang palang
	draw_line(Vector2(-g1, 0), Vector2(-g0, 0), out, 3.0)
	draw_line(Vector2(g0, 0), Vector2(g1, 0), out, 3.0)
	draw_line(Vector2(0, -g1), Vector2(0, -g0), out, 3.0)
	draw_line(Vector2(0, g0), Vector2(0, g1), out, 3.0)
	# Garis reticle terang tajam
	var rcol := hi if cd_ratio <= 0.01 else hi.lerp(cd_col, 0.45)
	draw_line(Vector2(-(g1 - 1.0), 0), Vector2(-(g0 + 1.0), 0), rcol, 1.0)
	draw_line(Vector2(g0 + 1.0, 0), Vector2(g1 - 1.0, 0), rcol, 1.0)
	draw_line(Vector2(0, -(g1 - 1.0)), Vector2(0, -(g0 + 1.0)), rcol, 1.0)
	draw_line(Vector2(0, g0 + 1.0), Vector2(0, g1 - 1.0), rcol, 1.0)
	# Titik bidik merah terang
	draw_rect(Rect2(-1.5, -1.5, 3, 3), out)
	draw_rect(Rect2(-1, -1, 2, 2), Color("ff4754") if cd_ratio <= 0.01 else cd_col)

	# Bar cooldown ringkas di bawah crosshair (mengisi dari kiri ke kanan hingga siap!)
	if cd_ratio > 0.01:
		var br := Rect2(-14.0, 12.0, 28.0, 4.0)
		draw_rect(br.grow(1.0), out)
		draw_rect(br, Color(0.08, 0.10, 0.14, 0.92))
		draw_rect(Rect2(br.position.x, br.position.y, br.size.x * (1.0 - cd_ratio), br.size.y), cd_col)
		if cd_lbl != "" and _font != null:
			draw_string(_font, Vector2(-24.0, 23.0) + Vector2(1, 1), cd_lbl, HORIZONTAL_ALIGNMENT_CENTER, 48.0, 6, Color(0, 0, 0, 0.92))
			draw_string(_font, Vector2(-24.0, 23.0), cd_lbl, HORIZONTAL_ALIGNMENT_CENTER, 48.0, 6, cd_col)
	if sub_ratio > 0.01:
		var sy := 25.0 if cd_ratio > 0.01 else 12.0
		var sr := Rect2(-12.0, sy, 24.0, 3.0)
		draw_rect(sr.grow(1.0), out)
		draw_rect(sr, Color(0.08, 0.10, 0.14, 0.92))
		draw_rect(Rect2(sr.position.x, sr.position.y, sr.size.x * (1.0 - sub_ratio), sr.size.y), sub_col)
