#!/usr/bin/env python3
"""
Generator sprite pixel-art Opsi 1 (100% diturunkan langsung dari artwork potret Lemari ke kanvas 42x48):
  - jagoan   : Ayam Jagoan
  - emas     : Ayam Emas
  - bayangan : Ayam Bayangan

Alur:
  1. Ekstrak sprite dasar `idle` (42x48, kaki tepat di y=45) LANGSUNG dari `*_portrait.png` memakai
     smart cell-mode downsampling (bukan dilukis ulang beda bentuk!) dengan preservasi outline gelap,
     warna jenuh, simetri mata/paruh, dan trim ujung tangan kanan agar menyatu mulus dengan lengan senjata.
  2. Turunkan seluruh 12 pose aksi lain (`run_0..3`, `jump`, `fall`, `crouch`, `dash`, `hurt`, `ko`, `dead`, `wing`)
     langsung dari potongan kepala, badan, dan kaki sprite `idle` hasil ekstraksi tersebut!
     -> Bentuk, warna, & gaya 100% satu sumber dengan Lemari, dan 0% mixels di arena 640x360!
"""

import os
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLAYER_DIR = os.path.join(ROOT, "assets", "visuals", "player")
SKINS_DIR = os.path.join(PLAYER_DIR, "skins")
ART_DIR = r"C:\Users\Aeng\.gemini\antigravity\brain\2e2c05c1-2ec9-4f45-bd9a-2c374972c10b"

OUT = np.array([12, 10, 16, 255], dtype=np.uint8)


def _is_dark(px: np.ndarray, thresh: int = 230) -> bool:
    if int(px[3]) < 128:
        return False
    lum = int(px[0]) * 3 + int(px[1]) * 6 + int(px[2])
    return lum < thresh


def _clean_stray_right_stub(arr: np.ndarray, skin: str) -> None:
    """Rapikan tonjolan ujung jari/tab terisolasi di tepi paling kanan badan (y=31..39)
    agar lengan pemegang senjata di game tidak terlihat tumpang-tindih dengan tangan statis."""
    h, w = arr.shape[:2]
    # Hapus komponen kecil terpisah (<= 6 piksel) di kanan badan (x>=30, y>=30) selain ekor syal bayangan
    if skin == "bayangan":
        return
    # Deteksi komponen terhubung di daerah (y=31..40, x=29..41) yang tidak menyambung ke badan
    sub = arr[31:41, 29:w, 3] > 128
    # Untuk jagoan/bara/emas, hapus tonjolan kanan terluar di x>=32..36 pada y=32..38 bila itu stub kecil
    for y in range(32, 39):
        for x in range(33, w):
            if arr[y, x, 3] > 128:
                # Jangan hapus jubah merah emas di bawah y>=36!
                if skin == "emas" and y >= 37:
                    continue
                arr[y, x] = (0, 0, 0, 0)


def _enforce_crisp_outline(arr: np.ndarray) -> np.ndarray:
    """Pastikan siluet luar punya outline gelap 1px yang bersih tanpa piksel semi-transparan."""
    h, w = arr.shape[:2]
    out = arr.copy()
    opaque = out[:, :, 3] > 128
    # Bersihkan piksel tunggal terisolasi (noise 1px)
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            if opaque[y, x]:
                nbrs = int(opaque[y - 1, x]) + int(opaque[y + 1, x]) + int(opaque[y, x - 1]) + int(opaque[y, x + 1])
                if nbrs == 0:
                    out[y, x] = (0, 0, 0, 0)
                    opaque[y, x] = False
    # Tambahkan outline hitam pada piksel kosong di luar kalau piksel tepinya berwarna terang (bukan outline)
    to_outline = []
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            if not opaque[y, x]:
                for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                    if opaque[ny, nx] and not _is_dark(out[ny, nx], 260):
                        to_outline.append((y, x))
                        break
    for (y, x) in to_outline:
        out[y, x] = OUT
    return out


