## Why
Bàn và ghế mỗi loại một độ cao trong khi dáng ngồi chỉ có một cỡ, nên tay nhân vật lệch khỏi mặt bàn. Laptop bày sẵn ở mọi ghế cũng khiến phòng trông như có chủ và người chơi không được chọn mình dùng gì.

## What Changes
- Mọi chỗ ngồi cao bằng nhau, mọi bàn kê ghế cao bằng nhau, mọi bàn trà cao bằng nhau.
- Bàn trong layout mẫu để trống. Người chơi ngồi xuống rồi mới lấy laptop, tablet hoặc sách ra, và chọn được món nào.
- Riêng dãy bàn kỹ sư ở `BIG-CORP` có sẵn máy tính.

## Impact
- `game_data.gd`, `game_store.gd`, `isometric_room.gd`, `ui_manager.gd`, `server/validate.js`, các script dựng ảnh và layout.
- Trường mới `deskItem` của người chơi. Bản client cũ bỏ qua và thấy người đó đọc sách; server cũ bỏ trường này.
