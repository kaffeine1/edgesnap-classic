#!/bin/sh
# Copyright (c) 2026 Michele Dipace <michele.dipace@kaffeine.net>
# SPDX-License-Identifier: MIT
#
# Fill a directory with the classic package, the one for AmigaOS 3.1
# and later on 68k, in the shape of the other systems' package
# (scripts/stage-package.sh), so the same Installer script serves:
#
#   Install (+ icon)        the Installer - double-click it
#   EdgeSnap.guide (+icon)  the documentation, in its classic wording
#   EdgeSnap.readme (+icon) the Aminet-style summary
#   EdgeSnap.prefs          the commented settings template (no icon)
#   Catalogs/               the translations, one drawer per language
#   m68k/                   the build, picked by the installer
#
# The programs themselves are deliberately without icons at the top:
# the installer knows where they go.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
DEST="${1:?usage: stage-package-68k.sh <directory>}"

for f in EdgeSnap edgesnap.library EdgeSnapPrefs esnaptest; do
    if [ ! -f "$ROOT/build/m68k/$f" ]; then
        echo "ERROR: build/m68k/$f missing - run scripts/build-m68k.sh first" >&2
        exit 1
    fi
done

mkdir -p "$DEST/m68k"
cp "$ROOT/build/m68k/EdgeSnap"          "$DEST/m68k/EdgeSnap"
cp "$ROOT/build/m68k/edgesnap.library"  "$DEST/m68k/edgesnap.library"
cp "$ROOT/build/m68k/EdgeSnapPrefs"     "$DEST/m68k/EdgeSnapPrefs"
cp "$ROOT/build/m68k/esnaptest"         "$DEST/m68k/esnaptest"
# Carlo Spadoni's icons, in the classic form: the AmigaOS 4 ones with
# IMAG copies inside for icon.library 44 and later, and the planar
# image in front for the older ones (scripts/make-system-icons.py).
# The commodity's holds DONOTWAIT and every setting as a commented
# tooltype: it is what Workbench starts from SYS:WBStartup.
cp "$ROOT/assets/m68k/EdgeSnap.info"      "$DEST/m68k/EdgeSnap.info"
cp "$ROOT/assets/m68k/EdgeSnapPrefs.info" "$DEST/m68k/EdgeSnapPrefs.info"

# The translations, in the drawers the other systems' package has
# (Catalogs/<language>/), where the installer looks for them; made with
# the classic code set (scripts/catalogs-68k.py).
python3 "$ROOT/scripts/catalogs-68k.py" >/dev/null
for lang in "$ROOT"/build/catalogs-68k/*/; do
    lang=$(basename "$lang")
    mkdir -p "$DEST/Catalogs/$lang"
    cp "$ROOT/build/catalogs-68k/$lang/edgesnap.catalog" \
       "$DEST/Catalogs/$lang/edgesnap.catalog"
done

cp "$ROOT/LICENSE"                       "$DEST/LICENSE"
cp "$ROOT/installer/Install"             "$DEST/Install"
# Carlo Spadoni's pictures for Install, the guide and the readme, the
# same icons as the other systems' package: his ARGB with IMAG copies,
# which icon.library 44 and later show on a classic system too.
cp "$ROOT/assets/Install.info"           "$DEST/Install.info"
cp "$ROOT/assets/EdgeSnap.guide.info"    "$DEST/EdgeSnap.guide.info"
cp "$ROOT/assets/EdgeSnap.readme.info"   "$DEST/EdgeSnap.readme.info"

# The classic guide is the other systems' one with the passages that
# differ here replaced (scripts/derive-68k-guide.py), made fresh each
# time so it cannot fall behind.
GUIDE_IN=$(mktemp "${TMPDIR:-/tmp}/edgesnap-68k-guide.XXXXXX")
python3 "$ROOT/scripts/derive-68k-guide.py" \
    "$ROOT/packaging/EdgeSnap.guide.in" "$GUIDE_IN"
# the defaults printed in the guide are the classic lane's: see COMMON
# in Makefile.m68k
GUIDE_LIBVER="2.$(sed -n 's/^#define ES_LIB_REVISION  *\([0-9]*\).*/\1/p' \
                  "$ROOT/library/m68k/edgesnap_library.c")" \
GUIDE_CFLAGS="-DES_CONFIG_ANIMATE_DEFAULT=0" \
    "$ROOT/scripts/make-guide.sh" "$DEST/EdgeSnap.guide" "$GUIDE_IN" >/dev/null