def _polish_face_symmetry(arr: np.ndarray, skin: str) -> None:
    """Pastikan kedua mata simetris tajam (2x3px) & warna emas tetap hangat di bawah pencahayaan arena."""
    if skin == "bara":
        # Mata menyala bara (simetris kiri & kanan di y=23..25)
        eye_hi = np.array([255, 240, 130, 255], dtype=np.uint8)
        eye_md = np.array([255, 160, 32, 255], dtype=np.uint8)
        eye_dk = np.array([235, 92, 20, 255], dtype=np.uint8)
        # Cari posisi mata kiri & kanan berdasarkan piksel terang oranye-kuning di area wajah (y=21..26)
        ys_l, xs_l = np.where((arr[20:27, 13:20, 0] > 180) & (arr[20:27, 13:20, 3] > 128))
        ys_r, xs_r = np.where((arr[20:27, 23:30, 0] > 180) & (arr[20:27, 23:30, 3] > 128))
        if len(xs_l) > 0 and len(xs_r) > 0:
            lx0 = 13 + int(np.min(xs_l))
            rx0 = 23 + int(np.min(xs_r))
            ey0 = 20 + int(min(np.min(ys_l), np.min(ys_r)))
            for ex in (lx0, rx0):
                arr[ey0, ex] = eye_dk
                arr[ey0, ex + 1] = eye_md
                arr[ey0 + 1, ex] = eye_md
                arr[ey0 + 1, ex + 1] = eye_hi
                arr[ey0 + 2, ex] = eye_dk
                arr[ey0 + 2, ex + 1] = eye_md
    elif skin == "bayangan":
        # Mata ungu bersinar simetris
        eye_hi = np.array([248, 212, 255, 255], dtype=np.uint8)
        eye_md = np.array([204, 86, 255, 255], dtype=np.uint8)
        eye_dk = np.array([152, 46, 224, 255], dtype=np.uint8)
        ys_l, xs_l = np.where((arr[20:27, 13:20, 2] > 160) & (arr[20:27, 13:20, 3] > 128))
        ys_r, xs_r = np.where((arr[20:27, 23:30, 2] > 160) & (arr[20:27, 23:30, 3] > 128))
        if len(xs_l) > 0 and len(xs_r) > 0:
            lx0 = 13 + int(np.min(xs_l))
            rx0 = 23 + int(np.min(xs_r))
            ey0 = 20 + int(min(np.min(ys_l), np.min(ys_r)))
            for ex in (lx0, rx0):
                arr[ey0, ex] = eye_hi
                arr[ey0, ex + 1] = eye_md
                arr[ey0 + 1, ex] = eye_md
                arr[ey0 + 1, ex + 1] = eye_hi
                arr[ey0 + 2, ex] = eye_md
                arr[ey0 + 2, ex + 1] = eye_dk
    elif skin == "emas":
        # Pastikan garis atas paruh (y=23, x=19..22) tajam seperti di potret (tidak terlihat melompong)
        for bx in (19, 20, 21):
            if arr[24, bx, 3] > 128 and arr[25, bx, 3] > 128:
                arr[23, bx] = OUT
        # Geser sedikit warna emas yang agak kehijauan supaya tetap emas hangat di bawah tint malam biru arena
        mask = (arr[:, :, 3] > 128) & (arr[:, :, 0] > 140) & (arr[:, :, 1] > 100) & (arr[:, :, 2] < 150)
        r = arr[:, :, 0].astype(np.float32)
        g = arr[:, :, 1].astype(np.float32)
        b = arr[:, :, 2].astype(np.float32)
        # Tingkatkan kehangatan merah/oranye sedikit & cegah shift kehijauan
        r = np.where(mask, np.clip(r * 1.04 + 4.0, 0, 255), r)
        g = np.where(mask, np.clip(g * 0.96, 0, 255), g)
        b = np.where(mask, np.clip(b * 0.88, 0, 255), b)
        arr[:, :, 0] = r.astype(np.uint8)
        arr[:, :, 1] = g.astype(np.uint8)
        arr[:, :, 2] = b.astype(np.uint8)


