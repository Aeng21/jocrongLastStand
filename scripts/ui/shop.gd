extends CanvasLayer
## Pedagang jalanan: beli item/heal, upgrade senjata & perisai, lengkap dengan potret & dialog bicara.
## Game berhenti selama toko terbuka.

const UI := preload("res://scripts/ui/ui_util.gd")
const SpriteLib := preload("res://scripts/components/sprite_lib.gd")

const GREET_LINES := [
	"Heh... selamat datang di lapak gelapku, orang asing.",
	"Bazoka di rak belakang? Cuma pajangan. Jangan memintanya.",
	"Jangan tanya dari mana asal barang ini. Pilih saja yang kau butuh.",
	"Hujan deras begini waktu paling aman untuk bertransaksi...",
	"Uangmu cukup tebal malam ini. Mau memperkuat persenjataanmu?",
]
const LOW_HP_LINES := [
	"Tanganmu gemetar, kawan... beli Heal sebelum malam ini menelanmu.",
	"Luka separah itu? Ambil obat dulu sebelum melangkah keluar.",
]
const BROKE_LINES := [
	"Kantongmu kosong... lihat-lihat saja dulu, termasuk bazoka yang tak kujual itu.",
	"Datanglah lagi saat kau punya uang. Nyawa tidak dibeli dengan utang.",
]
const BUY_HEAL_LINES := [
	"Pilihan bijak. Pelanggan mati tidak bisa kembali membeli.",
	"Simpan baik-baik. Malam ini masih panjang...",
]
const BUY_GRENADE_LINES := [
	"Hati-hati dengan pinnya... ledakannya tidak kenal kawan.",
	"Barang bagus. Cukup untuk membubarkan kerumunan di luar sana.",
]
const BUY_SHIELD_LINES := [
	"Pelat baja pasar gelap. Cukup kuat menahan hantaman terberat.",
	"Pertahanan yang solid... kau akan membutuhkannya sebentar lagi.",
]
const BAZOOKA_SALE_LINE := "...Baiklah. Kau sudah membuktikan diri. Bazokanya kujual. Tapi tidak murah."
const BUY_BAZOOKA_LINES := [
	"Hati-hati... satu tembakan, satu nyawa. Siapa pun itu.",
	"Jangan bilang siapa-siapa kau dapat ini dariku.",
	"Pajanganku yang paling berharga... pakai dengan bijak.",
]
const BUY_WEAPON_LINES := [
	"Heh... sekarang senjatamu terdengar jauh lebih mematikan.",
	"Racikan khusus dariku. Musuhmu takkan sempat berkedip.",
	"Transaksi yang memuaskan. Nikmati tenaga barunya...",
]

var _list: VBoxContainer
var _scroll: ScrollContainer
var _money: Label
var _speech_label: Label
var _portrait: TextureRect
var _player: Node

# State ketikan dialog & suara bicara pedagang
var _full_line := ""
var _shown_chars := 0.0
var _last_blip_char := -1
var _talk_t := 0.0

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_to_group("shop")
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.05, 0.74)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var vb := UI.panel(self, Vector2(560, 326))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	vb.add_child(head)
	var title := UI.label(head, "PEDAGANG GELAP — LAPAK SENJATA", 15, Color("ffd36b"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_money = UI.label(head, "", 15, Color("ffe36b"))
	UI.button(head, "Tutup (Esc)", close, 12)
	UI.divider(vb, Color(1.0, 0.82, 0.42, 0.45))

	# Kotak dialog pedagang dengan potret & teks ketik bersuara
	var talk_panel := PanelContainer.new()
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.07, 0.09, 0.14, 0.94)
	tsb.border_color = Color(0.95, 0.78, 0.38, 0.55)
	tsb.set_border_width_all(1)
	tsb.content_margin_left = 8
	tsb.content_margin_right = 10
	tsb.content_margin_top = 4
	tsb.content_margin_bottom = 4
	talk_panel.add_theme_stylebox_override("panel", tsb)
	vb.add_child(talk_panel)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 10)
	talk_panel.add_child(th)

	var pbox := Control.new()
	pbox.custom_minimum_size = Vector2(36, 40)
	th.add_child(pbox)
	_portrait = TextureRect.new()
	_portrait.texture = SpriteLib.get_tex("res://assets/visuals/env/merchant.png")
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.size = Vector2(36, 40)
	pbox.add_child(_portrait)

	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 1)
	th.add_child(tv)
	UI.label(tv, "PEDAGANG MISTERIUS", 9, Color("e65560"))
	_speech_label = UI.label(tv, "", 11, Color("f4f6ff"))
	_speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech_label.custom_minimum_size = Vector2(0, 26)

	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(536, 206)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_scroll)
	# Margin kanan supaya tombol harga tidak tertutup scrollbar vertikal.
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 14)
	_scroll.add_child(pad)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(_list)
	Progress.changed.connect(_refresh_money)

