# Proposal

## Why

Sảnh đang dành một thẻ lớn cho mỗi phòng chung, ngang hàng với phòng riêng. Với hai phòng chung thì vừa đủ ba cột; thêm hai, ba phòng nữa là hết chỗ. Người chơi cũng không thấy ngay rằng thư viện và văn phòng cùng một loại: phòng mở cho mọi người.

## What Changes

- Thư viện chung và Văn phòng startup vào cùng một bảng "Server chung" ở bên trái sảnh, mỗi phòng một hàng: tranh nhỏ, tên, số người đang ở trong, một câu giới thiệu, nút vào.
- "Phòng của tôi" thành bảng riêng bên phải.
- Đầu bảng "Server chung" có tổng số người đang ở các phòng.
- Các hàng dựng từ `SHARED_ROOMS` trong `game_data.gd`: thêm phòng chung thì khai thêm một mục, không sửa bố cục sảnh.

Ngoài phạm vi: thêm phòng chung mới, giới hạn số người, tách một phòng thành nhiều bản, sắp xếp hay tìm phòng. Không đổi giao thức client-server: `/api/room-details` đã trả số người theo mã phòng.

## Capabilities

### New Capabilities

Không có.

### Modified Capabilities

- `ui`: thêm yêu cầu về cách sảnh trình bày các phòng chung.

## Impact

- `scripts/ui_manager.gd`: `_build_lobby_screen`, `_shared_card`, `_refresh_lobby`.
- `scripts/game_data.gd`: thêm tranh và câu giới thiệu vào từng mục của `SHARED_ROOMS`.
- Server, dữ liệu đã lưu và bản client cũ không bị ảnh hưởng.
