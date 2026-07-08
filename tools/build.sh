#!/bin/sh
# Build Spotlite. Pass --release for a release build; extra args go to swift build.
set -eu
cd "$(dirname "$0")/.."

CONFIG=debug
if [ "${1:-}" = "--release" ]; then
    CONFIG=release
    shift
fi

echo "==> swift build -c $CONFIG $*"
swift build -c "$CONFIG" "$@"
echo "==> Build OK ($CONFIG)"
