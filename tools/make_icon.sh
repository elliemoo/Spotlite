#!/bin/sh
# Generate assets/AppIcon.icns from tools/generate_icon.swift.
set -eu
cd "$(dirname "$0")/.."

mkdir -p .tmp assets
ICONSET=".tmp/AppIcon.iconset"
MASTER=".tmp/icon_1024.png"

echo "==> Rendering master 1024px icon"
swift tools/generate_icon.swift "$MASTER"

echo "==> Building iconset"
rm -rf "$ICONSET"
mkdir -p "$ICONSET"
for s in 16 32 128 256 512; do
    sips -z "$s" "$s" "$MASTER" --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
    d=$((s * 2))
    sips -z "$d" "$d" "$MASTER" --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done

iconutil -c icns "$ICONSET" -o assets/AppIcon.icns
echo "==> Done: assets/AppIcon.icns"
