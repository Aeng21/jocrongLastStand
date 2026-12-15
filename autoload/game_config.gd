extends Node
## Konfigurasi terpusat. Ubah angka di sini untuk tuning gameplay.

# Lebar arena (px). Dua layar lebar; semua boss & spawn memakai nilai ini.
const ARENA_W := 1280.0

const PLAYER := {
	"max_health": 100.0,          # persen
	"move_speed": 150.0,
	"ground_accel": 1400.0,
	"air_accel": 900.0,
	"gravity": 1100.0,
	"jump_velocity": -380.0,
	"jump_cut": 0.45,             # pengali kecepatan naik saat tombol lompat dilepas
	"coyote_time": 0.09,
	"jump_buffer": 0.10,
	"dash_speed": 360.0,
	"dash_duration": 0.18,
	"dash_cooldown": 0.70,
	"stand_height": 44.0,
	"crouch_height": 26.0,
	"width": 20.0,
	"hurt_invulnerability": 0.7,  # detik kebal setelah terkena serangan
	"hit_knock": 200.0,
	"throw_cooldown": 0.30,          # jeda singkat antar lemparan (cegah granat terlempar beruntun tanpa sengaja)
	"grenade_max_range": 260.0,      # jarak lempar maksimum (px) ke titik kursor (mode tahan-bidik)
	"grenade_quick_range": 110.0,    # ketuk E: granat jatuh sejauh ini di depan kaki (arah hadap)
	"grenade_aim_hold": 0.2,
	"drop_clear": 10.0,              # S 2x: platform solid lagi setelah kaki turun sejauh ini (tebal platform 8px) -> turun 1 tingkat         # tahan E lebih lama dari ini = mode bidik pakai kursor
	# Perisai (tahan klik kanan): memblok serangan dari depan yang BUKAN bertanda merah.
	"shield_max": 150.0,           # dasar; bisa di-upgrade di merchant (SHIELD_UPGRADES)
	"shield_heavy_cost_mult": 3.0,   # serangan tubuh berat (charge, sweep, cambuk) biaya blok x ini
	"shield_cost_mult": 2.0,         # biaya blok = damage serangan x ini (pukulan 10% = 20 meter)
	"shield_hold_drain": 6.0,        # meter terkuras per detik selama perisai terangkat
	"shield_regen": 25.0,            # isi ulang per detik saat perisai turun
	"shield_regen_delay": 1.0,       # jeda sebelum mulai terisi
	"shield_break_stun": 1.0,        # terhuyung saat perisai pecah
	"shield_break_lock": 3.0,        # perisai tidak bisa dipakai setelah pecah
	"shield_move_mult": 0.4,         # kecepatan gerak saat perisai terangkat
	"shield_perfect_window": 0.20,   # blok tepat setelah diangkat = gratis ("blok sempurna")
	# Anti-spam blok sempurna: perisai tetap bisa diangkat kapan saja, tapi jendela sempurna hanya
	# didapat bila sudah lewat 'rearm' detik sejak angkatan sebelumnya. Angkat tanpa ada serangan yang
	# kena di jendela itu (meleset) = siap lagi baru 'whiff' detik setelah diangkat.
	"shield_perfect_rearm": 0.5,
	"shield_perfect_whiff": 1.0,
	"shield_counter_recover": 0.2,   # tebas balik dari perisai: jeda terbuka sebelum perisai naik lagi
	# Ganti senjata (tombol weapon_wheel, bawaan Spasi): ketuk = senjata sebelumnya, tahan/geser = roda.
	"wheel_tap_time": 0.2,           # dilepas sebelum ini (detik nyata) & geser < wheel_tap_dist = ketuk
	"wheel_tap_dist": 10.0,
	"wheel_drag_radius": 28.0,       # drag roda dibatasi sejauh ini (seperti stik): ganti arah cukup geser sedikit
	"wheel_slow_scale": 0.35,        # waktu melambat saat roda dipakai (bukan berhenti total)
	"wheel_slow_max": 1.0,           # detik nyata maksimal melambat, lalu kembali normal walau masih ditahan
	"wheel_slow_in": 0.08,           # transisi masuk / keluar (detik nyata)
	"wheel_slow_out": 0.2,
	"melee_damage": 60.0,         # pisau (C / Mouse 4, atau klik kiri saat perisai terangkat): bunuh kroco awal 1 tebasan; x3 pada musuh yang terhuyung/stun
	"melee_boss_mult": 0.6,       # pisau ke boss lebih kecil (risiko dekat sudah besar; DPS-nya tetap di bawah TMP)
	"melee_stagger_mult": 3.0,
	"melee_reach": 32.0,          # pisau hanya kena 1 musuh (yang paling dekat di depan); gerombolan = tugas shotgun
	"melee_cooldown": 0.40,
}

# Mode Murka (ulti, tombol V). Bar 0..max diisi dari pertarungan, tapi maksimal wave_cap per wave
# (bar penuh paling cepat ~3,3 wave). Bar tidak hilang antar wave (boleh disimpan untuk boss).
const FURY := {
	"max": 100.0,
	"wave_cap": 30.0,              # isi maksimal per wave biasa (turunkan ke 25 bila masih terlalu sering)
	"boss_wave_cap": 20.0,         # isi maksimal di wave boss (kecil: Murka di boss terutama dari tabungan)
	"damage_unit": 25.0,           # +1 tiap 25 damage ke musuh (dibagi Balance.hp_mult agar adil per wave)
	"damage_rate_cap": 15.0,       # isi dari damage maksimal sekian per detik
	"kill": 2.0,                   # kill kroco
	"kill_elite": 6.0,             # kill musuh ber-HP dasar >= elite_hp
	"elite_hp": 90.0,
	"parry": 10.0,                 # blok sempurna
	"hurt_per_hp": 0.5,            # tiap 1% HP yang hilang
	"activate_time": 0.6,          # animasi ganti kostum: kebal total
	# Nyala/mati (tombol V lagi = matikan). Bar terkuras selama aktif; sisa bar disimpan.
	"duration": 8.0,               # bar penuh = sekian detik Murka
	"min_activate": 30.0,          # isi bar minimal untuk menyalakan
	"toggle_cost": 5.0,            # tiap menyala langsung terpotong sekian (anti nyala-mati untuk kebal aktivasi)
	"reactivate_cd": 3.0,          # jeda setelah dimatikan sendiri sebelum bisa menyala lagi
	"exhaust_manual": 1.0,         # kelelahan bila dimatikan sendiri (bar habis = exhaust_time)
	"kill_extend": 0.4,            # tiap kill saat aktif: bar kembali senilai sekian detik
	"extend_max": 4.0,             # batas tambahan dari kill per sekali menyala (detik)
	"damage_taken_mult": 0.5,      # damage masuk saat aktif
	"move_mult": 1.1,
	# Damage pedang ke BOSS: spam klik kiri selama boss_burst_time detik = boss_burst_margin x burst
	# senjata api terkuat yang dimiliki (semua peluru kena, magasin penuh, dengan upgrade & perk).
	# Dihitung otomatis (Fury.boss_factor), jadi Murka selalu burst terbesar ke boss berapa pun upgrade-nya.
	# boss_burst_crit = porsi peluru pembanding yang dianggap headshot (0 = semua kena badan). Dengan 0,
	# sniper yang SEMUA pelurunya headshot masih bisa menyaingi Murka: hadiah untuk bidikan jago.
	# (1,0 = Murka di atas headshot sempurna, tapi 1 bar penuh jadi ~80-130% HP boss: terlalu kuat.)
	"boss_burst_time": 5.0,
	"boss_burst_margin": 1.15,
	"boss_burst_crit": 0.0,
	"exhaust_time": 2.0,           # kelelahan setelah mode habis
	"exhaust_move_mult": 0.7,      # (perisai juga tidak regen selama kelelahan)
	# Serangan pedang berantai. Damage x Balance.hp_mult(wave) x (1 + bonus upgrade Damage terbaik).
	# Tebas (klik kiri): KIPAS penuh dari dada, berpusat TEPAT di arah kursor (sudut bebas 360°).
	# Jari-jari reach, setengah sudut arc (60 = kipas 120°). Visual tebasan digambar persis kipas ini.
	# Di udara + tahan S + klik kiri = hantam tanah. Tebasan ke-3 beruntun = combo berat.
	"slash_damage": 28.0, "slash_reach": 130.0, "slash_arc": 60.0, "slash_cooldown": 0.32, "slash_time": 0.22,
	"combo_window": 0.6, "combo_mult": 1.8, "combo_reach": 150.0, "combo_arc": 70.0, "combo_knock": 320.0,
	"combo_cooldown": 0.55, "combo_time": 0.32, "combo_hitstop": 0.05,
	# Hantam tanah: di udara, tahan S + klik kiri -> meluncur turun, kena area datar di lantai.
	"slam_damage": 50.0, "slam_radius": 80.0, "slam_height": 40.0, "slam_speed": 560.0, "slam_time": 0.35,
	"slam_cooldown": 0.5,
	# Dash tebas: dash saat Murka lebih jauh (360 px/dtk x 0,25 = 90 px), musuh yang dilewati kena.
	"dash_slash_damage": 28.0, "dash_slash_duration": 0.25, "dash_slash_pad": 10.0,
	"spin_damage": 45.0, "spin_radius": 105.0, "spin_cooldown": 0.9, "spin_time": 0.42,
	# Putaran = tembak + perisai (klik kiri + kanan) bersamaan; tarik rantai = tombol perisai saja (ditunda both_grace detik
	# supaya klik kiri yang menyusul sedikit terlambat tetap dihitung putaran).
	"both_grace": 0.09,
	"chain_damage": 10.0, "chain_range": 230.0, "chain_cooldown": 2.5, "chain_time": 0.3,
	# Rantai ke musuh kecil (termasuk terbang): ditarik penuh ke depan dada (jarak chain_front) lalu terhuyung.
	# Rantai ke boss / elite (HP dasar >= elite_hp): AYAMNYA yang melesat ke mereka (berhenti chain_leap_gap px di depannya).
	"chain_front": 30.0, "chain_stagger": 0.9, "chain_pull_time": 0.15,
	"chain_leap_speed": 760.0, "chain_leap_gap": 10.0, "chain_leap_max": 0.45,
	"shout": "Jangan... panggil aku... AYAM GORENG!",
}

