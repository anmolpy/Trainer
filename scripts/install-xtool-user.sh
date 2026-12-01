#!/usr/bin/env bash
set -euo pipefail
trainer_root="$(cd "$(dirname "$0")/.." && pwd)"
xtool_user_data="${XDG_DATA_HOME:-$HOME/.local/share}/xtool"
xtool_user_bin="$HOME/.local/bin"
mkdir -p "$xtool_user_data/lib" "$xtool_user_bin"
install -m 755 "$trainer_root/.tools/xtool.AppImage" "$xtool_user_data/xtool.AppImage"
# Swift's older libxml2 ABI is isolated from the system libraries.
for xtool_compat in "$trainer_root"/.tools/libs/usr/lib/x86_64-linux-gnu/libxml2.so.2* "$trainer_root"/.tools/libs/usr/lib/x86_64-linux-gnu/libicu*.so.74*; do
    [[ -e "$xtool_compat" ]] && cp -a "$xtool_compat" "$xtool_user_data/lib/"
done
cat > "$xtool_user_bin/xtool" <<'WRAPPER'
#!/usr/bin/env bash
set -euo pipefail
xtool_user_data="${XDG_DATA_HOME:-$HOME/.local/share}/xtool"
if [[ -f "$HOME/.local/share/swiftly/env.sh" ]]; then source "$HOME/.local/share/swiftly/env.sh"; fi
export LD_LIBRARY_PATH="$xtool_user_data/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$xtool_user_data/xtool.AppImage" --appimage-extract-and-run "$@"
WRAPPER
chmod 755 "$xtool_user_bin/xtool"
"$xtool_user_bin/xtool" --version
