#!/bin/sh
# Launch Spotlite from the terminal.
#   tools/run.sh             launch the existing bundle (packages one if missing)
#   tools/run.sh --rebuild   rebuild + repackage first
#
# NOTE: rebuilding re-signs the binary, which invalidates the Screen Recording
# (TCC) grant — after --rebuild you must re-enable Spotlite in System Settings.
set -eu
cd "$(dirname "$0")/.."

APP=".tmp/Spotlite.app"

if [ "${1:-}" = "--rebuild" ]; then
    tools/package_app.sh
elif [ ! -d "$APP" ]; then
    echo "==> No bundle found; packaging first"
    tools/package_app.sh
fi

open "$APP"
echo "==> Spotlite launched"