func _process(delta: float) -> void:
	if not visible:
		return
	var total := _full_line.length()
	if int(_shown_chars) < total:
		_talk_t += delta
		_shown_chars = minf(_shown_chars + delta * 42.0, float(total))
		var cur_i := int(_shown_chars)
		_speech_label.text = "\"%s\"" % _full_line.substr(0, cur_i)
		# Efek bunyi bicara tiap ~3 karakter huruf
		if cur_i - _last_blip_char >= 3 and cur_i > 0:
			var ch := _full_line.substr(cur_i - 1, 1)
			if ch != " " and ch != "." and ch != ",":
				Sfx.play("merchant_talk", -11.0, randf_range(0.88, 1.18))
				_last_blip_char = cur_i
		if _portrait:
			_portrait.position.y = -absf(sin(_talk_t * 22.0)) * 2.5
	elif _portrait:
		_portrait.position.y = move_toward(_portrait.position.y, 0.0, delta * 24.0)

func _say(line: String, greet := false) -> void:
	_full_line = line
	_shown_chars = 0.0
	_last_blip_char = -3
	_talk_t = 0.0
	_speech_label.text = "\"\""
	if greet:
		Sfx.play("merchant_greet", -7.0, randf_range(0.95, 1.08))

func _pick_greeting() -> String:
	# Pertama kali bazoka dijual (kampanye: setelah Matron), pedagang mengumumkannya
	if Progress.bazooka_for_sale() and not bool(Progress.run.get("bazooka_announced", false)) and Progress.is_campaign():
		Progress.run["bazooka_announced"] = true
		return BAZOOKA_SALE_LINE
	if _player != null and _player.health.current <= _player.health.max_health * 0.45:
		return String(LOW_HP_LINES[randi() % LOW_HP_LINES.size()])
	if Progress.money < 60:   # kurang dari Rp 60.000
		return String(BROKE_LINES[randi() % BROKE_LINES.size()])
	return String(GREET_LINES[randi() % GREET_LINES.size()])

func open() -> void:
	_player = get_tree().get_first_node_in_group("player")
	_rebuild()
	visible = true
	get_tree().paused = true
	Stats.on_shop_open()
	_say(_pick_greeting(), true)

func close() -> void:
	visible = false
	get_tree().paused = false
	var mer := get_tree().get_first_node_in_group("merchant")
	if mer != null and mer.has_method("say_farewell"):
		mer.say_farewell()

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()

func _refresh_money() -> void:
	_money.text = Progress.rp(Progress.money)

func _row(text: String, price: int, action: Callable, maxed := false, react_lines: Array = []) -> void:
	var h := HBoxContainer.new()
	_list.add_child(h)
	var l := UI.label(h, text, 12)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	var b := UI.button(h, "MAX" if maxed else Progress.rp(price), func():
		action.call()
		Sfx.play("pickup", -6.0)
		if not react_lines.is_empty():
			_say(String(react_lines[randi() % react_lines.size()]))
		_rebuild.call_deferred(), 12)
	b.custom_minimum_size.x = 104.0
	b.disabled = maxed or Progress.money < price

