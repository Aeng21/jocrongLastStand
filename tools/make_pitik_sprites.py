#!/usr/bin/env python3
"""
Generator sprite pixel-art 1:1 (0% mixels) untuk mutator parodi:
  Pitik Ngebut (baby_chick) — Anak Ayam Kuning mungil yang lincah & cepat!

Semua sprite memakai kanvas yang sama dengan ayam dewasa (42x48, dash 44x48, ko/dead 48x48, wing 12x8),
dengan tinggi tubuh anak ayam ~28px tepat di baseline kaki y=45, sehingga pas dengan hitbox kecil (14x30,
crouch 19) tanpa memakai skala pecahan (0% mixels!).
"""

import os
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "visuals", "player", "skins", "pitik")
SCRATCH = r"C:\Users\Aeng\.gemini\antigravity\brain\2e2c05c1-2ec9-4f45-bd9a-2c374972c10b\scratch"

OUT = (16, 12, 20, 255)
Y_HI = (255, 248, 152, 255)     # sorotan bulu atas kuning muda
Y_MAIN = (255, 224, 68, 255)    # bulu anak ayam kuning cerah
Y_WARM = (244, 186, 36, 255)    # bayangan pipi & perut hangat
Y_SH = (212, 138, 22, 255)      # bayangan bawah pekat
BLUSH = (255, 148, 108, 255)    # rona pipi imut
BEAK_HI = (255, 186, 62, 255)
BEAK = (244, 126, 26, 255)
FOOT_HI = (255, 168, 52, 255)
FOOT = (224, 114, 24, 255)
FOOT_SH = (168, 72, 18, 255)


def _set(arr: np.ndarray, x: int, y: int, col: tuple) -> None:
    h, w = arr.shape[:2]
    if 0 <= x < w and 0 <= y < h:
        arr[y, x] = col


def _outline(arr: np.ndarray) -> np.ndarray:
    h, w = arr.shape[:2]
    out = arr.copy()
    opa = arr[:, :, 3] > 128
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            if not opa[y, x]:
                if opa[y - 1, x] or opa[y + 1, x] or opa[y, x - 1] or opa[y, x + 1]:
                    out[y, x] = OUT
    return out


def _draw_oval(arr: np.ndarray, cx: float, cy: float, rx: float, ry: float, col_fn) -> None:
    h, w = arr.shape[:2]
    for y in range(max(1, int(cy - ry) - 1), min(h - 1, int(cy + ry) + 2)):
        for x in range(max(1, int(cx - rx) - 1), min(w - 1, int(cx + rx) + 2)):
            nx = (x - cx) / rx
            ny = (y - cy) / ry
            if nx * nx + ny * ny <= 1.0:
                arr[y, x] = col_fn(x, y, nx, ny)


def _paint_head(arr: np.ndarray, cx: int, cy: int, hurt: bool = False) -> None:
    # 1. Jambul bulu mungil melengkung menyatu di puncak kepala (parodi imut jengger ayam dewasa!)
    tuft = [
        (cx - 2, cy - 6, Y_WARM), (cx - 1, cy - 6, Y_MAIN), (cx, cy - 6, Y_HI), (cx + 1, cy - 6, Y_MAIN),
        (cx - 3, cy - 7, Y_MAIN), (cx - 1, cy - 7, Y_HI), (cx, cy - 7, Y_HI), (cx + 2, cy - 7, Y_MAIN),
        (cx - 1, cy - 8, Y_HI), (cx, cy - 8, Y_MAIN), (cx + 1, cy - 8, Y_HI),
        (cx, cy - 9, Y_HI),
    ]
    for tx, ty, c in tuft:
        _set(arr, tx, ty, c)

    # 2. Kepala bulat kuning gemuk + sedikit bulu pipi kiri/kanan
    def head_col(x, y, nx, ny):
        if ny < -0.45 and nx < 0.35:
            return Y_HI
        if ny > 0.62:
            return Y_SH
        if ny > 0.30 or nx > 0.62 or nx < -0.70:
            return Y_WARM
        return Y_MAIN

    _draw_oval(arr, cx, cy, 7.6, 6.4, head_col)
    # Bulu pipi mungil kiri & kanan
    _set(arr, cx - 8, cy + 1, Y_MAIN)
    _set(arr, cx - 8, cy + 2, Y_WARM)
    _set(arr, cx + 8, cy + 1, Y_MAIN)
    _set(arr, cx + 8, cy + 2, Y_WARM)

    # 3. Rona pipi hangat
    _set(arr, cx - 6, cy + 2, BLUSH)
    _set(arr, cx + 6, cy + 2, BLUSH)

    # 4. Mata imut (2x3 solid seperti ayam dewasa, atau > < saat hurt)
    if not hurt:
        for ex in (cx - 4, cx + 3):
            for ey in (cy - 1, cy, cy + 1):
                _set(arr, ex, ey, OUT)
                _set(arr, ex + 1, ey, OUT)
            # Titik kilap mata mungil 1px bikin makin gemes!
            _set(arr, ex, cy - 1, (255, 255, 255, 255))
    else:
        # > <
        _set(arr, cx - 4, cy - 1, OUT)
        _set(arr, cx - 3, cy, OUT)
        _set(arr, cx - 4, cy + 1, OUT)
        _set(arr, cx + 4, cy - 1, OUT)
        _set(arr, cx + 3, cy, OUT)
        _set(arr, cx + 4, cy + 1, OUT)

    # 5. Paruh mungil oranye ber-outline tipis
    for bx in (cx - 1, cx, cx + 1):
        _set(arr, bx, cy, OUT)
        _set(arr, bx, cy + 1, BEAK_HI if bx == cx else BEAK)
        _set(arr, bx, cy + 2, OUT)
    _set(arr, cx - 2, cy + 1, OUT)
    _set(arr, cx + 2, cy + 1, OUT)


