extends Node
## Efek suara: file audio asli bila ada, selain itu suara sintetis (dibuat dari kode) sebagai cadangan.
## F12: taruh file di assets/audio/sfx/<nama>.ogg|.wav|.mp3 (nama = id suara, lihat SFX_IDS / _build())
## dan musik di MUSIC di bawah. File yang belum ada otomatis memakai cadangan, jadi bisa diganti bertahap.
## Sumber & lisensi tiap file dicatat di CREDITS.md.

const SFX_DIR := "res://assets/audio/sfx/"

const RATE := 22050
var _sounds := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
## Musik per suasana: layar judul, arena wave, dan menu (ESC / F3).
const MUSIC := {
	"title": "res://assets/audio/start_game.mp3",
	"start_game": "res://assets/audio/start_game.mp3",
	"start_game2": "res://assets/audio/start_game2.mp3",
	"fight": "res://assets/audio/fight_game.mp3",
	"menu": "res://assets/audio/backsound_menu.mp3",
	# F12: lagu baru (belum ada file = memakai MUSIC_FALLBACK)
	"boss": "res://assets/audio/music/boss.ogg",
	"boss_final": "res://assets/audio/music/boss_final.ogg",
	"tutorial": "res://assets/audio/music/tutorial.ogg",
	"endless": "res://assets/audio/music/endless.ogg",
	"victory": "res://assets/audio/music/victory_jingle.ogg",
	"gameover": "res://assets/audio/music/gameover_jingle.ogg",
}
const MUSIC_FALLBACK := {"boss": "fight", "boss_final": "boss", "tutorial": "menu", "endless": "fight"}
## Jingle pendek: diputar sekali di atas musik (tidak mengganti lagu).
const JINGLES := ["victory", "gameover"]
const BGM_MAX_DB := 6.0
var _bgm := AudioStreamPlayer.new()
var _rain := AudioStreamPlayer.new()
var _rain_stream: AudioStreamWAV
var _rain_base_db := -17.0
var _music_id := ""
var _music_streams := {}
var _music_pos := {}   # posisi terakhir tiap lagu (untuk melanjutkan musik arena setelah menu)
var _jingles := {}
var _jingle := AudioStreamPlayer.new()
var _file_sfx := {}    # id -> true bila suara itu memakai file asli (untuk halaman uji suara)

func _ready() -> void:
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_build()
	_setup_bgm()
	_setup_rain()

func _setup_rain() -> void:
	add_child(_rain)
	_rain_stream = _synth_rain(2.4)
	_rain.stream = _rain_stream
	Settings.sfx_changed.connect(_apply_sfx_volume)
	_apply_sfx_volume()

func set_rain(active: bool, vol_db := -17.0) -> void:
	_rain_base_db = vol_db
	_apply_sfx_volume()
	if active:
		if not _rain.playing:
			_rain.play()
	else:
		if _rain.playing:
			_rain.stop()

func _sfx_db_offset() -> float:
	return -80.0 if Settings.sfx_volume <= 0.001 else linear_to_db(Settings.sfx_volume)

func _apply_sfx_volume() -> void:
	_rain.volume_db = _rain_base_db + _sfx_db_offset()

func _setup_bgm() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # musik tetap jalan saat game dijeda
	add_child(_bgm)
	Settings.bgm_changed.connect(_apply_bgm_volume)
	Settings.title_music_changed.connect(_on_title_music_changed)
	_apply_bgm_volume()
	for id in MUSIC:
		if not ResourceLoader.exists(MUSIC[id]):
			continue
		var stream := load(MUSIC[id])
		if id in JINGLES:
			_jingles[id] = stream
			continue
		if stream is AudioStreamMP3 or stream is AudioStreamOggVorbis:
			stream.loop = true
		_music_streams[id] = stream
	add_child(_jingle)

func _on_title_music_changed() -> void:
	if _music_id in Settings.TITLE_MUSICS or _music_id == "title":
		play_music("title", false)

