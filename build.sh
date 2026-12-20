#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
work=$(mktemp -d "$PWD/build/stage.XXXXXX")
trap 'rm -rf "$work"' EXIT
app="$work/PouchKit.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$work/check"
plutil -lint Info.plist
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
zip="PouchKit-$version-Mac.zip"
cp Info.plist "$app/Contents/"
cp Resources/Kibi.svg "$app/Contents/Resources/"
options=(-swift-version 6 -module-cache-path "$PWD/build/Modules")
swiftc() { xcrun swiftc "${options[@]}" "$@"; }
swiftc Sources/Click.swift Tests/main.swift -o "$work/tests"
"$work/tests"
swiftc -O Sources/Click.swift Sources/Policy.swift Tests/Policy/main.swift -o "$work/policy"
"$work/policy"
swiftc -O Sources/Click.swift Tests/Transitions.swift -o "$work/transitions"
"$work/transitions"
swiftc -O Sources/Click.swift Tests/Sequences/main.swift -o "$work/sequences"
"$work/sequences" > build/sequences.csv
diff -u docs/datos/sequences.csv build/sequences.csv
bash scripts/control.sh > "$work/control.log"
diff -u docs/datos/control.csv build/control.csv
echo "132858 traces and mutation control match reference CSVs"
swiftc -D TEST_CONTROLLER Sources/{Accessibility,Click,Controller,Kibi,Policy,Settings}.swift Tests/Controller/main.swift -o build/controller-test
build/controller-test
mkdir -p build/Kibi.iconset
swiftc Sources/Kibi.swift scripts/Icon.swift -o "$work/icon"
"$work/icon" build/Kibi.iconset
iconutil -c icns build/Kibi.iconset -o "$app/Contents/Resources/Kibi.icns"
swiftc -O -whole-module-optimization -target arm64-apple-macosx13.0 Sources/*.swift -o "$app/Contents/MacOS/PouchKit"
identity=${SIGNING_IDENTITY:--}
if [[ "$identity" == "-" ]]; then
  codesign --force --sign - "$app"
else
  codesign --force --options runtime --timestamp --sign "$identity" "$app"
fi
codesign --verify --strict "$app"
ditto -c -k --norsrc --noextattr --noacl --keepParent "$app" "$work/$zip"
if [[ -n "${NOTARY_PROFILE:-}" && "$identity" != "-" ]]; then
  xcrun notarytool submit "$work/$zip" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$app"
  xcrun stapler validate "$app"
  ditto -c -k --norsrc --noextattr --noacl --keepParent "$app" "$work/final.zip"
  mv "$work/final.zip" "$work/$zip"
fi
ditto -x -k "$work/$zip" "$work/check"
codesign --verify --strict "$work/check/PouchKit.app"
diff -qr "$app" "$work/check/PouchKit.app"
if [[ -e build/PouchKit.app ]]; then mv build/PouchKit.app "$work/previous.app"; fi
mv "$app" build/
mv "$work/$zip" build/
(cd build && shasum -a 256 "$zip" > SHA256SUMS)
echo "build/$zip"
