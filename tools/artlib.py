"""Shared drawing helpers for FIGHT NIGHT's procedural art pipeline."""
from __future__ import annotations

import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"
BG_DIR = ASSETS / "backgrounds"
UI_DIR = ASSETS / "ui"
FONT_DIR = ASSETS / "fonts"
W, H = 1920, 1080

ANTON = str(FONT_DIR / "Anton-Regular.ttf")
RAJ_B = str(FONT_DIR / "Rajdhani-Bold.ttf")
RAJ_SB = str(FONT_DIR / "Rajdhani-SemiBold.ttf")
RAJ_M = str(FONT_DIR / "Rajdhani-Medium.ttf")


def font(path: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(path, size)


def rgb(hexstr: str, a: int = 255) -> tuple[int, int, int, int]:
    s = hexstr.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


def lerp(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(len(a)))


def multi_stop(stops, t):
    if t <= stops[0][0]:
        return stops[0][1]
    for i in range(len(stops) - 1):
        p0, c0 = stops[i]
        p1, c1 = stops[i + 1]
        if p0 <= t <= p1:
            k = (t - p0) / max(1e-6, p1 - p0)
            return lerp(c0, c1, k)
    return stops[-1][1]


def vgrad(size, stops, horizontal=False):
    """Opaque RGB gradient image. Stops: [(0..1, (r,g,b)), ...]."""
    w, h = size
    n = w if horizontal else h
    cols = []
    for i in range(n):
        c = multi_stop(stops, i / max(1, n - 1))
        cols.append((int(c[0]), int(c[1]), int(c[2]), 255))
    arr = np.array(cols, dtype=np.uint8)
    if horizontal:
        arr = np.tile(arr[None, :, :], (h, 1, 1))
    else:
        arr = np.tile(arr[:, None, :], (1, w, 1))
    return Image.fromarray(arr, "RGBA")


def add_glow(base: Image.Image, draw_fn, blur: float = 30, strength: float = 1.0) -> Image.Image:
    """Additive blurred glow of whatever draw_fn paints on a black canvas."""
    layer = Image.new("RGB", base.size, (0, 0, 0))
    draw_fn(ImageDraw.Draw(layer))
    blurred = layer.filter(ImageFilter.GaussianBlur(blur))
    a = np.asarray(base.convert("RGB")).astype(np.float32)
    b = np.asarray(blurred).astype(np.float32)
    out = np.clip(a + b * strength, 0, 255).astype(np.uint8)
    return Image.fromarray(out, "RGB").convert("RGBA")


def add_layer(base: Image.Image, layer: Image.Image) -> Image.Image:
    return Image.alpha_composite(base.convert("RGBA"), layer.convert("RGBA"))


def overlay_mask(base: Image.Image, color, mask: Image.Image) -> Image.Image:
    """Paint a solid colour through an L mask."""
    layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
    solid = Image.new("RGBA", base.size, color if len(color) == 4 else (*color, 255))
    layer.paste(solid, (0, 0), mask)
    return Image.alpha_composite(base.convert("RGBA"), layer)


def vignette(img: Image.Image, strength: float = 0.72, power: float = 2.2) -> Image.Image:
    w, h = img.size
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    nx = (xx - w / 2) / (w / 2)
    ny = (yy - h / 2) / (h / 2)
    d = np.sqrt(nx * nx + ny * ny) / math.sqrt(2.0)
    mask = np.clip((d * 1.12) ** power, 0, 1) * strength
    arr = np.asarray(img.convert("RGB")).astype(np.float32)
    arr *= (1.0 - mask)[..., None]
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def top_fade(img: Image.Image, height: int = 210, strength: float = 0.55) -> Image.Image:
    w, h = img.size
    ramp = np.clip(np.linspace(1.0, 0.0, height), 0, 1) ** 1.4 * strength
    arr = np.asarray(img.convert("RGB")).astype(np.float32)
    arr[:height] *= (1.0 - ramp)[:, None, None]
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def grain(img: Image.Image, amount: float = 3.0, seed: int = 7) -> Image.Image:
    rng = np.random.default_rng(seed)
    arr = np.asarray(img.convert("RGB")).astype(np.float32)
    noise = rng.normal(0, amount, (img.size[1], img.size[0], 1))
    arr = np.clip(arr + noise, 0, 255).astype(np.uint8)
    return Image.fromarray(arr, "RGB").convert("RGBA")


def save_rgb(img: Image.Image, path: Path):
    path.parent.mkdir(parents=True, exist_ok=True)
    img.convert("RGB").save(path, "PNG", optimize=True)


def radial_glow(size, center, radius, color, alpha=255):
    """Soft additive-looking sprite as RGBA image (not pre-multiplied)."""
    w, h = size
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.sqrt((xx - center[0]) ** 2 + (yy - center[1]) ** 2) / max(1e-6, radius)
    a = np.clip(1.0 - d, 0, 1) ** 2.2
    out = np.zeros((h, w, 4), dtype=np.uint8)
    out[..., 0] = color[0]
    out[..., 1] = color[1]
    out[..., 2] = color[2]
    out[..., 3] = (a * alpha).astype(np.uint8)
    return Image.fromarray(out, "RGBA")
