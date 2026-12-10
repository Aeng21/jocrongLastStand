# Prompt untuk Antigravity: tampilan final fitur baru

File ini berisi prompt untuk merombak tampilan fitur-fitur di `plan.md`.
Logika dan gameplay sudah dikerjakan di Claude Code dengan tampilan sederhana (placeholder) dan sudah lulus tes.
Sekarang tinggal tampilannya yang dirombak di Antigravity.

**Cara pakai:**
1. Salin **"Blok umum"** di bawah, lalu tempel di awal setiap prompt.
2. Salin satu bagian **V-** (di dalam kotak kode), lalu tempel setelah blok umum.
3. Kerjakan **satu bagian per sesi** Antigravity. Setelah selesai, jalankan tes (lihat blok umum).
4. Setelah semua selesai (atau setelah beberapa bagian), kabari Claude Code supaya perubahan Antigravity dicek
   (`git diff`) dan semua tes dijalankan ulang.

Status: ✅ prompt siap dipakai · 🎨 sudah dirombak di Antigravity

| No | Bagian tampilan | Fitur di plan.md | Status |
|---|---|---|---|
| V1 | Layar Profil, nama profil di menu | F1 | ✅ |
| V2 | Halaman Statistik, layar Game Over, ringkasan boss kalah | F2, F13 | ✅ |
| V3 | Layar Leaderboard | F3 | ✅ |
| V4 | Kartu perk, ikon 16 perk, ikon perk di HUD | F4 | ✅ |
| V5 | Bazoka: di tangan, mode bidik, roket, ledakan, ikon HUD, baris toko | F5 | ✅ |
| V6 | Toast achievement, halaman Achievement, 32 ikon | F6 | ✅ |
| V7 | Menu Lemari + 4 kostum baru | F7 | ✅ |
| V8 | Kotak instruksi tutorial, boneka latihan | F8 | ✅ |
| V9 | HUD Endless, halaman Endless | F9 | ✅ |
| V10 | 5 area (latar, tile, properti) + langit siang/senja/malam | F10 | ✅ |
| V11 | Efek boss ganti fase & boss mati | F11 | ✅ |
| V12 | Halaman Latihan Boss + layar hasil | F14 | ✅ |
| V13 | Mutator di layar Game Baru | F6 | ✅ |

**Urutan yang disarankan:** V10 (paling besar, paling terlihat) → V5 → V4 → V7 → V2/V3/V6/V12 (UI menu) → sisanya.

---

## Blok umum (tempel di awal setiap prompt)

```
Kamu bekerja di proyek game Godot 4.7 (GDScript), arena shooter 2D pixel-art, resolusi dasar 640x360.
Tokoh utamanya seekor ayam pemarah bersenjata yang melawan polisi dan boss. Humornya parodi Indonesia
(contoh nama kesulitan: "Lemah, Miskin, Busung Lapar" / "Masuk Angin, Pegal Linu, Nyeri Otot" /
"Syulit, Susah, Ripuh"). Uang memakai Rupiah.

Tugasmu MURNI TAMPILAN: mengganti tampilan sementara (placeholder) dengan gambar, animasi, dan UI final
yang rapi. Logika gameplay sudah jadi dan sudah dites.

Aturan:
- JANGAN mengubah file logika yang disebut "jangan diubah" di bawah. Ubah hanya file tampilan yang disebut,
  dan tambahkan aset baru.
- JANGAN mengubah angka di autoload/game_config.gd (kecuali yang disebut boleh).
- JANGAN mengganti nama node/tombol yang disebut "nama tetap" (dipakai tes otomatis).
- Gaya visual harus konsisten dengan aset yang sudah ada di assets/visuals/ (pixel-art, outline gelap 1px,
  palet gelap neo-noir dengan aksen emas #ffd36b dan merah #e6424c). UI memakai helper scripts/ui/ui_util.gd.
- Desain harus ORISINAL: jangan menjiplak karakter, logo, atau artwork dari game/film lain.
- Tanda serangan musuh (pink = bisa diblok, oranye = blok berat, merah = wajib dihindari) harus tetap
  jelas terlihat di semua latar dan waktu (siang/malam).
- Teks tombol kontrol diambil dari Settings.action_text("<aksi>"), jangan ditulis tetap.
- Setelah selesai, jalankan tes headless dan pastikan setiap tes mencetak "gagal = 0":
  <godot> --headless --path . --script res://tests/smoke.gd
  <godot> --headless --path . --script res://tests/features.gd
  <godot> --headless --path . --script res://tests/ui_test.gd
  (<godot> = path ke Godot 4.7 di komputer ini.)
```

