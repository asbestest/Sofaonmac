#!/bin/sh
# Runs the tests. With only the Command Line Tools (no Xcode), Swift Testing lives in a folder
# swift doesn't search by itself, so it's passed in. Its Foundation overlay is incomplete there, so it stays off.
set -e
cd "$(dirname "$0")/.."
F="$(xcode-select -p)/Library/Developer/Frameworks"
if [ -d "$F/Testing.framework" ]; then
    swift test -Xswiftc -F"$F" -Xswiftc -Xfrontend -Xswiftc -disable-cross-import-overlays -Xlinker -F"$F" -Xlinker -rpath -Xlinker "$F" "$@"
else
    swift test "$@"
fi
