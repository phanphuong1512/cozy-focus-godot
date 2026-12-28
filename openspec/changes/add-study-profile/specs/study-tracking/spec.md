# Spec Delta

## Purpose
Ghi lại thời gian học đã được xác nhận của mỗi người, giữ qua các lần mở app và giữa các máy, làm nguồn cho streak, thống kê và xếp hạng.

## ADDED Requirements

### Requirement: Ghi phiên học
Hệ thống SHALL ghi số giây đã được xác nhận có mặt khi đồng hồ Focus chạy, cùng ngày địa phương, giờ bắt đầu, nhãn môn, cách xác nhận và việc phiên có hoàn thành hay không. Phiên bỏ dở SHALL được ghi nếu có ít nhất 60 giây; thời gian nghỉ SHALL không được tính.

#### Scenario: Bỏ dở giữa chừng
- **WHEN** người dùng đặt lại đồng hồ sau 12 phút Focus có mặt
- **THEN** 12 phút được cộng vào hôm nay và số phiên hoàn thành không đổi

#### Scenario: Học qua nửa đêm
- **WHEN** một phiên bắt đầu 23:50 và kết thúc 00:15
- **THEN** 10 phút thuộc ngày trước, 15 phút thuộc ngày sau

#### Scenario: Người khác trong phòng đặt lại đồng hồ chung
- **WHEN** đồng hồ chung bị đặt lại khi người dùng đã học 8 phút
- **THEN** 8 phút của người dùng vẫn được ghi

### Requirement: Không mất dữ liệu khi tắt đột ngột
Hệ thống SHALL lưu phiên đang chạy xuống máy ít nhất mỗi 60 giây.

#### Scenario: Mất điện
- **WHEN** app bị tắt đột ngột giữa phiên
- **THEN** lần mở sau còn thời gian đã học, thiếu tối đa 60 giây

### Requirement: Nhãn môn học
Người dùng SHALL chọn hoặc nhập nhãn tối đa 24 ký tự cho phiên sắp học. Nhãn SHALL chỉ chính người đó thấy.

#### Scenario: Xem hồ sơ người khác
- **WHEN** một người mở hồ sơ công khai của người khác
- **THEN** không có nhãn môn nào trong dữ liệu nhận được

### Requirement: Đồng bộ theo tài khoản
Lịch sử của người đăng nhập Google SHALL được gửi lên server, kể cả phần học lúc mất mạng khi có mạng lại. Mỗi phiên SHALL chỉ được tính một lần dù gửi lại nhiều lần.

#### Scenario: Gửi lại sau khi mất phản hồi
- **WHEN** client gửi lại một phiên mà server đã nhận
- **THEN** tổng thời gian không đổi

#### Scenario: Đổi máy
- **WHEN** người dùng đăng nhập cùng tài khoản trên máy khác
- **THEN** streak, thống kê và hồ sơ giống máy cũ

#### Scenario: Đổi tài khoản trên cùng máy
- **WHEN** một người đăng xuất và người khác đăng nhập
- **THEN** lịch sử của hai người không trộn vào nhau

### Requirement: Server từ chối phiên bất hợp lý
Server SHALL chỉ nhận phiên từ token hợp lệ và SHALL từ chối phiên dài quá 2 giờ, kết thúc ở tương lai, cũ quá 30 ngày, hoặc chồng quá 60 giây lên phiên khác của cùng người.

#### Scenario: Chạy hai máy cùng lúc
- **WHEN** hai máy cùng tài khoản gửi hai phiên trùng khung giờ
- **THEN** chỉ phiên đến trước được tính

### Requirement: Gộp lịch sử lúc làm khách
Khi đăng nhập mà máy còn lịch sử của khách, hệ thống SHALL đề nghị gộp và SHALL chỉ gộp khi người dùng đồng ý.

#### Scenario: Đồng ý gộp
- **WHEN** người dùng bấm gộp
- **THEN** giờ học lúc làm khách chuyển vào tài khoản và không còn ở phần khách

### Requirement: Streak
Một ngày SHALL đạt khi có ít nhất 25 phút được tính. Streak SHALL là số ngày đạt liên tiếp kết thúc ở hôm nay hoặc hôm qua.

#### Scenario: Hôm nay chưa học
- **WHEN** hôm qua đạt, streak là 6 và hôm nay chưa học
- **THEN** streak vẫn hiện 6 kèm nhắc học hôm nay để giữ

#### Scenario: Bỏ một ngày
- **WHEN** hôm qua không đạt và hôm nay chưa đạt
- **THEN** streak hiện 0 và kỷ lục dài nhất giữ nguyên

### Requirement: Mục tiêu ngày
Người dùng SHALL đặt được mục tiêu từ 25 đến 720 phút mỗi ngày, mặc định 100 phút.

#### Scenario: Đạt mục tiêu
- **WHEN** giờ học hôm nay vừa chạm mục tiêu
- **THEN** app báo một lần trong ngày

### Requirement: Xóa dữ liệu học
Người dùng SHALL xóa được toàn bộ lịch sử và hồ sơ của mình, sau hai lần bấm xác nhận.

#### Scenario: Xóa khi đã đăng nhập
- **WHEN** người dùng xác nhận xóa
- **THEN** dữ liệu mất cả trên máy lẫn server và họ không còn trên bảng xếp hạng
