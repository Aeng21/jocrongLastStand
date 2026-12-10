# Rencana musuh & boss sampai wave 50

Prinsip: boss muncul tiap 5 wave (5, 10, ... 50) dan **tiap boss unik** (mekanik utama berbeda,
bukan HP lebih besar). Musuh kroco baru diperkenalkan **sesudah** boss, satu jenis per boss,
supaya variasinya terasa tapi tidak membanjiri. Checkpoint otomatis setelah tiap boss.

Status: ✅ sudah ada di game · 📝 konsep (belum dibuat). Semua boss dan semua musuh kroco sampai wave 46 sudah ✅.

## Boss (semua sudah dibuat dan diuji)

| Wave | Boss | Mekanik unik | Titik lemah / cara menang |
|---|---|---|---|
| 5 | **Warden** (2 fase) | Brute lapis baja: swipe (bisa diblok), slam gelombang tanah (lompat), fase 2 charge (dash) | Kepala; nabrak dinding = terbuka |
| 10 | **Matron** (3 fase) | Udara: bom karpet, menukik (bisa diblok), memanggil drone, volley bulu pink | Mendarat setelah menukik = terbuka 2 detik |
| 15 | **Duelist** | Guard 3 pip (damage 10%); tiap BLOK SEMPURNA memecah 1 pip; combo tebasan beruntun, blink, klon palsu | Pecahkan guard dengan blok sempurna, lalu serang (x1.5) |
| 20 | **Swarm Queen** | Raksasa statis; 3 kantung titik lemah; lontar asam (genangan), cambuk ekor, melahirkan crawler | Tembak kantung hijau (badan hanya 12% damage) |
| 25 | **Colossus** | Armor depan 75%; MENGHANCURKAN platform; sweep tanah, slam kepalan, hujan batu | Inti di punggung (x1.5); kepalan tersangkut = terbuka |
| 30 | **Furnace** | Jalur api & genangan, bola api, dinding api (naik platform atas/dash), MELTDOWN lantai | Tembak saat vent biru terbuka (x3) |
| 35 | **Warden Prime** (4 fase) | Armor BERGANTIAN depan/belakang tiap 7 detik, leap slam, + gerakan Warden | Serang sisi tanpa pelat emas |
| 40 | **Sovereign** | Laser bertanda: head (crouch) / low (lompat) / vert (pindah); snipe pink (bisa diblok); overcharge | Batalkan overcharge (300 damage) |
| 45 | **Mirror** | Meniru senjata yang kamu pegang; semua peluru pink (bisa diblok); granat | 3x blok sempurna = ia terbuka; ganti senjata = ia butuh ~1 detik menyesuaikan |
| 50 | **The Architect** (5 fase) | Arena berubah tiap fase (platform hancur, lantai terbakar, laser, ledakan beruntun) | Titik lemah bersinar & berpindah tiap fase (x3) |

Setelah wave 50 siklus boss mulai lagi dari Warden dengan HP lebih besar.

## Musuh kroco baru (muncul setelah boss)

| Mulai wave | Musuh | Keunikan | Respons pemain | Status |
|---|---|---|---|---|
| 6 | **Bloater** | Meledak dekat pemain / saat mati; ledakan melukai musuh lain | Tembak dari jauh, pancing ke kerumunan | ✅ |
| 11 | **Phantom** | Setengah transparan, berkedip ke belakang pemain lalu menebas | Blok / dash saat berkedip | ✅ |
| 16 | **Medic** | Menyembuhkan musuh lain | Prioritaskan (sniper/pisau) | ✅ |
| 21 | **Splitter** | Mati = pecah jadi 2 crawler cepat | Frag/shotgun untuk area | ✅ |
| 26 | **Shield Bearer** | Perisai depan menahan peluru; pecah setelah 3 tebasan pisau | Pisau lalu tembak / lewat belakang | ✅ |
| 31 | **Spitter** | Meludah genangan asam di lantai (area terlarang sementara) | Pindah posisi, lompat platform | ✅ |
| 36 | **Hunter** | Meloncat antar platform, menerkam dari ketinggian | Dash / parry saat menerkam | ✅ |
| 41 | **Summoner** | Membuka portal yang memanggil drone | Tutup portal dengan tembakan | ✅ |
| 46 | **Berserker** | Mengamuk saat HP rendah (kebal stagger, lebih cepat) | Habisi cepat dengan sniper/frag | ✅ |

Musuh dasar (basic, ranged, armored, fast, heavy, drone) tetap muncul, tapi komposisinya bergeser
dan jumlahnya naik pelan agar tidak jadi "lebih banyak musuh yang sama".

## Skala kesulitan (selain HP)
- Musuh lebih agresif: windup/cooldown 0,86 (w5) → 0,685 (w10) → 0,55 (w44+); boss 0,92 (w5) → 0,70 (w16+),
  dengan windup minimum supaya serangan selalu bisa direaksi.
- Jumlah kroco 4 (w1) → 38 (w19) → 75 (w49), musuh bersamaan 8 → 16.
- Damage kroco naik 1% per wave (x1,49 di wave 50). Kecepatan naik sampai +30%.
- Boss: gerbang fase (burst tidak bisa melompati fase), HP 1.800 (Warden) sampai 8.500 (Architect).
- Kombinasi baru tiap beberapa wave (mis. Medic + Armored, Bloater di tengah kerumunan).
- Musuh terjun dari atas dan drone terbang makin sering di wave tinggi.

## Anti free-hit (boss tidak boleh ditembak bebas)
- Pemain berdiri di platform yang tidak terjangkau boss lebih dari 3 detik -> platform itu ditandai merah 1 detik
  ("PLATFORM RETAK!") lalu runtuh 6 detik. Berlaku untuk Warden, Duelist, Colossus, Warden Prime.
- Boss yang tertinggal di platform di atas pemain lebih dari 1,5 detik menjatuhkan diri ke lantai.
- Duelist (ukuran kroco) memanjat platform seperti musuh biasa. Boss besar tidak memanjat.
- Dikecualikan: Queen, Furnace, Sovereign, Mirror (membalas ke atas dengan peluru/area), Matron dan Architect (terbang).
- Ringkasan semua boss untuk diteliti: `bos.txt` di root project.

## Ekonomi
Angka lengkap balance (kurva per wave, harga, amunisi, HP boss, tingkat kesulitan): lihat `docs/rencana_balance.md`.
- Uang dari tiap musuh (lebih besar untuk musuh sulit dan boss) + bonus selesai wave.
- Merchant muncul di jeda antar-wave: amunisi, item, HP penuh, upgrade senjata.
- Checkpoint setelah wave 5, 10, 15, ...; mati = lanjut dari checkpoint (uang & upgrade terakhir tersimpan).

## Sistem bertahan
Parry dihapus. Pemain bertahan dengan **perisai** (tahan klik kiri + kanan): memblok serangan dari depan yang
bukan bertanda merah, memakai meter ketahanan. Blok sempurna (perisai baru diangkat tepat sebelum kena) gratis dan
dipakai untuk mekanik beberapa boss (Duelist, Mirror). Setelah 3 kali kalah dari boss yang sama, muncul petunjuk
cara mengalahkannya (di layar game over dan di HUD saat boss muncul lagi).
