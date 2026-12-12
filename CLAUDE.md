# Jocrong - Last Stand: panduan untuk Claude

Game aksi/survival 2D berbasis wave di Godot 4.7 (GDScript). Pemilik project orang Indonesia,
ngobrol santai (memanggil Claude "pak"). Balas dalam bahasa Indonesia yang sederhana.

## Filosofi desain: game ini SUSAH, dan memang sengaja
- Pemain wajar mati berkali-kali. Pemain diharapkan belajar dari kematian: hafal pola serangan,
  kuasai dash, perisai, blok sempurna, Guard boss, dan lain-lain.
- Jangan membuat game lebih mudah (mengurangi damage, menambah HP pemain, menambah penanda, dll.)
  kalau tidak diminta. Kalau menurutmu ada yang terlalu susah, jelaskan dulu dan beri usulan.
  Jangan langsung diubah.
- "Susah" harus tetap ADIL. Setiap serangan harus bisa dibaca dan direaksi. Kematian harus terasa
  karena salah pemain, bukan karena game curang. Contoh yang tidak adil: aba-aba lebih pendek dari
  refleks manusia (~0,2 dtk), atau serangan yang terlihat kena tapi tidak sampai.
- Tidak ada penanda serangan di UI (warna pink/oranye/merah di atas kepala, tulisan "SEKARANG!").
  Keterbacaan datang dari animasi (tarik, diam di puncak, lepas), suara ancang-ancang, dan pendar
  senjata. Penanda lama hanya muncul lewat pengaturan opsional `Settings.attack_cues` (bawaan mati).
- Serangan biasa punya ancang-ancang tipis. Serangan fatal (tidak bisa diblok atau berat) punya
  ancang-ancang panjang plus gemuruh. Setiap boss wajib punya minimal satu serangan fatal.
- Blok sempurna tidak boleh bisa didapat dengan spam. Hukuman meleset sengaja keras, jadi ubah
  hanya kalau pemilik memintanya. Perisai biasa tetap boleh dispam.
- Hadiah blok sempurna: kroco terhuyung, boss hanya tersentak sebentar. Boss tidak boleh bisa dikunci
  oleh parry. Hadiah besar melawan boss datang dari mekanik uniknya masing-masing (Guard Duelist,
  Warden menabrak dinding, dll).
- Hormati mekanik unik tiap boss (kebal, Guard, titik lemah, armor, dll). Perubahan untuk semua musuh
  tidak boleh merusak cara mengalahkan boss tertentu. Cek setiap boss satu per satu.
- Boss duel (combo Duelist, bidikan Mirror) memakai ritme tetap yang tidak dipercepat agresi wave,
  supaya polanya bisa dipelajari.

## Cara kerja dengan pemilik
- Kalau pemilik BERTANYA ("yang mana?", "gimana?", "beritahu dulu", "plankan"), jawab atau buat
  plan saja. JANGAN langsung mengerjakan. Tunggu persetujuan eksplisit ("iya gas", "kerjain").
- Jelaskan dengan bahasa mudah dan contoh konkret, tanpa istilah teknis yang tidak perlu.
- Angka balancing ada di `autoload/game_config.gd` (`PLAYER`, `SCALING`, `ATTACK_READ`, `ENEMIES`,
  `BOSS_HINTS`). Taruh angka baru di sana, jangan ditanam di kode.
- Jangan commit kalau tidak diminta. Jangan tambahkan trailer co-author Claude di commit.
- Pertahankan akhir baris file (sebagian CRLF, sebagian LF). `sed -i` di Git Bash bisa mengubah
  CRLF; cek dengan `file <path>`.
- `bos.txt` dan `docs/` adalah catatan milik pemilik. Jangan diubah tanpa diminta.

## Test
Semua perubahan gameplay harus lulus test headless:

```
/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/<nama>.gd
```

Setiap suite mencetak `SELESAI ..., gagal = N`. `dev_mode`, `soak`, dan `fury` tidak mencetak
baris itu, jadi cari baris `FAIL`. Test yang mengukur waktu sebaiknya menunggu physics frame,
bukan jam dinding. Di mode headless pemain menghadap KIRI (kursor), jadi taruh musuh di kiri
kalau test perlu blok.
