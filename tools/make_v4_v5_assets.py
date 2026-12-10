"""Generate crisp pixel-art assets for V4 (16 perk icons 32x32) and V5 (bazooka, rocket, effects)."""
import os
from PIL import Image, ImageDraw

ROOT = r"d:\CODEX\projeck games\sonnet"
PERK_DIR = os.path.join(ROOT, "assets", "visuals", "ui", "perks")
WEAP_DIR = os.path.join(ROOT, "assets", "visuals", "weapons")
BAZ_FX_DIR = os.path.join(ROOT, "assets", "visuals", "effects", "bazooka")
os.makedirs(PERK_DIR, exist_ok=True)
os.makedirs(WEAP_DIR, exist_ok=True)
os.makedirs(BAZ_FX_DIR, exist_ok=True)

OUT = (11, 12, 18, 255)
C = {
    ".": (0, 0, 0, 0),
    "x": OUT,
    # Gold / Yellow
    "g": (255, 211, 107, 255),
    "G": (255, 244, 196, 255),
    "y": (214, 152, 48, 255),
    # Crimson / Red
    "r": (230, 66, 76, 255),
    "R": (255, 134, 128, 255),
    "d": (140, 28, 38, 255),
    # Orange / Fire
    "o": (255, 138, 48, 255),
    "O": (255, 186, 74, 255),
    # Cyan / Steel Blue
    "c": (110, 232, 255, 255),
    "C": (200, 248, 255, 255),
    "b": (62, 136, 214, 255),
    "B": (36, 72, 124, 255),
    # Green / Olive
    "e": (101, 232, 140, 255),
    "E": (54, 148, 86, 255),
    "m": (86, 122, 68, 255),
    "M": (122, 160, 96, 255),
    "k": (48, 72, 40, 255),
    # White / Silver / Dark metal
    "w": (240, 244, 252, 255),
    "s": (166, 180, 202, 255),
    "S": (96, 110, 134, 255),
    "n": (54, 62, 82, 255),
    # Brown / Leather
    "t": (152, 98, 54, 255),
    "T": (196, 138, 82, 255),
    "p": (196, 126, 255, 255),
}

