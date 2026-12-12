# Prompt Antigravity: visual boss final "Mbah Mulyono"

Salin satu bagian per sesi ke Antigravity. Kerjakan berurutan (1 → 5). Semua bagian memakai konteks di
bawah ini, jadi tempel juga bagian **Konteks** di awal tiap sesi.

---

## Konteks (tempel di awal setiap sesi)

```
Project: game Godot 4.7 (GDScript) "Jocrong - Last Stand", aksi 2D pixel-art.
Baca CLAUDE.md di root dulu. Aturan penting:
- JANGAN ubah gameplay: timing, damage, hitbox, state, angka di autoload/game_config.gd. Tugasmu hanya VISUAL.
- Tidak boleh ada penanda serangan di UI (tulisan/ikon di atas kepala). Keterbacaan serangan datang dari
  POSE: tarik (ancang-ancang) -> diam di puncak -> lepas.
- Pertahankan akhir baris file (sebagian CRLF). Jangan sentuh bos.txt dan folder docs/.
- Setelah selesai, jalankan test headless dan pastikan "gagal = 0":
  /d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/final_boss.gd
  (juga tests/attack_read.gd dan tests/bosses.gd)

Boss: "Mbah Mulyono", boss final (komedi). Kakek tua bungkuk, rambut & kumis putih, PECI PUTIH, KAOS PUTIH,
SARUNG kotak-kotak biru tua, sandal jepit, kacamata, membawa TONGKAT kayu. Jalannya pelan, tapi sakti dan OP.
Komedinya dari tingkah kakek (encok, ngeteh, naik ontel, ketiduran), BUKAN dari agama:
jangan pakai benda/bacaan ibadah sebagai serangan atau lelucon.
Kode boss: scripts/enemies/mulyono_boss.gd (gambar sementara di _draw_sprite(), pakai kotak-kotak).
Gaya visual harus cocok dengan sprite boss lain di assets/visuals/enemies/ (pixel art, kontur gelap 1px,
mis. duelist.png 50x54).
```

---

## 1. Sprite pose kakek

```
Buat sprite pixel-art Mbah Mulyono per POSE, satu PNG per pose, di folder:
  assets/visuals/enemies/mulyono/<pose>.png
PENTING: JANGAN buat file assets/visuals/enemies/mulyono.png (satu file). Kalau file itu ada,
EnemyVisuals.draw_enemy() mengambil alih dan semua pose khusus hilang.

Ukuran kanvas sama untuk semua pose: 64x64, kaki di baris bawah, badan di tengah, MENGHADAP KANAN
(game membalik sendiri saat menghadap kiri). Badan berdiri kira-kira 26x54 px.

Daftar pose (nama file -> kapan dipakai di kode):
- idle.png, walk1.png, walk2.png      : diam / berjalan bungkuk (fase 1-3)
- windup_high.png                     : combo tongkat dari ATAS: tongkat diangkat tinggi ke belakang
- windup_low.png                      : combo dari BAWAH: merunduk, tongkat rendah ke belakang
- windup_final.png                    : tebasan PENUTUP: berdiri tinggi, tongkat ditarik sangat jauh (paling dramatis)
- windup_thrust.png                   : tusukan tongkat: tongkat ditarik lurus ke belakang
- strike.png                          : tongkat terjulur ke depan (setelah memukul)
- sandal.png                          : ancang-ancang "Sandal Kilat": memegang sandal jepit MERAH, merunduk siap melesat
- dash.png                            : sedang melesat (badan condong, garis gerak)
- ontel_windup.png, ontel_ride.png    : naik sepeda ontel (ancang-ancang mengayuh / melaju)
- stomp.png                           : satu kaki diangkat tinggi (hentakan kaki)
- swipe.png                           : sabetan tongkat menyamping
- tea.png                             : duduk santai NGETEH, gelas di tangan, uap (ini celah serangan, harus jelas santai)
- bundle.png                          : memegang buntelan daun terbakar (sebelum melempar / bakar sampah)
- encok.png                           : memegangi pinggang kesakitan, badan bengkok (saat terhuyung)
- sit_carpet.png                      : duduk bersila di atas SARUNG yang jadi karpet terbang (fase 4-5)
- dive.png                            : menukik dari udara, tendangan sandal ke depan
- laser.png                           : kacamata berpendar merah (sebelum sorot laser)
- sleep.png                           : KALAH: tidur telentang di lantai, "Zzz" (kanvas boleh lebih lebar, 80x40)

Lalu ubah HANYA bagian gambar di scripts/enemies/mulyono_boss.gd (_draw_sprite dan helper gambarnya):
- Pilih pose dari state yang sudah ada di kode (lihat logika _draw_sprite sekarang: state "windup" +
  attack_kind / combo_variant(), "charge", "tea", "dashthrust", "dive", stagger_left > 0, flying, dead).
- Untuk ancang-ancang, pakai EnemyVisuals.windup_progress(self) (0..1) untuk sedikit menggeser/
  memiringkan pose (tarik pelan lalu DIAM di puncak). Jangan ubah timing.
- _draw_sprite() dipanggil 4x dengan _outline = true untuk kontur: saat _outline true gambar teksturnya
  dengan warna gelap (modulate Color(0.03,0.03,0.06)), lalu normal. Pakai _col() untuk warna.
- Titik encok fase 5 (WEAK_SPOTS, kotak bersinar) tetap digambar di atas sprite pada posisi yang sama.
```

