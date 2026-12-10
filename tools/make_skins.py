#!/usr/bin/env python3
"""
Generator sprite pixel-art untuk skin 'zoro' dan 'leon' (turunan langsung dari
sprite ayam default agar pose, siluet, poros, dan baseline kaki 100% konsisten).

Menghasilkan per skin di assets/visuals/player/skins/<skin>/:
  - <skin>_idle.png, run_0..3.png, jump.png, fall.png, crouch.png, hurt.png (42x48)
  - <skin>_dash.png (44x48)
  - <skin>_ko.png, dead.png (48x48)
  - <skin>_wing.png (12x8)
  - <skin>_portrait.png (128x128, dari gambar sumber opsional tanpa latar hijau)
"""

import os
import sys
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLAYER_DIR = os.path.join(ROOT, "assets", "visuals", "player")
SKINS_DIR = os.path.join(PLAYER_DIR, "skins")

# Warna outline konsisten dengan sprite ayam default
OUT = (12, 10, 16, 255)
WHITE = (250, 246, 240, 255)
WHITE_SH = (232, 224, 214, 255)

# Palet Zoro
Z_GREEN = (56, 104, 56, 255)
Z_GREEN_HI = (78, 134, 74, 255)
Z_GREEN_SH = (38, 72, 40, 255)
Z_GREEN_DK = (28, 52, 30, 255)
Z_OBI = (204, 34, 48, 255)
Z_OBI_HI = (232, 58, 68, 255)
Z_OBI_SH = (142, 20, 32, 255)
Z_CUFF = (40, 26, 28, 255)
Z_BOOT = (36, 24, 26, 255)
Z_BOOT_HI = (64, 44, 46, 255)
Z_SCAR = (168, 54, 48, 255)
Z_SCAR_LT = (232, 168, 160, 255)
Z_GOLD = (248, 204, 56, 255)
Z_GOLD_SH = (212, 148, 30, 255)

# Palet Leon
L_JACKET = (86, 56, 50, 255)
L_JACKET_HI = (112, 76, 66, 255)
L_JACKET_SH = (60, 38, 36, 255)
L_FUR = (206, 164, 122, 255)
L_FUR_HI = (232, 196, 154, 255)
L_FUR_SH = (164, 124, 88, 255)
L_SHIRT = (38, 38, 44, 255)
L_SHIRT_HI = (56, 56, 66, 255)
L_BELT = (34, 24, 24, 255)
L_BUCKLE = (212, 216, 224, 255)
L_PANTS = (36, 36, 48, 255)
L_PANTS_HI = (54, 54, 70, 255)
L_BOOT = (78, 46, 42, 255)
L_BOOT_HI = (106, 64, 56, 255)
L_BOOT_SH = (44, 26, 24, 255)


def set_px(arr: np.ndarray, x: int, y: int, col: tuple) -> None:
    h, w = arr.shape[:2]
    if 0 <= x < w and 0 <= y < h:
        arr[y, x] = col


def is_opaque(arr: np.ndarray, x: int, y: int) -> bool:
    h, w = arr.shape[:2]
    return 0 <= x < w and 0 <= y < h and arr[y, x, 3] > 128


def is_white_like(px: np.ndarray) -> bool:
    return int(px[3]) > 128 and int(px[0]) > 185 and int(px[1]) > 175 and int(px[2]) > 165


def is_yellow_like(px: np.ndarray) -> bool:
    return int(px[3]) > 128 and int(px[0]) > 180 and int(px[1]) > 120 and int(px[2]) < 95


def is_dark_outline(px: np.ndarray) -> bool:
    return int(px[3]) > 128 and int(px[0]) < 45 and int(px[1]) < 45 and int(px[2]) < 55


