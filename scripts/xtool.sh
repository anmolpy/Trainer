#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
if command -v xtool >/dev/null; then exec xtool "$@"; fi
exec "$root/.tools/xtool.AppImage" --appimage-extract-and-run "$@"