def _paint_body(arr: np.ndarray, cx: int, by: int, wing_dy: int = 0) -> None:
    # Badan bulat gemuk mungil di bawah kepala
    def body_col(x, y, nx, ny):
        if ny < -0.35 and nx < 0.2:
            return Y_HI
        if ny > 0.55:
            return Y_SH
        if ny > 0.20 or abs(nx) > 0.58:
            return Y_WARM
        return Y_MAIN

    _draw_oval(arr, cx, by, 5.6, 4.8, body_col)
    # Sayap kiri mungil mengepak di sisi belakang (x = cx-8..cx-5)
    wy = by - 1 + wing_dy
    wing_pts = [
        (cx - 7, wy, Y_MAIN), (cx - 6, wy, Y_HI), (cx - 5, wy, Y_MAIN),
        (cx - 8, wy + 1, Y_MAIN), (cx - 7, wy + 1, Y_MAIN), (cx - 6, wy + 1, Y_WARM),
        (cx - 7, wy + 2, Y_WARM), (cx - 6, wy + 2, Y_SH),
    ]
    for wx, wy2, c in wing_pts:
        _set(arr, wx, wy2, c)


def _paint_foot(arr: np.ndarray, fx: int, fy: int) -> None:
    # Kaki oranye mungil (lebar 4px, tinggi 3px; bottom di fy+1 -> dengan outline di fy+2 = 45!)
    _set(arr, fx, fy - 1, FOOT)
    _set(arr, fx - 1, fy, FOOT_HI)
    _set(arr, fx, fy, FOOT_HI)
    _set(arr, fx + 1, fy, FOOT)
    _set(arr, fx + 2, fy, FOOT)
    _set(arr, fx - 1, fy + 1, FOOT_SH)
    _set(arr, fx, fy + 1, FOOT)
    _set(arr, fx + 1, fy + 1, FOOT_SH)
    _set(arr, fx + 2, fy + 1, FOOT_SH)


def build_pose(w: int, h: int, cx: int, head_y: int, body_y: int, l_foot: tuple, r_foot: tuple,
               wing_dy: int = 0, hurt: bool = False, head_dx: int = 0) -> np.ndarray:
    arr = np.zeros((h, w, 4), dtype=np.uint8)
    _paint_foot(arr, l_foot[0], l_foot[1])
    _paint_foot(arr, r_foot[0], r_foot[1])
    _paint_body(arr, cx, body_y, wing_dy)
    _paint_head(arr, cx + head_dx, head_y, hurt=hurt)
    return _outline(arr)


def build_crouch() -> np.ndarray:
    # Pitik jongkok jadi bola kuning mungil rata di tanah (tinggi ~19px, y=26..45!)
    arr = np.zeros((48, 42, 4), dtype=np.uint8)
    cx = 21
    _paint_foot(arr, cx - 4, 43)
    _paint_foot(arr, cx + 4, 43)
    _paint_head(arr, cx, 36, hurt=False)
    # Sayap mungil menyembul di kiri saat menunduk
    for wx, wy, c in ((cx - 8, 38, Y_MAIN), (cx - 9, 39, Y_WARM), (cx - 8, 39, Y_SH)):
        _set(arr, wx, wy, c)
    return _outline(arr)


