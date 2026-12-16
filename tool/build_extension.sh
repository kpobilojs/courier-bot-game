#!/usr/bin/env bash
# Packages the Chrome extension.
#
#   tool/build_extension.sh [--dart-define=KEY=VALUE ...]
#
# Produces build/extension/ and build/courier-bot-extension.zip.
#
# Defines are passed on to `flutter build web`, and they are the only thing
# that is: a submission carries values no commit should, such as the analytics
# endpoint (set at submission time) and the store listing the review
# invitation links to (COURIER_REVIEW_URL, D-052).
# Any other flag would change what the checks below assume -- `--wasm` loads
# the skwasm renderer this script deletes, a base href blanks the page -- so it
# is refused rather than forwarded.
#
# The extension carries the whole catalogue and is free (D-023): the Chrome Web
# Store has no payment rail, so there is nothing to hold back, and what a player
# may open is decided by accrual rather than by the build. It ships no remote
# code
# because Manifest V3 forbids it — which is what D-016 already prepared for —
# and declares no permissions at all, because an update that adds one is
# disabled until every user approves it (D-022).
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

out=build/extension
zip_path=build/courier-bot-extension.zip

# Read before building, so a mistake costs a second rather than a build.
#
# The endpoint gets the same check the web deploy gives it, and for a stronger
# reason: the address is compiled in and an installed extension posts to it
# forever, with no way to tell it to stop. So anything that is not an https://
# URL -- an http:// address, or an empty one from a shell variable nobody set
# -- stops here instead of reaching the store.
#
# The review URL is refused for a different reason: the game turns the
# invitation off for any address it will not link to, and does it silently, so
# a typo would pack an extension that never asks. Which addresses those are is
# the game's rule, so the game is asked: `tool/check_review_url.dart` runs the
# same function the game does (lib/review/review_listing.dart). A copy of the
# rule here was looser than the original -- it passed https:// with no host --
# and a copy can only drift.
#
# The edition, the surface and both unlock switches are this script's to
# decide. The extension is the full edition (D-023), a published build must not
# skip the calendar, by a flag or by `?open=all` in its URL (D-056), and every
# report it sends says it came from the extension, so the store's players are
# never counted as the website's. Passing any of them is refused: a surface
# typed here could only be wrong, and one the game does not name would pack an
# extension that reports nothing (lib/analytics/reporting.dart).
endpoint=''
review_url=''
review_given=false
# One of `ReportSurface` in lib/analytics/analytics.dart, which
# server/test_events.py holds to the values the receiver accepts.
surface=extension
for arg in "$@"; do
  case "$arg" in
    --dart-define=COURIER_ANALYTICS_ENDPOINT=*)
      if [ -n "$endpoint" ]; then
        echo "FAIL: COURIER_ANALYTICS_ENDPOINT is passed twice; pass it once" >&2
        exit 1
      fi
      endpoint="${arg#--dart-define=COURIER_ANALYTICS_ENDPOINT=}"
      case "$endpoint" in
        https://*) ;;
        *)
          echo "FAIL: COURIER_ANALYTICS_ENDPOINT must be an https:// URL" >&2
          exit 1
          ;;
      esac
      ;;
    --dart-define=COURIER_REVIEW_URL=*)
      if [ "$review_given" = true ]; then
        echo "FAIL: COURIER_REVIEW_URL is passed twice; pass it once" >&2
        exit 1
      fi
      review_url="${arg#--dart-define=COURIER_REVIEW_URL=}"
      review_given=true
      # 1 is the game's answer. Anything else is the check itself failing,
      # which must not be reported as a bad URL.
      verdict=0
      dart run tool/check_review_url.dart "$review_url" || verdict=$?
      if [ "$verdict" -eq 1 ]; then
        echo "FAIL: COURIER_REVIEW_URL must be an https:// URL with a host and no whitespace; the game would not link to '$review_url'" >&2
        exit 1
      elif [ "$verdict" -ne 0 ]; then
        echo "FAIL: could not ask the game whether it links to COURIER_REVIEW_URL (tool/check_review_url.dart exited $verdict)" >&2
        exit 1
      fi
      ;;
    --dart-define=COURIER_EDITION=* | --dart-define=COURIER_URL_UNLOCK=* | \
      --dart-define=COURIER_OPEN_ALL=*)
      echo "FAIL: $arg is not for a published extension; this script sets the edition and never unlocks the calendar" >&2
      exit 1
      ;;
    --dart-define=COURIER_SURFACE=*)
      echo "FAIL: $arg is not for a published extension; this script always reports as $surface" >&2
      exit 1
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
  echo "This package reports to $endpoint, as surface $surface"
