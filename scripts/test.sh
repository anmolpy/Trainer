#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
if ! command -v swift >/dev/null && [[ -f "$HOME/.local/share/swiftly/env.sh" ]]; then source "$HOME/.local/share/swiftly/env.sh"; fi
if [[ -d "$root/.tools/libs/usr/lib/x86_64-linux-gnu" ]]; then export LD_LIBRARY_PATH="$root/.tools/libs/usr/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"; fi
unset TRAINER_IOS
swift test
swiftc -frontend -parse Sources/Trainer/*.swift
