#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
source "$root/scripts/environment.sh"
cd "$root/milestones/DeviceProbe"
exec "$root/scripts/xtool.sh" dev "$@"
