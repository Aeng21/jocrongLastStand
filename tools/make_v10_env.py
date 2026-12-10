"""
Generate pixel-art environment assets for V10 (4 new areas: pasar, pabrik, atap, markas).
Each area gets: floor_tile.png, platform_tile.png, and 4 iconic pixel-art props with 1px dark outlines!
"""
import os
from PIL import Image, ImageDraw

ROOT = r"d:\CODEX\projeck games\sonnet"
ENV_DIR = os.path.join(ROOT, "assets", "visuals", "env")
OL = (12, 12, 18, 255)


def save_img(area: str, name: str, img: Image.Image):
    d = os.path.join(ENV_DIR, area)
    os.makedirs(d, exist_ok=True)
    img.save(os.path.join(d, name))


# ========================== 1. PASAR MALAM ==========================
def make_pasar():
    # Floor tile 64x40: warm market paving blocks + damp puddle sheen + curb stone
    fl = Image.new("RGBA", (64, 40), (38, 28, 24, 255))
    d = ImageDraw.Draw(fl)
    d.rectangle([0, 0, 63, 2], fill=(92, 62, 46, 255))
    d.rectangle([0, 3, 63, 4], fill=(22, 16, 14, 255))
    for r in range(3):
        y0 = 6 + r * 11
        off = (r % 2) * 8
        for c in range(-1, 5):
            x0 = c * 16 + off
            col = (52, 38, 32, 255) if (c + r) % 2 == 0 else (44, 32, 28, 255)
            d.rectangle([x0 + 1, y0, x0 + 14, y0 + 8], fill=col)
            d.line([(x0 + 1, y0), (x0 + 14, y0)], fill=(70, 52, 42, 255))
            d.line([(x0 + 1, y0 + 9), (x0 + 14, y0 + 9)], fill=(26, 18, 16, 255))
    save_img("pasar", "floor_tile.png", fl)

    # Platform tile 48x10: bamboo/timber market stall deck with red-gold trim
    pl = Image.new("RGBA", (48, 10), (0, 0, 0, 0))
    d = ImageDraw.Draw(pl)
    d.rectangle([0, 0, 47, 8], fill=OL)
    d.rectangle([1, 1, 46, 7], fill=(96, 60, 38, 255))
    d.rectangle([1, 1, 46, 2], fill=(154, 102, 62, 255))
    d.rectangle([1, 6, 46, 7], fill=(60, 36, 24, 255))
    for x in range(0, 48, 12):
        d.line([(x, 1), (x, 7)], fill=(42, 24, 18, 255))
        d.rectangle([x + 2, 2, x + 5, 3], fill=(235, 118, 66, 255))  # festive accent rivets
    save_img("pasar", "platform_tile.png", pl)

    # Prop 1: Tenda Pasar Malam 96x64 (striped red-cream awning + counter + hanging goods + warm lamp)
    im = Image.new("RGBA", (96, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Interior shaded stall back
    d.rectangle([8, 16, 87, 63], fill=(32, 20, 18, 230))
    # Wooden support poles
    for px in (9, 84):
        d.rectangle([px - 1, 14, px + 3, 63], fill=OL)
        d.rectangle([px, 15, px + 2, 63], fill=(108, 68, 42, 255))
        d.line([(px, 15), (px, 63)], fill=(142, 96, 60, 255))
    # Hanging warung light bulb + warm cone
    d.line([(48, 18), (48, 25)], fill=OL)
    d.ellipse([44, 24, 52, 31], fill=(255, 224, 122, 255), outline=OL)
    # Hanging colorful goods (sachets / snacks)
    cols = [(228, 72, 64, 255), (245, 198, 76, 255), (92, 196, 124, 255), (96, 178, 238, 255)]
    for i in range(6):
        gx = 16 + i * 11
        if gx in (45, 49):
            continue
        d.rectangle([gx, 21, gx + 6, 30], fill=cols[i % len(cols)], outline=OL)
        d.line([(gx + 1, 22), (gx + 5, 22)], fill=(255, 245, 220, 255))
    # Wooden counter table (y=42..63)
    d.rectangle([10, 41, 85, 63], fill=OL)
    d.rectangle([11, 42, 84, 62], fill=(82, 50, 32, 255))
    d.rectangle([11, 42, 84, 46], fill=(138, 88, 52, 255))
    for bx in range(18, 82, 12):
        d.line([(bx, 47), (bx, 62)], fill=(54, 32, 20, 255))
    # Food jars on counter
    for jx, jc in [(20, (242, 184, 82, 255)), (32, (218, 74, 66, 255)), (64, (116, 198, 102, 255))]:
        d.rectangle([jx, 35, jx + 7, 41], fill=jc, outline=OL)
        d.rectangle([jx + 1, 34, jx + 6, 35], fill=(230, 232, 240, 255))
    # Striped red-and-cream awning roof (y=2..18)
    d.rectangle([2, 2, 93, 18], fill=OL)
    for s in range(9):
        sx = 3 + s * 10
        sc = (206, 56, 48, 255) if s % 2 == 0 else (238, 220, 184, 255)
        sc_hi = (238, 92, 78, 255) if s % 2 == 0 else (252, 242, 216, 255)
        sc_sh = (146, 34, 30, 255) if s % 2 == 0 else (188, 166, 130, 255)
        d.rectangle([sx, 3, min(sx + 9, 92), 17], fill=sc)
        d.rectangle([sx, 3, min(sx + 9, 92), 6], fill=sc_hi)
        d.rectangle([sx, 14, min(sx + 9, 92), 17], fill=sc_sh)
    save_img("pasar", "tenda.png", im)

    # Prop 2: Gerobak Bakso / Sate 54x42
    gb = Image.new("RGBA", (54, 42), (0, 0, 0, 0))
    d = ImageDraw.Draw(gb)
    # Push handles on left
    d.rectangle([0, 22, 8, 25], fill=OL)
    d.rectangle([1, 23, 7, 24], fill=(138, 92, 54, 255))
    # Main wooden cart body
    d.rectangle([7, 16, 49, 34], fill=OL)
    d.rectangle([8, 17, 48, 33], fill=(46, 118, 132, 255))  # iconic Indonesian blue-teal gerobak!
    d.rectangle([8, 17, 48, 20], fill=(74, 158, 172, 255))
    d.rectangle([10, 23, 46, 29], fill=(238, 224, 182, 255), outline=OL)  # signboard strip
    # Glass display box on top
    d.rectangle([10, 3, 46, 17], fill=OL)
    d.rectangle([11, 4, 45, 16], fill=(168, 214, 226, 180))
    d.line([(13, 6), (18, 14)], fill=(235, 248, 255, 220))
    d.rectangle([26, 9, 42, 15], fill=(188, 194, 204, 255), outline=OL)  # stainless soup pot
    # Roof cap
    d.rectangle([7, 0, 49, 4], fill=OL)
    d.rectangle([8, 1, 48, 3], fill=(214, 62, 52, 255))
    # Big spoked wheel + front stand
    d.ellipse([14, 27, 28, 41], fill=OL)
    d.ellipse([16, 29, 26, 39], fill=(92, 62, 42, 255))
    d.ellipse([19, 32, 23, 36], fill=(218, 178, 86, 255))
    d.rectangle([40, 34, 44, 41], fill=OL)
    d.rectangle([41, 34, 43, 40], fill=(92, 62, 42, 255))
    save_img("pasar", "gerobak.png", gb)

    # Prop 3: Lampion 18x24
    lp = Image.new("RGBA", (18, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(lp)
    d.line([(9, 0), (9, 3)], fill=OL)
    d.rectangle([5, 3, 12, 5], fill=(236, 188, 66, 255), outline=OL)
    d.ellipse([2, 5, 15, 17], fill=(224, 52, 44, 255), outline=OL)
    d.ellipse([5, 6, 12, 16], fill=(255, 118, 56, 255))
    d.ellipse([7, 8, 10, 14], fill=(255, 216, 110, 255))
    d.rectangle([5, 16, 12, 18], fill=(236, 188, 66, 255), outline=OL)
    d.rectangle([8, 18, 10, 23], fill=(236, 188, 66, 255))
    save_img("pasar", "lampion.png", lp)

    # Prop 4: Spanduk Pasar 80x24
    sp = Image.new("RGBA", (80, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(sp)
    d.rectangle([0, 2, 79, 21], fill=OL)
    d.rectangle([1, 3, 78, 20], fill=(208, 48, 42, 255))
    d.rectangle([2, 4, 77, 19], outline=(255, 214, 96, 255))
    # Stylized pixel blocks representing festive banner text
    for bx in range(8, 70, 8):
        d.rectangle([bx, 8, bx + 5, 15], fill=(255, 232, 140, 255))
        d.rectangle([bx + 1, 10, bx + 4, 13], fill=(208, 48, 42, 255))
    save_img("pasar", "spanduk.png", sp)


# ========================== 2. KAWASAN PABRIK ==========================
def make_pabrik():
    # Floor tile 64x40: industrial concrete + yellow/black hazard curb + iron drain grates
    fl = Image.new("RGBA", (64, 40), (34, 32, 28, 255))
    d = ImageDraw.Draw(fl)
    for x in range(0, 64, 8):
        c = (212, 158, 40, 255) if (x // 8) % 2 == 0 else (28, 26, 24, 255)
        d.rectangle([x, 0, x + 7, 3], fill=c)
    d.rectangle([0, 4, 63, 5], fill=(18, 16, 16, 255))
    for x in range(4, 60, 16):
        d.rectangle([x, 10, x + 12, 24], fill=(44, 42, 38, 255), outline=(24, 22, 20, 255))
        d.point((x + 2, 12), fill=(76, 72, 66, 255))
        d.point((x + 10, 12), fill=(76, 72, 66, 255))
    save_img("pabrik", "floor_tile.png", fl)

    # Platform tile 48x10: riveted steel girder with orange industrial stripe
    pl = Image.new("RGBA", (48, 10), (0, 0, 0, 0))
    d = ImageDraw.Draw(pl)
    d.rectangle([0, 0, 47, 8], fill=OL)
    d.rectangle([1, 1, 46, 7], fill=(64, 62, 60, 255))
    d.rectangle([1, 1, 46, 2], fill=(228, 146, 44, 255))
    for x in range(2, 46, 8):
        d.rectangle([x, 4, x + 4, 6], fill=(38, 36, 36, 255))
        d.point((x + 6, 5), fill=(116, 112, 106, 255))
    save_img("pabrik", "platform_tile.png", pl)

    # Prop 1: Cerobong Pabrik 44x140
    ch = Image.new("RGBA", (44, 140), (0, 0, 0, 0))
    d = ImageDraw.Draw(ch)
    d.polygon([(8, 4), (35, 4), (41, 139), (2, 139)], fill=OL)
    d.polygon([(9, 5), (34, 5), (40, 138), (3, 138)], fill=(66, 58, 52, 255))
    d.polygon([(9, 5), (17, 5), (14, 138), (3, 138)], fill=(92, 82, 74, 255))
    d.polygon([(28, 5), (34, 5), (40, 138), (30, 138)], fill=(44, 38, 34, 255))
    # Red & white aviation warning bands
    for by, bc in [(16, (196, 56, 46, 255)), (28, (212, 206, 196, 255)), (40, (196, 56, 46, 255))]:
        d.rectangle([8, by, 35, by + 8], fill=bc)
        d.line([(8, by), (35, by)], fill=OL)
    # Rim cap
    d.rectangle([4, 0, 39, 7], fill=OL)
    d.rectangle([5, 1, 38, 6], fill=(82, 74, 68, 255))
    d.rectangle([5, 1, 38, 2], fill=(122, 112, 102, 255))
    save_img("pabrik", "cerobong.png", ch)

    # Prop 2: Kontainer 76x42 (corrugated steel shipping container)
    kt = Image.new("RGBA", (76, 42), (0, 0, 0, 0))
    d = ImageDraw.Draw(kt)
    d.rectangle([0, 0, 75, 41], fill=OL)
    d.rectangle([1, 1, 74, 40], fill=(48, 76, 98, 255))
    d.rectangle([1, 1, 74, 4], fill=(82, 118, 144, 255))
    d.rectangle([1, 37, 74, 40], fill=(32, 48, 64, 255))
    for rx in range(6, 70, 6):
        d.rectangle([rx, 5, rx + 2, 36], fill=(34, 56, 74, 255))
        d.line([(rx + 3, 5), (rx + 3, 36)], fill=(70, 104, 130, 255))
    # Rust & industrial stencil stripe
    d.rectangle([10, 16, 30, 22], fill=(224, 146, 48, 255), outline=OL)
    save_img("pabrik", "kontainer.png", kt)

    # Prop 3: Pipa Uap 64x26
    pp = Image.new("RGBA", (64, 26), (0, 0, 0, 0))
    d = ImageDraw.Draw(pp)
    d.rectangle([0, 7, 63, 18], fill=OL)
    d.rectangle([0, 8, 63, 17], fill=(82, 76, 68, 255))
    d.rectangle([0, 8, 63, 10], fill=(128, 118, 106, 255))
    d.rectangle([0, 15, 63, 17], fill=(48, 44, 40, 255))
    for fx in (10, 50):
        d.rectangle([fx, 5, fx + 5, 20], fill=OL)
        d.rectangle([fx + 1, 6, fx + 4, 19], fill=(106, 98, 88, 255))
    # Red pressure wheel valve in center
    d.ellipse([26, 2, 38, 14], fill=(208, 54, 48, 255), outline=OL)
    d.ellipse([29, 5, 35, 11], fill=(56, 50, 46, 255), outline=OL)
    save_img("pabrik", "pipa.png", pp)

    # Prop 4: Crane / Gantry 60x96
    cr = Image.new("RGBA", (60, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(cr)
    for lx in (6, 48):
        d.rectangle([lx, 0, lx + 6, 95], fill=OL)
        d.rectangle([lx + 1, 1, lx + 5, 94], fill=(176, 126, 38, 255))
        d.line([(lx + 1, 1), (lx + 1, 94)], fill=(224, 176, 68, 255))
    for y in range(6, 90, 18):
        d.line([(11, y), (48, y + 16)], fill=OL, width=3)
        d.line([(11, y), (48, y + 16)], fill=(148, 106, 34, 255), width=1)
        d.line([(48, y), (11, y + 16)], fill=OL, width=3)
        d.line([(48, y), (11, y + 16)], fill=(148, 106, 34, 255), width=1)
    save_img("pabrik", "crane.png", cr)


# ========================== 3. ATAP GEDUNG ==========================
def make_atap():
    # Floor tile 64x40: concrete skyscraper roof deck + waterproof gravel + cyan edge trim
    fl = Image.new("RGBA", (64, 40), (30, 36, 48, 255))
    d = ImageDraw.Draw(fl)
    d.rectangle([0, 0, 63, 3], fill=(82, 98, 122, 255))
    d.rectangle([0, 4, 63, 5], fill=(18, 22, 32, 255))
    for x in range(0, 64, 32):
        d.line([(x, 6), (x, 39)], fill=(20, 24, 34, 255))
        d.rectangle([x + 4, 8, x + 28, 12], fill=(42, 50, 66, 255))
    save_img("atap", "floor_tile.png", fl)

    # Platform tile 48x10: sleek steel skybridge / AC duct walkway with cyan trim
    pl = Image.new("RGBA", (48, 10), (0, 0, 0, 0))
    d = ImageDraw.Draw(pl)
    d.rectangle([0, 0, 47, 8], fill=OL)
    d.rectangle([1, 1, 46, 7], fill=(52, 66, 84, 255))
    d.rectangle([1, 1, 46, 2], fill=(110, 232, 255, 255))
    for x in range(4, 46, 10):
        d.rectangle([x, 4, x + 6, 6], fill=(34, 44, 58, 255))
    save_img("atap", "platform_tile.png", pl)

    # Prop 1: Papan Reklame Neon 128x64
    rk = Image.new("RGBA", (128, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(rk)
    # Steel truss legs
    for lx in (18, 104):
        d.rectangle([lx, 46, lx + 6, 63], fill=OL)
        d.rectangle([lx + 1, 46, lx + 5, 63], fill=(64, 74, 92, 255))
    # Main billboard frame
    d.rectangle([4, 2, 123, 47], fill=OL)
    d.rectangle([6, 4, 121, 45], fill=(18, 26, 44, 255))
    d.rectangle([7, 5, 120, 44], outline=(110, 232, 255, 255))
    # Stylized neon rooster & coffee/ramen parodic pixel graphic!
    d.rectangle([14, 10, 44, 39], fill=(32, 20, 46, 255), outline=(255, 92, 148, 255))
    # Glowing steaming cup / emblem
    d.rectangle([20, 22, 38, 35], fill=(255, 211, 107, 255), outline=OL)
    d.rectangle([23, 14, 25, 19], fill=(110, 232, 255, 255))
    d.rectangle([28, 12, 30, 19], fill=(110, 232, 255, 255))
    d.rectangle([33, 15, 35, 19], fill=(110, 232, 255, 255))
    # Neon bar text lines on right side
    d.rectangle([52, 12, 112, 20], fill=(255, 92, 148, 255))
    d.rectangle([52, 25, 98, 30], fill=(110, 232, 255, 255))
    d.rectangle([52, 34, 86, 38], fill=(255, 211, 107, 255))
    save_img("atap", "reklame.png", rk)

    # Prop 2: Antena Pemancar 28x96
    an = Image.new("RGBA", (28, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(an)
    d.line([(14, 4), (6, 95)], fill=OL, width=3)
    d.line([(14, 4), (22, 95)], fill=OL, width=3)
    d.line([(14, 4), (6, 95)], fill=(96, 110, 134, 255), width=1)
    d.line([(14, 4), (22, 95)], fill=(96, 110, 134, 255), width=1)
    for y in range(20, 92, 14):
        hw = int(2 + (y / 96.0) * 8)
        d.line([(14 - hw, y), (14 + hw, y)], fill=(124, 140, 166, 255))
    # Satellite dish mounted mid-tower
    d.ellipse([16, 34, 26, 44], fill=(168, 182, 204, 255), outline=OL)
    d.ellipse([19, 37, 24, 42], fill=(96, 110, 134, 255))
    # Red beacon tip
    d.ellipse([11, 0, 17, 6], fill=(255, 62, 72, 255), outline=OL)
    save_img("atap", "antena.png", an)

    # Prop 3: Unit AC Atap 42x28
    ac = Image.new("RGBA", (42, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(ac)
    d.rectangle([0, 2, 41, 27], fill=OL)
    d.rectangle([1, 3, 40, 26], fill=(74, 86, 104, 255))
    d.rectangle([1, 3, 40, 6], fill=(112, 126, 148, 255))
    # Fan grate circle
    d.ellipse([5, 8, 21, 24], fill=(28, 34, 46, 255), outline=OL)
    d.line([(8, 11), (18, 21)], fill=(96, 112, 136, 255), width=2)
    d.line([(18, 11), (8, 21)], fill=(96, 112, 136, 255), width=2)
    # Vent slats on right
    for vy in range(9, 23, 3):
        d.line([(25, vy), (37, vy)], fill=(36, 42, 56, 255))
    save_img("atap", "ac_unit.png", ac)

    # Prop 4: Tangki Air 44x52
    tk = Image.new("RGBA", (44, 52), (0, 0, 0, 0))
    d = ImageDraw.Draw(tk)
    # Steel legs
    for lx in (10, 31):
        d.rectangle([lx, 32, lx + 3, 51], fill=OL)
        d.rectangle([lx + 1, 32, lx + 2, 51], fill=(82, 94, 112, 255))
    d.line([(11, 36), (32, 48)], fill=(64, 74, 90, 255))
    d.line([(32, 36), (11, 48)], fill=(64, 74, 90, 255))
    # Cylinder body
    d.rectangle([6, 10, 37, 33], fill=OL)
    d.rectangle([7, 11, 36, 32], fill=(92, 102, 118, 255))
    d.rectangle([7, 11, 14, 32], fill=(124, 136, 154, 255))
    d.rectangle([29, 11, 36, 32], fill=(64, 72, 88, 255))
    for hy in (16, 26):
        d.line([(7, hy), (36, hy)], fill=(42, 48, 60, 255))
    # Cone roof
    d.polygon([(4, 11), (22, 1), (39, 11)], fill=OL)
    d.polygon([(6, 10), (22, 2), (37, 10)], fill=(76, 86, 104, 255))
    save_img("atap", "tangki.png", tk)


# ========================== 4. MARKAS PUSAT ==========================
def make_markas():
    # Floor tile 64x40: armored bunker alloy floor + glowing crimson/gold hazard lane
    fl = Image.new("RGBA", (64, 40), (26, 20, 24, 255))
    d = ImageDraw.Draw(fl)
    d.rectangle([0, 0, 63, 2], fill=(156, 46, 56, 255))
    d.rectangle([0, 3, 63, 4], fill=(14, 10, 14, 255))
    for x in range(0, 64, 16):
        d.rectangle([x + 2, 6, x + 10, 8], fill=(214, 164, 42, 255))
        d.rectangle([x, 12, x + 15, 36], fill=(34, 26, 32, 255), outline=(18, 14, 18, 255))
    save_img("markas", "floor_tile.png", fl)

    # Platform tile 48x10: tactical alloy deck with crimson laser trim
    pl = Image.new("RGBA", (48, 10), (0, 0, 0, 0))
    d = ImageDraw.Draw(pl)
    d.rectangle([0, 0, 47, 8], fill=OL)
    d.rectangle([1, 1, 46, 7], fill=(58, 34, 42, 255))
    d.rectangle([1, 1, 46, 2], fill=(240, 68, 82, 255))
    for x in range(4, 46, 12):
        d.rectangle([x, 4, x + 6, 6], fill=(32, 18, 24, 255))
        d.point((x + 8, 5), fill=(255, 204, 96, 255))
    save_img("markas", "platform_tile.png", pl)

    # Prop 1: Panel Dinding Logam 96x128
    wd = Image.new("RGBA", (96, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(wd)
    d.rectangle([0, 0, 95, 127], fill=OL)
    d.rectangle([2, 2, 93, 125], fill=(36, 26, 32, 255))
    d.rectangle([4, 4, 91, 123], outline=(62, 42, 52, 255))
    # Armored ribs & vents
    for vy in (16, 56, 96):
        d.rectangle([8, vy, 87, vy + 18], fill=(26, 18, 24, 255), outline=(54, 36, 44, 255))
        for sy in range(vy + 4, vy + 15, 4):
            d.line([(12, sy), (83, sy)], fill=(48, 32, 40, 255))
    # Crimson status strip at top
    d.rectangle([10, 6, 85, 9], fill=(196, 44, 56, 255))
    save_img("markas", "panel_dinding.png", wd)

    # Prop 2: Monitor Komando 64x44
    mn = Image.new("RGBA", (64, 44), (0, 0, 0, 0))
    d = ImageDraw.Draw(mn)
    d.rectangle([0, 0, 63, 43], fill=OL)
    d.rectangle([2, 2, 61, 41], fill=(54, 46, 56, 255))
    d.rectangle([5, 5, 58, 34], fill=(12, 34, 42, 255), outline=OL)
    # Radar circle & tactical waveform
    d.ellipse([10, 9, 30, 29], outline=(66, 224, 192, 255))
    d.line([(20, 9), (20, 29)], fill=(34, 118, 108, 255))
    d.line([(10, 19), (30, 19)], fill=(34, 118, 108, 255))
    d.point((24, 14), fill=(255, 72, 82, 255))
    for ly, wlen in [(10, 18), (16, 14), (22, 20), (28, 10)]:
        d.rectangle([36, ly, 36 + wlen, ly + 2], fill=(82, 232, 206, 255))
    # Indicator LEDs below screen
    for i, lc in enumerate([(255, 68, 76, 255), (255, 204, 72, 255), (86, 232, 138, 255)]):
        d.rectangle([8 + i * 7, 37, 12 + i * 7, 39], fill=lc)
    save_img("markas", "monitor.png", mn)

    # Prop 3: Lampu Sirene Merah 24x24
    sr = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(sr)
    d.rectangle([4, 14, 19, 21], fill=OL)
    d.rectangle([5, 15, 18, 20], fill=(74, 78, 92, 255))
    d.ellipse([5, 3, 18, 16], fill=(224, 38, 48, 255), outline=OL)
    d.ellipse([8, 5, 14, 11], fill=(255, 148, 132, 255))
    save_img("markas", "sirene.png", sr)

    # Prop 4: Pilar Baja Markas 28x128
    pl2 = Image.new("RGBA", (28, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(pl2)
    d.rectangle([2, 0, 25, 127], fill=OL)
    d.rectangle([4, 0, 23, 127], fill=(48, 42, 50, 255))
    d.rectangle([4, 0, 8, 127], fill=(72, 64, 76, 255))
    d.rectangle([19, 0, 23, 127], fill=(30, 24, 32, 255))
    # Vertical glowing crimson power conduit
    d.rectangle([12, 8, 15, 120], fill=(18, 12, 16, 255))
    for y in range(12, 118, 16):
        d.rectangle([13, y, 14, y + 8], fill=(242, 62, 76, 255))
    save_img("markas", "pilar.png", pl2)


if __name__ == "__main__":
    make_pasar()
    make_pabrik()
    make_atap()
    make_markas()
    print("Generated all V10 environment sprites for pasar, pabrik, atap, markas!")
