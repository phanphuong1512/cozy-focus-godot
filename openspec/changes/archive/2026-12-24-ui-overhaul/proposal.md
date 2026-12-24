## Why
UI có nhiều lỗi nhìn thấy ngay: thông báo cập nhật che màn hình, bảng chọn nhân vật bị cắt, chữ tràn thẻ, icon méo. Avatar tự tạo ghép bằng code nên vỡ hình và khác hẳn 12 nhân vật vẽ sẵn.

## What Changes
- Avatar tự phối là nhân vật có sẵn được đổi màu tóc, da, áo, quần. Bỏ kiểu mắt, kiểu áo và phụ kiện rời.
- Bảng nhân vật gộp một màn hình, không cuộn; bỏ ô mã phòng.
- Thông báo cập nhật còn một dòng, nằm trong bố cục.
- Thống nhất tiếng Việt, icon, nút, công tắc; UI có cỡ chữ tối thiểu ở cửa sổ mini.
- Vẽ lại bàn kính, kệ sắt và làm sạch các món còn dính nền; sửa chỗ ngồi sofa.

## Capabilities
### New Capabilities
- `avatar`: dáng và màu nhân vật
- `ui`: quy tắc bố cục chung

## Impact
`scripts/`, `sprites/`, `tools/build_characters.py`. Payload `customAvatar` thêm khóa `base`; client cũ bỏ qua khóa này.
