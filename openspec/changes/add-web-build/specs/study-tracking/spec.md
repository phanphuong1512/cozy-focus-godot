# Spec Delta

## ADDED Requirements

### Requirement: Thời gian bị dồn
Khi app chạy tiếp sau một khoảng dừng, giờ học SHALL gồm cả khoảng dừng nếu nó không quá 60 giây, và SHALL bỏ qua khoảng dừng dài hơn.

#### Scenario: Giật vài giây
- **WHEN** app đứng 5 giây giữa phiên Focus
- **THEN** 5 giây đó vẫn được tính vào giờ học

#### Scenario: Gập máy giữa phiên
- **WHEN** máy ngủ 20 phút giữa phiên Focus
- **THEN** 20 phút đó không được tính vào giờ học và phiên không được tính là hoàn thành nếu chưa học đủ 80%
