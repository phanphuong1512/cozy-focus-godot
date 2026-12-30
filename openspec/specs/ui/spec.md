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
- **WHEN** người chơi mở bảng khung cảnh
- **THEN** bảng Pomodoro ẩn đi và hiện lại khi đóng bảng kia

### Requirement: Đặt lại phòng cần xác nhận
Nút đưa phòng về bài trí mẫu SHALL chỉ hiện với chủ phòng, trong kho đồ, và SHALL chỉ đặt lại khi bấm lần thứ hai trong vòng 3 giây.

#### Scenario: Bấm nhầm một lần
- **WHEN** chủ phòng bấm "Về phòng mẫu" một lần
- **THEN** đồ trong phòng giữ nguyên và nút hỏi bấm lần nữa

### Requirement: Tên phòng dễ hiểu
Giao diện SHALL hiện "Thư viện chung", "Văn phòng startup", "Phòng của tôi" hoặc "Phòng riêng" thay cho mã nội bộ; mã đầy đủ chỉ nằm trong bảng mời bạn.

#### Scenario: Ở phòng chung
- **WHEN** người chơi vào phòng GENERAL
- **THEN** thanh trên ghi "Thư viện chung"

### Requirement: Máy nghe nhạc
Nút Âm thanh SHALL mở máy nghe nhạc phủ lên căn phòng đã làm mờ, gồm cột đĩa, danh sách bài của đĩa đang xem, tab tiếng nền và thanh phát. Đĩa đang phát SHALL quay khi có nhạc và đứng lại khi dừng, cả ở thanh phát lẫn trên nút Âm thanh.

#### Scenario: Xem đĩa khác khi đang nghe
- **WHEN** người chơi bấm vào một đĩa khác trong cột
- **THEN** danh sách bài đổi theo đĩa đó còn nhạc đang phát không đổi

#### Scenario: Cửa sổ mini
- **WHEN** cửa sổ là 420x420
- **THEN** các đĩa xếp thành hàng ngang và vẫn chọn bài, phát, chỉnh âm lượng được

### Requirement: Sảnh gom các phòng chung vào một mục
Sảnh SHALL trình bày mọi phòng chung trong một mục "Server chung", tách khỏi "Phòng của tôi". Mỗi phòng SHALL có tranh, tên, số người đang ở trong và một nút vào; bấm bất cứ đâu trên thẻ của phòng cũng SHALL vào phòng đó. Đầu mục SHALL hiện tổng số người ở các phòng chung khi đã biết số liệu.

#### Scenario: Vào một phòng chung
- **WHEN** người chơi bấm vào thẻ "Văn phòng startup"
- **THEN** họ vào phòng `STARTUP-OFFICE`

#### Scenario: Có người đang học
- **WHEN** thư viện có 3 người và văn phòng có 2 người
- **THEN** từng thẻ hiện số người của phòng đó và đầu mục hiện 5 người

#### Scenario: Chưa nối được máy chủ
- **WHEN** chưa có số liệu từ máy chủ
- **THEN** sảnh không hiện số người và vẫn bấm vào phòng được

### Requirement: Thêm phòng chung không đổi bố cục sảnh
Danh sách phòng chung ở sảnh SHALL lấy từ `SHARED_ROOMS`. Khung "Server chung" SHALL giữ nguyên kích thước với mọi số phòng và tự cuộn bên trong. Khi có trên sáu phòng, khung SHALL có ô tìm theo tên, gõ không dấu cũng ra, và SHALL xếp phòng đông người lên trước mỗi lần về sảnh.

#### Scenario: Khai thêm phòng
- **WHEN** `SHARED_ROOMS` có thêm một mục
- **THEN** sảnh có thêm một thẻ cho phòng đó mà không cần sửa code giao diện

#### Scenario: Có 60 phòng
- **WHEN** `SHARED_ROOMS` có 60 phòng
- **THEN** sảnh cao bằng lúc có hai phòng và người chơi lăn chuột trong khung để xem thêm

#### Scenario: Tìm phòng
- **WHEN** có trên sáu phòng và người chơi gõ "van phong"
- **THEN** khung chỉ còn những phòng có "Văn phòng" trong tên hoặc lời giới thiệu
