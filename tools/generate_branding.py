"""Generates the FIGHT NIGHT logo and app icon."""
from __future__ import annotations

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from artlib import ANTON, RAJ_B, UI_DIR, font, rgb, vgrad, add_layer


def colorize(mask: Image.Image, color) -> Image.Image:
    solid = Image.new("RGBA", mask.size, color)
    solid.putalpha(mask)
    return solid


def text_layer(text, size, fill_color=(255, 255, 255, 255), stroke_w=0, stroke_color=(0, 0, 0, 255),
               shear=0.14, font_path=ANTON, pad=40):
    """Returns (rgba image tightly around text, baseline-independent size)."""
    f = font(font_path, size)
    tmp = Image.new("RGBA", (10, 10))
    box = ImageDraw.Draw(tmp).textbbox((0, 0), text, font=f, stroke_width=stroke_w)
    tw, th = box[2] - box[0], box[3] - box[1]
    cw, ch = tw + pad * 2 + 20, th + pad * 2 + 20
    layer = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    ox, oy = pad - box[0], pad - box[1]
    if stroke_w > 0:
        d.text((ox, oy), text, font=f, fill=stroke_color, stroke_width=stroke_w, stroke_fill=stroke_color)
    d.text((ox, oy), text, font=f, fill=fill_color)
    if abs(shear) > 0.001:
        out_w = cw + int(shear * ch) + 10
        # lean right at the top: x_in = x_out + shear * y - shear * ch / 2
        layer = layer.transform((out_w, ch), Image.AFFINE, (1, shear, -shear * ch * 0.5, 0, 1, 0),
                                resample=Image.BICUBIC)
    return layer


def gradient_text(text, size, stops, stroke_w, stroke_color, shear=0.14, glow_strokes=None):
    """Builds a sheared text with vertical gradient fill and outlined stroke."""
    f = font(ANTON, size)
    tmp = Image.new("RGBA", (10, 10))
    box = ImageDraw.Draw(tmp).textbbox((0, 0), text, font=f, stroke_width=stroke_w)
    tw, th = box[2] - box[0], box[3] - box[1]
    pad = 50
    cw, ch = tw + pad * 2 + 20, th + pad * 2 + 20
    ox, oy = pad - box[0], pad - box[1]
    base = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d = ImageDraw.Draw(base)
    # outer stroke
    d.text((ox, oy), text, font=f, fill=stroke_color, stroke_width=stroke_w, stroke_fill=stroke_color)
    # fill mask
    mask = Image.new("L", (cw, ch), 0)
    ImageDraw.Draw(mask).text((ox, oy), text, font=f, fill=255)
    grad = vgrad((cw, ch), stops).convert("RGB")
    fill = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    fill.paste(grad, (0, 0), mask)
    # bevel highlight: draw slightly offset white text at low alpha masked by fill
    hi_mask = Image.new("L", (cw, ch), 0)
    ImageDraw.Draw(hi_mask).text((ox, oy - 5), text, font=f, fill=110)
    minus = Image.new("L", (cw, ch), 0)
    ImageDraw.Draw(minus).text((ox, oy), text, font=f, fill=255)
    # keep only highlight inside glyph minus offset -> top edges
    hi = Image.eval(Image.composite(hi_mask, Image.new("L", (cw, ch), 0), minus), lambda v: v)
    base = Image.alpha_composite(base, fill)
    # gradient mask for bevel (white at top)
    bev = Image.new("RGBA", (cw, ch), (255, 255, 255, 0))
    top_mask = Image.new("L", (cw, ch), 0)
    ImageDraw.Draw(top_mask).text((ox, oy - 4), text, font=f, fill=95)
    core = Image.new("L", (cw, ch), 0)
    ImageDraw.Draw(core).text((ox, oy), text, font=f, fill=255)
    edge = np.clip(np.asarray(top_mask).astype(np.int16) - np.asarray(core).astype(np.int16), 0, 255).astype(np.uint8)
    bev.putalpha(Image.fromarray(edge))
    base = Image.alpha_composite(base, bev)
    # mask out anything outside fill so nothing spills
    keep = Image.new("L", (cw, ch), 0)
    ImageDraw.Draw(keep).text((ox, oy), text, font=f, fill=255, stroke_width=stroke_w, stroke_fill=255)
    base.putalpha(Image.composite(base.getchannel("A"), Image.new("L", (cw, ch), 0), keep))
    # shear
    out_w = cw + int(shear * ch) + 10
    base = base.transform((out_w, ch), Image.AFFINE, (1, shear, -shear * ch * 0.5, 0, 1, 0),
                          resample=Image.BICUBIC)
    return base


