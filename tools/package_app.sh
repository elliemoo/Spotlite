#!/bin/sh
# Assemble Spotlite.app from a release build into .tmp/.
# The bundle is UNSIGNED — signing/notarization is a separate step (workflows/sign_and_notarize.md, TBD).
# A proper bundle matters even for local testing: macOS ties Screen Recording (TCC)
# permission to the app bundle, not to a bare executable run from a terminal.
set -eu
cd "$(dirname "$0")/.."

APP_NAME="Spotlite"
BUNDLE_ID="com.spotlite.app"
VERSION="0.1.0"
OUT_DIR=".tmp"
APP="$OUT_DIR/$APP_NAME.app"

echo "==> Building release binary"
swift build -c release

BIN="$(swift build -c release --show-bin-path)/$APP_NAME"

echo "==> Assembling $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/$APP_NAME"

if [ ! -f assets/AppIcon.icns ]; then
    tools/make_icon.sh
fi
cp assets/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>       <string>$APP_NAME</string>
    <key>CFBundleIdentifier</key>       <string>$BUNDLE_ID</string>
    <key>CFBundleName</key>             <string>$APP_NAME</string>
    <key>CFBundlePackageType</key>      <string>APPL</string>
    <key>CFBundleShortVersionString</key> <string>$VERSION</string>
    <key>CFBundleVersion</key>          <string>$VERSION</string>
    <key>CFBundleIconFile</key>         <string>AppIcon</string>
    <key>LSMinimumSystemVersion</key>   <string>14.0</string>
    <key>NSHighResolutionCapable</key>  <true/>
</dict>
</plist>
EOF

echo "==> Done: $APP (unsigned)"
echo "    Run with: open \"$APP\""
