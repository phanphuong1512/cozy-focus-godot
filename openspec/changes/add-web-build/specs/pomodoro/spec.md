# Spec Delta

## ADDED Requirements

### Requirement: Đồng hồ theo giờ thật
Đồng hồ đang chạy SHALL giảm đúng bằng thời gian thật đã qua, kể cả khi app vẽ ít khung hình, bị thu nhỏ hoặc máy vừa ngủ dậy.

#### Scenario: Khung hình thấp
- **WHEN** app chỉ chạy được 1 khung hình mỗi giây trong 60 giây
- **THEN** đồng hồ giảm 60 giây, lệch không quá 1 giây

#### Scenario: Máy ngủ qua lúc hết phiên
- **WHEN** máy ngủ khi còn 5 phút và dậy sau 20 phút
- **THEN** phiên kết thúc một lần, đồng hồ chuyển sang nghỉ ngắn ở trạng thái dừng
