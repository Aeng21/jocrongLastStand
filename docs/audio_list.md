# Daftar audio (F12)

Game sudah siap memakai file audio asli. **Cukup taruh file dengan nama yang benar**, tidak perlu
mengubah kode. Selama file belum ada, game memakai suara sintetis lama (efek) atau lagu cadangan (musik).
Cek hasilnya di **Pengaturan → Pengaturan suara → uji suara**: tanda `(file)` berarti file asli sudah terpakai.

Format: `.ogg` (disarankan), `.wav`, atau `.mp3`. Setiap file yang dipakai wajib dicatat di `CREDITS.md`.

## Efek suara → `assets/audio/sfx/<id>.ogg`

| Prioritas | id | Kapan terdengar |
|---|---|---|
| 1 | shot_handgun, shot_tmp, shot_shotgun, shot_sniper | tembakan tiap senjata |
| 1 | hit, headshot | peluru kena musuh / kena kepala |
| 1 | parry | blok sempurna |
| 1 | hurt | pemain terluka |
| 2 | reload, reload_step, reload_rack | mulai reload, tiap peluru masuk, kokang |
| 2 | block, shield_break | blok biasa, perisai pecah |
| 2 | enemy_death | musuh mati |
| 2 | coin, ammo_pickup, pickup | ambil uang, amunisi, item |
| 2 | explosion | ledakan frag / bloater |
| 3 | bazooka_launch, bazooka_explode | bazoka |
| 3 | flash, throw | granat flash, lempar granat |
| 3 | ui_click, ui_hover, ui_back | tombol menu |
| 3 | achievement, perk_pick | toast achievement, kartu perk dipilih |
| 4 | roar, boss_phase, boss_death | boss muncul, ganti fase, mati |
| 4 | fury_roar, fury_slash, fury_heavy, fury_spin, fury_slam, fury_chain | Mode Murka |
| 4 | jump, dash, switch, empty, wave, enemy_shot | lain-lain |
| 4 | thunder_near, thunder_far, merchant_talk, merchant_greet, shutter_open, shutter_close | suasana |

## Musik → `assets/audio/music/`

| File | Dipakai saat | Cadangan bila belum ada |
|---|---|---|
| boss.ogg | boss muncul | fight_game.mp3 |
| boss_final.ogg | The Architect (boss terakhir) | boss.ogg |
| tutorial.ogg | tutorial | backsound_menu.mp3 |
| endless.ogg | Mode Endless | fight_game.mp3 |
| victory_jingle.ogg | boss dikalahkan (sekali putar) | tidak ada |
| gameover_jingle.ogg | pemain mati (sekali putar) | tidak ada |

## Sumber yang lisensinya aman untuk game
- **Kenney.nl** (CC0, tanpa atribusi): Impact Sounds, Interface Sounds, Sci-Fi Sounds.
- **OpenGameArt.org** dengan filter CC0.
- **Pixabay** (SFX & musik; bebas dipakai di game tanpa atribusi, tidak boleh dijual ulang sebagai file lepas).
- Musik CC-BY (mis. incompetech) hanya bila perlu, dengan kredit di `CREDITS.md`.
