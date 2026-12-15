extends Node
## Mendaftarkan input action lewat kode agar project.godot tetap bersih.
## Nilai default ada di sini; pemain bisa mengubah tombol (lihat Settings.rebind) dan
## mengembalikannya ke default (Settings.reset_bindings).

const KEYS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_W, KEY_UP],
	"crouch": [KEY_S, KEY_DOWN],
	"dash": [KEY_SHIFT, KEY_X],   # X alternatif (Shift 5x memicu Sticky Keys di Windows)
	"reload": [KEY_R],
	"weapon_1": [KEY_1],
	"weapon_2": [KEY_2],
	"weapon_3": [KEY_3],
	"weapon_4": [KEY_4],
	"item_heal": [KEY_Q],
	"throw_grenade": [KEY_E],       # ketuk = lempar granat ke depan kaki, tahan = bidik kursor (dekat pedagang: E = dagang)
	"grenade_swap": [KEY_F],        # ganti jenis granat (frag <-> flash)
	"interact": [KEY_E],            # ketuk dekat pedagang = dagang
	"weapon_wheel": [KEY_SPACE],    # ketuk = senjata sebelumnya, tahan + geser mouse = roda senjata (saat jeda: mulai wave)
	"next_wave": [KEY_SPACE],       # Spasi = mulai wave berikutnya (saat jeda)
	"ulti": [KEY_V],                # aktifkan Mode Murka saat bar penuh
	"bazooka": [KEY_G],             # angkat/simpan bazoka (klik kiri = tembak saat terangkat)
	"melee": [KEY_C],               # tebas pisau tanpa perisai (Mouse 4 = cadangan)
	"pause": [KEY_ESCAPE],
	"debug_hurt": [KEY_F1],
	"debug_heal": [KEY_F2],
	"debug_ammo": [KEY_K],
}

const MOUSE := {
	"shoot": [MOUSE_BUTTON_LEFT],
	"melee": [MOUSE_BUTTON_XBUTTON1],       # Mouse 4 = cadangan tombol pisau
	"block": [MOUSE_BUTTON_RIGHT],          # tahan klik kanan = perisai (klik kiri saat perisai naik = tebas balik)
	"weapon_next": [MOUSE_BUTTON_WHEEL_UP],
	"weapon_prev": [MOUSE_BUTTON_WHEEL_DOWN],
}

## Aksi yang boleh diubah pemain: [aksi, nama tampilan]. Urutan = urutan di menu.
## Aksi yang berbagi tombol (lihat SHARED) digabung dalam 1 baris agar selalu sinkron & tidak bentrok.
const REBINDABLE := [
	["move_left", "Gerak kiri"],
	["move_right", "Gerak kanan"],
	["jump", "Lompat"],
	["crouch", "Menunduk"],
	["dash", "Dash"],
	["shoot", "Tembak"],
	["weapon_wheel", "Ganti senjata / Mulai wave"],
	["weapon_1", "Shortcut senjata 1 (Handgun/TMP)"],
	["weapon_2", "Shortcut senjata 2 (Shotgun/Sniper)"],
	["weapon_3", "Shortcut senjata 3 (TMP)"],
	["weapon_4", "Shortcut senjata 4 (Sniper)"],
	["melee", "Pisau"],
	["block", "Perisai"],
	["reload", "Reload"],
	["item_heal", "Heal"],
	["interact", "Interaksi / Granat"],
	["grenade_swap", "Ganti jenis granat"],
	["ulti", "Mode Murka (ulti)"],
	["bazooka", "Bazoka (angkat / simpan)"],
]

## Keterangan tetap (tidak bisa diubah) yang ditampilkan di menu tombol.
const INFO_LINES := [
	"Perisai: tahan tombolnya. Saat perisai terangkat, Tembak (Klik Kiri) = tebas pisau balik",
	"Blok sempurna: angkat perisai tepat sebelum kena. Spam perisai tidak memberi blok sempurna",
	"Ganti senjata: ketuk = kembali ke senjata sebelumnya, tahan + geser mouse = roda (waktu melambat sebentar)",
	"Saat jeda antar-wave, tombol Ganti senjata = mulai wave berikutnya",
	"Interaksi / Granat: dekat pedagang = dagang, selain itu = lempar granat",
	"S dua kali = turun dari platform   |   Roda mouse = ganti senjata",
	"Mode Murka: Klik Kiri = tebas kipas tepat ke arah mouse; di udara + S + Klik Kiri = hantam tanah",
	"Mode Murka: tombol Perisai = tarik rantai   |   Tembak + Perisai = putaran   |   Dash = dash tebas",
	"Esc = jeda   |   F11 = layar penuh",
]

## Aksi yang boleh berbagi tombol yang sama (tidak saling menukar saat diubah).
const SHARED := [["throw_grenade", "interact"], ["weapon_wheel", "next_wave"]]
## Pasangan aksi yang digabung jadi 1 baris di menu (selalu berubah bersamaan).
const SYNCED := [["throw_grenade", "interact"], ["weapon_wheel", "next_wave"]]

const CURSOR_IDLE_PATH := "res://assets/visuals/ui/cursors/cursor_drumstick_idle.png"
const CURSOR_HOVER_PATH := "res://assets/visuals/ui/cursors/cursor_drumstick_hover.png"
const CURSOR_CLICK_PATH := "res://assets/visuals/ui/cursors/cursor_drumstick_click.png"
const CURSOR_HOTSPOT := Vector2(4, 4)

var _cur_idle: Resource
var _cur_hover: Resource
var _cur_click: Resource
var _cursor_pressed := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var actions := {}
	for a in KEYS:
		actions[a] = true
	for a in MOUSE:
		actions[a] = true
	for action in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for ev in default_events(action):
			InputMap.action_add_event(action, ev)
	_init_menu_cursors()

func _init_menu_cursors() -> void:
	_cur_idle = load(CURSOR_IDLE_PATH)
	_cur_hover = load(CURSOR_HOVER_PATH)
	_cur_click = load(CURSOR_CLICK_PATH)
	_apply_menu_cursors(false)

func _apply_menu_cursors(pressed: bool) -> void:
	_cursor_pressed = pressed
	if pressed and _cur_click != null:
		Input.set_custom_mouse_cursor(_cur_click, Input.CURSOR_ARROW, CURSOR_HOTSPOT)
		Input.set_custom_mouse_cursor(_cur_click, Input.CURSOR_POINTING_HAND, CURSOR_HOTSPOT)
		return
	if _cur_idle != null:
		Input.set_custom_mouse_cursor(_cur_idle, Input.CURSOR_ARROW, CURSOR_HOTSPOT)
	if _cur_hover != null:
		Input.set_custom_mouse_cursor(_cur_hover, Input.CURSOR_POINTING_HAND, CURSOR_HOTSPOT)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not _cursor_pressed:
				_apply_menu_cursors(true)
		elif _cursor_pressed:
			_apply_menu_cursors(false)

## Event bawaan sebuah aksi (tombol keyboard dulu, lalu tombol mouse).
func default_events(action: String) -> Array:
	var out: Array = []
	for key in KEYS.get(action, []):
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		out.append(ev)
	for button in MOUSE.get(action, []):
		var ev := InputEventMouseButton.new()
		ev.button_index = button
		out.append(ev)
	return out
