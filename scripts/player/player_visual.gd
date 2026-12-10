extends Node2D
## Visual pixel-art pemain: mendukung ganti karakter (Ayam jambul merah / Agen taktis),
## animasi lari/lompat/nunduk/dash, animasi mati multi-tahap (bulu beterbangan, senjata terlempar,
## roh ayam bergaya Cuphead / agen tumbang), senjata detail, pisau, dan perisai taktis.
## Murni visual, nol logika gameplay.

const SpriteLib := preload("res://scripts/components/sprite_lib.gd")

const SKIN_SETS := {
	"chicken": {
		"idle": "res://assets/visuals/player/chicken_idle.png",
		"run": [
			"res://assets/visuals/player/chicken_run_0.png",
			"res://assets/visuals/player/chicken_run_1.png",
			"res://assets/visuals/player/chicken_run_2.png",
			"res://assets/visuals/player/chicken_run_3.png",
		],
		"jump": "res://assets/visuals/player/chicken_jump.png",
		"fall": "res://assets/visuals/player/chicken_fall.png",
		"crouch": "res://assets/visuals/player/chicken_crouch.png",
		"dash": "res://assets/visuals/player/chicken_dash.png",
		"hurt": "res://assets/visuals/player/chicken_hurt.png",
		"ko": "res://assets/visuals/player/chicken_ko.png",
		"dead": "res://assets/visuals/player/chicken_dead.png",
		"wing": "res://assets/visuals/player/chicken_wing.png",
	},
	"jagoan": {
		"idle": "res://assets/visuals/player/skins/jagoan/jagoan_idle.png",
		"run": [
			"res://assets/visuals/player/skins/jagoan/jagoan_run_0.png",
			"res://assets/visuals/player/skins/jagoan/jagoan_run_1.png",
			"res://assets/visuals/player/skins/jagoan/jagoan_run_2.png",
			"res://assets/visuals/player/skins/jagoan/jagoan_run_3.png",
		],
		"jump": "res://assets/visuals/player/skins/jagoan/jagoan_jump.png",
		"fall": "res://assets/visuals/player/skins/jagoan/jagoan_fall.png",
		"crouch": "res://assets/visuals/player/skins/jagoan/jagoan_crouch.png",
		"dash": "res://assets/visuals/player/skins/jagoan/jagoan_dash.png",
		"hurt": "res://assets/visuals/player/skins/jagoan/jagoan_hurt.png",
		"ko": "res://assets/visuals/player/skins/jagoan/jagoan_ko.png",
		"dead": "res://assets/visuals/player/skins/jagoan/jagoan_dead.png",
		"wing": "res://assets/visuals/player/skins/jagoan/jagoan_wing.png",
	},
	"emas": {
		"idle": "res://assets/visuals/player/skins/emas/emas_idle.png",
		"run": [
			"res://assets/visuals/player/skins/emas/emas_run_0.png",
			"res://assets/visuals/player/skins/emas/emas_run_1.png",
			"res://assets/visuals/player/skins/emas/emas_run_2.png",
			"res://assets/visuals/player/skins/emas/emas_run_3.png",
		],
		"jump": "res://assets/visuals/player/skins/emas/emas_jump.png",
		"fall": "res://assets/visuals/player/skins/emas/emas_fall.png",
		"crouch": "res://assets/visuals/player/skins/emas/emas_crouch.png",
		"dash": "res://assets/visuals/player/skins/emas/emas_dash.png",
		"hurt": "res://assets/visuals/player/skins/emas/emas_hurt.png",
		"ko": "res://assets/visuals/player/skins/emas/emas_ko.png",
		"dead": "res://assets/visuals/player/skins/emas/emas_dead.png",
		"wing": "res://assets/visuals/player/skins/emas/emas_wing.png",
	},
	"bayangan": {
		"idle": "res://assets/visuals/player/skins/bayangan/bayangan_idle.png",
		"run": [
			"res://assets/visuals/player/skins/bayangan/bayangan_run_0.png",
			"res://assets/visuals/player/skins/bayangan/bayangan_run_1.png",
			"res://assets/visuals/player/skins/bayangan/bayangan_run_2.png",
			"res://assets/visuals/player/skins/bayangan/bayangan_run_3.png",
		],
		"jump": "res://assets/visuals/player/skins/bayangan/bayangan_jump.png",
		"fall": "res://assets/visuals/player/skins/bayangan/bayangan_fall.png",
		"crouch": "res://assets/visuals/player/skins/bayangan/bayangan_crouch.png",
		"dash": "res://assets/visuals/player/skins/bayangan/bayangan_dash.png",
		"hurt": "res://assets/visuals/player/skins/bayangan/bayangan_hurt.png",
		"ko": "res://assets/visuals/player/skins/bayangan/bayangan_ko.png",
		"dead": "res://assets/visuals/player/skins/bayangan/bayangan_dead.png",
		"wing": "res://assets/visuals/player/skins/bayangan/bayangan_wing.png",
	},
	"pitik": {
		"idle": "res://assets/visuals/player/skins/pitik/pitik_idle.png",
		"run": [
			"res://assets/visuals/player/skins/pitik/pitik_run_0.png",
			"res://assets/visuals/player/skins/pitik/pitik_run_1.png",
			"res://assets/visuals/player/skins/pitik/pitik_run_2.png",
			"res://assets/visuals/player/skins/pitik/pitik_run_3.png",
		],
		"jump": "res://assets/visuals/player/skins/pitik/pitik_jump.png",
		"fall": "res://assets/visuals/player/skins/pitik/pitik_fall.png",
		"crouch": "res://assets/visuals/player/skins/pitik/pitik_crouch.png",
		"dash": "res://assets/visuals/player/skins/pitik/pitik_dash.png",
		"hurt": "res://assets/visuals/player/skins/pitik/pitik_hurt.png",
		"ko": "res://assets/visuals/player/skins/pitik/pitik_ko.png",
		"dead": "res://assets/visuals/player/skins/pitik/pitik_dead.png",
		"wing": "res://assets/visuals/player/skins/pitik/pitik_wing.png",
	},
	"zoro": {
		"idle": "res://assets/visuals/player/skins/zoro/zoro_idle.png",
		"run": [
			"res://assets/visuals/player/skins/zoro/zoro_run_0.png",
			"res://assets/visuals/player/skins/zoro/zoro_run_1.png",
			"res://assets/visuals/player/skins/zoro/zoro_run_2.png",
			"res://assets/visuals/player/skins/zoro/zoro_run_3.png",
		],
		"jump": "res://assets/visuals/player/skins/zoro/zoro_jump.png",
		"fall": "res://assets/visuals/player/skins/zoro/zoro_fall.png",
		"crouch": "res://assets/visuals/player/skins/zoro/zoro_crouch.png",
		"dash": "res://assets/visuals/player/skins/zoro/zoro_dash.png",
		"hurt": "res://assets/visuals/player/skins/zoro/zoro_hurt.png",
		"ko": "res://assets/visuals/player/skins/zoro/zoro_ko.png",
		"dead": "res://assets/visuals/player/skins/zoro/zoro_dead.png",
		"wing": "res://assets/visuals/player/skins/zoro/zoro_wing.png",
	},
	"leon": {
		"idle": "res://assets/visuals/player/skins/leon/leon_idle.png",
		"run": [
			"res://assets/visuals/player/skins/leon/leon_run_0.png",
			"res://assets/visuals/player/skins/leon/leon_run_1.png",
			"res://assets/visuals/player/skins/leon/leon_run_2.png",
			"res://assets/visuals/player/skins/leon/leon_run_3.png",
		],
		"jump": "res://assets/visuals/player/skins/leon/leon_jump.png",
		"fall": "res://assets/visuals/player/skins/leon/leon_fall.png",
		"crouch": "res://assets/visuals/player/skins/leon/leon_crouch.png",
		"dash": "res://assets/visuals/player/skins/leon/leon_dash.png",
		"hurt": "res://assets/visuals/player/skins/leon/leon_hurt.png",
		"ko": "res://assets/visuals/player/skins/leon/leon_ko.png",
		"dead": "res://assets/visuals/player/skins/leon/leon_dead.png",
		"wing": "res://assets/visuals/player/skins/leon/leon_wing.png",
	},
	"agent": {
		"idle": "res://assets/visuals/player/player_idle.png",
		"run": [
			"res://assets/visuals/player/player_run_0.png",
			"res://assets/visuals/player/player_run_1.png",
			"res://assets/visuals/player/player_run_2.png",
			"res://assets/visuals/player/player_run_3.png",
		],
		"jump": "res://assets/visuals/player/player_jump.png",
		"fall": "res://assets/visuals/player/player_fall.png",
		"crouch": "res://assets/visuals/player/player_crouch.png",
		"dash": "res://assets/visuals/player/player_dash.png",
		"hurt": "res://assets/visuals/player/player_kneel.png",
		"ko": "res://assets/visuals/player/player_ko.png",
	},
}

const FURY_SKIN_SETS := {
	"chicken": {
		"idle": "res://assets/visuals/player/fury/chicken_fury_idle.png",
		"run": [
			"res://assets/visuals/player/fury/chicken_fury_run_0.png",
			"res://assets/visuals/player/fury/chicken_fury_run_1.png",
			"res://assets/visuals/player/fury/chicken_fury_run_2.png",
			"res://assets/visuals/player/fury/chicken_fury_run_3.png",
		],
		"jump": "res://assets/visuals/player/fury/chicken_fury_jump.png",
		"fall": "res://assets/visuals/player/fury/chicken_fury_fall.png",
		"crouch": "res://assets/visuals/player/fury/chicken_fury_crouch.png",
		"dash": "res://assets/visuals/player/fury/chicken_fury_dash.png",
		"hurt": "res://assets/visuals/player/fury/chicken_fury_hurt.png",
		"charge": "res://assets/visuals/player/fury/chicken_fury_charge.png",
		"roar": "res://assets/visuals/player/fury/chicken_fury_roar.png",
		"slam_dive": "res://assets/visuals/player/fury/chicken_fury_slam_dive.png",
		"exhausted": "res://assets/visuals/player/fury/chicken_fury_exhausted.png",
	},
	"agent": {
		"idle": "res://assets/visuals/player/fury/agent_fury_idle.png",
		"run": [
			"res://assets/visuals/player/fury/agent_fury_run_0.png",
			"res://assets/visuals/player/fury/agent_fury_run_1.png",
			"res://assets/visuals/player/fury/agent_fury_run_2.png",
			"res://assets/visuals/player/fury/agent_fury_run_3.png",
		],
		"jump": "res://assets/visuals/player/fury/agent_fury_jump.png",
		"fall": "res://assets/visuals/player/fury/agent_fury_fall.png",
		"crouch": "res://assets/visuals/player/fury/agent_fury_crouch.png",
		"dash": "res://assets/visuals/player/fury/agent_fury_dash.png",
		"hurt": "res://assets/visuals/player/fury/agent_fury_hurt.png",
	},
}

const CHICK_FURY_SLASH := {
	"right": ["res://assets/visuals/player/fury/chicken_fury_slash_right_0.png", "res://assets/visuals/player/fury/chicken_fury_slash_right_1.png"],
	"up_right": ["res://assets/visuals/player/fury/chicken_fury_slash_up_right_0.png", "res://assets/visuals/player/fury/chicken_fury_slash_up_right_1.png"],
	"up": ["res://assets/visuals/player/fury/chicken_fury_slash_up_0.png", "res://assets/visuals/player/fury/chicken_fury_slash_up_1.png"],
	"down_right": ["res://assets/visuals/player/fury/chicken_fury_slash_down_right_0.png", "res://assets/visuals/player/fury/chicken_fury_slash_down_right_1.png"],
	"down": ["res://assets/visuals/player/fury/chicken_fury_slash_down_0.png", "res://assets/visuals/player/fury/chicken_fury_slash_down_1.png"],
}

const P_SOUL := "res://assets/visuals/player/chicken_soul.png"
const P_CHICK_WING := "res://assets/visuals/player/chicken_wing.png"
const P_AGENT_ARM := "res://assets/visuals/player/agent_arm.png"
const P_SHIELD := "res://assets/visuals/weapons/player_shield.png"
const P_KNIFE := "res://assets/visuals/weapons/weapon_knife.png"
const P_FLASH := "res://assets/visuals/weapons/muzzle_flash.png"

const WEAPON_TEX := {
	"handgun": "res://assets/visuals/weapons/weapon_handgun.png",
	"tmp": "res://assets/visuals/weapons/weapon_tmp.png",
	"shotgun": "res://assets/visuals/weapons/weapon_shotgun.png",
	"sniper": "res://assets/visuals/weapons/weapon_sniper.png",
}

static var _chick_reload_tex_cache := {}

var facing := 1
var crouching := false
var dashing := false
var dead := false
var shield_up := false
var block_flash := false
var stunned := false
var airborne := false
var falling := false
var running := false
var reloading := false
var reload_ratio := 0.0
var reload_target := 0
var reload_loaded := 0
var reload_seq := 0
var aim_angle := 0.0
var weapon_id := "handgun"
var gun_len := 14.0
var gun_color := Color("8a8f98")
var flash := false
var _h := 44.0
var knife := -1.0
var gun_flip := false
var acid_ratio := 0.0
var acid_color := Color("8fd13a")
var fury_on := false   # Mode Murka: kostum Ayam Perang / Agen Murka aktif, senjata api disembunyikan
var fury_activating := false
var fury_exhausted := false
var fury_state_t := 0.0
var fury_slash_t := -1.0
var fury_slash_pose := "right"
var fury_slash_side := 1
var fury_slash_heavy := false
var fury_slamming := false
var fury_spin_t := -1.0
var fury_dash_slash_t := -1.0
var fury_chain_t := -1.0

# State smoothing senjata & lengan (purely visual)
var _smooth_aim := 0.0
var _aim_init := false
var _recoil := 0.0
var _was_flash := false
var _reload_blend := 0.0
var _shield_blend := 0.0
var _shield_kick := 0.0
var _was_shield_up := false
var _was_block_flash := false
var shield_perfect_ready := false
var bazooka_aiming := false
var _bazooka_blend := 0.0
var _run_bob_t := 0.0

# State animasi reload per senjata & karakter (purely visual)
var _was_reloading := false
var _last_weapon_id := ""
var _last_reload_seq := -1
var _reload_wid := "handgun"
var _reload_last_ratio := 0.0
var _reload_last_target := 1
var _reload_last_loaded := 0
var _reload_ejected := false
var _reload_racked := false
var _reload_props: Array = []   # {pos, vel, rot, spin, kind, life, max_life, phase, landed}
var _cycling := false           # animasi kokang sniper / pompa shotgun pasca-tembak (non-blocking)
var _cycle_progress := 0.0
var _cycle_seq := 0
var _last_cycle_seq := -1
var _cycle_ejected := false
var _cycle_clicked := false
var _was_fury_on := false
var _fury_recover_t := -1.0     # >= 0: animasi transisi Mode Murka -> normal (pegang kepala pusing -> geleng -> bangkit)
var _fury_recover_dur := 1.85
var _cur_pose := "idle"
var _last_global_pos := Vector2.ZERO
var _has_global_pos := false

# State animasi mati (purely visual)
var _was_dead := false
var _death_t := 0.0
var _death_particles: Array = []   # {pos, vel, col, size, phase, landed}
var _drop_gun_pos := Vector2.ZERO
var _drop_gun_vel := Vector2.ZERO
var _drop_gun_rot := 0.0
var _drop_gun_spin := 0.0
var _drop_gun_bounced := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.skin_changed.connect(queue_redraw)

func _process(delta: float) -> void:
	_step_reload_props(delta)
	if dead:
		_death_t += delta
		_step_death_fx(delta)
		queue_redraw()
		return
	if not _aim_init:
		_smooth_aim = aim_angle
		_aim_init = true
	else:
		_smooth_aim = lerp_angle(_smooth_aim, aim_angle, minf(1.0, delta * 28.0))
	_recoil = move_toward(_recoil, 0.0, delta * 7.5)
	_reload_blend = move_toward(_reload_blend, 1.0 if reloading else 0.0, delta * (11.0 if reloading else 9.0))
	var shield_target := 1.0 if (shield_up and not dashing) else 0.0
	_shield_blend = move_toward(_shield_blend, shield_target, delta * (20.0 if shield_target > 0.5 else 11.0))
	_shield_kick = move_toward(_shield_kick, 0.0, delta * 7.5)
	var baz_target := 1.0 if (bazooka_aiming and not dashing and not fury_on and not shield_up) else 0.0
	_bazooka_blend = move_toward(_bazooka_blend, baz_target, delta * (14.0 if baz_target > 0.5 else 3.8))
	if running:
		_run_bob_t += delta * 14.0
	else:
		_run_bob_t = 0.0
	if _fury_recover_t >= 0.0:
		_fury_recover_t += delta
		if _fury_recover_t >= _fury_recover_dur:
			_fury_recover_t = -1.0
	queue_redraw()