def recolor_feet_standing(arr: np.ndarray, boot_main: tuple, boot_hi: tuple, boot_sh: tuple, min_y: int) -> None:
    """Mengubah piksel kaki kuning menjadi sepatu bot tanpa menggeser siluet/baseline 1 piksel pun."""
    h, w = arr.shape[:2]
    for y in range(min_y, h):
        for x in range(w):
            if is_yellow_like(arr[y, x]):
                # Baris atas sepatu sedikit lebih terang, baris bawah lebih gelap
                above_dark = (y > 0 and is_dark_outline(arr[y - 1, x]))
                below_dark = (y + 1 < h and is_dark_outline(arr[y + 1, x]))
                if above_dark:
                    arr[y, x] = boot_hi
                elif below_dark:
                    arr[y, x] = boot_sh
                else:
                    arr[y, x] = boot_main


def add_zoro_head_details(arr: np.ndarray, dx: int, dy: int, keep_x_eyes: bool = False) -> None:
    """Tambahkan mata kanan tertutup + bekas luka vertikal + 3 anting emas khas Zoro."""
    if not keep_x_eyes:
        # Bersihkan mata kanan default (x=26..27, y=23..25) jadi putih bulu
        for yy in range(22 + dy, 27 + dy):
            for xx in range(25 + dx, 29 + dx):
                if is_opaque(arr, xx, yy) and not is_yellow_like(arr[yy, xx]):
                    set_px(arr, xx, yy, WHITE)
        # Bekas luka vertikal merah-coklat menembus mata kanan
        for yy in range(21 + dy, 28 + dy):
            if is_opaque(arr, 26 + dx, yy):
                set_px(arr, 26 + dx, yy, Z_SCAR)
        # Mata tertutup menyipit (garis hitam miring tipis)
        for (ex, ey) in [(25, 25), (26, 24), (27, 24), (28, 23)]:
            if is_opaque(arr, ex + dx, ey + dy):
                set_px(arr, ex + dx, ey + dy, OUT)
    else:
        # Saat hurt (mata X_X): tetap beri bekas luka tipis di atas/bawah mata kanan
        for yy in [21 + dy, 22 + dy, 27 + dy]:
            if is_opaque(arr, 26 + dx, yy):
                set_px(arr, 26 + dx, yy, Z_SCAR)

    # 3 anting emas menggantung di bawah pipi kanan (x=28..32, y=27..31)
    # Outline gelap dulu agar tajam seperti sprite ayam
    ear_coords = [(29, 28), (29, 29), (29, 30), (31, 28), (31, 29), (31, 30)]
    for (ex, ey) in ear_coords:
        for oy in (-1, 0, 1):
            for ox in (-1, 0, 1):
                nx, ny = ex + dx + ox, ey + dy + oy
                if not is_opaque(arr, nx, ny):
                    set_px(arr, nx, ny, OUT)
    # Isi emas mengilap (2 kolom anting panjang + 1 titik kilau tengah = 3 anting mungil)
    set_px(arr, 29 + dx, 28 + dy, Z_GOLD)
    set_px(arr, 29 + dx, 29 + dy, Z_GOLD)
    set_px(arr, 29 + dx, 30 + dy, Z_GOLD_SH)
    set_px(arr, 30 + dx, 29 + dy, OUT)
    set_px(arr, 31 + dx, 28 + dy, Z_GOLD)
    set_px(arr, 31 + dx, 29 + dy, Z_GOLD)
    set_px(arr, 31 + dx, 30 + dy, Z_GOLD_SH)


