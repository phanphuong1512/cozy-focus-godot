# Spec Delta

## Purpose
Trang hồ sơ của mỗi người học, gồm phần chỉ mình thấy và thẻ công khai cho người khác xem.

## ADDED Requirements

### Requirement: Hồ sơ của tôi
Hồ sơ SHALL hiện nhân vật, tên, lời giới thiệu tối đa 120 ký tự, ngày bắt đầu, cấp độ và tiến độ lên cấp, tổng giờ, số phiên hoàn thành, streak hiện tại và dài nhất, ngày học nhiều nhất, tiến độ mục tiêu hôm nay và huy hiệu. Hồ sơ SHALL mở được từ sảnh và từ trong phòng.

#### Scenario: Khách mở hồ sơ
- **WHEN** khách mở hồ sơ
- **THEN** họ thấy đủ số liệu trên máy này và lời mời đăng nhập để giữ dữ liệu

#### Scenario: Cửa sổ nhỏ nhất
- **WHEN** cửa sổ là 960x600
- **THEN** toàn bộ hồ sơ đọc được bằng cách cuộn, nút đóng luôn thấy

### Requirement: Cấp độ
Cấp độ SHALL chỉ phụ thuộc tổng giờ học: lên cấp n cần tổng cộng n(n−1)/2 giờ.

#### Scenario: Lên cấp
- **WHEN** tổng giờ chạm 3 giờ
- **THEN** người dùng lên cấp 3 và app báo một lần

### Requirement: Huy hiệu
Huy hiệu SHALL dựa trên tổng giờ, số phiên hoàn thành, streak dài nhất và ngày học nhiều nhất. Huy hiệu chưa đạt SHALL hiện điều kiện và tiến độ.

#### Scenario: Mất streak
- **WHEN** người đã có huy hiệu 7 ngày bị mất streak
- **THEN** huy hiệu vẫn còn

### Requirement: Hồ sơ công khai
Người khác SHALL xem được tên, nhân vật, lời giới thiệu, cấp độ, tổng giờ, streak và huy hiệu của người đã bật tham gia, từ bảng xếp hạng hoặc danh sách người trong phòng. Lịch học theo ngày, giờ trong ngày và môn SHALL không công khai.

#### Scenario: Người chưa tham gia
- **WHEN** ai đó bấm tên một người chưa bật tham gia hoặc là khách
- **THEN** không có hồ sơ để mở và server không trả dữ liệu học của họ