func sync_state(p) -> void:
	# Kompensasi perpindahan pemain agar mag/selongsong/bulu reload jatuh di posisi dunia nyata
	if _has_global_pos:
		var dp: Vector2 = p.global_position - _last_global_pos
		if dp.length_squared() > 0.0001 and not _reload_props.is_empty():
			for pr in _reload_props:
				pr["pos"] = pr["pos"] - dp
	_last_global_pos = p.global_position
	_has_global_pos = true

	facing = p.facing
	crouching = p.crouching
	dashing = p.dashing
	dead = p.health.dead
	if dead and not _was_dead:
		_start_death_anim()
	elif not dead and _was_dead:
		_death_t = 0.0
		_death_particles.clear()
	_was_dead = dead

	shield_up = p.shield_up
	shield_perfect_ready = p.is_perfect_block_window() if p.has_method("is_perfect_block_window") else false
	if shield_up and not _was_shield_up and not dashing and not dead:
		# Pop instan pada frame pertama agar tidak terasa delay saat perfek tangkis, tetap ada animasi hentakan singkat (~30ms)
		_shield_blend = maxf(_shield_blend, 0.42)
		queue_redraw()
	_was_shield_up = shield_up
	block_flash = p.block_flash > 0.0
	if block_flash and not _was_block_flash:
		_shield_kick = 1.0
	_was_block_flash = block_flash
	if dashing or dead:
		_shield_blend = 0.0
		_shield_kick = 0.0
		_was_shield_up = false
		_bazooka_blend = 0.0
	bazooka_aiming = ("bazooka" in p and p.bazooka != null and bool(p.bazooka.aiming))
	if shield_up or fury_on:
		_bazooka_blend = 0.0
	stunned = p.stun_t > 0.0
	airborne = not p.is_on_floor()
	falling = airborne and p.velocity.y > 20.0
	running = absf(p.velocity.x) > 20.0 and not airborne
	aim_angle = p.aim_angle
	gun_flip = cos(p.aim_angle) < 0.0
	knife = p.knife_ratio()
	if "fury" in p and p.fury != null:
		var f = p.fury
		fury_on = f.is_on()
		fury_activating = f.is_activating()
		fury_exhausted = f.is_exhausted()
		fury_state_t = float(f.state_t)
		fury_slash_t = float(f.slash_t)
		fury_slash_pose = String(f.slash_pose)
		fury_slash_side = int(f.slash_side)
		fury_slash_heavy = bool(f.slash_heavy)
		fury_slamming = bool(f.slamming)
		fury_spin_t = float(f.spin_t)
		fury_dash_slash_t = float(f.dash_slash_t)
		fury_chain_t = float(f.chain_t)
	else:
		fury_on = false
		fury_activating = false
		fury_exhausted = false
		fury_slash_t = -1.0
		fury_slamming = false
		fury_spin_t = -1.0
		fury_dash_slash_t = -1.0
		fury_chain_t = -1.0
	if fury_on or dead:
		_fury_recover_t = -1.0
	elif _was_fury_on and not fury_on:
		_fury_recover_t = 0.0
		_fury_recover_dur = 1.90 if fury_exhausted else 1.45
	_was_fury_on = fury_on
	var w: Dictionary = p.weapons.cur
	var new_wid: String = p.weapons.current_id() if not p.weapons.ids.is_empty() else "handgun"
	if _last_weapon_id != "" and new_wid != _last_weapon_id:
		# Ganti senjata: hentikan transisi pose reload & kokang senjata sebelumnya seketika
		_reload_blend = 0.0
		_was_reloading = false
		_cycling = false
		_cycle_progress = 0.0
		_cycle_ejected = false
		_cycle_clicked = false
	weapon_id = new_wid
	_last_weapon_id = new_wid

	reloading = p.weapons.reloading
	reload_ratio = float(p.weapons.reload_ratio()) if reloading else 0.0
	reload_target = int(p.weapons.reload_target()) if (reloading and p.weapons.has_method("reload_target")) else 0
	reload_loaded = int(p.weapons.reload_loaded()) if (reloading and p.weapons.has_method("reload_loaded")) else 0
	reload_seq = int(p.weapons.reload_seq) if "reload_seq" in p.weapons else 0
	_update_reload_events()

	_cycling = (not reloading) and p.weapons.has_method("is_cycling") and bool(p.weapons.is_cycling())
	_cycle_progress = float(p.weapons.cycle_progress()) if _cycling else 0.0
	_cycle_seq = int(p.weapons.cycle_seq) if "cycle_seq" in p.weapons else 0
	_update_cycle_events()

	gun_len = float(w.get("gun_len", 14.0))
	gun_color = w.get("gun_color", Color("8a8f98"))
	flash = p.weapons.flash_left > 0.0
	if flash and not _was_flash:
		_recoil = 1.0
	_was_flash = flash
	if Progress.has_mutator("baby_chick") and not fury_on:
		_h = 19.0 if p.crouching else 30.0
	else:
		_h = GameConfig.PLAYER.crouch_height if p.crouching else GameConfig.PLAYER.stand_height
	acid_ratio = clampf(float(p.acid_coat_left) / maxf(float(p.acid_coat_max), 0.1), 0.0, 1.0) if "acid_coat_left" in p else 0.0
	if "acid_coat_color" in p:
		acid_color = p.acid_coat_color
	var hurt: bool = float(p.hurt_blink) > 0.0 if "hurt_blink" in p else p.health.is_invulnerable()
	var blink: bool = not dead and hurt and int(Time.get_ticks_msec() / 65) % 2 == 0
	modulate = Color(1.0, 0.78, 0.78, 0.5) if blink else Color.WHITE
	if fury_on and not blink:
		# Kilatan merah singkat tepat saat kostum muncul di tengah aktivasi (0.24..0.38 dtk)
		if fury_activating and fury_state_t >= 0.22 and fury_state_t <= 0.38:
			var flash_k := 1.0 - absf(fury_state_t - 0.30) / 0.08
			modulate = Color(1.0 + 0.65 * flash_k, 1.0 - 0.25 * flash_k, 1.0 - 0.35 * flash_k, 1.0)
		else:
			modulate = Color(1.04, 0.97, 0.94, 1.0)
	elif _fury_recover_t >= 0.0 and not blink:
		var rk := clampf(_fury_recover_t / maxf(_fury_recover_dur, 0.1), 0.0, 1.0)
		if rk < 0.14:
			var fk := 1.0 - rk / 0.14
			modulate = Color(1.0 + 0.45 * fk, 0.85 + 0.15 * (1.0 - fk), 0.82 + 0.18 * (1.0 - fk), 1.0)
		else:
			modulate = Color(0.88, 0.88, 0.94, 1.0).lerp(Color.WHITE, clampf((rk - 0.14) / 0.68, 0.0, 1.0))
	elif fury_exhausted and not blink:
		var fade_out := clampf(fury_state_t / maxf(float(GameConfig.FURY.exhaust_time), 0.1), 0.0, 1.0)
		modulate = Color(0.84, 0.84, 0.90, 1.0).lerp(Color.WHITE, fade_out)
	# Kostum warna-ulang (placeholder; sprite final dibuat di Antigravity)
	if not fury_on and GameConfig.SKIN_TINTS.has(Settings.player_skin):
		modulate *= GameConfig.SKIN_TINTS[Settings.player_skin]
	queue_redraw()

func _is_chicken() -> bool:
	return Settings.is_chicken_based()

func _active_skin_id() -> String:
	return "pitik" if Progress.has_mutator("baby_chick") else Settings.player_skin

func _wing_tex_path() -> String:
	if not _is_chicken():
		return P_AGENT_ARM
	var set_data: Dictionary = SKIN_SETS.get(_active_skin_id(), SKIN_SETS["chicken"])
	return String(set_data.get("wing", P_CHICK_WING))

func _start_death_anim() -> void:
	_death_t = 0.0
	_death_particles.clear()
	var s := float(facing if facing != 0 else 1)
	# Senjata terlempar & memantul di lantai
	_drop_gun_pos = Vector2(s * 6.0, -18.0)
	_drop_gun_vel = Vector2(s * 95.0, -125.0)
	_drop_gun_rot = aim_angle
	_drop_gun_spin = s * 11.0
	_drop_gun_bounced = false

	# Partikel bulu putih & merah (Ayam) atau percikan merah/abu (Agen)
	var is_chick := _is_chicken()
	var count := 16 if is_chick else 12
	for i in count:
		var ang := randf_range(-PI * 0.92, -PI * 0.08)
		var spd := randf_range(45.0, 145.0)
		var col: Color
		if is_chick:
			if Progress.has_mutator("baby_chick"):
				col = Color("ffe044") if i % 4 != 0 else Color("f49c24")
			else:
				col = Color("faf5ee") if i % 4 != 0 else Color("d42434")
		else:
			col = Color("c92e40") if i % 2 == 0 else Color("5b7394")
		_death_particles.append({
			"pos": Vector2(randf_range(-6.0, 6.0), randf_range(-30.0, -12.0)),
			"vel": Vector2.from_angle(ang) * spd,
			"col": col,
			"size": Vector2(4.0, 2.0) if is_chick else Vector2(3.0, 3.0),
			"phase": randf_range(0.0, TAU),
			"landed": false,
		})

func _step_death_fx(delta: float) -> void:
	var is_chick := _is_chicken()
	# Fisika senjata terlempar
	if _drop_gun_pos.y < -3.0 or _drop_gun_vel.y < 0.0:
		_drop_gun_vel.y += 460.0 * delta
		_drop_gun_pos += _drop_gun_vel * delta
		_drop_gun_rot += _drop_gun_spin * delta
		if _drop_gun_pos.y >= -3.0:
			_drop_gun_pos.y = -3.0
			if not _drop_gun_bounced:
				_drop_gun_bounced = true
				_drop_gun_vel.y = -55.0
				_drop_gun_vel.x *= 0.45
				_drop_gun_spin *= 0.4
			else:
				_drop_gun_vel = Vector2.ZERO
				_drop_gun_spin = 0.0

	# Fisika bulu beterbangan (melayang pelan ke kiri-kanan) / percikan
	for pt in _death_particles:
		if bool(pt["landed"]):
			continue
		var vel: Vector2 = pt["vel"]
		var pos: Vector2 = pt["pos"]
		if is_chick:
			# Bulu ayam jatuh perlahan sambil bergoyang lembut
			vel.y = minf(vel.y + 165.0 * delta, 36.0)
			vel.x = move_toward(vel.x, sin(_death_t * 5.0 + float(pt["phase"])) * 22.0, 140.0 * delta)
		else:
			vel.y += 380.0 * delta
			vel.x *= maxf(0.0, 1.0 - 1.5 * delta)
		pos += vel * delta
		if pos.y >= -2.0:
			pos.y = -2.0
			vel = Vector2.ZERO
			pt["landed"] = true
		pt["pos"] = pos
		pt["vel"] = vel

func _fury_slash_key(pose: String) -> String:
	match pose:
		"left": return "right"
		"up_left": return "up_right"
		"down_left": return "down_right"
	return pose if CHICK_FURY_SLASH.has(pose) else "right"

func _pick_body_tex() -> Texture2D:
	var skin := _active_skin_id()
	var is_chick := Settings.is_chicken_based(Settings.player_skin)
	if fury_on:
		# Semua skin berbasis ayam (chicken, zoro, leon) memakai set Mode Murka ayam perang default!
		var fset: Dictionary = FURY_SKIN_SETS["chicken"] if is_chick else FURY_SKIN_SETS.get(skin, FURY_SKIN_SETS["chicken"])
		if is_chick:
			if fury_activating:
				var act_t := float(GameConfig.FURY.activate_time)
				if fury_state_t < act_t * 0.45:
					return SpriteLib.get_tex(String(fset["charge"]))
				return SpriteLib.get_tex(String(fset["roar"]))
			if fury_slamming:
				return SpriteLib.get_tex(String(fset["slam_dive"]))
			if fury_slash_t >= 0.0 and not dashing and fury_spin_t < 0.0:
				# Tubuh ekspresif (sayap dinamis digambar fury_visual.gd tepat mengarah ke rantai!)
				if fury_slash_heavy or fury_slash_pose in ["up", "up_right", "up_left"]:
					return SpriteLib.get_tex(String(fset["idle"]))
				return SpriteLib.get_tex(String(fset["idle"]))
		if dashing:
			return SpriteLib.get_tex(String(fset["dash"]))
		if crouching:
			return SpriteLib.get_tex(String(fset["crouch"]))
		if airborne:
			return SpriteLib.get_tex(String(fset["fall" if falling else "jump"]))
		if running:
			var runs_f: Array = fset["run"]
			var idx_f := int(Time.get_ticks_msec() / 80) % runs_f.size()
			return SpriteLib.get_tex(String(runs_f[idx_f]))
		return SpriteLib.get_tex(String(fset["idle"]))
	if _fury_recover_t >= 0.0 and is_chick and not running and not airborne and not dashing and not crouching:
		# Fase 1 singkat (0..14%): kostum Ayam Perang pudar lalu langsung beralih ke skin asli pemain (Ayam/Zoro/Leon)
		if _fury_recover_t < _fury_recover_dur * 0.14:
			return SpriteLib.get_tex(String(FURY_SKIN_SETS["chicken"]["exhausted"]))
	elif fury_exhausted and is_chick and not running and not airborne and not dashing and not crouching:
		# Fallback bila exhausted aktif tanpa _fury_recover_t
		if fury_state_t < float(GameConfig.FURY.exhaust_time) * 0.14:
			return SpriteLib.get_tex(String(FURY_SKIN_SETS["chicken"]["exhausted"]))
	var set_data: Dictionary = SKIN_SETS.get(skin, SKIN_SETS["chicken"])
	if dashing:
		_cur_pose = "dash"
		return SpriteLib.get_tex(String(set_data["dash"]))
	if crouching:
		_cur_pose = "crouch"
		return SpriteLib.get_tex(String(set_data["crouch"]))
	if airborne:
		_cur_pose = "fall" if falling else "jump"
		return SpriteLib.get_tex(String(set_data[_cur_pose]))
	if running:
		var runs: Array = set_data["run"]
		var idx := int(Time.get_ticks_msec() / 90) % runs.size()
		_cur_pose = "run_%d" % idx
		return SpriteLib.get_tex(String(runs[idx]))
	_cur_pose = "idle"
	return SpriteLib.get_tex(String(set_data["idle"]))

