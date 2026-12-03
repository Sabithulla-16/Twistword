#!/usr/bin/env python3
"""Generates a Coral + Navy tile-based Android launcher icon (ic_launcher.png)
using pure Python zlib/struct PNG encoding (no Pillow dependency)."""

import os
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DENSITIES = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}


def encode_png(width: int, height: int, rgba: bytes) -> bytes:
    def chunk(tag: bytes, data: bytes) -> bytes:
        return (
            struct.pack("!I", len(data))
            + tag
            + data
            + struct.pack("!I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        raw.extend(rgba[y * stride : (y + 1) * stride])

    ihdr = struct.pack("!IIBBBBB", width, height, 8, 6, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", ihdr)
        + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + chunk(b"IEND", b"")
    )


def inside_rounded_rect(x: float, y: float, x0: float, y0: float, x1: float, y1: float, r: float) -> bool:
    if x < x0 or x > x1 or y < y0 or y > y1:
        return False
    cx = min(max(x, x0 + r), x1 - r)
    cy = min(max(y, y0 + r), y1 - r)
    return (x - cx) ** 2 + (y - cy) ** 2 <= r ** 2


def render_icon(size: int) -> bytes:
    buf = bytearray(size * size * 4)
    coral = (255, 107, 94, 255)
    cream = (255, 248, 241, 255)
    navy = (38, 56, 89, 255)
    peach = (255, 164, 91, 255)

    for y in range(size):
        for x in range(size):
            nx = x / size
            ny = y / size
            # Outer rounded Coral square
            if not inside_rounded_rect(nx, ny, 0.06, 0.06, 0.94, 0.94, 0.22):
                px = (0, 0, 0, 0)
            # Inner cream tile
            elif inside_rounded_rect(nx, ny, 0.16, 0.16, 0.84, 0.84, 0.16):
                # Bold Navy "T" letterform
                in_top_bar = 0.28 <= ny <= 0.40 and 0.28 <= nx <= 0.72
                in_stem = 0.36 <= ny <= 0.74 and 0.43 <= nx <= 0.57
                # Peach corner pip
                in_pip = (nx - 0.73) ** 2 + (ny - 0.27) ** 2 <= 0.045 ** 2
                if in_pip:
                    px = peach
                elif in_top_bar or in_stem:
                    px = navy
                else:
                    px = cream
            else:
                px = coral

            idx = (y * size + x) * 4
            buf[idx : idx + 4] = bytes(px)

    return encode_png(size, size, bytes(buf))


def main() -> None:
    res_dir = os.path.join(ROOT, "android", "app", "src", "main", "res")
    for folder, size in DENSITIES.items():
        out = os.path.join(res_dir, folder, "ic_launcher.png")
        os.makedirs(os.path.dirname(out), exist_ok=True)
        with open(out, "wb") as f:
            f.write(render_icon(size))
    print(f"Generated ic_launcher.png for {len(DENSITIES)} densities.")


if __name__ == "__main__":
    main()
