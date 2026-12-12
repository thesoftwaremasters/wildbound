#!/usr/bin/env python3
"""Generate WILDBOUND's procedural, seamlessly tileable textures.

All textures are authored from noise and simple vector strokes so the project
ships with no third-party texture licenses. Run from the project root:

    python3 tools/generate_textures.py

Outputs:
    assets/textures/grass_detail.png   - grayscale meadow detail
    assets/textures/rock_detail.png    - grayscale rock/cliff detail
    assets/textures/bark_detail.png    - grayscale bark detail
    assets/textures/grass_blade.png    - alpha-tested grass tuft card
    assets/textures/flower.png         - alpha-tested wildflower card
    assets/textures/flame.png          - campfire particle sprite
    assets/textures/leaf_card.png      - soft leaf cluster alpha card (unused, future)
"""
from __future__ import annotations

import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")
SIZE = 512
rng = np.random.default_rng(20261212)


def periodic_noise(size: int, scale: float, seed: int) -> np.ndarray:
    """Seamless fractal noise built from random-phase sinusoids."""
    r = np.random.default_rng(seed)
    y, x = np.mgrid[0:size, 0:size].astype(np.float64) / size
    out = np.zeros((size, size), dtype=np.float64)
    amp = 1.0
    total = 0.0
    freq = max(1.0, scale)
    for _ in range(5):
        for _ in range(3):
            kx = int(round(freq * (0.6 + r.random() * 0.8)))
            ky = int(round(freq * (0.6 + r.random() * 0.8)))
            if kx == 0:
                kx = 1
            if ky == 0:
                ky = 1
            phase = r.random() * np.pi * 2
            out += amp * np.sin(2 * np.pi * (kx * x + ky * y) + phase)
        amp *= 0.5
        total += amp * 3
        freq *= 2.0
    out /= max(total, 1e-6)
    return (out - out.min()) / max(out.max() - out.min(), 1e-6)


def to_img(arr: np.ndarray, size: int) -> Image.Image:
    a = np.clip(arr, 0, 1) * 255
    return Image.fromarray(a.astype(np.uint8), "L").resize((size, size), Image.LANCZOS)


def grass_detail() -> None:
    base = periodic_noise(SIZE, 5, 1) * 0.45 + periodic_noise(SIZE, 22, 2) * 0.25
    fine = periodic_noise(SIZE, 120, 3) * 0.2
    img = Image.fromarray((np.clip(base + fine + 0.25, 0, 1) * 255).astype(np.uint8), "L")
    draw = ImageDraw.Draw(img)
    r = np.random.default_rng(11)
    # Fine grass blades.
    for _ in range(2600):
        x = r.random() * SIZE
        y = r.random() * SIZE
        length = 6 + r.random() * 22
        angle = (r.random() - 0.5) * 0.7 - 0.25
        dx = np.sin(angle) * length
        dy = np.cos(angle) * length
        shade = int(90 + r.random() * 100)
        draw.line([(x, y), (x + dx, y - dy)], fill=shade, width=1)
    img = img.filter(ImageFilter.GaussianBlur(0.4))
    img.save(os.path.join(OUT, "grass_detail.png"))


def rock_detail() -> None:
    base = periodic_noise(SIZE, 4, 21) * 0.5 + periodic_noise(SIZE, 18, 22) * 0.3
    img = to_img(np.clip(base + 0.25, 0, 1), SIZE)
    draw = ImageDraw.Draw(img)
    r = np.random.default_rng(23)
    # Cracks and strata.
    for _ in range(90):
        x = r.random() * SIZE
        y = r.random() * SIZE
        points = [(x, y)]
        angle = r.random() * np.pi * 2
        for _ in range(4 + int(r.random() * 8)):
            angle += (r.random() - 0.5) * 0.8
            step = 8 + r.random() * 26
            x += np.cos(angle) * step
            y += np.sin(angle) * step
            points.append((x, y))
        draw.line(points, fill=int(40 + r.random() * 50), width=1 + int(r.random() * 2))
    for _ in range(60):
        y = r.random() * SIZE
        draw.line([(0, y), (SIZE, y + (r.random() - 0.5) * 30)], fill=130, width=1)
    img = img.filter(ImageFilter.GaussianBlur(0.6))
    img.save(os.path.join(OUT, "rock_detail.png"))


def bark_detail() -> None:
    base = periodic_noise(SIZE, 3, 31) * 0.3
    img = to_img(np.clip(base + 0.4, 0, 1), SIZE)
    draw = ImageDraw.Draw(img)
    r = np.random.default_rng(32)
    for _ in range(220):
        x = r.random() * SIZE
        w = 1 + r.random() * 4
        shade = int(50 + r.random() * 90)
        draw.line([(x, 0), (x + (r.random() - 0.5) * 24, SIZE)], fill=shade, width=int(w))
    img = img.filter(ImageFilter.GaussianBlur(0.5))
    img.save(os.path.join(OUT, "bark_detail.png"))