func _draw() -> void:
	if dead:
		_draw_death_sequence()
		return

	var ms := Time.get_ticks_msec() / 1000.0
	var is_chick := _is_chicken()
	if not airborne:
		var is_pitik := _active_skin_id() == "pitik" and not fury_on
		SpriteLib.draw_shadow(self, 8.5 if is_pitik else (12.0 if is_chick else (11.0 if not crouching else 12.5)), 0.34)

	var tex := _pick_body_tex()
	var s := float(facing if facing != 0 else 1)
	var draw_s := s
	if fury_on and fury_slash_t >= 0.0 and not dashing and fury_spin_t < 0.0:
		if fury_slash_pose in ["left", "up_left", "down_left"]:
			draw_s = -1.0
		elif fury_slash_pose in ["right", "up_right", "down_right"]:
			draw_s = 1.0

	# Jejak afterimage saat dash (merah membara saat Mode Murka, cyan saat biasa)
	if dashing and tex != null:
		var ghost_col := Color(1.0, 0.28, 0.16) if fury_on else Color(0.55, 0.92, 1.0)
		var g_count := 4 if fury_on else 3
		for i in g_count:
			var ghost_x := -s * (7.0 + i * 7.0)
			var a := (0.44 if fury_on else 0.34) - i * 0.095
			draw_set_transform(Vector2(ghost_x, 0.0), 0.0, Vector2(s, 1.0))
			_draw_centered_bottom(tex, Color(ghost_col.r, ghost_col.g, ghost_col.b, maxf(a, 0.05)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Hitung pose animasi reload, perisai, & pemulihan pasca-Murka (pegang kepala pusing -> geleng -> bangkit)
	var recover_active := (_fury_recover_t >= 0.0) and (not fury_on) and (not dead)
	var recover_k := clampf(_fury_recover_t / maxf(_fury_recover_dur, 0.1), 0.0, 1.0) if recover_active else 0.0
	var recover_hands_ok := recover_active and is_chick and (not dashing) and (not reloading) and (not shield_up) \
		and (knife < 0.0) and (_recoil <= 0.12) and (not _cycling) and (not crouching)
	var recover_stow := 0.0
	if recover_hands_ok:
		if recover_k < 0.80:
			recover_stow = 1.0
		else:
			recover_stow = 1.0 - _ease_out(clampf((recover_k - 0.80) / 0.20, 0.0, 1.0))
	var shield_active := _shield_blend > 0.001 and not dashing
	var baz_stow := clampf(_bazooka_blend / 0.22, 0.0, 1.0) if not dashing else 0.0
	var wep_stow := maxf(maxf(clampf(_shield_blend / 0.35, 0.0, 1.0) if shield_active else 0.0, recover_stow), baz_stow)
	var shield_raise := _ease_out(clampf(_shield_blend, 0.0, 1.0)) if shield_active else 0.0
	var use_reload_pose := _reload_blend > 0.001 and not dashing and knife < 0.0 and wep_stow < 0.95
	var rpose := {}
	if use_reload_pose:
		rpose = compute_reload_pose(_reload_wid, _reload_last_ratio if not reloading else reload_ratio,
			maxi(_reload_last_target, 1), is_chick)

	# Tubuh karakter utama
	var bob := sin(ms * 4.5) * 0.7 if (not running and not airborne and not dashing) else 0.0
	var body_off := Vector2.ZERO
	var body_sc := Vector2.ONE
	var body_tilt := 0.0
	if fury_activating:
		var act_k := clampf(fury_state_t / maxf(float(GameConfig.FURY.activate_time), 0.1), 0.0, 1.0)
		if act_k < 0.45:
			# Membungkuk gemetar menahan amarah
			body_off = Vector2(sin(fury_state_t * 95.0) * 1.4, 2.0 * (act_k / 0.45))
			body_sc = Vector2(1.06, 0.92)
		else:
			# Meraung ke atas dengan hentakan dramatis
			var rk := clampf((act_k - 0.45) / 0.55, 0.0, 1.0)
			var pop := sin(minf(rk * 2.2, 1.0) * PI)
			body_off = Vector2(sin(fury_state_t * 60.0) * 0.9 * (1.0 - rk), -2.5 * pop)
			body_sc = Vector2(1.0 + 0.08 * pop, 1.0 + 0.10 * pop)
	elif fury_on and fury_spin_t >= 0.0:
		# Putaran 360: tubuh ikut berputar cepat
		var sp_cos := cos(fury_spin_t * 36.0)
		draw_s = 1.0 if sp_cos >= 0.0 else -1.0
		body_sc = Vector2(maxf(absf(sp_cos), 0.38), 1.03)
		body_off.y = -1.5
	elif fury_on and fury_slash_t >= 0.0:
		var sl_life := float(GameConfig.FURY.combo_time if fury_slash_heavy else GameConfig.FURY.slash_time)
		var sl_k := clampf(fury_slash_t / maxf(sl_life, 0.05), 0.0, 1.0)
		var punch := sin(minf(sl_k * 2.5, 1.0) * PI)
		body_sc = Vector2(1.0 + (0.09 if fury_slash_heavy else 0.05) * punch, 1.0 - 0.04 * punch)
		match fury_slash_pose:
			"right", "left":
				body_tilt = deg_to_rad(10.0) * draw_s
				body_off = Vector2(2.0, 1.0)
			"up_right", "up_left":
				body_tilt = deg_to_rad(-10.0) * draw_s
				body_off = Vector2(-1.0, -1.5)
			"up":
				body_tilt = deg_to_rad(-13.0) * draw_s
				body_off = Vector2(0.0, -2.0)
			"down_right", "down_left":
				body_tilt = deg_to_rad(14.0) * draw_s
				body_off = Vector2(2.0, 2.0)
			"down":
				body_tilt = deg_to_rad(17.0) * draw_s
				body_off = Vector2(1.0, 2.5)
	elif recover_active:
		# Transisi Mode Murka -> Normal:
		# 0.00..0.16 turun lemas | 0.16..0.56 pegang kepala pusing | 0.56..0.82 geleng kepala cepat | 0.82..1.00 bangkit tegap!
		if recover_k < 0.16:
			var pk := _ease_out(recover_k / 0.16)
			bob = 0.0
			body_off = Vector2(0.0, 2.2 * pk)
			body_sc = Vector2(1.0 + 0.07 * pk, 1.0 - 0.08 * pk)
			body_tilt = deg_to_rad(7.0 * pk) * s
		elif recover_k < 0.56:
			var sway := sin(_fury_recover_t * 5.4)
			bob = 0.0
			body_off = Vector2(sway * 0.7, 1.8 + absf(sway) * 0.7)
			body_sc = Vector2(1.04 + 0.02 * absf(sway), 0.94 - 0.02 * absf(sway))
			body_tilt = deg_to_rad(6.5 + sway * 3.2) * s
		elif recover_k < 0.82:
			var sk := (recover_k - 0.56) / 0.26
			var wave := sin(sk * PI * 5.0)   # 2,5x gelengan kiri-kanan cepat!
			var env := sin(sk * PI)
			bob = 0.0
			body_off = Vector2(wave * 2.8 * env, 1.4 * (1.0 - sk))
			body_sc = Vector2(1.0 - absf(wave) * 0.14 * env, 1.0 + 0.03 * env)
			body_tilt = deg_to_rad(wave * 11.5 * env)
		else:
			var rk := (recover_k - 0.82) / 0.18
			var pop := sin(rk * PI)
			bob = 0.0
			body_off = Vector2(0.0, -2.6 * pop)
			body_sc = Vector2(1.0 - 0.06 * pop, 1.0 + 0.09 * pop)
			body_tilt = 0.0
	elif fury_exhausted:
		# Napas berat terengah-engah, bahu turun
		var pant := 0.5 + 0.5 * sin(ms * 5.8)
		bob = 1.6 + pant * 1.3
		body_sc = Vector2(1.0 + 0.03 * pant, 0.96 - 0.03 * pant)
		body_tilt = deg_to_rad(4.5) * s
	if use_reload_pose and not fury_on:
		var rw := _reload_blend * (1.0 - wep_stow)
		body_off = Vector2(rpose["body_offset"]) * rw
		body_sc = Vector2.ONE.lerp(Vector2(rpose["body_scale"]), rw)
		body_tilt = deg_to_rad(float(rpose["body_tilt_deg"])) * s * rw
	if shield_raise > 0.0 and not fury_on:
		var brace_deg := (-2.2 if crouching else -3.8) - 5.0 * _shield_kick
		body_tilt += deg_to_rad(brace_deg) * s * shield_raise
		body_off.x -= (1.0 + 2.2 * _shield_kick) * shield_raise
		if is_chick:
			body_sc = body_sc.lerp(Vector2(1.0 + 0.05 * _shield_kick, 1.0 - 0.05 * _shield_kick), shield_raise)
	if _bazooka_blend > 0.05 and not fury_on and not dashing:
		# Sedikit condong menopang beban bazoka di bahu
		body_tilt += deg_to_rad(-3.2) * s * _bazooka_blend
		body_off.x -= 0.8 * _bazooka_blend
	var strip_fury_wing := is_chick and fury_on and (fury_slash_t >= 0.0 or fury_chain_t >= 0.0 or fury_spin_t >= 0.0)
	var strip_recover_wing := recover_hands_ok and recover_k >= 0.10 and recover_k < 0.84
	var use_two_hands := (not fury_on) and (not dashing) and knife < 0.0 and (_is_heavy_weapon() or (use_reload_pose and _reload_blend > 0.05) or shield_raise > 0.04 or _bazooka_blend > 0.04)
	var body_tex := _get_chicken_reload_tex(tex) if (is_chick and (use_two_hands or strip_fury_wing or strip_recover_wing)) else tex
	if body_tex != null:
		var body_tint := Color.WHITE.lerp(Color(0.76, 1.0, 0.62, 1.0), acid_ratio * 0.52)
		draw_set_transform(Vector2(body_off.x * draw_s, roundf(bob + body_off.y)), body_tilt, Vector2(draw_s * body_sc.x, body_sc.y))
		_draw_centered_bottom(body_tex, body_tint)
		# Ekspresi mata pusing (> <) saat pegang kepala & terpejam (- -) saat geleng kepala
		if recover_active and is_chick and recover_k >= 0.14 and recover_k < 0.82 and not crouching:
			_draw_dizzy_eyes(recover_k >= 0.56, draw_s)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Goretan mata & 3 anting Zoro digambar TANPA dibalik horizontal agar SELALU di mata yang sama (sisi kanan layar / mata kiri Zoro) mau menghadap kiri atau kanan!
		if _active_skin_id() == "zoro" and not fury_on and not (recover_active and recover_k < 0.14):
			draw_set_transform(Vector2(body_off.x * draw_s, roundf(bob + body_off.y)), body_tilt, Vector2(body_sc.x, body_sc.y))
			_draw_zoro_face_marks(draw_s)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if acid_ratio > 0.01:
		_draw_acid_coat(ms, is_chick, Vector2(body_off.x * s, roundf(bob + body_off.y)), s)

	var shoulder_y: float
	if is_chick:
		if _active_skin_id() == "pitik" and not fury_on:
			shoulder_y = -5.0 if crouching else -9.5
		else:
			shoulder_y = -6.0 if crouching else -13.5
	else:
		shoulder_y = -_h + (16.0 if crouching else 21.0)
	shoulder_y += roundf(bob) + (sin(_run_bob_t) * 1.1 if running else 0.0) + body_off.y

	if strip_recover_wing:
		_draw_fury_recover_hands(shoulder_y, s, recover_k, body_off)
	elif knife >= 0.0 and not shield_up:
		_draw_knife(shoulder_y, is_chick)
	elif not dashing and wep_stow < 0.99 and not fury_on:
		_draw_weapon(shoulder_y, is_chick, rpose if use_reload_pose else {}, wep_stow)

	# Properti reload di udara & lantai (magasin kosong, selongsong sniper, bulu ayam)
	_draw_reload_props()

	if shield_raise > 0.001:
		_draw_shield(shoulder_y, is_chick, shield_raise)

	if reloading:
		var ry := -_h - 9.0
		draw_rect(Rect2(-12, ry, 24, 4), Color(0.05, 0.06, 0.09, 0.9))
		draw_rect(Rect2(-11, ry + 1, 22.0 * clampf(reload_ratio, 0.0, 1.0), 2), Color("6ee8ff"))
		# Penanda sekat butir peluru (sniper / shotgun / sisa <= 6) agar pemain tahu tiap peluru masuk
		if reload_target > 1 and reload_target <= 6:
			for i in range(1, reload_target):
				var tx := -11.0 + 22.0 * (float(i) / float(reload_target))
				draw_rect(Rect2(roundf(tx), ry + 1, 1, 2), Color(0.05, 0.06, 0.09, 0.85))
		draw_rect(Rect2(-12, ry, 24, 4), Color(0.45, 0.55, 0.68, 0.8), false, 1.0)

	if stunned:
		for i in 3:
			var a := ms * 6.5 + i * TAU / 3.0
			var sp := Vector2(cos(a) * 10.0, -_h - 8.0 + sin(a) * 3.0)
			draw_rect(Rect2(sp - Vector2(2, 2), Vector2(4, 4)), Color("14121c"))
			draw_rect(Rect2(sp - Vector2(1, 1), Vector2(2, 2)), Color("ffe36b"))

func _draw_death_sequence() -> void:
	var set_data: Dictionary = SKIN_SETS.get(_active_skin_id(), SKIN_SETS["chicken"])
	var hurt_tex := SpriteLib.get_tex(String(set_data["hurt"]))
	var ko_tex := SpriteLib.get_tex(String(set_data["ko"]))
	var s := float(facing if facing != 0 else 1)
	var is_chick := _is_chicken()
	var t := _death_t

	# 1. Bayangan / genangan dramatis di bawah tubuh
	if t >= 0.45:
		var spread := clampf((t - 0.45) / 0.6, 0.0, 1.0)
		if is_chick:
			SpriteLib.draw_shadow(self, 18.0 * (0.6 + 0.4 * spread), 0.42)
		else:
			draw_rect(Rect2(-20.0 * spread, -2.0, 40.0 * spread, 3.0), Color(0.55, 0.06, 0.1, 0.72))
			SpriteLib.draw_shadow(self, 20.0, 0.35)
	else:
		SpriteLib.draw_shadow(self, 12.0, 0.30)

	# 2. Senjata yang terlempar ke samping
	var wtex := SpriteLib.get_tex(WEAPON_TEX.get(weapon_id, WEAPON_TEX["handgun"]))
	if wtex != null:
		draw_set_transform(_drop_gun_pos, _drop_gun_rot, Vector2(1.0, -1.0 if gun_flip else 1.0))
		var wsz := wtex.get_size()
		draw_texture_rect(wtex, Rect2(-wsz.x * 0.5, -wsz.y * 0.5, wsz.x, wsz.y), false, Color(0.85, 0.85, 0.9))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 3. Animasi tubuh jatuh bertahap (Shock -> Tumble -> Bounce KO)
	var tint := Color(2.2, 0.75, 0.75, 1.0) if t < 0.10 else Color.WHITE
	if is_chick:
		if t < 0.24:
			# Tahap 1: Kaget terpental ke atas dengan mata X_X & paruh terbuka
			var k := t / 0.24
			var hop := -sin(k * PI) * 18.0
			var tilt := -s * deg_to_rad(22.0) * k
			var shake_x := sin(t * 75.0) * 2.0 * (1.0 - k)
			if hurt_tex != null:
				draw_set_transform(Vector2(shake_x, hop - 16.0), tilt, Vector2(s, 1.0))
				var sz := hurt_tex.get_size()
				draw_texture_rect(hurt_tex, Rect2(-sz.x * 0.5, -sz.y * 0.5, sz.x, sz.y), false, tint)
		elif t < 0.50:
			# Tahap 2: Berputar jatuh ke lantai
			var k := (t - 0.24) / 0.26
			var ang := -s * lerpf(deg_to_rad(22.0), deg_to_rad(90.0), k * k)
			var cy := lerpf(-22.0, -13.0, k * k)
			if hurt_tex != null:
				draw_set_transform(Vector2(-s * 4.0 * k, cy), ang, Vector2(s, 1.0))
				var sz := hurt_tex.get_size()
				draw_texture_rect(hurt_tex, Rect2(-sz.x * 0.5, -sz.y * 0.5, sz.x, sz.y), false, Color.WHITE)
		else:
			# Tahap 3: Terkapar KO dengan pantulan lembut + debu benturan
			var kt := t - 0.50
			var bounce := -absf(sin(kt * 16.0)) * 5.0 * exp(-kt * 6.0)
			if kt < 0.28:
				var dk := kt / 0.28
				var r := 6.0 + 18.0 * dk
				draw_circle(Vector2(-s * 12.0, -3.0), r * 0.45, Color(0.85, 0.84, 0.9, 0.45 * (1.0 - dk)))
				draw_circle(Vector2(s * 12.0, -3.0), r * 0.45, Color(0.85, 0.84, 0.9, 0.45 * (1.0 - dk)))
			if ko_tex != null:
				draw_set_transform(Vector2(-s * 4.0, bounce), 0.0, Vector2(s, 1.0))
				_draw_centered_bottom(ko_tex, Color.WHITE)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Tahap 4: Roh ayam mungil ber-halo emas melayang naik ala Cuphead!
		if t >= 0.46:
			var st := t - 0.46
			var soul_tex := SpriteLib.get_tex(P_SOUL)
			if soul_tex != null:
				var rise := minf(st * 34.0, 96.0)
				var sway := sin(st * 4.5) * 7.0
				var alpha := clampf(st / 0.25, 0.0, 0.92)
				var sp := Vector2(sway, -22.0 - rise)
				draw_circle(sp, 14.0, Color(0.55, 0.92, 1.0, 0.16 * alpha))
				var ssz := soul_tex.get_size()
				draw_texture_rect(soul_tex, Rect2(sp - ssz * 0.5, ssz), false, Color(1, 1, 1, alpha))
	else:
		# Animasi mati Agen: berlutut terhuyung -> jatuh berat ke aspal -> terkapar
		if t < 0.30:
			var k := t / 0.30
			var shake_x := sin(t * 60.0) * 1.8 * (1.0 - k)
			if hurt_tex != null:
				draw_set_transform(Vector2(shake_x, 0.0), 0.0, Vector2(s, 1.0))
				_draw_centered_bottom(hurt_tex, tint)
		elif t < 0.58:
			var k := (t - 0.30) / 0.28
			var ang := s * lerpf(0.0, deg_to_rad(78.0), k * k)
			if hurt_tex != null:
				draw_set_transform(Vector2(s * 6.0 * k, -14.0 * (1.0 - k * 0.5)), ang, Vector2(s, 1.0))
				var sz := hurt_tex.get_size()
				draw_texture_rect(hurt_tex, Rect2(-sz.x * 0.5, -sz.y * 0.5, sz.x, sz.y), false, Color.WHITE)
		else:
			var kt := t - 0.58
			if kt < 0.25:
				var dk := kt / 0.25
				draw_circle(Vector2(s * 10.0, -3.0), 8.0 * dk, Color(0.75, 0.72, 0.78, 0.4 * (1.0 - dk)))
			if ko_tex != null:
				draw_set_transform(Vector2(s * 4.0, 0.0), 0.0, Vector2(s, 1.0))
				_draw_centered_bottom(ko_tex, Color.WHITE)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 4. Bulu beterbangan / percikan
	for pt in _death_particles:
		var pos: Vector2 = pt["pos"]
		var sz: Vector2 = pt["size"]
		var col: Color = pt["col"]
		var rot := 0.0 if bool(pt["landed"]) else sin(_death_t * 6.0 + float(pt["phase"])) * 0.7
		draw_set_transform(pos, rot)
		draw_rect(Rect2(-sz * 0.5 - Vector2(1, 1), sz + Vector2(2, 2)), Color(0.05, 0.04, 0.08, 0.8))
		draw_rect(Rect2(-sz * 0.5, sz), col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_centered_bottom(tex: Texture2D, tint: Color) -> void:
	var sz := tex.get_size()
	draw_texture_rect(tex, Rect2(-floorf(sz.x * 0.5), -sz.y + 2.0, sz.x, sz.y), false, tint)

func _is_heavy_weapon(wid := "") -> bool:
	var id := wid if wid != "" else weapon_id
	return id == "shotgun" or id == "sniper"

func _draw_weapon(shoulder_y: float, is_chick: bool, rpose := {}, stow := 0.0) -> void:
	var wtex := SpriteLib.get_tex(WEAPON_TEX.get(weapon_id, WEAPON_TEX["handgun"]))
	var arm_tex := SpriteLib.get_tex(_wing_tex_path())
	var s := float(facing if facing != 0 else 1)
	var is_heavy := _is_heavy_weapon()
	var is_reloading_pose := (not rpose.is_empty()) and _reload_blend > 0.04 and stow < 0.5
	var is_cycling_pose := (not is_reloading_pose) and _cycling and stow < 0.25 and (weapon_id == "sniper" or weapon_id == "shotgun")
	var cpose := _compute_cycle_pose(weapon_id, _cycle_progress) if is_cycling_pose else {}
	var use_two_hands := is_heavy or is_reloading_pose
	var base_reload_ang := 0.0 if s > 0.0 else PI
	var render_aim := lerp_angle(_smooth_aim, base_reload_ang, maxf(0.75 * _reload_blend, stow * 0.85))
	var flip_y := -1.0 if cos(render_aim) < 0.0 else 1.0
	var wep_alpha := clampf(1.0 - stow * 1.15, 0.0, 1.0)
	var wep_tint := Color(1.0, 1.0, 1.0, wep_alpha)

	# Recoil halus (senjata berat punya hentakan lebih mantap) & pose reload / kokang / simpan senjata saat angkat perisai
	var recoil_px := (-4.2 if is_heavy else -3.0) * _recoil
	var recoil_pitch := -deg_to_rad(8.0 if is_heavy else 5.5) * _recoil * flip_y
	var reload_pitch := 0.0
	var reload_off := Vector2.ZERO
	var gun_tuck := 0.0
	if is_reloading_pose:
		reload_pitch = -deg_to_rad(float(rpose["gun_pitch_deg"])) * flip_y * _reload_blend
		reload_off = Vector2(rpose["gun_offset"]) * _reload_blend
		gun_tuck = float(rpose.get("gun_tuck_x", 0.0)) * _reload_blend
	elif is_cycling_pose:
		reload_pitch = -deg_to_rad(float(cpose["gun_pitch_deg"])) * flip_y
		reload_off = Vector2(cpose["gun_offset"])
	var stow_pitch := deg_to_rad(46.0) * flip_y * _ease_in_out(stow)
	var stow_off := Vector2(-5.5 * stow, 4.5 * stow)
	var ang := render_aim + recoil_pitch + reload_pitch + stow_pitch

	# Jangkar bahu:
	# - Senjata berat (shotgun/sniper): popor menempel di bahu/dada agar ditopang mantap dengan 2 tangan/sayap
	# - Senjata ringan (handgun/tmp): jangkar bahu depan standar, mendekat ke dada saat reload
	var aim_up := maxf(0.0, -sin(render_aim))
	var normal_pivot_x: float
	var normal_pivot_y_off: float
	var base_gun_x: float
	var is_pitik := _active_skin_id() == "pitik" and not fury_on
	if is_heavy:
		if is_pitik:
			normal_pivot_x = s * ((3.2 + 2.2 * aim_up) if crouching else (2.0 + 3.0 * aim_up))
			normal_pivot_y_off = 0.2 if crouching else 0.8
			base_gun_x = (-3.5 if weapon_id == "shotgun" else -5.0) if crouching else (-2.5 if weapon_id == "shotgun" else -4.5)
		elif is_chick:
			normal_pivot_x = s * ((5.2 + 3.2 * aim_up) if crouching else (2.6 + 4.8 * aim_up))
			normal_pivot_y_off = 0.6 if crouching else 2.0
			base_gun_x = (-3.5 if weapon_id == "shotgun" else -5.2) if crouching else (-2.5 if weapon_id == "shotgun" else -4.5)
		else:
			normal_pivot_x = s * (2.2 + 3.4 * aim_up)
			normal_pivot_y_off = 1.5
			base_gun_x = -3.0 if weapon_id == "shotgun" else -5.0
	else:
		if is_pitik:
			normal_pivot_x = s * ((4.8 if crouching else 4.8) + 0.8 * aim_up)
			normal_pivot_y_off = 0.0
			base_gun_x = 2.2
		else:
			normal_pivot_x = s * (((7.2 if crouching else 6.5) + 3.0 * aim_up) if is_chick else (4.0 + 2.0 * aim_up))
			normal_pivot_y_off = 0.0
			base_gun_x = 5.0 if is_chick else 4.0
	var reload_pivot_x := s * ((5.6 if crouching else 5.2) if is_chick else 4.6)
	var reload_pivot_y_off := (0.6 if crouching else 2.4) if is_chick else 2.2
	var pivot := Vector2(
		lerpf(normal_pivot_x, reload_pivot_x, _reload_blend),
		shoulder_y + lerpf(normal_pivot_y_off, reload_pivot_y_off, _reload_blend)
	)
	var gun_start_x := lerpf(base_gun_x, (5.0 if is_chick else 4.0) - gun_tuck, _reload_blend) + recoil_px + reload_off.x + stow_off.x
	var gun_off_y := reload_off.y + stow_off.y

	# Titik pegangan senjata (gagang belakang / pemicu & forend depan untuk senjata berat)
	var rear_grip_x := 6.5 if weapon_id == "handgun" else (8.0 if weapon_id == "tmp" else (8.5 if weapon_id == "shotgun" else 9.5))
	var rear_grip_world := _weapon_to_player(Vector2(gun_start_x + rear_grip_x, gun_off_y + 2.2), pivot, ang, flip_y)
	var pump_off := float(cpose.get("pump_shift_x", 0.0)) if is_cycling_pose else 0.0
	var forend_x := (19.5 + pump_off) if weapon_id == "shotgun" else 21.5
	var forend_y := 2.2 if weapon_id == "shotgun" else 1.6
	var forend_world := _weapon_to_player(Vector2(gun_start_x + forend_x, gun_off_y + forend_y), pivot, ang, flip_y)

	# 1. Tangan/sayap penopang di BELAKANG senjata (memegang forend saat membidik senjata berat,
	#    atau menopang receiver/gagang saat reload):
	if use_two_hands:
		var sup_sx := (4.6 if crouching else 4.8) if is_pitik else ((6.0 if crouching else 5.8) if is_chick else 5.0)
		var support_shoulder := Vector2(s * sup_sx,
			shoulder_y + ((1.0 if crouching else 1.0) if is_chick else 0.6))
		var support_target := forend_world.lerp(rear_grip_world, _reload_blend) if is_heavy else rear_grip_world
		if is_chick:
			_draw_wing_curved(support_shoulder, support_target, s, true, crouching)
		else:
			var seg_len := 8.4 if is_heavy else 6.2
			_draw_limb_2seg(support_shoulder, support_target, false, s, seg_len, seg_len + 0.5, true)

	# 2. Gambar senjata & detail mekanik (slide / pompa / bolt)
	draw_set_transform(pivot, ang, Vector2(1.0, flip_y))
	if wtex != null:
		var sz := wtex.get_size()
		draw_texture_rect(wtex, Rect2(gun_start_x, -sz.y * 0.5 - 1.0 + gun_off_y, sz.x, sz.y), false, wep_tint)
		if is_reloading_pose:
			_draw_weapon_reload_details(weapon_id, gun_start_x, gun_off_y, rpose)
		elif is_cycling_pose:
			_draw_weapon_reload_details(weapon_id, gun_start_x, gun_off_y, cpose)
		if flash and stow < 0.1:
			var ftex := SpriteLib.get_tex(P_FLASH)
			var muzzle_x := gun_start_x + sz.x
			if ftex != null:
				var fsz := ftex.get_size()
				draw_texture_rect(ftex, Rect2(muzzle_x - 2.0, -fsz.y * 0.5 - 1.5 + gun_off_y, fsz.x, fsz.y), false, Color.WHITE)
	else:
		draw_rect(Rect2(gun_start_x, -2 + gun_off_y, gun_len, 4), Color(gun_color.r, gun_color.g, gun_color.b, wep_alpha))

	# Untuk senjata ringan saat tidak reload, gambar satu lengan/sayap standar
	if not use_two_hands and arm_tex != null:
		var asz := arm_tex.get_size()
		var arm_x0 := -0.8 if is_pitik else -2.0
		draw_texture_rect(arm_tex, Rect2(arm_x0 + recoil_px * 0.55 + stow_off.x * 0.5, -asz.y * 0.5 + 1.0 + stow_off.y * 0.5, asz.x, asz.y), false, Color.WHITE)

	# Kilatan mekanis (mag klik / pompa / kokang / kunci bolt)
	if is_reloading_pose:
		var ga := float(rpose["glint_alpha"]) * _reload_blend
		if ga > 0.05:
			var gpos := Vector2(rpose["glint_pos"]) + Vector2(gun_start_x, gun_off_y)
			_draw_glint(gpos, ga, Color(rpose["glint_color"]))
	elif is_cycling_pose:
		var cga := float(cpose.get("glint_alpha", 0.0))
		if cga > 0.05:
			var cgpos := Vector2(cpose["glint_pos"]) + Vector2(gun_start_x, gun_off_y)
			_draw_glint(cgpos, cga, Color(cpose["glint_color"]))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 3. Tangan/sayap DEPAN (memegang gagang/pemicu senjata berat, atau melakukan aksi reload / kokang bolt):
	#    - Agen: lengan DEKAT dari bahu belakang di bawah syal merah (x = -3.5)
	#    - Ayam: sayap KIRI dari bahu kiri (x = -5.5, menggantikan sayap kiri statis)
	if use_two_hands:
		var rel_sx := (4.2 if crouching else 4.8) if is_pitik else ((4.2 if crouching else 5.5) if is_chick else 3.5)
		var rel_shoulder := Vector2(-s * rel_sx,
			shoulder_y + ((1.4 if crouching else 1.2) if is_chick else 0.6))
		var rest_target := rear_grip_world if (is_heavy or not is_chick) else Vector2(-s * 10.5, shoulder_y + (1.5 if crouching else 3.2))
		var hand_pos := rest_target
		if is_reloading_pose:
			var body_raw := Vector2(rpose["hand_body_pos"])
			var crouch_y_scale := 0.45 if crouching else 1.0
			var body_target := Vector2(body_raw.x * s, minf(shoulder_y + body_raw.y * crouch_y_scale, -2.5))
			var wep_local := Vector2(rpose["hand_weapon_pos"]) + Vector2(gun_start_x, gun_off_y)
			var wep_target := _weapon_to_player(wep_local, pivot, ang, flip_y)
			var active_target := body_target.lerp(wep_target, clampf(float(rpose["hand_mix"]), 0.0, 1.0))
			hand_pos = rest_target.lerp(active_target, _reload_blend)

			var prop_kind := String(rpose.get("prop_kind", ""))
			if prop_kind != "":
				var poff := Vector2(rpose.get("prop_offset", Vector2(1.0, -2.0)))
				_draw_reload_prop_local(prop_kind, hand_pos + Vector2(poff.x * s, poff.y))
		elif is_cycling_pose and float(cpose.get("hand_mix", 0.0)) > 0.01:
			var cwep := Vector2(cpose["hand_weapon_pos"]) + Vector2(gun_start_x, gun_off_y)
			var ctarget := _weapon_to_player(cwep, pivot, ang, flip_y)
			hand_pos = rest_target.lerp(ctarget, clampf(float(cpose["hand_mix"]), 0.0, 1.0))

		if is_chick:
			_draw_wing_curved(rel_shoulder, hand_pos, s, false, crouching)
		else:
			_draw_limb_2seg(rel_shoulder, hand_pos, false, s, 7.6, 8.2, false)

func _draw_wing_curved(shoulder: Vector2, tip: Vector2, s: float, is_back: bool, slim := false) -> void:
	var d := tip - shoulder
	var dist := d.length()
	var mid := shoulder.lerp(tip, 0.5)
	if dist > 2.0:
		# Lengkungan lembut ke bawah seperti sayap ayam yang gemuk & luwes (saat jongkok melengkung di bawah paruh)
		var dir := d / dist
		var down_perp := Vector2(-dir.y, dir.x) * s
		if down_perp.y < 0.0:
			down_perp = -down_perp
		mid += down_perp * clampf(dist * (0.20 if slim else 0.14), 0.6, 2.4 if slim else 1.8)
	var out := Color(0.07, 0.06, 0.10, 0.94)
	var sk := _active_skin_id()
	var sleeve_fill := Color("ebe5dc") if is_back else Color("faf6f0")
	var sleeve_hi := Color("f7f3ed") if is_back else Color.WHITE
	var hand_fill := Color("ebe5dc") if is_back else Color("faf6f0")
	var hand_hi := Color("f7f3ed") if is_back else Color.WHITE
	if sk == "pitik":
		sleeve_fill = Color("e8b220") if is_back else Color("ffe044")
		sleeve_hi = Color("ffe044") if is_back else Color("fff698")
		hand_fill = sleeve_fill
		hand_hi = sleeve_hi
	elif sk == "zoro":
		sleeve_fill = Color("264a28") if is_back else Color("386838")
		sleeve_hi = Color("386838") if is_back else Color("4e864a")
	elif sk == "leon":
		sleeve_fill = Color("3c2624") if is_back else Color("563832")
		sleeve_hi = Color("563832") if is_back else Color("704c42")
	elif sk == "jagoan":
		sleeve_fill = Color("246c3a") if is_back else Color("34904e")
		sleeve_hi = Color("34904e") if is_back else Color("54b86a")
		hand_fill = Color("ebe5dc") if is_back else Color("faf6f0")
		hand_hi = Color("f7f3ed") if is_back else Color.WHITE
	elif sk == "emas":
		sleeve_fill = Color("b88016") if is_back else Color("e0aa28")
		sleeve_hi = Color("e0aa28") if is_back else Color("ffd85a")
		hand_fill = Color("d8a020") if is_back else Color("f8cc44")
		hand_hi = Color("f8cc44") if is_back else Color("fff09a")
	elif sk == "bayangan":
		sleeve_fill = Color("221834") if is_back else Color("342652")
		sleeve_hi = Color("342652") if is_back else Color("564080")
		hand_fill = Color("4a366a") if is_back else Color("684e92")
		hand_hi = Color("684e92") if is_back else Color("8a6eb8")
	var w_out := 5.0 if slim else 6.4
	var w_in := 3.0 if slim else 4.2
	draw_line(shoulder, mid, out, w_out)
	draw_line(mid, tip, out, w_out - 0.5)
	draw_circle(mid, w_out * 0.48, out)
	draw_circle(tip, 2.3 if slim else 2.7, out)
	draw_line(shoulder, mid, sleeve_fill, w_in)
	draw_line(mid, tip, sleeve_fill if sk == "chicken" else hand_fill, w_in - 0.4)
	draw_circle(mid, w_in * 0.48, sleeve_fill)
	draw_circle(tip, 1.5 if slim else 1.85, hand_fill)
	draw_line(shoulder + Vector2(0, -0.6), mid + Vector2(0, -0.6), sleeve_hi, 0.9 if slim else 1.1)
	draw_line(mid + Vector2(0, -0.6), tip + Vector2(0, -0.6), hand_hi, 0.8 if slim else 1.0)

## Goretan mata tertutup + bekas luka merah + 3 anting emas Zoro.
## Digambar tanpa flip horizontal sehingga SELALU berada di mata yang sama (sisi kanan paruh / mata kiri Zoro)
## ke mana pun arah hadap pemain (kanan maupun kiri)!
func _draw_zoro_face_marks(draw_s: float) -> void:
	var dy := 0.0
	match _cur_pose:
		"run_0", "run_2": dy = -2.0
		"run_1", "run_3": dy = -1.0
		"crouch": dy = 13.0
	# Posisi mata sisi kanan paruh pada kanvas lokal (42x48 centered bottom: x=-21..21, y=-46..2)
	# Saat draw_s > 0: mata kanan di x = +5..+6; saat draw_s < 0: mata kanan hasil flip di x = +3..+5
	var ex := 5.0 if draw_s > 0.0 else 3.0
	var ey := -23.0 + dy
	var bg := Color("faf6f0")
	var ink := Color("0c0a10")
	var scar := Color("a83630")
	var gold := Color("f8cc38")
	var gold_sh := Color("d4941e")

	# Tutupi mata terbuka default pada sisi kanan paruh
	draw_rect(Rect2(ex - 1.0, ey - 1.0, 4.0, 5.0), bg)
	# Bekas luka vertikal merah menembus mata
	draw_rect(Rect2(ex, ey - 2.0, 1.0, 7.0), scar)
	# Garis mata tertutup menyipit miring tipis
	draw_rect(Rect2(ex - 1.0, ey + 2.0, 1.0, 1.0), ink)
	draw_rect(Rect2(ex, ey + 1.0, 2.0, 1.0), ink)
	draw_rect(Rect2(ex + 2.0, ey, 1.0, 1.0), ink)

	# 3 anting emas di bawah pipi sisi kanan (ikut tetap di sisi yang sama!)
	var ear_x := (8.0 if draw_s > 0.0 else 7.0)
	var ear_y := -18.0 + dy
	draw_rect(Rect2(ear_x - 1.0, ear_y - 1.0, 5.0, 5.0), ink)
	draw_rect(Rect2(ear_x, ear_y, 1.0, 2.0), gold)
	draw_rect(Rect2(ear_x, ear_y + 2.0, 1.0, 1.0), gold_sh)
	draw_rect(Rect2(ear_x + 2.0, ear_y, 1.0, 2.0), gold)
	draw_rect(Rect2(ear_x + 2.0, ear_y + 2.0, 1.0, 1.0), gold_sh)

## Ekspresi mata pusing (> <) saat pegang kepala dan terpejam rapat (- -) saat menggelengkan kepala.
func _draw_dizzy_eyes(shaking: bool, draw_s := 1.0) -> void:
	var bg := Color("faf6f0")
	var ink := Color("0c0a10")
	var is_zoro := (Settings.player_skin == "zoro")
	# Pada Zoro, mata yang berbekas luka adalah sisi kanan layar (di ruang lokal sprite: x=+5 saat draw_s>0, x=-5 saat draw_s<0)
	var skip_left_local := is_zoro and draw_s < 0.0
	var skip_right_local := is_zoro and draw_s > 0.0
	if not skip_left_local:
		draw_rect(Rect2(-6.0, -24.0, 4.0, 4.0), bg)
	if not skip_right_local:
		draw_rect(Rect2(4.0, -24.0, 4.0, 4.0), bg)
	if shaking:
		if not skip_left_local:
			draw_rect(Rect2(-6.0, -22.0, 3.0, 1.0), ink)
		if not skip_right_local:
			draw_rect(Rect2(5.0, -22.0, 3.0, 1.0), ink)
	else:
		if not skip_left_local:
			draw_rect(Rect2(-6.0, -23.0, 1.0, 1.0), ink)
			draw_rect(Rect2(-5.0, -22.0, 2.0, 1.0), ink)
			draw_rect(Rect2(-6.0, -21.0, 1.0, 1.0), ink)
		if not skip_right_local:
			draw_rect(Rect2(7.0, -23.0, 1.0, 1.0), ink)
			draw_rect(Rect2(5.0, -22.0, 2.0, 1.0), ink)
			draw_rect(Rect2(7.0, -21.0, 1.0, 1.0), ink)

## Kedua sayap/tangan naik memegang pelipis kepala saat pusing, lalu turun saat menggelengkan kepala!
func _draw_fury_recover_hands(shoulder_y: float, s: float, k: float, body_off: Vector2) -> void:
	var lift := 0.0
	if k < 0.24:
		lift = _ease_out(clampf((k - 0.10) / 0.14, 0.0, 1.0))
	elif k < 0.56:
		lift = 1.0
	else:
		lift = 1.0 - _ease_in_out(clampf((k - 0.56) / 0.22, 0.0, 1.0))

	var rub := sin(_fury_recover_t * 11.0) * 1.1 if (k >= 0.22 and k < 0.56) else 0.0
	var ox := body_off.x * s
	var sh_back := Vector2(-s * 6.0 + ox, shoulder_y + 1.0)
	var sh_front := Vector2(s * 6.0 + ox, shoulder_y + 1.0)
	var rest_back := Vector2(-s * 10.5 + ox, shoulder_y + 3.0)
	var rest_front := Vector2(s * 10.0 + ox, shoulder_y + 2.5)
	var head_back := Vector2(-s * 10.0 + ox, -27.5 + body_off.y + rub)
	var head_front := Vector2(s * 9.5 + ox, -27.0 + body_off.y - rub)

	_draw_wing_curved(sh_back, rest_back.lerp(head_back, lift), s, true, false)
	_draw_wing_curved(sh_front, rest_front.lerp(head_front, lift), s, false, false)

func _weapon_to_player(local_pt: Vector2, pivot: Vector2, ang: float, flip_y: float) -> Vector2:
	return pivot + Vector2(local_pt.x, local_pt.y * flip_y).rotated(ang)

func _solve_elbow(a: Vector2, b: Vector2, l1: float, l2: float, bend_sign: float) -> Vector2:
	var d := b - a
	var raw_len := d.length()
	var dist := clampf(raw_len, 0.5, l1 + l2 - 0.1)
	var dir := d / maxf(raw_len, 0.001)
	var cos_a := clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
	var sin_a := sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var perp := Vector2(-dir.y, dir.x) * bend_sign
	return a + (dir * cos_a + perp * sin_a) * l1

func _draw_limb_2seg(shoulder: Vector2, hand: Vector2, is_chick: bool, s: float,
		l1: float, l2: float, is_back: bool) -> void:
	var elbow := _solve_elbow(shoulder, hand, l1, l2, s)
	var out := Color(0.07, 0.06, 0.10, 0.94)
	var w_out := 6.6 if is_chick else 5.8
	var w_in := 4.4 if is_chick else 3.8

	# Outline gelap menyeluruh (bahu -> siku -> tangan)
	draw_line(shoulder, elbow, out, w_out)
	draw_line(elbow, hand, out, w_out - 0.4)
	draw_circle(elbow, w_out * 0.5, out)
	draw_circle(hand, (2.7 if is_chick else 2.4), out)

	if is_chick:
		# Sayap putih ayam (sayap belakang/penopang sedikit teduh agar ada kedalaman)
		var fill := Color("ebe5dc") if is_back else Color("faf6f0")
		var hi := Color("f7f3ed") if is_back else Color.WHITE
		draw_line(shoulder, elbow, fill, w_in)
		draw_line(elbow, hand, fill, w_in - 0.4)
		draw_circle(elbow, w_in * 0.48, fill)
		draw_circle(hand, 1.85, fill)
		draw_line(shoulder + Vector2(0, -0.8), elbow + Vector2(0, -0.8), hi, 1.2)
		draw_line(elbow + Vector2(0, -0.8), hand + Vector2(0, -0.8), hi, 1.1)
	else:
		# Lengan jaket taktis biru-abu Agen + sarung tangan gelap (lengan jauh lebih gelap)
		var sleeve := Color("243042") if is_back else Color("4a5f7d")
		var sleeve_hi := Color("33445c") if is_back else Color("6c84a6")
		var glove := Color("1a161c") if is_back else Color("2b2429")
		var wrist := elbow.lerp(hand, 0.72)
		draw_line(shoulder, elbow, sleeve, w_in)
		draw_circle(elbow, w_in * 0.48, sleeve)
		draw_line(elbow, wrist, sleeve, w_in - 0.4)
		draw_line(shoulder + Vector2(0, -0.8), elbow + Vector2(0, -0.8), sleeve_hi, 1.1)
		draw_line(elbow + Vector2(0, -0.8), wrist + Vector2(0, -0.8), sleeve_hi, 1.0)
		draw_line(wrist, hand, glove, w_in - 0.5)
		draw_circle(hand, 1.6, glove)

## Menghasilkan versi sprite tubuh Ayam tanpa sayap kiri statis (dicache) agar sayap kiri asli
## bisa dianimasikan secara alami saat reload tanpa terlihat seperti punya dua sayap di satu sisi.
func _get_chicken_reload_tex(tex: Texture2D) -> Texture2D:
	if tex == null or crouching:
		return tex
	var sk := _active_skin_id()
	var key := (tex.resource_path if tex.resource_path != "" else str(tex.get_rid())) + "|" + sk
	if _chick_reload_tex_cache.has(key):
		return _chick_reload_tex_cache[key]
	var img := tex.get_image()
	if img == null or img.get_width() < 28 or img.get_height() < 40:
		return tex
	img = img.duplicate()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var outline := Color("14121c")
	if sk in ["jagoan", "emas", "bayangan"]:
		# Hapus HANYA lengan kiri statis (x<=13, y=31..38) tanpa menyentuh dada (x>=14), syal (y<=30), atau jubah bawah (y>=39)!
		var y0 := 32 if sk == "bayangan" else 31
		for y in range(y0, 39):
			for x in range(0, 14):
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			if img.get_pixel(15, y).a > 0.5:
				img.set_pixel(14, y, outline)
		var v7_tex := ImageTexture.create_from_image(img)
		_chick_reload_tex_cache[key] = v7_tex
		return v7_tex
	if sk == "pitik":
		# Pitik: kepala bulat sampai y=34, sayap mungil hanya di y=36..40 x<=14 -> potong hanya sayap mungilnya!
		for y in range(36, 41):
			for x in range(0, 15):
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			if img.get_pixel(16, y).a > 0.5:
				img.set_pixel(15, y, outline)
		var pt_tex := ImageTexture.create_from_image(img)
		_chick_reload_tex_cache[key] = pt_tex
		return pt_tex
	var cleaned_y38 := false
	for y in range(29, 40):
		var opaque := 0
		for x in range(16, 25):
			if img.get_pixel(x, y).a > 0.5:
				opaque += 1
		if opaque < 7:
			continue
		if y == 39:
			if cleaned_y38:
				for x in range(10, 15):
					img.set_pixel(x, y, Color(0, 0, 0, 0))
			continue
		if y == 38:
			cleaned_y38 = true
		for x in range(0, 15):
			img.set_pixel(x, y, Color(0, 0, 0, 0))
		if img.get_pixel(16, y).a > 0.5:
			img.set_pixel(15, y, outline)
			var p16 := img.get_pixel(16, y)
			var p17 := img.get_pixel(17, y)
			if (p16.r + p16.g + p16.b) < 0.55 and (p17.r + p17.g + p17.b) > 2.0:
				img.set_pixel(16, y, p17)
	var out_tex := ImageTexture.create_from_image(img)
	_chick_reload_tex_cache[key] = out_tex
	return out_tex

# ---------- animasi reload per senjata & karakter ----------
func _update_reload_events() -> void:
	var is_chick := _is_chicken()
	var new_session := reloading and (not _was_reloading or reload_seq != _last_reload_seq)
	if new_session:
		_last_reload_seq = reload_seq
		_reload_wid = weapon_id
		_reload_last_target = maxi(reload_target, 1)
		_reload_last_loaded = reload_loaded
		_reload_ejected = false
		_reload_racked = false
	if reloading:
		_reload_wid = weapon_id
		_reload_last_ratio = reload_ratio
		_reload_last_target = maxi(reload_target, 1)
		var s := float(facing if facing != 0 else 1)
		var sy := (-10.5 if crouching else -13.5) if is_chick else (-_h + (16.0 if crouching else 21.0))

		# Ejeksi magasin kosong / selongsong sniper sekali per sesi reload
		if not _reload_ejected:
			if weapon_id == "handgun" and reload_ratio >= 0.14:
				_reload_ejected = true
				_spawn_reload_prop("pistol_mag", Vector2(s * 12.0, sy + 2.0),
					Vector2(-s * (26.0 if is_chick else 16.0), -35.0 if is_chick else -12.0),
					-s * (11.0 if is_chick else 6.5))
				if is_chick:
					_spawn_reload_feathers(Vector2(s * 8.0, sy - 2.0), 2)
			elif weapon_id == "tmp" and reload_ratio >= 0.19:
				_reload_ejected = true
				_spawn_reload_prop("tmp_mag", Vector2(s * 18.0, sy + 2.0),
					Vector2(-s * (44.0 if is_chick else 24.0), -46.0 if is_chick else -18.0),
					-s * (13.0 if is_chick else 8.0))
				if is_chick:
					_spawn_reload_feathers(Vector2(s * 10.0, sy - 3.0), 2)
			elif weapon_id == "sniper" and reload_ratio >= 0.09:
				_reload_ejected = true
				_spawn_reload_prop("sniper_casing", Vector2(s * 17.0, sy - 6.0),
					Vector2(-s * (48.0 if is_chick else 38.0), -95.0),
					-s * 16.0)
				if is_chick:
					_spawn_reload_feathers(Vector2(s * 9.0, sy - 4.0), 1)

		# Saat tiap peluru masuk (shotgun / sniper), beri kepakan bulu mungil untuk Ayam
		if reload_loaded > _reload_last_loaded:
			_reload_last_loaded = reload_loaded
			if is_chick and (weapon_id == "shotgun" or weapon_id == "sniper"):
				if reload_loaded % 2 == 1 or reload_loaded == reload_target:
					_spawn_reload_feathers(Vector2(s * 10.0, sy - 2.0), 1)

		# Kilatan / bulu akhir saat kokang slide, pompa shotgun, atau kunci bolt sniper
		if not _reload_racked and reload_ratio >= 0.88:
			_reload_racked = true
			if is_chick:
				_spawn_reload_feathers(Vector2(s * 12.0, sy - 4.0), 2 if weapon_id == "sniper" else 1)
	_was_reloading = reloading

## Event pasca-tembak (kokang bolt sniper + lontar selongsong kuningan, pompa shotgun + selongsong merah).
## Murni visual & batal seketika jika ganti senjata!
func _update_cycle_events() -> void:
	if not _cycling or fury_on or dashing or shield_up:
		return
	if _cycle_seq != _last_cycle_seq:
		_last_cycle_seq = _cycle_seq
		_cycle_ejected = false
		_cycle_clicked = false
	var s := float(facing if facing != 0 else 1)
	var sy := (-8.0 if crouching else -13.5) if _is_chicken() else (-_h + (16.0 if crouching else 21.0))
	if weapon_id == "sniper":
		if not _cycle_ejected and _cycle_progress >= 0.34:
			_cycle_ejected = true
			_spawn_reload_prop("sniper_casing", Vector2(s * 13.0, sy - 5.0),
				Vector2(-s * randf_range(38.0, 56.0), -randf_range(88.0, 112.0)),
				-s * randf_range(14.0, 20.0))
			Sfx.play("reload_step", -9.0, 1.28)
		if not _cycle_clicked and _cycle_progress >= 0.78:
			_cycle_clicked = true
			Sfx.play("reload_rack", -9.5, 1.22)
	elif weapon_id == "shotgun":
		if not _cycle_ejected and _cycle_progress >= 0.34:
			_cycle_ejected = true
			_spawn_reload_prop("shell", Vector2(s * 12.0, sy - 3.0),
				Vector2(-s * randf_range(32.0, 48.0), -randf_range(76.0, 98.0)),
				-s * randf_range(12.0, 18.0))
			Sfx.play("reload_step", -9.5, 0.86)
		if not _cycle_clicked and _cycle_progress >= 0.74:
			_cycle_clicked = true
			Sfx.play("reload_rack", -11.0, 0.96)

## Pose kokang bolt sniper & pompa shotgun pasca-tembak (ringan, tetap bebas membidik!).
func _compute_cycle_pose(wid: String, r: float) -> Dictionary:
	var pose := {
		"gun_pitch_deg": 0.0,
		"gun_offset": Vector2.ZERO,
		"hand_weapon_pos": Vector2(14.0, -2.5),
		"hand_mix": 0.0,
		"slide_pull": 0.0,
		"pump_shift_x": 0.0,
		"bolt_pull": 0.0,
		"glint_pos": Vector2(15.0, -2.5),
		"glint_alpha": 0.0,
		"glint_color": Color("9ee8ff"),
	}
	if wid == "sniper":
		if r < 0.14 or r > 0.96:
			return pose
		var env := _ease_out(clampf((r - 0.14) / 0.14, 0.0, 1.0)) * _ease_out(clampf((0.96 - r) / 0.14, 0.0, 1.0))
		var bolt := 0.0
		if r >= 0.22 and r < 0.50:
			bolt = _ease_in_out((r - 0.22) / 0.28)
		elif r >= 0.50 and r < 0.82:
			bolt = 1.0 - _ease_in_out((r - 0.50) / 0.32)
		pose["bolt_pull"] = bolt
		pose["gun_pitch_deg"] = 10.0 * env + 3.5 * bolt
		pose["gun_offset"] = Vector2(-1.5 * bolt, -0.8 * env)
		pose["hand_mix"] = env
		pose["hand_weapon_pos"] = Vector2(15.0 - bolt * 5.0, -2.5 - bolt * 2.5)
		if r >= 0.74 and r <= 0.92:
			pose["glint_alpha"] = sin(clampf((r - 0.74) / 0.18, 0.0, 1.0) * PI)
			pose["glint_pos"] = Vector2(14.5, -2.5)
			pose["glint_color"] = Color("9ee8ff")
	elif wid == "shotgun":
		if r < 0.16 or r > 0.90:
			return pose
		var pump := 0.0
		if r >= 0.18 and r < 0.48:
			pump = _ease_in_out((r - 0.18) / 0.30)
		elif r >= 0.48 and r < 0.80:
			pump = 1.0 - _ease_in_out((r - 0.48) / 0.32)
		pose["pump_shift_x"] = -4.8 * pump
		pose["gun_pitch_deg"] = 6.5 * pump
		pose["gun_offset"] = Vector2(-1.4 * pump, -0.5 * pump)
		if r >= 0.72 and r <= 0.88:
			pose["glint_alpha"] = sin(clampf((r - 0.72) / 0.16, 0.0, 1.0) * PI) * 0.85
			pose["glint_pos"] = Vector2(17.0, -1.0)
			pose["glint_color"] = Color("ffd36b")
	return pose

func _spawn_reload_prop(kind: String, pos: Vector2, vel: Vector2, spin: float) -> void:
	if _reload_props.size() >= 24:
		_reload_props.pop_front()
	_reload_props.append({
		"kind": kind,
		"pos": pos,
		"vel": vel,
		"rot": randf_range(-0.3, 0.3),
		"spin": spin,
		"life": 1.35,
		"max_life": 1.35,
		"phase": randf_range(0.0, TAU),
		"landed": false,
	})

func _spawn_reload_feathers(origin: Vector2, count: int) -> void:
	for i in count:
		var ang := randf_range(-PI * 0.85, -PI * 0.15)
		var spd := randf_range(26.0, 58.0)
		_spawn_reload_prop("feather", origin + Vector2(randf_range(-3.0, 3.0), randf_range(-3.0, 3.0)),
			Vector2.from_angle(ang) * spd, randf_range(-4.0, 4.0))

func _step_reload_props(delta: float) -> void:
	if _reload_props.is_empty():
		return
	var i := _reload_props.size() - 1
	while i >= 0:
		var pr: Dictionary = _reload_props[i]
		pr["life"] = float(pr["life"]) - delta
		if float(pr["life"]) <= 0.0:
			_reload_props.remove_at(i)
			i -= 1
			continue
		if not bool(pr["landed"]):
			var vel: Vector2 = pr["vel"]
			var pos: Vector2 = pr["pos"]
			var kind: String = String(pr["kind"])
			if kind == "feather":
				vel.y = minf(vel.y + 110.0 * delta, 26.0)
				vel.x = move_toward(vel.x, sin(float(pr["life"]) * 8.0 + float(pr["phase"])) * 18.0, 120.0 * delta)
				pr["rot"] = sin(float(pr["life"]) * 7.0 + float(pr["phase"])) * 0.55
			else:
				vel.y += 420.0 * delta
				pr["rot"] = float(pr["rot"]) + float(pr["spin"]) * delta
			pos += vel * delta
			if pos.y >= -2.0:
				pos.y = -2.0
				if kind != "feather" and absf(vel.y) > 45.0:
					vel.y = -vel.y * 0.34
					vel.x *= 0.55
					pr["spin"] = float(pr["spin"]) * 0.45
				else:
					vel = Vector2.ZERO
					pr["spin"] = 0.0
					pr["landed"] = true
			pr["pos"] = pos
			pr["vel"] = vel
		i -= 1

func _draw_reload_props() -> void:
	if _reload_props.is_empty():
		return
	for pr in _reload_props:
		var life := float(pr["life"])
		var alpha := clampf(life / 0.35, 0.0, 1.0)
		var kind := String(pr["kind"])
		var pos: Vector2 = pr["pos"]
		var rot := float(pr["rot"])
		draw_set_transform(pos, rot, Vector2.ONE)
		_draw_reload_prop_local(kind, Vector2.ZERO, alpha, false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_reload_prop_local(kind: String, p: Vector2, alpha := 1.0, fresh := true) -> void:
	var out := Color(0.08, 0.07, 0.11, 0.92 * alpha)
	match kind:
		"pistol_mag":
			var r := Rect2(p.x - 1.5, p.y - 3.0, 3.0, 6.0)
			draw_rect(r.grow(1.0), out)
			draw_rect(r, Color(0.22, 0.26, 0.33, alpha))
			draw_rect(Rect2(r.position.x, r.position.y, 1.0, r.size.y), Color(0.42, 0.48, 0.58, alpha))
			if fresh:
				draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 1.5), Color(1.0, 0.83, 0.42, alpha))
		"tmp_mag":
			var r := Rect2(p.x - 1.5, p.y - 4.5, 3.0, 9.0)
			draw_rect(r.grow(1.0), out)
			draw_rect(r, Color(0.20, 0.24, 0.31, alpha))
			draw_rect(Rect2(r.position.x, r.position.y, 1.0, r.size.y), Color(0.45, 0.52, 0.64, alpha))
			if fresh:
				draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 2.0), Color(1.0, 0.86, 0.45, alpha))
		"shell":
			var r := Rect2(p.x - 2.5, p.y - 1.5, 5.0, 3.0)
			draw_rect(r.grow(1.0), out)
			draw_rect(Rect2(r.position.x, r.position.y, 2.0, 3.0), Color(0.98, 0.80, 0.34, alpha))
			draw_rect(Rect2(r.position.x + 2.0, r.position.y, 3.0, 3.0), Color(0.86, 0.20, 0.24, alpha))
			draw_rect(Rect2(r.position.x + 2.0, r.position.y, 3.0, 1.0), Color(1.0, 0.48, 0.48, alpha))
		"sniper_round":
			var r := Rect2(p.x - 3.0, p.y - 1.0, 6.0, 2.0)
			draw_rect(r.grow(1.0), out)
			draw_rect(Rect2(r.position.x, r.position.y, 4.0, 2.0), Color(0.96, 0.78, 0.32, alpha))
			draw_rect(Rect2(r.position.x + 4.0, r.position.y, 2.0, 2.0), Color(0.62, 0.91, 1.0, alpha))
		"sniper_casing":
			var r := Rect2(p.x - 2.5, p.y - 1.0, 5.0, 2.0)
			draw_rect(r.grow(1.0), out)
			draw_rect(r, Color(0.96, 0.77, 0.31, alpha))
			draw_rect(Rect2(r.position.x, r.position.y, 5.0, 1.0), Color(1.0, 0.92, 0.62, alpha))
		"feather":
			var r := Rect2(p.x - 2.0, p.y - 1.0, 4.0, 2.0)
			draw_rect(r.grow(0.8), Color(0.08, 0.07, 0.11, 0.65 * alpha))
			draw_rect(r, Color(0.98, 0.96, 0.93, alpha))

