"""Generate 32 clear, recognizable 32x32 pixel-art achievement icons built directly
from actual in-game sprites (boss portraits, chicken skins, weapons, items, Rupiah, merchant).
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "visuals" / "ui" / "achievements"
OUT.mkdir(parents=True, exist_ok=True)

DARK = (11, 13, 20, 255)
GOLD = (255, 211, 107, 255)
GOLD_HI = (255, 244, 196, 255)
GOLD_DK = (176, 118, 30, 255)
RED = (230, 66, 76, 255)
RED_HI = (255, 136, 142, 255)
ORANGE = (255, 147, 64, 255)
EMBER = (217, 74, 38, 255)
CYAN = (110, 232, 255, 255)
CYAN_DK = (36, 134, 178, 255)
GREEN = (101, 232, 140, 255)
GREEN_DK = (36, 128, 72, 255)
PURPLE = (196, 142, 255, 255)
WHITE = (245, 248, 255, 255)

# Crisp pixel bitmap font (height 5px, variable width 3-5px) for razor-sharp badges
FONT_3X5 = {
    "0": ["111", "101", "101", "101", "111"],
    "1": ["010", "110", "010", "010", "111"],
    "2": ["111", "001", "111", "100", "111"],
    "3": ["111", "001", "111", "001", "111"],
    "4": ["101", "101", "111", "001", "001"],
    "5": ["111", "100", "111", "001", "111"],
    "6": ["111", "100", "111", "101", "111"],
    "7": ["111", "001", "010", "010", "010"],
    "8": ["111", "101", "111", "101", "111"],
    "9": ["111", "101", "111", "001", "111"],
    "W": ["10001", "10001", "10101", "11011", "10001"],
    "X": ["101", "101", "010", "101", "101"],
    "M": ["10001", "11011", "10101", "10001", "10001"],
    "A": ["010", "101", "111", "101", "101"],
    "K": ["101", "110", "100", "110", "101"],
    "O": ["111", "101", "101", "101", "111"],
}


def load_sprite(rel: str) -> Image.Image:
    im = Image.open(ROOT / "assets" / "visuals" / rel).convert("RGBA")
    bbox = im.getbbox()
    return im.crop(bbox) if bbox else im


def fit(im: Image.Image, max_w: int, max_h: int) -> Image.Image:
    w, h = im.size
    if w <= 0 or h <= 0:
        return im
    scale = min(max_w / w, max_h / h)
    nw = max(1, int(round(w * scale)))
    nh = max(1, int(round(h * scale)))
    # Use NEAREST for small pixel sprites, BOX/LANCZOS only for huge downscales (>2.5x) then sharpen alpha
    if scale >= 0.45:
        return im.resize((nw, nh), Image.Resampling.NEAREST)
    out = im.resize((nw, nh), Image.Resampling.LANCZOS)
    px = out.load()
    for y in range(nh):
        for x in range(nw):
            r, g, b, a = px[x, y]
            px[x, y] = (r, g, b, 255) if a >= 110 else (0, 0, 0, 0)
    return out


def paste_center(canvas: Image.Image, im: Image.Image, cx: int = 16, cy: int = 16) -> None:
    x = cx - im.width // 2
    y = cy - im.height // 2
    canvas.alpha_composite(im, (x, y))


def add_glow(canvas: Image.Image, cx: int, cy: int, radius: int, color: tuple) -> None:
    g = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    px = g.load()
    for y in range(canvas.height):
        for x in range(canvas.width):
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            if d < radius:
                a = int(color[3] * (1.0 - d / radius) ** 1.3)
                if a > 0:
                    px[x, y] = (color[0], color[1], color[2], a)
    canvas.alpha_composite(g)


def draw_flames(canvas: Image.Image, color_outer=EMBER, color_mid=ORANGE, color_in=GOLD) -> None:
    d = ImageDraw.Draw(canvas)
    # Pixel flame tongues rising behind subject
    tongues = [(5, 29, 7, 15), (10, 30, 12, 9), (16, 30, 16, 6), (22, 30, 20, 10), (26, 29, 25, 16)]
    for x0, y0, xt, yt in tongues:
        d.polygon([(x0 - 4, y0), (xt, yt), (x0 + 4, y0)], fill=color_outer)
        d.polygon([(x0 - 2, y0), (xt, yt + 4), (x0 + 2, y0)], fill=color_mid)
        d.polygon([(x0 - 1, y0), (xt, yt + 8), (x0 + 1, y0)], fill=color_in)


def draw_text_badge(canvas: Image.Image, txt: str, x_right: int = 31, y_bot: int = 31,
                    fg=GOLD_HI, bg=(14, 18, 30, 245), border=GOLD) -> None:
    widths = [len(FONT_3X5[ch][0]) if ch in FONT_3X5 else 3 for ch in txt]
    w_txt = sum(widths) + max(0, len(txt) - 1)
    bw = w_txt + 4
    bh = 9
    x0 = max(0, x_right - bw + 1)
    y0 = max(0, y_bot - bh + 1)
    d = ImageDraw.Draw(canvas)
    d.rectangle([x0, y0, x0 + bw - 1, y0 + bh - 1], fill=bg, outline=border)
    cx = x0 + 2
    cy = y0 + 2
    for ch, gw in zip(txt, widths):
        pat = FONT_3X5.get(ch)
        if pat:
            for ry, row in enumerate(pat):
                for rx, c in enumerate(row):
                    if c == "1" and 0 <= cx + rx < 32 and 0 <= cy + ry < 32:
                        canvas.putpixel((cx + rx, cy + ry), fg)
        cx += gw + 1


def draw_check_badge(canvas: Image.Image, x0: int = 21, y0: int = 21) -> None:
    d = ImageDraw.Draw(canvas)
    d.rectangle([x0, y0, x0 + 9, y0 + 9], fill=(12, 42, 24, 245), outline=GREEN)
    pts = [(x0 + 2, y0 + 5), (x0 + 3, y0 + 6), (x0 + 4, y0 + 7),
           (x0 + 5, y0 + 6), (x0 + 6, y0 + 5), (x0 + 7, y0 + 4), (x0 + 8, y0 + 3)]
    for px, py in pts:
        canvas.putpixel((px, py), GREEN)
        canvas.putpixel((px, py - 1), (185, 255, 206, 255))


def draw_crown(canvas: Image.Image, cx: int = 16, y0: int = 1, col=GOLD, hi=GOLD_HI, gem=RED) -> None:
    rows = [
        "x...xx...x",
        "Gx.xGGx.xG",
        "GGxxGGxxGG",
        "GGGGGGGGGG",
        "GGgGggGgGG",
        ".GGGGGGGG.",
        ".xxxxxxxx.",
    ]
    pal = {"x": DARK, "G": col, "g": gem}
    ox = cx - 5
    for ry, r in enumerate(rows):
        for rx, c in enumerate(r):
            if c in pal and 0 <= ox + rx < 32 and 0 <= y0 + ry < 32:
                canvas.putpixel((ox + rx, y0 + ry), pal[c])
    # Highlight top tips
    for tx in (0, 4, 5, 9):
        if 0 <= ox + tx < 32 and 0 <= y0 + 1 < 32:
            canvas.putpixel((ox + tx, y0 + 1), hi)


def draw_star(canvas: Image.Image, cx: int, cy: int, col=GOLD_HI) -> None:
    for dx, dy in [(0, 0), (-1, 0), (1, 0), (0, -1), (0, 1)]:
        if 0 <= cx + dx < 32 and 0 <= cy + dy < 32:
            canvas.putpixel((cx + dx, cy + dy), col)


def draw_trophy(canvas: Image.Image, main_col, hi_col, dk_col, base_col=RED) -> None:
    rows = [
        "....xxxxxxxxxxxx....",
        "..xxHHHHHHHHHHHHxx..",
        ".xHxHHHHHHHHHHHHxHx.",
        ".xHxMMMMMMMMMMMMxHx.",
        ".xHxMMHHHHHHHHMMxHx.",
        "..xxMMMMMMMMMMMMxx..",
        "...xMMMMMMMMMMMMx...",
        "....xDDDDDDDDDDx....",
        ".....xxDDDDDDxx.....",
        ".......xDDDDx.......",
        ".......xMMMMx.......",
        "......xMMMMMMx......",
        "....xxBBBBBBBBxx....",
        "...xBBBBBBBBBBBBx...",
        "...xxxxxxxxxxxxxx...",
    ]
    pal = {"x": DARK, "H": hi_col, "M": main_col, "D": dk_col, "B": base_col}
    ox = 6
    oy = 8
    for ry, r in enumerate(rows):
        for rx, c in enumerate(r):
            if c in pal:
                canvas.putpixel((ox + rx, oy + ry), pal[c])


def draw_infinity(canvas: Image.Image, cy: int = 12, hi=GOLD, mid=ORANGE, dk=EMBER) -> None:
    rows = [
        "...xxxx......xxxx...",
        "..xHHHHx....xHHHHx..",
        ".xHMMMMHx..xHMMMMHx.",
        "xHM....MHxxHM....MHx",
        "xHM.....MHHM.....MHx",
        "xDM.....MHHM.....MDx",
        "xDM....MHxxHM....MDx",
        ".xDMMMMHx..xHMMMMDx.",
        "..xDDDDx....xDDDDx..",
        "...xxxx......xxxx...",
    ]
    pal = {"x": DARK, "H": hi, "M": mid, "D": dk}
    ox = 6
    oy = cy - 5
    for ry, r in enumerate(rows):
        for rx, c in enumerate(r):
            if c in pal and 0 <= oy + ry < 32:
                canvas.putpixel((ox + rx, oy + ry), pal[c])


def draw_x_slash(canvas: Image.Image, col=RED) -> None:
    d = ImageDraw.Draw(canvas)
    d.line([(4, 4), (27, 27)], fill=DARK, width=5)
    d.line([(27, 4), (4, 27)], fill=DARK, width=5)
    d.line([(5, 5), (26, 26)], fill=col, width=3)
    d.line([(26, 5), (5, 26)], fill=col, width=3)


def make_all() -> dict[str, Image.Image]:
    # Preload real in-game sprites
    sp_chick = load_sprite("player/chicken_portrait.png")
    sp_ko = load_sprite("player/chicken_ko.png")
    sp_jagoan = load_sprite("player/skins/jagoan/jagoan_portrait.png")
    sp_emas = load_sprite("player/skins/emas/emas_portrait.png")
    sp_bayangan = load_sprite("player/skins/bayangan/bayangan_portrait.png")
    sp_fury = load_sprite("player/fury/chicken_fury_idle.png")
    sp_fury_blade = load_sprite("effects/fury/fury_blade.png")
    sp_warden = load_sprite("ui/boss_portraits/warden.png")
    sp_duelist = load_sprite("ui/boss_portraits/duelist.png")
    sp_queen = load_sprite("ui/boss_portraits/queen.png")
    sp_arch = load_sprite("ui/boss_portraits/architect.png")
    sp_matron = load_sprite("ui/boss_portraits/matron.png")
    sp_basic = load_sprite("enemies/basic.png")
    sp_bloater = load_sprite("enemies/bloater.png")
    sp_shield = load_sprite("weapons/player_shield.png")
    sp_knife = load_sprite("weapons/weapon_knife.png")
    sp_handgun = load_sprite("weapons/weapon_handgun.png")
    sp_sniper = load_sprite("weapons/weapon_sniper.png")
    sp_tmp = load_sprite("weapons/weapon_tmp.png")
    sp_bazooka = load_sprite("weapons/bazooka.png")
    sp_rocket = load_sprite("weapons/rocket.png")
    sp_frag = load_sprite("items/pickup_frag.png")
    sp_rupiah = load_sprite("currency/rupiah_stack.png")
    sp_merchant = load_sprite("env/merchant.png")

    icons: dict[str, Image.Image] = {}

    # 1. tutorial — Ayam Standar + centang hijau selesai latihan
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 15, 16, 14, (101, 232, 140, 65))
    paste_center(im, fit(sp_chick, 26, 26), 14, 15)
    draw_check_badge(im, 20, 20)
    icons["tutorial"] = im

    # 2. first_boss — Warden dikalahkan (Warden + lencana KO merah tegas)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 15, 15, 14, (230, 66, 76, 80))
    paste_center(im, fit(sp_warden, 26, 26), 14, 14)
    draw_text_badge(im, "KO", 31, 31, WHITE, (96, 16, 24, 250), RED)
    icons["first_boss"] = im

    # 3. boss_hunter — Pemburu 5 Boss (Warden + Matron + badge 5)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 16, 15, (255, 147, 64, 70))
    paste_center(im, fit(sp_matron, 22, 16), 21, 10)
    paste_center(im, fit(sp_warden, 22, 22), 11, 18)
    draw_text_badge(im, "5", 31, 31, GOLD_HI, (34, 16, 18, 245), RED)
    icons["boss_hunter"] = im

    # 4. conqueror — Sang Penakluk 10 Boss (Architect + Mahkota Emas + 10)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 17, 15, (255, 211, 107, 85))
    paste_center(im, fit(sp_arch, 24, 24), 15, 18)
    draw_crown(im, 15, 1)
    draw_text_badge(im, "10", 31, 31, GOLD_HI, (34, 24, 10, 245), GOLD)
    icons["conqueror"] = im

    # 5. clear_easy — Tamat Easy (Piala Hijau Zamrud + 50)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 15, 15, (101, 232, 140, 80))
    draw_trophy(im, GREEN, (195, 255, 212, 255), GREEN_DK, (28, 92, 54, 255))
    draw_text_badge(im, "50", 31, 31, (195, 255, 212, 255), (14, 38, 24, 245), GREEN)
    icons["clear_easy"] = im

    # 6. clear_normal — Tamat Normal (Piala Perak-Biru Berkilau + 2 bintang, TANPA spoiler skin!)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 15, 15, (110, 210, 255, 90))
    draw_trophy(im, (132, 206, 255, 255), (235, 248, 255, 255), (56, 114, 168, 255), (36, 62, 108, 255))
    draw_star(im, 6, 6, WHITE)
    draw_star(im, 26, 6, GOLD_HI)
    draw_text_badge(im, "50", 31, 31, GOLD_HI, (18, 30, 52, 245), CYAN)
    icons["clear_normal"] = im

    # 7. clear_hard — Tamat Hardcore (Piala Emas Agung Bermahkota + kilau merah-emas, TANPA spoiler skin!)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 16, 16, (230, 66, 76, 115))
    # Lidah api piksel meruncing & percikan bara di sisi piala
    for fx, tip_y in ((5, 13), (26, 13), (9, 10), (22, 10)):
        im.putpixel((fx, tip_y), GOLD_HI)
        im.putpixel((fx, tip_y + 1), ORANGE)
        for dx in (-1, 0, 1):
            im.putpixel((fx + dx, tip_y + 2), ORANGE if dx == 0 else RED)
            im.putpixel((fx + dx, tip_y + 3), GOLD if dx == 0 else EMBER)
            im.putpixel((fx + dx, tip_y + 4), ORANGE if dx == 0 else EMBER)
    draw_trophy(im, GOLD, GOLD_HI, GOLD_DK, (138, 24, 34, 255))
    draw_crown(im, 16, 1, GOLD, GOLD_HI, RED)
    draw_star(im, 4, 6, GOLD_HI)
    draw_star(im, 27, 6, GOLD_HI)
    draw_text_badge(im, "50", 31, 31, RED_HI, (48, 12, 16, 245), RED)
    icons["clear_hard"] = im

    # 8. endless_open — Buka Endless (Swarm Queen + simbol tak terhingga ∞)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 16, 15, (255, 147, 64, 80))
    paste_center(im, fit(sp_queen, 26, 20), 16, 12)
    draw_infinity(im, 24, GOLD, ORANGE, EMBER)
    icons["endless_open"] = im

    # 9. untouchable — Tak Tersentuh (Perisai bersinar cyan + badge 0 hit)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 15, 16, 15, (110, 232, 255, 105))
    paste_center(im, fit(sp_shield, 20, 26), 14, 16)
    draw_star(im, 8, 7, WHITE)
    draw_star(im, 23, 8, CYAN)
    draw_text_badge(im, "0", 31, 31, CYAN, (10, 28, 42, 245), CYAN)
    icons["untouchable"] = im

    # 10. dancer — Penari (Sayap dash bersinar melesat menghindari serangan + badge 5, TANPA spoiler skin!)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 15, 15, (186, 120, 255, 100))
    d = ImageDraw.Draw(im)
    # Garis kecepatan dash ungu-cyan
    for sy, x0, x1, col in (
        (8, 2, 12, PURPLE),
        (13, 1, 10, CYAN),
        (18, 3, 13, PURPLE),
        (23, 2, 9, (130, 80, 210, 255)),
    ):
        d.rectangle([x0, sy, x1, sy + 1], fill=col)
    # Sayap kilat piksel (simbol lincah & tak tersentuh)
    wing_rows = [
        "........xxxx....",
        "......xxWWWWx...",
        "....xxWWCCCCWx..",
        "...xWWCCCCCCWx..",
        "..xWCCCPPPPCCWx.",
        ".xWWCCPPPPPPWx..",
        "..xxWCCPPPPWx...",
        "....xxWCCPWx....",
        "......xxWWx.....",
        "........xx......",
    ]
    wpal = {"x": DARK, "W": WHITE, "C": CYAN, "P": PURPLE}
    for ry, row in enumerate(wing_rows):
        for rx, ch in enumerate(row):
            if ch in wpal:
                im.putpixel((12 + rx, 7 + ry), wpal[ch])
    draw_star(im, 25, 5, WHITE)
    draw_star(im, 11, 24, CYAN)
    draw_text_badge(im, "5", 31, 31, PURPLE, (28, 14, 46, 245), PURPLE)
    icons["dancer"] = im

    # 11. cold_hands — Tangan Dingin (Perisai + kilau es cyan + 10)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 15, 16, 15, (110, 232, 255, 115))
    d = ImageDraw.Draw(im)
    # Parry burst rays
    for a, b in [((4, 16), (27, 16)), ((15, 3), (15, 28)), ((7, 7), (23, 23)), ((23, 7), (7, 23))]:
        d.line([a, b], fill=(110, 232, 255, 150), width=1)
    paste_center(im, fit(sp_shield, 18, 25), 14, 16)
    draw_text_badge(im, "10", 31, 31, WHITE, (10, 32, 48, 245), CYAN)
    icons["cold_hands"] = im

    # 12. living_wall — Dinding Hidup (2 Perisai berdampingan berlapis emas + bintang)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 16, 15, (255, 211, 107, 90))
    sh_s = fit(sp_shield, 16, 24)
    paste_center(im, sh_s, 11, 16)
    paste_center(im, sh_s, 21, 16)
    draw_crown(im, 16, 1, CYAN, WHITE, GOLD)
    icons["living_wall"] = im

    # 13. headfirst — Kepala Dulu (Kepala musuh tepat di tengah bidikan merah)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 16, 14, (230, 66, 76, 80))
    # Crop upper half (head/helmet) of basic police grunt
    head_crop = sp_basic.crop((0, 0, sp_basic.width, max(1, int(sp_basic.height * 0.52))))
    paste_center(im, fit(head_crop, 20, 20), 16, 17)
    d = ImageDraw.Draw(im)
    d.ellipse([4, 4, 27, 27], outline=RED, width=2)
    d.line([(16, 1), (16, 9)], fill=RED, width=2)
    d.line([(16, 22), (16, 30)], fill=RED, width=2)
    d.line([(1, 16), (9, 16)], fill=RED, width=2)
    d.line([(22, 16), (30, 16)], fill=RED, width=2)
    d.rectangle([15, 15, 16, 16], fill=GOLD_HI)
    icons["headfirst"] = im

    # 14. one_bullet — Satu Peluru (Sniper + sinar cyan menembus 4 target merah)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 16, 14, (110, 232, 255, 70))
    paste_center(im, fit(sp_sniper, 28, 12), 16, 10)
    d = ImageDraw.Draw(im)
    d.line([(2, 23), (29, 23)], fill=CYAN, width=2)
    d.line([(2, 23), (29, 23)], fill=WHITE, width=1)
    for tx in (6, 12, 18, 24):
        d.ellipse([tx - 2, 20, tx + 2, 26], fill=RED, outline=DARK)
        im.putpixel((tx, 23), WHITE)
    icons["one_bullet"] = im

    # 15. wholesale — Borongan (Granat Frag di tengah ledakan + 6)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 15, 15, 15, (255, 147, 64, 120))
    d = ImageDraw.Draw(im)
    burst = [(15, 2), (19, 9), (28, 7), (22, 15), (29, 22), (19, 21), (15, 29), (11, 21), (2, 22), (8, 15), (3, 7), (11, 9)]
    d.polygon(burst, fill=EMBER)
    paste_center(im, fit(sp_frag, 18, 20), 15, 15)
    draw_text_badge(im, "6", 31, 31, GOLD_HI, (44, 16, 10, 245), ORANGE)
    icons["wholesale"] = im

    # 16. silence — Hening (Duelist + Pisau & Perisai di depan)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 16, 14, (110, 232, 255, 75))
    paste_center(im, fit(sp_duelist, 24, 24), 16, 13)
    paste_center(im, fit(sp_shield, 12, 18), 8, 22)
    paste_center(im, fit(sp_knife.rotate(30, expand=True), 16, 16), 23, 23)
    icons["silence"] = im

    # 17. old_pistol — Pistol Tua (Warden + Handgun emas di depan)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 16, 14, (255, 211, 107, 80))
    paste_center(im, fit(sp_warden, 24, 24), 13, 13)
    paste_center(im, fit(sp_handgun, 20, 14), 20, 23)
    icons["old_pistol"] = im

    # 18. pure — Tanpa Bazoka (Bazoka di dalam tanda larangan merah ⊘)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    paste_center(im, fit(sp_bazooka, 26, 14), 16, 16)
    d = ImageDraw.Draw(im)
    d.ellipse([2, 2, 29, 29], outline=DARK, width=5)
    d.ellipse([3, 3, 28, 28], outline=RED, width=3)
    d.line([(7, 7), (24, 24)], fill=DARK, width=5)
    d.line([(7, 7), (24, 24)], fill=RED, width=3)
    icons["pure"] = im

    # 19. fury_first — Jangan Panggil Aku... (Ayam Murka + kobaran api)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    draw_flames(im, EMBER, ORANGE, GOLD)
    paste_center(im, fit(sp_fury, 26, 26), 16, 17)
    icons["fury_first"] = im

    # 20. fury_50 — Ayam Goreng Marah (Ayam Murka + kobaran api + 50)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    draw_flames(im, RED, ORANGE, GOLD_HI)
    paste_center(im, fit(sp_fury, 24, 24), 14, 16)
    draw_text_badge(im, "50", 31, 31, GOLD_HI, (48, 12, 12, 245), ORANGE)
    icons["fury_50"] = im

    # 21. unstoppable — Tak Terbendung (Dua pedang Mode Murka asli bersilang + bara api piksel)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 17, 15, (255, 92, 38, 125))
    # Percikan bara api piksel rapi di belakang pedang
    for ex, ey, ec in (
        (6, 24, EMBER), (9, 27, ORANGE), (16, 28, GOLD), (23, 26, ORANGE), (26, 23, EMBER),
        (5, 11, ORANGE), (27, 10, ORANGE), (16, 4, GOLD_HI), (11, 6, RED), (21, 6, RED),
    ):
        im.putpixel((ex, ey), ec)
        if ey + 1 < 32:
            im.putpixel((ex, ey + 1), EMBER if ec == ORANGE else ec)
    # Dua pedang fury_blade.png asli (persis sama dengan yang dipakai saat Mode Murka!)
    b_right = sp_fury_blade.rotate(42, expand=True, resample=Image.Resampling.NEAREST)
    b_left = sp_fury_blade.transpose(Image.Transpose.FLIP_LEFT_RIGHT).rotate(-42, expand=True, resample=Image.Resampling.NEAREST)
    paste_center(im, fit(b_left, 25, 25), 14, 16)
    paste_center(im, fit(b_right, 25, 25), 18, 16)
    draw_star(im, 16, 4, GOLD_HI)
    icons["unstoppable"] = im

    # 22. rich — Orang Kaya Baru (Tumpukan Rupiah + kilau emas)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 16, 15, (255, 211, 107, 95))
    paste_center(im, fit(sp_rupiah, 26, 22), 16, 18)
    draw_star(im, 7, 7, GOLD_HI)
    draw_star(im, 25, 8, GOLD_HI)
    draw_star(im, 16, 5, WHITE)
    icons["rich"] = im

    # 23. maxed — Maksimal (Senjata TMP + 3 bintang emas + MAX)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 14, 15, (255, 211, 107, 95))
    paste_center(im, fit(sp_tmp, 26, 18), 16, 14)
    draw_star(im, 7, 5, GOLD_HI)
    draw_star(im, 16, 4, GOLD_HI)
    draw_star(im, 25, 5, GOLD_HI)
    draw_text_badge(im, "MAX", 31, 31, GOLD_HI, (38, 26, 8, 245), GOLD)
    icons["maxed"] = im

    # 24. loyal — Pelanggan Setia (Merchant + kilau Rupiah emas)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 16, 15, (110, 232, 255, 75))
    paste_center(im, fit(sp_merchant, 24, 28), 14, 16)
    paste_center(im, fit(sp_rupiah, 14, 12), 23, 24)
    draw_star(im, 24, 6, GOLD_HI)
    icons["loyal"] = im

    # 25. dont_stare — Jangan Menatapnya (Bazoka + Roket bersinar)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 16, 15, (255, 147, 64, 95))
    paste_center(im, fit(sp_bazooka, 28, 16), 16, 12)
    paste_center(im, fit(sp_rocket, 20, 10), 17, 24)
    draw_star(im, 6, 22, GOLD_HI)
    icons["dont_stare"] = im

    # 26. misstep — Salah Langkah (Ayam KO + badge W1 merah)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 16, 14, (230, 66, 76, 85))
    paste_center(im, fit(sp_ko, 26, 24), 15, 14)
    draw_text_badge(im, "W1", 31, 31, RED_HI, (48, 12, 16, 245), RED)
    icons["misstep"] = im

    # 27. backfire — Senjata Makan Tuan (Bloater meledak hijau-oranye)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 16, 15, (140, 255, 80, 115))
    d = ImageDraw.Draw(im)
    d.ellipse([2, 2, 29, 29], outline=(165, 255, 95, 210), width=2)
    paste_center(im, fit(sp_bloater, 24, 24), 16, 16)
    draw_star(im, 6, 6, ORANGE)
    draw_star(im, 26, 25, ORANGE)
    icons["backfire"] = im

    # 28. collector — Kolektor (3 kartu perk berwarna + badge 10)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 15, 15, (255, 211, 107, 75))
    d = ImageDraw.Draw(im)
    cards = [(3, 6, 13, 22, (20, 56, 78, 255), CYAN),
             (10, 4, 20, 20, (58, 42, 14, 255), GOLD),
             (17, 6, 27, 22, (64, 18, 26, 255), RED)]
    for x0, y0, x1, y1, bg, bd in cards:
        d.rectangle([x0, y0, x1, y1], fill=bg, outline=bd, width=1)
        d.rectangle([x0 + 3, y0 + 4, x1 - 3, y0 + 8], fill=bd)
        d.line([(x0 + 2, y0 + 11), (x1 - 2, y0 + 11)], fill=WHITE, width=1)
    draw_text_badge(im, "10", 31, 31, GOLD_HI, (24, 20, 42, 245), GOLD)
    icons["collector"] = im

    # 29. endless_30 — Bertahan (∞ cyan-oranye + 30)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 13, 14, (110, 232, 255, 80))
    draw_infinity(im, 11, WHITE, CYAN, CYAN_DK)
    draw_text_badge(im, "30", 31, 30, CYAN, (12, 26, 40, 245), CYAN)
    icons["endless_30"] = im

    # 30. endless_60 — Tak Ada Habisnya (∞ emas-oranye + 60)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 13, 15, (255, 147, 64, 95))
    draw_infinity(im, 11, GOLD_HI, ORANGE, EMBER)
    draw_text_badge(im, "60", 31, 30, GOLD_HI, (42, 22, 10, 245), ORANGE)
    icons["endless_60"] = im

    # 31. endless_100 — Abadi (∞ merah-emas berapi + mahkota + 100)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 14, 16, (230, 66, 76, 115))
    draw_crown(im, 16, 1, GOLD, GOLD_HI, RED)
    draw_infinity(im, 14, GOLD_HI, RED, (148, 22, 32, 255))
    draw_text_badge(im, "100", 31, 31, GOLD_HI, (48, 12, 16, 245), GOLD)
    icons["endless_100"] = im

    # 32. all_done — Semua Terbuka (Medali Mahkota Agung 100% bertahta permata, TANPA spoiler skin!)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    add_glow(im, 16, 16, 16, (255, 211, 107, 145))
    d = ImageDraw.Draw(im)
    # Lingkaran medali emas berlapis
    d.ellipse([3, 5, 28, 30], fill=(42, 24, 14, 255), outline=DARK, width=2)
    d.ellipse([4, 6, 27, 29], fill=(54, 30, 14, 255), outline=GOLD, width=2)
    d.ellipse([7, 9, 24, 26], fill=(32, 18, 16, 255), outline=GOLD_DK, width=1)
    # Bintang besar platinum-emas di tengah medali
    star_rows = [
        "....x....",
        "...xHx...",
        "xxxHGxxx.",
        "xHHGGGHx.",
        ".xGGGGx..",
        ".xGDGDx..",
        "xDx..xDx.",
        "xx....xx.",
    ]
    spal = {"x": DARK, "H": GOLD_HI, "G": GOLD, "D": GOLD_DK}
    for ry, row in enumerate(star_rows):
        for rx, ch in enumerate(row):
            if ch in spal:
                im.putpixel((12 + rx, 14 + ry), spal[ch])
    # Mahkota agung bertengger di puncak medali + kilau 4 sudut
    draw_crown(im, 16, 2, GOLD, GOLD_HI, RED)
    draw_star(im, 4, 6, GOLD_HI)
    draw_star(im, 27, 6, GOLD_HI)
    draw_star(im, 4, 27, WHITE)
    draw_star(im, 27, 27, WHITE)
    icons["all_done"] = im

    return icons


def main() -> None:
    icons = make_all()
    order = [
        "tutorial", "first_boss", "boss_hunter", "conqueror",
        "clear_easy", "clear_normal", "clear_hard", "endless_open",
        "untouchable", "dancer", "cold_hands", "living_wall",
        "headfirst", "one_bullet", "wholesale", "silence",
        "old_pistol", "pure", "fury_first", "fury_50",
        "unstoppable", "rich", "maxed", "loyal",
        "dont_stare", "misstep", "backfire", "collector",
        "endless_30", "endless_60", "endless_100", "all_done",
    ]
    for aid in order:
        icons[aid].save(OUT / f"{aid}.png")
    # Save contact sheet preview (8x4 at 2x scale) for visual inspection
    sheet = Image.new("RGBA", (8 * 76, 4 * 76), (16, 19, 30, 255))
    sd = ImageDraw.Draw(sheet)
    for i, aid in enumerate(order):
        gx = (i % 8) * 76
        gy = (i // 8) * 76
        sd.rectangle([gx + 4, gy + 4, gx + 71, gy + 71], fill=(10, 12, 20, 255), outline=(220, 180, 92, 255))
        up = icons[aid].resize((64, 64), Image.Resampling.NEAREST)
        sheet.alpha_composite(up, (gx + 6, gy + 6))
    sheet.save("C:/Users/Aeng/.gemini/antigravity/brain/2e2c05c1-2ec9-4f45-bd9a-2c374972c10b/scratch/ach_32_sheet.png")
    print(f"Generated {len(order)} achievement icons (32x32) in {OUT}")


if __name__ == "__main__":
    main()