# Item pemain. max_stack = kapasitas per jenis (dikelompokkan otomatis per jenis).
const ITEMS := {
	"heal": {"name": "Heal", "max_stack": 3, "heal_pct": 35.0},
	"frag": {"name": "Frag", "max_stack": 3, "damage": 150.0, "radius": 95.0, "fuse": 1.05},   # x Balance.hp_mult: kroco tetap langsung mati
	"flash": {"name": "Flash", "max_stack": 3, "radius": 210.0, "stun": 3.0, "fuse": 0.9},
}
const START_ITEMS := {"heal": 1, "frag": 1, "flash": 1}
const AMMO_PICKUP_MAGS := 1.0   # magasin per pickup amunisi di wave 1 (naik per wave, lihat SCALING.ammo_mags_per_wave)
const PICKUP_LIFE := {
	"item": 150.0,   # durasi bertahan item di lantai (ammo/heal/frag/flash) dalam detik (2,5 menit)
	"cash": 120.0,   # durasi bertahan uang di lantai dalam detik (2 menit)
	"blink": 10.0,   # mulai berkedip sekian detik sebelum menghilang
	"wave_fade": 4.0,   # saat ganti wave, sisa item di lantai berkedip sekian detik lalu hilang (animasi sama dgn habis waktu)
}

# Uang yang dijatuhkan musuh (dikali Balance.cash_mult: 1 + 0.008 * wave, x kesulitan).
## Konversi tampilan uang ke Rupiah. SEMUA logika (harga, drop, upgrade, simpanan) tetap memakai satuan lama
## sehingga balance tidak berubah; hanya tampilan yang dikali angka ini (1 satuan = Rp 1.000).
const RUPIAH_PER_UNIT := 1000

const CASH := {"crawler": 3, "splitter": 25, "shield": 35, "spitter": 30, "hunter": 35,
	"summoner": 50, "berserker": 55, "basic": 10, "ranged": 15, "armored": 30, "fast": 15, "heavy": 60, "flyer": 15,
	"bloater": 20, "phantom": 35, "medic": 40, "warden": 400, "matron": 700,
	"queen": 900, "colossus": 1100, "furnace": 1300, "duelist": 1500, "mulyono": 5000, "primewarden": 1700,
	"sovereign": 1900, "mirror": 2100, "architect": 3000}

# Atmosfer visual: gelap + lampu. Ubah ambient (0..1, makin kecil makin gelap) bila terlalu gelap.
const ATMOSPHERE := {
	"enabled": true,
	"ambient": Color(0.66, 0.66, 0.78),
	"vignette": 0.55,
}

# Harga dasar di merchant (wave 1). Harga sebenarnya = Balance.price(): naik 2,5% per wave, x kesulitan.
# Amunisi tidak dijual: hanya dari drop musuh dan persediaan antar-wave.
const SHOP := {
	"items": {"heal": 100, "frag": 80, "flash": 60},
	"full_heal_mult": 1.8,      # HP penuh = 1,8x harga Heal; hanya 1x per jeda antar-wave
}

# Upgrade senjata: per_level = tambahan efek per level. Biaya = cost * growth^level.
const UPGRADES := {
	"damage": {"name": "Damage", "max": 8, "cost": 200, "growth": 1.35, "per_level": 0.12},
	"mag": {"name": "Kapasitas magasin", "max": 5, "cost": 200, "growth": 1.5, "per_level": 0.20},
	"reload": {"name": "Kecepatan reload", "max": 5, "cost": 180, "growth": 1.5, "per_level": 0.10},
	"rate": {"name": "Kecepatan tembak", "max": 4, "cost": 220, "growth": 1.6, "per_level": 0.07},
}

# Upgrade perisai di merchant (disimpan di Progress.upgrades["shield"]). Biaya = cost * growth^level.
const SHIELD_UPGRADES := {
	"durability": {"name": "Durabilitas perisai", "max": 5, "cost": 200, "growth": 1.5, "per_level": 0.20},   # +20% meter / level
	"recovery": {"name": "Pemulihan perisai", "max": 5, "cost": 180, "growth": 1.5, "per_level": 0.25,    # +25% isi ulang / level
		"delay_per_level": 0.1},                                                                          # dan jeda -0,1 dtk / level
}

# Musuh. damage dalam persen health pemain.
const ENEMIES := {
	"basic": {"hp": 50.0, "speed": 70.0, "damage": 10.0, "width": 22.0, "height": 44.0,
		"attack_range": 32.0, "windup": 0.45, "cooldown": 1.0, "recover": 0.4},
	"ranged": {"hp": 40.0, "speed": 60.0, "damage": 10.0, "width": 20.0, "height": 44.0,
		"min_dist": 190.0, "max_dist": 300.0, "detect": 560.0, "windup": 0.6, "cooldown": 1.7,
		"proj_speed": 220.0, "recover": 0.3},
	"armored": {"hp": 110.0, "speed": 42.0, "damage": 15.0, "width": 26.0, "height": 46.0,
		"attack_range": 38.0, "windup": 0.65, "cooldown": 1.4, "recover": 0.5,
		"armor_front": 0.8, "stun_scale": 0.6},
	"fast": {"hp": 35.0, "speed": 140.0, "damage": 10.0, "width": 18.0, "height": 34.0,
		"lunge_range": 150.0, "windup": 0.5, "cooldown": 1.8, "lunge_speed": 380.0,
		"lunge_time": 0.35, "recover": 0.7},
	"heavy": {"hp": 240.0, "speed": 38.0, "damage": 20.0, "width": 38.0, "height": 60.0,
		"attack_range": 52.0, "windup": 0.75, "cooldown": 1.6, "recover": 0.6,
		"slam_cd": 4.0, "slam_windup": 0.95, "wave_speed": 200.0,
		"poise": 0.75, "stun_scale": 0.35, "parry_stagger": 0.5},
	# Drone terbang: melayang di atas pemain, menjatuhkan bom (tembak ke atas / menjauh).
	"flyer": {"hp": 30.0, "speed": 95.0, "damage": 15.0, "width": 20.0, "height": 20.0,
		"hover_height": 120.0, "windup": 0.6, "cooldown": 2.2, "recover": 0.3},
	# Meledak saat dekat atau saat mati (tembak dari jauh!). Ledakan melukai musuh lain juga.
	"bloater": {"hp": 45.0, "speed": 105.0, "damage": 22.0, "width": 28.0, "height": 36.0,
		"trigger_range": 38.0, "windup": 0.5, "radius": 55.0, "blast_dmg_enemies": 40.0},
	# Menghilang lalu muncul di belakang pemain dan menebas (blok perisai / dash).
	"phantom": {"hp": 40.0, "speed": 85.0, "damage": 15.0, "width": 20.0, "height": 46.0,
		"blink_range": 230.0, "blink_windup": 0.55, "slash_windup": 0.38, "cooldown": 3.2,
		"recover": 0.5, "reach": 40.0},
	# Menyembuhkan musuh lain. Prioritaskan!
	"medic": {"hp": 45.0, "speed": 60.0, "damage": 0.0, "width": 20.0, "height": 44.0,
		"heal_amount": 30.0, "heal_range": 170.0, "windup": 0.7, "cooldown": 3.0, "keep_dist": 260.0,
		"recover": 0.3},
	# Boss udara: bom karpet, menyelam (blok perisai!) lalu mendarat terbuka, memanggil drone.
	"matron": {"hp": 2400.0, "speed": 100.0, "damage": 15.0, "width": 44.0, "height": 40.0,
		"poise": 1.0, "parry_stagger": 2.0, "bomb_damage": 15.0, "dive_damage": 25.0,
		"volley_damage": 10.0},
	# ---- Musuh kroco wave 21+ (muncul bertahap setelah tiap boss) ----
	# Mati = pecah jadi 2 crawler cepat.
	"splitter": {"hp": 70.0, "speed": 55.0, "damage": 12.0, "width": 26.0, "height": 46.0,
		"attack_range": 34.0, "windup": 0.5, "cooldown": 1.2, "recover": 0.4},
	# Perisai depan menahan peluru; PARRY memecahkan perisainya 4 detik. Sniper/pisau menembus sebagian.
	"shield": {"hp": 90.0, "speed": 50.0, "damage": 12.0, "width": 26.0, "height": 46.0,
		"attack_range": 36.0, "windup": 0.55, "cooldown": 1.5, "recover": 0.5,
		"parry_stagger": 1.2, "shield_break": 4.0},
	# Meludah asam: genangan di lantai/platform yang terus melukai.
	"spitter": {"hp": 50.0, "speed": 55.0, "damage": 6.0, "width": 22.0, "height": 44.0,
		"min_dist": 200.0, "max_dist": 320.0, "detect": 600.0, "windup": 0.6, "cooldown": 2.3,
		"recover": 0.3, "pool_burn": 5.0, "pool_w": 70.0},
	# Melompat antar platform dan menerkam dari ketinggian (blok perisai / dash).
	"hunter": {"hp": 45.0, "speed": 115.0, "damage": 16.0, "width": 20.0, "height": 40.0,
		"pounce_range": 260.0, "windup": 0.5, "cooldown": 2.0, "recover": 0.8},
	# Membuka portal yang memanggil drone; tembak portalnya sebelum aktif.
	"summoner": {"hp": 60.0, "speed": 55.0, "damage": 0.0, "width": 20.0, "height": 46.0,
		"keep_dist": 280.0, "portal_cd": 6.0, "portal_time": 2.0, "windup": 0.8, "recover": 0.3},
	# Mengamuk di bawah 50% HP: lebih cepat, kebal terhuyung, combo 2 tebasan.
	"berserker": {"hp": 90.0, "speed": 80.0, "damage": 14.0, "width": 26.0, "height": 46.0,
		"attack_range": 36.0, "windup": 0.45, "cooldown": 1.0, "recover": 0.35, "enrage_speed": 1.7},
	# ---- Boss wave 15-50 (lihat docs/rencana_musuh_boss.md) ----
	"duelist": {"hp": 3800.0, "speed": 120.0, "damage": 15.0, "width": 22.0, "height": 46.0,
		"poise": 1.0, "parry_stagger": 0.7,
		# Combo tebasan: jumlah tebasan per fase, jeda "kembali kuda-kuda" antar tebasan (detik, tetap),
		# tebasan penutup lebih lama ancang-ancangnya & lebih sakit, tebasan ke-2 dst hanya melangkah kecil.
		"combo_hits": [3, 3, 4], "combo_gap": 0.15, "combo_final_extra": 0.2, "combo_final_dmg": 1.3,
		"combo_step": 30.0},
	"decoy": {"hp": 1.0, "speed": 110.0, "damage": 5.0, "width": 22.0, "height": 46.0,
		"attack_range": 40.0, "windup": 0.5, "cooldown": 1.4, "recover": 0.4},
	"crawler": {"hp": 14.0, "speed": 150.0, "damage": 5.0, "width": 22.0, "height": 14.0,
		"attack_range": 20.0, "windup": 0.25, "cooldown": 0.8, "recover": 0.2},
	"queen": {"hp": 2600.0, "speed": 14.0, "damage": 13.0, "width": 110.0, "height": 90.0,
		"poise": 1.0, "parry_stagger": 1.5, "sac_hp": 90.0, "sac_burst_damage": 130.0,
		"acid_damage": 10.0, "whip_damage": 15.0, "pool_damage": 6.0},
	"colossus": {"hp": 3300.0, "speed": 30.0, "damage": 22.0, "width": 90.0, "height": 160.0,
		"poise": 1.0, "parry_stagger": 0.0, "front_reduce": 0.75, "sweep_damage": 22.0,
		"stomp_damage": 18.0, "rock_damage": 14.0, "slam_damage": 25.0},
	"furnace": {"hp": 3600.0, "speed": 20.0, "damage": 10.0, "width": 70.0, "height": 100.0,
		"poise": 1.0, "parry_stagger": 0.0, "fire_damage": 8.0, "wall_damage": 19.0, "ball_damage": 13.0},
	"primewarden": {"hp": 5200.0, "speed": 60.0, "damage": 22.0, "width": 50.0, "height": 86.0,
		"poise": 1.0, "parry_stagger": 1.8, "swipe_damage": 22.0, "slam_damage": 22.0,
		"charge_damage": 28.0, "volley_damage": 12.0, "quake_damage": 28.0, "leap_damage": 28.0},
	"sovereign": {"hp": 4600.0, "speed": 80.0, "damage": 25.0, "width": 24.0, "height": 52.0,
		"poise": 1.0, "parry_stagger": 2.0, "laser_damage": 28.0, "snipe_damage": 20.0, "cancel_damage": 300.0},
	"mirror": {"hp": 5200.0, "speed": 100.0, "damage": 10.0, "width": 22.0, "height": 46.0,
		"poise": 1.0, "parry_stagger": 3.0, "grenade_damage": 22.0, "grenade_fuse": 1.3},   # sumbu granat Mirror (terpisah dari frag pemain)
	"architect": {"hp": 8500.0, "speed": 70.0, "damage": 15.0, "width": 50.0, "height": 100.0,
		"poise": 1.0, "parry_stagger": 2.0, "bomb_damage": 15.0, "orb_damage": 10.0,
		"laser_damage": 28.0, "fire_damage": 8.0, "blast_damage": 30.0},
	# ---- BOSS FINAL "Mbah Mulyono" (setelah Architect; teknis wave 51, ditampilkan "FINAL") ----
	# 5 fase, tiap fase menguji ulang mekanik boss sebelumnya. Damage/HP tetap dikali kesulitan (Balance).
	# F1 silat: Guard 3 pip dipecah blok sempurna, combo tongkat, Sandal Kilat (fatal).
	# F2 ontel: seruduk ontel (nabrak dinding = terbuka), sarung = tameng depan, hentakan kaki (fatal).
	# F3 bakar sampah: jalur api, buntelan daun terbakar, NGETEH = lengah (x3), bakar se-RT (fatal).
	# F4 karpet sarung (terbang): kelapa, tukikan sandal (mendarat = encok), batu akik, sorot kacamata (fatal).
	# F5 serius (terbang): titik encok berpindah (x3), meniru senjatamu, amukan hujan durian + laser (fatal).
	"mulyono": {"hp": 12000.0, "speed": 95.0, "damage": 16.0, "width": 24.0, "height": 50.0,
		"poise": 1.0, "parry_stagger": 1.0,
		"combo_hits": [3, 3, 4, 4, 4], "combo_gap": 0.15, "combo_final_extra": 0.2, "combo_final_dmg": 1.3,
		"combo_step": 30.0, "guard_stagger": 4.0,
		"swipe_damage": 18.0, "charge_damage": 26.0, "wall_stagger": 2.4, "slam_damage": 24.0,
		"front_reduce": 0.75,
		"fire_damage": 8.0, "ball_damage": 14.0, "tea_time": 2.8, "tea_mult": 3.0, "guarded_mult": 0.35,
		"bomb_damage": 16.0, "dive_damage": 24.0, "dive_stagger": 2.2, "orb_damage": 11.0, "laser_damage": 28.0,
		"weak_mult": 3.0, "body_mult": 0.4, "weak_move": 3.0, "rain_damage": 16.0,
		"mirror_windup": {"handgun": 0.45, "tmp": 0.5, "shotgun": 0.55, "sniper": 0.9}},
	"warden": {"hp": 1800.0, "speed": 50.0, "damage": 20.0, "width": 44.0, "height": 78.0,
		"poise": 1.0, "parry_stagger": 1.8, "swipe_damage": 20.0, "slam_damage": 20.0,
		"charge_damage": 25.0, "volley_damage": 10.0, "quake_damage": 25.0, "wall_stagger": 2.2},
}

