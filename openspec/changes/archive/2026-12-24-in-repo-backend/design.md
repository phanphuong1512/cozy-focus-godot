## Context
Client đã cài tự suy ra quyền chủ phòng bằng cách so `layout.hostId` với khóa của mình, nên không thể bỏ hẳn trường này.

## Decisions
- `hostId` gửi riêng cho từng người: chủ phòng nhận lại khóa của chính mình, người khác nhận chuỗi rỗng.
- Token là HMAC của Google uid, không hết hạn, vì client chưa có luồng làm mới. Đổi `SESSION_SECRET` để thu hồi tất cả.
- Phòng cá nhân chưa ai đăng nhập nhận thì vẫn dùng khóa của người tạo; sau lần nhận đầu tiên chỉ còn tính tài khoản.
- Bị đá thì rời phòng nhưng giữ kết nối, vì ngắt kết nối làm client cũ tự vào lại.
- Trạng thái phòng ở trong bộ nhớ, ghi xuống Postgres gộp mỗi giây. Chỉ chạy được một tiến trình.

## Risks
- Luồng đăng nhập kiểu "mở trình duyệt rồi hỏi lại server" có thể bị lừa: ai đó gửi link đăng nhập của họ cho nạn nhân. Muốn bỏ hẳn cần đổi client sang nhận kết quả qua địa chỉ localhost.
- Mất tối đa khoảng một giây chỉnh sửa nếu server chết đột ngột.