def paint_zoro_torso(arr: np.ndarray, dx: int, dy: int, sway: int = 0) -> None:
    """Cat ulang badan & lengan ayam menjadi kimono hijau terbuka + luka dada + obi merah."""
    h, w = arr.shape[:2]
    y_top = 29 + dy
    y_bot = 41 + dy

    # 1. Cat lengan kiri statis (x=8..14) jadi lengan kimono hijau + manset gelap + ujung sayap putih
    for y in range(30 + dy, 39 + dy):
        for x in range(7 + dx, 15 + dx):
            if not is_white_like(arr[y, x]):
                continue
            lx = x - dx
            if lx <= 9:
                # Ujung tangan/sayap putih
                arr[y, x] = WHITE
            elif lx == 10 or (lx == 11 and y >= 35 + dy):
                arr[y, x] = Z_CUFF
            else:
                arr[y, x] = Z_GREEN_HI if y <= 33 + dy else Z_GREEN

    # 2. Cat badan utama (x=13..31, y=29..43+dy agar paha saat run_0 ikut terwarnai celana!)
    for y in range(y_top, min(y_bot + 3, h)):
        ry = y - dy
        for x in range(13 + dx, min(33 + dx, w)):
            if not is_white_like(arr[y, x]):
                continue
            lx = x - dx
            # Daerah bawah obi (celana / ujung bawah kimono hijau tua)
            if ry >= 39:
                if lx in (20, 21) and ry == 40:
                    arr[y, x] = Z_GREEN_DK
                else:
                    arr[y, x] = Z_GREEN_SH if lx % 3 == 0 else Z_GREEN
            # Daerah sabuk / obi merah (y=36..38)
            elif 36 <= ry <= 38:
                if ry == 36:
                    arr[y, x] = Z_OBI_HI if 17 <= lx <= 25 else Z_OBI
                elif ry == 37:
                    arr[y, x] = Z_OBI
                else:
                    arr[y, x] = Z_OBI_SH
            # Daerah dada & kimono terbuka (y=29..35)
            else:
                # Bukaan dada V: lebar di atas (18..24 di y=30), menyempit ke bawah (20..22 di y=35)
                v_half = max(1, int(round(3.4 - (ry - 29) * 0.42)))
                v_l = 21 - v_half
                v_r = 21 + v_half
                if v_l <= lx <= v_r:
                    # Dada bulu putih dengan luka diagonal merah
                    arr[y, x] = WHITE_SH if ry == 30 else WHITE
                    if (lx + ry) in (54, 55) and ry >= 31:
                        arr[y, x] = Z_SCAR if (lx + ry) == 54 else Z_SCAR_LT
                elif lx == v_l - 1 or lx == v_r + 1:
                    # Kerah lipatan kimono gelap
                    arr[y, x] = Z_GREEN_DK
                else:
                    # Kain kimono hijau tua berbayang
                    arr[y, x] = Z_GREEN_HI if (ry <= 32 and lx < 21) else (Z_GREEN_SH if lx >= 26 else Z_GREEN)

    # 3. Ujung pita obi merah menjuntai di pinggul kanan (ikut berayun saat lari/dash!)
    tail_x = 26 + dx + sway
    tail_y0 = 37 + dy
    tail_pixels = [
        (tail_x, tail_y0, Z_OBI_HI), (tail_x + 1, tail_y0, Z_OBI),
        (tail_x, tail_y0 + 1, Z_OBI), (tail_x + 1, tail_y0 + 1, Z_OBI_HI), (tail_x + 2, tail_y0 + 1, Z_OBI_SH),
        (tail_x, tail_y0 + 2, Z_OBI), (tail_x + 1, tail_y0 + 2, Z_OBI), (tail_x + 2, tail_y0 + 2, Z_OBI),
        (tail_x, tail_y0 + 3, Z_OBI_SH), (tail_x + 1, tail_y0 + 3, Z_OBI), (tail_x + 2, tail_y0 + 3, Z_OBI_SH),
    ]
    # Outline pita obi
    for (tx, ty, _) in tail_pixels:
        for oy in (-1, 0, 1):
            for ox in (-1, 0, 1):
                nx, ny = tx + ox, ty + oy
                if not is_opaque(arr, nx, ny) and 0 <= nx < w and 0 <= ny < h:
                    set_px(arr, nx, ny, OUT)
    for (tx, ty, col) in tail_pixels:
        set_px(arr, tx, ty, col)