else
  echo 'No analytics endpoint passed; this package reports nothing.'
fi
if [ -n "$review_url" ]; then
  echo "This package invites a store review at $review_url"
else
  echo 'No review URL passed; this package never asks for a review.'
fi

# The version in the manifest is the version in pubspec: one number, kept in
# step, strictly increasing (D-022). Analytics stamps every event with
# `appVersion`, so that has to be the same number too, or a release's rows
# carry the previous release's name. test/one_version_number_test.dart holds
# the committed files to this; the check here holds the tree actually being
# packed, which is where a half-done bump would otherwise slip through.
version="$(grep '^version:' pubspec.yaml | sed 's/version: *//' | cut -d+ -f1)"
if ! grep -qF "const appVersion = '$version';" lib/main.dart; then
  echo "FAIL: appVersion in lib/main.dart is not pubspec's $version; see D-022" >&2
  exit 1
fi

# No service worker: Flutter's own registration is pointless inside an
# extension, where the files are already local.
tool/build_web.sh full --pwa-strategy=none \
  "--dart-define=COURIER_SURFACE=$surface" "$@"

rm -rf "$out" "$zip_path"
cp -r build/web "$out"

# CanvasKit ships every renderer variant and its debug symbols. An extension is
# a download, and we know the browser is Chromium, so keep that build and drop
# the rest. Symbols are pure debug weight in a release.
find "$out/canvaskit" -name '*.symbols' -delete
rm -rf "$out/canvaskit/skwasm"* "$out/canvaskit/wimp"* "$out/canvaskit/webparagraph"

# The generic CanvasKit goes too, and it is the biggest single file in the
# bundle -- 7.0 MB against the Chromium build's 5.2 MB. `flutter.js` picks
# `canvaskit/chromium/` whenever it is on a Chromium engine and the plain path
# otherwise, and an extension is only ever on Chromium, so the generic build is
# downloaded by nobody. Verified rather than assumed: the packed bundle was
# served to the real Chromium and only `chromium/canvaskit.wasm` was ever
# requested, with and without this file present, and the game rendered
# identically both times.
#
# The risk this takes is that a future Flutter stops shipping the variant, or
# stops choosing it, and the fallback we deleted is the one it wants -- which
# would break the extension for every user rather than fail here. So it is
# guarded twice: the variant must exist on disk, and the loader must still name
# it. Either check failing stops the build.
if [ ! -f "$out/canvaskit/chromium/canvaskit.wasm" ]; then
  echo "FAIL: no Chromium CanvasKit variant to keep; do not drop the generic one" >&2
  exit 1
fi
if ! grep -q 'chromium/canvaskit.wasm' "$out/flutter.js"; then
  echo "FAIL: the loader no longer names the Chromium CanvasKit variant" >&2
  exit 1
fi
rm -f "$out/canvaskit/canvaskit.wasm" "$out/canvaskit/canvaskit.js"

cp extension/manifest.json "$out/manifest.json"
cp extension/open_tab.js "$out/open_tab.js"

# The About screen's Privacy opens `legal/privacy.html` relative to the game, so
# the copy packed here is the one an extension user reads -- offline, and never
# a remote page. Flutter copies web/ wholesale today; if that ever stops, the
# link would open a missing file, so stop here instead.
if [ ! -f "$out/legal/privacy.html" ]; then
  echo "FAIL: legal/privacy.html is not in the bundle; the About screen links to it" >&2
  exit 1
