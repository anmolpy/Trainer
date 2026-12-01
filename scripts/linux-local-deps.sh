#!/usr/bin/env bash
# Rootless workaround tested on Ubuntu 26.04, not a replacement for distro setup.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
source /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 26.04 ]] || { echo 'Use your distribution dependencies; this workaround is pinned to Ubuntu 26.04.' >&2; exit 1; }
mkdir -p "$root/.tools/debs" "$root/.tools/libs" "$root/.tools/fonts"
cd "$root/.tools/debs"
apt-get download libatk1.0-0t64 libatk-bridge2.0-0t64 libatspi2.0-0t64 libxcomposite1 libxdamage1 libxrandr2 libgbm1 libasound2t64 libnss3 libnspr4 libcups2t64 libdrm2 libxkbcommon0 libcairo2 libpango-1.0-0 libxfixes3 libpixman-1-0 libxcb-render0 libxcb-shm0 libthai0 libdatrie1 libharfbuzz0b libgraphite2-3 libfribidi0 libfontconfig1 libfreetype6 libpng16-16t64 libavahi-common3 libavahi-client3 libxrender1 libxi6 libxres1 libgcc-15-dev libstdc++-15-dev fonts-dejavu-core
curl -fL https://archive.ubuntu.com/ubuntu/pool/main/libx/libxml2/libxml2_2.9.14+dfsg-1.3ubuntu3.10_amd64.deb -o libxml2.deb
curl -fL https://archive.ubuntu.com/ubuntu/pool/main/i/icu/libicu74_74.2-1ubuntu3.1_amd64.deb -o libicu74.deb
for package in *.deb; do dpkg-deb -x "$package" "$root/.tools/libs"; done
cp "$root"/.tools/libs/usr/share/fonts/truetype/dejavu/*.ttf "$root/.tools/fonts/"
cat > "$root/.tools/fonts.conf" <<'XML'
<?xml version="1.0"?><!DOCTYPE fontconfig SYSTEM "fonts.dtd"><fontconfig><dir prefix="cwd">.tools/fonts</dir><cachedir prefix="cwd">.tools/font-cache</cachedir></fontconfig>
XML
