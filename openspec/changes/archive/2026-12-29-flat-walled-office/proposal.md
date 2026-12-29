## Why

Văn phòng startup nhiều tầng quá giống thư viện, và gần như không có tường nên cảm giác như một khoảng trống mở.

## What Changes

- Văn phòng thành một mặt sàn phẳng gồm chín khu, có tường bao, vách kính phía trước và tường ngăn có lối đi.
- Tường ngăn chặn người đi xuyên.
- Tường hay đồ cao đứng trước nhân vật của người chơi thì mờ dần quanh nhân vật và hiện lại khi họ đi khỏi. Áp dụng cho mọi phòng.

## Capabilities

### Modified Capabilities

- `shared-library`: văn phòng một tầng có tường ngăn; thêm hiệu ứng nhìn xuyên.

## Impact

`tools/build_layouts.py`, `scripts/isometric_room.gd`, hai file layout. Bản cài cũ bỏ qua khóa `inner`, `glassFront`: vẫn vào được, thấy văn phòng phẳng không có tường ngăn.
