# app-update Specification

## Purpose
Phát hành bản desktop từ nhánh main và để app đã cài tự phát hiện, tải và cài bản mới.

## Requirements

### Requirement: Phát hành từ main
CI SHALL phát hành bản macOS và Windows cùng `latest.json` cho mỗi push lên `main`, trừ commit mang cờ bỏ qua hoặc push chỉ đổi các đường dẫn trong `paths-ignore`.

#### Scenario: Commit có cờ bỏ qua
- **WHEN** commit mới nhất chứa `[skip release]`
- **THEN** không có bản phát hành nào được tạo

#### Scenario: Một hệ điều hành dựng chậm
- **WHEN** bản Windows xong mà bản macOS còn chờ
- **THEN** bản Windows được phát hành ngay, bản macOS được thêm vào cùng phiên bản khi xong

### Requirement: Kiểm tra bản mới
App SHALL kiểm tra `latest.json` sau khi khởi động, mỗi 60 giây và khi cửa sổ được focus, và SHALL chỉ báo khi phiên bản từ xa lớn hơn phiên bản đang chạy.

#### Scenario: So sánh theo số
- **WHEN** đang chạy 1.0.9 và bản từ xa là 1.0.10
- **THEN** banner cập nhật xuất hiện

#### Scenario: Bỏ qua một phiên bản
- **WHEN** người dùng đóng banner của một phiên bản
- **THEN** banner chỉ hiện lại trong phiên chạy đó khi có phiên bản mới hơn nữa

### Requirement: Cài đặt an toàn
App SHALL giữ bản đang cài khi tải hoặc cài bản mới thất bại.

#### Scenario: Tải lỗi
- **WHEN** tải bản cập nhật thất bại
- **THEN** app hiện lỗi và tiếp tục chạy bản hiện tại

#### Scenario: Cập nhật trên Windows
- **WHEN** tải xong bản mới
- **THEN** app thay file `.exe` tại đúng chỗ đang cài và mở lại từ đó, nên shortcut cũ mở bản mới

#### Scenario: Chưa có bản cho hệ điều hành này
- **WHEN** `latest.json` không có liên kết tải cho hệ điều hành đang chạy
- **THEN** app không báo cập nhật
