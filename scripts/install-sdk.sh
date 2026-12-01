#!/usr/bin/env bash
# Install Apple's SDK using xtool on Linux. Supply an Apple-downloaded Xcode
# archive, Xcode.app directory, or darwin.xtoolsdk bundle.
set -euo pipefail
trainer_root="$(cd "$(dirname "$0")/.." && pwd)"
source "$trainer_root/scripts/environment.sh"
if [[ $# -ne 1 ]]; then
    printf 'Usage: %s /path/to/Xcode.xip\nAlso accepts Xcode.app or darwin.xtoolsdk.\n' "$0" >&2
    exit 64
fi
sdk_input="$(realpath -- "$1")"
if [[ ! -e "$sdk_input" ]]; then
    printf 'SDK input does not exist: %s\n' "$sdk_input" >&2
    exit 66
fi
# This machine has a small RAM-backed /tmp. Extract large Apple archives onto
# the home filesystem instead, keeping the working directory private.
sdk_work_dir="${XDG_CACHE_HOME:-$HOME/.cache}/trainer-sdk/tmp"
mkdir -p "$sdk_work_dir"
chmod 700 "$sdk_work_dir"
export TMPDIR="$sdk_work_dir"
"$trainer_root/scripts/xtool.sh" sdk install "$sdk_input"
"$trainer_root/scripts/xtool.sh" sdk status
swift sdk list