def grass_blade() -> None:
    scale = 4
    w, h = 256, 256
    img = Image.new("RGBA", (w * scale, h * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    r = np.random.default_rng(41)
    colors = [(190, 210, 160), (150, 190, 120), (210, 220, 170), (120, 160, 90)]
    for i in range(17):
        base_x = w * (0.12 + 0.76 * (i / 16)) * scale + (r.random() - 0.5) * 30
        top_x = base_x + (r.random() - 0.5) * 120 * scale
        top_y = h * (0.05 + r.random() * 0.35) * scale
        width = (4 + r.random() * 7) * scale
        col = colors[r.integers(0, len(colors))]
        mid_x = base_x + (top_x - base_x) * 0.5 + (r.random() - 0.5) * 20 * scale
        mid_y = h * 0.6 * scale
        draw.polygon([
            (base_x - width, h * scale),
            (base_x + width, h * scale),
            (mid_x + width * 0.6, mid_y),
            (top_x, top_y),
            (mid_x - width * 0.6, mid_y),
        ], fill=(*col, 255))
    # Seed heads on a few blades.
    for _ in range(4):
        x = r.uniform(w * 0.2, w * 0.8) * scale
        y = r.uniform(h * 0.08, h * 0.3) * scale
        for j in range(4):
            draw.ellipse([x - 4 * scale, y + j * 5 * scale - 3 * scale,
                          x + 4 * scale, y + j * 5 * scale + 3 * scale],
                         fill=(205, 195, 140, 230))
    img = img.resize((w, h), Image.LANCZOS)
    img.save(os.path.join(OUT, "grass_blade.png"))


def flower() -> None:
    scale = 4
    w, h = 128, 128
    img = Image.new("RGBA", (w * scale, h * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    # Stem and leaves.
    draw.line([(w * 0.5 * scale, h * scale), (w * 0.5 * scale, h * 0.42 * scale)],
              fill=(90, 130, 70, 255), width=3 * scale)
    draw.polygon([(w * 0.5 * scale, h * 0.7 * scale), (w * 0.32 * scale, h * 0.62 * scale),
                  (w * 0.5 * scale, h * 0.58 * scale)], fill=(100, 145, 80, 255))
    # Petals (white, tinted at runtime).
    cx, cy = w * 0.5 * scale, h * 0.34 * scale
    for i in range(6):
        ang = i / 6 * np.pi * 2
        px = cx + np.cos(ang) * 12 * scale
        py = cy + np.sin(ang) * 12 * scale
        draw.ellipse([px - 11 * scale, py - 11 * scale, px + 11 * scale, py + 11 * scale],
                     fill=(245, 242, 225, 255))
    draw.ellipse([cx - 7 * scale, cy - 7 * scale, cx + 7 * scale, cy + 7 * scale],
                 fill=(235, 190, 80, 255))
    img = img.resize((w, h), Image.LANCZOS)
    img.save(os.path.join(OUT, "flower.png"))


def flame() -> None:
    w = 128
    y, x = np.mgrid[0:w, 0:w].astype(np.float64)
    cx, cy = w / 2, w * 0.58
    d = np.sqrt(((x - cx) / (w * 0.34)) ** 2 + ((y - cy) / (w * 0.46)) ** 2)
    core = np.clip(1.0 - d, 0, 1) ** 1.4
    rgba = np.zeros((w, w, 4), dtype=np.uint8)
    rgba[..., 0] = np.clip(255 * np.minimum(1, core * 2.0), 0, 255)
    rgba[..., 1] = np.clip(255 * np.minimum(1, core * 1.3), 0, 255)
    rgba[..., 2] = np.clip(255 * np.maximum(0, core * 2.0 - 1.2), 0, 255)
    rgba[..., 3] = np.clip(255 * np.minimum(1, core * 1.8), 0, 255)
    Image.fromarray(rgba, "RGBA").save(os.path.join(OUT, "flame.png"))


def leaf_card() -> None:
    scale = 4
    w = 256
    img = Image.new("RGBA", (w * scale, w * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    r = np.random.default_rng(51)
    for _ in range(90):
        x = r.uniform(w * 0.1, w * 0.9) * scale
        y = r.uniform(w * 0.1, w * 0.9) * scale
        rx = r.uniform(5, 12) * scale
        ry = r.uniform(9, 20) * scale
        ang = r.uniform(0, 360)
        leaf = Image.new("RGBA", (int(rx * 2.5), int(ry * 2.5)), (0, 0, 0, 0))
        d2 = ImageDraw.Draw(leaf)
        d2.ellipse([rx * 0.25, ry * 0.25, rx * 2.25, ry * 2.25], fill=(70, 110, 55, 255))
        leaf = leaf.rotate(ang, expand=True, resample=Image.BICUBIC)
        img.alpha_composite(leaf, (int(x - leaf.width / 2), int(y - leaf.height / 2)))
    img = img.resize((w, w), Image.LANCZOS)
    img.save(os.path.join(OUT, "leaf_card.png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    grass_detail()
    rock_detail()
    bark_detail()
    grass_blade()
    flower()
    flame()
    leaf_card()
    print("Textures written to", os.path.abspath(OUT))