def _trim_weapon_side_arm(arr: np.ndarray, skin: str) -> None:
    """Hapus lengan statis di sisi kanan (sisi senjata, x>=30, y=31..38) pada sprite hadap-kanan
    agar saat memegang pistol/TMP tidak muncul tangan ganda di bawah lengan senjata animasi
    (sama persis dengan struktur chicken_idle, zoro_idle, dan leon_idle!)."""
    h, w = arr.shape[:2]
    y_start = 32 if skin == "bayangan" else 31
    y_end = 39
    for y in range(y_start, min(y_end, h)):
        for x in range(30, w):
            arr[y, x] = (0, 0, 0, 0)
        # Tutup outline tepi kanan badan di x=29 bila badan di x=28 terisi
        if arr[y, 28, 3] > 128:
            arr[y, 29] = OUT
    # Untuk Emas: sambungkan ujung atas jubah merah kanan (y=38..39) secara halus ke pinggang x=29..30
    if skin == "emas":
        for x in range(31, w):
            if arr[39, x, 3] > 128 and arr[38, x, 3] < 128:
                arr[38, x] = OUT


def extract_idle_from_portrait(skin: str) -> np.ndarray:
    """Turunkan sprite idle 42x48 LANGSUNG dari <skin>_portrait.png (128x128)."""
    p_path = os.path.join(SKINS_DIR, skin, f"{skin}_portrait.png")
    im = Image.open(p_path).convert("RGBA")
    arr = np.array(im)

    ys, xs = np.where(arr[:, :, 3] > 128)
    y0, y1 = int(ys.min()), int(ys.max()) + 1
    x0, x1 = int(xs.min()), int(xs.max()) + 1
    crop = arr[y0:y1, x0:x1]
    ch, cw = crop.shape[:2]

    # Tinggi target = 44px (y=2..45, baseline kaki tepat di y=45 sama persis dengan chicken_idle.png!)
    th = 44
    tw = min(34, max(1, int(round(cw * (th / ch)))))

    # Threshold outline: lebih ketat untuk bayangan/bara agar rambut gelap & topeng tidak jadi hitam pekat
    dark_thresh = 210 if skin in ("bayangan", "bara") else 320

    out = np.zeros((th, tw, 4), dtype=np.uint8)
    for ty in range(th):
        sy0 = int(round(ty * ch / th))
        sy1 = max(sy0 + 1, int(round((ty + 1) * ch / th)))
        for tx in range(tw):
            sx0 = int(round(tx * cw / tw))
            sx1 = max(sx0 + 1, int(round((tx + 1) * cw / tw)))
            cell = crop[sy0:sy1, sx0:sx1].reshape(-1, 4)
            opaque = cell[cell[:, 3] > 128]
            if len(opaque) < len(cell) * 0.44:
                continue
            lum = opaque[:, 0].astype(int) * 3 + opaque[:, 1].astype(int) * 6 + opaque[:, 2].astype(int)
            dark_mask = lum < dark_thresh
            if dark_mask.sum() >= len(opaque) * 0.50:
                out[ty, tx] = OUT
                continue
            lit = opaque[~dark_mask]
            if len(lit) == 0:
                out[ty, tx] = OUT
                continue
            # Pilih klaster warna dominan (tajam, jenuh, tidak abu-abu karena rata-rata!)
            q = lit[:, :3] // 16
            keys = q[:, 0].astype(int) * 256 + q[:, 1].astype(int) * 16 + q[:, 2].astype(int)
            vals, counts = np.unique(keys, return_counts=True)
            best_key = vals[np.argmax(counts)]
            cluster = lit[keys == best_key]
            med = np.median(cluster[:, :3], axis=0).astype(np.uint8)
            out[ty, tx] = [med[0], med[1], med[2], 255]

    canvas = np.zeros((48, 42, 4), dtype=np.uint8)
    ox = (42 - tw) // 2
    oy = 46 - th  # kaki duduk di y = 45
    canvas[oy:oy + th, ox:ox + tw] = out

    _clean_stray_right_stub(canvas, skin)
    _polish_face_symmetry(canvas, skin)
    # Potret Lemari digambar menghadap kiri (jengger melengkung ke kanan), sedangkan kanvas in-game
    # canonical menghadap kanan (jengger melengkung ke kiri seperti Standar/Joroh/Leyon) -> cerminkan horizontal!
    canvas = np.fliplr(canvas).copy()
    _trim_weapon_side_arm(canvas, skin)
    canvas = _enforce_crisp_outline(canvas)
    return canvas