PERKS_16 = {
    "parry_reload": [
        "................",
        "..xxxxxx........",
        ".xCccccbx..xx...",
        ".xcCccbbx.xGGx..",
        ".xccbbBbx.xggx..",
        ".xccbbBbx.xggx..",
        ".xcbbBBbx.xygx..",
        "..xbbBBx..xyyx..",
        "..xbbBbx.xxyyxx.",
        "...xbbx..xGGGGx.",
        "....xx....xggx..",
        "..........xggx..",
        ".........xGggGx.",
        ".........xxxxxx.",
        "................",
        "................",
    ],
    "riposte": [
        "................",
        ".........xxx....",
        "........xGGgx...",
        "..xxxxx..xGggx..",
        ".xCccbbx..xgggx.",
        ".xcCbbbx.xxggggx",
        ".xcbbBBxGGgggggx",
        ".xbbBBbx..xgggx.",
        "..xbbBx..xGggx..",
        "..xbbx..xGGgx...",
        "...xx....xxx....",
        "....xCCx........",
        "...xCcbbx.......",
        "....xxxx........",
        "................",
        "................",
    ],
    "vampire_knife": [
        "................",
        "...........xxx..",
        "..........xwwsx.",
        ".........xwwssx.",
        "........xwwssx..",
        ".......xwwrsx...",
        "......xwwrrx....",
        "...xx.xrrrx.....",
        "..xggxrrrx......",
        "...xggxx........",
        "..xttgx..xx.....",
        ".xtttx..xRrx....",
        ".xxxx..xRrrrx...",
        ".......xrrdrx...",
        "........xxxx....",
        "................",
    ],
    "ember_dash": [
        "................",
        "........xx......",
        ".......xOox.....",
        "..xxx.xOoorx....",
        ".xCccxGGOorx....",
        "..xCccGGoorx....",
        "...xCccGGorx....",
        "..xxCccGGorx....",
        ".xCccbbGGorx....",
        "xCccbbxOorx.....",
        "xbbBBx.xorx.....",
        ".xxxx...xx......",
        "..xOoxxOox......",
        ".xoorrroorx.....",
        "..xxxxxxxx......",
        "................",
    ],
    "quick_hands": [
        "................",
        "......xxxx......",
        ".....xGGGx......",
        "....xGggx.......",
        "...xGgggxxxx....",
        "..xGGggggggx....",
        "...xxxxgggx.....",
        "......xggx......",
        ".xxxxxxxxxxx....",
        "xwwssssssSnnx...",
        "xSnnnnnnnSnnx...",
        ".xxxnnnxSxxx....",
        "....xttx........",
        "...xtttx........",
        "...xxxx.........",
        "................",
    ],
    "deep_pockets": [
        "................",
        "....xxxxxxxx....",
        "...xTTTTTTTtx...",
        "..xTttxxxxttTx..",
        "..xttxggggxttx..",
        ".xttttxxxxttttx.",
        ".xtttxwwwwxtttx.",
        ".xttxwrrrrwxttx.",
        ".xttxwrrrrwxttx.",
        ".xtttxwwwwxtttx.",
        ".xttttttttttttx.",
        ".xTtttttttttttx.",
        "..xttttttttttx..",
        "...xxxxxxxxxx...",
        "................",
        "................",
    ],
    "fury_stack": [
        "................",
        ".......xx.......",
        "......xGGx......",
        ".....xGggGx.....",
        "....xggxxggx....",
        ".....xxGGxx.....",
        "......xggx......",
        "...xxxxxxxxxx...",
        "..xRrrrrrrrrrx..",
        ".xRrrxrrrrxrrrx.",
        ".xrrxGrrrrGxrrx.",
        ".xrrrrrrrrrrrrx.",
        "..xrrdxddxdrrx..",
        "...xddddddddx...",
        "....xxxxxxxx....",
        "................",
    ],
    "fury_long": [
        "................",
        "..xxxxxxxxxxxx..",
        "..xGGGGggggggx..",
        "...xxxxxxxxxx...",
        "...xRrrrrrrdx...",
        "....xOoooOdx....",
        ".....xGgggx.....",
        "......xggx......",
        ".....xGgggx.....",
        "....xOooooox....",
        "...xRrrGGrrdx...",
        "...xrrGggGrdx...",
        "...xxxxxxxxxx...",
        "..xGGGGggggggx..",
        "..xxxxxxxxxxxx..",
        "................",
    ],
    "demolition": [
        "................",
        "......xxxx......",
        ".....xGggGx.....",
        "..x..xxggxx..x..",
        ".xOx.xMMmmx.xOx.",
        "..xOxxMmmmxxOx..",
        "...xMMmmmmMMx...",
        ".xOxxmmxxmmxxOx.",
        ".xGgxmmkkmmxgGx.",
        "..xxxmmmmmmxxx..",
        "...xOmmkkmmOx...",
        "..xOx.xxxx.xOx..",
        "..xx..xOOx..xx..",
        ".......xx.......",
        "................",
        "................",
    ],
    "eagle_eye": [
        "................",
        ".......xx.......",
        "....xxxrrxxx....",
        "..xxrrxrrxrrxx..",
        ".xrrxGGGGGGxrrx.",
        ".xrxGggggggGxrx.",
        "xrrxggxxxxggxrrx",
        "xrrxgxGrrGxgxrrx",
        "xrrxggxxxxggxrrx",
        ".xrxGggggggGxrx.",
        ".xrrxGGGGGGxrrx.",
        "..xxrrxrrxrrxx..",
        "....xxxrrxxx....",
        ".......xx.......",
        "................",
        "................",
    ],
    "steel_shield": [
        "................",
        "..xxxxxxxxxxxx..",
        ".xGwwwwssssssGx.",
        ".xwwwwwsssssssx.",
        ".xwwwwssssssSSx.",
        ".xwwwssssssSSSx.",
        ".xwwssssssSSSSx.",
        ".xwssssssSSSSSx.",
        "..xsssssSSSSSx..",
        "..xssssSSSSSSx..",
        "...xsssSSSSSx...",
        "....xssSSSSx....",
        ".....xsSSSx.....",
        "......xGGx......",
        ".......xx.......",
        "................",
    ],
    "second_wind": [
        "................",
        ".xx..........xx.",
        "xGGx..xxxx..xGGx",
        "xGggxxRrrRxxggGx",
        ".xggxRrrrrRxggx.",
        ".xGgxRrrrrRxgGx.",
        "..xGxRrrrrRxGx..",
        "..xggxrrrrxggx..",
        "...xggxrrxggx...",
        "....xggxxggx....",
        ".....xGggGx.....",
        "......xGGx......",
        ".......xx.......",
        "................",
        "................",
        "................",
    ],
    "scavenger": [
        "................",
        ".........xx.....",
        "........xeex....",
        ".......xeeeex...",
        "..xxx...xeex....",
        ".xGGGx..xeex....",
        ".xgggx..xxxx....",
        ".xgggx.xxx.xxx..",
        ".xyygxxGGGxGGGx.",
        ".xyygxxgggxgggx.",
        ".xyygxxgggxgggx.",
        ".xyygxxyygxyygx.",
        ".xyygxxyygxyygx.",
        "..xxxxxxxxxxxx..",
        "................",
        "................",
    ],
    "discount": [
        "................",
        "......xxxxxxx...",
        ".....xGGGGgggx..",
        "....xGggxggGgx..",
        "...xGgggxggGgx..",
        "..xGgggggggggx..",
        ".xGgggrrrggggx..",
        ".xgggrgggrgggx..",
        "..xgggggrgggx...",
        "...xgggrgggx....",
        "....xgrgggx.....",
        ".....xgggx......",
        "......xrx.......",
        ".......x........",
        "................",
        "................",
    ],
    "executioner": [
        "................",
        "....xxxxxxxx....",
        "...xwwwwwwwwx...",
        "..xwwwwwwwwwwx..",
        "..xwwrrwwrrwwx..",
        "..xwwrrwwrrwwx..",
        "..xwwwwwwwwwwx..",
        "...xwwwxxwwwx...",
        "...xwwwwwwwwx...",
        "....xwxwxwx.....",
        "....xxxxxxx.....",
        "..xGGx....xGGx..",
        ".xGggx....xggGx.",
        "..xxx......xxx..",
        "................",
        "................",
    ],
    "swift_dash": [
        "................",
        "................",
        "...xxx....xxx...",
        "..xCCcx..xGGgx..",
        "...xCCcx..xGGgx.",
        "....xCCcx..xGGgx",
        "xxxx.xCCcx..xGGx",
        "xCCcx.xCCcx..xGx",
        "xxxx.xCCcx..xGGx",
        "....xCCcx..xGGgx",
        "...xCCcx..xGGgx.",
        "..xCCcx..xGGgx..",
        "...xxx....xxx...",
        "................",
        "................",
        "................",
    ],
}


