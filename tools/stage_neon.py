"""Stage 1: NEON DISTRICT - rain-soaked rooftop above a neon megacity."""
from __future__ import annotations

import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from artlib import (ANTON, RAJ_B, W, H, add_glow, add_layer, font, grain, rgb, save_rgb,
                    top_fade, vgrad, vignette, BG_DIR)

rng = random.Random(1187)


def text_center(d, xy, text, fnt, fill, stroke=0, stroke_fill=None, anchor="mm"):
    d.text(xy, text, font=fnt, fill=fill, anchor=anchor, stroke_width=stroke, stroke_fill=stroke_fill)


def draw_sky(base):
    d = ImageDraw.Draw(base, "RGBA")
    # stars
    for _ in range(260):
        x = rng.randint(0, W)
        y = rng.randint(0, 620)
        a = rng.randint(35, 150) if y > 180 else rng.randint(80, 210)
        r = rng.choice([1, 1, 1, 2])
        d.ellipse((x - r, y - r, x + r, y + r), fill=(210, 230, 255, a))
    # moon halo + disc
    def moon_glow(g):
        g.ellipse((1478 - 150, 196 - 150, 1478 + 150, 196 + 150), fill=(120, 90, 190))
    base = add_glow(base, moon_glow, blur=90, strength=0.75)
    d = ImageDraw.Draw(base, "RGBA")
    d.ellipse((1478 - 96, 196 - 96, 1478 + 96, 196 + 96), fill=(238, 228, 246, 255))
    d.ellipse((1478 - 96, 196 - 96, 1478 + 96, 196 + 96), outline=(255, 244, 255, 255), width=3)
    for _ in range(16):  # craters
        cx = 1478 + rng.randint(-68, 68)
        cy = 196 + rng.randint(-68, 68)
        r = rng.randint(5, 22)
        d.ellipse((cx - r, cy - r * 0.75, cx + r, cy + r * 0.75), fill=(205, 192, 224, 70))
    # wispy clouds crossing the moon
    for i in range(7):
        y = rng.randint(150, 420)
        x = rng.randint(800, 1750)
        w = rng.randint(260, 620)
        d.ellipse((x, y, x + w, y + 26), fill=(20, 12, 46, 110))
        d.ellipse((x + 70, y - 12, x + w - 90, y + 16), fill=(28, 16, 58, 90))
    return base