---

## V1 — Layar Profil

```
TUGAS: rombak tampilan halaman PROFIL PEMAIN di menu utama dan label nama profil.

Konsep: beberapa orang bisa main di PC yang sama, tiap orang punya profil (maks 8). Profil berisi
checkpoint, statistik, achievement, kostum. Saat pertama kali main, pemain wajib membuat profil.

File tampilan (boleh diubah):
- scripts/ui/main_menu.gd → fungsi _build_profiles_page(), _ask_delete_profile(), _refresh_profile_label().
  Sekarang: daftar tombol teks + LineEdit + tombol. Buat jadi daftar "kartu profil" (nama, potret kostum
  yang dipakai, wave checkpoint, jumlah achievement), form buat/ganti nama yang rapi, dan dialog hapus.
- Label "PROFIL: NAMA" di kiri atas layar judul (_profile_label).

Data (baca saja, jangan ubah logikanya):
- Profiles.profiles (Array [{id, name, created}]), Profiles.active_id, Profiles.active_name()
- Profiles.peek(id) → data profil (achievements, skin, wave_best), Profiles.peek_campaign_wave(id)
- Profiles.create(nama), rename(id, nama), delete(id), select(id), name_error(nama, ignore_id)
- Potret kostum: UI.SKIN_PORTRAITS (scripts/ui/ui_util.gd)

Nama tetap: node "ProfileName" (LineEdit), "DeleteConfirmName" (LineEdit), "Profile_<id>" (tombol pilih),
node dialog "Confirm" dengan tombol "Yes"/"No".
Aturan tetap: hapus profil wajib mengetik ulang namanya; belum ada profil = tidak bisa keluar halaman ini.
```

## V2 — Statistik, Game Over, ringkasan boss

```
TUGAS: rombak tampilan halaman STATISTIK, layar GAME OVER / akhir run, dan ringkasan saat boss dikalahkan.

File tampilan (boleh diubah):
- scripts/ui/menu_pages.gd → build_stats(): 3 tab (Umum, Tempur, Boss). Sekarang tabel teks.
  Buat lebih visual: ikon tiap baris, bar per boss (coba/kalah/menang), ikon centang "tanpa hit".
- scripts/ui/game_over.gd → _build_campaign(), _build_endless(), _build_practice(): judul besar,
  ringkasan run (waktu, kill, lanjut), "REKOR BARU!" yang mencolok, petunjuk boss, tombol.
- scripts/arena/arena.gd → _on_boss_defeated(): sekarang hanya hud.show_message(...). Boleh diganti panel
  kecil animasi "BOSS DIKALAHKAN" (nama boss, waktu, kena hit, REKOR) selama ±3 detik.

Data: Profiles.data.stats (play_time, kills, kills_by{}, headshots, blocks, perfect_blocks, ...),
Profiles.data.bosses[id] {attempts, losses, wins, best_time, nohit, bazooka_skips},
Progress.run {time, kills, continues, bazookas, deaths}, GameConfig.BOSS_NAMES.
Nama tetap: tombol "RetryBoss" di Game Over; node GameOver bernama "GameOver".
```

## V3 — Leaderboard

```
TUGAS: rombak tampilan halaman LEADERBOARD (lokal, semua profil di PC ini).

File tampilan: scripts/ui/menu_pages.gd → build_leaderboard().
Sekarang: tab teks (Kampanye/Endless/Waktu Boss), tombol kesulitan, daftar baris teks.
Buat: tab yang jelas, podium/medali untuk peringkat 1-3, baris profil aktif disorot, gelar ditampilkan
sebagai lencana kecil di samping nama, pemilih boss dengan potret boss.

Data: Leaderboard.top(board) → [{profile, name, title, value, continues, time, wave, difficulty, date}].
Nama papan: "campaign_<easy|normal|hard>", "endless_<diff>", "boss_<id>_<diff>" (value = detik, kecil = baik).
```