def glow_from(alpha: Image.Image, color, blur: float, strength: float = 1.0) -> Image.Image:
    a = alpha.filter(ImageFilter.GaussianBlur(blur))
    arr = (np.asarray(a).astype(np.float32) / 255.0) ** 2.4 * 255.0 * strength
    a2 = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    return colorize(a2, color)


def spaced_text(draw, cx, y, text, fnt, fill, spacing=8, anchor_center=True):
    widths = [draw.textlength(ch, font=fnt) for ch in text]
    total = sum(widths) + spacing * (len(text) - 1)
    x = cx - total / 2 if anchor_center else cx
    for ch, w in zip(text, widths):
        draw.text((x, y), ch, font=fnt, fill=fill)
        x += w + spacing
    return total


def build_logo():
    W, H = 1500, 740
    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))

    fight = gradient_text("FIGHT", 300, [(0.0, (255, 252, 244)), (0.48, (255, 232, 205)),
                                         (0.62, (255, 166, 92)), (1.0, (208, 38, 46))],
                          12, (8, 6, 16, 255), shear=0.13)
    night = gradient_text("NIGHT", 300, [(0.0, (188, 250, 255)), (0.38, (88, 224, 255)),
                                         (0.64, (40, 130, 240)), (1.0, (138, 46, 210))],
                          12, (6, 7, 20, 255), shear=0.13)

    # layout: FIGHT top-left, NIGHT offset right below
    fx, fy = 28, 18
    nx, ny = 170, 252
    fw, fh = fight.size
    nw, nh = night.size

    # diagonal slash accents behind the words
    bg = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    bd = ImageDraw.Draw(bg)
    bd.polygon([(70, 300), (130, 60), (176, 60), (116, 300)], fill=(255, 58, 62, 235))
    bd.polygon([(126, 300), (166, 138), (196, 138), (156, 300)], fill=(255, 140, 62, 200))
    bd.line((1330, 96, 1420, 40), fill=(88, 226, 255, 230), width=10)
    bd.line((1376, 126, 1470, 68), fill=(88, 226, 255, 160), width=6)
    bd.line((1060, 24, 1178, 24), fill=(255, 76, 110, 190), width=5)
    bd.line((36, 668, 136, 668), fill=(255, 76, 110, 220), width=5)
    canvas = Image.alpha_composite(canvas, bg)

    # glows behind text
    for layer, pos, color, blur, strength in [
        (fight, (fx, fy), (255, 58, 54), 34, 0.34),
        (fight, (fx, fy), (255, 132, 52), 9, 0.24),
        (night, (nx, ny), (44, 196, 255), 34, 0.34),
        (night, (nx, ny), (156, 68, 255), 9, 0.22),
    ]:
        a = layer.getchannel("A")
        glow = glow_from(a, color, blur, strength)
        full = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        # glow must stay inside the logo canvas: crop if needed
        gw, gh = min(glow.size[0], W - pos[0]), min(glow.size[1], H - pos[1])
        full.alpha_composite(glow.crop((0, 0, gw, gh)), pos)
        canvas = Image.alpha_composite(canvas, full)

    # hard offset shadows
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sh.alpha_composite(colorize(fight.getchannel("A"), (10, 6, 20, 190)), (fx + 10, fy + 12))
    sh.alpha_composite(colorize(night.getchannel("A"), (6, 8, 26, 190)), (nx + 10, ny + 12))
    canvas = Image.alpha_composite(canvas, sh)

    # actual words
    canvas.alpha_composite(fight, (fx, fy))
    canvas.alpha_composite(night, (nx, ny))

    # subtitle strip
    tag = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    td = ImageDraw.Draw(tag)
    td.rounded_rectangle((52, 664, 746, 716), radius=6, fill=(8, 8, 20, 210), outline=(255, 70, 90, 230), width=3)
    spaced_text(td, 399, 671, "NEON ARENA  //  MOBILE EDITION", font(RAJ_B, 31), (255, 226, 212, 255), spacing=3)
    td.rounded_rectangle((1150, 668, 1448, 716), radius=6, fill=(8, 8, 20, 200), outline=(72, 220, 255, 200), width=2)
    spaced_text(td, 1299, 675, "ENTER THE ARENA", font(RAJ_B, 25), (160, 236, 255, 255), spacing=3)
    canvas = Image.alpha_composite(canvas, tag)

    # subtle scratches for grit
    sc = Image.new("L", (W, H), 0)
    sd = ImageDraw.Draw(sc)
    for _ in range(34):
        x = np.random.default_rng(100 + _).integers(70, 1250)
        y = np.random.default_rng(200 + _).integers(70, 560)
        ln = int(np.random.default_rng(300 + _).integers(14, 70))
        sd.line((x, y, x + ln, y - int(ln * 0.2)), fill=110, width=int(np.random.default_rng(400 + _).integers(1, 3)))
    # subdue scratches: only tiny partial transparency over letters
    arr = np.asarray(canvas).astype(np.float32)
    scratch = np.asarray(sc).astype(np.float32) / 255.0
    arr[..., 3] *= (1.0 - scratch * 0.55)
    canvas = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")

    # bbox crop to content, keeping small padding
    bbox = canvas.getbbox()
    canvas = canvas.crop((max(0, bbox[0] - 8), max(0, bbox[1] - 8), min(W, bbox[2] + 8), min(H, bbox[3] + 8)))
    UI_DIR.mkdir(parents=True, exist_ok=True)
    canvas.save(UI_DIR / "logo.png")
    print("wrote", UI_DIR / "logo.png", canvas.size)

    # compact wordmark for small spaces
    word = gradient_text("FIGHT NIGHT", 128, [(0.0, (255, 250, 240)), (0.55, (255, 196, 130)), (1.0, (232, 56, 56))],
                         8, (8, 6, 16, 255), shear=0.12)
    cc = Image.new("RGBA", (word.size[0] + 20, word.size[1] + 10), (0, 0, 0, 0))
    cc.alpha_composite(word, (10, 5))
    bbox = cc.getbbox()
    cc = cc.crop((max(0, bbox[0] - 4), max(0, bbox[1] - 4), cc.size[0], min(cc.size[1], bbox[3] + 4)))
    cc.save(UI_DIR / "wordmark.png")
    print("wrote", UI_DIR / "wordmark.png", cc.size)
    return canvas


