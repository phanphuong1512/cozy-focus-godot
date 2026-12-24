#!/bin/bash
# make_dmg.sh <file .app.zip> <file .dmg>: gói game cùng lối tắt Applications. .dmg do Godot xuất chỉ có mỗi game, không ai biết phải làm gì.
set -euo pipefail
zip="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
dmg="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"
cd "$(dirname "$0")"
# tên ổ không dấu: dmgbuild hỏng khi có dấu
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
ditto -x -k "$zip" "$tmp/app"
python3 -m venv "$tmp/venv"
"$tmp/venv/bin/pip" install -q dmgbuild==2.0.0
"$tmp/venv/bin/dmgbuild" -s dmg_settings.py -D app="$(ls -d "$tmp"/app/*.app)" "Gac Sach" "$dmg"
