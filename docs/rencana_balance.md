# Balance wave 1–50

Konsep: Cuphead + Resident Evil 4. Pemain **memang akan mati berkali-kali**, terutama di boss. Checkpoint ada di setiap boss.
Titik awalnya angka sebelum balancing (commit `bb2570b`). Wave 1–10 memakai ritme lama, lalu kesulitan terus naik sampai wave 50.

Semua angka ada di `autoload/game_config.gd` (`SCALING`, `DIFFICULTY`, `ENEMIES`, `UPGRADES`, `SHOP`, `WAVE`).
Rumusnya ada di `autoload/balance.gd`.
- Simulasi: `python tools/balance_sim.py normal [kill_cash]`. Samakan angkanya bila `SCALING` diubah.
- Tes: `tests/balance.gd`.
- Saat bermain, setiap wave dicatat ke `user://balance_log.csv`.

## Tingkat kesulitan

| | Jumlah kroco | HP kroco | Damage kroco | HP boss | Damage boss | Uang | Harga | Drop amunisi | Windup |
|---|---|---|---|---|---|---|---|---|---|
| **EASY**: Lemah, Miskin, Busung Lapar | ×0,80 | ×0,80 | ×0,65 | ×0,65 | ×0,65 | ×1,15 | ×0,85 | +8% | ×1,20 |
| **NORMAL**: Masuk Angin, Pegal Linu, Nyeri Otot | ×1 | ×1 | ×1 | ×1 | ×1 | ×1 | ×1 | 0 | ×1 |
| **HARDCORE**: Syulit, Susah, Ripuh | ×1,25 (maks 85) | ×1,20 | ×1,35 | ×1,30 | ×1,40 | ×0,85 | ×1,15 | −2% | ×0,90 |

## Kroco (Normal)

| Wave | Jumlah | HP | Damage | Agresi | Bersamaan |
|---|---|---|---|---|---|
| 1 | 4 | ×1,00 | ×1,00 | 1,00 | 8 |
| 4 | 13 | ×1,15 | ×1,03 | 0,90 | 8 |
| 6 | 15 | ×1,25 | ×1,05 | 0,82 | 9 |
| 9 | 23 | ×1,40 | ×1,08 | 0,72 | 9 |
| 14 | 30 | ×1,65 | ×1,13 | 0,67 | 10 |
| 19 | 38 | ×1,90 | ×1,18 | 0,65 | 11 |
| 24 | 45 | ×2,15 | ×1,23 | 0,63 | 12 |
| 29 | 52 | ×2,40 | ×1,28 | 0,61 | 12 |
| 34 | 60 | ×2,65 | ×1,33 | 0,59 | 13 |
| 39 | 67 | ×2,90 | ×1,38 | 0,57 | 14 |
| 44 | 74 | ×3,15 | ×1,43 | 0,55 | 15 |
| 49 | 75 (batas) | ×3,40 | ×1,48 | 0,55 | 16 |

- Agresi = waktu windup dan cooldown. Makin kecil, makin cepat.
  - Sampai W10 turun 0,035 per wave (ritme lama).
  - Setelah itu turun 0,004 per wave, dengan batas 0,55.
- Windup minimum kroco: 0,28 dtk (bisa diblok) dan 0,40 dtk (merah). Secepat apa pun musuhnya, serangan selalu bisa direaksi.
- Jumlah kroco = 9 + 1,33·wave.
  - Wave setelah boss ×0,9, wave sebelum boss ×1,1.
  - Pembagian per jenis selalu tepat sama dengan target.
- Damage dasar kroco memakai angka lama: basic 10, ranged 10, armored 15, heavy 20, flyer 15, bloater 22, phantom 15, hunter 16, berserker 14.

## Boss (Normal)

| Wave | Boss | HP | Agresi |
|---|---|---|---|
| 5 | Warden | 1.800 | 0,92 |
| 10 | Matron | 2.400 | 0,82 |
| 15 | Duelist | 2.600 | 0,72 |
| 20 | Swarm Queen | 3.200 (kantung 90 HP, pecah = 160) | 0,70 |
| 25 | Colossus | 4.000 | 0,70 |
| 30 | Furnace | 3.800 | 0,70 |
| 35 | Warden Prime | 5.200 | 0,70 |
| 40 | Sovereign | 4.600 (overcharge batal setelah 300) | 0,70 |
| 45 | Mirror | 5.200 | 0,70 |
| 50 | The Architect | 8.500 | 0,70 |

- **Gerbang fase.** Damage tidak bisa melompati batas fase. Sisa damage dibuang, lalu boss masuk transisi kebal 1,2 dtk dengan tulisan "KEBAL". Burst TMP atau sniper tidak bisa men-skip fase.
- Setiap ganti fase, boss menjatuhkan 1 amunisi.
- Damage boss kembali ke angka lama: Warden 20/25, Colossus 25/28, Prime 22–28, laser 28.
- Windup minimum boss: 0,40 dtk (pink/oranye) dan 0,55 dtk (merah).
- Setelah W50: HP boss ×1,25 dan damage ×1,15 per siklus.

### Pola boss: deck semi-acak
- Serangan yang sama tidak keluar lebih dari 2× berturut-turut.
- Pembuka celah dijamin keluar setiap ≤5 serangan.
- Serangan baru di setiap fase keluar pertama, dengan tulisan "SERANGAN BARU!" dan windup ×1,25.
- Tanda: pink = bisa diblok, oranye = blok berat, merah = harus dihindari.

## Senjata, perisai, item

- TMP: damage **7**, sebaran 6,5°, cadangan 120. Untuk kerumunan, bukan alat burst boss.
- Handgun: tidak tembus. Hanya sniper yang tembus.
- Heal 35%. Jendela blok sempurna 0,15 dtk.
- Satu jenis senjata saja tidak cukup untuk menghabisi boss. Pemain harus menghemat dan berganti senjata.

## Ekonomi & amunisi

**Tampilan Rupiah.** Semua logika uang (harga, drop, bonus, upgrade, simpanan checkpoint) tetap memakai satuan lama,
jadi balance tidak berubah. Yang tampil ke pemain dikali `GameConfig.RUPIAH_PER_UNIT` (1.000): 1 satuan = Rp 1.000.
Contoh: Heal 100 satuan = **Rp 100.000**, damage Lv1 200 satuan = **Rp 200.000**, total semua upgrade ≈ **Rp 56 juta**.
Pemformat: `Progress.rp(satuan)`. Angka di tabel/simulator di bawah masih dalam satuan.

- Uang per kill × 0,58 × (1 + 0,008·wave). Bonus selesai wave = 40 + 6·wave.
- Harga item × (1 + 0,025·(wave−1)). HP penuh = 1,8× harga Heal, 1× per jeda.
- Sampai W49, uang cukup untuk ±69% semua upgrade di Normal (Easy ±73%, Hardcore ±65%), jadi pemain harus memilih.
- Drop amunisi:
  - Peluang 30%, atau 55% bila ada cadangan < 25%.
  - Pity: dijamin jatuh setelah 4 kill tanpa amunisi.
  - Isi pickup naik 1,8% per wave.
- Wave boss mengandalkan cadangan yang dibawa, ditambah drop dari ganti fase.
