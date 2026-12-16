#!/usr/bin/env bash
# Builds the web app.
#
#   tool/build_web.sh demo   # the free starter pack only
#   tool/build_web.sh full   # everything
#
# The demo build must not merely hide the paid levels: web assets are
# downloadable, so a bundled-but-hidden level is a published level (D-021).
# So the paid pack is deleted from the working tree before the build and
# restored from git afterwards, including when the build fails.
set -euo pipefail

edition="${1:-demo}"
if [[ "$edition" != "demo" && "$edition" != "full" ]]; then
  echo "usage: $0 [demo|full]" >&2
  exit 2
fi

args=(build web --release --no-web-resources-cdn "--dart-define=COURIER_EDITION=$edition")
if [[ $# -gt 1 ]]; then
  args+=("${@:2}")
fi

if [[ "$edition" == "demo" ]]; then
  trap 'git checkout -- assets/levels/depot' EXIT
  rm -rf assets/levels/depot
  mkdir -p assets/levels/depot
  # Flutter refuses to build when a declared asset directory is missing, and an
  # empty one bundles nothing, which is exactly what the demo wants.
fi

flutter "${args[@]}"

if [[ "$edition" == "demo" ]]; then
  # Check the pack directory rather than a filename pattern: the free pack
  # runs to starter-013, so matching on "starter-01" flags the demo's own
  # levels as a leak the moment the free block grows. The ids do not track
  # position either -- starter-014 is level 29 and ships with the paid pack.
  if [[ -d build/web/assets/assets/levels/depot ]] &&
     [[ -n "$(ls -A build/web/assets/assets/levels/depot 2>/dev/null)" ]]; then
    echo "FAIL: paid levels reached the demo bundle" >&2
    ls build/web/assets/assets/levels/depot >&2
    exit 1
  fi
  echo "demo build clean: no paid levels in build/web"
fi
