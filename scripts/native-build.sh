#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
source "$root/scripts/environment.sh"
cd "$root"
export TRAINER_IOS=1
exec "$root/scripts/xtool.sh" dev build "$@"
