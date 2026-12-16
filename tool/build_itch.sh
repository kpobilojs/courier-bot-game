#!/usr/bin/env bash
# Packages the itch.io build.
#
#   tool/build_itch.sh [--dart-define=KEY=VALUE ...]
#
# Produces build/itch/ and build/courier-bot-itch.zip, which is the file
# uploaded to itch.io and marked "This file will be played in the browser".
#
# Why this surface exists at all (D-078): the project can measure how deep
# people get but not how many arrived, because a click into the Chrome Web
# Store is Google's to count and our own extension asks before it sends
# anything. itch.io counts its own page on its own server, so the two halves
# finally meet -- their statistics say how many came, our rows say where they
# stopped.
#
# Two things are different here from every other build, and both are the point:
#
# - **The whole catalogue is open from the first minute.** Not by a testing
#   switch but by the surface's own rule (`Reporting.calendarApplies`), so the
#   session still reports. The accrual (D-023) is a rule for a copy somebody
#   comes back to; itch.io is a page somebody opens once from a link.
# - **The base href is made relative.** itch.io serves the zip from a path of
#   its own under html-classic.itch.zone, and Flutter's absolute base href
#   would ask for the engine at the root of their domain.
# - **No service worker is registered.** Checked rather than trusted: the flag
#   that suppresses it is deprecated, and what it suppresses is the
#   registration and not the file.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

out=build/itch
zip_path=build/courier-bot-itch.zip

# Read before building, so a mistake costs a second rather than a build.
#
# The endpoint gets the same https check the other two builds give it, for a
# weaker reason than the extension's -- an itch.io upload can be replaced in a
# minute, where an installed extension posts to a bad address forever -- but a
# build that silently reports nothing is exactly the failure this surface is
# meant to fix, so it still stops here.
endpoint=''
# One of `ReportSurface` in lib/analytics/analytics.dart, which
# server/test_events.py holds to the values the receiver accepts. The receiver
# must already accept this name when the page goes public: a name it does not
# know is refused silently, with a 204 and no row.
surface=itch
for arg in "$@"; do
  case "$arg" in
    --dart-define=COURIER_ANALYTICS_ENDPOINT=*)
      if [ -n "$endpoint" ]; then
        echo "FAIL: COURIER_ANALYTICS_ENDPOINT is passed twice; pass it once" >&2
        exit 2
      fi
      endpoint="${arg#--dart-define=COURIER_ANALYTICS_ENDPOINT=}"
      case "$endpoint" in
        https://*) ;;
        *)
          echo "FAIL: COURIER_ANALYTICS_ENDPOINT must be an https:// URL" >&2
          exit 2
          ;;
      esac
      ;;
    # Both unlock switches are refused, and not for tidiness. Either one sets
    # `Access.calendarSkipped`, which turns reporting off for the whole session
    # -- so a build that passed one would open the same fifty levels this
    # surface opens anyway and send nothing at all, which is the one outcome
    # that makes this surface pointless.
    --dart-define=COURIER_OPEN_ALL=* | --dart-define=COURIER_URL_UNLOCK=*)
      key="${arg#--dart-define=}"
      echo "FAIL: ${key%%=*} is refused here; the whole catalogue is already" >&2
      echo "      open by this surface's rule, and either switch would stop" >&2
      echo "      the build reporting (lib/analytics/reporting.dart, D-078)" >&2
      exit 2
      ;;
    # The invitation links to the Chrome Web Store listing (D-052), and an
    # itch.io player has installed nothing there. Asking them to review it
    # would send them to a page about a different thing.
    --dart-define=COURIER_REVIEW_URL=*)
      echo "FAIL: COURIER_REVIEW_URL is refused here; it links to the Chrome" >&2
      echo "      Web Store listing, which an itch.io player has not used" >&2
      exit 2
      ;;
    # The edition and the surface are this script's to decide: itch.io gets the
    # full catalogue, and a surface typed by a caller could only be wrong or
    # unnamed, either of which packs a build that reports nothing.
    --dart-define=COURIER_EDITION=* | \
      --dart-define=COURIER_SURFACE=*)
      key="${arg#--dart-define=}"
      echo "FAIL: ${key%%=*} is not passed to this script; it is decided here" >&2
      exit 2
      ;;
    --dart-define=?*=*) ;;
    *)
      echo "usage: $0 [--dart-define=KEY=VALUE ...]" >&2
      echo "FAIL: only --dart-define=KEY=VALUE is passed on; got '$arg'" >&2
      exit 2
      ;;
  esac
done
if [ -n "$endpoint" ]; then
  echo "This build reports to $endpoint, as surface $surface"
else
  echo 'No analytics endpoint passed; this build reports nothing.'
fi

# Analytics stamps every event with `appVersion`, so it has to be pubspec's
# number or a release's rows carry the previous release's name (D-022).
version="$(grep '^version:' pubspec.yaml | sed 's/version: *//' | cut -d+ -f1)"
if ! grep -qF "const appVersion = '$version';" lib/main.dart; then
  echo "FAIL: appVersion in lib/main.dart is not pubspec's $version; see D-022" >&2
  exit 1
