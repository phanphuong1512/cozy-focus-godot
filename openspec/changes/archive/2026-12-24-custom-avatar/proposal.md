## Why
Mười hai nhân vật vẽ sẵn có đầu, mặt to nhỏ khác nhau và chỉ đổi được màu. Người chơi muốn một nhân vật chung rồi tự chọn từng món. Ngoài ra cửa đứng giữa phòng, người lách được vào khe sau bàn và các nút trong phòng không thẳng hàng.

## What Changes
- Một thân người chung; chọn riêng da, tóc, mắt, miệng, kính, áo, quần, giày và màu từng món. Các lớp được tách từ tranh pixel cũ, không vẽ bằng code. Bắt đầu với ít món (4 tóc, 3 mắt, 3 miệng, 3 áo, 3 quần) và thêm dần.
- Người dùng nhân vật cũ được đổi sang bộ gần giống nhất.
- Cửa chỉ gắn được vào ô sát tường. Nhân vật có bề ngang, không vào được khe hẹp hơn người.
- Nút trong phòng gom thành ba cụm ở trên và một hàng ở dưới.

## Capabilities
### Modified Capabilities
- `avatar`: phối từng món thay cho 12 nhân vật
- `item-placement`: cửa gắn tường, bề ngang của nhân vật
- `ui`: bố cục nút trong phòng

## Impact
`scripts/`, `sprites/avatar/`, `tools/build_avatar.py`. `customAvatar` thêm khóa `v` = "2" và từng món; vẫn gửi `base` để bản game cũ vẽ được. Server không đổi.
