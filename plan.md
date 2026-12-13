# Plan: Menyeimbangkan Senjata, Pisau, dan Peluru

Status: SUDAH DIKERJAKAN (nomor 1-11), menunggu dicoba pemilik. Test: tests/weapons.gd + semua suite lulus.

Tujuan: semua senjata kepakai, tidak cuma handgun dan TMP. Ganti senjata jadi kebiasaan (refleks),
bukan sesuatu yang harus dipikir lama di tengah kekacauan. Game TIDAK boleh jadi lebih gampang:
setiap penguatan diimbangi pengurangan di tempat lain (terutama peluru).

## Masalah sekarang
- Peluru terlalu melimpah. Contoh di Normal wave 1: satu kill rata-rata memberi ±5 peluru handgun,
  padahal yang terpakai cuma 2. Di Easy lebih banyak lagi.
- Handgun terisi sendiri kalau kosong, jadi handgun tidak pernah habis.
- Pisau terlalu serba bisa: gratis, kena banyak musuh, ada dorongan, dan setiap kill pisau pasti
  menjatuhkan peluru. Di jarak dekat pisau lebih baik dari shotgun di semua hal.
- Shotgun tidak punya tugas yang tidak bisa dikerjakan senjata lain. Peletnya berhenti di musuh
  pertama, jadi satu tembakan cuma kena satu musuh.
- Kroco langsung mati kena shotgun/sniper, jadi efek "terhuyung" tidak ada gunanya untuk mereka.
- Game ini ramai dan cepat (beda dengan RE4). Pemain panik dan tidak sempat berpikir
  "sayang pelurunya". Jadi pilihan senjata harus jadi refleks yang terbentuk dari kebiasaan.

## Tugas tiap senjata
| Senjata | Tugas |
|---|---|
| Handgun | Senjata utama. Tepat sasaran, tembak kepala, memotong ancang-ancang musuh. |
| TMP | Saat terdesak, menghabisi musuh lincah atau terbang dengan cepat. Boros peluru. |
| Shotgun | Gerombolan di jarak dekat: kena beberapa musuh sekaligus dan mendorong mereka jauh. |
| Sniper | Musuh tebal/berarmor dan musuh yang berbaris, dari jauh. |
| Pisau | Hemat peluru, menghabisi musuh yang terhuyung, dan penyelamat saat peluru habis. |

---

## 1. Hapus isi handgun gratis
- Handgun tidak lagi terisi sendiri saat kosong.
- Pengganti (supaya pemain tidak pernah macet tanpa peluru):
  - Kalau SEMUA peluru habis, kroco yang dibunuh pakai pisau PASTI menjatuhkan peluru.
  - Saat boss fight dan SEMUA peluru habis, peluru handgun muncul di lantai arena setiap beberapa
    detik. Pemain harus lari mengambilnya. Ini wajib, karena Queen (kantung hijau) dan Mulyono
    (titik lemah) hanya bisa dikalahkan pakai senjata api.

## 2. Pisau dilemahkan sedikit
- Pisau cuma kena 1 musuh (yang paling dekat di depan), tidak lagi kena banyak musuh sekaligus.
- Jangkauan diperpendek (sekarang 44 px, dicoba ±32 px).
- Kill pisau TIDAK lagi pasti menjatuhkan peluru. Peluangnya biasa, sama seperti senjata lain.
  Pengecualian: saat semua peluru habis (lihat nomor 1).
- Damage x3 ke musuh yang terhuyung TETAP ada.
- Urusan gerombolan jarak dekat pindah ke shotgun.

## 3. Peluru dibagi "umum" dan "langka"
- Handgun: paling sering jatuh.
- TMP: lumayan sering.
- Shotgun dan sniper: jarang jatuh, isinya sedikit (2-3 butir, bukan 1 magasin penuh).
- Boss dan musuh besar lebih sering menjatuhkan peluru langka.
- Peluru yang jatuh lebih sering untuk senjata yang sedang habis (sudah ada, tetap dipakai).
- Total peluru dikurangi dari sekarang:
  - Easy: tetap paling banyak, tapi tidak sebanyak sekarang.
  - Normal: cukup kalau semua senjata dipakai bergantian. Kalau cuma pakai satu senjata,
    pelurunya habis.
  - Hardcore: pas-pasan.
- Angka pasti dihitung dulu lewat simulasi, bukan ditebak.