def build_icon():
    S = 512
    icon = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    # rounded square background
    bg = vgrad((S, S), [(0.0, (20, 14, 40)), (0.5, (10, 10, 26)), (1.0, (42, 10, 24))])
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).rounded_rectangle((10, 10, S - 10, S - 10), radius=96, fill=255)
    icon.paste(bg, (0, 0), mask)
    d = ImageDraw.Draw(icon, "RGBA")
    # ring + diagonal slash
    d.ellipse((70, 70, 442, 442), outline=(255, 72, 76, 240), width=14)
    d.ellipse((104, 104, 408, 408), outline=(78, 224, 255, 160), width=5)
    d.polygon([(230, 340), (330, 170), (376, 170), (276, 340)], fill=(255, 66, 66, 240))
    d.polygon([(300, 340), (388, 196), (414, 196), (326, 340)], fill=(255, 150, 64, 220))
    # FN letters
    fn = gradient_text("FN", 236, [(0.0, (255, 253, 246)), (0.55, (255, 232, 205)), (1.0, (255, 150, 86))],
                       10, (6, 5, 14, 255), shear=0.12)
    # center it
    fx = (S - fn.size[0]) // 2 + 6
    fy = (S - fn.size[1]) // 2 + 4
    icon.alpha_composite(fn, (fx, fy))
    # border
    d.rounded_rectangle((10, 10, S - 10, S - 10), radius=96, outline=(255, 228, 214, 230), width=8)
    UI_DIR.mkdir(parents=True, exist_ok=True)
    icon.save(UI_DIR / "icon.png")
    print("wrote", UI_DIR / "icon.png")


if __name__ == "__main__":
    build_logo()
    build_icon()
