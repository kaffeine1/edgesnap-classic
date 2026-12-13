#!/usr/bin/env python3
# Copyright (c) 2026 Michele Dipace <michele.dipace@kaffeine.net>
# SPDX-License-Identifier: MIT
#
# The catalogs for the classic systems: the same texts as
# scripts/catalog.py catalogs, in build/catalogs-68k/LANG/edgesnap.catalog,
# with code set 0 where the other systems' have 4. On AmigaOS 3.x code
# set 0 is the one locale.library documents for OC_CodeSet, and the
# system's own catalogs carry it (3.2.3's Locale-IT disk, for one); the
# letters are ISO-8859-1 either way.

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import catalog  # noqa: E402

catalog.CODESET = 0
catalog.OUT = os.path.join(catalog.ROOT, "build", "catalogs-68k")

if __name__ == "__main__":
    catalog.catalogs()
