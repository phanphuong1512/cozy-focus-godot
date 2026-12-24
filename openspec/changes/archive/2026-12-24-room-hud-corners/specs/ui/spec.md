## MODIFIED Requirements
### Requirement: Nút trong phòng gom theo cụm
Nút trong phòng SHALL nằm ở bốn góc: phòng (trên trái), đồng hồ và cửa sổ (trên phải), trò chuyện (dưới trái), thanh công cụ có chữ dưới icon (dưới phải). Phần giữa SHALL để trống cho căn phòng, và bảng mở thêm SHALL không đè lên nhau.

#### Scenario: Cửa sổ hẹp
- **WHEN** cửa sổ là 960x600
- **THEN** các cụm và bảng đang mở không đè lên nhau

#### Scenario: Mở bảng khi Pomodoro đang mở
- **WHEN** người chơi mở bảng khung cảnh hoặc âm thanh
- **THEN** bảng Pomodoro ẩn đi và hiện lại khi đóng bảng kia