# Petunjuk yang muncul setelah pemain kalah 3 kali dari boss yang sama (juga tampil saat kalah di Latihan Boss).
# Tiap entri memuat 3 bagian: CARA MENGALAHKAN (prioritas utama), KEBAL & CATATAN (imun/resistensi), dan POLA SERANGAN.
const BOSS_HINTS := {
	"warden": "CARA MENGALAHKAN:\n"
		+ "• Bisa diserang kapan saja (senjata api, pisau, frag, Murka). Bidik KEPALA (bagian atas) untuk crit besar.\n"
		+ "• Di Fase 2+, pancing seruduk Charge (ia merunduk lama sebelum melesat) sampai menabrak dinding -> ia terhuyung & terbuka 2,2 detik (damage +25%, tebasan pisau x3): tembak kepalanya habis-habisan saat itu!\n"
		+ "• Jangan diam di platform atas >3 detik karena platform akan diretakkan & diruntuhkan.\n\n"
		+ "KEBAL & CATATAN:\n"
		+ "• Saat ganti fase (muncul tulisan KEBAL), ia kebal total ±1,2 detik: tahan tembakan sebentar dan ambil amunisi yang dijatuhkannya. Kebal Flash grenade.\n\n"
		+ "POLA SERANGAN:\n"
		+ "• Tebasan palu dan peluru orb bisa diblok. Seruduk Charge juga bisa diblok tapi memakan 3x meter: lebih baik dash. Slam & quake (palu diangkat tinggi lalu menghantam tanah) tidak bisa diblok: lompat / dash.\n"
		+ "• Membaca serangan: tiap serangan ditarik dulu lalu DIAM sesaat di puncak ancang-ancang — itu saat angkat perisai atau dash. Ancang-ancang lama + gemuruh berat = serangan berat.",
	"matron": "CARA MENGALAHKAN:\n"
		+ "• Tidak kebal saat terbang: tembak terus ke atas selagi ia melayang (Handgun/TMP/Sniper efektif) dan bidik kepalanya untuk crit.\n"
		+ "• Momen terbaik: tunggu ia menukik — blok dengan perisai atau hindari. Setelah menukik dan mendarat ia terhuyung & terbuka 2 detik di tanah (damage +25%, tebasan pisau x3): serang habis-habisan saat itu!\n"
		+ "• Di Fase 2+, tembak drone terbang yang dipanggilnya dulu agar tidak mengganggu & untuk dapat amunisi.\n\n"
		+ "KEBAL & CATATAN:\n"
		+ "• Jika muncul tulisan KEBAL dan aura merah, itu transisi ganti fase (di 67% & 33% HP) selama ±1,2 detik: tunggu sampai selesai baru tembak lagi, lalu ambil amunisi drop-nya. Kebal Flash grenade.\n\n"
		+ "POLA SERANGAN:\n"
		+ "• Tukikan dan peluru orb bisa diblok. Bom yang dijatuhkan saat ia terbang menyapu arena tidak bisa: terus bergerak atau dash.",
	"duelist": "CARA MENGALAHKAN:\n"
		+ "• Selama 3 kotak biru (Guard) di atas kepalanya aktif, semua serangan hanya masuk 10% damage (hampir kebal) — jangan buang peluru saat Guard penuh!\n"
		+ "• Cara memecah Guard: angkat perisai TEPAT sebelum serangannya kena (Blok Sempurna). Tiap blok sempurna memecah 1 pip Guard; manfaatkan combo tebasannya untuk blok beruntun.\n"
		+ "• Saat 3 pip Guard habis, ia terhuyung & terbuka 4 detik dengan damage x1,5 (+25% stagger, pisau x3) — serang habis-habisan sebelum Guard terisi lagi!\n"
		+ "• Klon palsu di Fase 2+ hanya ber-HP 1: cukup 1 tembakan/tebasan untuk menghilangkannya.\n\n"
		+ "KEBAL & CATATAN:\n"
		+ "• Guard-nya menahan 90% damage dan hanya pecah lewat Blok Sempurna. Saat ganti fase ia KEBAL ±1,2 detik (ambil amunisi drop-nya). Kebal Flash grenade.\n\n"
		+ "POLA SERANGAN:\n"
		+ "• Tusukan dan tebasan biasanya bisa diblok sempurna (kecuali Tusukan Kilat). Ia juga bisa memanjat platform.\n"
		+ "• Membaca serangan: TUSUKAN = pedang ditarik lurus ke belakang sambil melangkah maju. COMBO = tebasan dari atas lalu dari bawah bergantian dengan ritme tetap (3 tebasan, Fase 3: 4), tiap tebasan diselingi jeda kembali ke kuda-kuda. Bunyinya makin tinggi; tebasan TERAKHIR ditarik lebih lama & lebih tinggi (penutup, paling sakit). Tiap serangan diam sesaat di puncak ancang-ancang: angkat perisai tepat di situ, lalu turunkan & angkat lagi mengikuti ritme combo.\n"
		+ "• Fase 2+: bunyi 'wus' = ia Blink ke belakangmu lalu menusuk (ancang-ancang lebih lama): segera hadapkan mouse ke arahnya & blok.\n"
		+ "• TUSUKAN KILAT (tidak bisa diblok): ia merunduk lama dengan gemuruh berat & ujung pedang berpendar, lalu melesat menembusmu 3x bolak-balik. Tiap lesatan didahului diam sesaat: dash menembusnya atau lompat. Setelah lesatan ketiga ia terbuka sebentar.",
	"queen": "CARA MENGALAHKAN:\n"
		+ "• WAJIB bidik & tembak 3 KANTUNG HIJAU menyala di tubuhnya dengan senjata api! Tiap kantung pecah langsung memberi 160 damage besar ke Queen dan membuatnya terhuyung 1,2 detik.\n"
		+ "• Kantung tumbuh lagi setelah 9 detik — ulangi tembak kantung terus sampai tumbang.\n"
		+ "• Naik ke platform atas untuk memutus kejaran crawler (Queen tidak meruntuhkan platform).\n\n"
		+ "KEBAL & CATATAN:\n"
		+ "• Tembakan ke badan biasa hanya masuk 12% damage. Pisau, granat Frag, dan Mode Murka tidak bisa memecahkan kantung (hanya masuk 12%) — wajib tembak kantungnya dengan senjata api!\n"
		+ "• Saat ganti fase ia KEBAL total ±1,2 detik (termasuk kantungnya): tunggu selesai & ambil amunisi. Kebal Flash grenade.\n\n"
		+ "POLA SERANGAN:\n"
		+ "• Cambuk ekor bisa diblok tapi memakan 3x meter. Lontaran asam, asam kipas (Fase 2+), dan genangannya tidak bisa diblok: terus berpindah. Fase 3 jeritan memanggil gelombang crawler.",
	"colossus": "CARA MENGALAHKAN:\n"
		+ "• Armor depannya menahan 75% damage — karena ia menoleh lambat, dash atau lompat ke BELAKANG-nya lalu tembak INTI MERAH di punggung (tembus armor & damage x1,5!).\n"
		+ "• Di Fase 2+, hindari Slam kepalan (tanda merah di lantai): kepalannya tersangkut & ia terhuyung 3 detik (armor depan terbuka penuh, damage +25%, pisau x3) — serang habis-habisan saat itu!\n"
		+ "• Jika terpaksa menyerang dari depan, Sniper dan granat Frag menembus sebagian besar armor-nya.\n\n"
		+ "KEBAL & CATATAN:\n"
		+ "• Saat ganti fase ia KEBAL ±1,2 detik (tahan tembakan & ambil amunisi). Kebal Flash grenade. Jangan diam di platform >3 detik (platform akan diruntuhkan).\n\n"
		+ "POLA SERANGAN:\n"
		+ "• Sapuan lengan bisa diblok tapi memakan 3x meter; injakan gelombang tanah (stomp, juga menghancurkan platform terdekat), Slam kepalan, dan hujan batu Fase 3 tidak bisa diblok: wajib dihindari.",
	"furnace": "CARA MENGALAHKAN:\n"
		+ "• Dalam kondisi biasa tubuhnya keras dan hanya menerima 35% damage (hemat peluru berat/granat saat vent tertutup).\n"
		+ "• Momen utama: tunggu VENTILASI BIRU di samping tubuhnya terbuka (muncul tulisan VENT TERBUKA & cincin biru selama 3 detik, makin sering di fase tinggi). Saat terbuka, SEMUA serangan (peluru, Frag, pisau, Murka) masuk damage x3 — serang habis-habisan saat itu!\n"
		+ "• Naik ke platform atas (Furnace tidak meruntuhkan platform) untuk aman dari dinding api dan lantai terbakar.\n\n"
		+ "KEBAL & CATATAN:\n"
		+ "• Saat ganti fase ia KEBAL ±1,2 detik (tunggu selesai & ambil amunisi). Kebal Flash grenade.\n\n"
		+ "POLA SERANGAN:\n"
		+ "• Tidak ada serangannya yang bisa diblok (semuanya api): jalur api lantai, bola api ber-genangan, dinding api tinggi (Fase 2+), dan Meltdown seluruh lantai terbakar kecuali 3 celah aman (Fase 3).",
	"primewarden": "CARA MENGALAHKAN:\n"
		+ "• Perhatikan PELAT EMAS di tubuhnya: sisi berpelat emas menahan 80% damage, sedangkan sisi terbuka (inti oranye) menerima damage +30% (x1,3)!\n"
		+ "• Armor berpindah depan <-> belakang tiap 4–7 detik (muncul tulisan ARMOR BERPINDAH): segera dash ke sisi yang TIDAK berpelat emas dan bidik kepalanya untuk crit.\n"
		+ "• Di Fase 2+, pancing Charge (merunduk lama lalu melesat) menabrak dinding agar ia terhuyung 2,2 detik (damage +25%, pisau x3). Jangan diam di platform >3 detik (platform akan diruntuhkan).\n\n"
		+ "KEBAL & CATATAN:\n"
		+ "• Saat ganti fase (4 fase total) ia KEBAL ±1,2 detik: tahan tembakan & ambil amunisi drop-nya. Kebal Flash grenade.\n\n"
		+ "POLA SERANGAN:\n"
		+ "• Tebasan palu dan peluru orb bisa diblok, Charge memakan 3x meter. Slam, quake (Fase 3+), dan leap (melompat ke arahmu) tidak bisa diblok: dash / lompat.",
	"sovereign": "CARA MENGALAHKAN:\n"
		+ "• Tidak punya armor khusus: serang terus kapan saja tiap selesai Blink dan bidik kepalanya untuk crit besar.\n"
		+ "• Momen krusial Fase 3 (OVERCHARGE): saat ia mengisi laser 1,8 detik, tubuhnya RENTAN (damage x2,5)! Tembak habis-habisan (butuh ±300+ damage) untuk membatalkannya -> ia langsung terhuyung 2,5 detik (damage +25%, pisau x3). Jika gagal batal, segera dash untuk menghindari laser atas + bawah sekaligus!\n\n"
		+ "KEBAL & CATATAN:\n"
		+ "• Saat ganti fase ia KEBAL ±1,2 detik: jangan buang peluru & ambil amunisi drop-nya. Kebal Flash grenade.\n\n"
		+ "POLA SERANGAN:\n"
		+ "• Tembakan sniper bisa diblok. Garis laser tidak bisa: crouch (S) untuk garis setinggi kepala, lompat untuk garis rendah, pindah untuk garis tegak — atau dash untuk menghindari semuanya (Fase 2: 2 laser, Fase 3: 3 laser).",
	"mirror": "CARA MENGALAHKAN:\n"
		+ "• Tidak punya armor khusus: bisa diserang kapan saja (bidik kepala untuk crit).\n"
		+ "• Buka celah besar dengan 2 cara: (1) Lakukan BLOK SEMPURNA 3x terhadap pelurunya -> ia langsung terhuyung & terbuka 3 detik (damage +25%, pisau x3); (2) Sering GANTI SENJATA agar ia terhenti ±1 detik untuk menyesuaikan — manfaatkan jeda itu untuk menyerang gratis!\n"
		+ "• Tips: pegang senjata yang ritme pelurunya mudah dibaca (mis. Handgun) saat ingin memancing 3x blok sempurna.\n\n"
		+ "KEBAL & CATATAN:\n"
		+ "• Saat ganti fase ia KEBAL ±1,2 detik (tahan tembakan & ambil amunisi). Kebal Flash grenade.\n\n"
		+ "POLA SERANGAN:\n"
		+ "• Ia meniru senjatamu; semua pelurunya bisa diblok, dan ritme bidiknya tetap per senjata (mudah dipelajari). Di Fase 2+, tiap serangan ke-4 ia melempar granat (tidak bisa diblok): segera menjauh. Fase 3 menembak 1,5x lebih cepat.",
	"mulyono": "CARA MENGALAHKAN:\n"
		+ "• Fase 1 (silat): Guard 3 pip, damage cuma 10%. Pecahkan dengan BLOK SEMPURNA combo tongkatnya (atas, bawah, lalu penutup yang ditarik paling lama). Guard pecah = encok 4 detik, damage x1,5.\n"
		+ "• Fase 2 (ontel): sarungnya menahan tembakan dari DEPAN. Pancing seruduk ontelnya ke dinding (jatuh & encok) atau pindah ke belakangnya.\n"
		+ "• Fase 3 (bakar sampah): badannya tahan panas (35%). Saat ia duduk NGETEH, damage x3: serang habis-habisan.\n"
		+ "• Fase 4 (karpet sarung): blok tukikan sandalnya; mendarat = encok & terbuka.\n"
		+ "• Fase 5: tembak TITIK ENCOK yang bersinar (pindah-pindah) untuk x3.\n\n"
		+ "KEBAL & CATATAN:\n"
		+ "• Kebal sebentar tiap ganti fase. Mulai fase 4 ia terbang.\n\n"
		+ "POLA SERANGAN:\n"
		+ "• Tidak bisa diblok: Sandal Kilat (melesat 3x bolak-balik: dash/lompat), hentakan kaki (lompati gelombangnya), bakar se-RT (cari celah), kelapa jatuh, sorot kacamata (laser), amukan terakhir.\n"
		+ "• Bisa diblok: combo & tusukan tongkat, seruduk ontel (berat), tukikan sandal, batu akik, tembakan tiruan senjatamu.",
	"architect": "CARA MENGALAHKAN:\n"
		+ "• WAJIB bidik & tembak TITIK LEMAH YANG BERSINAR terang dengan senjata api untuk damage x3!\n"
		+ "• Lokasi titik lemah berpindah tiap fase: F1 Kepala -> F2 Inti Dada -> F3 Orb Kiri -> F4 Bagian Dasar -> F5 Orb Berputar.\n"
		+ "• Jika punya Bazoka, tembakan langsung menghabiskan 1 fase penuh (bukan 1-hit mati, kecuali di Fase 5).\n\n"
		+ "KEBAL & CATATAN:\n"
		+ "• Tembakan di luar titik lemah hanya masuk 40% damage; pisau, Frag, dan Mode Murka hanya 50% (tidak bisa memicu x3 titik lemah) — utamakan senjata api presisi.\n"
		+ "• Tiap ganti fase (5 fase total) ia KEBAL ±1,2 detik: tahan tembakan & ambil amunisi drop-nya. Kebal Flash grenade.\n\n"
		+ "POLA SERANGAN:\n"
		+ "• Peluru orb bisa diblok; hujan bom, Meltdown lantai terbakar (Fase 2+), laser (Fase 3+), dan quake (Fase 4+) tidak bisa diblok: pakai dash dan cari celah di lantai (platform hancur di Fase 2, 4, 5). Di Fase 4+, tembak Bloater dari jauh.",
}

