# Rencana: Inventory ala attaché case (RE4) — BELUM DIBUAT

## Kesimpulan singkat
Cocok untuk game ini, dengan satu aturan: **dibuka hanya saat jeda** (antar-wave / dekat merchant /
menu jeda), tidak pernah di tengah pertempuran. Saat bertarung tetap pakai slot cepat (1-4, F/G/V).

## Konsep
- **Grid** (awal 6x4, bisa diperbesar sampai 10x6). Tiap barang punya ukuran:
  - Senjata: handgun 2x2, TMP 3x2, shotgun 4x2, sniper 5x2 (bisa diputar dengan R).
  - Amunisi: tumpukan 1x1 per jenis senjata (satu kotak = beberapa magasin).
  - Penyembuh: 1x1 per jenis (mis. herb hijau/merah/kuning, bisa digabung).
  - Granat frag/flash: 1x1.
  - Harta (permata, emblem): 1x1 sampai 2x2, tidak dipakai bertempur, **dijual ke merchant** jadi uang.
- **Yang dibawa menentukan slot 1-4.** Senjata di luar case tidak bisa dipakai di arena.
- **Ruang = batas amunisi dan item.** Cadangan amunisi tidak lagi angka tetap, tapi dibatasi ruang grid.
  Jadi pemain memilih: bawa sniper (besar) atau dua senjata kecil + lebih banyak peluru.
- **Merchant:** jual/beli harta, beli upgrade ukuran case, susun otomatis (auto-arrange) gratis.
- **Kombinasi:** dua herb berbeda digabung jadi penyembuh lebih kuat (seperti RE4).

## Agar nyaman (bukan menyiksa)
- Pickup yang tidak muat: otomatis disusun ulang; kalau tetap penuh, muncul pilihan buang barang.
- Tombol "Susun Otomatis" selalu ada; susun manual memberi bonus kecil (mis. satu ruang kosong di tepi = +1 slot cepat).
- Dukung mouse (drag) dan keyboard; tampilan sederhana, bahasa Indonesia.

## Dampak ke sistem yang sudah ada
- Slot senjata 1-4 (Settings.slots) jadi hasil dari isi case.
- Amunisi: `reserves` & `max_reserve` diganti perhitungan ruang. Pickup amunisi masuk ke grid.
- Checkpoint menyimpan isi case (sekarang hanya item & amunisi).
- Merchant: tambah tab Jual dan Case.

## Tahapan pembuatan
1. Model data: kelas Item (ukuran, jenis, tumpukan), grid + aturan penempatan/rotasi, auto-arrange.
2. UI case: grid, drag & drop, rotasi, tooltip, tombol auto-arrange (dibuka di jeda/pause).
3. Integrasi: slot cepat, pickup, batas amunisi dari ruang, simpan di checkpoint.
4. Harta + jual, kombinasi penyembuh, upgrade ukuran case di merchant.
5. Tes otomatis (penempatan, rotasi, auto-arrange, simpan/muat) + balancing.

## Risiko
- Tempo arena yang cepat: ditangani dengan membatasi akses hanya saat jeda.
- Kerumitan UI (drag & drop): mulai dari auto-arrange dulu, baru manual.
- Menyeimbangkan ukuran barang agar pilihan terasa bermakna, bukan sekadar repot.

## Pertanyaan yang perlu diputuskan
1. Susun manual wajib, atau opsional dengan auto-arrange sebagai default?
2. Ada harta/permata yang bisa dijual (ekonomi tambahan), atau uang saja dari musuh?
3. Penyembuh: satu jenis seperti sekarang, atau beberapa jenis yang bisa digabung?
