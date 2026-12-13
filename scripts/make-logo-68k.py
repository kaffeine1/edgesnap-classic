#!/usr/bin/env python3
# Copyright (c) 2026 Michele Dipace <michele.dipace@kaffeine.net>
# SPDX-License-Identifier: MIT
#
# The logo in the forms a classic screen needs beside prefs/es_logo.h:
# in half the rows for a mode whose pixels are twice as tall as wide
# (640x256 and 640x200 without interlace), and in black and white
# (Floyd-Steinberg) for a Workbench of 4 or 8 colours, where the 16
# greys fall onto the window's own grey and only a black shape is
# left; drawn there with the shadow and shine pens every screen has.
#
#   scripts/make-logo-68k.py   assets/logo/edgesnap-logo-1024.png
#                              -> prefs/es_logo_68k.h
#
# Needs Pillow, and takes the reduction from scripts/make-logo.py, so
# the two forms stay one picture. The header is committed.

import importlib.util
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "prefs", "es_logo_68k.h")

spec = importlib.util.spec_from_file_location(
    "make_logo", os.path.join(ROOT, "scripts", "make-logo.py"))
ml = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ml)


def reduce(height):
    im = Image.open(ml.SRC).convert("RGBA")
    im = ml.fill_gaps(im.crop(im.getbbox()))
    # the width of the square-pixel picture, whatever the height: on a
    # screen whose pixels are twice as tall, half the rows keep the shape
    width = max(1, round(im.width * ml.HEIGHT / im.height))
    im = ml.firm(im.resize((width, height), Image.LANCZOS))
    px = im.load()
    lum = [[None] * width for _ in range(height)]
    for y in range(height):
        for x in range(width):
            r, g, b, a = px[x, y]
            if a >= ml.ALPHA_CUT:
                lum[y][x] = (r * 299 + g * 587 + b * 114) / 1000.0
    return width, lum


def planar(width, height, lum):
    """The 16-grey form, as es_logo.h has it: colour 0 transparent,
    interleaved ILBM rows of 4 planes."""
    bpr = ((width + 15) // 16) * 2
    body = []
    for y in range(height):
        index = []
        for x in range(width):
            v = lum[y][x]
            index.append(0 if v is None else
                         1 + round(v * (ml.GREYS - 1) / 255))
        for plane in range(ml.DEPTH):
            row = [0] * bpr
            for x in range(width):
                if (index[x] >> plane) & 1:
                    row[x // 8] |= 0x80 >> (x % 8)
            body.extend(row)
    return body


def dither(width, height, lum):
    """Black and white, Floyd-Steinberg, one mask for each."""
    lum = [row[:] for row in lum]
    bpr = (width + 7) // 8
    dark = [0] * (bpr * height)
    light = [0] * (bpr * height)
    for y in range(height):
        for x in range(width):
            v = lum[y][x]
            if v is None:
                continue
            q = 0 if v < 128 else 255
            mask = dark if q == 0 else light
            mask[y * bpr + x // 8] |= 0x80 >> (x % 8)
            err = v - q
            for dx, dy, f in ((1, 0, 7), (-1, 1, 3), (0, 1, 5), (1, 1, 1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < width and yy < height and lum[yy][xx] is not None:
                    lum[yy][xx] += err * f / 16.0
    return dark, light


def rows(values):
    out = []
    for i in range(0, len(values), 12):
        out.append("    " + ", ".join("0x%02X" % v
                                      for v in values[i:i + 12]) + ",")
    return out


def array(lines, comment, name, values):
    lines.append("/* %s */" % comment)
    lines.append("static const unsigned char %s[%d] = {" % (name, len(values)))
    lines.extend(rows(values))
    lines.append("};")
    lines.append("")


def main():
    full = ml.HEIGHT
    half = ml.HEIGHT // 2
    width, lum = reduce(full)
    _, lum_half = reduce(half)
    lines = [
        "/* prefs/es_logo_68k.h - made by scripts/make-logo-68k.py from",
        " * assets/logo/edgesnap-logo-1024.png. Do not edit: run the script.",
        " * Beside es_logo.h, the forms a classic screen needs: the picture",
        " * in half the rows, for a mode whose pixels are twice as tall as",
        " * wide (640x256, 640x200), and both heights in black and white,",
        " * for a screen of fewer than 16 colours. Planar bodies as in",
        " * es_logo.h; the black and white masks one bit a pixel, %d bytes"
        % ((width + 7) // 8),
        " * a row, a pixel in neither mask transparent. */",
        "",
        "#ifndef EDGESNAP_ES_LOGO_68K_H",
        "#define EDGESNAP_ES_LOGO_68K_H",
        "",
        "#define ES_LOGO_TALL_H %d" % half,
        "#define ES_LOGO_BW_BPR %d" % ((width + 7) // 8),
        "",
    ]
    array(lines, "16 greys, half the rows (ES_LOGO_W x ES_LOGO_TALL_H)",
          "es_logo_tall_body", planar(width, half, lum_half))
    dark, light = dither(width, full, lum)
    array(lines, "black and white, the shadow pen's pixels",
          "es_logo_bw_dark", dark)
    array(lines, "black and white, the shine pen's pixels",
          "es_logo_bw_light", light)
    dark, light = dither(width, half, lum_half)
    array(lines, "the same in half the rows", "es_logo_tall_bw_dark", dark)
    array(lines, "the same in half the rows", "es_logo_tall_bw_light", light)
    lines.append("#endif /* EDGESNAP_ES_LOGO_68K_H */")
    with open(OUT, "w", encoding="ascii", newline="\n") as fh:
        fh.write("\n".join(lines) + "\n")
    print("es_logo_68k.h: %d wide, %d and %d rows" % (width, full, half))
    return 0


if __name__ == "__main__":
    sys.exit(main())