const WAVE := {
	"spawn_interval": 0.9,
	"drop_chance": 0.10,          # peluang item lain (heal/frag/flash) per musuh (x kesulitan)
	"ammo_drop_chance": 0.25,     # peluang amunisi per musuh (+ bonus kesulitan)
	"ammo_drop_chance_low": 0.45, # bila ada senjata dengan cadangan < 25%
	"ammo_pity": 5,               # amunisi DIJAMIN jatuh setelah sekian kill beruntun tanpa amunisi
	"supply_ammo": 2,          # pickup amunisi per jeda antar-wave (+1 tiap 15 wave)
	# Peluru langka (shotgun/sniper, WEAPONS.*.rare): musuh besar (HP dasar >= rare_elite_hp) berpeluang
	# menjatuhkannya di luar drop biasa; boss selalu menjatuhkan 1 saat mati dan saat ganti fase.
	"rare_elite_hp": 90.0,
	"rare_elite_chance": 0.35,
	# Peluru darurat: bila SEMUA senjata kosong (magasin + cadangan), sekotak amunisi handgun muncul di
	# lantai tiap sekian detik (harus diambil sendiri). Boss fight lebih cepat: Queen & Mulyono wajib
	# senjata api. Di wave biasa, kill pisau saat semua kosong juga pasti menjatuhkan amunisi.
	"emergency_ammo_boss": 6.0,
	"emergency_ammo_wave": 12.0,
	"drop_in_chance": 0.35,   # peluang musuh darat terjun dari atas (mulai wave 2)
	# Musuh datang campur: kadang satu-satu, kadang bergerombol (jumlah per wave tetap sama).
	# Gerombolan = group_min..group_max musuh sekaligus dari satu sisi (kadang dari dua sisi / mengapit),
	# lalu jeda spawn group_rest detik. Batas musuh yang ancang-ancang bersamaan (ATTACK_READ) tetap berlaku.
	"group_from_wave": 3,
	"group_chance": 0.30,
	"group_min": 3,
	"group_max": 5,
	"group_pincer": 0.35,
	"group_spread": 36.0,
	"group_rest": 2.2,
}

