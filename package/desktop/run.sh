#!/bin/sh
# KOBrowser, desktop flavour: the same commands as the e-reader's run.sh, for
# a Linux desktop or VM where KOReader (or LoftReader) runs as an emulator.
# It runs Chromium (installed next to this script by install-chrome.sh) or
# the system's Chromium in a window the size of a Kobo Libra Colour at half
# scale, with the same local DevTools port (127.0.0.1:9222) the e-reader
# build opens. The window has no tabs, address bar or infobars: like on the
# e-reader, LoftReader draws its own bar into the page.
#
#   run.sh run [url]     start the browser and wait until it exits
#   run.sh launch [url]  the same (there is no system UI to hand over)
#   run.sh stop          ask a running browser to exit
#   run.sh status
#
# KOBROWSER_PROFILE   profile directory (default: profile/ next to this script)
# KOBROWSER_APP=0     a normal Chromium window, with tabs and address bar
# KOBROWSER_WINDOW    window size, default 632,840 (half of 1264x1680)
# KOBROWSER_CHROME    the browser binary to use instead
# KOBROWSER_FLAGS     extra command-line flags
# KO_PID, FBDEV_*     accepted and ignored: there is nothing to pause here
# Log: ${TMPDIR:-/tmp}/kobrowser.log
set -u
DIR=$(cd "$(dirname "$0")" && pwd)
TMP=${TMPDIR:-/tmp}
LOG=$TMP/kobrowser.log
PIDFILE=$TMP/kobrowser-desktop.pid
URL_DEFAULT=https://en.m.wikipedia.org/

log() { echo "$(date +%T) run.sh: $*" >> "$LOG"; }
browser_pid() { [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null && cat "$PIDFILE"; }

find_chrome() {
    if [ -n "${KOBROWSER_CHROME:-}" ]; then echo "$KOBROWSER_CHROME"; return; fi
    if [ -x "$DIR/chrome/chrome" ]; then echo "$DIR/chrome/chrome"; return; fi
    for c in chromium chromium-browser google-chrome; do
        p=$(command -v "$c" 2>/dev/null) && { echo "$p"; return; }
    done
    return 1
}

run_browser() {
    url=${1:-}
    profile=${KOBROWSER_PROFILE:-$DIR/profile}
    [ -n "$url" ] || url=$(cat "$profile/kindle/home.txt" 2>/dev/null)
    [ -n "$url" ] || url=$URL_DEFAULT
    if browser_pid >/dev/null; then log "already running"; return 1; fi
    chrome=$(find_chrome) || { echo "run.sh: no browser; run install-chrome.sh" >&2; log "no browser"; return 1; }
    mkdir -p "$profile"
    : > "$LOG"
    # Chrome's setuid sandbox helper, where install-chrome.sh --deps set it up.
    sb=$(dirname "$chrome")/chrome_sandbox
    [ -u "$sb" ] && export CHROME_DEVEL_SANDBOX="$sb"
    if [ "${KOBROWSER_APP:-1}" = 1 ]; then target="--app=$url"; else target=$url; fi
    # No "Google API keys are missing" bar: this browser uses no Google services.
    export GOOGLE_API_KEY=no GOOGLE_DEFAULT_CLIENT_ID=no GOOGLE_DEFAULT_CLIENT_SECRET=no
    log "starting $chrome: $url"
    # Wayland or X11, whichever the desktop has. Without this Chrome tries
    # X11, which fails on a Wayland session started without XAUTHORITY or
    # XDG_SESSION_TYPE (e.g. from a service).
    platform=
    if [ -n "${WAYLAND_DISPLAY:-}" ]; then platform=--ozone-platform=wayland
    elif [ -n "${DISPLAY:-}" ]; then platform=--ozone-platform=x11; fi
    # shellcheck disable=SC2086
    "$chrome" $platform --user-data-dir="$profile" --no-first-run --no-default-browser-check \
        --disable-background-networking --disable-component-update --disable-sync \
        --window-size="${KOBROWSER_WINDOW:-632,840}" --force-device-scale-factor=1 \
        --remote-debugging-port=9222 --remote-debugging-address=127.0.0.1 \
        ${KOBROWSER_FLAGS:-} "$target" >> "$LOG" 2>&1 < /dev/null &
    bpid=$!
    echo $bpid > "$PIDFILE"
    wait $bpid
    log "browser exited ($?)"
    rm -f "$PIDFILE"
    return 0
}

case "${1:-}" in
    run|launch) shift; run_browser "$@" ;;
    stop) p=$(browser_pid) && kill "$p" && echo stopping || echo "not running" ;;
    status) browser_pid >/dev/null && echo running || echo "not running" ;;
    *) echo "usage: run.sh run [url] | launch [url] | stop | status"; exit 2 ;;
esac
