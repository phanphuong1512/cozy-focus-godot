## Why
Người dùng muốn văn phòng kiểu tập đoàn trước đây chạy song song với văn phòng startup nhỏ. Bảng Khung cảnh thu Pomodoro cả khi không che, và thanh nhạc nhảy chỗ khi mở máy nghe nhạc.

## What Changes
- Thêm phòng chung `BIG-CORP` "Văn phòng tập đoàn" từ layout cũ, vật liệu tháp kính riêng; thay ghế, bàn, cửa gỗ của thư viện.
- Pomodoro chỉ co lại khi bảng Khung cảnh thật sự đè lên nó.
- Máy nghe nhạc dùng chính thanh nhạc của phòng, đứng yên khi mở và đóng.

## Impact
- `server/rooms.js` (cần lên trước client), `game_data.gd`, `isometric_room.gd`, `ui_manager.gd`, `music_panel.gd`, `tools/build_layouts.py`, `tools/build_furniture.py`.
