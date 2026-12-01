#!/usr/bin/env bash
# Installs user-local development tools only. Does not authenticate with Apple.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname -m)" == x86_64 ]] || { echo 'This pinned bootstrap is for Linux x86_64.' >&2; exit 1; }
mkdir -p .tools
curl -fL https://github.com/xtool-org/xtool/releases/download/1.22.2/xtool-x86_64.AppImage -o .tools/xtool.AppImage
printf '%s\n' 'e3176cdf861f58b7f135c755c7bfaec92d0568ef826027b4e5e3d82b3219ddfe  .tools/xtool.AppImage' | sha256sum -c -
chmod +x .tools/xtool.AppImage
if ! command -v swift >/dev/null && [[ ! -x "$HOME/.local/share/swiftly/bin/swiftly" ]]; then
  curl -fL https://download.swift.org/swiftly/linux/swiftly-x86_64.tar.gz -o .tools/swiftly.tar.gz
  tar -xzf .tools/swiftly.tar.gz -C .tools
  .tools/swiftly init --no-modify-profile --skip-install --assume-yes --platform ubuntu24.04
fi
if [[ -x "$HOME/.local/share/swiftly/bin/swiftly" ]]; then
  "$HOME/.local/share/swiftly/bin/swiftly" install 6.4.0 --assume-yes
fi
source scripts/environment.sh
swift --version
scripts/xtool.sh --version
printf '%s\n' 'Swift runtime dependencies are distro-specific; see docs/SETUP.md.'