def make_perk_icons():
    for pid, rows in PERKS_16.items():
        assert len(rows) == 16 and all(len(r) == 16 for r in rows), f"Bad grid for {pid}"
        img16 = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
        px = img16.load()
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                px[x, y] = C[ch]
        img32 = img16.resize((32, 32), Image.NEAREST)
        img32.save(os.path.join(PERK_DIR, f"{pid}.png"))
    print(f"Generated {len(PERKS_16)} perk icons in {PERK_DIR}")


def make_bazooka_sprite():
    # 48x18 oversized military olive-green bazooka with flared exhaust bell, yellow stripe,
    # pistol grip, shoulder pad, iron sight, and red rocket warhead peeking out the right muzzle!
    w, h = 48, 18
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Colors
    ol = OUT
    olive_hi = (118, 152, 92, 255)
    olive_mid = (74, 102, 58, 255)
    olive_dk = (44, 64, 36, 255)
    steel_hi = (98, 112, 134, 255)
    steel_mid = (58, 68, 86, 255)
    steel_dk = (34, 40, 54, 255)
    gold = (232, 180, 62, 255)
    gold_hi = (255, 224, 128, 255)
    red_hi = (255, 118, 108, 255)
    red_mid = (212, 52, 60, 255)
    red_dk = (138, 26, 36, 255)

    # 1. Rear exhaust cone (x=0..7, y=3..14)
    d.rectangle([0, 3, 6, 14], fill=ol)
    d.rectangle([1, 4, 5, 13], fill=steel_mid)
    d.rectangle([1, 4, 5, 6], fill=steel_hi)
    d.rectangle([1, 11, 5, 13], fill=steel_dk)
    d.rectangle([1, 5, 2, 12], fill=(22, 24, 34, 255))  # dark exhaust opening

    # 2. Main launch tube (x=6..38, y=4..13)
    d.rectangle([6, 4, 38, 13], fill=ol)
    d.rectangle([7, 5, 37, 12], fill=olive_mid)
    d.rectangle([7, 5, 37, 7], fill=olive_hi)
    d.rectangle([7, 11, 37, 12], fill=olive_dk)

    # 3. Military yellow warning band & steel reinforcing rings
    d.rectangle([12, 5, 15, 12], fill=gold)
    d.rectangle([12, 5, 15, 6], fill=gold_hi)
    d.rectangle([11, 4, 11, 13], fill=ol)
    d.rectangle([16, 4, 16, 13], fill=ol)

    # Mid collar (x=25..27) & front muzzle collar (x=35..38)
    d.rectangle([25, 4, 27, 13], fill=ol)
    d.rectangle([26, 5, 26, 12], fill=steel_hi)
    d.rectangle([35, 3, 39, 14], fill=ol)
    d.rectangle([36, 4, 38, 13], fill=steel_mid)
    d.rectangle([36, 4, 38, 6], fill=steel_hi)
    d.rectangle([36, 11, 38, 13], fill=steel_dk)

    # 4. Top reflex / iron sight (x=21..26, y=0..4)
    d.rectangle([21, 1, 26, 4], fill=ol)
    d.rectangle([22, 2, 25, 3], fill=steel_hi)
    d.point((25, 2), fill=red_hi)  # red sight dot

    # 5. Shoulder rest pad (x=13..19, y=13..16)
    d.rectangle([13, 13, 19, 16], fill=ol)
    d.rectangle([14, 13, 18, 15], fill=steel_dk)
    d.rectangle([14, 13, 18, 13], fill=steel_mid)

    # 6. Pistol grip + trigger guard (x=24..30, y=13..17)
    d.rectangle([24, 13, 28, 17], fill=ol)
    d.rectangle([25, 13, 27, 16], fill=steel_mid)
    d.rectangle([25, 13, 25, 16], fill=steel_hi)
    d.rectangle([28, 13, 30, 15], fill=ol)
    d.point((29, 14), fill=gold)  # trigger

    # 7. Red-tipped warhead peeking out front muzzle (x=39..47, y=5..12)
    warhead_ol = [(39, 4), (43, 5), (47, 8), (47, 9), (43, 12), (39, 13)]
    d.polygon(warhead_ol, fill=ol)
    warhead_body = [(39, 5), (43, 6), (46, 8), (46, 9), (43, 11), (39, 12)]
    d.polygon(warhead_body, fill=red_mid)
    d.line([(39, 6), (44, 7)], fill=red_hi)
    d.line([(39, 11), (43, 10)], fill=red_dk)
    d.rectangle([39, 6, 40, 11], fill=gold)  # brass warhead band

    img.save(os.path.join(WEAP_DIR, "bazooka.png"))
    print("Generated bazooka.png")


