#!/bin/sh
# Builds the packages LoftReader installs (see loftreader/README.md):
#
#   dist/kobrowser-<loft version>.zip          kobrowser/ for a Kobo's .adds,
#                                              installed by LoftReader's update channel
#   dist/kobrowser-desktop-<loft version>.zip  kobrowser/ for a Linux desktop or VM
#                                              running the KOReader emulator
#
#   sh package/loftreader.sh [kobo release zip]
#   sh package/loftreader.sh --desktop     the desktop package only
#
# The Kobo package takes the browser from a kobrowser-kobo-<version>.zip:
# the one given, dist/kobrowser-kobo-$(cat VERSION).zip from a local build,
# or the release pinned in loftreader/base.json (downloaded, checked against
# its SHA-256). This fork's own run.sh replaces the release's, so launcher
# changes need no Chromium rebuild. The zips are reproducible.
set -eu
export TZ=UTC LC_ALL=C
REPO=$(cd "$(dirname "$0")/.." && pwd)
LOFT_VERSION=$(cat "$REPO/loftreader/VERSION")
DIST=$REPO/dist
mkdir -p "$DIST"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
field() { sed -n "s/.*\"$1\": *\"\([^\"]*\)\".*/\1/p" "$2"; }

reproducible_zip() { # dir-with-kobrowser/ out.zip
    find "$1/kobrowser" -exec touch -h -d '2026-01-01T00:00:00Z' {} +
    rm -f "$2"
    (cd "$1" && find kobrowser -print | sort | zip -q -X -9 "$2" -@)
}

desktop_only=no
[ "${1:-}" = --desktop ] && { desktop_only=yes; shift; }

# --- Kobo ---------------------------------------------------------------
if [ "$desktop_only" = no ]; then
base=${1:-}
[ -n "$base" ] || { f="$DIST/kobrowser-kobo-$(cat "$REPO/VERSION").zip"; [ -f "$f" ] && base=$f; }
if [ -z "$base" ]; then
    base=$work/base.zip
    curl -fsSL --retry 3 -o "$base" "$(field url "$REPO/loftreader/base.json")"
    echo "$(field sha256 "$REPO/loftreader/base.json")  $base" | sha256sum -c --quiet
fi
mkdir "$work/kobo"
unzip -q "$base" '.adds/kobrowser/*' -d "$work/kobo"
mv "$work/kobo/.adds/kobrowser" "$work/kobo/kobrowser"
k=$work/kobo/kobrowser
[ -f "$k/bin/content_shell" ] || { echo "E: $base has no .adds/kobrowser/bin/content_shell" >&2; exit 1; }
rm -rf "$k/profile"               # a profile holds sign-ins: never ship one
cp "$REPO/package/kobrowser/run.sh" "$k/run.sh"
cp "$REPO/loftreader/README.txt" "$k/LOFTREADER.txt"
echo "$LOFT_VERSION" > "$k/LOFTREADER-VERSION"
out=$DIST/kobrowser-$LOFT_VERSION.zip
reproducible_zip "$work/kobo" "$out"
size=$(wc -c < "$out")
# LoftReader's update channel is a git repository: GitHub refuses files over 100 MB.
[ "$size" -lt 100000000 ] || { echo "E: $out is $size bytes, over 100 MB" >&2; exit 1; }
echo "$out"
fi

# --- Desktop ------------------------------------------------------------
d=$work/desktop/kobrowser
mkdir -p "$d/licenses"
cp "$REPO/package/desktop/run.sh" "$REPO/package/desktop/install-chrome.sh" "$REPO/package/desktop/chrome.json" "$REPO/package/desktop/deb.deps" "$d/"
cp "$REPO/loftreader/README.txt" "$d/LOFTREADER.txt"
cp "$REPO/LICENSE" "$d/licenses/LICENSE.txt"
echo "$LOFT_VERSION" > "$d/LOFTREADER-VERSION"
out=$DIST/kobrowser-desktop-$LOFT_VERSION.zip
reproducible_zip "$work/desktop" "$out"
echo "$out"
