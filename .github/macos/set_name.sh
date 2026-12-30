#!/bin/bash
# set_name.sh <file .app.zip>: đặt tên hiện dưới icon trên Mac. Godot chỉ ghi config/name_localized vào app khi dự án có file dịch,
# còn tên file .app lấy từ config/name; đổi nó thì xem _trash_old_mac_app trong game_store.gd.
set -euo pipefail
zip="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
ditto -x -k "$zip" "$tmp"
app="$(ls -d "$tmp"/*.app)"
for l in en vi; do
  mkdir -p "$app/Contents/Resources/$l.lproj"
  printf '"CFBundleDisplayName" = "Deskmates";\n"CFBundleName" = "Deskmates";\n' > "$app/Contents/Resources/$l.lproj/InfoPlist.strings"
done
plutil -replace LSHasLocalizedDisplayName -bool YES "$app/Contents/Info.plist"
# sửa nội dung app làm hỏng chữ ký, nên ký lại và giữ nguyên quyền cũ
codesign --force --sign - --preserve-metadata=entitlements,flags "$app"
rm "$zip"
ditto -c -k --keepParent "$app" "$zip"