def paint_leon_torso(arr: np.ndarray, dx: int, dy: int, sway: int = 0) -> None:
    """Cat ulang badan & lengan ayam menjadi jaket kulit coklat berkerah bulu krem + kaos hitam + sabuk perak."""
    h, w = arr.shape[:2]
    y_top = 29 + dy
    y_bot = 41 + dy

    # 1. Cat lengan kiri statis (x=8..14) jadi lengan jaket kulit coklat + manset bulu krem + ujung sayap putih
    for y in range(30 + dy, 39 + dy):
        for x in range(7 + dx, 15 + dx):
            if not is_white_like(arr[y, x]):
                continue
            lx = x - dx
            if lx <= 9:
                arr[y, x] = WHITE
            elif lx == 10:
                arr[y, x] = L_FUR if y <= 35 + dy else L_FUR_SH
            else:
                arr[y, x] = L_JACKET_HI if y <= 33 + dy else L_JACKET

    # 2. Cat badan utama (x=13..32, y=29..43+dy agar paha saat run_0 ikut terwarnai celana!)
    for y in range(y_top, min(y_bot + 3, h)):
        ry = y - dy
        for x in range(13 + dx, min(33 + dx, w)):
            if not is_white_like(arr[y, x]):
                continue
            lx = x - dx
            # Celana hitam/navy gelap (y=39..40)
            if ry >= 39:
                arr[y, x] = L_PANTS_HI if (lx in (17, 25) and ry == 39) else L_PANTS
            # Sabuk gelap dengan gesper perak di tengah (y=38)
            elif ry == 38:
                if lx in (20, 22):
                    arr[y, x] = L_BUCKLE
                elif lx == 21:
                    arr[y, x] = L_BELT
                else:
                    arr[y, x] = L_BELT
            # Tepi bulu krem bagian bawah jaket (y=37) di sisi kiri & kanan
            elif ry == 37:
                if 19 <= lx <= 23:
                    arr[y, x] = L_BUCKLE if lx in (20, 21, 22) else L_SHIRT
                else:
                    arr[y, x] = L_FUR_HI if (lx in (16, 17, 25, 26)) else L_FUR
            # Kerah bulu krem tebal di bahu kiri & kanan (y=29..32)
            elif ry <= 32:
                if 19 <= lx <= 23:
                    # Kaos hitam di tengah dada (leher sedikit putih bulu di y=29)
                    arr[y, x] = WHITE if ry == 29 else (L_SHIRT_HI if lx == 21 else L_SHIRT)
                elif (ry == 29 and (15 <= lx <= 18 or 24 <= lx <= 27)) or (ry in (30, 31) and (14 <= lx <= 18 or 24 <= lx <= 28)) or (ry == 32 and lx in (17, 18, 24, 25)):
                    arr[y, x] = L_FUR_HI if ry <= 30 else (L_FUR if lx not in (14, 28) else L_FUR_SH)
                else:
                    arr[y, x] = L_JACKET_HI if ry == 31 else L_JACKET
            # Badan jaket kulit coklat + garis tepi bulu krem vertikal + kaos hitam tengah (y=33..36)
            else:
                if 19 <= lx <= 23:
                    arr[y, x] = L_SHIRT_HI if (lx == 21 and ry <= 34) else L_SHIRT
                elif lx in (18, 24):
                    # Lis bulu krem di tepi buka jaket
                    arr[y, x] = L_FUR if ry <= 35 else L_FUR_SH
                else:
                    # Kulit coklat tua jaket
                    arr[y, x] = L_JACKET_HI if (lx in (15, 16, 26) and ry <= 34) else (L_JACKET_SH if ry == 36 else L_JACKET)

    # 3. Aksen bahu kerah bulu sedikit mengembang saat lari/dash agar hidup
    if sway != 0:
        sx = (27 + dx + (1 if sway > 0 else 0))
        sy = 37 + dy
        if is_opaque(arr, sx, sy) and not is_dark_outline(arr[sy, sx]):
            set_px(arr, sx, sy, L_FUR_HI)


