#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app=build/PouchKit.app
mkdir -p "$app/Contents/MacOS"
plutil -lint Info.plist
cp Info.plist "$app/Contents/"
options=(-swift-version 5 -module-cache-path "$PWD/build/Modules")
xcrun swiftc "${options[@]}" Sources/Click.swift Tests/main.swift -o build/tests
build/tests
xcrun swiftc "${options[@]}" -O Sources/Click.swift Tests/Sequences/main.swift -o build/sequences
build/sequences | tee build/sequences.csv
xcrun swiftc "${options[@]}" -O -target arm64-apple-macosx13.0 Sources/*.swift -o "$app/Contents/MacOS/PouchKit"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
ditto -c -k --norsrc --noextattr --noacl --keepParent "$app" build/PouchKit-Mac.zip
