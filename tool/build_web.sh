#!/usr/bin/env bash
# Builds the web app, with every level, into build/web.
#
#   tool/build_web.sh [flutter build web flags ...]
#
# Any arguments are passed on to `flutter build web`; tool/build_extension.sh
# and tool/build_itch.sh call it that way with their own flags and defines.
set -euo pipefail

cd "$(dirname "$0")/.."

flutter build web --release --no-web-resources-cdn "$@"