## V4 — Kartu & ikon perk

```
TUGAS: buat kartu perk dan 16 ikon perk, ganti tampilan layar pilih perk dan ikon perk di HUD.

Konsep: setelah tiap boss pemain memilih 1 dari 3 kartu perk (efek pasif sampai run selesai).
Daftar perk + deskripsi: GameConfig.PERKS (autoload/game_config.gd), 16 id: parry_reload, riposte,
vampire_knife, ember_dash, quick_hands, deep_pockets, fury_stack, fury_long, demolition, eagle_eye,
steel_shield, second_wind, scavenger, discount, executioner, swift_dash.

File tampilan (boleh diubah):
- scripts/ui/perk_select.gd: sekarang 3 Button teks. Buat 3 kartu bergambar (ikon besar, nama, deskripsi),
  animasi masuk dan efek saat dipilih. Kontrol: mouse + A/D + Spasi/Enter.
- scripts/ui/hud_view.gd → _draw_extras(): ikon perk kecil (13x13) di bawah panel HP. Ganti huruf awal
  dengan ikon asli.
- Aset baru: assets/visuals/ui/perks/<id>.png (32x32 untuk kartu, boleh diperkecil untuk HUD).
Nama tetap: tombol kartu "Perk_<id>"; sinyal chosen; fungsi _pick(id) (jangan ubah isinya).
Opsional: efek visual "Dash Membara" di scripts/effects/ember_trail.gd → _draw() (api pixel-art).
```

## V5 — Bazoka

```
TUGAS: desain bazoka dan semua tampilannya.

Konsep: barang sekali pakai, sangat mahal. Kena langsung = musuh apa pun mati seketika, termasuk boss
(kecuali boss terakhir: 1 fase hancur). Dulu "cuma pajangan" di rak merchant; setelah boss kedua merchant
akhirnya menjualnya. Gaya: bazoka militer hijau tua yang terlalu besar untuk seekor ayam (lucu tapi garang).

File tampilan (boleh diubah):
- scripts/player/bazooka_visual.gd: sekarang garis-garis. Buat sprite bazoka di pundak/sayap ayam,
  animasi angkat (0,6 dtk = aim_ratio 0..1), indikator "SIAP", garis bidik, asap saat menembak.
- scripts/projectiles/rocket.gd → _draw(): sprite roket + jejak asap/api. explode(): boleh menambah efek
  ledakan besar yang lebih bagus (jangan ubah logika damage).
- scripts/ui/hud_view.gd → _draw_extras(): kotak "BAZOKA x1 [G]" → ikon bazoka.
- scripts/ui/shop.gd: baris "BAZOKA (dulu pajangan)" boleh diberi ikon/gambar.
- scripts/arena/merchant.gd → _draw_display_bazooka(): bazoka pajangan di rak (samakan desainnya).
- Aset baru: assets/visuals/weapons/bazooka.png, rocket.png, efek di assets/visuals/effects/bazooka/.
Data: player.bazooka.aiming, .aim_ratio(), .ready_to_fire(), player.aim_angle, Progress.bazooka,
Progress.bazooka_unlimited().
Logika (JANGAN diubah): scripts/player/bazooka.gd, bagian logika rocket.gd (explode/direct_hit/kill).
```

## V6 — Achievement

```
TUGAS: buat 32 ikon achievement, rombak toast dan halaman Achievement.

Data: GameConfig.ACHIEVEMENTS (id → name, desc, goal/stat, reward, title), Profiles.has_achievement(id),
Stats.achievement_progress(id) → [rasio 0..1, teks "37/100"].
File tampilan:
- scripts/ui/achievement_toast.gd: kotak toast pojok kanan atas (antre). Buat animasi geser masuk, ikon,
  kilau. Juga dipakai show_text() untuk "Kostum X terbuka" dll.
- scripts/ui/menu_pages.gd → build_achievements(): sekarang daftar teks "[x] nama — desc". Buat grid ikon
  (terkunci = siluet abu-abu), bar kemajuan, label hadiah/gelar, tombol pilih gelar.
- Aset baru: assets/visuals/ui/achievements/<id>.png (24x24).
```