func _draw_weapon_reload_details(wid: String, gun_start_x: float, gun_off_y: float, rpose: Dictionary) -> void:
	var out := Color(0.06, 0.06, 0.09, 0.95)
	var slide_pull := float(rpose["slide_pull"])
	var pump_shift := float(rpose["pump_shift_x"])
	var bolt_pull := float(rpose["bolt_pull"])

	if wid == "handgun" and slide_pull > 0.04:
		var sx := gun_start_x + 4.0 - slide_pull * 4.5
		var sy := -5.5 + gun_off_y
		# Ejection port terbuka + slide ditarik ke belakang
		draw_rect(Rect2(gun_start_x + 11.0, sy + 1.0, 4.5 * slide_pull, 2.0), Color("ffd36b"))
		draw_rect(Rect2(sx - 1.0, sy - 1.0, 12.0, 4.5), out)
		draw_rect(Rect2(sx, sy, 10.0, 2.5), Color("b8c6db"))
		draw_rect(Rect2(sx, sy, 10.0, 1.0), Color("eef4ff"))
	elif wid == "tmp" and slide_pull > 0.04:
		var sx := gun_start_x + 7.5 - slide_pull * 4.5
		var sy := -6.5 + gun_off_y
		draw_rect(Rect2(sx - 1.0, sy - 1.0, 5.0, 4.0), out)
		draw_rect(Rect2(sx, sy, 3.0, 2.0), Color("d5e2f5"))
	elif wid == "shotgun" and absf(pump_shift) > 0.1:
		# Forend kayu bergeser mundur-maju di bawah laras saat pompa
		var px := gun_start_x + 17.0 + pump_shift
		var py := -0.5 + gun_off_y
		draw_rect(Rect2(px - 1.0, py - 1.0, 8.5, 5.0), out)
		draw_rect(Rect2(px, py, 6.5, 3.0), Color("9e5a34"))
		draw_rect(Rect2(px, py, 6.5, 1.0), Color("cf8350"))
	elif wid == "sniper" and bolt_pull > 0.04:
		# Breech terbuka + tuas bolt terangkat & tertarik ke belakang
		var bx := gun_start_x + 15.0 - bolt_pull * 5.0
		var by := -2.5 - bolt_pull * 2.5 + gun_off_y
		draw_rect(Rect2(gun_start_x + 12.5, -2.5 + gun_off_y, 5.0, 2.0), Color(0.06, 0.08, 0.12, 0.95))
		draw_rect(Rect2(gun_start_x + 13.5, -2.0 + gun_off_y, 3.0, 1.0), Color(0.55, 0.90, 1.0, 0.55 * bolt_pull))
		draw_line(Vector2(gun_start_x + 14.5 - bolt_pull * 3.5, -1.5 + gun_off_y), Vector2(bx, by), out, 3.0)
		draw_line(Vector2(gun_start_x + 14.5 - bolt_pull * 3.5, -1.5 + gun_off_y), Vector2(bx, by), Color("dce6f5"), 1.5)
		draw_circle(Vector2(bx, by), 2.1, out)
		draw_circle(Vector2(bx, by), 1.3, Color("eef6ff"))