def draw_skyline(base):
    # --- far layer -----------------------------------------------------------
    d = ImageDraw.Draw(base, "RGBA")
    x = -20
    far = []
    while x < W + 40:
        w = rng.randint(46, 112)
        h = rng.randint(150, 400)
        top = 780 - h
        d.rectangle((x, top, x + w, 820), fill=(31, 20, 66, 255))
        if rng.random() < 0.35:
            d.rectangle((x + w * 0.45, top - rng.randint(25, 70), x + w * 0.55, top), fill=(31, 20, 66, 255))
        far.append((x, top, w))
        x += w + rng.randint(-8, 14)
    # haze between layers
    haze = vgrad((W, 330), [(0, (20, 12, 48)), (0.55, (96, 34, 86)), (1, (190, 64, 92))])
    mask = Image.new("L", (W, 330), 0)
    md = ImageDraw.Draw(mask)
    for y in range(330):
        md.line((0, y, W, y), fill=int(150 * (y / 330) ** 1.8))
    base.paste(haze, (0, 520), mask)

    # --- mid layer: big signature towers -------------------------------------
    d = ImageDraw.Draw(base, "RGBA")
    towers = [
        (60, 250, 250, 820, (14, 12, 34)),
        (330, 410, 170, 820, (17, 14, 40)),
        (520, 300, 140, 820, (12, 11, 30)),
        (690, 480, 210, 820, (16, 13, 38)),
        (910, 560, 150, 820, (13, 12, 32)),
        (1080, 430, 190, 820, (18, 14, 42)),
        (1300, 360, 150, 820, (12, 11, 30)),
        (1480, 470, 170, 820, (16, 13, 38)),
        (1680, 300, 210, 820, (13, 12, 32)),
    ]
    for (x, y, w, bottom, col) in towers:
        d.rectangle((x, y, x + w, bottom), fill=(*col, 255))
        d.rectangle((x, y, x + 6, bottom), fill=(60, 34, 96, 140))
        # roofs
        if rng.random() < 0.8:
            ax = x + rng.randint(20, w - 20)
            d.line((ax, y, ax, y - rng.randint(40, 110)), fill=(*col, 255), width=4)
            d.ellipse((ax - 4, y - rng.randint(50, 60), ax + 4, y - rng.randint(40, 50)), fill=(255, 70, 90, 255))
        # windows
        gw, gh = 13, 18
        for yy in range(y + 30, bottom - 40, gh + 9):
            for xx in range(x + 16, x + w - 16, gw + 9):
                r = rng.random()
                if r < 0.40:
                    c = rng.choice([(255, 186, 92), (255, 210, 128), (96, 220, 255), (255, 92, 164), (255, 236, 190)])
                    a = rng.randint(95, 215)
                    d.rectangle((xx, yy, xx + gw, yy + gh), fill=(*c, a))
                else:
                    d.rectangle((xx, yy, xx + gw, yy + gh), fill=(6, 8, 22, 110))
    # rooftop water tanks / billboard supports
    for (x, y, w) in [(690, 480, 210), (1080, 430, 190), (1680, 300, 210)]:
        d.rectangle((x + 26, y - 38, x + 96, y), fill=(10, 10, 26, 255))
        d.rectangle((x + 26, y - 44, x + 96, y - 36), fill=(44, 26, 72, 255))
        d.line((x + 40, y, x + 36, y + 26), fill=(10, 10, 26, 255), width=5)
        d.line((x + 86, y, x + 90, y + 26), fill=(10, 10, 26, 255), width=5)
    # giant billboard frame on right tower
    d.rectangle((1700, 336, 1878, 470), fill=(8, 9, 24, 255), outline=(96, 54, 140, 255), width=4)
    d.rectangle((1712, 348, 1866, 458), fill=(16, 10, 38, 255))
    return base


def draw_neon_signs(base):
    # Neon signs are drawn once into an RGB emissive image, then added with bloom.
    def neon_paint(g):
        # vertical sign on the left tower
        g.rectangle((84, 300, 172, 560), fill=(12, 4, 26))
        g.rounded_rectangle((86, 302, 170, 558), radius=14, outline=(70, 240, 255), width=7)
        f = font(ANTON, 54)
        for i, ch in enumerate("FIGHT"):
            g.text((128, 344 + i * 48), ch, font=f, fill=(110, 245, 255), anchor="mm")
        # horizontal NIGHT sign on right
        g.rectangle((1690, 512, 1900, 592), fill=(22, 6, 30))
        g.rounded_rectangle((1694, 516, 1896, 588), radius=12, outline=(255, 72, 170), width=6)
        g.text((1795, 550), "NIGHT", font=font(ANTON, 58), fill=(255, 120, 200), anchor="mm")
        # round ring sign near center-left
        g.ellipse((408, 300, 512, 404), outline=(255, 78, 156), width=7)
        g.ellipse((436, 328, 484, 376), outline=(255, 196, 92), width=6)
        g.line((460, 404, 460, 474), fill=(255, 78, 156), width=6)
        # small arrow sign
        g.polygon([(600, 430), (660, 470), (600, 510), (600, 486), (566, 486), (566, 454), (600, 454)],
                  outline=(120, 250, 210), fill=None, width=6)
        g.line((640, 572, 760, 572), fill=(255, 180, 80), width=5)
        # thin led strips on towers
        g.line((352, 430, 352, 780), fill=(80, 220, 255), width=4)
        g.line((1112, 452, 1112, 780), fill=(255, 86, 176), width=4)
        g.line((1496, 488, 1496, 780), fill=(255, 180, 86), width=4)
        # distant tiny signs
        for (x, y, c) in [(232, 660, (255, 90, 160)), (586, 640, (100, 230, 255)), (760, 684, (255, 190, 90)),
                          (1000, 706, (120, 255, 200)), (1216, 660, (255, 100, 150)), (1424, 700, (110, 220, 255))]:
            g.rectangle((x, y, x + 48, y + 14), fill=c)
    # add sharp sign first (simulating unlit black backing)
    d = ImageDraw.Draw(base, "RGBA")
    d.rectangle((80, 296, 176, 564), fill=(7, 8, 20, 235))
    d.rectangle((1686, 508, 1904, 596), fill=(7, 8, 20, 235))
    base = add_glow(base, neon_paint, blur=34, strength=1.15)
    base = add_glow(base, neon_paint, blur=7, strength=0.9)
    # crisp tubes on top
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    neon_paint(ImageDraw.Draw(layer))
    base = add_layer(base, layer)
    return base


