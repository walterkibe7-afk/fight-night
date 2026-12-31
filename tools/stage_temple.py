"""Stage 2: EMBER TEMPLE - a mountain shrine courtyard at burning dusk."""
from __future__ import annotations

import math
import random

from PIL import Image, ImageDraw

from artlib import (ANTON, RAJ_B, W, H, add_glow, add_layer, font, grain, rgb, save_rgb, top_fade,
                    vgrad, vignette, BG_DIR)

rng = random.Random(944)


def rect(d, box, fill=None, width=0, outline=None):
    d.rectangle(box, fill=fill, outline=outline, width=width)


def draw_sky(base):
    d = ImageDraw.Draw(base, "RGBA")
    # soft stars near zenith
    for _ in range(90):
        x, y = rng.randint(0, W), rng.randint(0, 380)
        a = rng.randint(40, 150)
        d.point((x, y), fill=(255, 235, 220, a))
    # banded clouds
    for _ in range(14):
        x = rng.randint(-100, W)
        y = rng.randint(250, 600)
        w = rng.randint(260, 760)
        h = rng.randint(12, 32)
        d.ellipse((x, y, x + w, y + h), fill=(28, 22, 54, 110))
        d.ellipse((x + 80, y + h * 0.4, x + w - 60, y + h * 1.6), fill=(60, 34, 66, 85))
    # sun glow + disc
    sx, sy, sr = 1310, 604, 138
    base = add_glow(base, lambda g: g.ellipse((sx - sr, sy - sr, sx + sr, sy + sr), fill=(255, 128, 62)),
                    blur=110, strength=0.85)
    d = ImageDraw.Draw(base, "RGBA")
    d.ellipse((sx - sr, sy - sr, sx + sr, sy + sr), fill=(255, 194, 124, 255))
    d.ellipse((sx - sr + 16, sy - sr + 16, sx + sr - 16, sy + sr - 16), fill=(255, 214, 150, 150))
    # stylised cloud bands cutting the sun
    for (yy, hh, a) in [(560, 18, 170), (612, 12, 190), (652, 22, 200), (700, 14, 180)]:
        d.ellipse((sx - 300 + rng.randint(-40, 40), yy, sx + 250 + rng.randint(-40, 40), yy + hh),
                  fill=(32, 18, 44, a))
    return base


