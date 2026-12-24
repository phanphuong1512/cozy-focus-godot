## Why
Phòng mới trông giống nhau và chật đồ. Phòng chung là nơi mọi người gặp nhau nhưng chỉ là một căn hộ nhỏ; người dùng muốn một thư viện lớn nhiều tầng, bất đối xứng, có không khí quán học tập.

## What Changes
- Phòng chung (`GENERAL`) là thư viện nhiều độ cao: các khu riêng nối nhau bằng cầu thang và cầu. Phòng này không trang trí được và không lưu vào database.
- Layout có thêm trường tùy chọn `zones`, `spawn`, `locked`. Phòng không có `zones` vẫn phẳng như cũ.
- Phòng cá nhân và phòng theo mã có layout mẫu mới, ít đồ hơn. Phòng đã lưu không đổi.
- Bấm vào một chỗ thì nhân vật tự tìm đường vòng qua đồ và cầu thang.
- Thêm đồ thư viện vào kho đồ.
- Ba layout mẫu dựng từ một script, client và server đọc cùng nội dung.

## Capabilities
### New Capabilities
- `shared-library`: phòng nhiều độ cao và phòng chung
### Modified Capabilities
- `item-placement`: tìm đường khi bấm chuột
- `room-server`: phòng khóa trang trí
- `room-sync`: quyền trang trí khi phòng bị khóa

## Impact
`server/rooms.js`, `server/layouts.json`, `scripts/isometric_room.gd`, `game_data.gd`, `game_store.gd`, `ui_manager.gd`, `tools/`. Client cũ bỏ qua trường mới và thấy phòng chung ở dạng phẳng; `floorMap` vẫn đủ để họ đi lại.
