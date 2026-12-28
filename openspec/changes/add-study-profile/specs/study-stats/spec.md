# Spec Delta

## Purpose
Cho người học xem mình đã học bao nhiêu, vào lúc nào và môn gì, từ lịch sử của chính họ.

## ADDED Requirements

### Requirement: Số liệu theo kỳ
Thẻ Thống kê SHALL cho chọn tuần, tháng hoặc năm và lùi về kỳ trước, và SHALL hiện tổng giờ, trung bình mỗi ngày, số phiên hoàn thành, tỉ lệ hoàn thành và chênh lệch so với kỳ liền trước. Trung bình SHALL chia cho số ngày đã qua của kỳ.

#### Scenario: So với tuần trước
- **WHEN** tuần này học 6 giờ và cùng số ngày đầu của tuần trước học 5 giờ
- **THEN** thẻ hiện tăng 1 giờ

#### Scenario: Kỳ trước chưa có dữ liệu
- **WHEN** kỳ trước không có phiên nào
- **THEN** phần chênh lệch ẩn đi

### Requirement: Biểu đồ
Thẻ Thống kê SHALL có biểu đồ cột giờ học trong kỳ, lịch ô vuông 26 tuần gần nhất, phân bố theo giờ trong ngày và thời gian theo môn. Rê chuột vào cột hoặc ô SHALL hiện ngày và thời gian chính xác.

#### Scenario: Phiên không có nhãn
- **WHEN** có phiên không chọn môn
- **THEN** thời gian đó nằm ở mục "Chưa đặt môn"

#### Scenario: Người mới
- **WHEN** chưa có phiên nào
- **THEN** thẻ hiện lời mời bắt đầu phiên đầu tiên thay cho biểu đồ rỗng

### Requirement: Xem được khi ngoại tuyến
Thống kê SHALL hiện từ dữ liệu trên máy mà không chờ server.

#### Scenario: Máy chủ đang ngủ
- **WHEN** người dùng mở Thống kê khi chưa kết nối được server
- **THEN** số liệu hiện ngay và có ghi chú chưa đồng bộ