fi

# Written from pubspec rather than trusted from the source manifest (D-022).
python3 - "$out/manifest.json" "$version" <<'PY'
import json, sys
path, version = sys.argv[1], sys.argv[2]
with open(path) as f:
    manifest = json.load(f)
manifest['version'] = version
with open(path, 'w') as f:
    json.dump(manifest, f, indent=2)
    f.write('\n')
PY

# Manifest V3 forbids remote code. Flutter's loader carries the gstatic
# CanvasKit URL as a *fallback branch* that --no-web-resources-cdn disables, so
# the string being present proves nothing either way. What has to be true is
# that the flag disabling it is set, and that nothing we wrote reaches out.
if ! grep -q 'useLocalCanvasKit":true' "$out/flutter_bootstrap.js"; then
  echo "FAIL: the bundle would fetch CanvasKit from a CDN; see D-016" >&2
  exit 1
fi
# A hyperlink to a website is fine; loading a resource from one is not. Match
# what actually breaks the rule -- a script or stylesheet fetched from a host --
# rather than any occurrence of "https", which flags the privacy page's own
# link to the repository.
if grep -rIn --include='*.html' --include='*.js' \
    -E '(src|href)[[:space:]]*=[[:space:]]*["'"'"']https?://|@import[[:space:]]+url\(["'"'"']?https?://' \
    "$out" | grep -v '<a ' >&2; then
  echo "FAIL: the bundle would load a resource from a remote host" >&2
  exit 1
fi

if grep -q '"permissions"' "$out/manifest.json"; then
  echo "FAIL: the extension declares permissions; see D-022" >&2
  exit 1
fi

# An extension page runs under script-src 'self' 'wasm-unsafe-eval', and
# Manifest V3 has no 'unsafe-inline' to grant. An inline <script> is therefore
# not slow or degraded in an extension: Chrome refuses to run it. 0.1.2 shipped
# with the boot screen's own script inline, so nothing ever called the Flutter
# loader and every player watched "Loading..." for ever -- while the website,
# which has no such policy, was fine. That asymmetry is why no amount of
# testing the site would have found it. The check reads the built pages rather
# than the sources, because the build is what the store receives.
inline=$(python3 "$root/tool/check_inline_scripts.py" "$out")
if [ -n "$inline" ]; then
  echo "FAIL: an extension page may not carry an inline script:" >&2
  echo "$inline" >&2
  exit 1
fi

# The store refuses a package holding more than one file called manifest.json,
# wherever it sits, and says so only at upload: "More than one manifest found
# in package". It cost a sitting on 2026-09-27, when the font cutter's own
# index travelled as assets/assets/fonts/manifest.json. The cutter writes
# faces.json now; this is the check that keeps it that way, including for any
# asset added later.
extra_manifests=$(cd "$out" && find . -name manifest.json -not -path './manifest.json')
if [ -n "$extra_manifests" ]; then
  echo "FAIL: the package holds a second manifest.json, which the store refuses:" >&2
  echo "$extra_manifests" >&2
  exit 1
fi

# The line printed above is a claim about the bundle, so check the bundle. A
# define Flutter accepted and the code no longer reads -- a renamed key, say --
# would otherwise pack a silent extension under a message saying it reports.
if [ -n "$endpoint" ] && ! grep -rqF -- "$endpoint" "$out"; then
  echo "FAIL: $endpoint was passed but is not in the bundle" >&2
  exit 1
fi
if [ -n "$review_url" ] && ! grep -rqF -- "$review_url" "$out"; then
  echo "FAIL: $review_url was passed but is not in the bundle" >&2
  exit 1
fi

(cd "$out" && zip -qr "../$(basename "$zip_path")" .)
echo "packed $(du -sh "$out" | cut -f1) -> $zip_path ($(du -h "$zip_path" | cut -f1))"
if [ -n "$endpoint" ]; then
  echo "version $version, reports to $endpoint as surface $surface"
else
  echo "version $version, reports nothing"
fi
