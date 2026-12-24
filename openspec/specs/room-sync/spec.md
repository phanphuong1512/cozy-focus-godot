# room-sync Specification

## Purpose
Giữ trạng thái phòng (layout, người chơi, chat) đồng bộ giữa client Godot và máy chủ Socket.IO dùng chung với bản web, và vẫn dùng được khi mất mạng.

## Requirements

### Requirement: Kết nối và tự kết nối lại
Client SHALL giao tiếp bằng Engine.IO v4 / Socket.IO v4 qua WebSocket, và SHALL tự kết nối lại khi socket đóng.

#### Scenario: Máy chủ ping
- **WHEN** client nhận gói `2`
- **THEN** client trả lời gói `3`

#### Scenario: Kết nối lại khi đang trong phòng
- **WHEN** socket đóng rồi kết nối lại thành công trong lúc màn hình là `game`
- **THEN** client tự gửi lại `room:join` với mã phòng, `hostKey` và người chơi hiện tại

### Requirement: Vào phòng khi ngoại tuyến
Client SHALL dựng phòng từ bản lưu trong `user://` khi chưa có kết nối, hoặc từ layout mẫu nếu chưa có bản lưu.

#### Scenario: Chưa kết nối máy chủ
- **WHEN** người chơi vào phòng khi socket chưa kết nối
- **THEN** phòng hiện từ bản lưu cục bộ và client tiếp tục thử kết nối

### Requirement: Quyền trang trí
Client SHALL chỉ cho sửa sàn, tường và đồ vật khi người chơi là chủ phòng hoặc phòng bật `allowGuestBuild`, và SHALL không cho ai sửa phòng có `locked`.

#### Scenario: Khách không có quyền
- **WHEN** khách bật chế độ xây trong phòng không cho phép
- **THEN** client từ chối và hiện thông báo

#### Scenario: Bị thu quyền giữa chừng
- **WHEN** layout mới từ máy chủ không còn cho khách xây
- **THEN** client thoát chế độ xây

#### Scenario: Phòng bị khóa
- **WHEN** layout có `locked`
- **THEN** không ai trang trí được, kể cả chủ phòng, và nút trang trí bị ẩn

### Requirement: Giới hạn tần suất gửi vị trí
Client SHALL gửi vị trí khi đang di chuyển không dày hơn mỗi 45 ms, và SHALL luôn gửi trạng thái dừng.

#### Scenario: Dừng lại
- **WHEN** người chơi ngừng di chuyển
- **THEN** client gửi ngay `player:update` với `isMoving` là false

### Requirement: Bị mời ra khỏi phòng
Client SHALL về sảnh và không tự vào lại phòng khi bị mời ra.

#### Scenario: Chủ phòng mời ra
- **WHEN** client nhận `room:kicked`
- **THEN** màn hình chuyển về sảnh và hiện lý do