rm -f "$GUIDE_IN"
# The settings' own texts come from core/config.c, shared with the
# other systems, after the derivation: the one that names another
# system is said here as it applies, and then the whole guide is
# checked again.
python3 - "$DEST/EdgeSnap.guide" <<'EOP'
import sys
p = sys.argv[1]
s = open(p, encoding="latin-1").read()
old = ("because it may not leave the screen or AmigaOS 4's edge "
       "resistance stops it,")
if s.count(old) != 1:
    sys.exit("stage-package-68k: the PUSHPX text changed upstream")
s = s.replace(old, "because it may not leave the screen,")
for word in ("MorphOS", "AROS", "AmigaOS 4"):
    if word in s:
        sys.exit("stage-package-68k: '%s' in the classic guide, line %d"
                 % (word, s[:s.index(word)].count("\n") + 1))
open(p, "w", encoding="latin-1").write(s)
EOP

cat > "$DEST/EdgeSnap.readme" <<'EOR'
Short:        Tile windows by dragging them to an edge
Author:       michele.dipace@kaffeine.net (Michele Dipace)
Uploader:     michele.dipace@kaffeine.net (Michele Dipace)
Type:         util/cdity
Version:      0.6 (beta)
Architecture: m68k-amigaos >= 2.0.4

EdgeSnap gives AmigaOS 3.1 and later the window snapping of Windows and
macOS. Drag a window by its title bar until the POINTER touches a
screen edge or corner: a frame shows where it will land, and letting go
fills that half or quarter of the screen.

  - docks and panels are detected and never covered;
  - two windows side by side share their edge: press the seam and drag
    it, and both are resized;
  - a snapped window dragged away from the edges gets its old size
    back, under the pointer;
  - hotkeys, each of which you can change: ctrl alt cursor keys, ctrl
    alt c for the middle of the screen, ctrl alt z for a selector under
    the pointer;
  - an ARexx port, EDGESNAP, for scripts, dock buttons and file
    managers;
  - it is a commodity: it starts with the system from SYS:WBStartup,
    and Exchange enables, disables or removes it like any other.

The behaviour lives in edgesnap.library, not in the commodity, so any
program can ask for the same things: the commodity is a client like any
other. esnaptest, in the package, is a worked example. The library has
the same calls on AmigaOS 4, MorphOS and AROS, where EdgeSnap is
edgesnap.lha and its AROS siblings.

This build is for the 68000 and later, on AmigaOS 2.04 or later, with
or without a graphics card. I tested it on AmigaOS 3.2.3 and 3.1, and
earlier versions on an A1200, a Vampire and a PiStorm; 3.1.4 should be
fine, and I would like to hear how it does. It is a beta: please write
to me about anything that looks wrong, with the machine, the system
version and what you did.

Since 0.54: the preferences window and the commodity speak Italian,
German, French and Spanish when the system does, as set in the Locale
preferences, and English otherwise; the installer puts one catalog per
language into LOCALE:Catalogs. Where the translated window would not
fit the screen, as Italian and German do not on 640x256 with topaz 8,
the preferences come up in English instead, and the commodity keeps
the language. The preferences window also shows the EdgeSnap logo
beside its buttons. Snapping works as in 0.54; edgesnap.library is
2.30, a number that only stays above the other systems' library.
For programmers there is now a classic SDK, in an archive of its own:
dev/misc/edgesnap-sdk.m68k-amigaos.lha.