# Kurva per wave (rumus di autoload/balance.gd; simulasi: python tools/balance_sim.py).
const SCALING := {
	"hp_per_wave": 0.05,         # HP kroco: 1.0 (w1) -> 2.2 (w25) -> 3.45 (w50)
	"dmg_per_wave": 0.010,       # damage kroco: 1.0 -> 1.24 -> 1.49
	"speed_per_wave": 0.008, "speed_cap": 1.30,
	"aggr_early": 0.035, "aggr_early_until": 10,             # windup/cooldown kroco: 0.86 (w5) -> 0.685 (w10)
	"aggr_per_wave": 0.004, "aggr_floor": 0.55,              # lalu terus turun pelan: 0.61 (w29) -> 0.55 (w44+)
	"boss_aggr_per_wave": 0.02, "boss_aggr_floor": 0.70,     # boss: 0.92 (w5) -> 0.82 (w10) -> 0.70 (w16+)
	# Windup minimum (detik). "block" = serangan biasa yang bisa diblok; "red" = serangan kecil yang tak bisa
	# diblok (tembakan/ludah); "fatal" = serangan berat (oranye) / besar tak bisa diblok (merah):
	# ancang-ancang lebih panjang supaya pemain sempat memilih blok / dash / lompat.
	"windup_floor": {"block": 0.28, "red": 0.40, "fatal": 0.60},
	"windup_floor_boss": {"block": 0.40, "red": 0.55, "fatal": 0.75},
	"fatal_aggr_min": 0.85,       # agresi wave tinggi hanya boleh memendekkan ancang-ancang fatal maks. 15%
	"boss_intro_windup": 1.25,    # serangan baru di awal fase dipakai sekali dengan windup x ini
	"cycle_hp": 1.25, "cycle_dmg": 1.15,   # tiap siklus setelah wave 50
	"count_base": 9.0, "count_per_wave": 1.33, "count_cap": 75, "count_cap_max": 85,   # kroco: 15 (w6) -> 38 (w19) -> 75 (w49)
	"count_after_boss": 0.9, "count_before_boss": 1.1,
	"alive_base": 8, "alive_every": 6,    # musuh bersamaan: 8 (+1 tiap 6 wave) -> 16 di w48
	"kill_cash": 0.58,           # uang per kill (musuh lebih banyak -> per kill lebih kecil, target ~70% upgrade)
	"cash_per_wave": 0.008, "bonus_base": 40.0, "bonus_per_wave": 6.0,
	"price_per_wave": 0.025,
	"ammo_mags_per_wave": 0.018,  # isi pickup amunisi: 1 magasin (w1) -> 1.9 (w50)
	"supply_every": 15,
}

# Keterbacaan serangan musuh (tanpa tanda UI): pose ancang-ancang mencapai puncak lalu DIAM 'hold' detik
# tepat sebelum memukul (sama untuk semua musuh -> ritme yang bisa dipelajari untuk blok sempurna).
const ATTACK_READ := {
	# Diam di puncak ancang-ancang. Lebih lama dari waktu reaksi manusia (~0,2 dtk): lihat diam -> klik
	# kanan -> masih jatuh di jendela blok sempurna (0,20). Dipotong maks. hold_cap x ancang-ancang.
	"hold": 0.25,
	"hold_cap": 0.6,
	# Blok sempurna kroco (bukan boss) = terhuyung. Kroco ber-poise (berat) lebih singkat.
	# Nilai "parry_stagger" di ENEMIES (kalau ada) dipakai lebih dulu.
	"parry_stagger": 1.0,
	"parry_stagger_heavy": 0.5,
	# Kroco penembak jarak jauh (Ranged) tidak terhuyung saat blok sempurna: pelurunya MEMANTUL balik
	# ke dia. dmg = pengali damage peluru asli, speed = pengali kecepatan pantulan.
	"parry_reflect_dmg": 3.0,
	"parry_reflect_speed": 1.3,
	# Blok sempurna ke boss = TERSENTAK: semua gerak & hitungan serangannya berhenti sesaat (tidak memutus
	# serangan, tanpa bonus damage). Maks. sekali per boss_flinch_gap detik (Duelist: tiap blok sempurna).
	"boss_flinch": 0.3,
	"boss_flinch_gap": 1.5,
	"max_fatal_mobs": 1,       # kroco yang boleh ancang-ancang serangan fatal bersamaan
	"max_windup_mobs": 3,      # kroco yang boleh ancang-ancang serangan apa pun bersamaan
	"retry": [0.2, 0.45],      # kroco yang harus menunggu giliran mencoba lagi setelah sekian detik
	"sfx_gap": 0.10,           # jeda minimum antar-suara ancang-ancang (keramaian tidak berisik)
	"sfx_range": 420.0,        # suara ancang-ancang hanya untuk musuh sedekat ini dari pemain
}

# Tingkat kesulitan (dipilih saat Game baru, tersimpan di checkpoint).
const DIFFICULTY := {
	"easy": {"name": "Lemah, Miskin, Busung Lapar", "short": "EASY",
		"desc": "Musuh lebih sedikit & lembek, uang & amunisi lebih banyak, serangan lebih lambat.",
		"enemy_hp": 0.80, "enemy_dmg": 0.65, "boss_hp": 0.65, "boss_dmg": 0.65, "cash": 1.15,
		"price": 0.85, "ammo_bonus": 0.08, "item_drop": 1.4, "windup": 1.2, "count": 0.80},
	"normal": {"name": "Masuk Angin, Pegal Linu, Nyeri Otot", "short": "NORMAL",
		"desc": "Pengalaman yang dirancang: boss bisa membunuhmu beberapa kali sampai polanya terbaca.",
		"enemy_hp": 1.0, "enemy_dmg": 1.0, "boss_hp": 1.0, "boss_dmg": 1.0, "cash": 1.0,
		"price": 1.0, "ammo_bonus": 0.0, "item_drop": 1.0, "windup": 1.0, "count": 1.0},
	"hard": {"name": "Syulit, Susah, Ripuh", "short": "HARDCORE",
		"desc": "Musuh lebih ramai, tebal & sakit; uang dan amunisi pas-pasan. Salah sedikit, tamat.",
		"enemy_hp": 1.20, "enemy_dmg": 1.35, "boss_hp": 1.30, "boss_dmg": 1.40, "cash": 0.85,
		"price": 1.15, "ammo_bonus": -0.02, "item_drop": 0.7, "windup": 0.90, "count": 1.25},
}
const DIFFICULTY_ORDER := ["easy", "normal", "hard"]

# Damage musuh dalam persen health pemain (dipakai mulai Tahap 4).
const DAMAGE := {
	"basic": 10.0,
	"strong": 20.0,
}

# Urutan slot senjata (tombol 1-4). Senjata yang belum ada di WEAPONS dilewati.
const WEAPON_ORDER := ["handgun", "shotgun", "tmp", "sniper"]
const SWITCH_DELAY := 0.15  # jeda tembak singkat setelah ganti senjata

# Menambah senjata baru = menambah satu entri di sini.
var WEAPONS := {
	"handgun": {
		"name": "Handgun",
		"damage": 25.0,
		"mag_size": 12,
		"start_reserve": 36,
		"max_reserve": 84,
		"fire_interval": 0.22,     # detik antar tembakan
		"reload_time": 1.3,
		"auto": false,             # true = tahan tombol untuk menembak terus
		"pellets": 1,
		"spread_deg": 1.5,
		"bullet_speed": 650.0,
		"range": 520.0,
		"ammo_per_shot": 1,
		"knockback": 0.0,
		"pierce": 0,             # tidak tembus (hanya sniper yang tembus)
		"flash_time": 0.05,
		"gun_len": 14.0,
		"gun_color": Color("8a8f98"),
		"bullet_color": Color("ffd36b"),
		"armor_pierce": 0.0,       # 0-1: seberapa jauh menembus armor depan
		"crit_mult": 1.6,          # pengali damage headshot
			"interrupt": true,         # peluru yang kena musuh sedang windup (pink) membatalkan serangannya
			"interrupt_stagger": 0.35,
			"pickup_mags": 0.85,       # peluru umum: 10 peluru per kotak di wave 1
			"ammo_weight": 1.0,        # bobot jenis kotak amunisi yang jatuh (makin besar makin sering)
	},
	# Otomatis, damage kecil, boros amunisi, agak liar.
	"tmp": {
		"name": "TMP",
		"damage": 7.0,
		"mag_size": 30,
		"start_reserve": 60,
		"max_reserve": 120,
		"fire_interval": 0.065,
		"reload_time": 1.8,
		"auto": true,
		"pellets": 1,
		"spread_deg": 6.5,
		"bullet_speed": 620.0,
		"range": 420.0,
		"ammo_per_shot": 1,
		"knockback": 0.0,
		"pierce": 0,
		"flash_time": 0.04,
		"gun_len": 16.0,
		"gun_color": Color("4a4f58"),
		"bullet_color": Color("ffe9a0"),
		"armor_pierce": 0.0,
		"crit_mult": 1.3,
			"pickup_mags": 0.67,       # TMP: 20 peluru per kotak di wave 1 (boros)
			"ammo_weight": 0.7,
	},
	# Gerombolan jarak dekat: 8 pelet menyebar, tiap pelet tembus 1 kroco, dorongan kuat. Peluru langka.
	"shotgun": {
		"name": "Shotgun",
		"damage": 12.0,            # per pelet
		"mag_size": 6,
		"start_reserve": 18,
		"max_reserve": 36,
		"fire_interval": 0.80,
		"reload_time": 2.2,
		"auto": false,
		"pellets": 8,
		"spread_deg": 11.0,
		"bullet_speed": 560.0,
		"range": 230.0,
		"ammo_per_shot": 1,
		"knockback": 60.0,         # per pelet (8 pelet menumpuk)
		"knock_cap": 380.0,        # batas dorongan (senjata lain 220): gerombolan terlempar ±80 px
		"pierce": 1,               # tiap pelet tembus 1 kroco
		"pierce_boss": false,      # pelet berhenti di boss (tidak ada efek tambahan ke boss)
		"flash_time": 0.08,
		"gun_len": 20.0,
		"gun_color": Color("6b4a2f"),
		"bullet_color": Color("ffb35a"),
		"armor_pierce": 0.3,
		"crit_mult": 1.2,
			"rare": true,              # peluru langka: jarang jatuh, isi sedikit
			"pickup_rounds": 3,        # isi per kotak (bukan 1 magasin)
			"ammo_weight": 0.3,
	},
	# Damage sangat besar, tembus musuh, lambat, magasin kecil.
	"sniper": {
		"name": "Sniper",
		"damage": 90.0,
		"mag_size": 4,
		"start_reserve": 12,
		"max_reserve": 24,
		"fire_interval": 1.3,
		"reload_time": 2.4,
		"auto": false,
		"pellets": 1,
		"spread_deg": 0.0,
		"bullet_speed": 1400.0,
		"range": 1400.0,
		"ammo_per_shot": 1,
		"knockback": 80.0,
		"pierce": 3,
		"flash_time": 0.07,
		"gun_len": 26.0,
		"gun_color": Color("2f3b2f"),
		"bullet_color": Color("9ee8ff"),
		"armor_pierce": 0.85,
		"crit_mult": 2.5,
			"rare": true,
			"pickup_rounds": 2,
			"ammo_weight": 0.25,
	},
}

