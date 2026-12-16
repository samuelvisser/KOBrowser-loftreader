#!/bin/sh
# Puts Chromium (the open-source snapshot build pinned in chrome.json, checked
# against its SHA-256) into chrome/ next to run.sh. A snapshot is a plain
# directory, so it avoids the confinement of Ubuntu's Chromium snap; unlike
# Chrome for Testing it shows no "only for automated testing" bar.
#
#   install-chrome.sh            download and install (skipped when current)
#   install-chrome.sh --deps     also install its system libraries with apt
#                                and set up Chrome's sandbox helper (sudo)
set -eu
DIR=$(cd "$(dirname "$0")" && pwd)
meta=$DIR/chrome.json
field() { sed -n "s/.*\"$1\": *\"\([^\"]*\)\".*/\1/p" "$meta"; }
version=$(field version) url=$(field url) sha=$(field sha256) zdir=$(field dir)
if [ -x "$DIR/chrome/chrome" ] && [ "$(cat "$DIR/chrome/.version" 2>/dev/null)" = "$version" ]; then
    echo "Chromium $version is installed"
else
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    echo "Downloading Chromium $version"
    curl -fsSL --retry 3 -o "$tmp/chrome.zip" "$url"
    echo "$sha  $tmp/chrome.zip" | sha256sum -c --quiet
    unzip -q "$tmp/chrome.zip" -d "$tmp/x"
    rm -rf "$DIR/chrome"
    mv "$tmp/x/${zdir:-chrome-linux}" "$DIR/chrome"
    echo "$version" > "$DIR/chrome/.version"
    echo "Installed in $DIR/chrome"
fi
deps=$DIR/chrome/deb.deps
[ -f "$deps" ] || deps=$DIR/deb.deps
if [ "${1:-}" = --deps ] && [ -f "$deps" ]; then
    # The packages Chrome needs (deb.deps, as Chrome for Testing lists them),
    # under the names this release uses: of "a | b" the first one apt knows, and "libfoo" may be "libfoot64".
    has() { apt-cache policy "$1" 2>/dev/null | grep -q 'Candidate: [^(]'; }
    pkgs=""
    while IFS= read -r line; do
        for alt in $(echo "$line" | sed 's/([^)]*)//g; s/|/ /g'); do
            if has "$alt"; then pkgs="$pkgs $alt"; break; fi
            if has "${alt}t64"; then pkgs="$pkgs ${alt}t64"; break; fi
        done
    done < "$deps"
    # shellcheck disable=SC2086
    sudo apt-get install -y -qq $pkgs >/dev/null
fi
if [ "${1:-}" = --deps ]; then
    # Ubuntu 24.04 and later block the user namespaces Chrome's own sandbox
    # uses for programs outside a packaged path, so use Chrome's setuid
    # sandbox helper instead (run.sh picks it up). Never --no-sandbox.
    sudo chown root:root "$DIR/chrome/chrome_sandbox"
    sudo chmod 4755 "$DIR/chrome/chrome_sandbox"
fi
missing=$(ldd "$DIR/chrome/chrome" 2>/dev/null | awk '/not found/{print $1}')
if [ -n "$missing" ]; then
    echo "Chrome needs these libraries: $missing (run: $0 --deps)" >&2
    exit 1
fi
