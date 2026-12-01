#!/usr/bin/env bash
# Source this file; no machine-specific paths are stored in the project.
trainer_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if ! command -v swift >/dev/null && [[ -f "$HOME/.local/share/swiftly/env.sh" ]]; then source "$HOME/.local/share/swiftly/env.sh"; fi
if [[ -d "$trainer_root/.tools/libs/usr/lib/x86_64-linux-gnu" ]]; then export LD_LIBRARY_PATH="$trainer_root/.tools/libs/usr/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"; fi
if [[ -f "$trainer_root/.tools/fonts.conf" ]]; then export FONTCONFIG_FILE="$trainer_root/.tools/fonts.conf"; fi