## V7 — Lemari & kostum baru

```
TUGAS: rombak menu Lemari dan buat sprite 4 kostum baru.

Kostum (Settings.SKINS): chicken (Standar), zoro (Joroh), leon (Leyon), jagoan (Ayam Jagoan),
emas (Ayam Emas), bayangan (Ayam Bayangan), bara (Ayam Bara). Syarat buka: GameConfig.SKIN_UNLOCKS.
Sekarang 4 kostum baru hanya ayam Standar yang diwarnai ulang (GameConfig.SKIN_TINTS + player_visual.gd).

Yang dibuat:
- Sprite lengkap tiap kostum baru, struktur sama dengan "chicken" di SKIN_SETS
  (scripts/player/player_visual.gd): idle, run_0..3, jump, fall, crouch, dash, hurt, ko, dead, wing, portrait.
  Simpan di assets/visuals/player/skins/<id>/. Lalu arahkan entri SKIN_SETS["<id>"] ke file baru dan
  hapus id itu dari GameConfig.SKIN_TINTS (warna ulang tidak dipakai lagi). Tambah potret di
  UI.SKIN_PORTRAITS (scripts/ui/ui_util.gd).
  Ide: Ayam Jagoan = ayam jago kampung berbulu cokelat-hijau mengilap; Ayam Emas = berlapis emas berkilau;
  Ayam Bayangan = ninja gelap dengan syal ungu; Ayam Bara = bulu menyala seperti bara api.
- scripts/ui/main_menu.gd → _build_wardrobe_page(): sekarang daftar tombol teks. Buat galeri kartu dengan
  pratinjau animasi idle, kostum terkunci = siluet + syaratnya.
Nama tetap: tombol "Skin_<id>". JANGAN ubah logika kunci (Settings.set_player_skin / skin_unlocked).
```

## V8 — Tutorial

```
TUGAS: rombak kotak instruksi tutorial dan boneka latihan.

File tampilan: scripts/arena/tutorial.gd → _build_ui() dan _refresh(): kotak instruksi di atas layar
("TUTORIAL 3/14 — judul", teks, daftar sasaran [x]/[ ] dengan hitungan). Buat panel yang rapi dengan
ikon tombol keyboard/mouse (gambar tombol, isi teks dari Settings.action_text), animasi centang saat
sasaran tercapai, dan transisi antar-langkah.
Boneka latihan: musuh dengan is_dummy = true. Penanda boneka digambar di
scripts/components/enemy_visuals.gd → draw_dummy_marker(); boleh dibuat seperti orang-orangan sawah/target.
JANGAN ubah: steps() (isi & sasaran), _on_event, _check_done, finish(), _setup_* (logika).
```

## V9 — Endless

```
TUGAS: rombak tampilan khusus Mode Endless.

File tampilan:
- scripts/ui/hud_view.gd → _draw_extras(): panel "SKOR" (kanan atas) dan teks "Wave berikutnya dalam N".
  Buat panel skor yang hidup (angka berdenyut saat bertambah) dan hitung mundur yang jelas.
- scripts/ui/main_menu.gd → _build_endless_page(): halaman Endless (terkunci / lanjutkan run / run baru per
  kesulitan / rekor pribadi). Buat lebih menarik, mis. gembok besar saat terkunci.
Data: Progress.endless_score, waves.endless_countdown(), Profiles.endless_unlocked(),
Progress.endless_save_info(). Nama tetap: tombol "Endless_<diff>", tombol menu "EndlessButton".
```

## V10 — Area & waktu (paling besar)

