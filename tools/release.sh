#!/bin/sh
# Build a distributable release zip (for GitHub Releases / the Homebrew cask).
# Usage: tools/release.sh <version>   e.g. tools/release.sh 0.1.0
set -eu
cd "$(dirname "$0")/.."

VERSION="${1:?usage: tools/release.sh <version>}"

tools/package_app.sh

ZIP=".tmp/Spotlite-$VERSION.zip"
rm -f "$ZIP"
ditto -c -k --keepParent .tmp/Spotlite.app "$ZIP"

echo "==> Release artifact: $ZIP"
shasum -a 256 "$ZIP"
echo ""
echo "Next steps:"
echo "  1. git tag v$VERSION && git push origin v$VERSION"
echo "  2. Upload $ZIP to the GitHub release for v$VERSION"
echo "  3. Update version + sha256 in the homebrew-spotlite tap repo (Casks/spotlite.rb)"
