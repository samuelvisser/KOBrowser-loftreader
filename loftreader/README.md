# LoftReader's KOBrowser

This fork of [KOBrowser](https://github.com/avoloshko/KOBrowser) is the
browser of [LoftReader](https://github.com/samuelvisser/loftreader), reading
software for the Kobo Libra Colour and Libra 2. Upstream's browser, build and
releases are unchanged; the fork adds what LoftReader needs around them.

## What the fork adds

| | |
| --- | --- |
| `package/loftreader.sh` | Builds the two packages LoftReader installs (below). |
| `package/desktop/` | A desktop flavour with the same `run.sh` commands, for the KOReader/LoftReader emulator on a Linux desktop or VM: a Chromium snapshot build (pinned in `chrome.json`; Chrome for Testing would show an "only for automated testing" bar) in a Libra Colour sized window without tabs or address bar, with the same DevTools port. |
| `loftreader/base.json` | The KOBrowser release the Kobo package is made from, pinned by SHA-256. |
| `loftreader/VERSION` | The package version LoftReader's update channel sees. |

LoftReader's own parts stay in LoftReader: its reading mode (`readmode.lua`)
drives this browser over `127.0.0.1:9222`, and its page scripts add the
"Pin this page" and "Done" buttons while browsing. The reading mode allows
only the DevTools calls it needs; it never saves, prints or exports a page.

## Packages

```sh
sh package/loftreader.sh            # uses dist/kobrowser-kobo-<VERSION>.zip from a local build,
                                    # else the release in loftreader/base.json
```

- `dist/kobrowser-<loft version>.zip`: `kobrowser/` for a Kobo. LoftReader's
  update channel installs it into `.adds/kobrowser`. This fork's
  `package/kobrowser/run.sh` replaces the release's, so launcher changes don't
  need a Chromium build.
- `dist/kobrowser-desktop-<loft version>.zip`: `kobrowser/` for a desktop.
  Unpack it into the emulator's `onboard/.adds/`, then run
  `kobrowser/install-chrome.sh --deps` once. LoftReader's test VM deploy does
  this by itself.

## Chromium changes

Changes to the browser itself (`build/`) go through upstream's release build
(`.github/workflows/release.yml`, 11-13 hours on free runners for a public
repository). Once a release of this fork exists, point `loftreader/base.json`
at it.

## Keeping up with upstream

```sh
git remote add upstream https://github.com/avoloshko/KOBrowser.git
git fetch upstream && git merge upstream/main
```
