# Prompt untuk Antigravity: tampilan final Mode Murka (ulti)

Salin seluruh isi di bawah garis ke Antigravity.

---

Kamu bekerja di proyek game Godot 4.7 (GDScript), arena shooter 2D pixel-art, resolusi dasar 640x360.
Tokoh utamanya seekor ayam pemarah bersenjata. Tugasmu: **mengganti tampilan sementara "Mode Murka"
(ulti) dengan sprite, animasi, dan efek final yang rapi**. Logika gameplay sudah jadi dan sudah dites,
jadi tugas ini murni visual/audio.

## Konsep Mode Murka
Saat bar Murka penuh, pemain menekan V. Ayam berubah jadi **"Ayam Perang"**: prajurit kuno yang ngamuk,
dengan cat perang merah di wajah dan badan, kulit/bulu memucat, rok kulit compang-camping, sabuk,
dan **dua pedang lebar melengkung yang terikat rantai ke pergelangan sayap**. Rantainya bisa memanjang
sampai ~130 px untuk menebas musuh jauh. Gayanya parodi lucu tapi tetap terlihat garang.

### Kontrol (semuanya ikut mouse)
Tebasan **mengikuti sudut mouse secara bebas (360°)**: kipas serangan selalu berpusat TEPAT di arah
kursor (diukur dari dada ayam). Mouse serong 30° kanan-atas = kipas menghadap 30° kanan-atas.

| Input | Serangan |
|---|---|
| Klik kiri (boleh ditahan) | **Tebas rantai**: kipas 120° tepat ke arah mouse (sudut bebas) |
| Klik kiri ke-3 beruntun (jeda < 0,6 dtk) | **Combo "DUAR!"**: dua pedang sekaligus, lebih panjang & lebar |
| Di udara: tahan S + klik kiri | **Hantam tanah** (menukik lalu menghantam lantai) |
| Klik kanan | **Tarik rantai** ke arah kursor (bebas sudut), menyeret 1 musuh non-boss |
| Klik kiri + kanan bersamaan | **Putaran 360°** |
| Shift (dash) | **Dash tebas** |
| V | Aktifkan Mode Murka |

**Penting (hak cipta):** desain harus ORISINAL. Jangan pakai nama, logo, atau dialog dari game lain
(misalnya "Kratos" / "God of War"), dan jangan menjiplak artwork karakter yang sudah ada. Arketipe
"prajurit kuno bertato merah + pedang berantai" boleh, tapi detail kostum, warna, dan siluet harus
desain sendiri dan konsisten dengan gaya ayam di game ini.

Satu-satunya dialog: saat aktivasi ayam berteriak **"Jangan... panggil aku... AYAM GORENG!"**.
Saat mode habis TIDAK ada dialog, hanya animasi kelelahan.

## File yang terlibat
- `scripts/player/fury.gd`: **LOGIKA, JANGAN DIUBAH** (state, timer, hitbox, damage, input).
  Baca saja untuk mengambil data animasi.
- `scripts/player/fury_visual.gd`: **tampilan sementara, GANTI TOTAL** (sekarang digambar dengan
  primitif `draw_line`/`draw_rect`). Boleh ditulis ulang, diganti `AnimatedSprite2D`, partikel, shader, dll.
- `scripts/player/player_visual.gd`: tubuh ayam. Saat Murka, `fury_on = true` menyembunyikan senjata api
  dan memberi tint merah (`modulate`). Ubah bagian `fury_on` / `fury_exhausted` di sini bila tubuh perlu
  sprite kostum sendiri (lihat `_pick_body_tex()` dan `SKIN_SETS`).
- `scripts/ui/hud_view.gd` → `_draw_fury()`: bar Murka di HUD (kiri atas, di bawah panel HP, Rect2(6,57,132,15)).
- `autoload/game_config.gd` → `FURY`: angka balance. **Jangan diubah**, kecuali `shout` (teks teriakan).
- Aset baru simpan di `assets/visuals/player/fury/` dan `assets/visuals/effects/fury/`.

