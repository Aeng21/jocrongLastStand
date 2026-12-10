#!/usr/bin/env python3
"""Potong sprite sheet dari Gemini (background hijau #00FF00) jadi sprite satuan transparan.

Contoh:
  python tools/slice_assets.py incoming/polisi.jfif --names polisi_patroli,polisi_pistol,polisi_riot \
      --out assets/enemies --height 48
  python tools/slice_assets.py incoming/ayam.jfif --names ayam --out assets/player --scale 0.043

Urutan --names = urutan baca sprite di sheet: baris atas ke bawah, tiap baris kiri ke kanan.
Semua sprite dalam satu sheet memakai SKALA YANG SAMA (ukuran relatifnya terjaga).
--height  : tinggi sprite TERTINGGI di sheet (px). Skala dihitung otomatis dan dicetak.
--scale   : pakai skala tetap (mis. skala yang sama dengan sheet lain supaya ukuran antar-sheet konsisten).
--colors  : jumlah warna palet (default 32) supaya hasil benar-benar pixel art bersih.
Tanpa --names: sprite diberi nama sheet_00, sheet_01, ... dan hanya pratinjau yang dibuat bila --dry.
"""
import argparse
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

KEY = np.array([0, 255, 0], dtype=np.float32)


def chroma_mask(rgb: np.ndarray, tol: float) -> np.ndarray:
    """True = piksel objek (bukan background hijau)."""
    f = rgb.astype(np.float32)
    dist = np.linalg.norm(f - KEY, axis=2)
    # hijau dominan (G jauh di atas R dan B) juga dianggap background (noise JPEG)
    greenish = (f[..., 1] - np.maximum(f[..., 0], f[..., 2])) > 70
    return ~((dist < tol) | greenish)


def despill(rgb: np.ndarray) -> np.ndarray:
    """Buang sisa semburat hijau di tepi objek."""
    out = rgb.astype(np.int16)
    cap = np.maximum(out[..., 0], out[..., 2])
    out[..., 1] = np.minimum(out[..., 1], cap + 25)
    return out.clip(0, 255).astype(np.uint8)


def find_sprites(mask: np.ndarray, merge: int, min_area: int):
    """Kembalikan list bbox (y0,y1,x0,x1) per sprite, terurut baris lalu kiri-kanan."""
    grown = ndimage.binary_dilation(mask, iterations=merge) if merge > 0 else mask
    lab, n = ndimage.label(grown)
    boxes = []
    for i, sl in enumerate(ndimage.find_objects(lab), start=1):
        area = int((mask[sl] & (lab[sl] == i)).sum())
        if area < min_area:
            continue
        boxes.append((sl[0].start, sl[0].stop, sl[1].start, sl[1].stop, area))
    if not boxes:
        return []
    # kelompokkan per baris berdasar tumpang-tindih vertikal
    boxes.sort(key=lambda b: b[0])
    rows, cur = [], [boxes[0]]
    for b in boxes[1:]:
        row_bottom = max(x[1] for x in cur)
        row_top = min(x[0] for x in cur)
        overlap = min(row_bottom, b[1]) - max(row_top, b[0])
        if overlap > 0.3 * min(b[1] - b[0], row_bottom - row_top):
            cur.append(b)
        else:
            rows.append(cur)
            cur = [b]
    rows.append(cur)
    ordered = []
    for r in rows:
        ordered += sorted(r, key=lambda b: b[2])
    return [b[:4] for b in ordered]


def build_palette(rgba: np.ndarray, colors: int) -> np.ndarray:
    """Palet dari gambar RESOLUSI PENUH (piksel opak saja) supaya warna kecil (paruh, kaki) tidak hilang.
    Warna dikelompokkan ke kotak 4-bit per kanal; ambil kotak terpadat, warna = rata-rata isi kotak."""
    px = rgba[rgba[..., 3] > 128][:, :3].astype(np.int32)
    if len(px) == 0:
        return np.zeros((1, 3), np.uint8)
    key = ((px[:, 0] >> 4) << 8) | ((px[:, 1] >> 4) << 4) | (px[:, 2] >> 4)
    uniq, inv, cnt = np.unique(key, return_inverse=True, return_counts=True)
    top = np.argsort(-cnt)[:colors]
    pal = np.zeros((len(top), 3), np.uint8)
    for i, t in enumerate(top):
        pal[i] = px[inv == t].mean(axis=0).round()
    return pal


