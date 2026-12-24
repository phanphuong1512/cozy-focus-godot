## Why
Trong phòng, khung lồng trong khung, đồng hồ bị chìm, thời tiết và ô chat che căn phòng, icon mỗi cái một kiểu. Cửa trong phòng lưu từ bản cũ vẫn đứng giữa nhà.

## What Changes
- Nút dồn về bốn góc, giữa màn hình để trống cho căn phòng; thanh công cụ có chữ dưới icon.
- Ánh sáng, mưa, thu phóng gom vào bảng khung cảnh. Mỗi lúc chỉ mở một bảng bên phải.
- Enter để trò chuyện, Esc để đóng bảng; bấm giờ ngay trên thanh đồng hồ.
- Toàn bộ icon lấy từ hai bộ icon pixel giấy phép MIT.
- Cửa đặt sai chỗ tự về ô sát tường gần nhất; hình cửa hết khe hở.

## Capabilities
### Modified Capabilities
- `ui`: bố cục nút trong phòng
- `item-placement`: cửa tự về tường

## Impact
`scripts/ui_manager.gd`, `scripts/pixel_icons.gd`, `scripts/isometric_room.gd`, `sprites/ui/`, `tools/build_icons.py`. Server và dữ liệu lưu không đổi.
