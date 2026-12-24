# ui Specification

## Purpose

Quy tắc bố cục chung của giao diện, dựng trong `scripts/ui_manager.gd`.

## Requirements

### Requirement: Thông báo cập nhật không che nội dung
Thông báo cập nhật SHALL là một dòng nằm trong bố cục của màn hình đang mở và SHALL ẩn khi đang trang trí, ở chế độ mini hoặc mở bảng âm thanh.

#### Scenario: Có bản mới khi đang trang trí
- **WHEN** chế độ trang trí đang mở
- **THEN** thông báo chỉ hiện lại sau khi thoát chế độ đó

### Requirement: Cửa sổ nhỏ vẫn đọc được
Lớp UI SHALL không nhỏ hơn 0.85 pixel cho mỗi đơn vị thiết kế.

#### Scenario: Chế độ mini
- **WHEN** cửa sổ là 420x420
- **THEN** thanh trên, đồng hồ và bảng âm thanh vẫn đọc và bấm được

### Requirement: Kho đồ không che chỗ đang bày
Khi mở kho đồ, phòng SHALL dịch lên và cụm zoom, gợi ý SHALL nằm phía trên kho.

#### Scenario: Mở kho đồ
- **WHEN** người chơi bật trang trí
- **THEN** cụm zoom và gợi ý không đè lên kho đồ

### Requirement: Nút trong phòng gom theo cụm
Nút trong phòng SHALL nằm ở bốn góc: phòng (trên trái), đồng hồ và cửa sổ (trên phải), trò chuyện (dưới trái), thanh công cụ có chữ dưới icon (dưới phải). Phần giữa SHALL để trống cho căn phòng, và bảng mở thêm SHALL không đè lên nhau.

#### Scenario: Cửa sổ hẹp
- **WHEN** cửa sổ là 960x600
- **THEN** các cụm và bảng đang mở không đè lên nhau

#### Scenario: Mở bảng khi Pomodoro đang mở
- **WHEN** người chơi mở bảng khung cảnh hoặc âm thanh
- **THEN** bảng Pomodoro ẩn đi và hiện lại khi đóng bảng kia