## Data yang bisa dibaca dari `player.fury` (untuk menyetir animasi)
| Properti / fungsi | Arti |
|---|---|
| `state` | `"idle"`, `"activating"` (0,6 dtk ganti kostum, kebal), `"active"` (8 dtk +bonus kill, maks 12), `"exhausted"` (2 dtk) |
| `state_t` | detik berjalan di state sekarang |
| `ratio()` | isi bar 0..1 (saat aktif = sisa durasi) |
| `is_full()` | bar penuh dan siap dipakai |
| `wave_room()` | sisa isi yang masih bisa didapat wave ini (HUD menampilkannya sebagai bayangan di bar) |
| `slash_t`, `slash_side`, `slash_zone`, `slash_angle`, `slash_heavy` | tebasan rantai: waktu berjalan (`-1` = tidak; 0,22 dtk, combo berat 0,32 dtk); `slash_side` 1/-1 = pedang depan/belakang bergantian; `slash_angle` = sudut tengah kipas (radian, bebas, = arah mouse dari dada); `slash_pose` = pose tubuh 8 arah terdekat (`"right"`, `"up_right"`, `"up"`, `"up_left"`, `"left"`, `"down_left"`, `"down"`, `"down_right"`); `slash_zone` = arah kasar 4 arah; `slash_heavy` = tebasan ke-3 combo (dua pedang sekaligus) |
| `fury.get_script().sector_hits(...)`, `GameConfig.FURY.slash_reach/slash_arc` | area kena = kipas dari dada; jari-jari `slash_reach`, setengah sudut `slash_arc` (combo: `combo_reach/combo_arc`) |
| `combo_step` | tebasan ke berapa dalam combo (0..2) |
| `slamming`, `slam_t`, `slam_point` | hantam tanah: `slamming` = sedang meluncur turun; `slam_t` 0..0,35 dtk animasi dampak; `slam_point` = titik mendarat (dunia) |
| `dash_slash_t` | dash tebas: 0..0,25 dtk |
| `spin_t` | putaran 360°: 0..0,42 dtk, radius 105 px |
| `chain_t`, `chain_point` | tarik rantai: 0..0,3 dtk, `chain_point` = posisi dunia ujung rantai / musuh yang ditarik |
| `shout_t` | teriakan aktivasi: 0..2,2 dtk |
| sinyal `activated`, `ended` | untuk memicu efek sekali jalan / SFX |

Jangkauan visual pedang **harus sama dengan hitbox** di `GameConfig.FURY`:
- tebasan: **KIPAS PENUH 120° (±60° dari `slash_angle`), jari-jari 130 px, berpangkal di dada**. Semua
  yang ada di dalam kipas kena. **Ukurannya SAMA ke arah mana pun**: tebasan ke atas, bawah, atau serong
  harus terlihat sama besar dan sama kuat dengan tebasan ke samping.
- combo ke-3: kipas 140° (±70°), jari-jari 150 px
- **Efek sapuan harus PERSIS menutupi kipas itu**: tidak lebih besar (jangan ada lengkungan yang
  melewati 130 px) dan tidak lebih kecil. Pemain harus bisa membaca area kena dari efeknya.
- hantam tanah: 80 px ke kiri + 80 px ke kanan dari titik mendarat, tinggi 40 px
- dash tebas: dash 90 px, kena semua yang dilewati
- putaran: radius 105 px
- tarik rantai: garis 230 px ke arah kursor

## Yang harus dibuat
1. **Sprite tubuh kostum Ayam Perang** (gaya pixel art, ukuran kanvas sama dengan sprite ayam yang ada:
   42x48, kaki di tengah bawah; lihat `assets/visuals/player/chicken_*.png`): idle, run (4 frame),
   jump, fall, crouch, dash, hurt. Cat perang merah, bulu memucat, rok kulit, sabuk.
   Kalau skin manusia (`player_*.png`, 36x48) juga dipakai, buat versi kostumnya juga, atau beri tint
   + overlay cat perang saja.
2. **Animasi aktivasi (0,6 dtk)**: ayam membungkuk lalu meraung ke atas, kostum "muncul" dengan kilatan
   merah, pedang terbang ke sayap dengan rantai berdenting, gelombang kejut. Teriakan tampil sebagai
   balon teks yang bergetar (pakai font pixel yang cocok dengan HUD).