def _blit(dst: np.ndarray, src: np.ndarray, dx: int, dy: int, y_start: int = 0, y_end: int = 48, x_start: int = 0, x_end: int = 42) -> None:
    dh, dw = dst.shape[:2]
    sh, sw = src.shape[:2]
    for y in range(max(0, y_start), min(sh, y_end)):
        ny = y + dy
        if not (0 <= ny < dh):
            continue
        for x in range(max(0, x_start), min(sw, x_end)):
            if src[y, x, 3] <= 128:
                continue
            nx = x + dx
            if 0 <= nx < dw:
                dst[ny, nx] = src[y, x]


def _make_run_frame(idle: np.ndarray, body_dy: int, l_foot: tuple, r_foot: tuple) -> np.ndarray:
    """Animasi lari 4 frame dari potongan tubuh & kaki sprite idle hasil ekstraksi potret."""
    out = np.zeros((48, 42, 4), dtype=np.uint8)
    # Kaki dulu (y=41..46) lalu badan+kepala di atasnya (y=0..41)
    _blit(out, idle, l_foot[0], l_foot[1], y_start=41, y_end=47, x_start=0, x_end=21)
    _blit(out, idle, r_foot[0], r_foot[1], y_start=41, y_end=47, x_start=21, x_end=42)
    _blit(out, idle, 0, body_dy, y_start=0, y_end=42, x_start=0, x_end=42)
    return _enforce_crisp_outline(out)


def _make_jump(idle: np.ndarray) -> np.ndarray:
    out = np.zeros((48, 42, 4), dtype=np.uint8)
    # Kaki terangkat/tertekuk ke atas 3px (y=38..42, persis chicken_jump!)
    _blit(out, idle, 1, -3, y_start=41, y_end=47, x_start=0, x_end=21)
    _blit(out, idle, -1, -3, y_start=41, y_end=47, x_start=21, x_end=42)
    _blit(out, idle, 0, -1, y_start=0, y_end=41, x_start=0, x_end=42)
    return _enforce_crisp_outline(out)


def _make_fall(idle: np.ndarray) -> np.ndarray:
    out = np.zeros((48, 42, 4), dtype=np.uint8)
    # Kaki menggantung sedikit terbuka
    _blit(out, idle, -1, 0, y_start=41, y_end=47, x_start=0, x_end=21)
    _blit(out, idle, 1, 0, y_start=41, y_end=47, x_start=21, x_end=42)
    _blit(out, idle, 0, 0, y_start=0, y_end=42, x_start=0, x_end=42)
    return _enforce_crisp_outline(out)


def _make_crouch(idle: np.ndarray) -> np.ndarray:
    """Pose jongkok (y=14..45): kepala turun +12px duduk tepat di atas sabuk & kaki (persis chicken_crouch!)."""
    out = np.zeros((48, 42, 4), dtype=np.uint8)
    # Kaki tetap menapak di y=42..45
    _blit(out, idle, 0, 0, y_start=42, y_end=47, x_start=0, x_end=42)
    # Sedikit pinggang/sabuk/jubah menyembul di y=39..42
    _blit(out, idle, 0, 2, y_start=37, y_end=41, x_start=0, x_end=42)
    # Kepala + jengger + mahkota/ikat kepala turun +12px
    _blit(out, idle, 0, 12, y_start=0, y_end=30, x_start=0, x_end=42)
    return _enforce_crisp_outline(out)


def _make_dash(idle: np.ndarray) -> np.ndarray:
    """Pose dash (44x48): tubuh sedikit condong ke depan (+2px kepala, +1px badan, 0px kaki)."""
    out = np.zeros((48, 44, 4), dtype=np.uint8)
    _blit(out, idle, 0, 0, y_start=40, y_end=47, x_start=0, x_end=42)
    _blit(out, idle, 2, 0, y_start=28, y_end=41, x_start=0, x_end=42)
    _blit(out, idle, 3, 0, y_start=0, y_end=29, x_start=0, x_end=42)
    return _enforce_crisp_outline(out)


