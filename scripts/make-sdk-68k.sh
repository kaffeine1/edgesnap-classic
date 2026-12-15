#!/bin/sh
# Copyright (c) 2026 Michele Dipace <michele.dipace@kaffeine.net>
# SPDX-License-Identifier: MIT
#
# Build the classic SDK of edgesnap.library: what a 68k program needs to
# use the library on AmigaOS 3.x, in the shape of the other systems' SDK
# (scripts/make-sdk.sh) and numbered, like it, as the library it
# describes, the classic one.
#
#   scripts/make-sdk-68k.sh  -> build/EdgeSnap-SDK-68k-<library version>.lha
#                               and the Aminet copies in
#                               build/channels-68k/aminet-sdk/
#
# The proto and inline headers and the example come from the classic
# lane: run scripts/build-m68k.sh first.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
REV=$(sed -n 's/^#define ES_LIB_REVISION  *\([0-9]*\).*/\1/p' \
      "$ROOT/library/m68k/edgesnap_library.c")
if [ -z "$REV" ]; then
    echo "ERROR: no ES_LIB_REVISION in library/m68k/edgesnap_library.c" >&2
    exit 1
fi
LIBVER="2.$REV"
NAME=EdgeSnap-SDK
STAGE="$ROOT/build/sdk-68k"
SDK="$STAGE/$NAME"
OUT="$ROOT/build/$NAME-68k-$LIBVER.lha"
GEN="$ROOT/build/m68k/include"
LHA_BIN=${LHA_BIN:-"$HOME/amiga-dev/tools/lha-src/src/lha"}
export PATH="$HOME/amiga-dev/toolchain/bin:$PATH"

python3 "$ROOT/scripts/make-autodoc.py" --check

# What the lane made must be there, and newer than what it is made from,
# or the archive would carry headers or an example that are not the
# sources beside them.
stale=0
for f in "$GEN/proto/edgesnap.h" "$GEN/inline/edgesnap.h" \
         "$GEN/edgesnap_lib.sfd" "$ROOT/build/m68k/sidebyside"; do
    if [ ! -f "$f" ]; then
        echo "ERROR: ${f#$ROOT/} is missing - run scripts/build-m68k.sh" >&2
        stale=1
    fi
done
[ "$stale" = "0" ] || exit 1
# the headers come from the ABI, the example from everything
abi=$(ls -t "$ROOT/include/clib/edgesnap_protos.h" \
            "$ROOT/library/morphos/edgesnap_lib.fd" | head -1)
all=$(ls -t "$abi" "$ROOT/examples/sidebyside.c" "$ROOT/include/edgesnap.h" \
            "$ROOT/include/edgesnap_types.h" | head -1)