# Kelemahan kroco per senjata: senjata yang tepat lebih sakit (hemat peluru), senjata lain tetap bisa
# membunuh tapi boros. Tanpa tanda di layar; angka damage yang kena kelemahan berwarna hijau.
# Boss tidak punya kelemahan senjata (mekanik uniknya masing-masing tetap jadi jawabannya).
const WEAKNESS := {
	"mult": {"handgun": 1.25, "tmp": 1.5, "shotgun": 1.5, "sniper": 1.5},
	"enemies": {
		"basic": "handgun", "ranged": "handgun", "spitter": "handgun", "medic": "handgun",
		"summoner": "handgun", "bloater": "handgun", "decoy": "handgun",
		"crawler": "shotgun", "splitter": "shotgun", "berserker": "shotgun", "phantom": "shotgun",
		"armored": "sniper", "heavy": "sniper", "shield": "sniper",
		"fast": "tmp", "flyer": "tmp", "hunter": "tmp",
	},
}

# =====================================================================================
# Fitur plan.md (F1-F14). Semua angka awal; setel di sini.
# =====================================================================================

## Urutan boss kampanye (wave 5, 10, ... 50). Sama dengan WaveManager.BOSS_ORDER.
## Duelist (wajib blok sempurna) sengaja di wave 30: pemain sudah ~25 wave berlatih blok sempurna di kroco.
const BOSS_ORDER := ["warden", "matron", "queen", "colossus", "furnace", "duelist",
	"primewarden", "sovereign", "mirror", "architect"]
## Boss final kampanye: muncul sendirian tepat setelah boss wave 50 (wave teknis 51, label "FINAL").
## Tidak masuk BOSS_ORDER (siklus & Endless tetap 10 boss).
const FINAL_BOSS := {"id": "mulyono", "wave": 51}

const BOSS_NAMES := {
	"warden": "Warden", "matron": "Matron", "duelist": "Duelist", "queen": "Swarm Queen",
	"colossus": "Colossus", "furnace": "Furnace", "primewarden": "Warden Prime",
	"sovereign": "Sovereign", "mirror": "Mirror", "architect": "The Architect", "mulyono": "Mbah Mulyono",
}

# ---------- F4: Perk (pilih 1 dari 3 setelah tiap boss) ----------
# value = angka efek utama (dipakai kode perk). min_wave = boleh muncul mulai wave ini.
const PERKS := {
	"parry_reload": {"name": "Tangkis Isi", "min_wave": 5, "value": 1, "value_tmp": 5,
		"desc": "Blok sempurna mengisi 1 peluru ke magasin senjata aktif (TMP: 5)."},
	"riposte": {"name": "Pantulan", "min_wave": 5, "value": 40.0,
		"desc": "Blok sempurna terhadap proyektil memantulkannya ke penembak."},
	"vampire_knife": {"name": "Pisau Vampir", "min_wave": 5, "value": 3.0, "value_stagger": 6.0,
		"desc": "Tebasan pisau yang kena memulihkan 3% HP (6% bila musuh terhuyung)."},
	"ember_dash": {"name": "Dash Membara", "min_wave": 5, "value": 6.0, "duration": 1.5, "tick": 0.25,
		"desc": "Dash meninggalkan jejak api 1,5 detik yang membakar musuh."},
	"quick_hands": {"name": "Tangan Cepat", "min_wave": 5, "value": 0.40, "window": 1.0, "cooldown": 3.0,
		"desc": "Tembakan pertama dalam 1 detik setelah ganti senjata: damage +40% (jeda 3 detik)."},
	"deep_pockets": {"name": "Kantong Tebal", "min_wave": 5, "value": 1,
		"desc": "Kapasitas heal, frag, dan flash bertambah 1."},
	"fury_stack": {"name": "Amarah Menumpuk", "min_wave": 5, "value": 10.0,
		"desc": "Batas isi bar Murka per wave +10."},
	"fury_long": {"name": "Murka Panjang", "min_wave": 10, "value": 2.0, "exhaust": 1.0,
		"desc": "Bar Murka penuh +2 detik, kelelahan sesudahnya hanya 1 detik."},
	"demolition": {"name": "Ahli Ledakan", "min_wave": 5, "value": 0.25, "stun_bonus": 1.0,
		"desc": "Radius frag +25%, stun flash +1 detik."},
	"eagle_eye": {"name": "Mata Elang", "min_wave": 5, "value": 0.4,
		"desc": "Pengali headshot semua senjata +0,4."},
	"steel_shield": {"name": "Perisai Baja", "min_wave": 10, "value": 2.0,
		"desc": "Blok serangan berat (seruduk, sapuan, cambuk) hanya memakan 2x meter, bukan 3x."},
	"second_wind": {"name": "Napas Kedua", "min_wave": 15, "value": 1.0, "invuln": 1.5,
		"desc": "Sekali per wave: serangan yang seharusnya membunuh menyisakan 1% HP + kebal 1,5 detik."},
	"scavenger": {"name": "Pemulung", "min_wave": 5, "value": 0.08, "pity": 4,
		"desc": "Peluang drop amunisi +8%, amunisi dijamin setelah 4 kill (bukan 5)."},
	"discount": {"name": "Langganan", "min_wave": 5, "value": 0.10,
		"desc": "Harga merchant -10% (kecuali bazoka)."},
	"executioner": {"name": "Eksekutor", "min_wave": 10, "value": 0.30,
		"desc": "Musuh yang terhuyung/stun menerima damage peluru +30%."},
	"swift_dash": {"name": "Lari Cepat", "min_wave": 10, "value": 0.50,
		"desc": "Jeda dash 0,70 -> 0,50 detik."},
}

# ---------- F5: Bazoka ----------
const BAZOOKA := {
	"price": 3000,              # satuan; x Balance.price (inflasi per wave, x kesulitan). Perk Langganan tidak berlaku.
	"max_carry": 1,
	"unlock_after_wave": 10,    # kampanye: dijual setelah wave 10 (Matron) selesai
	"aim_time": 0.6,            # angkat bazoka sebelum bisa menembak
	"aim_move_mult": 0.5,
	"rocket_speed": 520.0,
	"radius": 90.0,
	"blast_boss_frac": 0.25,    # kena ledakan saja (bukan langsung): boss kehilangan 25% HP fase sekarang
	"boss_cash_mult": 0.5,      # boss yang dibunuh bazoka: uang x0,5
	"unlimited_cooldown": 3.5,  # default mutator Bazoka Tak Terbatas (Seimbang)
	"exempt_boss": "architect", # kena langsung = 1 fase habis, bukan mati
}

# ---------- F6: Mutator (5 tema opsional saat Game Baru; punya 2 tingkat: Seimbang vs Seru-seruan) ----------
const MUTATOR_TIERS := {
	"balanced": {
		"label": "Seimbang",
		"bazooka_cooldown": 3.5,
		"fury_unlimited": false,
		"fury_charge_mult": 1.8,
		"fury_wave_cap": 55.0,
		"fury_boss_cap": 70.0,
		"fury_dur_mult": 1.25,
		"fury_exhaust_time": 1.2,
		"knife_dmg_mult": 1.75,
		"knife_heal": 2.5,
		"knife_heal_stagger": 4.0,
		"shield_always_perfect": false,
		"shield_perfect_window": 0.45,
		"hp_regen": 1.5,
		"hp_regen_delay": 3.0,
		"sultan_no_reload": false,
		"sultan_dmg_mult": 1.35,
		"sultan_cash_mult": 2.0,
		"sultan_discount": 0.30,
		"pitik_speed_mult": 1.75,
		"pitik_dash_cd": 0.40,
	},
	"chaos": {
		"label": "Seru-seruan",
		"bazooka_cooldown": 0.9,
		"fury_unlimited": true,
		"fury_charge_mult": 5.0,
		"fury_wave_cap": 200.0,
		"fury_boss_cap": 200.0,
		"fury_dur_mult": 2.0,
		"fury_exhaust_time": 0.1,
		"knife_dmg_mult": 3.0,
		"knife_heal": 6.0,
		"knife_heal_stagger": 8.0,
		"shield_always_perfect": true,
		"shield_perfect_window": 99.0,
		"hp_regen": 5.0,
		"hp_regen_delay": 0.0,
		"sultan_no_reload": true,
		"sultan_dmg_mult": 2.0,
		"sultan_cash_mult": 4.0,
		"sultan_discount": 0.50,
		"pitik_speed_mult": 2.25,
		"pitik_dash_cd": 0.18,
	},
}