def make_crouch(skin: str, base: Image.Image) -> Image.Image:
    arr = np.array(base.convert("RGBA"))
    if skin == "zoro":
        # Goretan mata & anting Zoro digambar dinamis di player_visual.gd agar TIDAK ikut terbalik saat menghadap kiri/kanan!
        recolor_feet_standing(arr, Z_BOOT, Z_BOOT_HI, OUT, min_y=41)
        # Intipan kerah kimono hijau & obi merah di antara dagu dan sepatu
        for x in range(14, 29):
            if is_white_like(arr[41, x]):
                arr[41, x] = Z_OBI if 17 <= x <= 25 else Z_GREEN
            if is_white_like(arr[40, x]) and (x <= 16 or x >= 26):
                arr[40, x] = Z_GREEN_HI
    else:
        recolor_feet_standing(arr, L_BOOT, L_BOOT_HI, L_BOOT_SH, min_y=41)
        # Intipan kerah bulu krem & jaket coklat di sisi bawah kepala saat nunduk
        for x in range(14, 29):
            if is_white_like(arr[41, x]):
                arr[41, x] = L_SHIRT if 19 <= x <= 23 else L_JACKET
            if is_white_like(arr[40, x]) and (x <= 17 or x >= 25):
                arr[40, x] = L_FUR
    return Image.fromarray(arr, "RGBA")


def make_ko_or_dead(skin: str, base: Image.Image, is_ko: bool) -> Image.Image:
    """Warnai badan & sepatu pada frame KO / dead (48x48, tubuh terbaring horizontal)."""
    arr = np.array(base.convert("RGBA"))
    h, w = arr.shape[:2]
    # Kaki kuning di sisi kanan (x >= 41) -> sepatu bot skin
    for y in range(h):
        for x in range(41, w):
            if is_yellow_like(arr[y, x]):
                if skin == "zoro":
                    arr[y, x] = Z_BOOT_HI if x == 42 else Z_BOOT
                else:
                    arr[y, x] = L_BOOT_HI if x == 42 else L_BOOT

    # Badan horizontal berada pada x=29..41 (leher di ~29, dada 30..35, pinggang 36..38, bawah 39..40)
    # Sayap atas/bawah di y=18..22 dan y=36..41
    for y in range(17, 43):
        for x in range(29, 42):
            if not is_white_like(arr[y, x]):
                continue
            if skin == "zoro":
                if x >= 39:
                    arr[y, x] = Z_GREEN_SH if y % 3 == 0 else Z_GREEN
                elif 36 <= x <= 38:
                    arr[y, x] = Z_OBI_HI if x == 36 else (Z_OBI if x == 37 else Z_OBI_SH)
                else:
                    # Dada terbuka di tengah vertikal (y=26..31)
                    if 26 <= y <= 31 and x <= 35:
                        arr[y, x] = Z_SCAR if (x + y) == 61 else WHITE
                    elif y <= 20 or y >= 39:
                        arr[y, x] = WHITE if (y <= 18 or y >= 40) else Z_CUFF
                    else:
                        arr[y, x] = Z_GREEN_HI if y < 26 else Z_GREEN
            else:
                if x >= 39:
                    arr[y, x] = L_PANTS_HI if y in (24, 33) else L_PANTS
                elif x == 38:
                    arr[y, x] = L_BUCKLE if y in (27, 29) else L_BELT
                elif x == 37:
                    arr[y, x] = L_BUCKLE if 27 <= y <= 29 else (L_SHIRT if 26 <= y <= 30 else L_FUR)
                elif x <= 32:
                    if 26 <= y <= 30:
                        arr[y, x] = WHITE if x == 29 else L_SHIRT
                    elif y <= 20 or y >= 39:
                        arr[y, x] = WHITE if (y <= 18 or y >= 40) else L_FUR
                    else:
                        arr[y, x] = L_FUR_HI if x <= 30 else L_FUR
                else:
                    if 26 <= y <= 30:
                        arr[y, x] = L_SHIRT
                    elif y in (25, 31):
                        arr[y, x] = L_FUR
                    elif y <= 20 or y >= 39:
                        arr[y, x] = WHITE if (y <= 18 or y >= 40) else L_JACKET
                    else:
                        arr[y, x] = L_JACKET_HI if y < 25 else L_JACKET

    # Khusus Zoro: bekas luka merah & anting emas di sisi kepala bawah (dekat pipi kanan saat terbaring)
    if skin == "zoro":
        if not is_ko:
            for yy in range(32, 36):
                for xx in range(22, 27):
                    if is_opaque(arr, xx, yy) and not is_yellow_like(arr[yy, xx]):
                        set_px(arr, xx, yy, WHITE)
        for xx in range(21, 28):
            if is_opaque(arr, xx, 34):
                set_px(arr, xx, 34, Z_SCAR)
        if not is_ko:
            for (ex, ey) in [(24, 32), (24, 33), (25, 34), (25, 35)]:
                if is_opaque(arr, ex, ey):
                    set_px(arr, ex, ey, OUT)
        # Anting emas kecil di tepi kepala bawah (y=38..40, x=25..28)
        for (ex, ey) in [(26, 39), (27, 39), (28, 39)]:
            for oy in (-1, 0, 1):
                for ox in (-1, 0, 1):
                    if not is_opaque(arr, ex + ox, ey + oy):
                        set_px(arr, ex + ox, ey + oy, OUT)
        set_px(arr, 26, 39, Z_GOLD)
        set_px(arr, 27, 39, Z_GOLD_SH)
        set_px(arr, 28, 39, Z_GOLD)

    return Image.fromarray(arr, "RGBA")