for pair in "$GEN/proto/edgesnap.h:$abi" "$GEN/inline/edgesnap.h:$abi" \
            "$ROOT/build/m68k/sidebyside:$all"; do
    f=${pair%%:*}
    src=${pair#*:}
    if [ "$f" -ot "$src" ]; then
        echo "ERROR: ${f#$ROOT/} is older than ${src#$ROOT/}" >&2
        stale=1
    fi
done
[ "$stale" = "0" ] || exit 1

rm -rf "$STAGE"
mkdir -p "$SDK/include/clib" "$SDK/include/proto" "$SDK/include/inline" \
         "$SDK/fd" "$SDK/sfd" "$SDK/autodocs" "$SDK/examples/m68k"

cp "$ROOT/include/edgesnap.h"              "$SDK/include/"
cp "$ROOT/include/edgesnap_types.h"        "$SDK/include/"
cp "$ROOT/include/clib/edgesnap_protos.h"  "$SDK/include/clib/"
cp "$GEN/proto/edgesnap.h"                 "$SDK/include/proto/"
cp "$GEN/inline/edgesnap.h"                "$SDK/include/inline/"
cp "$ROOT/library/morphos/edgesnap_lib.fd" "$SDK/fd/"
cp "$GEN/edgesnap_lib.sfd"                 "$SDK/sfd/"
cp "$ROOT/docs/autodocs/edgesnap.doc"      "$SDK/autodocs/"
cp "$ROOT/examples/sidebyside.c"           "$SDK/examples/"
cp "$ROOT/build/m68k/sidebyside"           "$SDK/examples/m68k/sidebyside"
cp "$ROOT/LICENSE"                         "$SDK/LICENSE"

# Aminet: Short at most 40 characters; no License: field (Aminet has
# none, and its robot complains about one); MIT is said in the text.
cat > "$SDK/$NAME.readme" <<EOF
Short:        SDK of the window snapping library, 68k
Author:       michele.dipace@kaffeine.net (Michele Dipace)
Uploader:     michele.dipace@kaffeine.net (Michele Dipace)
Type:         dev/misc
Version:      $LIBVER
Architecture: m68k-amigaos >= 2.0.4

edgesnap.library is what EdgeSnap does, window snapping in the style of
Windows and macOS, offered to any program: the EdgeSnap commodity is
only its first client. This archive is what a 68k program needs to use
it on AmigaOS 3.x. The library itself comes with EdgeSnap for the
classic systems (util/cdity/edgesnap.m68k-amigaos.lha on Aminet).

  include/edgesnap.h         the API, documented function by function
  include/edgesnap_types.h   error codes, zones and the revision history
  include/clib/              the prototypes
  include/proto/, inline/    the calls for gcc on the 68k, made by sfdc
  fd/edgesnap_lib.fd         the jump table, with registers
  sfd/edgesnap_lib.sfd       the same, for sfdc and other tools
  autodocs/edgesnap.doc      the same documentation, laid out as an
                             autodoc
  examples/sidebyside.c      a small layout client, with a build of it
                             in examples/m68k (AmigaOS 3.0 or later)

The example opens two windows of its own, puts them side by side as a
group with a gap between them, and moves the seam between them with the
cursor keys; Esc or a close gadget quits. It shows the order a client
follows: open the library and check its revision, register a role, make
a group, place its windows, move a seam by its token, and let everything
go again. From the top of this archive it builds with

  m68k-amigaos-gcc -noixemul -Iinclude -o sidebyside examples/sidebyside.c

The same source builds on AmigaOS 4, MorphOS and AROS with the SDK for
those systems (dev/misc/edgesnap-sdk.lha).

This SDK describes edgesnap.library $LIBVER for the classic systems, API
version 2. The library there has the same calls at the same offsets as
on the other systems; its revision is counted on its own, above theirs.
A program built against it runs on every later 2.x; a call that came
with a later revision than the program checks for must be guarded by
the library's revision, as the example does, since OpenLibrary() checks
the version only. The revision each call came with is in its NAME line,
(V2.n), counted as on the other systems; the classic library has every
call of the revision it says, and more.

The source of the library, the commodity and this SDK is at
https://github.com/kaffeine1/edgesnap-classic, under the MIT license
(LICENSE).
EOF

# Self-sufficient: the example must build against the staged headers
# alone, warnings included, or the archive is missing something.
( cd "$SDK" && m68k-amigaos-gcc -std=gnu89 -Wall -Wextra -Werror -O2 \
      -m68000 -noixemul -Iinclude -o "$STAGE/check-68k" \
      examples/sidebyside.c )
rm -f "$STAGE/check-68k"
echo "the example builds against the SDK's own headers (68k)"

rm -f "$OUT"
if [ ! -x "$LHA_BIN" ]; then
    echo "ERROR: no LhA encoder at $LHA_BIN" >&2
    exit 1
fi
( cd "$STAGE" && "$LHA_BIN" a "$OUT" "$NAME" >/dev/null )
check="$ROOT/build/sdk-68k-check"
rm -rf "$check"
mkdir -p "$check"
(cd "$check" && lha xfq "$OUT" >/dev/null 2>&1) || true
if ! diff -r "$STAGE/$NAME" "$check/$NAME" >/dev/null 2>&1; then
    echo "ERROR: $(basename "$OUT") does not unpack to what went in" >&2
    diff -r "$STAGE/$NAME" "$check/$NAME" | head -10 >&2
    exit 1
fi
rm -rf "$check"
echo "verified: $(basename "$OUT") unpacks byte for byte"

# Aminet wants the readme beside the archive, under the same name: the
# copies for the upload. Every name there, the readme's too, is 30
# characters at most: edgesnap-sdk.m68k-amigaos.readme was 32, and
# Aminet renamed the 0.6 upload to the name used here.
CH="$ROOT/build/channels-68k/aminet-sdk"
AMINET=edgesnap-sdk.m68k-amiga
for f in "$AMINET.lha" "$AMINET.readme"; do
    if [ ${#f} -gt 30 ]; then
        echo "ERROR: $f is longer than Aminet's 30 characters" >&2
        exit 1
    fi
done
rm -rf "$CH"
mkdir -p "$CH"
cp "$OUT" "$CH/$AMINET.lha"
cp "$SDK/$NAME.readme" "$CH/$AMINET.readme"
echo "aminet-sdk: build/channels-68k/aminet-sdk/$AMINET.lha + .readme (dev/misc)"
ls -l "$OUT"
