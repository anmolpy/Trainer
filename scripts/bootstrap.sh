#!/usr/bin/env bash
# Installs user-local development tools only. Does not authenticate with Apple.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname -m)" == x86_64 ]] || { echo 'This pinned bootstrap is for Linux x86_64.' >&2; exit 1; }
mkdir -p .tools
curl -fL https://github.com/xtool-org/xtool/releases/download/1.21.0/xtool-x86_64.AppImage -o .tools/xtool.AppImage
printf '%s\n' 'e2277e59bb2fda9b487cbc77ad080ea2b0370bb740ac0f02cc42fa28a272d3a5  .tools/xtool.AppImage' | sha256sum -c -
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