def build_ko_dead(hurt: np.ndarray, dy: int) -> np.ndarray:
    im = Image.fromarray(hurt, "RGBA")
    rot = np.array(im.rotate(90, expand=True, resample=Image.Resampling.NEAREST))
    ys, xs = np.where(rot[:, :, 3] > 128)
    crop = rot[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    ch, cw = crop.shape[:2]
    out = np.zeros((48, 48, 4), dtype=np.uint8)
    ox = (48 - cw) // 2
    oy = min(48 - ch, max(0, 46 + dy - ch))
    out[oy:oy + ch, ox:ox + cw] = crop
    return out


def build_wing() -> Image.Image:
    # Sayap kuning mungil 12x8 untuk memegang senjata raksasa!
    # Pangkal bahu (x=0..1) tanpa garis hitam vertikal agar menyatu mulus ke dada kuning Pitik.
    base = Image.open(os.path.join(ROOT, "assets", "visuals", "player", "chicken_wing.png")).convert("RGBA")
    orig = np.array(base)
    arr = orig.copy()
    h, w = arr.shape[:2]
    for y in range(h):
        for x in range(w):
            px = orig[y, x]
            if int(px[3]) > 128 and int(px[0]) > 180 and int(px[1]) > 170 and int(px[2]) > 160:
                arr[y, x] = Y_HI if y <= 2 else (Y_SH if y >= 5 else (Y_WARM if x <= 3 else Y_MAIN))
    # Hapus garis tepi hitam di ujung pangkal bahu (sisi kiri) agar tidak memotong perut Pitik
    arr[:, 0] = (0, 0, 0, 0)
    arr[2, 1] = (0, 0, 0, 0)
    arr[5, 1] = (0, 0, 0, 0)
    arr[3, 1] = Y_MAIN
    arr[4, 1] = Y_WARM
    return Image.fromarray(arr, "RGBA")


def build_portrait(idle: np.ndarray) -> Image.Image:
    ys, xs = np.where(idle[:, :, 3] > 128)
    crop = Image.fromarray(idle[ys.min():ys.max() + 1, xs.min():xs.max() + 1], "RGBA")
    cw, ch = crop.size
    inner = 112
    scale = min(inner / cw, inner / ch)
    nw, nh = max(1, int(round(cw * scale))), max(1, int(round(ch * scale)))
    big = crop.resize((nw, nh), Image.Resampling.NEAREST)
    canvas = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    canvas.paste(big, ((128 - nw) // 2, (128 - nh) // 2), big)
    return canvas


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    cx = 21
    # Kepala cy=29 (jambul sampai y=17), badan by=38, kaki fy=43 (outline dasar tepat di y=45!)
    idle = build_pose(42, 48, cx, 29, 38, (cx - 4, 43), (cx + 3, 43), wing_dy=0)
    hurt = build_pose(42, 48, cx, 29, 38, (cx - 4, 43), (cx + 3, 43), wing_dy=-1, hurt=True, head_dx=-1)

    frames = {
        "idle":   idle,
        "run_0":  build_pose(42, 48, cx, 27, 36, (cx - 6, 41), (cx + 5, 42), wing_dy=-2, head_dx=1),
        "run_1":  build_pose(42, 48, cx, 28, 37, (cx - 3, 42), (cx + 2, 42), wing_dy=-1, head_dx=1),
        "run_2":  build_pose(42, 48, cx, 27, 36, (cx + 4, 42), (cx - 5, 41), wing_dy=-2, head_dx=1),
        "run_3":  build_pose(42, 48, cx, 28, 37, (cx + 1, 42), (cx - 2, 42), wing_dy=-1, head_dx=1),
        "jump":   build_pose(42, 48, cx, 26, 35, (cx - 4, 41), (cx + 3, 41), wing_dy=-2),
        "fall":   build_pose(42, 48, cx, 29, 38, (cx - 5, 43), (cx + 4, 43), wing_dy=-1),
        "crouch": build_crouch(),
        "dash":   build_pose(44, 48, cx + 1, 29, 38, (cx - 5, 43), (cx + 2, 43), wing_dy=-2, head_dx=2),
        "hurt":   hurt,
        "ko":     build_ko_dead(hurt, 0),
        "dead":   build_ko_dead(hurt, 2),
    }
    for pose, arr in frames.items():
        Image.fromarray(arr, "RGBA").save(os.path.join(OUT_DIR, f"pitik_{pose}.png"))
    build_wing().save(os.path.join(OUT_DIR, "pitik_wing.png"))
    build_portrait(idle).save(os.path.join(OUT_DIR, "pitik_portrait.png"))
    print("Generated 14 Pitik Ngebut sprites in", OUT_DIR)

    # Lembar pratinjau cepat (dibandingkan dengan chicken_idle di kiri!)
    poses = ["idle", "run_0", "run_2", "jump", "crouch", "dash", "hurt", "ko"]
    sheet = Image.new("RGBA", ((len(poses) + 1) * 96, 108), (18, 22, 36, 255))
    adult = Image.open(os.path.join(ROOT, "assets", "visuals", "player", "chicken_idle.png")).convert("RGBA")
    sheet.alpha_composite(adult.resize((84, 96), Image.Resampling.NEAREST), (6, 8))
    for i, po in enumerate(poses, start=1):
        im = Image.open(os.path.join(OUT_DIR, f"pitik_{po}.png")).convert("RGBA")
        big = im.resize((im.width * 2, im.height * 2), Image.Resampling.NEAREST)
        sheet.alpha_composite(big, (i * 96 + (96 - big.width) // 2, 104 - big.height))
    sheet.save(os.path.join(SCRATCH, "pitik_sheet.png"))


if __name__ == "__main__":
    main()
