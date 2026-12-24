## ADDED Requirements

### Requirement: Bộ cài Windows
Mỗi bản phát hành Windows SHALL có bộ cài cho chọn thư mục, tạo lối tắt trong Start Menu và (nếu người dùng để dấu chọn) ngoài desktop, và đăng ký để gỡ được từ Settings của Windows.

#### Scenario: Cài xong
- **WHEN** bộ cài chép xong file
- **THEN** game chỉ mở khi người dùng chọn "Mở game ngay"

#### Scenario: Thư mục không ghi được
- **WHEN** người dùng chọn thư mục họ không có quyền ghi
- **THEN** bộ cài yêu cầu chọn thư mục khác, vì game cần ghi vào đó để tự cập nhật

#### Scenario: Gỡ cài đặt
- **WHEN** người dùng gỡ game
- **THEN** file game và lối tắt bị xóa, còn nhân vật và cài đặt được giữ lại