func _draw_glint(pos: Vector2, alpha: float, col: Color) -> void:
	var c := Color(col.r, col.g, col.b, clampf(alpha, 0.0, 1.0))
	var arm := 2.5 + 3.0 * alpha
	draw_line(pos - Vector2(arm, 0), pos + Vector2(arm, 0), c, 1.2)
	draw_line(pos - Vector2(0, arm), pos + Vector2(0, arm), c, 1.2)
	draw_rect(Rect2(pos - Vector2(1, 1), Vector2(2, 2)), Color(1, 1, 1, c.a))

## Menghitung pose reload deterministik per senjata (handgun, tmp, shotgun, sniper) dan karakter (Agen / Ayam).
func compute_reload_pose(wid: String, r: float, target_n: int, is_chick: bool) -> Dictionary:
	r = clampf(r, 0.0, 1.0)
	var n := maxi(target_n, 1)
	var pose := {
		"gun_pitch_deg": 0.0,
		"gun_offset": Vector2.ZERO,
		"gun_tuck_x": 0.0,
		"body_offset": Vector2.ZERO,
		"body_scale": Vector2.ONE,
		"body_tilt_deg": 0.0,
		"hand_body_pos": Vector2(-9.5, 3.0) if is_chick else Vector2(0.5, 9.0),
		"hand_weapon_pos": Vector2(6.5, 4.0),
		"hand_mix": 0.0,
		"prop_kind": "",
		"prop_offset": Vector2(1.0, -2.0),
		"pump_shift_x": 0.0,
		"bolt_pull": 0.0,
		"slide_pull": 0.0,
		"glint_pos": Vector2.ZERO,
		"glint_alpha": 0.0,
		"glint_color": Color("fff2b2"),
	}
	match wid:
		"handgun":
			_pose_handgun(pose, r, is_chick)
		"tmp":
			_pose_tmp(pose, r, is_chick)
		"shotgun":
			_pose_shotgun(pose, r, n, is_chick)
		"sniper":
			_pose_sniper(pose, r, n, is_chick)
		_:
			_pose_handgun(pose, r, is_chick)
	return pose

