"""Convert a Mental Breakdown glow skin into assets for pattern mode.

The game's weapon skin shader does not show a pattern texture's colours. It
reads the pattern as a value and looks that value up in a colour strip
(pattern_gradient). So a full-colour image used as a pattern comes out in the
default gradient's grey/red.

This script quantizes the skin art to a small palette sorted by brightness,
writes the palette index as the pattern (pattern_auto.dds), and writes the
palette as the gradient strip (pattern_gradient_auto.dds). If the lookup
behaves slightly differently than assumed, colours slide along a
brightness-sorted ramp instead of turning into noise.

Usage: python make_pattern.py <skin dir> [<skin dir> ...]
"""
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image

PALETTE = 96          # > ~106 entries collide near white after sRGB decoding
MAX_SIZE = 1024
GRADIENT_H = 16


def lin_to_srgb(x):
    x = np.clip(x, 0, 1)
    return np.where(x <= 0.0031308, 12.92 * x, 1.055 * np.power(x, 1 / 2.4) - 0.055)


def write_dds_rgba(path, rgba):
    """Uncompressed A8R8G8B8 DDS, no mipmaps."""
    h, w, _ = rgba.shape
    header = struct.pack(
        '<4s7I44x8I5I',
        b'DDS ', 124,
        0x1 | 0x2 | 0x4 | 0x1000 | 0x8,  # caps, height, width, pixelformat, pitch
        h, w, w * 4, 0, 0,
        32, 0x41, 0, 32,                 # pixel format: RGB | ALPHAPIXELS
        0x00FF0000, 0x0000FF00, 0x000000FF, 0xFF000000,
        0x1000, 0, 0, 0, 0,              # caps: texture
    )
    bgra = rgba[:, :, [2, 1, 0, 3]].astype(np.uint8)
    Path(path).write_bytes(header + bgra.tobytes())


def source_image(skin):
    for name in ('illum.dds', 'base.dds'):
        p = skin / name
        if p.exists():
            return Image.open(p).convert('RGB')
    raise FileNotFoundError(f'{skin}: no illum.dds or base.dds')


def convert(skin):
    img = source_image(skin)

    scale = min(1.0, MAX_SIZE / max(img.size))
    w = max(4, int(img.width * scale) // 4 * 4)
    h = max(4, int(img.height * scale) // 4 * 4)
    if (w, h) != img.size:
        img = img.resize((w, h), Image.LANCZOS)

    q = img.quantize(colors=PALETTE, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    pal = np.array(q.getpalette()[:PALETTE * 3], dtype=np.float64).reshape(-1, 3)
    idx = np.array(q)

    # Sort palette by brightness so neighbouring entries look alike.
    luma = pal @ np.array([0.2126, 0.7152, 0.0722])
    order = np.argsort(luma, kind='stable')
    rank = np.empty(PALETTE, dtype=np.int64)
    rank[order] = np.arange(PALETTE)

    # Pattern is sampled as sRGB, so store each rank so it decodes to the
    # centre of its gradient texel.
    centres = (np.arange(PALETTE) + 0.5) / PALETTE
    code = np.round(lin_to_srgb(centres) * 255).astype(np.uint8)

    v = code[rank[idx]]
    pattern = np.dstack([v, v, v, np.full_like(v, 255)])
    write_dds_rgba(skin / 'pattern_auto.dds', pattern)

    strip = pal[order].astype(np.uint8)                     # PALETTE x 3
    grad = np.repeat(strip[None, :, :], GRADIENT_H, axis=0)  # H x PALETTE x 3
    grad = np.dstack([grad, np.full(grad.shape[:2], 255, np.uint8)])
    write_dds_rgba(skin / 'pattern_gradient_auto.dds', grad)

    return w, h, len(set(code.tolist()))


if __name__ == '__main__':
    for arg in sys.argv[1:]:
        skin = Path(arg)
        w, h, unique = convert(skin)
        print(f'{skin.name}: pattern {w}x{h}, {unique}/{PALETTE} distinct codes')