3. **Pose idle bersenjata**: dua pedang tergantung di rantai di kiri-kanan, sedikit berayun ikut gerakan.
   Kipas oranye transparan yang sekarang muncul saat menebas = area kena sebenarnya. Ganti dengan efek
   final yang lebih cantik, tapi bentuk dan ukurannya harus tetap sama.
4. **Tebasan rantai, sudut bebas** (klik kiri, bisa ditahan, bergantian pedang kiri/kanan).
   Dibagi dua lapis supaya akurat di sudut mana pun:
   - **Efek sapuan + rantai + pedang: diputar bebas ke `slash_angle`.** Rantai memanjang ke tepi kipas,
     pedang menyapu dari satu tepi kipas ke tepi lainnya (120°) pada jarak 130 px, meninggalkan jejak api
     berbentuk kipas, lalu ditarik kembali. Mouse selalu tepat di garis tengah sapuan.
   - **Pose tubuh: 8 arah (`slash_pose`)**: kanan, serong kanan-atas, atas, serong kiri-atas, kiri,
     serong kiri-bawah, bawah, serong kanan-bawah (kiri = kanan yang dicerminkan, jadi cukup 5 pose
     unik). Contoh: atas = ayam mendongak & sayap mengayun ke atas; bawah = membungkuk, menghunjam
     ke depan kaki; serong = di antaranya.
   Buat 2 varian per pose (pedang depan / belakang, ikut `slash_side`).
   **Combo ke-3** (`slash_heavy`, juga sudut bebas): kedua pedang menyapu bersilang (berlawanan arah) di kipas
   140° / 150 px, kilatan merah lebih tebal, layar bergetar, teks "DUAR!".
4b. **Hantam tanah** (di udara: tahan S + klik kiri; tanpa S, klik kiri di udara = tebas biasa ke arah mouse): ayam
   menukik lurus ke bawah dengan pedang di bawah kaki (garis kecepatan), lalu menghantam lantai:
   gelombang kejut 80 px ke kiri-kanan, debu, retakan, musuh terlempar ke atas.
4c. **Dash tebas** (Shift saat Murka): dash 90 px dengan dua pedang bersilang di depan, afterimage
   merah, kilatan sabetan pada tiap musuh yang dilewati.
5. **Putaran 360°** (klik kiri + kanan bersamaan): ayam berputar, dua pedang mengorbit, lingkaran api/debu, kamera bergetar.
6. **Tarik rantai** (klik kanan): satu pedang dilempar lurus ke kursor (sudut bebas); kalau kena, musuh terseret disertai teks
   "KEMARI!"; kalau meleset, rantai kembali.
7. **Aura saat aktif**: bara/api merah di belakang tubuh, partikel naik, vignette merah tipis di layar
   (opsional: shader distorsi panas). Mendekati habis (sisa < 2 dtk) aura berkedip sebagai peringatan.
8. **Kelelahan (2 dtk)**: kostum memudar kembali ke ayam biasa, napas terengah (uap), keringat,
   bahu turun. Tanpa dialog.
9. **HUD bar Murka**: ikon dua pedang bersilang pixel-art, bar membara saat penuh (berdenyut + tulisan
   tombol), menghitung mundur saat aktif, abu-abu saat lelah. Tetap tampilkan bayangan `wave_room()`.
   Jangan menabrak panel boss (mulai x=142, y=41).
10. **SFX** (opsional, lewat autoload `Sfx`): raungan aktivasi, denting rantai, desing tebasan, dentum
    putaran.

## Aturan
- Jangan ubah `fury.gd`, angka di `GameConfig.FURY`, hitbox, atau input. Kalau butuh data tambahan,
  tambahkan getter read-only saja.
- Pertahankan gaya pixel art yang tajam (filter nearest, tanpa anti-alias buram), palet gelap neo-noir
  game ini, dan outline gelap seperti sprite yang ada.
- Performa: musuh bisa 16+ sekaligus; partikel secukupnya.
- Setelah selesai, jalankan tes: `Godot --headless --path . --script res://tests/fury.gd`
  (juga `tests/smoke.gd`); semua harus PASS.
- Tes manual cepat: tekan F3 (dev panel) → mode develop → nyalakan "Murka tak terbatas", lalu tekan V
  di arena (V lagi = matikan). Mode tidak habis sendiri, jadi semua animasi bisa dicek dengan santai.