def draw_rooftop(base):
    d = ImageDraw.Draw(base, "RGBA")
    FLOOR = 862
    # background boundary wall / parapet
    d.rectangle((0, 792, W, FLOOR), fill=(9, 10, 24, 255))
    d.rectangle((0, 792, W, 800), fill=(32, 26, 62, 255))
    for x in range(0, W, 64):
        d.line((x, 800, x, FLOOR), fill=(4, 5, 14, 255), width=3)
        if (x // 64) % 3 == 0:
            d.rectangle((x + 10, 818, x + 52, 850), fill=(14, 15, 32, 255))
    # chain-link fence panels at the sides
    for x0, x1 in [(0, 250), (430, 620), (1330, 1510), (1700, W)]:
        top = 690
        for i in range(-8, (x1 - x0) // 26 + 10):
            xa = x0 + i * 26
            d.line((xa, FLOOR - 70, xa + 90, top), fill=(92, 100, 138, 60), width=2)
            d.line((xa + 90, FLOOR - 70, xa, top), fill=(92, 100, 138, 50), width=2)
        d.line((x0, top, x1, top), fill=(120, 126, 162, 150), width=5)
        for px in range(x0, x1 + 1, 230):
            d.line((px, top - 8, px, FLOOR), fill=(100, 106, 142, 220), width=7)
            d.ellipse((px - 7, top - 14, px + 7, top), fill=(150, 156, 190, 255))
    # floor
    floor = vgrad((W, H - FLOOR), [(0, (26, 24, 48)), (0.35, (18, 18, 38)), (1, (6, 7, 15))])
    base.paste(floor, (0, FLOOR))
    d = ImageDraw.Draw(base, "RGBA")
    # top ledge highlight
    d.rectangle((0, FLOOR, W, FLOOR + 5), fill=(88, 72, 138, 170))
    # perspective slab grid (vanishing point 960, 700)
    vp = (960, 690)
    for bx in range(-900, W + 900, 210):
        d.line((vp[0] + (bx - vp[0]) * 0.16, FLOOR, bx, H + 40), fill=(84, 100, 160, 42), width=2)
    for i, y in enumerate([FLOOR + 26, FLOOR + 62, FLOOR + 112, FLOOR + 176]):
        d.line((0, y, W, y), fill=(84, 100, 160, 34 + i * 6), width=2)
    # hazard strip at the back edge
    for i in range(-2, 56):
        x = i * 40 - 20
        d.polygon([(x, FLOOR + 8), (x + 20, FLOOR + 8), (x + 34, FLOOR + 22), (x + 14, FLOOR + 22)],
                  fill=(238, 178, 38, 150) if i % 2 == 0 else (16, 16, 28, 170))
    # painted arena ring on the floor
    for (rx, ry, col, wd) in [(640, 170, (255, 74, 60, 80), 6), (560, 140, (255, 140, 60, 60), 3),
                              (360, 86, (255, 220, 160, 45), 2)]:
        d.ellipse((960 - rx, 958 - ry, 960 + rx, 958 + ry), outline=col, width=wd)
    d.line((960, 786, 960, 956), fill=(255, 110, 70, 38), width=3)
    d.line((320, 958, 1600, 958), fill=(255, 110, 70, 30), width=2)
    # wet neon reflections on floor (vertical blurred smears)
    def reflections(g):
        g.rectangle((70, FLOOR + 4, 200, 1070), fill=(20, 150, 190))
        g.rectangle((1680, FLOOR + 4, 1910, 1070), fill=(190, 40, 130))
        g.rectangle((360, FLOOR + 10, 520, 1020), fill=(150, 32, 110))
        g.rectangle((560, FLOOR + 8, 680, 980), fill=(20, 130, 140))
        g.rectangle((1130, FLOOR + 10, 1340, 1040), fill=(160, 36, 100))
    base = add_glow(base, reflections, blur=46, strength=0.42)
    d = ImageDraw.Draw(base, "RGBA")
    # puddles
    for (cx, cy, rx, ry, col) in [(420, 1004, 190, 26, (70, 110, 180, 70)), (960, 1030, 240, 24, (110, 70, 160, 55)),
                                   (1500, 992, 215, 28, (180, 80, 140, 62)), (250, 930, 120, 14, (70, 160, 200, 50))]:
        d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=col)
        d.arc((cx - rx + 20, cy - ry + 5, cx + rx - 20, cy + ry - 5), 200, 320, fill=(210, 225, 255, 110), width=3)
    return base, FLOOR


def draw_props(base):
    d = ImageDraw.Draw(base, "RGBA")
    # left: AC unit + pipes
    d.rectangle((20, 748, 128, 880), fill=(11, 13, 28, 255), outline=(58, 66, 104, 255), width=4)
    for yy in range(764, 872, 14):
        d.line((34, yy, 114, yy), fill=(40, 46, 78, 255), width=5)
    d.ellipse((52, 766, 96, 810), outline=(100, 112, 160, 255), width=3)
    d.line((74, 770, 74, 806), fill=(100, 112, 160, 255), width=3)
    d.line((56, 788, 92, 788), fill=(100, 112, 160, 255), width=3)
    d.line((128, 840, 180, 840, 180, 870), fill=(70, 78, 116, 255), width=8)
    # right: stacked crates + barrel
    for (x, y, w, h) in [(1742, 802, 128, 84), (1782, 734, 106, 70), (1692, 838, 96, 52)]:
        d.rectangle((x, y, x + w, y + h), fill=(15, 16, 34, 255), outline=(66, 62, 102, 255), width=4)
        d.line((x + 10, y + 14, x + w - 12, y + 14), fill=(40, 40, 72, 255), width=3)
        d.line((x + 10, y + h - 14, x + w - 12, y + h - 14), fill=(40, 40, 72, 255), width=3)
    d.rectangle((1640, 802, 1684, 886), fill=(18, 22, 44, 255), outline=(80, 92, 132, 255), width=4)
    for yy in (822, 862):
        d.line((1640, yy, 1684, yy), fill=(80, 92, 132, 255), width=3)
    # small red beacon on floor edge
    d.rectangle((1372, 848, 1392, 882), fill=(28, 14, 28, 255))
    d.ellipse((1374, 834, 1390, 850), fill=(255, 80, 70, 255))
    return base


def draw_overlays(base):
    # neon bloom layer + atmospheric magenta glow at horizon
    def horizon(g):
        g.rectangle((0, 690, W, 900), fill=(120, 36, 110))
    base = add_glow(base, horizon, blur=120, strength=0.22)
    # light rain haze
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer, "RGBA")
    for _ in range(230):
        x = rng.randint(-80, W)
        y = rng.randint(0, H)
        ln = rng.randint(14, 44)
        d.line((x, y, x - ln * 0.22, y + ln), fill=(170, 205, 255, rng.randint(14, 38)), width=1)
    base = add_layer(base, layer)
    base = top_fade(base, 220, 0.55)
    base = vignette(base, 0.78, 2.0)
    base = grain(base, 2.6, seed=11)
    return base


def build():
    sky = vgrad((W, H), [(0.0, (3, 5, 16)), (0.28, (8, 10, 32)), (0.52, (26, 16, 58)),
                         (0.66, (72, 26, 84)), (0.73, (150, 48, 96)), (0.79, (40, 20, 58)),
                         (1.0, (6, 7, 15))])
    base = draw_sky(sky)
    base = draw_skyline(base)
    base = draw_neon_signs(base)
    base, floor = draw_rooftop(base)
    base = draw_props(base)
    base = draw_overlays(base)
    save_rgb(base, BG_DIR / "neon_district.png")
    print("wrote", BG_DIR / "neon_district.png")


if __name__ == "__main__":
    build()