## Lagu yang benar-benar diputar untuk id (mengikuti MUSIC_FALLBACK bila file belum ada).
func resolve_music(id: String) -> String:
	if id == "title":
		var chosen := String(Settings.title_music)
		if _music_streams.has(chosen):
			return chosen
		if _music_streams.has("start_game"):
			return "start_game"
	var guard := 0
	while not _music_streams.has(id) and MUSIC_FALLBACK.has(id) and guard < 4:
		id = String(MUSIC_FALLBACK[id])
		guard += 1
	return id

func play_jingle(id: String) -> void:
	if _jingles.has(id):
		_jingle.stream = _jingles[id]
		_jingle.volume_db = _bgm.volume_db
		_jingle.play()

func has_file_sfx(id: String) -> bool:
	return _file_sfx.has(id)

func sound_ids() -> Array:
	var out: Array = _sounds.keys()
	for k in ALIASES:
		if not out.has(k):
			out.append(k)
	out.sort()
	return out

## Ganti lagu latar. resume = lanjutkan dari posisi terakhir lagu itu diputar.
func play_music(id: String, resume := false) -> void:
	id = resolve_music(id)
	if id == _music_id and _bgm.playing:
		return
	if _music_id != "" and _bgm.playing:
		_music_pos[_music_id] = _bgm.get_playback_position()
	_music_id = id
	if not _music_streams.has(id):
		_bgm.stop()
		return
	_bgm.stream = _music_streams[id]
	_bgm.play(_music_pos.get(id, 0.0) if resume else 0.0)

func current_music() -> String:
	return _music_id

## Dipanggil menu jeda (ESC) & panel develop (F3): buka = lagu menu, tutup = lanjutkan lagu arena.
func set_menu_music(open: bool) -> void:
	if open:
		_arena_music = _music_id if _music_id != "menu" else _arena_music
		play_music("menu")
	elif _music_id == "menu":
		play_music(_arena_music if _arena_music != "" else "fight", true)

var _arena_music := ""

func _apply_bgm_volume() -> void:
	_bgm.volume_db = -80.0 if Settings.bgm_volume <= 0.001 else (linear_to_db(Settings.bgm_volume) + BGM_MAX_DB)

func play(sound: String, vol_db := 0.0, pitch := 1.0) -> void:
	if not _sounds.has(sound) and ALIASES.has(sound):
		sound = String(ALIASES[sound])
	if not _sounds.has(sound) or Settings.sfx_volume <= 0.001:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _sounds[sound]
	p.volume_db = vol_db + _sfx_db_offset()
	p.pitch_scale = pitch + randf_range(-0.05, 0.05)
	p.play()

