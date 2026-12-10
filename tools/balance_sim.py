"""Simulator balance kasar (tanpa Godot): pendapatan, harga, HP musuh, amunisi per wave.

Rumus di sini MENIRU autoload/balance.gd + autoload/game_config.gd. Bila angka di sana diubah,
samakan di sini lalu jalankan:  python tools/balance_sim.py [easy|normal|hard]

Kolom:
  cnt     jumlah musuh wave itu        hp      total HP musuh (dengan skala)
  inc     uang wave itu                cum     uang kumulatif
  heal$   harga item Heal              up%     persen semua upgrade yang terbeli bila SEMUA uang
                                               (dikurangi belanja item) dipakai untuk upgrade
  ammo    rasio damage amunisi masuk / HP musuh (>= 1.0 = cukup tanpa memakai cadangan)
"""
import sys

DIFF = {
    "easy":   {"hp": 0.80, "boss_hp": 0.65, "cash": 1.15, "price": 0.85, "ammo_bonus": 0.08, "count": 0.80},
    "normal": {"hp": 1.00, "boss_hp": 1.00, "cash": 1.00, "price": 1.00, "ammo_bonus": 0.00, "count": 1.00},
    "hard":   {"hp": 1.20, "boss_hp": 1.30, "cash": 0.85, "price": 1.15, "ammo_bonus": -0.02, "count": 1.25},
}
d = DIFF[sys.argv[1] if len(sys.argv) > 1 else "normal"]

CASH = {"crawler": 3, "splitter": 25, "shield": 35, "spitter": 30, "hunter": 35, "summoner": 50,
        "berserker": 55, "basic": 10, "ranged": 15, "armored": 30, "fast": 15, "heavy": 60, "flyer": 15,
        "bloater": 20, "phantom": 35, "medic": 40}
BOSS_CASH = {5: 400, 10: 700, 15: 900, 20: 1100, 25: 1300, 30: 1500, 35: 1700, 40: 1900, 45: 2100, 50: 3000}
HP = {"basic": 50, "ranged": 40, "armored": 110, "fast": 35, "heavy": 240, "flyer": 30, "bloater": 45,
      "phantom": 40, "medic": 45, "splitter": 70, "shield": 90, "spitter": 50, "hunter": 45, "summoner": 60,
      "berserker": 90}
BOSS_HP = {5: 1800, 10: 2400, 15: 2600, 20: 3200, 25: 4000, 30: 3800, 35: 5200, 40: 4600, 45: 5200, 50: 8500}

UPGRADES = {"damage": (200, 1.35, 8), "mag": (200, 1.5, 5), "reload": (180, 1.5, 5), "rate": (220, 1.6, 4)}
SHIELD = {"durability": (200, 1.5, 5), "recovery": (180, 1.5, 5)}


def hp_mult(n): return (1 + 0.05 * (n - 1)) * d["hp"]
KILL_CASH = float(sys.argv[2]) if len(sys.argv) > 2 else 0.58   # SCALING.kill_cash
def cash_mult(n): return (1 + 0.008 * n) * d["cash"] * KILL_CASH
def wave_bonus(n): return int((40 + 6 * n) * d["cash"])
def price(base, n): return int(round(base * (1 + 0.025 * (n - 1)) * d["price"]))
def pickup_mags(n): return 1 + 0.018 * (n - 1)


def target_count(n):
    t = 9 + 1.33 * n
    if n % 5 == 1: t *= 0.9
    elif n % 5 == 4: t *= 1.1
    return min(min(85, round(75 * d["count"])), round(t * d["count"]))