fi

# --wasm for the same reason the website uses it: measurably lighter over a
# whole first load, and `main.dart.js` is still emitted, so a browser without
# WasmGC falls back to it. Every renderer variant is kept, unlike the
# extension's -- an itch.io visitor can be on any engine.
#
# --pwa-strategy=none is not an optimisation. A service worker registered from
# inside itch.io's iframe would cache this build under their domain and keep
# serving it after the next upload replaces it, which is the stale-build trap
# with nobody able to see it. No service worker, no stale copy.
tool/build_web.sh full --wasm --pwa-strategy=none \
  "--dart-define=COURIER_SURFACE=$surface" "$@"

rm -rf "$out" "$zip_path"
cp -r build/web "$out"

# Flutter refuses a --base-href that does not start and end with "/", so "./"
# cannot be passed to it and the line is rewritten here instead. Checked both
# ways round rather than assumed: a Flutter that stops writing an absolute base
# href should stop this build, not ship a bundle whose engine 404s from a path
# nobody will think to look at.
absolute='<base href="/">'
relative='<base href="./">'
if ! grep -qF "$absolute" "$out/index.html"; then
  echo "FAIL: no $absolute in the built index.html to make relative;" >&2
  echo "      check what flutter wrote before changing this" >&2
  exit 1
fi
python3 - "$out/index.html" "$absolute" "$relative" <<'PY'
import sys
path, absolute, relative = sys.argv[1], sys.argv[2], sys.argv[3]
with open(path, encoding='utf-8') as f:
    page = f.read()
assert page.count(absolute) == 1, page.count(absolute)
with open(path, 'w', encoding='utf-8') as f:
    f.write(page.replace(absolute, relative))
PY
if ! grep -qF "$relative" "$out/index.html"; then
  echo "FAIL: the base href was not made relative" >&2
  exit 1
fi

# A service worker registered from inside itch.io's iframe would cache this
# build under their domain and keep serving it after the next upload replaced
# it -- the stale-build trap, with nobody able to see it. `--pwa-strategy=none`
# is what stops that, but it removes the *registration*, not the file: Flutter
# still writes flutter_service_worker.js, and nothing fetches it because the
# bootstrap calls the loader with no settings. With a strategy, that call reads
# `load({serviceWorkerSettings: {...}})` instead.
#
# So the bare call is the thing checked, because the flag is deprecated and
# "will be removed in a future Flutter release". When it goes, this fails the
# build instead of quietly shipping a bundle that caches itself. Then the
# unreferenced file goes, so what is uploaded holds nothing that could be
# registered by anything else later.
if ! grep -qF '_flutter.loader.load();' "$out/flutter_bootstrap.js"; then
  echo "FAIL: the bootstrap does not call the loader with no settings, so this" >&2
  echo "      build may register a service worker; --pwa-strategy=none is" >&2
  echo "      deprecated and may have stopped working." >&2
  exit 1
fi
rm -f "$out/flutter_service_worker.js"

# itch.io plays the file whose zip holds index.html at its root, and says so
# only after the upload.
if [ ! -f "$out/index.html" ]; then
  echo "FAIL: no index.html at the root of the bundle; itch.io needs one" >&2
  exit 1
fi

# The About screen's Privacy link opens `legal/privacy.html` relative to the
# game, so the copy served here is the one an itch.io player reads. This
# surface reports without asking, so that page is the disclosure (D-068).
if [ ! -f "$out/legal/privacy.html" ]; then
  echo "FAIL: legal/privacy.html is not in the bundle; the About screen links to it" >&2
  exit 1
fi
if ! grep -qF '<code>itch</code>' "$out/legal/privacy.html"; then
  echo "FAIL: the privacy page in this bundle does not name the itch surface" >&2
  exit 1
fi

# The renderer stays local. itch.io serves the game from their CDN already, and
# a third party fetched at startup is both a dependency we do not need and a
# party the privacy page does not declare.
if ! grep -q 'useLocalCanvasKit":true' "$out/flutter_bootstrap.js"; then
  echo "FAIL: the bundle would fetch CanvasKit from a CDN; see D-016" >&2
  exit 1
fi

# The line printed above is a claim about the bundle, so check the bundle. A
# define Flutter accepted and the code no longer reads would otherwise ship a
# silent build under a message saying it reports.
if [ -n "$endpoint" ] && ! grep -rqF -- "$endpoint" "$out"; then
  echo "FAIL: $endpoint was passed but is not in the bundle" >&2
  exit 1
fi

(cd "$out" && zip -qr "../$(basename "$zip_path")" .)
echo "packed $(du -sh "$out" | cut -f1) -> $zip_path ($(du -h "$zip_path" | cut -f1))"
if [ -n "$endpoint" ]; then
  echo "version $version, reports to $endpoint as surface $surface"
else
  echo "version $version, reports nothing"
fi