def make_rocket_sprite():
    # 22x10 chunky military rocket (facing right)
    w, h = 22, 10
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    ol = OUT
    olive_hi = (122, 158, 96, 255)
    olive_mid = (72, 102, 56, 255)
    olive_dk = (42, 62, 34, 255)
    steel_hi = (156, 172, 194, 255)
    steel_dk = (64, 74, 94, 255)
    gold = (242, 196, 78, 255)
    red_hi = (255, 132, 116, 255)
    red_mid = (224, 54, 62, 255)
    red_dk = (140, 26, 36, 255)

    # Rear stabilizer fins (x=0..5)
    d.polygon([(0, 0), (5, 2), (5, 7), (0, 9), (2, 5), (2, 4)], fill=ol)
    d.polygon([(1, 1), (4, 3), (4, 6), (1, 8), (2, 5), (2, 4)], fill=steel_dk)
    d.line([(1, 1), (4, 3)], fill=steel_hi)

    # Rocket shaft (x=3..13, y=2..7)
    d.rectangle([3, 2, 13, 7], fill=ol)
    d.rectangle([4, 3, 12, 6], fill=olive_mid)
    d.rectangle([4, 3, 12, 4], fill=olive_hi)
    d.rectangle([4, 6, 12, 6], fill=olive_dk)
    d.rectangle([11, 3, 12, 6], fill=gold)  # brass ring

    # Pointed red warhead (x=13..21, y=1..8)
    d.polygon([(13, 1), (17, 2), (21, 4), (21, 5), (17, 7), (13, 8)], fill=ol)
    d.polygon([(13, 2), (17, 3), (20, 4), (20, 5), (17, 6), (13, 7)], fill=red_mid)
    d.line([(14, 3), (18, 4)], fill=red_hi)
    d.line([(14, 6), (17, 6)], fill=red_dk)
    d.point((19, 4), fill=(255, 236, 180, 255))

    img.save(os.path.join(WEAP_DIR, "rocket.png"))
    print("Generated rocket.png")


