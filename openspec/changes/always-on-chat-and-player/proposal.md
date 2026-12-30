## Why

Tin nhắn cũ nằm sau một icon nên ít ai biết là xem lại được, còn đổi bài hay tạm dừng nhạc phải mở máy nghe nhạc phủ kín phòng.

## What Changes

- Lịch sử chat hiện sẵn ngay trên ô chat, icon bong bóng để ẩn hoặc hiện. Sang phòng khác thì xóa.
- Một máy nghe nhạc nhỏ luôn nằm ở giữa cạnh dưới: đĩa quay, tên bài, bài trước, phát hoặc tạm dừng, bài sau, tắt tiếng, âm lượng. Bấm đĩa thì mở máy nghe nhạc đầy đủ.
- Nút Âm thanh dùng icon tai nghe, đĩa quay dời sang máy nghe nhạc nhỏ.

## Capabilities

### Modified Capabilities
- `ui`: máy nghe nhạc nhỏ luôn hiện và lịch sử chat luôn hiện.

## Impact

`scripts/ui_manager.gd`, `scripts/game_store.gd` (xóa tin khi đổi phòng). Server không đổi.