def to_pixel_art(rgba: np.ndarray, scale: float, colors: int) -> Image.Image:
    img = Image.fromarray(rgba, "RGBA")
    pal = build_palette(rgba, colors).astype(np.int32)
    w, h = img.size
    nw, nh = max(1, round(w * scale)), max(1, round(h * scale))
    small = np.array(img.resize((nw, nh), Image.BOX))
    alpha = np.where(small[..., 3] >= 128, 255, 0).astype(np.uint8)
    flat = small[..., :3].reshape(-1, 3).astype(np.int32)
    d = ((flat[:, None, :] - pal[None, :, :]) ** 2).sum(axis=2)
    out = pal[d.argmin(axis=1)].astype(np.uint8).reshape(nh, nw, 3)
    res = np.dstack([out, alpha])
    res[alpha == 0] = 0
    return Image.fromarray(res, "RGBA")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("sheet")
    ap.add_argument("--names", default="", help="nama file per sprite, dipisah koma")
    ap.add_argument("--out", default="assets/out")
    ap.add_argument("--height", type=float, help="tinggi sprite tertinggi (px)")
    ap.add_argument("--scale", type=float, help="skala tetap (menimpa --height)")
    ap.add_argument("--colors", type=int, default=32)
    ap.add_argument("--tol", type=float, default=140, help="toleransi jarak ke hijau kunci")
    ap.add_argument("--merge", type=int, default=6, help="piksel dilasi untuk menyatukan bagian sprite")
    ap.add_argument("--min-area", type=int, default=400)
    ap.add_argument("--pad", type=int, default=0, help="padding transparan di tiap sisi (px hasil)")
    ap.add_argument("--dry", action="store_true", help="hanya laporkan sprite yang terdeteksi")
    a = ap.parse_args()

    src = Image.open(a.sheet).convert("RGB")
    rgb = np.array(src)
    mask = chroma_mask(rgb, a.tol)
    boxes = find_sprites(mask, a.merge, a.min_area)
    names = [n.strip() for n in a.names.split(",") if n.strip()]
    base = os.path.splitext(os.path.basename(a.sheet))[0]
    print(f"{a.sheet}: {src.size[0]}x{src.size[1]}, terdeteksi {len(boxes)} sprite")
    for i, (y0, y1, x0, x1) in enumerate(boxes):
        print(f"  #{i}: x={x0}..{x1} y={y0}..{y1} ({x1 - x0}x{y1 - y0})")
    if names and len(names) != len(boxes):
        sys.exit(f"ERROR: --names berisi {len(names)} nama tapi terdeteksi {len(boxes)} sprite. "
                 f"Cek hasil Gemini (sprite menempel/terpisah?) atau ubah --merge / --min-area.")
    if a.dry or not boxes:
        return
    if not names:
        names = [f"{base}_{i:02d}" for i in range(len(boxes))]

    tallest = max(b[1] - b[0] for b in boxes)
    if a.scale:
        scale = a.scale
    elif a.height:
        scale = a.height / tallest
    else:
        sys.exit("ERROR: beri --height atau --scale")
    print(f"skala = {scale:.5f} (pakai --scale {scale:.5f} untuk sheet lain agar ukurannya konsisten)")

    os.makedirs(a.out, exist_ok=True)
    clean = despill(rgb)
    for name, (y0, y1, x0, x1) in zip(names, boxes):
        rgba = np.dstack([clean[y0:y1, x0:x1], (mask[y0:y1, x0:x1] * 255).astype(np.uint8)])
        spr = to_pixel_art(rgba, scale, a.colors)
        bb = spr.getbbox()
        if bb:
            spr = spr.crop(bb)
        if a.pad:
            canvas = Image.new("RGBA", (spr.width + 2 * a.pad, spr.height + 2 * a.pad), (0, 0, 0, 0))
            canvas.paste(spr, (a.pad, a.pad))
            spr = canvas
        path = os.path.join(a.out, name + ".png")
        spr.save(path)
        print(f"  -> {path} ({spr.width}x{spr.height})")


if __name__ == "__main__":
    main()
