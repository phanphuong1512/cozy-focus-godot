# Spec Delta

## ADDED Requirements

### Requirement: Phát hành bản web
Push lên `main` có thay đổi client SHALL dựng và đăng bản web, độc lập với bản cài. Commit có `[skip release]` SHALL không đăng bản web.

#### Scenario: Bản web dựng lỗi
- **WHEN** bản web dựng không thành công
- **THEN** bản cài vẫn phát hành và trang web giữ bản trước

#### Scenario: Người đang mở trang cũ
- **WHEN** có bản web mới và người dùng tải lại trang
- **THEN** họ nhận bản mới, không trộn file cũ với file mới
