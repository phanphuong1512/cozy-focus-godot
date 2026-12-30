## Why

Tin nhắn cũ nằm sau một icon nên ít ai biết là xem lại được, còn đổi bài hay tạm dừng nhạc phải mở máy nghe nhạc phủ kín phòng.

## What Changes

- Lịch sử chat hiện sẵn ngay trên ô chat, icon bong bóng để ẩn hoặc hiện. Sang phòng khác thì xóa.
- Thanh phát của máy nghe nhạc (đĩa lớn nhô ra ngoài mép, cùng tâm với thanh, mép dưới cửa sổ cắt mất một phần nhỏ) luôn nằm ở giữa cạnh dưới căn phòng, dùng chung `MusicPanel.Bar`. Bấm đĩa thì mở máy nghe nhạc đầy đủ, nên bỏ nút Âm thanh trên thanh công cụ.
- Ô chat, thanh nhạc và thanh nút cùng một bề dày; ô chat, thanh nút và Pomodoro cùng bề ngang, thanh nhạc ở chính giữa.
- Về sảnh, tên phòng, số người, chép mã và các nút cửa sổ gộp thành một thanh ở giữa cạnh trên. Pomodoro ở góc trên phải, thẳng mép trên với thanh đó.
- Pomodoro là một khung duy nhất: hàng đồng hồ phình ra thành hộp đầy đủ và co lại tại chỗ, bằng nút "Mở ra" hoặc "Thu gọn" cạnh số giờ. Bỏ đồng hồ và nút bắt đầu bị lặp.

## Capabilities

### Modified Capabilities
- `ui`: thanh nhạc và lịch sử chat luôn hiện, hộp Pomodoro gọn với nút mở, thu rõ ràng.

## Impact

`scripts/ui_manager.gd`, `scripts/music_panel.gd`, `tools/build_icons.py` (mũi tên lên, xuống), `scripts/game_store.gd` (xóa tin khi đổi phòng). Server không đổi.