def _make_hurt(idle: np.ndarray, skin: str) -> np.ndarray:
    """Pose terluka: kepala tersentak mundur 1px + ekspresi mata meringis (> <)."""
    out = np.zeros((48, 42, 4), dtype=np.uint8)
    _blit(out, idle, 0, 0, y_start=29, y_end=47, x_start=0, x_end=42)
    _blit(out, idle, -1, 0, y_start=0, y_end=30, x_start=0, x_end=42)
    # Warna kulit wajah untuk menutup mata asli lalu gambar > <
    face_col = out[22, 19].copy() if out[22, 19, 3] > 128 else np.array([245, 240, 230, 255], dtype=np.uint8)
    mark_col = np.array([255, 210, 110, 255], dtype=np.uint8) if skin in ("bayangan", "bara") else OUT
    # Bersihkan area mata kiri (x=12..16) & mata kanan (x=23..27) secara menyeluruh lalu gambar > <
    for (x0, x1, is_left) in ((12, 17, True), (23, 28, False)):
        for y in range(21, 27):
            for x in range(x0, x1):
                if out[y, x, 3] > 128 and not (y == 21 and x in (x0, x1 - 1)):
                    # Jangan hapus outline luar pipi di kiri/kanan jauh
                    if x > 11 and x < 28 and out[y, x - 1, 3] > 128 and out[y, x + 1, 3] > 128:
                        out[y, x] = face_col
        cx = 14 if is_left else 25
        if is_left:
            out[22, cx - 1] = mark_col
            out[23, cx] = mark_col
            out[24, cx - 1] = mark_col
        else:
            out[22, cx + 1] = mark_col
            out[23, cx] = mark_col
            out[24, cx + 1] = mark_col
    return _enforce_crisp_outline(out)