---

## 2. Efek serangan & proyektil

```
Ganti visual proyektil & bahaya Mbah Mulyono (logika/hitbox JANGAN diubah):
- Kelapa (fase 4 "bombrun"): sekarang proyektil kind "bomb" dengan tint coklat di
  mulyono_boss.gd _do_bombrun(). Buat tampilan buah kelapa (bulat coklat berserabut).
- Batu akik (serangan "ring"): proyektil kind "orb", bisa diblok. Buat tampilan batu akik
  berkilau (hijau/merah delima) yang tetap terlihat jelas.
- Buntelan daun terbakar (serangan "ball", kind "lob"): buntelan daun kering berasap.
- Durian (serangan "amuk", hazards.add_rain): buah durian berduri jatuh dari langit.
- Sorot kacamata (hazards.add_laser): sinar dari arah kacamata.
Cara aman: tambahkan variabel visual (mis. "skin") di scripts/projectiles/enemy_projectile.gd dan
cabang gambar baru di _draw(), lalu set dari mulyono_boss.gd. Untuk hujan & laser di
scripts/arena/hazards.gd, tambahkan parameter visual opsional TANPA mengubah perilaku boss lain.
Simpan gambar di assets/visuals/projectiles/mulyono/ (pixel art, kecil: 10-16 px).
```

---

## 3. Potret boss (menu Latihan Boss & layar kalah)

```
Buat potret pixel-art Mbah Mulyono 81x81 px di:
  assets/visuals/ui/boss_portraits/mulyono.png
Wajah & bahu kakek, peci putih, kacamata, senyum licik tapi lucu. Gaya sama dengan potret lain di folder itu
(mis. duelist.png). Kode sudah otomatis memakai file ini (scripts/ui/ui_util.gd boss_portrait_tex).
```

---

## 4. Layar TAMAT

```
Layar tamat ada di scripts/ui/ending_screen.gd (sekarang hanya teks "TAMAT" + 2 tombol).
Buat ilustrasi pixel art 320x180 di assets/visuals/ui/ending_tamat.png: Mbah Mulyono ketiduran
di kursi/teras dengan gelas teh, ayam Jocrong berdiri capek tapi menang di sebelahnya.
Tambahkan TextureRect ilustrasi di atas judul "TAMAT" (texture_filter NEAREST). Jangan ubah fungsi
tombol "Lanjut Main" dan "Ke Menu".
```

---

## 5. (Opsional) Ikon achievement Tamat

```
Achievement clear_easy / clear_normal / clear_hard sekarang berarti "kalahkan Mbah Mulyono".
Kalau mau, buat ulang ikonnya (32x32) di assets/visuals/ui/achievements/clear_*.png dengan motif
peci putih + mahkota, dengan warna perunggu/perak/emas sesuai tingkat kesulitan.
```
