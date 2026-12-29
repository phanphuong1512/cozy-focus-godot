## ADDED Requirements

### Requirement: Máy nghe nhạc
Nút Âm thanh SHALL mở máy nghe nhạc phủ lên căn phòng đã làm mờ, gồm cột đĩa, danh sách bài của đĩa đang xem, tab tiếng nền và thanh phát. Đĩa đang phát SHALL quay khi có nhạc và đứng lại khi dừng, cả ở thanh phát lẫn trên nút Âm thanh.

#### Scenario: Xem đĩa khác khi đang nghe
- **WHEN** người chơi bấm vào một đĩa khác trong cột
- **THEN** danh sách bài đổi theo đĩa đó còn nhạc đang phát không đổi

#### Scenario: Cửa sổ mini
- **WHEN** cửa sổ là 420x420
- **THEN** các đĩa xếp thành hàng ngang và vẫn chọn bài, phát, chỉnh âm lượng được

## MODIFIED Requirements

### Requirement: Nút trong phòng gom theo cụm
Nút trong phòng SHALL nằm ở bốn góc: phòng (trên trái), đồng hồ và cửa sổ (trên phải), trò chuyện (dưới trái), thanh công cụ có chữ dưới icon (dưới phải). Phần giữa SHALL để trống cho căn phòng, và bảng mở thêm SHALL không đè lên nhau.

#### Scenario: Cửa sổ hẹp
- **WHEN** cửa sổ là 960x600
- **THEN** các cụm và bảng đang mở không đè lên nhau

#### Scenario: Mở bảng khi Pomodoro đang mở
- **WHEN** người chơi mở bảng khung cảnh
- **THEN** bảng Pomodoro ẩn đi và hiện lại khi đóng bảng kia

### Requirement: Tên phòng dễ hiểu
Giao diện SHALL hiện "Thư viện chung", "Văn phòng startup", "Phòng của tôi" hoặc "Phòng riêng" thay cho mã nội bộ; mã đầy đủ chỉ nằm trong bảng mời bạn.

#### Scenario: Ở phòng chung
- **WHEN** người chơi vào phòng GENERAL
- **THEN** thanh trên ghi "Thư viện chung"