func _ease_out(t: float) -> float:
	var u := clampf(t, 0.0, 1.0)
	return 1.0 - (1.0 - u) * (1.0 - u)

func _ease_in_out(t: float) -> float:
	var u := clampf(t, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)

func _pose_handgun(p: Dictionary, r: float, is_chick: bool) -> void:
	# Pistol: miringkan -> lepas mag -> ambil mag dari sabuk/perut & masukkan (slap) -> tarik slide
	var base_pitch := 34.0 if is_chick else 26.0
	var magwell := Vector2(6.5, 4.5)
	var pouch := Vector2(-1.5, 4.5) if is_chick else Vector2(0.0, 8.5)
	var rest := Vector2(-9.5, 2.5) if is_chick else Vector2(3.0, 3.5)
	p["gun_tuck_x"] = 2.0 if is_chick else 1.5
	p["hand_body_pos"] = pouch

	if r < 0.22:
		var k := _ease_out(r / 0.22)
		var pop := sin(clampf((r - 0.11) / 0.11, 0.0, 1.0) * PI)
		p["gun_pitch_deg"] = lerpf(6.0, base_pitch, k) + pop * (9.0 if is_chick else 4.0)
		p["gun_offset"] = Vector2(-1.0 * k, -1.0 * k - pop * (1.6 if is_chick else 0.7))
		p["hand_body_pos"] = rest.lerp(pouch, k)
		p["hand_weapon_pos"] = magwell
		p["hand_mix"] = 0.0
		if is_chick:
			p["body_offset"] = Vector2(0.0, -pop * 2.2)
			p["body_scale"] = Vector2(1.0 - 0.07 * pop, 1.0 + 0.08 * pop)
			p["body_tilt_deg"] = -4.0 * k
		else:
			p["body_tilt_deg"] = 2.5 * k
	elif r < 0.72:
		var k := (r - 0.22) / 0.50
		p["gun_pitch_deg"] = base_pitch
		p["gun_offset"] = Vector2(-1.0, -1.0)
		p["hand_body_pos"] = pouch
		p["hand_weapon_pos"] = magwell + Vector2(0.0, 1.5)
		if k < 0.26:
			var t := _ease_in_out(k / 0.26)
			p["hand_mix"] = 0.0
			p["hand_body_pos"] = pouch + Vector2(0.0, sin(t * PI) * 1.5)
			if t > 0.35:
				p["prop_kind"] = "pistol_mag"
				p["prop_offset"] = Vector2(1.0, -2.5)
			if is_chick:
				p["body_scale"] = Vector2(1.0 + 0.06 * t, 1.0 - 0.06 * t)
				p["body_tilt_deg"] = lerpf(-4.0, 4.5, t)
			else:
				p["body_tilt_deg"] = 3.0
		elif k < 0.80:
			var t := _ease_in_out((k - 0.26) / 0.54)
			p["hand_mix"] = t
			p["prop_kind"] = "pistol_mag"
			p["prop_offset"] = Vector2(1.0, -2.5 * (1.0 - t * 0.45))
			if is_chick:
				p["body_offset"] = Vector2(0.0, -sin(t * PI) * 1.4)
				p["body_tilt_deg"] = lerpf(4.5, -2.0, t)
			else:
				p["body_tilt_deg"] = 3.0
		else:
			# Slap mag masuk
			var t := (k - 0.80) / 0.20
			var bump := sin(t * PI)
			p["gun_pitch_deg"] = base_pitch + bump * (8.0 if is_chick else 4.0)
			p["gun_offset"] = Vector2(-1.0, -1.0 - bump * (2.4 if is_chick else 1.4))
			p["hand_weapon_pos"] = magwell + Vector2(0.0, 1.5 - bump * 2.2)
			p["hand_mix"] = 1.0
			p["glint_pos"] = magwell
			p["glint_alpha"] = bump * 0.9
			p["glint_color"] = Color("ffd36b")
			if is_chick:
				p["body_offset"] = Vector2(0.0, -bump * 2.0)
				p["body_scale"] = Vector2(1.0 - 0.07 * bump, 1.0 + 0.08 * bump)
				p["body_tilt_deg"] = -4.5 * bump
			else:
				p["body_offset"] = Vector2(0.0, -bump * 0.6)
				p["body_tilt_deg"] = 2.0
	else:
		# Tarik slide & kembali ke posisi siap
		var k := (r - 0.72) / 0.28
		var slide_start := Vector2(12.5, -4.5)
		var slide_back := Vector2(7.0, -4.5)
		if k < 0.24:
			var t := _ease_out(k / 0.24)
			p["gun_pitch_deg"] = lerpf(base_pitch, 16.0 if is_chick else 12.0, t)
			p["gun_offset"] = Vector2(-1.0, -1.0).lerp(Vector2(-0.5, -0.4), t)
			p["hand_weapon_pos"] = magwell.lerp(slide_start, t)
			p["hand_mix"] = 1.0
		elif k < 0.62:
			var t := _ease_in_out((k - 0.24) / 0.38)
			p["slide_pull"] = t
			p["gun_pitch_deg"] = (16.0 if is_chick else 12.0) - t * (4.5 if is_chick else 2.0)
			p["gun_offset"] = Vector2(-0.5 - t * 1.3, -0.4)
			p["hand_weapon_pos"] = slide_start.lerp(slide_back, t)
			p["hand_mix"] = 1.0
			if is_chick:
				p["body_tilt_deg"] = -5.5 * t
				p["body_scale"] = Vector2(1.04, 0.96)
			else:
				p["body_tilt_deg"] = -1.5 * t
		else:
			var t := (k - 0.62) / 0.38
			var snap := 1.0 - _ease_out(clampf(t * 2.2, 0.0, 1.0))
			var glint := sin(clampf(t / 0.55, 0.0, 1.0) * PI)
			p["slide_pull"] = snap
			p["gun_pitch_deg"] = lerpf(11.0, 0.0, _ease_out(t)) + glint * (4.5 if is_chick else 2.2)
			p["gun_offset"] = Vector2(lerpf(1.0, 0.0, t), 0.0)
			p["hand_body_pos"] = rest
			p["hand_weapon_pos"] = slide_back
			p["hand_mix"] = 1.0 - _ease_in_out(t)
			p["glint_pos"] = Vector2(11.5, -4.5)
			p["glint_alpha"] = glint * 0.95
			p["glint_color"] = Color("eef7ff")
			if is_chick:
				p["body_tilt_deg"] = lerpf(5.0, 0.0, t)
				p["body_offset"] = Vector2(0.0, -glint * 1.4)
			else:
				p["body_tilt_deg"] = lerpf(2.0, 0.0, t)