def comp(n):
    if n == 1: return {"basic": 4}
    if n == 2: return {"basic": 4, "ranged": 2}
    if n == 3: return {"basic": 3, "ranged": 2, "fast": 2, "armored": 1, "flyer": 1}
    if n == 4: return {"basic": 3, "ranged": 3, "fast": 3, "armored": 2, "flyer": 2}
    if n % 5 == 0:
        c = {"basic": 2 + n // 10, "ranged": 1 + n // 10}
        if n >= 10: c["armored"] = 1
        return c
    w = {"basic": 3 + n / 6, "ranged": 2 + n / 6, "fast": 2 + n / 6, "armored": 1 + n / 8, "flyer": 1 + n / 6,
         "heavy": 1 + (n - 6) / 8}
    for s, k, dv in [(6, "bloater", 3), (11, "phantom", 6), (16, "medic", 8), (21, "splitter", 6), (26, "shield", 6),
                     (31, "spitter", 6), (36, "hunter", 6), (41, "summoner", 8), (46, "berserker", 6)]:
        if n >= s: w[k] = 1 + (n - s) / dv
    tot = sum(w.values()); t = target_count(n)
    return {k: max(1, round(v * t / tot)) for k, v in w.items()}


def total_upgrade_cost():
    s = 0
    for c, g, m in UPGRADES.values(): s += 4 * sum(c * g ** i for i in range(m))
    for c, g, m in SHIELD.values(): s += sum(c * g ** i for i in range(m))
    return s


ALL_UP = total_upgrade_cost()
# Damage pemain rata-rata per amunisi pickup (campuran 4 senjata, akurasi 65%, damage naik ~ +96% di akhir).
DMG_PER_PICKUP = (300 + 210 + 576 + 360) / 4 * 0.65   # TMP 30 x 7

print(f"total biaya semua upgrade: ${ALL_UP:,.0f}")
print(f"{'w':>3} {'cnt':>4} {'hp':>6} {'inc':>6} {'cum':>7} {'heal$':>6} {'up%':>5} {'ammo':>5}")
cum = 0
item_spend = 0
for n in range(1, 51):
    c = comp(n)
    cnt = sum(c.values())
    inc = sum(int(CASH[k] * cash_mult(n)) * v for k, v in c.items()) + wave_bonus(n)
    hp = sum(HP[k] * v for k, v in c.items()) * hp_mult(n)
    if n in BOSS_CASH:
        inc += int(BOSS_CASH[n] * cash_mult(n))
        hp += BOSS_HP[n] * d["boss_hp"]
        drops_boss = 2   # amunisi saat ganti fase
    cum += inc
    item_spend += price(100, n) * 0.6 + price(70, n) * 0.4   # rata-rata belanja item per wave (perkiraan)
    up_pct = min(100.0, max(0.0, (cum - item_spend) / ALL_UP * 100))
    player_dmg = 1 + 0.96 * min(1.0, n / 45)
    drops = cnt * (0.30 + d["ammo_bonus"]) + 2 + n // 15 + (2 if n % 5 == 0 else 0)
    ammo_ratio = drops * DMG_PER_PICKUP * pickup_mags(n) * player_dmg / hp
    if n <= 6 or n % 5 in (0, 4):
        print(f"{n:>3} {cnt:>4} {hp:>6.0f} {inc:>6} {cum:>7} {price(100, n):>6} {up_pct:>5.0f} {ammo_ratio:>5.2f}")


# ---------- Skenario perk (F4) ----------
# Perk yang memengaruhi ekonomi/amunisi: Langganan (harga -10%) dan Pemulung (drop amunisi +8%).
# Skenario terburuk untuk balance: keduanya diambil sedini mungkin (Langganan setelah boss wave 5,
# Pemulung setelah boss wave 10). Bandingkan % upgrade terbeli & rasio amunisi di wave 49.
def run(discount_from=None, scav_from=None):
    cum = 0; spend = 0; up = 0; ratio = 0
    for n in range(1, 51):
        c = comp(n)
        cnt = sum(c.values())
        inc = sum(int(CASH[k] * cash_mult(n)) * v for k, v in c.items()) + wave_bonus(n)
        hp = sum(HP[k] * v for k, v in c.items()) * hp_mult(n)
        if n in BOSS_CASH:
            inc += int(BOSS_CASH[n] * cash_mult(n))
            hp += BOSS_HP[n] * d["boss_hp"]
        cum += inc
        disc = 0.9 if (discount_from and n > discount_from) else 1.0
        spend += (price(100, n) * 0.6 + price(70, n) * 0.4) * disc
        up = min(100.0, max(0.0, (cum - spend) / (ALL_UP * disc) * 100))
        bonus = 0.08 if (scav_from and n > scav_from) else 0.0
        drops = cnt * (0.30 + d["ammo_bonus"] + bonus) + 2 + n // 15 + (2 if n % 5 == 0 else 0)
        ratio = drops * DMG_PER_PICKUP * pickup_mags(n) * (1 + 0.96 * min(1.0, n / 45)) / hp
    return up, ratio

base_up, base_ammo = run()
perk_up, perk_ammo = run(5, 10)
print()
print("Skenario perk (Langganan setelah w5 + Pemulung setelah w10), wave 50:")
print(f"  upgrade terbeli: {base_up:.0f}% -> {perk_up:.0f}%   |   rasio amunisi: {base_ammo:.2f} -> {perk_ammo:.2f}")