const MUTATORS := {
	"bazooka_unlimited": {
		"name": "Bazoka Tak Terbatas",
		"unlock": "endless_60",
		"desc": "Bazoka gratis tanpa batas (jeda 3,5 detik antar-tembakan).",
		"desc_balanced": "Bazoka gratis tanpa batas (jeda 3,5 detik antar-tembakan).",
		"desc_chaos": "Bazoka gratis tanpa batas dengan jeda super singkat (0,9 detik)!",
	},
	"blade_fury": {
		"name": "Amarah Pendekar",
		"unlock": "fury_50",
		"desc": "Murka isi x1,8 & durasi +25%; pisau x1,75 damage + pulih HP.",
		"desc_balanced": "Bar Murka isi x1,8 & durasi +25%; pisau x1,75 damage + pulih 2,5 HP (senjata api tetap aktif).",
		"desc_chaos": "Bar Murka UNLIMITED (nyala/mati bebas dengan [V] tanpa lelah!); pisau x3 damage + pulih 6 HP!",
	},
	"god_shield": {
		"name": "Perisai Dewa",
		"unlock": "endless_100",
		"desc": "Perisai tak pernah habis, parry 3x lebih lebar, & regen HP pelan.",
		"desc_balanced": "Perisai tak pernah habis/pecah, jendela Blok Sempurna 3x lebih lebar, & regen +1,5 HP/dtk (3 dtk aman).",
		"desc_chaos": "Perisai tak pernah habis, SEMUA blok otomatis Blok Sempurna, & regen deras +5 HP/dtk nonstop!",
	},
	"sultan_arsenal": {
		"name": "Arsenal Sultan",
		"unlock": "all_done",
		"desc": "Cadangan peluru ∞ (tetap reload), damage +35%, uang x2, & toko -30%.",
		"desc_balanced": "Stok cadangan peluru ∞ (tetap wajib reload), damage senjata +35%, uang x2, & toko diskon 30%.",
		"desc_chaos": "Peluru ∞ TANPA perlu reload, damage senjata x2, uang x4, & semua toko diskon 50%!",
	},
	"baby_chick": {
		"name": "Pitik Ngebut",
		"unlock": "loyal",
		"desc": "Jadi anak ayam kuning mungil: hitbox kecil & lari x1,75 lebih cepat!",
		"desc_balanced": "Jadi anak ayam kuning mungil: hitbox mengecil (14x30), speed x1,75, & jeda dash 0,40 dtk!",
		"desc_chaos": "Anak ayam kuning super kilat: hitbox mengecil (14x30), speed x2,25, & jeda dash cuma 0,18 dtk!",
	},
}

# ---------- F6: Achievement ----------
# goal + stat = achievement berbasis penghitung (punya bar kemajuan). Selain itu dibuka oleh kejadian di kode.
# title = gelar di leaderboard, reward = teks hadiah yang ditampilkan.
const ACHIEVEMENTS := {
	"tutorial": {"name": "Langkah Pertama", "desc": "Selesaikan tutorial."},
	"first_boss": {"name": "Tumbang Juga", "desc": "Kalahkan Warden."},
	"boss_hunter": {"name": "Pemburu Boss", "desc": "Kalahkan 5 boss berbeda.", "goal": 5, "stat": "_bosses_beaten", "title": "Pemburu"},
	"conqueror": {"name": "Sang Penakluk", "desc": "Kalahkan 10 boss berbeda.", "goal": 10, "stat": "_bosses_beaten", "title": "Penakluk"},
	"clear_easy": {"name": "Tamat (Easy)", "desc": "Kalahkan Mbah Mulyono (boss final) di Easy."},
	"clear_normal": {"name": "Tamat (Normal)", "desc": "Kalahkan Mbah Mulyono (boss final) di Normal.", "reward": "Kostum Ayam Jagoan"},
	"clear_hard": {"name": "Tamat (Hardcore)", "desc": "Kalahkan Mbah Mulyono (boss final) di Hardcore.", "reward": "Kostum Ayam Emas", "title": "Legenda"},
	"endless_open": {"name": "Pintu Terbuka", "desc": "Buka Mode Endless (kalahkan boss wave 20)."},
	"untouchable": {"name": "Tak Tersentuh", "desc": "Kalahkan 1 boss tanpa kena hit.", "title": "Tak Tersentuh"},
	"dancer": {"name": "Penari", "desc": "Kalahkan 5 boss berbeda tanpa kena hit.", "goal": 5, "stat": "_nohit_bosses", "reward": "Kostum Ayam Bayangan"},
	"cold_hands": {"name": "Tangan Dingin", "desc": "10 blok sempurna dalam 1 wave."},
	"living_wall": {"name": "Dinding Hidup", "desc": "200 blok sempurna total.", "goal": 200, "stat": "perfect_blocks", "title": "Si Penangkis"},
	"headfirst": {"name": "Kepala Dulu", "desc": "500 headshot total.", "goal": 500, "stat": "headshots"},
	"one_bullet": {"name": "Satu Peluru", "desc": "Satu peluru sniper menembus 4 musuh sekaligus."},
	"wholesale": {"name": "Borongan", "desc": "Bunuh 6 musuh dengan 1 frag."},
	"silence": {"name": "Hening", "desc": "Kalahkan Duelist hanya dengan pisau dan blok."},
	"old_pistol": {"name": "Pistol Tua", "desc": "Kalahkan Warden hanya dengan handgun."},
	"pure": {"name": "Tanpa Bazoka", "desc": "Tamat (kalahkan boss final) tanpa sekali pun memakai bazoka.", "title": "Murni"},
	"fury_first": {"name": "Jangan Panggil Aku...", "desc": "Aktifkan Mode Murka pertama kali."},
	# Dihitung dari kill saat Murka aktif (bukan jumlah menyala: Murka bisa dinyala-matikan, jadi mudah di-spam).
	"fury_50": {"name": "Ayam Goreng Marah", "desc": "Bunuh 500 musuh saat Mode Murka aktif.", "goal": 500, "stat": "fury_kills", "reward": "Mutator Amarah Pendekar"},
	"unstoppable": {"name": "Tak Terbendung", "desc": "Perpanjang Mode Murka sampai batas maksimal."},
	"rich": {"name": "Orang Kaya Baru", "desc": "Kumpulkan total Rp 50 juta.", "goal": 50000, "stat": "money_earned"},
	"maxed": {"name": "Maksimal", "desc": "Upgrade satu senjata sampai semua level maksimal."},
	"loyal": {"name": "Pelanggan Setia", "desc": "Buka toko merchant 100 kali.", "goal": 100, "stat": "shop_opens", "reward": "Mutator Pitik Ngebut"},
	"dont_stare": {"name": "Jangan Menatapnya", "desc": "Beli bazoka pertama."},
	"misstep": {"name": "Salah Langkah", "desc": "Mati di wave 1."},
	"backfire": {"name": "Senjata Makan Tuan", "desc": "Mati oleh ledakan bloater."},
	"collector": {"name": "Kolektor", "desc": "Miliki 10 perk dalam 1 run."},
	"endless_30": {"name": "Bertahan", "desc": "Capai wave 30 di Endless."},
	"endless_60": {"name": "Tak Ada Habisnya", "desc": "Capai wave 60 di Endless.", "reward": "Mutator Bazoka Tak Terbatas"},
	"endless_100": {"name": "Abadi", "desc": "Capai wave 100 di Endless.", "reward": "Mutator Perisai Dewa"},
	"all_done": {"name": "Semua Terbuka", "desc": "Dapatkan semua achievement lain.", "reward": "Mutator Arsenal Sultan", "title": "Ayam Agung"},
}

# ---------- F7: Kostum (kosong = terbuka dari awal; "boss:<id>" = kalahkan boss; selain itu id achievement) ----------
const SKIN_UNLOCKS := {
	"chicken": "",
	"zoro": "boss:duelist",
	"leon": "boss:mirror",
	"jagoan": "clear_normal",
	"emas": "clear_hard",
	"bayangan": "dancer",
}
## Semua kostum kini memiliki sprite penuh sendiri di assets/visuals/player/skins/<id>/.
const SKIN_TINTS := {}

# ---------- F9: Endless ----------
const ENDLESS := {
	"start_money": 300,
	"all_enemies_from": 11,     # semua jenis kroco tersedia mulai wave ini
	"intermission": 8.0,        # jeda otomatis antar-wave (Spasi = langsung mulai)
	"unlock_boss_wave": 20,     # kampanye: kalahkan boss wave ini untuk membuka Endless
	"score_boss": 500,          # x nomor wave, tiap boss mati
	"score_wave": 50,           # x nomor wave, tiap wave selesai
}

# ---------- F14: Latihan Boss ----------
const PRACTICE := {
	"upgrade_share": 0.69,      # bagian semua upgrade yang dimiliki "rata-rata pemain" di wave 50
}   # item, amunisi, dan bar Murka selalu penuh (Progress.start_practice)

# ---------- F11: Hit-stop & gerak lambat ----------
const HIT_FX := {
	"boss_phase": 0.12,
	"boss_death": 0.20,
	"boss_death_slowmo": 0.35,
	"boss_death_slowmo_time": 1.2,
	"bazooka": 0.10,
	"shield_break": 0.08,
}

