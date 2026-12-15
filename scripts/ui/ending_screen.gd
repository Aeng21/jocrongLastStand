extends CanvasLayer
## Layar TAMAT kampanye: muncul setelah boss final (Mbah Mulyono) dikalahkan.
## "Lanjut Main" = lanjut ke siklus berikutnya (checkpoint wave berikutnya sudah tersimpan),
## "Ke Menu" = kembali ke menu utama. Tampilan sementara; gambar ilustrasi menyusul.

const UI := preload("res://scripts/ui/ui_util.gd")
const SpriteLib := preload("res://scripts/components/sprite_lib.gd")
const MENU := "res://scenes/ui/main_menu.tscn"
const ENDING_ART := "res://assets/visuals/ui/ending_tamat.png"

func _ready() -> void:
	name = "Ending"
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	Fx.reset_time()
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.06, 0.88)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var vb := UI.panel(self, Vector2(420, 300))
	var art_tex := SpriteLib.get_tex(ENDING_ART)
	if art_tex != null:
		var art := TextureRect.new()
		art.texture = art_tex
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2(272, 153)
		art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(art)
	var t := UI.label(vb, "TAMAT", 24, UI.COL_ACCENT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var s := UI.label(vb, "Mbah Mulyono ketiduran.\nArena akhirnya sunyi... untuk sekarang.", 12, Color("dce4f2"))
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var d := UI.label(vb, "Kesulitan: %s" % Progress.difficulty_name(), 10, Color("9aa8bd"))
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.divider(vb)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	vb.add_child(row)
	var go_on := UI.button(row, "Lanjut Main", _continue, 13)
	UI.button(row, "Ke Menu", _menu, 13)
	go_on.grab_focus()
	Sfx.play_jingle("victory")

## Lanjut ke siklus berikutnya (musuh lebih kuat).
func _continue() -> void:
	get_tree().paused = false
	Fx.reset_time()
	var a := get_tree().get_first_node_in_group("arena")
	if a and a.get("hud"):
		a.hud.show_message("SIKLUS BERIKUTNYA\nMusuh lebih kuat. Semoga Mbah tidak bangun.", 4.0)
	queue_free()

func _menu() -> void:
	Progress.dev_mode = false
	get_tree().paused = false
	Fx.reset_time()
	get_tree().change_scene_to_file(MENU)
