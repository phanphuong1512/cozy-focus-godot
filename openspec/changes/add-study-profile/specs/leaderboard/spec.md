# Spec Delta

## Purpose
Xếp hạng giờ học và streak giữa những người đã đăng nhập và tự nguyện tham gia.

## ADDED Requirements

### Requirement: Các bảng xếp hạng
Hệ thống SHALL có bảng theo giờ học tuần này, tháng này, mọi lúc và bảng theo streak hiện tại. Tuần bắt đầu thứ Hai; mốc tuần và tháng SHALL theo giờ Việt Nam. Người bằng điểm SHALL cùng hạng.

#### Scenario: Sang tuần mới
- **WHEN** qua 00:00 thứ Hai giờ Việt Nam
- **THEN** bảng tuần bắt đầu lại từ 0 và bảng mọi lúc không đổi

### Requirement: Thấy hạng của mình
Bảng SHALL hiện 50 người đầu và luôn hiện hạng của người xem nếu họ tham gia và có điểm.

#### Scenario: Ngoài tốp 50
- **WHEN** người xem đứng thứ 73
- **THEN** dòng của họ với hạng 73 hiện cố định dưới danh sách

### Requirement: Tự chọn tham gia
Người dùng SHALL không xuất hiện trên bảng cho tới khi tự bật tham gia, và SHALL biến mất ngay khi tắt. Khách SHALL xem được bảng và được mời đăng nhập để tham gia.

#### Scenario: Tắt tham gia
- **WHEN** người dùng tắt tham gia
- **THEN** lần tải bảng kế tiếp của mọi người không còn tên họ, còn lịch sử của họ giữ nguyên

### Requirement: Phân biệt cách xác nhận
Bảng SHALL đánh dấu webcam cạnh người có ít nhất một nửa thời gian trong kỳ được xác nhận bằng webcam. Giờ điểm danh SHALL vẫn được tính.

#### Scenario: Người dùng máy không webcam
- **WHEN** mọi phiên của một người là điểm danh
- **THEN** họ vẫn có hạng nhưng không có dấu webcam

### Requirement: Không lộ thông tin riêng
Bảng SHALL chỉ chứa tên trong game, nhân vật, cấp độ, streak, giờ học và mã công khai ngẫu nhiên. Bảng SHALL không chứa email, mã Google, mã phòng hay môn học.

#### Scenario: Đọc phản hồi của server
- **WHEN** bất kỳ ai tải bảng xếp hạng
- **THEN** phản hồi không có mã Google hoặc email của người nào
