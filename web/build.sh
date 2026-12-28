#!/bin/sh
# Dựng bản web vào build/web. Tên file mang số phiên bản để trình duyệt không trộn file cũ với file mới.
#   GODOT_BIN=godot web/build.sh 1.0.99
set -eu
cd "$(dirname "$0")/.."
version="${1:-dev}"
mkdir -p build/web
"${GODOT_BIN:-godot}" --headless --path . --export-release "Web" "build/web/deskmates-$version.html"
mv "build/web/deskmates-$version.html" build/web/index.html
cp icon.png build/web/logo.png
rm -f build/web/*.icon.png build/web/*.apple-touch-icon.png "build/web/deskmates-$version.png"
test -s "build/web/deskmates-$version.wasm" && test -s "build/web/deskmates-$version.pck"