func _build() -> void:
	#                       dur   noiseAmp noiseDecay f0   sweep toneAmp toneDecay
	_sounds["shot_handgun"] = _synth(0.16, 0.9, 30.0, 220.0, 18.0, 0.6, 22.0)
	_sounds["shot_tmp"] = _synth(0.10, 0.8, 45.0, 260.0, 25.0, 0.4, 35.0)
	_sounds["shot_shotgun"] = _synth(0.35, 1.0, 12.0, 110.0, 10.0, 0.8, 9.0)
	_sounds["shot_sniper"] = _synth(0.50, 0.9, 8.0, 90.0, 6.0, 0.9, 6.0)
	_sounds["reload"] = _synth(0.12, 0.5, 40.0, 900.0, 0.0, 0.3, 40.0)
	_sounds["reload_step"] = _synth(0.06, 0.35, 65.0, 1150.0, 10.0, 0.35, 55.0)
	_sounds["reload_rack"] = _synth(0.11, 0.55, 32.0, 720.0, 8.0, 0.4, 30.0)
	_sounds["empty"] = _synth(0.06, 0.2, 60.0, 500.0, 0.0, 0.4, 60.0)
	_sounds["switch"] = _synth(0.08, 0.3, 50.0, 600.0, 0.0, 0.3, 50.0)
	_sounds["hit"] = _synth(0.08, 0.7, 50.0, 300.0, 20.0, 0.3, 40.0)
	_sounds["enemy_death"] = _synth(0.45, 0.6, 6.0, 160.0, 3.0, 0.7, 5.0)
	_sounds["parry"] = _synth(0.25, 0.15, 20.0, 1400.0, 0.0, 0.7, 10.0)
	_sounds["dash"] = _synth(0.18, 0.5, 8.0, 0.0, 0.0, 0.0, 0.0)
	_sounds["jump"] = _synth(0.12, 0.0, 0.0, 320.0, 0.0, 0.4, 14.0)
	_sounds["hurt"] = _synth(0.30, 0.6, 8.0, 140.0, 6.0, 0.8, 7.0)
	_sounds["pickup"] = _synth(0.15, 0.0, 0.0, 880.0, 0.0, 0.5, 12.0)
	_sounds["explosion"] = _synth(0.80, 1.0, 4.0, 70.0, 3.0, 0.9, 3.0)
	_sounds["flash"] = _synth(0.40, 0.4, 5.0, 2000.0, 0.0, 0.5, 6.0)
	_sounds["throw"] = _synth(0.10, 0.4, 20.0, 0.0, 0.0, 0.0, 0.0)
	_sounds["wave"] = _synth(0.60, 0.0, 0.0, 196.0, 0.0, 0.6, 3.0)
	_sounds["roar"] = _synth(0.80, 0.5, 3.0, 60.0, 1.0, 0.9, 2.0)
	_sounds["enemy_shot"] = _synth(0.15, 0.5, 25.0, 500.0, 12.0, 0.5, 20.0)
	# ancang-ancang musuh: desis tipis (serangan biasa) & gemuruh berat (serangan fatal)
	_sounds["enemy_windup"] = _synth(0.12, 0.35, 28.0, 640.0, 0.0, 0.25, 24.0)
	_sounds["enemy_windup_fatal"] = _synth(0.55, 0.45, 4.0, 82.0, 0.0, 0.85, 3.0)
	_sounds["thunder_near"] = _synth_thunder(2.6, 1.0)
	_sounds["thunder_far"] = _synth_thunder(2.3, 0.55)
	_sounds["merchant_talk"] = _synth_voice(0.065, 138.0, 0.96)
	_sounds["merchant_greet"] = _synth_voice(0.16, 132.0, 1.12)
	_sounds["shutter_close"] = _synth_shutter(0.42, true)
	_sounds["shutter_open"] = _synth_shutter(0.46, false)
	_sounds["fury_roar"] = _synth_fury_roar(0.55)
	_sounds["fury_chain"] = _synth_fury_chain(0.22)
	_sounds["fury_slash"] = _synth_fury_slash(0.18, false)
	_sounds["fury_heavy"] = _synth_fury_slash(0.30, true)
	_sounds["fury_spin"] = _synth_fury_spin(0.38)
	_sounds["fury_slam"] = _synth_fury_slam(0.36)
	_load_file_overrides()

## Suara baru F12 yang belum punya versi sintetis sendiri: pakai suara lama ini sampai filenya ada.
const ALIASES := {
	"bazooka_launch": "explosion", "bazooka_explode": "explosion", "headshot": "hit", "block": "hit",
	"shield_break": "explosion", "coin": "pickup", "ammo_pickup": "pickup", "perk_pick": "parry",
	"achievement": "pickup", "boss_phase": "roar", "boss_death": "explosion", "ui_click": "switch",
	"ui_hover": "switch", "ui_back": "switch",
}

## File asli di assets/audio/sfx/ menggantikan suara sintetis dengan id yang sama.
func _load_file_overrides() -> void:
	var ids: Array = _sounds.keys()
	for a in ALIASES:
		if not ids.has(a):
			ids.append(a)
	for id in ids:
		for ext in [".ogg", ".wav", ".mp3"]:
			var path: String = SFX_DIR + String(id) + ext
			if ResourceLoader.exists(path):
				_sounds[id] = load(path)
				_file_sfx[id] = true
				break