## 4. Shotgun kena segerombol
- Satu tembakan dari dekat mengenai beberapa musuh sekaligus (pelet bisa tembus).
- Dorongannya lebih kuat, supaya gerombolan benar-benar terlempar mundur.
- Tembak kepala dari dekat = sangat sakit.
- Ke boss tidak ada efek tambahan, supaya cara mengalahkan tiap boss tidak berubah.
- Damage dasar shotgun tidak dinaikkan (supaya kekuatan Mode Murka ke boss tidak ikut naik).

## 5. Handgun dan TMP dicek ulang
- Keduanya dipakai bergantian dengan seimbang, tapi itu belum tentu seimbang di dalam game.
- Hitungan kasar damage per detik (termasuk waktu isi ulang): handgun ±76, TMP ±56.
- Cek:
  - Apakah tugas masing-masing sudah beda jelas (handgun = tepat sasaran, TMP = cepat dan boros)?
  - Apakah TMP terlalu enak karena peluru melimpah? Setelah peluru dikurangi, TMP seharusnya
    terasa lebih "mahal".
- Ubah angkanya kalau perlu, setelah lihat catatan pemakaian (nomor 8).

## 6. Setiap musuh "minta" senjata tertentu
Senjata yang tepat jauh lebih efektif dan hemat peluru. Senjata yang salah tetap bisa membunuh,
cuma boros. Kelemahan harus kelihatan dari bentuk dan gerakan musuh, tanpa tanda di layar.

Rancangan awal (dicek ulang per musuh waktu dikerjakan):
| Senjata yang tepat | Musuh |
|---|---|
| Handgun | Basic, Ranged, Spitter, Medic, Summoner (tembak kepala, potong ancang-ancang) |
| Shotgun | Crawler, Splitter beserta pecahannya, Berserker, Phantom (muncul dari belakang), gerombolan |
| Sniper | Armored, Heavy, Shield (dari jauh), musuh yang berbaris |
| TMP | Fast, Flyer, Hunter (lincah/melompat) |

## 7. Musuh datang campur: kadang bergerombol, kadang satu-satu
- Dalam satu wave kadang muncul gerombolan sekaligus, kadang satu per satu.
- Jumlah musuh per wave TETAP sama.
- Aturan lama tetap berlaku: jumlah musuh yang ancang-ancang menyerang bersamaan tetap dibatasi,
  jadi gerombolan tetap adil.
- Gerombolan bisa datang dari dua sisi, supaya shotgun benar-benar terasa berguna.

## 8. Catatan pemakaian senjata (hanya untuk Claude, tidak tampil di game)
- Hitung lewat simulasi/test: berapa peluru, kill, dan damage tiap senjata (dan pisau).
- Dipakai untuk membandingkan sebelum dan sesudah perubahan.

## 9. Rapikan yang terkena dampak
- Tutorial dan tulisan di layar yang menyebut isi handgun gratis dan "kill pisau pasti peluru".
- Perk "Pemulung" dan "Tangkis Isi": sesuaikan dengan aturan peluru baru.
- Perk "Pisau Vampir": tetap jalan, tapi sekarang cuma 1 musuh. Pemulihan HP per tebasan dinaikkan
  sebagai ganti (dulu bisa dapat dari beberapa musuh sekaligus).
- Mode Murka: pastikan kekuatannya ke boss tidak berubah gara-gara shotgun.
- Semua angka baru disimpan di pengaturan angka game (game_config), tidak ditanam di kode.

## 10. Cek setiap boss satu per satu
- Queen: kantung hijau tetap wajib senjata api. Peluru darurat di boss fight harus jalan.
- Mulyono: titik lemah tetap wajib senjata api. Peluru darurat harus jalan.
- Duelist: Guard tetap hanya pecah lewat blok sempurna.
- Colossus / Sovereign: armor depan tetap kuat, sniper tetap jawabannya.
- Mirror: ritme tetap; "ganti senjata bikin ia terhenti" tidak berubah.
- Warden, Matron, Furnace, Primewarden, Architect: shotgun dan pisau baru tidak bisa dipakai untuk
  mengunci mereka.

## 11. Test
- Jalankan semua test yang ada. Test lama yang menguji isi handgun gratis dan "kill pisau pasti
  peluru" diganti dengan test aturan baru.
- Test baru:
  - pisau cuma kena 1 musuh dan jangkauannya lebih pendek;
  - peluru pasti jatuh dari kill pisau hanya saat semua peluru habis;
  - peluru darurat muncul di lantai saat boss fight dan semua peluru habis;
  - satu tembakan shotgun mengenai beberapa kroco sekaligus;
  - jumlah peluru per kesulitan sesuai target.

## Tidak diubah
Dash, perisai, blok sempurna, Mode Murka, perlambatan roda senjata, damage dasar sniper.
