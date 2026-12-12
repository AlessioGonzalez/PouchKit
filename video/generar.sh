#!/bin/bash
# Genera el vídeo explicativo (MP4 H.264 + AAC) sin recursos externos:
# imagen, música y efectos se crean por código en video/pouchvideo.swift.
set -euo pipefail
cd "$(dirname "$0")/.."
out=build/video
mkdir -p "$out"
xcrun swiftc -swift-version 5 -O -module-cache-path "$PWD/build/Modules" video/pouchvideo.swift -o "$out/pouchvideo"
"$out/pouchvideo" "$out" "$out/PouchKit-video.mp4" video/poster.jpg
echo "Vídeo listo en $out/PouchKit-video.mp4"
echo "Para publicarlo, cópialo junto a PouchKit-0.2.0-Mac.zip y ejecuta scripts/publicar.py."
