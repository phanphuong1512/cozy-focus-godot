## Why

Chỉ có một phòng chung, và nhạc chỉ có ba bài phát lần lượt, không chọn được. Người ngồi ghế gỗ bị lơ lửng, vài món đồ lệch góc isometric.

## What Changes

- Phòng chung thứ hai `STARTUP-OFFICE`: văn phòng startup nhiều tầng, bày sẵn và khóa như thư viện. Sảnh có ba thẻ phòng.
- Máy nghe nhạc phủ lên phòng: cột đĩa, danh sách bài, tab tiếng nền, thanh phát có đĩa quay, phát ngẫu nhiên, lặp một bài. Bốn đĩa, mười hai bài.
- Ghế và một số đồ dựng lại từ khối 3D cho đúng góc và đúng cỡ người; thêm nhóm đồ văn phòng; dáng ngồi gõ phím từng tay thay cho kéo giãn cả người.

## Capabilities

### New Capabilities

### Modified Capabilities
- `shared-library`: có hai phòng chung
- `audio`: đĩa nhạc và máy nghe nhạc
- `ui`: tên phòng chung, bảng âm thanh
- `avatar`: cỡ người khớp với ghế
- `room-server`: số người của từng phòng chung, điểm vào khi client không gửi vị trí

## Impact

`scripts/`, `server/rooms.js`, `server/app.js`, `tools/`, `sounds/`, `sprites/`. Bản client cũ vẫn đọc được `/api/room-details` và vẫn vào được thư viện. Bộ cài nặng thêm khoảng 12 MB vì chín bài nhạc mới.
