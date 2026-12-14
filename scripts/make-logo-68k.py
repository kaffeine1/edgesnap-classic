#!/usr/bin/env python3
# Copyright (c) 2026 Michele Dipace <michele.dipace@kaffeine.net>
# SPDX-License-Identifier: MIT
#
# The logo of the About window of the classic preferences, larger than
# the one in the other systems' windows (prefs/es_logo.h), with the
# circuit on the mug kept: one byte of grey and one of coverage a
# pixel, so the program can lay it over whatever background the window
# has and dither it to the pens the screen gives it.
#
#   scripts/make-logo-68k.py   assets/logo/edgesnap-logo-1024.png
#                              -> prefs/es_logo_68k.h
#
# Two heights of the same width: ES_ABOUT_LOGO_H rows for square
# pixels, and half of them for a mode whose pixels are twice as tall as
# wide (640x256 and 640x200 without interlace), which keeps the shape.
# Needs Pillow; the header is committed.

import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets", "logo", "edgesnap-logo-1024.png")
OUT = os.path.join(ROOT, "prefs", "es_logo_68k.h")
HEIGHT = 96
ALPHA_CUT = 8        # coverage below this is background


def reduce(src, width, height):
    """Grey and coverage, row by row: Pillow resizes RGBA with its
    alpha premultiplied, so the edges do not darken."""
    im = src.resize((width, height), Image.LANCZOS)
    px = im.load()
    out = []
    for y in range(height):
        for x in range(width):
            r, g, b, a = px[x, y]
            if a < ALPHA_CUT:
                out += [0, 0]
            else:
                out += [(r * 299 + g * 587 + b * 114 + 500) // 1000, a]
    return out


def array(lines, comment, name, values):
    lines.append("/* %s */" % comment)
    lines.append("static const unsigned char %s[%d] = {"
                 % (name, len(values)))
    for i in range(0, len(values), 12):
        lines.append("    " + ", ".join("0x%02X" % v
                                        for v in values[i:i + 12]) + ",")
    lines.append("};")
    lines.append("")


def main():
    src = Image.open(SRC).convert("RGBA")
    src = src.crop(src.getbbox())
    width = max(1, round(src.width * HEIGHT / src.height))
    half = HEIGHT // 2
    lines = [
        "/* prefs/es_logo_68k.h - made by scripts/make-logo-68k.py from",
        " * assets/logo/edgesnap-logo-1024.png. Do not edit: run the script.",
        " * The logo of the classic About window: per pixel its grey and",
        " * its coverage (0: background), row by row. */",
        "",
        "#ifndef EDGESNAP_ES_LOGO_68K_H",
        "#define EDGESNAP_ES_LOGO_68K_H",
        "",
        "#define ES_ABOUT_LOGO_W %d" % width,
        "#define ES_ABOUT_LOGO_H %d" % HEIGHT,
        "#define ES_ABOUT_LOGO_TALL_H %d" % half,
        "",
    ]
    array(lines, "square pixels: ES_ABOUT_LOGO_W x ES_ABOUT_LOGO_H, "
          "grey then coverage", "es_about_logo",
          reduce(src, width, HEIGHT))
    array(lines, "pixels twice as tall: ES_ABOUT_LOGO_TALL_H rows",
          "es_about_logo_tall", reduce(src, width, half))
    lines.append("#endif /* EDGESNAP_ES_LOGO_68K_H */")
    with open(OUT, "w", encoding="ascii", newline="\n") as fh:
        fh.write("\n".join(lines) + "\n")
    print("es_logo_68k.h: %d wide, %d and %d rows" % (width, HEIGHT, half))
    return 0


if __name__ == "__main__":
    sys.exit(main())
