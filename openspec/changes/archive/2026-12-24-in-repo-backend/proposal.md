## Why
Backend cũ nằm ở repo nháp đã ngừng dùng, để lộ khóa chủ phòng cho khách, cho người ngoài đá người chơi và làm mất phòng cá nhân khi chủ vắng mặt.

## What Changes
- Server mới trong `server/`, viết lại, giữ tên event và bảng `rooms` để bản game đã cài và phòng hiện có tiếp tục dùng được.
- Chủ phòng cá nhân được xác định bằng tài khoản Google đã xác thực.
- Bỏ các API công khai đá người chơi và liệt kê phòng.
- Client gửi token khi vào phòng, bỏ cơ chế tự đá "phiên cũ", về sảnh khi bị đá.

## Capabilities
### New Capabilities
- `room-server`: quyền chủ phòng, riêng tư, kiểm tra dữ liệu và lưu phòng ở phía server.
### Modified Capabilities
- `room-sync`: client xử lý khi bị mời ra khỏi phòng.

## Impact
Railway phải trỏ sang repo này và có thêm biến `SESSION_SECRET`. Ngoài phạm vi: bản React/Tauri cũ, chạy nhiều tiến trình server.
