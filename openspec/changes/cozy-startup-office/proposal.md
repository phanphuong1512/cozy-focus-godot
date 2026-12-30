## Why

Văn phòng startup chín khu với dãy bàn thẳng, quầy lễ tân và vách kính giữa cao ốc trông như trụ sở tập đoàn. Nó cần gần gũi và bừa bộn như xưởng của một nhóm nhỏ.

## What Changes

- Văn phòng còn một căn phòng 13×9 ô: một bàn lớn ở giữa, góc sofa, góc cà phê, góc ngả lưng, đồ đạc để lộn xộn.
- Phòng nằm trong một nhà gạch thấp: sau cửa là buồng thang thấy được từ ngoài, sau hai bức tường là mái các căn bên cạnh.
- Thêm 29 món đồ mới trong nhóm Văn phòng (ghế nhựa màu, sofa, góc pha đồ uống, máy hát, xe đạp...) thay cho đồ gỗ cổ của thư viện, dùng được cả ở phòng cá nhân.
- Số chỗ ngồi giảm từ 64 xuống 21.

## Capabilities

### Modified Capabilities

- `shared-library`: văn phòng startup là một căn phòng, không chia khu.

## Impact

`tools/build_layouts.py`, `tools/furniture_models.py`, `tools/build_furniture.py`, `scripts/game_data.gd`, `scripts/isometric_room.gd`, hai file layout. Bản cài cũ vẫn vào được: không thấy các món mới (kể cả vài chiếc ghế và cửa) cho tới khi cập nhật, tường và mặt ngoài vẽ theo màu cũ.
