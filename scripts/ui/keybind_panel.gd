extends VBoxContainer
## Daftar tombol yang bisa diubah. Klik tombol sebuah aksi, lalu tekan tombol/klik mouse baru
## (Esc membatalkan). Hasil tersimpan otomatis lewat Settings.rebind.

const UI := preload("res://scripts/ui/ui_util.gd")

signal bindings_changed

var _waiting := ""
var _buttons := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_constant_override("separation", 3)
	refresh()

func refresh() -> void:
	_waiting = ""
	_buttons.clear()
	UI.clear(self)
	for pair in InputSetup.REBINDABLE:
		var action: String = pair[0]
		var row := HBoxContainer.new()
		add_child(row)
		var l := UI.label(row, String(pair[1]), 11)
		l.custom_minimum_size.x = 192.0
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b := UI.button(row, Settings.panel_action_text(action), func(): _listen(action), 11)
		b.custom_minimum_size.x = 132.0
		_buttons[action] = b
	UI.label(self, "")
	for line in InputSetup.INFO_LINES:
		var info := UI.label(self, String(line), 10, Color("9aa3ad"))
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.custom_minimum_size.x = 340.0

func _listen(action: String) -> void:
	if _waiting != "" and _buttons.has(_waiting):
		_buttons[_waiting].text = Settings.panel_action_text(_waiting)
	_waiting = action
	_buttons[action].text = "Tekan tombol..."

func _input(event: InputEvent) -> void:
	if _waiting == "" or not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			_buttons[_waiting].text = Settings.panel_action_text(_waiting)
			_waiting = ""
		else:
			var ev := InputEventKey.new()
			ev.physical_keycode = event.physical_keycode
			_finish(ev)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE,
				MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]:
			var ev := InputEventMouseButton.new()
			ev.button_index = event.button_index
			_finish(ev)
			get_viewport().set_input_as_handled()

func _finish(ev: InputEvent) -> void:
	var action := _waiting
	_waiting = ""
	Settings.rebind(action, ev)
	for a in _buttons:   # aksi lain bisa ikut berubah (tukar tombol)
		_buttons[a].text = Settings.panel_action_text(a)
	bindings_changed.emit()