func _pose_tmp(p: Dictionary, r: float, is_chick: bool) -> void:
	# TMP SMG: miring curam -> cabut stick-mag panjang -> ambil & tancap mag baru -> tarik kokang atas
	var base_pitch := 38.0 if is_chick else 30.0
	var magwell := Vector2(14.5, 5.0)
	var pouch := Vector2(-1.5, 5.0) if is_chick else Vector2(-0.5, 9.0)
	var rest := Vector2(-9.5, 2.5) if is_chick else Vector2(3.5, 3.5)
	p["gun_tuck_x"] = 4.5 if is_chick else 3.5
	p["hand_body_pos"] = pouch

	if r < 0.24:
		var k := _ease_out(r / 0.24)
		p["gun_pitch_deg"] = lerpf(8.0, base_pitch, k)
		p["gun_offset"] = Vector2(-1.4 * k, -1.2 * k)
		if r < 0.14:
			var t := _ease_out(r / 0.14)
			p["hand_body_pos"] = rest
			p["hand_weapon_pos"] = magwell
			p["hand_mix"] = t
		else:
			var t := _ease_out((r - 0.14) / 0.10)
			p["hand_weapon_pos"] = magwell.lerp(magwell + Vector2(-1.5, 5.5), t)
			p["hand_mix"] = 1.0
			if r < 0.19:
				p["prop_kind"] = "tmp_mag"
				p["prop_offset"] = Vector2(0.5, -1.5)
			if is_chick:
				p["body_offset"] = Vector2(0.0, -sin(t * PI) * 2.2)
				p["body_scale"] = Vector2(0.94, 1.07)
				p["body_tilt_deg"] = -5.5 * t
			else:
				p["body_tilt_deg"] = 3.0 * k
	elif r < 0.74:
		var k := (r - 0.24) / 0.50
		p["gun_pitch_deg"] = base_pitch
		p["gun_offset"] = Vector2(-1.4, -1.2)
		p["hand_body_pos"] = pouch
		p["hand_weapon_pos"] = magwell + Vector2(0.0, 1.5)
		if k < 0.28:
			var t := _ease_in_out(k / 0.28)
			p["hand_mix"] = 1.0 - t
			if t > 0.65:
				p["prop_kind"] = "tmp_mag"
				p["prop_offset"] = Vector2(1.0, -3.5)
			if is_chick:
				p["body_scale"] = Vector2(1.07, 0.94)
				p["body_tilt_deg"] = 4.5 * t
			else:
				p["body_tilt_deg"] = 3.5
		elif k < 0.74:
			var t := _ease_in_out((k - 0.28) / 0.46)
			p["hand_mix"] = t
			p["prop_kind"] = "tmp_mag"
			p["prop_offset"] = Vector2(0.8, -3.5 * (1.0 - t * 0.45))
			if is_chick:
				p["body_offset"] = Vector2(0.0, -sin(t * PI) * 1.6)
				p["body_tilt_deg"] = lerpf(4.5, -3.0, t)
			else:
				p["body_tilt_deg"] = 3.0
		else:
			# Agen: dorongan mantap; Ayam: tepukan sayap ganda
			var t := (k - 0.74) / 0.26
			var bump := absf(sin(t * PI * 2.0)) if is_chick else sin(t * PI)
			p["gun_pitch_deg"] = base_pitch + bump * (8.0 if is_chick else 4.5)
			p["gun_offset"] = Vector2(-1.4, -1.2 - bump * (2.4 if is_chick else 1.5))
			p["hand_weapon_pos"] = magwell + Vector2(0.0, 2.0 - bump * 2.4)
			p["hand_mix"] = 1.0
			p["glint_pos"] = magwell
			p["glint_alpha"] = bump * 0.85
			p["glint_color"] = Color("ffe082")
			if is_chick:
				p["body_offset"] = Vector2(0.0, -bump * 2.2)
				p["body_scale"] = Vector2(1.0 - 0.08 * bump, 1.0 + 0.08 * bump)
				p["body_tilt_deg"] = -4.0 * bump
			else:
				p["body_offset"] = Vector2(0.0, -bump * 0.7)
				p["body_tilt_deg"] = 2.0
	else:
		# Kokang tuas atas TMP
		var k := (r - 0.74) / 0.26
		var bolt_f := Vector2(10.0, -5.0)
		var bolt_b := Vector2(5.5, -5.0)
		if k < 0.25:
			var t := _ease_out(k / 0.25)
			p["gun_pitch_deg"] = lerpf(base_pitch, 15.0 if is_chick else 11.0, t)
			p["gun_offset"] = Vector2(-1.4, -1.2).lerp(Vector2(-0.6, -0.4), t)
			p["hand_weapon_pos"] = magwell.lerp(bolt_f, t)
			p["hand_mix"] = 1.0
		elif k < 0.62:
			var t := _ease_in_out((k - 0.25) / 0.37)
			p["slide_pull"] = t
			p["gun_pitch_deg"] = 13.0 - t * 3.5
			p["gun_offset"] = Vector2(-0.6 - t * 1.4, -0.4)
			p["hand_weapon_pos"] = bolt_f.lerp(bolt_b, t)
			p["hand_mix"] = 1.0
			p["body_tilt_deg"] = (-5.0 if is_chick else -1.8) * t
		else:
			var t := (k - 0.62) / 0.38
			var snap := 1.0 - _ease_out(clampf(t * 2.4, 0.0, 1.0))
			var glint := sin(clampf(t / 0.55, 0.0, 1.0) * PI)
			p["slide_pull"] = snap
			p["gun_pitch_deg"] = lerpf(9.5, 0.0, _ease_out(t)) + glint * (4.5 if is_chick else 2.0)
			p["gun_offset"] = Vector2(lerpf(1.2, 0.0, t), 0.0)
			p["hand_body_pos"] = rest
			p["hand_weapon_pos"] = bolt_b
			p["hand_mix"] = 1.0 - _ease_in_out(t)
			p["glint_pos"] = Vector2(9.0, -5.0)
			p["glint_alpha"] = glint * 0.95
			p["glint_color"] = Color("9ee8ff")
			if is_chick:
				p["body_tilt_deg"] = lerpf(5.5, 0.0, t)
				p["body_offset"] = Vector2(0.0, -glint * 1.5)

func _pose_shotgun(p: Dictionary, r: float, n: int, is_chick: bool) -> void:
	# Shotgun: miringkan ke atas -> masukkan selongsong merah satu per satu -> pompa forend kayu!
	var base_pitch := 36.0 if is_chick else 28.0
	var port := Vector2(13.0, 2.5)
	var pouch := Vector2(-1.5, 5.0) if is_chick else Vector2(0.0, 9.0)
	var rest := Vector2(-9.5, 2.5) if is_chick else Vector2(4.0, 3.5)
	var pump_fwd := Vector2(19.0, 2.0)
	var pump_back := Vector2(14.5, 2.0)
	p["gun_tuck_x"] = 5.0 if is_chick else 4.0
	p["hand_body_pos"] = pouch

	if n == 1:
		if r < 0.16:
			var k := _ease_out(r / 0.16)
			p["gun_pitch_deg"] = lerpf(6.0, base_pitch, k)
			p["gun_offset"] = Vector2(-1.2 * k, -0.8 * k)
			p["hand_body_pos"] = rest.lerp(pouch, k)
			p["hand_mix"] = 0.0
			p["body_tilt_deg"] = (-3.0 if is_chick else 2.5) * k
		elif r < 0.66:
			var lp := (r - 0.16) / 0.50
			_shotgun_shell_step(p, lp, base_pitch, pouch, port, is_chick)
		else:
			var pk := (r - 0.66) / 0.34
			_shotgun_pump_step(p, pk, base_pitch, rest, port, pump_fwd, pump_back, is_chick)
		return

	var slot_w := 1.0 / float(n)
	var idx := mini(int(floor(r * float(n))), n - 1)
	var lp := clampf((r - float(idx) * slot_w) / slot_w, 0.0, 1.0)
	if idx < n - 1:
		var intro := _ease_out(clampf(r / 0.08, 0.0, 1.0))
		_shotgun_shell_step(p, lp, base_pitch * intro, pouch, port, is_chick)
	else:
		# Selongsong terakhir + pompa penutup
		if lp < 0.52:
			_shotgun_shell_step(p, lp / 0.52, base_pitch, pouch, port, is_chick)
		else:
			_shotgun_pump_step(p, (lp - 0.52) / 0.48, base_pitch, rest, port, pump_fwd, pump_back, is_chick)

func _shotgun_shell_step(p: Dictionary, lp: float, base_pitch: float, pouch: Vector2, port: Vector2, is_chick: bool) -> void:
	p["gun_pitch_deg"] = base_pitch
	p["gun_offset"] = Vector2(-1.2, -0.8)
	p["hand_body_pos"] = pouch
	p["hand_weapon_pos"] = port + Vector2(0.0, 1.0)
	if lp < 0.30:
		var t := _ease_in_out(lp / 0.30)
		p["hand_mix"] = 1.0 - t
		if t > 0.58:
			p["prop_kind"] = "shell"
			p["prop_offset"] = Vector2(1.2, -1.5)
		p["body_tilt_deg"] = 4.0 if is_chick else 2.5
		if is_chick:
			p["body_scale"] = Vector2(1.05, 0.95)
	elif lp < 0.80:
		var t := _ease_in_out((lp - 0.30) / 0.50)
		p["hand_mix"] = t
		p["prop_kind"] = "shell"
		p["prop_offset"] = Vector2(1.2, -1.5 * (1.0 - t * 0.5))
		if is_chick:
			p["body_offset"] = Vector2(0.0, -sin(t * PI) * 1.6)
			p["body_tilt_deg"] = lerpf(4.0, -3.5, t)
		else:
			p["body_tilt_deg"] = 2.5
	else:
		# Selongsong masuk klik!
		var t := (lp - 0.80) / 0.20
		var bump := sin(t * PI)
		p["gun_pitch_deg"] = base_pitch + bump * (7.0 if is_chick else 3.5)
		p["gun_offset"] = Vector2(-1.2, -0.8 - bump * (2.2 if is_chick else 1.2))
		p["hand_weapon_pos"] = port + Vector2(0.0, 1.0 - bump * 1.5)
		p["hand_mix"] = 1.0
		p["glint_pos"] = port
		p["glint_alpha"] = bump * 0.85
		p["glint_color"] = Color("ffb85c")
		if is_chick:
			p["body_offset"] = Vector2(0.0, -bump * 2.2)
			p["body_scale"] = Vector2(1.0 - 0.08 * bump, 1.0 + 0.09 * bump)
			p["body_tilt_deg"] = -4.5 * bump
		else:
			p["body_offset"] = Vector2(0.0, -bump * 0.7)
			p["body_tilt_deg"] = 2.0

func _shotgun_pump_step(p: Dictionary, pk: float, base_pitch: float, rest: Vector2, port: Vector2,
		pump_fwd: Vector2, pump_back: Vector2, is_chick: bool) -> void:
	if pk < 0.20:
		var t := _ease_out(pk / 0.20)
		p["gun_pitch_deg"] = lerpf(base_pitch, 15.0 if is_chick else 11.0, t)
		p["gun_offset"] = Vector2(-1.2, -0.8).lerp(Vector2(-0.6, 0.0), t)
		p["hand_weapon_pos"] = port.lerp(pump_fwd, t)
		p["hand_mix"] = 1.0
	elif pk < 0.56:
		# Tarik pompa ke belakang (CHK-)
		var t := _ease_in_out((pk - 0.20) / 0.36)
		p["pump_shift_x"] = -4.8 * t
		p["gun_pitch_deg"] = (15.0 if is_chick else 11.0) + t * (5.5 if is_chick else 3.0)
		p["gun_offset"] = Vector2(-0.6 - t * 1.8, -t * 0.8)
		p["hand_weapon_pos"] = pump_fwd.lerp(pump_back, t)
		p["hand_mix"] = 1.0
		if is_chick:
			p["body_tilt_deg"] = -5.5 * t
			p["body_scale"] = Vector2(1.06, 0.94)
		else:
			p["body_tilt_deg"] = -2.0 * t
	else:
		# Dorong pompa ke depan (-CHK!)
		var t := (pk - 0.56) / 0.44
		var fwd := _ease_out(clampf(t * 1.9, 0.0, 1.0))
		var glint := sin(clampf(t / 0.55, 0.0, 1.0) * PI)
		p["pump_shift_x"] = lerpf(-4.8, 0.0, fwd)
		p["gun_pitch_deg"] = lerpf(16.5, 0.0, _ease_out(t))
		p["gun_offset"] = Vector2(lerpf(-1.8, 1.0, fwd) * (1.0 - t * 0.8), 0.0)
		p["hand_body_pos"] = rest
		p["hand_weapon_pos"] = pump_back.lerp(pump_fwd, fwd)
		p["hand_mix"] = 1.0 - _ease_in_out(clampf((t - 0.45) / 0.55, 0.0, 1.0))
		p["glint_pos"] = Vector2(16.0, -1.0)
		p["glint_alpha"] = glint * 0.95
		p["glint_color"] = Color("ffe7a8")
		if is_chick:
			p["body_tilt_deg"] = lerpf(6.0, 0.0, t)
			p["body_offset"] = Vector2(0.0, -glint * 1.8)
			p["body_scale"] = Vector2(1.0 - 0.05 * glint, 1.0 + 0.06 * glint)
		else:
			p["body_tilt_deg"] = lerpf(2.5, 0.0, t)

