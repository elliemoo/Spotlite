#!/bin/sh
# Run the unit test suite. Extra args go to swift test.
set -eu
cd "$(dirname "$0")/.."

echo "==> swift test $*"
swift test "$@"
echo "==> Tests OK"
