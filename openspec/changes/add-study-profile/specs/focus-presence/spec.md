# Spec Delta

## Purpose
Giúp người học tự giữ mình ngồi trước máy bằng webcam nếu họ muốn, mà không đưa hình ảnh của họ ra khỏi máy.

## ADDED Requirements

### Requirement: Webcam là tùy chọn
Kiểm tra bằng webcam SHALL tắt sẵn và chỉ bật khi người dùng tự bật sau khi đọc giải thích. Khi tắt, mọi giây đồng hồ Focus chạy SHALL được tính. Khi bật, webcam SHALL chỉ mở lúc đồng hồ Focus đang chạy và app SHALL hiện dấu đang mở.

#### Scenario: Không dùng webcam
- **WHEN** người dùng chưa bật webcam và học hết một phiên Focus
- **THEN** cả phiên được tính và app không hỏi gì về webcam

#### Scenario: Tạm dừng hoặc nghỉ
- **WHEN** đồng hồ tạm dừng, chuyển sang giờ nghỉ hoặc app đóng
- **THEN** webcam tắt

### Requirement: Ngừng tính khi vắng mặt
Khi webcam đang bật và có hình, hệ thống SHALL ngừng tính giờ nếu quá 60 giây không thấy người. Đồng hồ vẫn chạy.

#### Scenario: Rời khỏi bàn
- **WHEN** không thấy người trong hơn 60 giây
- **THEN** giờ ngừng được tính, 60 giây chờ bị trừ, và app hiện "Không thấy bạn, đang ngừng tính giờ"

#### Scenario: Quay lại
- **WHEN** người học ngồi lại trước webcam
- **THEN** giờ được tính tiếp trong vòng 5 giây

#### Scenario: Vắng chốc lát
- **WHEN** người học khuất khỏi khung hình 30 giây rồi quay lại
- **THEN** 30 giây đó vẫn được tính

#### Scenario: Cúi xuống viết bài
- **WHEN** không còn thấy mặt nhưng vẫn có chuyển động ở chỗ vừa thấy mặt, trong vòng 5 phút
- **THEN** giờ vẫn được tính

### Requirement: Webcam không dùng được
Khi không có webcam, bị chặn quyền, đang bị app khác dùng hoặc mất hình, hệ thống SHALL báo cho người dùng và SHALL tính giờ như lúc không bật webcam.

#### Scenario: Máy không có webcam
- **WHEN** người dùng bật kiểm tra webcam trên máy không có webcam
- **THEN** app báo không tìm thấy webcam và giờ học vẫn được tính

#### Scenario: Webcam hỏng giữa phiên
- **WHEN** webcam ngừng gửi hình khi đang học
- **THEN** giờ tiếp tục được tính

### Requirement: Hình ảnh không rời khỏi máy
Hệ thống SHALL xử lý khung hình trong bộ nhớ, SHALL không ghi ra đĩa và SHALL không gửi qua mạng. Server SHALL chỉ nhận số giây và việc phiên có dùng webcam hay không.

#### Scenario: Kiểm tra dữ liệu gửi đi
- **WHEN** một phiên được đồng bộ
- **THEN** dữ liệu không chứa ảnh, vị trí mặt hay đặc điểm khuôn mặt