def make_wing(skin: str, base: Image.Image) -> Image.Image:
    """Buat <skin>_wing.png (12x8): lengan baju skin + manset + ujung sayap putih."""
    arr = np.array(base.convert("RGBA"))
    h, w = arr.shape[:2]
    for y in range(h):
        for x in range(w):
            if not is_white_like(arr[y, x]):
                continue
            if skin == "zoro":
                if x <= 6:
                    arr[y, x] = Z_GREEN_HI if y <= 2 else (Z_GREEN_SH if y >= 5 else Z_GREEN)
                elif x == 7:
                    arr[y, x] = Z_CUFF
                else:
                    arr[y, x] = WHITE
            else:
                if x <= 6:
                    arr[y, x] = L_JACKET_HI if y <= 2 else (L_JACKET_SH if y >= 5 else L_JACKET)
                elif x == 7:
                    arr[y, x] = L_FUR if y <= 4 else L_FUR_SH
                else:
                    arr[y, x] = WHITE
    return Image.fromarray(arr, "RGBA")


def make_portrait(src_path: str, out_size: int = 128) -> Image.Image:
    """Ambil potret dari gambar sumber: hapus chroma-key hijau bersih, crop rapat, skala nearest."""
    im = Image.open(src_path).convert("RGBA")
    arr = np.array(im)
    r = arr[:, :, 0].astype(np.int32)
    g = arr[:, :, 1].astype(np.int32)
    b = arr[:, :, 2].astype(np.int32)

    # Deteksi latar hijau chroma-key (termasuk halo tipis di pinggir outline hitam)
    is_bg = (g > 110) & ((g - r) > 35) & ((g - b) > 35)
    # Juga piksel hijau-gelap anti-alias di luar garis tepi hitam (untuk Zoro jubah ada di DALAM outline hitam!)
    # Flood-fill dari 4 sudut agar jubah hijau Zoro di dalam outline TIDAK PERNAH tersentuh!
    h, w = is_bg.shape
    visited = np.zeros((h, w), dtype=bool)
    # Kandidat latar: hijau dominan atau warna transisi hijau-hitam di tepi luar
    bg_cand = is_bg | ((g > 55) & ((g - r) > 22) & ((g - b) > 22) & (r < 90) & (b < 90))
    stack = [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]
    for sx, sy in stack:
        visited[sy, sx] = True
    while stack:
        cx, cy = stack.pop()
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h and not visited[ny, nx] and bg_cand[ny, nx]:
                visited[ny, nx] = True
                stack.append((nx, ny))

    # Hapus 1 lapis piksel sisa halo hijau yang langsung menempel pada latar
    pad_vis = np.pad(visited, 1, mode="constant", constant_values=True)
    touches_bg = pad_vis[:-2, 1:-1] | pad_vis[2:, 1:-1] | pad_vis[1:-1, :-2] | pad_vis[1:-1, 2:]
    fringe = (~visited) & touches_bg & (g > r + 15) & (g > b + 15)
    mask_clear = visited | fringe

    arr[mask_clear] = (0, 0, 0, 0)
    # Pastikan alpha biner tajam 0 atau 255 (tanpa tepi semi-transparan)
    arr[~mask_clear, 3] = 255

    clean = Image.fromarray(arr, "RGBA")
    bbox = clean.getbbox()
    if bbox is None:
        return Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
    cropped = clean.crop(bbox)
    cw, ch = cropped.size
    inner = out_size - 8
    scale = min(inner / cw, inner / ch)
    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))
    resized = cropped.resize((nw, nh), Image.Resampling.NEAREST)
    canvas = Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
    canvas.paste(resized, ((out_size - nw) // 2, (out_size - nh) // 2), resized)
    return canvas


def build_skin(skin: str) -> None:
    out_dir = os.path.join(SKINS_DIR, skin)
    os.makedirs(out_dir, exist_ok=True)

    # Peta pose berdiri/aksi: (nama_frame, dx_head, dy_head, sway_kostum, keep_x_eyes)
    standing_specs = [
        ("idle",  0,  0,  0, False),
        ("run_0", 0, -2, -1, False),
        ("run_1", 0, -1,  0, False),
        ("run_2", 0, -2,  1, False),
        ("run_3", 0, -1,  0, False),
        ("jump",  0,  0,  0, False),
        ("fall",  0,  0,  1, False),
        ("dash",  1,  0, -2, False),
        ("hurt",  0,  0, -1, True),
    ]

    for pose, dx, dy, sway, keep_x in standing_specs:
        base = Image.open(os.path.join(PLAYER_DIR, f"chicken_{pose}.png")).convert("RGBA")
        arr = np.array(base)
        if skin == "zoro":
            # Goretan mata & anting Zoro digambar dinamis di player_visual.gd agar tetap di mata yang sama saat menghadap kiri/kanan!
            if keep_x:
                add_zoro_head_details(arr, dx, dy, keep_x_eyes=True)
            paint_zoro_torso(arr, dx, dy, sway=sway)
            recolor_feet_standing(arr, Z_BOOT, Z_BOOT_HI, OUT, min_y=38 + dy)
        else:
            paint_leon_torso(arr, dx, dy, sway=sway)
            recolor_feet_standing(arr, L_BOOT, L_BOOT_HI, L_BOOT_SH, min_y=38 + dy)
        Image.fromarray(arr, "RGBA").save(os.path.join(out_dir, f"{skin}_{pose}.png"))

    # Crouch (42x48)
    crouch_base = Image.open(os.path.join(PLAYER_DIR, "chicken_crouch.png")).convert("RGBA")
    make_crouch(skin, crouch_base).save(os.path.join(out_dir, f"{skin}_crouch.png"))

    # KO & Dead (48x48)
    for pose in ("ko", "dead"):
        b = Image.open(os.path.join(PLAYER_DIR, f"chicken_{pose}.png")).convert("RGBA")
        make_ko_or_dead(skin, b, is_ko=(pose == "ko")).save(os.path.join(out_dir, f"{skin}_{pose}.png"))

    # Wing (12x8)
    wing_base = Image.open(os.path.join(PLAYER_DIR, "chicken_wing.png")).convert("RGBA")
    make_wing(skin, wing_base).save(os.path.join(out_dir, f"{skin}_wing.png"))

    # Portrait (128x128) — opsional bila folder gambar sumber diberikan lewat argumen CLI
    src_dir = sys.argv[1] if len(sys.argv) > 1 else ""
    src_img = os.path.join(src_dir, f"{skin}.png") if src_dir else ""
    if src_img and os.path.isfile(src_img):
        make_portrait(src_img, 128).save(os.path.join(out_dir, f"{skin}_portrait.png"))
    print(f"Generated sprites for skin '{skin}' -> {out_dir}")


if __name__ == "__main__":
    for sk in ("zoro", "leon"):
        build_skin(sk)
