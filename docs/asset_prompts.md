# Prompt aset untuk Gemini

Keputusan: ayam chibi pixel (acuan gaya = gambar ayam putih jambul merah), musuh = polisi,
boss = monster eksperimen rahasia polisi (pilihan B), latar = jalanan kota lalu kantor polisi.

## Cara pakai
1. Tiap prompt = **BLOK GAYA** (di bawah, jangan diubah) + **BLOK ISI** (beda tiap sheet).
2. Paste keduanya jadi satu pesan ke Gemini (mode gambar / Nano Banana).
3. Untuk sheet kedua dan seterusnya: **upload gambar ayam hasil Fase 0 sebagai acuan** dan tambah kalimat
   "Gunakan gaya yang persis sama dengan gambar terlampir."
4. Simpan hasil PNG ke folder `incoming/` (nanti diproses skrip pemotong).

## BLOK GAYA (salin persis, selalu di awal)
```
Pixel art 2D side-view untuk game shooter. Gaya chibi: kepala besar, badan kecil,
tangan dan kaki kecil bulat. Outline hitam tebal 1 pixel logis di semua sisi.
Warna datar tanpa gradasi dan tanpa anti-aliasing, pixel tajam dan kotak.
Palet cerah dan terbatas (maksimal 16 warna). Cahaya dari kiri atas, shading hanya 1 tingkat lebih gelap.
Aturan wajib: background HIJAU POLOS #00FF00 saja (tidak ada warna hijau itu di karakter),
TANPA bayangan di lantai, TANPA teks, TANPA tanda seru atau efek, TANPA frame/garis grid.
```

---

## FASE 0 - uji gaya (kerjakan ini dulu)

### Tes 0A: ayam (karakter utama), dibersihkan dari gambar asli
PENTING: ayam TIDAK memakai tampak samping. Wajah depan, paruh di tengah, jambul merah runcing acak tetap.
Upload gambar ayam ASLI (yang ada bayangan dan tanda petik), lalu kirim BLOK GAYA + ini:
```
Gambar ulang karakter ayam di gambar terlampir PERSIS SAMA: bentuk badan, wajah menghadap depan, dua mata kotak hitam,
paruh kuning kecil di tengah wajah, jambul merah runcing acak-acakan besar di atas kepala seperti rambut,
dua tangan sayap kecil di sisi badan, dua kaki kuning bersepatu. Jangan ubah proporsi, jangan ubah jambul, jangan ubah paruh.
Satu-satunya perubahan: background hijau polos #00FF00, HAPUS bayangan abu di lantai dan HAPUS tanda petik hitam di samping kepala.
Satu karakter di tengah gambar.
```

### Tes 0A-2: sayap pegang senjata (setelah 0A disetujui)
Upload hasil 0A, kirim BLOK GAYA + ini:
```
Karakter ayam di gambar terlampir, persis sama. Buat 3 versi berdampingan dalam satu baris:
1) badan ayam SAJA tanpa kedua sayap tangan (jambul, wajah, paruh, kaki tetap sama)
2) satu sayap tangan kecil putih saja, terpisah, terangkat lurus ke depan, ujung sayap bulat
3) pose ayam utuh dengan sayap tangan kanan terangkat ke depan seolah memegang senjata
Jarak antar versi lebar.
```

### Tes 0B: tiga polisi
Upload hasil 0A sebagai acuan, lalu kirim BLOK GAYA + ini:
```
Gunakan gaya yang persis sama dengan gambar ayam terlampir (ketebalan outline, ukuran pixel, tingkat detail).
Buat sprite sheet 3 karakter berdampingan dalam satu baris, jarak antar karakter lebar:
1) polisi patroli: topi biru, seragam biru tua, memegang pentungan
2) polisi bersenjata: topi biru, seragam biru tua, memegang pistol hitam menghadap kanan
3) polisi anti huru-hara: helm putih, rompi tebal, tameng transparan di depan
Semua chibi (kepala besar), tinggi kira-kira sama dengan ayam.
```

### Yang dinilai setelah Fase 0
- Outline dan ukuran pixel polisi sama dengan ayam?
- Background hijau polos, tanpa bayangan atau efek?
- Karakternya jelas terbaca, dan masing-masing mudah dibedakan?
- Kalau ada yang jelek: kirim gambar ke Claude, gayanya disetel lalu diulang.

---

## Sheet berikutnya (menyusul setelah gaya cocok)
2. Ayam: pose lari, lompat, blok, tebas, tangan terpisah, sheet senjata (Handgun, TMP, Shotgun, Sniper, pisau, granat).
3. Polisi sheet 1-3 (18 jenis, 6 per sheet, lihat tabel pemetaan di percakapan / docs/rencana_musuh_boss.md).
4. Boss monster 1-10 (2-3 per sheet, ukuran besar).
5. Latar: jalanan kota (wave awal) lalu kantor polisi (wave akhir), 3 lapis parallax + tile platform.
6. Efek dan UI.

---

## Memotong sheet jadi sprite (skrip)
```
python tools/slice_assets.py incoming/SHEET.jfif --names nama1,nama2,nama3 --out assets/enemies --scale 0.045
```
- `--names` = urutan baca sprite di sheet (baris atas ke bawah, kiri ke kanan). Jumlah nama harus sama dengan jumlah sprite terdeteksi.
- `--dry` = hanya cek berapa sprite yang terdeteksi, tanpa menyimpan.
- **Selalu pakai `--scale 0.045`** untuk semua sheet, supaya ukuran ayam, polisi, boss konsisten. Ubah angkanya sekali di sini kalau semua sprite terasa terlalu besar atau kecil.
- Hasil: PNG transparan di folder `--out`, palet dikunci (default 32 warna).