# ---------- F10: Area per Boss (5 wave/boss) + Pedesaan eksklusif Mbah Mulyono + Pasar Malam (Tutorial) ----------
const BOSS_AREAS := {
	"warden": "kota", "matron": "atap", "queen": "sarang", "colossus": "reruntuhan",
	"furnace": "pabrik", "duelist": "katedral", "primewarden": "benteng",
	"sovereign": "menara", "mirror": "lab", "architect": "markas", "mulyono": "pedesaan",
}
const AREAS := [
	{"id": "kota", "name": "Jalan Kota", "sky": Color("1a1f33"), "floor": Color("181b26"), "plat": Color("2a3142"), "accent": Color("ffb860"),
		"weathers": ["siang", "senja", "malam", "badai"]},
	{"id": "atap", "name": "Atap Gedung", "sky": Color("16223a"), "floor": Color("1e2430"), "plat": Color("34404e"), "accent": Color("6ee8ff"),
		"weathers": ["siang", "senja", "malam_hangat", "badai"]},
	{"id": "sarang", "name": "Sarang Gorong-Gorong", "sky": Color("14241a"), "floor": Color("1a221c"), "plat": Color("2c3c2e"), "accent": Color("8fd13a"),
		"weathers": ["mendung", "malam", "gerimis"]},
	{"id": "reruntuhan", "name": "Reruntuhan Tambang", "sky": Color("282018"), "floor": Color("241e18"), "plat": Color("483c30"), "accent": Color("e09a48"),
		"weathers": ["siang", "senja", "mendung"]},
	{"id": "pabrik", "name": "Pabrik Peleburan", "sky": Color("2a2420"), "floor": Color("22201c"), "plat": Color("3a3a3a"), "accent": Color("ffa030"),
		"weathers": ["senja", "mendung", "malam"]},
	{"id": "katedral", "name": "Katedral Gotik", "sky": Color("141022"), "floor": Color("1c1824"), "plat": Color("383044"), "accent": Color("d94a64"),
		"weathers": ["malam_hangat", "gerimis", "badai"]},
	{"id": "benteng", "name": "Benteng Penjara Elit", "sky": Color("1c1816"), "floor": Color("201e1c"), "plat": Color("463c2a"), "accent": Color("ffd36b"),
		"weathers": ["senja", "malam", "badai"]},
	{"id": "menara", "name": "Menara Observatorium", "sky": Color("0e1a32"), "floor": Color("182234"), "plat": Color("2d425c"), "accent": Color("5ce8ff"),
		"weathers": ["senja", "malam_hangat", "badai"]},
	{"id": "lab", "name": "Laboratorium Cermin", "sky": Color("18142e"), "floor": Color("1b1c2c"), "plat": Color("363858"), "accent": Color("b86bff"),
		"weathers": ["mendung", "malam_hangat", "gerimis"]},
	{"id": "markas", "name": "Markas Pusat", "sky": Color("200e14"), "floor": Color("1a1418"), "plat": Color("3a2228"), "accent": Color("ff3a4a"),
		"weathers": ["malam", "badai"]},
	{"id": "pedesaan", "name": "Pedesaan Mbah Mulyono", "sky": Color("243028"), "floor": Color("282218"), "plat": Color("544028"), "accent": Color("ffd36b"),
		"weathers": ["senja", "malam_hangat", "siang"]},
	{"id": "pasar", "name": "Pasar Malam", "sky": Color("2a1830"), "floor": Color("2a1f1a"), "plat": Color("4a3020"), "accent": Color("ff6a4a"),
		"weathers": ["senja", "malam_hangat", "gerimis"]},
]
# Siklus WAKTU berurutan realistis per wave: pagi -> siang -> sore -> malam -> pagi.
# ambient tidak pernah di bawah AMBIENT_FLOOR (0.60) agar gerak & tanda serangan selalu terbaca.
const TIME_ORDER := ["pagi", "siang", "sore", "malam"]
const TIME_OF_DAY := {
	"pagi":  {"name": "Pagi",  "ambient": Color(0.96, 0.94, 0.88), "lights": 0.12, "day": 0.82, "morning": 1.0, "dusk": 0.0},
	"siang": {"name": "Siang", "ambient": Color(1.00, 1.00, 1.00), "lights": 0.00, "day": 1.00, "morning": 0.0, "dusk": 0.0},
	"sore":  {"name": "Sore",  "ambient": Color(0.95, 0.82, 0.72), "lights": 0.45, "day": 0.45, "morning": 0.0, "dusk": 1.0},
	"malam": {"name": "Malam", "ambient": Color(0.72, 0.73, 0.85), "lights": 0.92, "day": 0.00, "morning": 0.0, "dusk": 0.0},
	# Alias kompatibilitas bila ada preset/save lama
	"senja": {"name": "Sore",  "ambient": Color(0.95, 0.82, 0.72), "lights": 0.45, "day": 0.45, "morning": 0.0, "dusk": 1.0},
}
# Siklus CUACA terpisah dari waktu: acak dengan durasi timer nyata (~2-3 menit) lintas wave!
const WEATHERS := {
	"cerah":   {"name": "Cerah",   "rain": 0.0,  "storm": false, "fog": 0.00, "ambient_mul": Color(1.00, 1.00, 1.00), "min_sec": 120.0, "max_sec": 180.0},
	"mendung": {"name": "Mendung", "rain": 0.0,  "storm": false, "fog": 0.55, "ambient_mul": Color(0.90, 0.92, 0.95), "min_sec": 75.0,  "max_sec": 120.0},
	"gerimis": {"name": "Gerimis", "rain": 0.48, "storm": false, "fog": 0.30, "ambient_mul": Color(0.92, 0.94, 0.98), "min_sec": 110.0, "max_sec": 160.0},
	"hujan":   {"name": "Hujan",   "rain": 0.90, "storm": false, "fog": 0.42, "ambient_mul": Color(0.88, 0.90, 0.96), "min_sec": 160.0, "max_sec": 200.0},
	"badai":   {"name": "Badai",   "rain": 1.00, "storm": true,  "fog": 0.55, "ambient_mul": Color(0.84, 0.86, 0.94), "min_sec": 135.0, "max_sec": 185.0},
}
const AMBIENT_FLOOR := 0.60

# Denah platform unik per map. Semua jarak naik <= 45px (lompatan ~65px) & celah Merchant sisi kanan (x=752..896, y>=232) selalu bebas!
const AREA_PLATFORMS := {
	"kota": [
		Rect2(60, 275, 120, 8), Rect2(156, 235, 120, 8), Rect2(252, 195, 120, 8),
		Rect2(540, 275, 200, 8), Rect2(580, 235, 120, 8),
		Rect2(908, 195, 120, 8), Rect2(1004, 235, 120, 8), Rect2(1100, 275, 120, 8),
	],
	"pasar": [
		Rect2(60, 275, 120, 8), Rect2(156, 235, 120, 8), Rect2(252, 195, 120, 8),
		Rect2(540, 275, 200, 8), Rect2(580, 235, 120, 8),
		Rect2(908, 195, 120, 8), Rect2(1004, 235, 120, 8), Rect2(1100, 275, 120, 8),
	],
	"atap": [
		Rect2(80, 275, 120, 8), Rect2(190, 235, 120, 8),
		Rect2(360, 275, 200, 8), Rect2(440, 235, 120, 8), Rect2(540, 195, 120, 8), Rect2(620, 235, 120, 8),
		Rect2(910, 235, 120, 8), Rect2(1020, 275, 120, 8),
	],
	"sarang": [
		Rect2(70, 275, 200, 8), Rect2(170, 235, 120, 8),
		Rect2(350, 275, 120, 8), Rect2(470, 235, 200, 8), Rect2(590, 195, 120, 8),
		Rect2(950, 235, 120, 8), Rect2(1020, 275, 200, 8),
	],
	"reruntuhan": [
		Rect2(60, 275, 120, 8), Rect2(130, 235, 120, 8), Rect2(210, 195, 120, 8),
		Rect2(380, 275, 200, 8), Rect2(560, 235, 120, 8),
		Rect2(910, 275, 200, 8), Rect2(960, 235, 120, 8), Rect2(1060, 195, 120, 8),
	],
	"pabrik": [
		Rect2(60, 275, 120, 8), Rect2(150, 235, 200, 8), Rect2(230, 195, 120, 8),
		Rect2(440, 275, 200, 8), Rect2(540, 235, 200, 8),
		Rect2(910, 235, 200, 8), Rect2(1080, 275, 120, 8),
	],
	"katedral": [
		Rect2(60, 275, 120, 8), Rect2(120, 235, 120, 8), Rect2(180, 195, 200, 8),
		Rect2(560, 275, 120, 8),
		Rect2(900, 195, 200, 8), Rect2(1020, 235, 120, 8), Rect2(1100, 275, 120, 8),
	],
	"benteng": [
		Rect2(80, 275, 120, 8), Rect2(140, 235, 120, 8), Rect2(220, 195, 120, 8),
		Rect2(440, 275, 120, 8), Rect2(520, 235, 120, 8), Rect2(560, 195, 180, 8),
		Rect2(960, 235, 120, 8), Rect2(1060, 275, 120, 8),
	],
	"menara": [
		Rect2(70, 275, 120, 8), Rect2(210, 235, 120, 8),
		Rect2(420, 275, 120, 8), Rect2(540, 235, 120, 8), Rect2(480, 195, 120, 8),
		Rect2(910, 275, 120, 8), Rect2(950, 235, 120, 8), Rect2(1080, 195, 120, 8),
	],
	"lab": [
		Rect2(80, 275, 120, 8), Rect2(210, 235, 120, 8), Rect2(240, 195, 120, 8),
		Rect2(540, 275, 200, 8),
		Rect2(920, 195, 120, 8), Rect2(950, 235, 120, 8), Rect2(1080, 275, 120, 8),
	],
	"markas": [
		Rect2(70, 275, 120, 8), Rect2(190, 235, 120, 8), Rect2(250, 195, 120, 8),
		Rect2(540, 275, 200, 8), Rect2(580, 195, 120, 8),
		Rect2(910, 195, 120, 8), Rect2(970, 235, 120, 8), Rect2(1090, 275, 120, 8),
	],
	"pedesaan": [
		Rect2(70, 275, 120, 8), Rect2(160, 235, 200, 8),
		Rect2(440, 275, 200, 8), Rect2(580, 235, 120, 8), Rect2(620, 195, 120, 8),
		Rect2(960, 235, 120, 8), Rect2(1090, 275, 120, 8),
	],
}

# Rintangan kecil khas tiap map (aktif hanya saat bertarung, mulai wave 11 / map boss 3 ke atas; wave 1-10 kosong).
const AREA_HAZARDS := {
	"sarang":     {"kind": "acid_drip",    "interval": 6.2, "warn": 1.2, "dmg": 6.0,  "count": 1, "burn": 3.5, "w": 54.0},
	"reruntuhan": {"kind": "rockfall",     "interval": 5.6, "warn": 1.1, "dmg": 9.0,  "count": 2},
	"pabrik":     {"kind": "fire_vent",    "interval": 5.4, "warn": 1.1, "dmg": 8.0,  "count": 2, "burn": 1.5, "w": 46.0},
	"katedral":   {"kind": "lightning",    "interval": 5.2, "warn": 1.2, "dmg": 11.0, "count": 1, "w": 32.0},
	"benteng":    {"kind": "searchlight",  "interval": 4.8, "warn": 1.0, "dmg": 11.0, "count": 1, "w": 40.0},
	"menara":     {"kind": "sec_laser",    "interval": 5.0, "warn": 1.2, "dmg": 12.0, "count": 1},
	"lab":        {"kind": "mirror_shard", "interval": 4.6, "warn": 1.1, "dmg": 10.0, "count": 2},
	"markas":     {"kind": "panel_shock",  "interval": 4.2, "warn": 1.0, "dmg": 12.0, "count": 2, "w": 48.0},
	"pedesaan":   {"kind": "coconut_drop", "interval": 4.6, "warn": 1.1, "dmg": 10.0, "count": 1, "burn": 2.2, "w": 44.0},
}
