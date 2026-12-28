# Tasks

## 1. Server

- [x] 1.1 Thêm hai bảng và các truy vấn vào `store.js`, chuyển `openMemory` sang PGlite; test phiên trùng, chồng giờ, streak, hạng bằng nhau
- [x] 1.2 Thêm kiểm tra phiên và hồ sơ vào `validate.js`; test dữ liệu rác, phiên tương lai, quá 2 giờ, quá 30 ngày
- [x] 1.3 Viết `study.js` với các API `/api/me*`, giới hạn tần suất và thân yêu cầu; test thiếu token, token giả, gửi lại, xóa dữ liệu
- [x] 1.4 Viết API xếp hạng và hồ sơ công khai; test mốc thứ Hai giờ Việt Nam, người chưa tham gia, hạng ngoài tốp 50, và không phản hồi nào chứa uid, email hay môn học
- [x] 1.5 Gắn `profileId` khi vào phòng; test client không tự gửi được và toàn bộ test cũ vẫn qua

## 2. Lịch sử học trên client

- [x] 2.1 Tạo autoload `StudyStore`: mở, đóng, cắt phiên lúc nửa đêm, lưu mỗi 60 giây; script kiểm headless cho từng scenario của `study-tracking`
- [x] 2.2 Nối vào mọi chỗ đổi đồng hồ trong `game_store.gd`, đổi `completed_pomodoros` sang số hôm nay; script kiểm trường hợp người khác đặt lại đồng hồ chung
- [x] 2.3 Đồng bộ: hàng chờ, gửi lại, đổi tài khoản, gộp lịch sử khách; kiểm với server chạy cục bộ, có tắt server giữa chừng
- [x] 2.4 Tính streak, mục tiêu, cấp độ, huy hiệu và số liệu theo kỳ; script kiểm so với bộ dữ liệu tính tay và so streak với server

## 3. Webcam tùy chọn

- [x] 3.1 Đưa bộ nhận mặt pico vào `scripts/face_finder.gd`, ghi giấy phép; script kiểm ảnh có mặt, ảnh trống và thời gian quét
- [x] 3.2 Luật có mặt (60 giây chờ, 5 phút chuyển động); script kiểm các scenario của `focus-presence` bằng khung hình và thời gian giả
- [x] 3.3 Đọc `CameraServer`, quyền Camera trong preset macOS, mọi lỗi quay về tính bình thường; kiểm máy không webcam vẫn tính giờ
- [x] 3.4 Nút bật kèm giải thích, dấu đang mở, thông báo vắng mặt; kiểm bằng ảnh chụp

## 4. Giao diện

- [x] 4.1 Thêm icon vào `tools/build_icons.py` và dựng lại; kiểm icon hiện nét ở 16 và 24 px
- [x] 4.2 Bảng Học tập và thẻ Hồ sơ, lối vào từ sảnh và phòng; ảnh chụp ở 960×600, 1280×800, 1920×1080
- [x] 4.3 Thẻ Thống kê với bốn biểu đồ và chú thích khi rê chuột; ảnh chụp khi rỗng, một ngày và một năm dữ liệu
- [x] 4.4 Thẻ Xếp hạng, hồ sơ công khai, bật tắt tham gia; kiểm với hai tài khoản trên server cục bộ và trạng thái khách, đang tải, mất mạng
- [x] 4.5 Chọn môn và tiến độ hôm nay trong bảng Pomodoro; ảnh chụp không đè lên cụm khác ở 960×600

## 5. Kiểm chứng

- [x] 5.1 Bản client đã phát hành trước đó vào phòng, chat và chạy đồng hồ được với server mới
- [x] 5.2 Cập nhật `CLAUDE.md` và README về dữ liệu học, webcam và quyền riêng tư; đọc lại khớp với mã
- [x] 5.3 Chạy đủ mục "Lệnh" trong `CLAUDE.md`: import, boot thử không có SCRIPT ERROR, `npm test`, dựng lại đồ thị, `openspec validate --all --strict`

## 6. Webcam trên máy thật

- [ ] 6.1 Trên máy Mac thật: hộp hỏi quyền, nhận mặt, đèn webcam tắt khi tạm dừng, và quyền còn hay mất sau khi cập nhật
- [ ] 6.2 Trên máy Windows thật: nạp thư viện đọc webcam từ trong `.exe`, nhận khung hình, vẫn chạy sau khi tự cập nhật
- [ ] 6.3 Chỉnh ngưỡng nhận mặt với ít nhất 5 người, có kính, khẩu trang, ánh sáng yếu, cúi viết bài
