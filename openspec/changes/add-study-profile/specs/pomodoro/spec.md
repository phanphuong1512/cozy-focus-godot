# Spec Delta

## MODIFIED Requirements

### Requirement: Kết thúc phiên
Hệ thống SHALL phát âm báo, chuyển chế độ và chờ người dùng tự bắt đầu phiên kế tiếp. Số phiên hoàn thành SHALL tính theo ngày, được giữ khi mở lại app, và SHALL chỉ tăng khi ít nhất 80% thời lượng phiên được tính cho người dùng.

#### Scenario: Hết phiên Focus
- **WHEN** phiên Focus đếm về hết và người dùng đã học ít nhất 80% phiên
- **THEN** số pomodoro hôm nay tăng 1 và đồng hồ chuyển sang nghỉ ngắn ở trạng thái dừng

#### Scenario: Vào phòng gần cuối phiên
- **WHEN** phiên Focus đếm về hết nhưng người dùng chỉ học 5 phút cuối
- **THEN** đồng hồ vẫn chuyển sang nghỉ ngắn, 5 phút được ghi và số pomodoro không tăng
