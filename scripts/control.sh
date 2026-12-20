#!/bin/bash
# Inject a defect in a temporary copy. Never build an application with this copy.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
tmp=$(mktemp -d build/control.XXXXXX)
trap 'rm -rf "$tmp"' EXIT
sed 's/start == hit()/hit() != nil/' Sources/Click.swift > "$tmp/Click.swift"
sed 's/precondition(failures == 0)/precondition(failures > 0)/' Tests/Sequences/main.swift > "$tmp/main.swift"
xcrun swiftc -swift-version 6 -O -module-cache-path "$PWD/build/Modules" "$tmp/Click.swift" "$tmp/main.swift" -o "$tmp/control"
"$tmp/control" | tee build/control.csv