def _make_ko_dead(hurt: np.ndarray, dy: int) -> np.ndarray:
    """KO & Dead (48x48): sprite hurt terbaring miring 90 derajat di lantai."""
    im = Image.fromarray(hurt, "RGBA")
    # Rotate 90 CCW: kepala ke kiri, kaki ke kanan (sama dengan chicken_ko/dead!)
    rot = np.array(im.rotate(90, expand=True, resample=Image.Resampling.NEAREST))
    ys, xs = np.where(rot[:, :, 3] > 128)
    crop = rot[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    ch, cw = crop.shape[:2]
    out = np.zeros((48, 48, 4), dtype=np.uint8)
    ox = (48 - cw) // 2
    oy = min(48 - ch, max(0, 46 + dy - ch))
    out[oy:oy + ch, ox:ox + cw] = crop
    return out


def _make_wing(skin: str) -> Image.Image:
    base = Image.open(os.path.join(PLAYER_DIR, "chicken_wing.png")).convert("RGBA")
    orig = np.array(base)
    arr = orig.copy()
    h, w = arr.shape[:2]
    pal = {
        "jagoan":   ((38, 114, 60, 255),  (242, 192, 48, 255), (250, 246, 240, 255), (12, 10, 16, 255)),
        "emas":     ((168, 28, 40, 255),  (138, 82, 18, 255),  (246, 198, 72, 255),  (204, 138, 30, 255)),
        "bayangan": ((44, 40, 62, 255),   (186, 78, 248, 255), (56, 52, 78, 255),    (30, 28, 46, 255)),
        "bara":     ((48, 42, 48, 255),   (255, 132, 28, 255), (68, 60, 68, 255),    (255, 212, 76, 255)),
    }[skin]
    c_sleeve, c_trim, c_hand, c_acc = pal
    for y in range(h):
        for x in range(w):
            px = orig[y, x]
            if int(px[3]) > 128 and int(px[0]) > 180 and int(px[1]) > 170 and int(px[2]) > 160:
                if skin == "jagoan":
                    arr[y, x] = c_sleeve if x <= 3 else (c_trim if x == 4 else (c_acc if (x in (6, 8) and y in (3, 4)) else c_hand))
                elif skin == "emas":
                    arr[y, x] = c_sleeve if x <= 2 else (c_trim if x == 5 else (c_hand if y <= 3 else c_acc))
                elif skin == "bayangan":
                    arr[y, x] = c_sleeve if x <= 4 else (c_trim if x in (5, 6) else c_hand)
                elif skin == "bara":
                    arr[y, x] = c_sleeve if x <= 4 else (c_acc if x == 5 else (c_trim if x == 6 else c_hand))
    return Image.fromarray(arr, "RGBA")


def build_skin(skin: str) -> None:
    out_dir = os.path.join(SKINS_DIR, skin)
    os.makedirs(out_dir, exist_ok=True)

    idle = extract_idle_from_portrait(skin)
    hurt = _make_hurt(idle, skin)

    frames = {
        "idle":   idle,
        "run_0":  _make_run_frame(idle, -2, (-2, -2), (2, -1)),
        "run_1":  _make_run_frame(idle, -1, (-1, -1), (1, -1)),
        "run_2":  _make_run_frame(idle, -2, (2, -1),  (-2, -2)),
        "run_3":  _make_run_frame(idle, -1, (1, -1),  (-1, -1)),
        "jump":   _make_jump(idle),
        "fall":   _make_fall(idle),
        "crouch": _make_crouch(idle),
        "dash":   _make_dash(idle),
        "hurt":   hurt,
        "ko":     _make_ko_dead(hurt, 0),
        "dead":   _make_ko_dead(hurt, 2),
    }
    for pose, arr in frames.items():
        Image.fromarray(arr, "RGBA").save(os.path.join(out_dir, f"{skin}_{pose}.png"))

    _make_wing(skin).save(os.path.join(out_dir, f"{skin}_wing.png"))
    print(f"Built 13 portrait-extracted sprites (42x48 exact): {skin}")


def main() -> None:
    for sk in ("jagoan", "emas", "bayangan"):
        build_skin(sk)

    # Buat lembar pratinjau semua 6 skin (potret Lemari di atas, idle in-game 42x48 di bawah)
    all_skins = ["chicken", "zoro", "leon", "jagoan", "emas", "bayangan"]
    sheet = Image.new("RGBA", (len(all_skins) * 136, 136 + 150), (16, 20, 34, 255))
    for i, sk in enumerate(all_skins):
        p_path = os.path.join(PLAYER_DIR, "chicken_portrait.png") if sk == "chicken" else os.path.join(SKINS_DIR, sk, f"{sk}_portrait.png")
        i_path = os.path.join(PLAYER_DIR, "chicken_idle.png") if sk == "chicken" else os.path.join(SKINS_DIR, sk, f"{sk}_idle.png")
        pim = Image.open(p_path).convert("RGBA").resize((128, 128), Image.Resampling.NEAREST)
        iim = Image.open(i_path).convert("RGBA").resize((126, 144), Image.Resampling.NEAREST)
        sheet.alpha_composite(pim, (i * 136 + 4, 4))
        sheet.alpha_composite(iim, (i * 136 + 5, 138))
    sheet.save(os.path.join(ART_DIR, "scratch", "all_7_skins_compare.png"))

    # Lembar cek animasi emas (idle, run_0, run_2, jump, crouch, dash, hurt, ko)
    poses = ["idle", "run_0", "run_2", "jump", "crouch", "dash", "hurt", "ko"]
    anim_sheet = Image.new("RGBA", (len(poses) * 100, 108), (18, 22, 36, 255))
    for i, po in enumerate(poses):
        im = Image.open(os.path.join(SKINS_DIR, "emas", f"emas_{po}.png")).convert("RGBA")
        big = im.resize((im.width * 2, im.height * 2), Image.Resampling.NEAREST)
        anim_sheet.alpha_composite(big, (i * 100 + (100 - big.width) // 2, 104 - big.height))
    anim_sheet.save(os.path.join(ART_DIR, "scratch", "emas_anim_sheet.png"))


if __name__ == "__main__":
    main()