def make_bazooka_effects():
    # 1. smoke_puff.png (16x16 pixel smoke cloud)
    s16 = [
        "................",
        ".....xxxxxx.....",
        "...xxWWWWWWxx...",
        "..xWWwwwwwwWWx..",
        ".xWWwwwwwwwwssx.",
        ".xWwwwwwwwwwssx.",
        "xWwwwwwwwwsssssx",
        "xwwwwwwwwssssssx",
        "xwwwwwwwsssssSSx",
        "xwwwwwssssssSSSx",
        ".xwwwssssssSSSx.",
        ".xwwssssssSSSSx.",
        "..xxssssSSSSxx..",
        "....xxSSSSxx....",
        "......xxxx......",
        "................",
    ]
    spal = {
        ".": (0, 0, 0, 0),
        "x": (36, 38, 48, 220),
        "W": (244, 240, 232, 245),
        "w": (208, 204, 198, 235),
        "s": (146, 148, 160, 220),
        "S": (96, 100, 114, 200),
    }
    sm = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = sm.load()
    for y, row in enumerate(s16):
        for x, ch in enumerate(row):
            px[x, y] = spal[ch]
    sm.save(os.path.join(BAZ_FX_DIR, "smoke_puff.png"))

    # 2. blast_ring.png (64x64 chunky pixel explosion shockwave ring + starburst)
    b32 = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    bpx = b32.load()
    cx, cy = 15.5, 15.5
    import math
    for y in range(32):
        for x in range(32):
            dx, dy = x - cx, y - cy
            dist = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            spiky = 1.6 * math.sin(ang * 8.0) + 0.9 * math.cos(ang * 12.0 + 0.7)
            r = dist + spiky * 0.65
            if 11.2 <= r <= 14.8:
                if r >= 13.8:
                    bpx[x, y] = (180, 42, 34, 220)
                elif r >= 12.4:
                    bpx[x, y] = (255, 128, 36, 240)
                else:
                    bpx[x, y] = (255, 222, 110, 245)
            elif r < 6.2:
                if r < 3.2:
                    bpx[x, y] = (255, 250, 215, 255)
                elif r < 4.8:
                    bpx[x, y] = (255, 208, 88, 235)
                else:
                    bpx[x, y] = (255, 110, 36, 200)
    b64 = b32.resize((64, 64), Image.NEAREST)
    b64.save(os.path.join(BAZ_FX_DIR, "blast_ring.png"))
    print(f"Generated bazooka effects in {BAZ_FX_DIR}")


if __name__ == "__main__":
    make_perk_icons()
    make_bazooka_sprite()
    make_rocket_sprite()
    make_bazooka_effects()
