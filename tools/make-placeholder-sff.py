#!/usr/bin/env python3
"""Generate the placeholder stage sprite sheet.

No hand-made art is in this repo: the only sprite data is this generated flat
gradient with a ground band, so milestone 1 has something the engine can draw.
Re-run after editing the palette below (an optional argument picks the
output path; it defaults to the stage folder):

    python3 tools/make-placeholder-sff.py [output.sff]

Image format: Elecbyte SFF version 1.0.0.1, one 8-bit indexed sprite whose
pixels are an RLE-compressed PCX image, as Ikemen GO's SFFv1 reader expects
(src/image.go: Sprite.read, Sprite.readPcxHeader, Sprite.RlePcxDecode).

File layout, all little-endian:

  0x000  512-byte header
          0x00  "ElecbyteSpr\\0"
          0x0C  verlo3, verlo2, verlo1, verhi  -> 1.0.0.1
          0x10  uint32 reserved
          0x14  uint32 sprite count
          0x18  uint32 first sprite header offset (0x200)
          0x1C  uint32 reserved
  0x200  32-byte sprite header
          0x00  uint32 end of this sprite's data (next sprite header)
          0x04  uint32 data size
          0x08  int16  axis x
          0x0A  int16  axis y
          0x0C  uint16 group
          0x0E  uint16 image
          0x10  uint16 linked sprite (0xFFFF = none)
  0x220  PCX header (128 bytes) + RLE pixel data
         palette block: 0x0C marker + 768 bytes, ending at end of file
"""

import struct
import sys
from pathlib import Path

WIDTH, HEIGHT = 320, 240
GROUND_Y = 190  # matches zoffset in placeholder.def

# Index 0 is transparent in SFF v1 (the reader forces its alpha to 0).
PALETTE = {
    0: (0, 0, 0),
    1: (26, 26, 32),    # sky, upper
    2: (38, 37, 45),    # sky, lower half
    3: (58, 52, 46),    # ground
    4: (74, 66, 58),    # ground, nearer the camera
}


def pixel_index(y: int) -> int:
    if y >= GROUND_Y + 20:
        return 4
    if y >= GROUND_Y:
        return 3
    return 1 if y < HEIGHT // 2 else 2


def build_pixels() -> bytes:
    rows = []
    for y in range(HEIGHT):
        rows.append(bytes((pixel_index(y),)) * WIDTH)
    return b"".join(rows)


def build_pcx(pixels: bytes) -> bytes:
    """8-bit, single plane, PCX RLE (encoding = 1).

    Runs are capped at 63 and never span a scanline, which is what
    Ikemen GO's RlePcxDecode expects (it clamps runs at bytes-per-line).
    """
    encoded = bytearray()
    for y in range(HEIGHT):
        row = pixels[y * WIDTH : (y + 1) * WIDTH]
        i = 0
        while i < len(row):
            value = row[i]
            run = 1
            while i + run < len(row) and row[i + run] == value and run < 63:
                run += 1
            if run > 1 or value >= 0xC0:
                encoded += bytes((0xC0 | run, value))
            else:
                encoded.append(value)
            i += run

    header = bytearray(128)
    header[0] = 0x0A  # manufacturer (ZSoft)
    header[1] = 0x05  # version 5
    header[2] = 0x01  # encoding: 1 = RLE
    header[3] = 0x08  # bits per pixel
    struct.pack_into("<HHHH", header, 4, 0, 0, WIDTH - 1, HEIGHT - 1)
    struct.pack_into("<HH", header, 12, 72, 72)   # dpi
    header[0x31] = 0x01                           # one colour plane
    struct.pack_into("<H", header, 0x32, WIDTH)   # bytes per scanline
    struct.pack_into("<H", header, 0x34, 1)       # palette info
    struct.pack_into("<HH", header, 0x36, WIDTH, HEIGHT)
    return bytes(header) + bytes(encoded)


def build_palette_block() -> bytes:
    palette = bytearray(768)
    for index, (r, g, b) in PALETTE.items():
        palette[index * 3 : index * 3 + 3] = bytes((r, g, b))
    return b"\x0c" + bytes(palette)


def build_sff() -> bytes:
    pcx = build_pcx(build_pixels())
    palette_block = build_palette_block()

    sprite_header_offset = 512
    pcx_offset = sprite_header_offset + 32
    total_size = pcx_offset + len(pcx) + len(palette_block)

    header = bytearray(512)
    header[0:12] = b"ElecbyteSpr\x00"
    header[0x0C:0x10] = bytes((1, 0, 0, 1))      # 1.0.0.1: verlo3,verlo2,verlo1,verhi
    struct.pack_into("<I", header, 0x14, 1)      # one sprite
    struct.pack_into("<I", header, 0x18, sprite_header_offset)

    sprite_header = bytearray(32)
    struct.pack_into("<I", sprite_header, 0x00, total_size)
    struct.pack_into("<I", sprite_header, 0x04, total_size - pcx_offset)
    struct.pack_into("<hh", sprite_header, 0x08, 0, 0)      # axis
    struct.pack_into("<H", sprite_header, 0x0C, 0)          # group 0
    struct.pack_into("<H", sprite_header, 0x0E, 0)          # image 0
    struct.pack_into("<H", sprite_header, 0x10, 0xFFFF)     # no linked sprite

    return bytes(header) + bytes(sprite_header) + pcx + palette_block


def main() -> None:
    default = Path(__file__).resolve().parent.parent / "game/stages/placeholder/placeholder.sff"
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else default
    data = build_sff()
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_bytes(data)
    print(f"wrote {out} ({len(data)} bytes, {WIDTH}x{HEIGHT}, 1 sprite, SFF 1.0.0.1)")


if __name__ == "__main__":
    main()
