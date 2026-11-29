#!/usr/bin/env bash
# Собирает тему SDDM в build/sddm/Westside: QML + шрифты, эмблема, рамки, иконки, обои темы Westside.
set -euo pipefail
REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
T="$REPO/themes/westside/assets"
OUT="$REPO/build/sddm/Westside"
mkdir -p -- "$OUT/fonts"
cp -- "$REPO"/sddm/Westside/{Main.qml,metadata.desktop,theme.conf} "$OUT/"
cp -- "$REPO"/fonts/{PTMono-Regular.ttf,Oswald-VF.ttf} "$OUT/fonts/"
cp -- "$T/emblem/emblem-64.png" "$OUT/"
cp -- "$T"/ui/frame-{panel,well,btn,btn-hover,btn-active}.png "$OUT/"
cp -- "$T"/ui/{reload,power}-bone-24.png "$OUT/"
cp -- "$T/wallpapers/sunset-1920x1080.png" "$OUT/background.png"
echo "$OUT"