func _rebuild() -> void:
	var keep := _scroll.scroll_vertical
	UI.clear(_list)
	_refresh_money()
	UI.label(_list, "PERSEDIAAN", 13, Color("ffd36b"))
	var diff_l := UI.label(_list, "Tingkat: %s" % Progress.difficulty_name(), 11, Color("ffe36b"))
	diff_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var note := UI.label(_list, "Amunisi tidak dijual: ambil dari musuh dan persediaan antar-wave.", 11, Color("9aa3ad"))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for type in ["heal", "frag", "flash"]:
		var nm: String = GameConfig.ITEMS[type].name
		var react := BUY_HEAL_LINES if type == "heal" else BUY_GRENADE_LINES
		_row("%s %s   (punya %d/%d)" % [nm, "item" if type == "heal" else "grenade",
			_player.inventory.count(type), _player.inventory.capacity(type)],
			Progress.item_price(type), func(): Progress.buy_item(_player, type), false, react)
	_row("Pulihkan HP penuh%s" % ("   (sudah dibeli jeda ini)" if Progress.full_heal_used else "   (1x per jeda)"),
		Progress.full_heal_price(), func(): Progress.buy_full_heal(_player), Progress.full_heal_used, BUY_HEAL_LINES)
	if Progress.bazooka_for_sale():
		UI.label(_list, "")
		var bz_card := PanelContainer.new()
		bz_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bsb := UI._make_box(Color(0.075, 0.105, 0.072, 0.94), Color(0.56, 0.82, 0.24, 0.72), 1, 2, 8, 5)
		bsb.border_width_left = 3
		bz_card.add_theme_stylebox_override("panel", bsb)
		_list.add_child(bz_card)
		var bz_row := HBoxContainer.new()
		bz_row.add_theme_constant_override("separation", 10)
		bz_row.alignment = BoxContainer.ALIGNMENT_CENTER
		bz_card.add_child(bz_row)
		var bz_box := PanelContainer.new()
		bz_box.custom_minimum_size = Vector2(58, 28)
		bz_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bz_box.add_theme_stylebox_override("panel", UI._make_box(Color(0.035, 0.044, 0.052, 0.98), Color("8fd13a"), 1, 2, 4, 4))
		bz_row.add_child(bz_box)
		var bz_pic := TextureRect.new()
		bz_pic.texture = SpriteLib.get_tex("res://assets/visuals/weapons/bazooka.png")
		bz_pic.custom_minimum_size = Vector2(48, 18)
		bz_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bz_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bz_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bz_box.add_child(bz_pic)
		var bz_info := VBoxContainer.new()
		bz_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bz_info.add_theme_constant_override("separation", 1)
		bz_row.add_child(bz_info)
		var bz_t := UI.label(bz_info, "BAZOKA (dulu pajangan)", 12, Color("b8f070"))
		bz_t.add_theme_font_override("font", UI.title_font())
		var bn := UI.label(bz_info, "Sekali pakai. Kena langsung = mati seketika, termasuk boss (kecuali boss terakhir: 1 fase hancur). Boss yang dibazoka hanya memberi 50%% uang. [%s] angkat, klik kiri tembak." % Settings.action_text("bazooka"), 9, Color("b8c4b8"))
		bn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var full := Progress.bazooka >= int(GameConfig.BAZOOKA.max_carry) or Progress.bazooka_unlimited()
		var bought := Progress.bazooka_bought_wave == Balance.current_wave()
		var why := "   (dibawa %d/%d)" % [Progress.bazooka, int(GameConfig.BAZOOKA.max_carry)]
		if bought:
			why = "   (sudah dibeli jeda ini)"
		_row("Bazoka" + why, Progress.bazooka_price(), func(): Progress.buy_bazooka(), full or bought, BUY_BAZOOKA_LINES)
	UI.label(_list, "")
	UI.label(_list, "PERISAI", 13, Color("ffd36b"))
	var ss := Progress.shield_stats()
	UI.label(_list, "Meter %d  |  isi ulang %.0f/detik (jeda %.1f dtk)" % [int(ss.max), float(ss.regen), float(ss.delay)], 11, Color("9aa3ad"))
	for key in GameConfig.SHIELD_UPGRADES:
		var su: Dictionary = GameConfig.SHIELD_UPGRADES[key]
		var scost := Progress.upgrade_cost("shield", key)
		var slv := Progress.level("shield", key)
		_row("   %s  Lv %d/%d  (+%d%% tiap level)" % [su.name, slv, int(su.max), int(round(float(su.per_level) * 100.0))],
			maxi(scost, 0), func(): Progress.buy_upgrade("shield", key), scost < 0, BUY_SHIELD_LINES)
	UI.label(_list, "")
	UI.label(_list, "UPGRADE SENJATA", 13, Color("ffd36b"))
	for id in Settings.slots:
		UI.label(_list, String(GameConfig.WEAPONS[id].name), 12, Color("9ee8ff"))
		for key in GameConfig.UPGRADES:
			var u: Dictionary = GameConfig.UPGRADES[key]
			var cost := Progress.upgrade_cost(id, key)
			var lv := Progress.level(id, key)
			_row("   %s  Lv %d/%d  (+%d%% tiap level)" % [u.name, lv, int(u.max), int(round(float(u.per_level) * 100.0))],
				maxi(cost, 0), func(): Progress.buy_upgrade(id, key), cost < 0, BUY_WEAPON_LINES)
	_scroll.set_deferred("scroll_vertical", keep)