func _pose_sniper(p: Dictionary, r: float, n: int, is_chick: bool) -> void:
	# Sniper: buka bolt (lempar selongsong kuningan) -> masukkan peluru kaliber besar satu per satu -> kunci bolt!
	var base_pitch := 30.0 if is_chick else 22.0
	var breech := Vector2(14.5, -2.0)
	var bolt_closed := Vector2(15.0, -2.0)
	var bolt_open := Vector2(9.5, -5.0)
	var pouch := Vector2(-1.5, 5.0) if is_chick else Vector2(-0.5, 9.0)
	var rest := Vector2(-9.5, 2.5) if is_chick else Vector2(4.0, 3.5)
	p["gun_tuck_x"] = 5.5 if is_chick else 4.5
	p["hand_body_pos"] = pouch

	if n == 1:
		if r < 0.24:
			var k := _ease_out(r / 0.24)
			p["gun_pitch_deg"] = lerpf(4.0, base_pitch, k)
			p["gun_offset"] = Vector2(-1.6 * k, -0.6 * k)
			p["bolt_pull"] = _ease_in_out(clampf((r - 0.05) / 0.19, 0.0, 1.0))
			p["hand_body_pos"] = rest
			p["hand_weapon_pos"] = bolt_closed.lerp(bolt_open, float(p["bolt_pull"]))
			p["hand_mix"] = clampf(k * 1.4, 0.0, 1.0)
			p["body_tilt_deg"] = (-4.5 if is_chick else -2.0) * k
		elif r < 0.68:
			var lp := (r - 0.24) / 0.44
			_sniper_round_step(p, lp, base_pitch, pouch, breech, is_chick)
		else:
			var lk := (r - 0.68) / 0.32
			_sniper_bolt_close(p, lk, base_pitch, rest, breech, bolt_open, bolt_closed, is_chick)
		return

	var slot_w := 1.0 / float(n)
	var idx := mini(int(floor(r * float(n))), n - 1)
	var lp := clampf((r - float(idx) * slot_w) / slot_w, 0.0, 1.0)
	if idx == 0:
		if lp < 0.30:
			var k := _ease_out(lp / 0.30)
			p["gun_pitch_deg"] = lerpf(4.0, base_pitch, k)
			p["gun_offset"] = Vector2(-1.6 * k, -0.6 * k)
			p["bolt_pull"] = _ease_in_out(clampf((lp - 0.06) / 0.24, 0.0, 1.0))
			p["hand_body_pos"] = rest
			p["hand_weapon_pos"] = bolt_closed.lerp(bolt_open, float(p["bolt_pull"]))
			p["hand_mix"] = clampf(k * 1.4, 0.0, 1.0)
			p["body_tilt_deg"] = (-5.0 if is_chick else -2.2) * k
			if is_chick:
				p["body_scale"] = Vector2(0.95, 1.06)
		else:
			_sniper_round_step(p, (lp - 0.30) / 0.70, base_pitch, pouch, breech, is_chick)
	elif idx < n - 1:
		_sniper_round_step(p, lp, base_pitch, pouch, breech, is_chick)
	else:
		# Peluru terakhir + tutup & kunci bolt
		if lp < 0.50:
			_sniper_round_step(p, lp / 0.50, base_pitch, pouch, breech, is_chick)
		else:
			_sniper_bolt_close(p, (lp - 0.50) / 0.50, base_pitch, rest, breech, bolt_open, bolt_closed, is_chick)

func _sniper_round_step(p: Dictionary, lp: float, base_pitch: float, pouch: Vector2, breech: Vector2, is_chick: bool) -> void:
	p["gun_pitch_deg"] = base_pitch
	p["gun_offset"] = Vector2(-1.6, -0.6)
	p["bolt_pull"] = 1.0
	p["hand_body_pos"] = pouch
	var over_breech := breech + Vector2(0.5, -4.5)
	if lp < 0.32:
		var t := _ease_in_out(lp / 0.32)
		p["hand_weapon_pos"] = breech
		p["hand_mix"] = 1.0 - t
		if t > 0.55:
			p["prop_kind"] = "sniper_round"
			p["prop_offset"] = Vector2(1.5, -1.5)
		p["body_tilt_deg"] = -4.0 if is_chick else -1.5
		if is_chick:
			p["body_scale"] = Vector2(1.05, 0.95)
	elif lp < 0.82:
		var t := _ease_in_out((lp - 0.32) / 0.50)
		# Melengkung naik di atas receiver lalu menekan peluru masuk ke breech terbuka
		p["hand_weapon_pos"] = over_breech if t < 0.68 else over_breech.lerp(breech, (t - 0.68) / 0.32)
		p["hand_mix"] = clampf(t * 1.35, 0.0, 1.0)
		p["prop_kind"] = "sniper_round"
		p["prop_offset"] = Vector2(1.2, -0.5)
		if is_chick:
			p["body_offset"] = Vector2(0.0, -sin(t * PI) * 1.4)
			p["body_tilt_deg"] = lerpf(-4.0, 3.5, t)
		else:
			p["body_tilt_deg"] = lerpf(-1.5, 1.5, t)
	else:
		var t := (lp - 0.82) / 0.18
		var bump := sin(t * PI)
		p["gun_pitch_deg"] = base_pitch - bump * (4.0 if is_chick else 2.0)
		p["gun_offset"] = Vector2(-1.6, -0.6 + bump * (1.8 if is_chick else 0.9))
		p["hand_weapon_pos"] = breech + Vector2(0.0, bump * 1.2)
		p["hand_mix"] = 1.0
		p["glint_pos"] = breech
		p["glint_alpha"] = bump * 0.9
		p["glint_color"] = Color("9ee8ff")
		if is_chick:
			p["body_offset"] = Vector2(0.0, bump * 1.6)
			p["body_scale"] = Vector2(1.0 + 0.07 * bump, 1.0 - 0.07 * bump)
			p["body_tilt_deg"] = 4.0 * bump
		else:
			p["body_offset"] = Vector2(0.0, bump * 0.5)
			p["body_tilt_deg"] = 1.5

func _sniper_bolt_close(p: Dictionary, lk: float, base_pitch: float, rest: Vector2, breech: Vector2,
		bolt_open: Vector2, bolt_closed: Vector2, is_chick: bool) -> void:
	if lk < 0.22:
		var t := _ease_out(lk / 0.22)
		p["bolt_pull"] = 1.0
		p["gun_pitch_deg"] = lerpf(base_pitch, 15.0 if is_chick else 11.0, t)
		p["gun_offset"] = Vector2(-1.6, -0.6).lerp(Vector2(-1.0, 0.0), t)
		p["hand_weapon_pos"] = breech.lerp(bolt_open, t)
		p["hand_mix"] = 1.0
	elif lk < 0.64:
		# Dorong bolt maju & kunci ke bawah!
		var t := _ease_in_out((lk - 0.22) / 0.42)
		p["bolt_pull"] = 1.0 - t
		p["gun_pitch_deg"] = lerpf(15.0 if is_chick else 11.0, 5.5, t)
		p["gun_offset"] = Vector2(lerpf(-1.0, 1.0, t), t * 0.6)
		p["hand_weapon_pos"] = bolt_open.lerp(bolt_closed, t)
		p["hand_mix"] = 1.0
		if is_chick:
			p["body_tilt_deg"] = lerpf(-3.5, 6.0, t)
			p["body_scale"] = Vector2(1.06, 0.94)
		else:
			p["body_tilt_deg"] = lerpf(-1.0, 2.5, t)
	else:
		var t := (lk - 0.64) / 0.36
		var glint := sin(clampf(t / 0.55, 0.0, 1.0) * PI)
		p["bolt_pull"] = 0.0
		p["gun_pitch_deg"] = lerpf(5.5, 0.0, _ease_out(t))
		p["gun_offset"] = Vector2(lerpf(1.0, 0.0, t), lerpf(0.6, 0.0, t))
		p["hand_body_pos"] = rest
		p["hand_weapon_pos"] = bolt_closed
		p["hand_mix"] = 1.0 - _ease_in_out(t)
		p["glint_pos"] = bolt_closed + Vector2(0.0, -1.0)
		p["glint_alpha"] = glint
		p["glint_color"] = Color("9ee8ff")
		if is_chick:
			p["body_tilt_deg"] = lerpf(6.0, 0.0, t)
			p["body_offset"] = Vector2(0.0, -glint * 1.8)
			p["body_scale"] = Vector2(1.0 - 0.05 * glint, 1.0 + 0.06 * glint)
		else:
			p["body_tilt_deg"] = lerpf(2.5, 0.0, t)

func _draw_knife(shoulder_y: float, is_chick: bool) -> void:
	var k := clampf(knife * 1.15, 0.0, 1.0)
	var ang := lerpf(deg_to_rad(-85.0), deg_to_rad(70.0), k)
	var s := float(facing if facing != 0 else 1)
	var ktex := SpriteLib.get_tex(P_KNIFE)
	var arm_tex := SpriteLib.get_tex(_wing_tex_path())
	draw_set_transform(Vector2(s * (6.0 if is_chick else 3.0), shoulder_y), ang * s, Vector2(s, 1.0))
	if ktex != null:
		var sz := ktex.get_size()
		draw_texture_rect(ktex, Rect2(6.0, -sz.y * 0.5, sz.x, sz.y), false, Color.WHITE)
	if arm_tex != null:
		var asz := arm_tex.get_size()
		draw_texture_rect(arm_tex, Rect2(-2.0, -asz.y * 0.5, asz.x, asz.y), false, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_shield(shoulder_y: float, is_chick: bool, raise: float) -> void:
	var stex := SpriteLib.get_tex(P_SHIELD)
	var s := float(facing if facing != 0 else 1)
	var alpha := clampf(raise * 2.5, 0.0, 1.0)

	# Ukuran & posisi akhir perisai disesuaikan untuk Agen/Ayam serta posisi berdiri/jongkok
	var sh: float
	var sw: float
	var target_pos: Vector2
	var start_pos: Vector2
	var target_tilt: float
	if is_chick:
		if crouching:
			sh = 22.0
			sw = 13.0
			target_pos = Vector2(s * 14.5, -11.5)
			start_pos = Vector2(s * 6.5, -6.5)
			target_tilt = 0.0
		else:
			sh = 34.0
			sw = 13.5
			target_pos = Vector2(s * 14.5, -18.5)
			start_pos = Vector2(s * 5.5, -11.5)
			target_tilt = 0.0
	else:
		if crouching:
			sh = 25.0
			sw = 14.0
			target_pos = Vector2(s * 14.5, -13.5)
			start_pos = Vector2(s * 5.5, -9.0)
			target_tilt = 0.0
		else:
			sh = 38.0
			sw = 14.0
			target_pos = Vector2(s * 14.0, -21.0)
			start_pos = Vector2(s * 5.0, -14.0)
			target_tilt = 0.0

	var start_tilt := deg_to_rad(-16.0) * s
	var pos := start_pos.lerp(target_pos, raise)
	var rot := lerpf(start_tilt, target_tilt, raise)
	var sc := lerpf(0.82, 1.0, raise)

	# Hentakan mundur taktis saat menahan serangan musuh
	pos.x -= s * 2.8 * _shield_kick
	rot -= deg_to_rad(7.0) * s * _shield_kick

	# Titik pegangan di sisi belakang perisai (atas & bawah) untuk kedua tangan/sayap
	var upper_handle := pos + Vector2(-s * 4.2 * sc, -sh * (0.14 if not crouching else 0.08) * sc).rotated(rot)
	var lower_handle := pos + Vector2(-s * 4.5 * sc, sh * (0.16 if not crouching else 0.28) * sc).rotated(rot)

	# 1. Tangan/sayap penopang belakang (menahan pegangan atas perisai)
	var back_shoulder := Vector2(s * ((6.0 if crouching else 5.8) if is_chick else 5.0),
		shoulder_y + ((1.0 if crouching else 1.0) if is_chick else 0.6))
	if is_chick:
		_draw_wing_curved(back_shoulder, upper_handle, s, true, crouching)
	else:
		_draw_limb_2seg(back_shoulder, upper_handle, false, s, 7.8, 8.2, true)

	# 2. Tangan/sayap depan (mendorong & mengunci pegangan utama perisai)
	#    Saat Ayam jongkok, sayap kiri tetap melengkung rendah di bawah paruh agar mata & paruh selalu jelas!
	var front_shoulder := Vector2(-s * ((4.2 if crouching else 5.5) if is_chick else 3.5),
		shoulder_y + ((1.4 if crouching else 1.2) if is_chick else 0.6))
	if is_chick:
		_draw_wing_curved(front_shoulder, lower_handle, s, false, crouching)
	else:
		_draw_limb_2seg(front_shoulder, lower_handle, false, s, 8.2, 8.6, false)

	# 3. Aura energi & badan perisai taktis
	draw_set_transform(pos, rot, Vector2(s * sc, sc))
	var glow_a := (0.62 if block_flash else (0.42 if shield_perfect_ready else 0.24)) * alpha
	var glow_col := Color(1.0, 0.96, 0.8, glow_a) if block_flash else (Color(0.55, 0.96, 1.0, glow_a) if shield_perfect_ready else Color(0.38, 0.86, 1.0, glow_a))
	draw_rect(Rect2(-sw * 0.5 - 1.0, -sh * 0.5 - 1.5, sw + 2.0, sh + 3.0), glow_col)
	if stex != null:
		var tint := Color(1.5, 1.5, 1.5, alpha) if block_flash else Color(1.0, 1.0, 1.0, alpha)
		draw_texture_rect(stex, Rect2(-sw * 0.5, -sh * 0.5, sw, sh), false, tint)
	# Kilatan tepi depan saat jendela blok sempurna aktif atau baru terkunci di depan
	if shield_perfect_ready:
		draw_rect(Rect2(sw * 0.5 - 2.0, -sh * 0.48, 2.5, sh * 0.96), Color(0.72, 0.97, 1.0, 0.72 * alpha))
	elif raise > 0.72 and raise < 0.99:
		var lock_flash := sin(((raise - 0.72) / 0.27) * PI)
		draw_rect(Rect2(sw * 0.5 - 2.0, -sh * 0.45, 2.5, sh * 0.9), Color(0.75, 0.96, 1.0, 0.75 * lock_flash))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_acid_coat(ms: float, is_chick: bool, offset: Vector2, s: float) -> void:
	# Lapisan cairan asam hijau menempel & menetes di tubuh pemain, memudar seiring durasi cairan habis
	var k := clampf(acid_ratio, 0.0, 1.0)
	var fade := clampf(k * 1.35, 0.0, 1.0)
	var top_y := (-20.0 if crouching else -31.0) if is_chick else (-24.0 if crouching else -41.0)
	var mid_y := top_y * 0.55
	var c_dark := Color(acid_color.darkened(0.45), 0.88 * fade)
	var c_main := Color(acid_color.lightened(0.14), 0.92 * fade)
	var c_hi := Color(0.92, 1.0, 0.76, 0.92 * fade)

	# 1. Pendar hijau tipis di sekitar tubuh yang tersiram asam
	draw_circle(offset + Vector2(0.0, mid_y), (12.0 + 4.0 * k), Color(acid_color, 0.14 * fade))

	# 2. Bercak cairan lendir hijau di kepala, bahu, & badan (mengecil perlahan saat mengering)
	var splats: Array[Vector3] = [
		Vector3(-2.0 * s, top_y + 3.0, 4.2),   # kepala atas
		Vector3(3.5 * s, top_y + 7.5, 3.0),    # pipi / bahu depan
		Vector3(-4.0 * s, mid_y + 1.0, 3.2),   # punggung / sayap belakang
		Vector3(1.5 * s, mid_y + 5.5, 2.6),    # dada / perut
	]
	for i in splats.size():
		var sp: Vector3 = splats[i]
		var sk := clampf(k * 1.25 - float(i) * 0.12, 0.0, 1.0)
		if sk <= 0.05:
			continue
		var p := offset + Vector2(sp.x, sp.y)
		var rw := sp.z * (0.55 + 0.45 * sk)
		var rh := maxf(1.8, rw * 0.58)
		draw_rect(Rect2(p.x - rw - 0.5, p.y - rh * 0.5 - 0.5, rw * 2.0 + 1.0, rh + 1.0), c_dark)
		draw_rect(Rect2(p.x - rw, p.y - rh * 0.5, rw * 2.0, rh), c_main)
		draw_rect(Rect2(p.x - rw * 0.5, p.y - rh * 0.5, maxf(rw * 0.8, 1.2), 1.0), c_hi)
		# Lelehan vertikal kecil turun dari tiap bercak
		var ooze := (1.5 + 3.5 * sk) * (0.65 + 0.35 * sin(ms * 3.5 + float(i) * 1.9))
		draw_rect(Rect2(p.x + (1.0 if i % 2 == 0 else -1.5), p.y + rh * 0.4, 1.8, ooze), c_main)

	# 3. Tetesan asam jatuh dari tubuh ke lantai + uap tipis naik
	var drops := 3 if k > 0.45 else (2 if k > 0.18 else 1)
	for i in drops:
		var ph := fmod(ms * (1.35 + float(i) * 0.28) + float(i) * 0.37, 1.0)
		var dx := (-5.0 + float(i) * 5.0) * s
		var dy := lerpf(top_y + 6.0, -1.0, ph * ph)
		var da := (1.0 - ph * 0.7) * fade
		draw_circle(offset + Vector2(dx, dy), 1.6, Color(acid_color.lightened(0.18), da))
		draw_rect(Rect2(offset.x + dx - 0.5, offset.y + dy - 2.2, 1.0, 1.5), Color(acid_color, da * 0.7))
		# Gelembung uap kecil naik dari kepala/bahu
		var fy := top_y + 2.0 - ph * 10.0
		draw_circle(offset + Vector2(-dx * 0.6, fy), 1.4 + ph * 1.2, Color(acid_color, 0.24 * (1.0 - ph) * fade))