func _synth_shutter(dur: float, closing: bool) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var lp := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / maxf(dur, 0.001)
		var white := randf() * 2.0 - 1.0
		lp = lp + 0.24 * (white - lp)
		# Bunyi gesekan gerigi tirai besi (rattle ~26 Hz)
		var rattle := 0.55 + 0.45 * absf(sin(TAU * (24.0 + (6.0 if closing else -4.0) * k) * t))
		var slide_env := sin(minf(k * 7.0, 1.0) * PI * 0.5) * (1.0 - maxf((k - 0.80) / 0.20, 0.0))
		var slide := (white - lp) * 0.48 * rattle * slide_env
		# Denting besi pelan saat meluncur + hentakan kunci di akhir
		var metal_f := lerpf(320.0, 190.0, k) if closing else lerpf(210.0, 360.0, k)
		phase += TAU * metal_f / RATE
		var hum := sin(phase) * 0.14 * slide_env
		var latch := 0.0
		if k > 0.82:
			var lk := (k - 0.82) / 0.18
			var lenv := exp(-lk * 10.0)
			latch = (sin(TAU * (135.0 if closing else 240.0) * t) * 0.52 + lp * 0.35) * lenv
		var s := clampf((slide + hum + latch) * 0.72, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w

func _synth_voice(dur: float, f0: float, pitch_bend: float) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / maxf(dur, 0.001)
		var env := sin(minf(k * 4.0, 1.0) * PI * 0.5) * pow(1.0 - k, 1.4)
		var freq := lerpf(f0, f0 * pitch_bend, k)
		phase += TAU * freq / RATE
		# Gelombang suara vokal retro hangat (fundamental + harmonik 2 & 3 sedikit serak)
		var v := sin(phase) * 0.58 + sin(phase * 2.0) * 0.30 + sin(phase * 3.0) * 0.14
		var s := clampf(v * env * 0.72, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w

func _synth_rain(dur: float) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var raw := PackedFloat32Array()
	raw.resize(n)
	var lp := 0.0
	var hp_prev := 0.0
	var prev_in := 0.0
	for i in n:
		var t := float(i) / RATE
		var white := randf() * 2.0 - 1.0
		# Filter gabungan: desis hujan halus (high-pass ringan) + derai rintik (low-pass)
		lp = lp + 0.16 * (white - lp)
		var hp := 0.65 * (hp_prev + white - prev_in)
		hp_prev = hp
		prev_in = white
		var mod := 0.86 + 0.14 * sin(TAU * t / dur * 2.0)
		var drop := 0.18 * white if randf() < 0.008 else 0.0
		raw[i] = clampf((lp * 0.55 + hp * 0.24 + drop) * mod, -1.0, 1.0)
	# Crossfade mulus di ujung loop agar tanpa klik saat berulang
	var fade := mini(int(RATE * 0.15), n / 4)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var s := raw[i]
		if i < fade:
			var k := float(i) / float(fade)
			s = lerpf(raw[n - fade + i], raw[i], k)
		data.encode_s16(i * 2, int(clampf(s * 0.72, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	w.data = data
	return w

func _synth_thunder(dur: float, strength: float) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var lp1 := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / RATE
		var white := randf() * 2.0 - 1.0
		# Dua lapis low-pass untuk gemuruh guntur dalam yang menggelegar
		lp1 = lp1 + 0.045 * (white - lp1)
		lp2 = lp2 + 0.018 * (lp1 - lp2)
		# Retakan kilat awal + gelombang gemuruh utama + gema susulan
		var crack := white * exp(-t * 18.0) * 0.55 * strength
		var rumble_env := (1.0 - exp(-t * 14.0)) * exp(-t * 1.15)
		var echo := exp(-pow((t - 0.52) / 0.24, 2.0)) * 0.65 + exp(-pow((t - 1.12) / 0.36, 2.0)) * 0.42
		var sub := sin(TAU * (46.0 + 14.0 * exp(-t * 2.0)) * t) * 0.25 * rumble_env
		var s := (crack + lp2 * 3.8 * (rumble_env + echo * 0.55) + sub) * strength
		data.encode_s16(i * 2, int(clampf(s * 0.85, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w

func _synth_fury_roar(dur: float) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	var sub_ph := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / maxf(dur, 0.001)
		var white := randf() * 2.0 - 1.0
		lp = lp + 0.14 * (white - lp)
		# Teriakan garang naik lalu turun + dentum bass epik
		var env := sin(minf(k * 5.0, 1.0) * PI * 0.5) * pow(1.0 - k, 0.85)
		var freq := lerpf(210.0, 390.0, minf(k * 2.4, 1.0)) * (1.0 - 0.35 * maxf(k - 0.45, 0.0))
		ph += TAU * freq / RATE
		sub_ph += TAU * lerpf(92.0, 48.0, k) / RATE
		var growl := sin(ph) * 0.45 + sin(ph * 2.0) * 0.32 + sin(ph * 3.0) * 0.18
		var grit := clampf(growl * 1.4, -0.8, 0.8) + lp * 0.45
		var boom := sin(sub_ph) * exp(-t * 4.5) * 0.55
		var s := clampf((grit * env * 0.65 + boom) * 0.88, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w

func _synth_fury_chain(dur: float) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var k := t / maxf(dur, 0.001)
		# Denting mata rantai besi beruntun (4 klik logam nyaring)
		var clink := 0.0
		for j in 4:
			var dt := t - float(j) * 0.044
			if dt >= 0.0:
				var e := exp(-dt * 42.0)
				var f1 := 1650.0 + float(j) * 210.0
				var f2 := 2840.0 - float(j) * 140.0
				clink += (sin(TAU * f1 * dt) * 0.45 + sin(TAU * f2 * dt) * 0.35 + (randf() * 2.0 - 1.0) * 0.25) * e
		var s := clampf(clink * (1.0 - k * 0.4) * 0.62, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w

func _synth_fury_slash(dur: float, heavy: bool) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var lp := 0.0
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / maxf(dur, 0.001)
		var white := randf() * 2.0 - 1.0
		lp = lp + (0.18 if heavy else 0.28) * (white - lp)
		var swish_env := sin(minf(k * 3.8, 1.0) * PI * 0.5) * exp(-k * (2.6 if heavy else 3.6))
		var freq := lerpf(780.0 if not heavy else 540.0, 140.0 if not heavy else 72.0, k)
		ph += TAU * freq / RATE
		var ring := sin(TAU * (1420.0 if not heavy else 1080.0) * t) * exp(-t * 24.0) * 0.28
		var fire := (white - lp) * 0.55 + lp * (0.65 if heavy else 0.38)
		var thump := sin(ph) * (0.55 if heavy else 0.25) * exp(-k * 3.0)
		var s := clampf((fire * swish_env + ring + thump) * 0.85, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w

func _synth_fury_spin(dur: float) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / maxf(dur, 0.001)
		var white := randf() * 2.0 - 1.0
		lp = lp + 0.16 * (white - lp)
		var env := sin(k * PI)
		var pulse := 0.55 + 0.45 * sin(TAU * 9.5 * t)
		var metal := sin(TAU * (1280.0 + 260.0 * sin(TAU * 8.0 * t)) * t) * 0.16
		var low := sin(TAU * lerpf(135.0, 68.0, k) * t) * 0.42
		var s := clampf((lp * 0.72 * pulse + metal + low) * env * 0.86, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w

func _synth_fury_slam(dur: float) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var lp := 0.0
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / maxf(dur, 0.001)
		var white := randf() * 2.0 - 1.0
		lp = lp + 0.08 * (white - lp)
		ph += TAU * lerpf(115.0, 34.0, k) / RATE
		var crack := white * exp(-t * 28.0) * 0.55
		var boom := sin(ph) * exp(-t * 6.5) * 0.72
		var rumble := lp * 1.4 * exp(-t * 5.0)
		var s := clampf((crack + boom + rumble) * 0.88, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w

func _synth(dur: float, na: float, nd: float, f0: float, k: float, ta: float, td: float) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var s := 0.0
		if na > 0.0:
			s += (randf() * 2.0 - 1.0) * na * exp(-t * nd)
		if ta > 0.0:
			var ph: float = TAU * f0 * t
			if k > 0.0:
				ph = TAU * (f0 / k) * (1.0 - exp(-k * t))
			s += sin(ph) * ta * exp(-t * td)
		data.encode_s16(i * 2, int(clampf(s * 0.8, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w