def ridge(d, ybase, amp, step, color, seed=1, yshift=0):
    r = random.Random(seed)
    pts = [(-40, H)]
    x = -40
    y = ybase
    while x < W + 80:
        y = ybase + yshift + r.randint(-amp, amp)
        pts.append((x, y))
        x += step // 2
        pts.append((x, y + r.randint(-amp // 2, amp // 2)))
        x += step // 2
    pts += [(W + 40, H)]
    d.polygon(pts, fill=color)


def draw_mountains(base):
    d = ImageDraw.Draw(base, "RGBA")
    ridge(d, 650, 120, 240, (70, 44, 74, 255), seed=5)
    # mist band
    mist = vgrad((W, 160), [(0, (230, 110, 70)), (1, (40, 30, 62))])
    mask = Image.new("L", (W, 160), 0)
    md = ImageDraw.Draw(mask)
    for y in range(160):
        md.line((0, y, W, y), fill=int(95 * math.sin(math.pi * y / 160)))
    base.paste(mist, (0, 650), mask)
    d = ImageDraw.Draw(base, "RGBA")
    ridge(d, 720, 90, 180, (38, 30, 58, 255), seed=8)
    ridge(d, 772, 55, 150, (20, 21, 42, 255), seed=15)
    return base


def draw_pagoda(base, x, base_y, scale=1.0, tiers=3):
    d = ImageDraw.Draw(base, "RGBA")

    def roof(cx, y, half_w, height, upturn=26):
        pts = [(cx - half_w - upturn, y - 12), (cx - half_w + 14, y + 6), (cx - half_w * 0.62, y + 8),
               (cx - half_w * 0.34, y - height * 0.55), (cx - 6, y - height), (cx, y - height - 12),
               (cx + 6, y - height), (cx + half_w * 0.34, y - height * 0.55), (cx + half_w * 0.62, y + 8),
               (cx + half_w - 14, y + 6), (cx + half_w + upturn, y - 12),
               (cx + half_w * 0.58, y + 22), (cx - half_w * 0.58, y + 22)]
        d.polygon(pts, fill=(13, 13, 28, 255))
        d.line([(cx - half_w - upturn + 6, y - 12), (cx - half_w + 14, y + 6)], fill=(120, 64, 76, 180), width=4)
        d.line([(cx + half_w + upturn - 6, y - 12), (cx + half_w - 14, y + 6)], fill=(120, 64, 76, 180), width=4)

    y = base_y
    widths = [150, 120, 92, 66]
    for i in range(tiers):
        w = widths[min(i, len(widths) - 1)] * scale
        body_h = 72 * scale
        # body
        d.rectangle((x - w * 0.56, y - body_h, x + w * 0.56, y), fill=(17, 14, 32, 255))
        # vermilion pillars
        for px in (-w * 0.52, -w * 0.2, w * 0.2, w * 0.52):
            d.rectangle((x + px - 5 * scale, y - body_h, x + px + 5 * scale, y), fill=(78, 22, 32, 255))
        # warm windows
        d.rectangle((x - w * 0.14, y - body_h * 0.72, x + w * 0.14, y - body_h * 0.25), fill=(255, 162, 78, 255))
        d.line((x, y - body_h * 0.72, x, y - body_h * 0.25), fill=(48, 24, 38, 255), width=4)
        d.line((x - w * 0.14, y - body_h * 0.5, x + w * 0.14, y - body_h * 0.5), fill=(48, 24, 38, 255), width=3)
        # balcony rail
        d.line((x - w * 0.72, y - 2, x + w * 0.72, y - 2), fill=(40, 34, 58, 255), width=5)
        for px in range(int(x - w * 0.7), int(x + w * 0.7), int(14 * scale)):
            d.line((px, y - 14 * scale, px, y), fill=(40, 34, 58, 255), width=3)
        roof(x, y - body_h - 4 * scale, w * 1.02, 34 * scale)
        y = y - body_h - 34 * scale
        if i == 0:
            y += 22 * scale
    # spire
    d.line((x, y + 8, x, y - 54 * scale), fill=(15, 14, 30, 255), width=9)
    for k in range(4):
        yy = y - 6 * scale - k * 11 * scale
        d.ellipse((x - 16 * scale + k * 2, yy - 5, x + 16 * scale - k * 2, yy + 5), fill=(13, 13, 28, 255))
    d.ellipse((x - 9 * scale, y - 66 * scale, x + 9 * scale, y - 48 * scale), fill=(255, 180, 90, 255))


def draw_torii(base, x, base_y, w, h):
    d = ImageDraw.Draw(base, "RGBA")
    col = (72, 20, 28, 255)
    hi = (150, 60, 44, 220)
    # pillars
    for px in (x - w // 2, x + w // 2):
        d.rectangle((px - 17, base_y - h, px + 17, base_y), fill=col)
        d.rectangle((px - 26, base_y - 26, px + 26, base_y), fill=(10, 10, 24, 255))
        d.rectangle((px + 8, base_y - h, px + 16, base_y), fill=hi)
    # lower beam
    d.rectangle((x - w // 2 - 52, base_y - h * 0.70, x + w // 2 + 52, base_y - h * 0.70 + 26), fill=col)
    # top curved lintel (kasagi)
    pts = [(x - w // 2 - 110, base_y - h * 0.98), (x - w // 2 - 40, base_y - h * 1.04),
           (x, base_y - h * 1.02), (x + w // 2 + 40, base_y - h * 1.04),
           (x + w // 2 + 110, base_y - h * 0.98), (x + w // 2 + 96, base_y - h * 0.90),
           (x + w // 2 + 30, base_y - h * 0.94), (x, base_y - h * 0.93),
           (x - w // 2 - 30, base_y - h * 0.94), (x - w // 2 - 96, base_y - h * 0.90)]
    d.polygon(pts, fill=(45, 14, 26, 255))
    d.line(pts[:5], fill=(170, 76, 54, 220), width=5)
    # centre tablet
    d.rectangle((x - 26, base_y - h * 0.93, x + 26, base_y - h * 0.73), fill=(16, 12, 26, 255),
                outline=(150, 110, 70, 255), width=4)
    # hanging paper lanterns / shide
    for px in (x - w * 0.26, x + w * 0.26):
        d.line((px, base_y - h * 0.7, px, base_y - h * 0.52), fill=(24, 18, 30, 255), width=4)
        d.rectangle((px - 13, base_y - h * 0.52, px + 13, base_y - h * 0.32), fill=(255, 176, 88, 255),
                    outline=(80, 30, 28, 255), width=3)


def draw_shrine(base):
    d = ImageDraw.Draw(base, "RGBA")
    # left cliff + torii on stone landing
    d.polygon([(-20, 760), (60, 700), (270, 716), (420, 748), (560, 790), (560, 900), (-20, 900)],
              fill=(12, 15, 28, 255))
    draw_torii(base, 330, 756, 300, 310)
    # stone steps
    for i in range(5):
        y = 756 + i * 16
        d.rectangle((250 - i * 14, y, 430 + i * 14, y + 16), fill=(20 + i * 3, 22 + i * 3, 38 + i * 3, 255),
                    outline=(50, 54, 80, 255), width=2)
    # right cliff + pagoda
    d.polygon([(1240, 800), (1380, 742), (1600, 716), (1790, 690), (W + 20, 700), (W + 20, 900), (1240, 900)],
              fill=(11, 14, 26, 255))
    draw_pagoda(base, 1560, 742, scale=1.08, tiers=3)
    # small pagoda far left on a ridge
    draw_pagoda(base, 620, 676, scale=0.46, tiers=2)
    # pine silhouettes
    for (tx, ty, s) in [(470, 742, 0.8), (1310, 760, 0.9), (1800, 704, 1.1), (90, 724, 0.9), (1470, 728, 0.7)]:
        d.rectangle((tx - 5 * s, ty - 70 * s, tx + 5 * s, ty), fill=(10, 14, 24, 255))
        for k in range(4):
            yy = ty - 46 * s - k * 30 * s
            ww = (46 - k * 8) * s
            d.polygon([(tx - ww, yy), (tx, yy - 46 * s), (tx + ww, yy)], fill=(13, 20, 30, 255))
    return base


def draw_courtyard(base):
    d = ImageDraw.Draw(base, "RGBA")
    FLOOR = 862
    # back wall / stone edge
    d.rectangle((0, 796, W, FLOOR), fill=(10, 12, 24, 255))
    d.rectangle((0, 796, W, 802), fill=(82, 58, 72, 255))
    for x in range(0, W, 88):
        d.line((x, 802, x, FLOOR), fill=(5, 7, 16, 255), width=3)
    # floor
    floor = vgrad((W, H - FLOOR), [(0, (24, 26, 42)), (0.3, (16, 19, 33)), (1, (5, 7, 14))])
    base.paste(floor, (0, FLOOR))
    d = ImageDraw.Draw(base, "RGBA")
    # perspective paving
    vp = (960, 700)
    for bx in range(-1200, W + 1200, 190):
        d.line((vp[0] + (bx - vp[0]) * 0.15, FLOOR, bx, H + 60), fill=(74, 82, 112, 44), width=2)
    for i, y in enumerate([FLOOR + 24, FLOOR + 58, FLOOR + 106, FLOOR + 172]):
        d.line((0, y, W, y), fill=(74, 82, 112, 38 + i * 5), width=2)
    # crimson carpet runner (perspective)
    def px(y, half):
        return (960 - half, y, 960 + half, y)
    carpet = [(FLOOR, 862, 1058), (W + 50, 800, 1210)]
    d.polygon([(960 - 800, H + 40), (960 + 800, H + 40), (960 + 250, FLOOR + 4), (960 - 250, FLOOR + 4)],
              fill=(72, 16, 26, 255))
    d.polygon([(960 - 716, H + 40), (960 + 716, H + 40), (960 + 222, FLOOR + 4), (960 - 222, FLOOR + 4)],
              fill=(98, 22, 32, 255))
    # carpet gold borders
    for s in (-1, 1):
        d.line([(960 + s * 800, H + 40), (960 + s * 250, FLOOR + 4)], fill=(214, 154, 64, 210), width=9)
        d.line([(960 + s * 716, H + 40), (960 + s * 222, FLOOR + 4)], fill=(214, 154, 64, 160), width=4)
    # carpet diamond motif
    for i, y in enumerate([FLOOR + 62, FLOOR + 140, FLOOR + 244]):
        half = 190 + i * 110
        d.polygon([(960, y - 26 - i * 10), (960 + half * 0.45, y), (960, y + 26 + i * 10), (960 - half * 0.45, y)],
                  outline=(224, 170, 86, 120), fill=None, width=4)
    # stone lanterns flanking the carpet
    for lx in (560, 1360):
        ly = 880
        d.rectangle((lx - 16, ly - 70, lx + 16, ly + 24), fill=(26, 28, 44, 255), outline=(70, 74, 98, 255), width=3)
        d.rectangle((lx - 34, ly - 86, lx + 34, ly - 66), fill=(34, 36, 54, 255), outline=(78, 82, 108, 255), width=3)
        d.rectangle((lx - 26, ly - 128, lx + 26, ly - 86), fill=(50, 34, 40, 255), outline=(84, 62, 60, 255), width=3)
        d.rectangle((lx - 14, ly - 120, lx + 14, ly - 94), fill=(255, 186, 96, 255))
        d.polygon([(lx - 46, ly - 126), (lx + 46, ly - 126), (lx + 28, ly - 148), (lx - 28, ly - 148)],
                  fill=(20, 22, 38, 255), outline=(70, 74, 98, 255))
        d.rectangle((lx - 30, ly + 16, lx + 30, ly + 32), fill=(22, 24, 40, 255), outline=(64, 68, 90, 255), width=2)
    # big braziers at the far sides
    for bx in (150, 1770):
        d.rectangle((bx - 30, 800, bx + 30, 892), fill=(16, 18, 32, 255), outline=(66, 58, 72, 255), width=4)
        d.polygon([(bx - 68, 772), (bx + 68, 772), (bx + 44, 806), (bx - 44, 806)],
                  fill=(28, 22, 34, 255), outline=(100, 70, 62, 255))
        d.polygon([(bx - 44, 772), (bx - 26, 730), (bx - 6, 754), (bx + 8, 704), (bx + 26, 746), (bx + 46, 726), (bx + 44, 772)],
                  fill=(255, 140, 54, 255))
        d.polygon([(bx - 24, 772), (bx - 8, 742), (bx + 4, 756), (bx + 14, 724), (bx + 28, 766), (bx + 22, 772)],
                  fill=(255, 216, 120, 255))
    return base, FLOOR


def draw_overlays(base):
    # warm light pools on courtyard + brazier glows
    def warm(g):
        g.rectangle((1150, 560, 1480, 760), fill=(140, 66, 40))
        g.ellipse((30, 660, 290, 920), fill=(255, 120, 44))
        g.ellipse((1630, 660, W - 30, 920), fill=(255, 120, 44))
        g.ellipse((470, 800, 650, 960), fill=(255, 150, 60))
        g.ellipse((1270, 800, 1450, 960), fill=(255, 150, 60))
    base = add_glow(base, warm, blur=80, strength=0.55)
    # warm rim glow near horizon
    def horizon(g):
        g.rectangle((0, 690, W, 840), fill=(180, 84, 44))
    base = add_glow(base, horizon, blur=110, strength=0.18)
    # drifting static embers
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer, "RGBA")
    for _ in range(120):
        x = rng.randint(0, W)
        y = rng.randint(380, 1020)
        r = rng.choice([1, 1, 2, 2, 3])
        c = rng.choice([(255, 170, 80), (255, 120, 60), (255, 220, 140)])
        d.ellipse((x - r, y - r, x + r, y + r), fill=(*c, rng.randint(40, 130)))
    base = add_layer(base, layer)
    # soft foreground petals in corners (out of focus silhouettes)
    d = ImageDraw.Draw(base, "RGBA")
    for cx, cy, n, spread in [(60, 30, 22, 240), (W - 40, 20, 20, 250)]:
        for _ in range(n):
            x = cx + rng.randint(-spread, spread)
            y = cy + abs(rng.randint(-spread, spread)) * 0.55
            rr = rng.randint(5, 11)
            c = rng.choice([(255, 150, 170), (240, 110, 150), (255, 190, 190)])
            d.ellipse((x - rr, y - rr * 0.6, x + rr, y + rr * 0.6), fill=(*c, rng.randint(40, 95)))
    base = top_fade(base, 220, 0.5)
    base = vignette(base, 0.82, 1.9)
    base = grain(base, 2.4, seed=29)
    return base


def build():
    sky = vgrad((W, H), [(0.0, (5, 9, 24)), (0.28, (16, 20, 50)), (0.5, (56, 36, 76)),
                         (0.63, (135, 58, 76)), (0.71, (226, 112, 66)), (0.76, (255, 168, 92)),
                         (0.81, (72, 38, 56)), (1.0, (7, 8, 16))])
    base = draw_sky(sky)
    base = draw_mountains(base)
    base = draw_shrine(base)
    base, floor = draw_courtyard(base)
    base = draw_overlays(base)
    save_rgb(base, BG_DIR / "ember_temple.png")
    print("wrote", BG_DIR / "ember_temple.png")


if __name__ == "__main__":
    build()