```
TUGAS: gambar 5 area dan suasana siang/senja/malam/badai.

Konsep: arena berganti tiap 10 wave (2 boss), denah SAMA PERSIS (lantai y=320, platform di arena.gd
PLATFORMS) karena serangan boss bergantung pada platform. Di dalam satu area waktunya berjalan:
wave ke-1..3 siang, 4..5 senja, 6..8 malam (gerimis), 9..10 malam badai (hujan + petir).
Area (GameConfig.AREAS): kota "Jalan Kota" (yang sekarang), pasar "Pasar Malam" (tenda, lampion, gerobak),
pabrik "Kawasan Pabrik" (cerobong, pipa uap, kontainer), atap "Atap Gedung" (papan reklame, antena,
lampu kota jauh), markas "Markas Pusat" (logam, monitor, lampu sirene merah). Nuansa Indonesia boleh.

File tampilan (boleh diubah):
- scripts/arena/area_props.gd: sekarang kotak & lingkaran placeholder per area. Ganti dengan sprite properti.
  Wajib tetap menggambar platform di ATAS properti (bagian akhir _draw) supaya platform selalu terlihat.
- scripts/arena/backdrop_layer.gd: latar parallax (sky, far_skyline, mid_city, near_city). Sekarang latar
  kota malam + overlay warna (_draw_area_time_overlay). Buat latar per area & per waktu (pakai area_id dan
  day_k 0..1 yang sudah diisi).
- scripts/arena/arena.gd → _draw(): lantai/lampu/properti Jalan Kota (hanya area "kota").
- Aset baru: assets/visuals/env/<area>/ (2-3 lapis latar, tile lantai, tile platform, 3-5 properti).
Data: AreaProfile (scripts/arena/area_profile.gd): area(n), time_id(n), day_factor(n), display_wave(waves);
arena.area_id; atmosphere.apply_time(...) mengatur ambient, lampu, hujan, petir.
Aturan WAJIB: ambient tidak boleh lebih gelap dari GameConfig.AMBIENT_FLOOR (0,60); tanda serangan
pink/oranye/merah harus tetap jelas di semua area & waktu. Boleh mengubah warna di GameConfig.AREAS
dan GameConfig.TIME_OF_DAY (bukan angka gameplay).
Tes khusus: tests/features.gd bagian "area & waktu".
```

## V11 — Efek boss

```
TUGAS: perindah efek saat boss ganti fase dan saat boss mati.

Logika sudah ada (JANGAN ubah durasi di GameConfig.HIT_FX): hit-stop 0,12 dtk saat ganti fase,
hit-stop 0,20 dtk + gerak lambat x0,35 selama 1,2 dtk saat boss mati (autoload/fx.gd → boss_death_fx()).
Yang boleh ditambah: efek visual di boss.gd → _enter_phase() (gelombang kejut, teks "FASE 2" yang besar),
dan di Fx.boss_death_fx() (ledakan berantai, uang berhamburan, kilatan). Hormati Settings.hit_fx
(pemain bisa mematikan hit-stop & gerak lambat).
```

## V12 — Latihan Boss

```
TUGAS: rombak halaman Latihan Boss dan layar hasilnya.

File tampilan:
- scripts/ui/main_menu.gd → _build_practice_page(): sekarang grid tombol teks. Buat galeri potret boss
  (terkunci = siluet "???"), waktu terbaik di bawah tiap potret, pemilih kesulitan.
- scripts/ui/game_over.gd → _build_practice(): layar MENANG/KALAH latihan (waktu, kena hit, rekor).
Data: Profiles.boss_defeated(id), Profiles.boss_record(id).best_time, GameConfig.BOSS_ORDER / BOSS_NAMES.
Nama tetap: tombol "Practice_<id>".
```

## V13 — Mutator

```
TUGAS: rombak pilihan mutator di halaman Game Baru.

Konsep: mutator = aturan opsional yang dicentang sebelum Game Baru (hadiah achievement). Run bermutator
diberi tanda ★ dan tidak masuk leaderboard. Daftar: GameConfig.MUTATORS (bazooka_unlimited, knife_only,
glass, big_chicken). Terbuka bila Stats.mutator_unlocked(id).
File tampilan: scripts/ui/main_menu.gd → _build_difficulty_page() (bagian MUTATOR): sekarang tombol teks
"[x] nama — desc". Buat toggle bergambar dengan ikon tiap mutator dan tanda ★.
Nama tetap: tombol "Mut_<id>"; halaman kesulitan harus tetap punya tepat 4 tombol bila belum ada mutator
yang terbuka (3 kesulitan + Kembali).
```