TO INSTALL: double-click the Install icon. It recognises the system,
proposes the matching build, and puts everything where it belongs: the
library in LIBS:, the commodity and its icon in SYS:WBStartup, the
preferences in SYS:Prefs, the manual where you say. Nothing is written
to S:User-Startup. Updating is installing again: no reboot needed.

AFTER THE FIRST INSTALLATION ON AMIGAOS 3.2, RESTART THE SYSTEM. The
installer turns on one setting of AmigaOS, "Can Move Off-screen" of the
IControl preferences, which AmigaOS takes up when it starts: with it a
dragged window goes on past the edge, and the pointer reaches the edge.
The installer says so, and EdgeSnap's preferences turn the setting
back.

On AmiKit, and wherever MCP is installed, the installer leaves that
setting off: there a DOpus lister moved past the edge comes back with
noise where it was off the screen. The push below snaps instead.

Without that setting a dragged window stops at the edge and holds the
pointer back: until the restart, if you turn the setting off, and on
AmigaOS 3.1 and earlier, which do not have it. There push the mouse on
a little further against the edge and the frame comes up. How far is
"Push against an edge" in the preferences (PUSHPX, 24 pixels as it
comes); 0 turns the push off.

A window jumps into its zone. It can glide there instead, and that is
off as installed: 68k machines differ widely in speed, and without a
graphics card a glide can be slow. Turn on "Glide into place" in the
preferences if yours is quick enough.

On AmiKit, MCP can move windows itself, whole. EdgeSnap snaps those
windows too and leaves MCP's settings alone.

The icons are by Carlo Spadoni, who drew them for EdgeSnap.

Full documentation is in EdgeSnap.guide. EdgeSnap is MIT licensed; the
source is at https://github.com/kaffeine1/edgesnap-classic

Support my work on Patreon. Contributions are voluntary; no
subscription is required to use this software.
https://www.patreon.com/c/kaffeine1

If you prefer a one-time contribution, you can support my work on
Ko-fi.
https://ko-fi.com/kaffeine1
EOR

# The template is the same as the one scripts/stage-package.sh writes
# for the other systems: the settings are the same words everywhere.
cat > "$DEST/EdgeSnap.prefs" <<'EOR'
# EdgeSnap preferences
# Copyright (c) 2026 Michele Dipace <michele.dipace@kaffeine.net> - MIT.
#
# Copy to ENVARC:EdgeSnap.prefs (the installer offers to do it). Every
# setting is optional and every line here is commented out, so the file
# changes nothing until you remove a '#'. The same KEY=VALUE words also
# work as Shell arguments:  EdgeSnap ZONES=halves EDGEPX=24
#
# ZONES       which zones react: all | none | halves | corners |
#             left,right,topleft,topright,bottomleft,bottomright,maximize
# EDGEPX      how close to an edge the POINTER must be (default 12)
# CORNERDIV   0: a corner only where the pointer is pushed into it
#             (default); 2..16: a band, usable height / this
# DRAGMINPX   pointer travel before a drag counts (default 4)
# PUSHPX      mouse travel against an edge that holds the window back
#             before it counts as the edge; 0: off (default 24)
# PREVIEW     show the zone preview frame: yes | no
# PANELDETECT reserve dock/panel strips: yes | no
# PANELMARGIN breathing room around a detected dock (default 8)
# MARGINLEFT/TOP/RIGHT/BOTTOM  extra margins of your own (default 0)
# BYPASSQUAL  hold to drag past the zones: none | alt | ctrl | shift
# CYCLESIZES  the same side hotkey again gives two thirds, then one
#             third, then a half again: yes | no
# ANIMATE     glide into the zone instead of jumping: yes | no
#             (default no: how well it looks depends on the machine)
# DRAGRESTORE a snapped window dragged away from the edges gets its old
#             size back: yes | no

#ZONES=all
#EDGEPX=12
#PREVIEW=yes
#PANELDETECT=yes
#PANELMARGIN=8
#BYPASSQUAL=alt
#CYCLESIZES=yes
#ANIMATE=yes
#DRAGRESTORE=yes
EOR
