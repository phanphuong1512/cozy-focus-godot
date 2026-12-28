# Spec Delta

## Purpose
Cho người mới chơi thử Deskmates ngay trên trình duyệt máy tính trước khi quyết định cài bản đầy đủ.

## ADDED Requirements

### Requirement: Vào chơi không cần cài
Bản web SHALL cho người dùng vào với tư cách khách và dùng phòng chung, phòng theo mã, trò chuyện, Pomodoro, giờ học và xem bảng xếp hạng. Người dùng web và người dùng bản cài SHALL ở chung phòng với nhau.

#### Scenario: Mở link lần đầu
- **WHEN** người dùng mở trang web trên trình duyệt máy tính có WebGL 2
- **THEN** trang hiện tiến độ tải, sau đó cho chọn nhân vật và vào phòng chung mà không đòi đăng nhập

#### Scenario: Trình duyệt không hỗ trợ
- **WHEN** trình duyệt không có WebGL 2 hoặc là điện thoại
- **THEN** trang báo cần mở trên máy tính và hiện nút tải bản cài

### Requirement: Chạy tiếp khi tab ẩn
Khi tab bị ẩn mà trình duyệt chưa đóng băng trang, bản web SHALL giữ kết nối với phòng và đồng hồ SHALL chạy đúng giờ, có âm báo khi hết phiên.

#### Scenario: Chuyển sang tab khác để học
- **WHEN** người dùng ẩn tab 10 phút khi đồng hồ đang chạy
- **THEN** người trong phòng vẫn thấy họ và đồng hồ lệch không quá 2 giây khi quay lại

#### Scenario: Trình duyệt đóng băng tab
- **WHEN** trình duyệt dừng hẳn trang rồi chạy lại
- **THEN** app tự nối lại phòng cũ và đồng hồ hiện đúng thời gian còn lại

### Requirement: Chỉ hiện thứ trình duyệt làm được
Bản web SHALL ẩn ghim cửa sổ, chế độ mini, webcam và cập nhật.

#### Scenario: Khách trên web mở hồ sơ
- **WHEN** khách mở hồ sơ trên bản web
- **THEN** họ thấy giờ học chỉ nằm trong trình duyệt này và nút đăng nhập

### Requirement: Đăng nhập Google trên web
Bản web SHALL cho đăng nhập bằng cửa sổ của Google mà không rời trang game, và dùng chung tài khoản, giờ học và phòng với bản cài.

#### Scenario: Đăng nhập thành công
- **WHEN** người dùng chọn tài khoản trong cửa sổ của Google
- **THEN** cửa sổ đóng và game vào sảnh với giờ học đã lưu của tài khoản đó

#### Scenario: Không đăng nhập được
- **WHEN** người dùng đóng cửa sổ, hoặc trình duyệt chặn cửa sổ hay thư viện của Google
- **THEN** game báo lý do và người dùng vẫn vào được với tư cách khách

#### Scenario: Token của ứng dụng khác
- **WHEN** server nhận token cấp cho ứng dụng Google khác
- **THEN** server từ chối và không tạo phiên

### Requirement: Đường sang bản cài
Bản web SHALL có nút tải bản cài ở màn hình đầu và ở sảnh, dẫn tới trang phát hành mới nhất.

#### Scenario: Muốn dùng lâu dài
- **WHEN** người dùng bấm tải bản cài
- **THEN** trang phát hành mở ở tab mới và game đang chạy không bị đóng

### Requirement: Giữ dữ liệu trong trình duyệt
Nhân vật, phòng ngoại tuyến và giờ học SHALL còn sau khi tải lại trang trên cùng trình duyệt.

#### Scenario: Tải lại trang
- **WHEN** người dùng học 5 phút rồi tải lại trang
- **THEN** nhân vật giữ nguyên và giờ học mất không quá 60 giây

### Requirement: Server chỉ mở cho trang chính thức
Server SHALL chỉ cho phép trang web chính thức đọc API từ trình duyệt.

#### Scenario: Trang lạ gọi API
- **WHEN** một trang ở địa chỉ khác gọi API bằng trình duyệt
- **THEN** phản hồi không có header cho phép nên trình duyệt chặn
