# pomodoro Specification

## Purpose
Đồng hồ Focus/nghỉ dùng riêng hoặc đồng bộ với cả phòng để mọi người tập trung cùng nhau.

## Requirements

### Requirement: Thời lượng phiên
Hệ thống SHALL dùng 25 phút cho Focus, 5 phút cho nghỉ ngắn và 15 phút cho nghỉ dài.

#### Scenario: Đổi chế độ
- **WHEN** người dùng đổi chế độ
- **THEN** đồng hồ dừng và đặt về thời lượng đầy đủ của chế độ đó

### Requirement: Kết thúc phiên
Hệ thống SHALL phát âm báo, chuyển chế độ và chờ người dùng tự bắt đầu phiên kế tiếp.

#### Scenario: Hết phiên Focus
- **WHEN** phiên Focus đếm về hết
- **THEN** số pomodoro hoàn thành tăng 1 và đồng hồ chuyển sang nghỉ ngắn ở trạng thái dừng

### Requirement: Đồng bộ với phòng
Hệ thống SHALL gửi và nhận trạng thái đồng hồ của phòng chỉ khi `syncedWithRoom` đang bật.

#### Scenario: Tắt đồng bộ
- **WHEN** người khác trong phòng đổi đồng hồ và người dùng đã tắt đồng bộ
- **THEN** đồng hồ của người dùng không đổi
