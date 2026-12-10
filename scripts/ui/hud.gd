extends CanvasLayer
## HUD: pembungkus tipis. Semua gambar ada di hud_view.gd; di sini hanya pesan tengah layar.

@onready var message: Label = $Root/Message
@onready var view = $Root/View

var _msg_left := 0.0

func bind_player(p) -> void:
	view.player = p

func bind_waves(wm) -> void:
	view.waves = wm
	wm.boss_spawned.connect(bind_boss)

func bind_boss(b) -> void:
	view.boss = b

func _process(delta: float) -> void:
	if _msg_left > 0.0:
		_msg_left -= delta
		if _msg_left <= 0.0:
			message.text = ""

## seconds = 0 berarti tampil terus.
func show_message(text: String, seconds := 0.0) -> void:
	message.text = text
	_msg_left = seconds
