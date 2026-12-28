# Spec Delta

## Purpose
Xác nhận người học thật sự ngồi trước máy trong lúc đồng hồ Focus chạy, mà không đưa hình ảnh của họ ra khỏi máy.

## ADDED Requirements

### Requirement: Chỉ tính giờ khi có mặt trước webcam
Trên máy có webcam, hệ thống SHALL chỉ tính giây Focus khi xác nhận có người ngồi trước webcam. Đồng hồ vẫn chạy khi vắng mặt.

#### Scenario: Rời khỏi bàn
- **WHEN** không thấy người trong hơn 60 giây khi Focus đang chạy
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

### Requirement: Hỏi trước khi mở webcam
Hệ thống SHALL giải thích mục đích và chờ người dùng đồng ý trước lần mở webcam đầu tiên. Webcam SHALL chỉ mở khi đồng hồ Focus đang chạy, và SHALL có dấu hiệu nhìn thấy được trong app khi đang mở.

#### Scenario: Tạm dừng hoặc nghỉ
- **WHEN** đồng hồ tạm dừng, chuyển sang giờ nghỉ hoặc app đóng
- **THEN** webcam tắt

### Requirement: Hình ảnh không rời khỏi máy
Hệ thống SHALL xử lý khung hình trong bộ nhớ, SHALL không ghi ra đĩa và SHALL không gửi qua mạng. Server SHALL chỉ nhận số giây và cách xác nhận.

#### Scenario: Kiểm tra dữ liệu gửi đi
- **WHEN** một phiên được đồng bộ
- **THEN** dữ liệu không chứa ảnh, vị trí mặt hay đặc điểm khuôn mặt

### Requirement: Máy không có webcam
Khi không có webcam hoặc webcam không mở được vì app khác đang dùng, hệ thống SHALL dùng điểm danh: sau mỗi 10 đến 15 phút ngẫu nhiên, hỏi "Bạn còn học chứ?" và chờ 60 giây. Phiên này SHALL được đánh dấu là điểm danh.

#### Scenario: Trả lời điểm danh
- **WHEN** người học bấm xác nhận trong 60 giây
- **THEN** khoảng thời gian từ lần xác nhận trước được tính

#### Scenario: Không trả lời
- **WHEN** hết 60 giây mà không có xác nhận
- **THEN** thời gian từ lần xác nhận trước không được tính và app ngừng tính cho tới khi người học bấm lại

#### Scenario: Cắm webcam giữa chừng
- **WHEN** người dùng cắm webcam trong lúc đang điểm danh
- **THEN** phiên hiện tại giữ cách điểm danh và phiên sau dùng webcam

### Requirement: Từ chối dùng webcam
Khi máy có webcam nhưng người dùng từ chối trong app hoặc hệ điều hành chặn quyền, đồng hồ SHALL vẫn dùng được nhưng giờ SHALL không được tính, và app SHALL nói rõ lý do cùng cách bật lại.

#### Scenario: Từ chối lần đầu
- **WHEN** người dùng chọn không bật webcam
- **THEN** Pomodoro chạy bình thường và bảng đồng hồ ghi "Chưa bật webcam nên giờ học không được tính"
