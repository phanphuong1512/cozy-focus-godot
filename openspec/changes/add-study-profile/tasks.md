# Tasks

## 1. Thử webcam trên máy thật

- [ ] 1.1 Làm bản thử Windows gói DLL trong `.exe`, chép ra `user://` rồi nạp; kiểm trên máy Windows thật thấy được khung hình, kể cả sau khi tự cập nhật từ bản cũ
- [ ] 1.2 Thêm quyền Camera vào preset macOS và kiểm `set_name.sh` giữ quyền sau khi ký lại; trên máy Mac thật thấy hộp hỏi quyền và khung hình, ghi lại có bị hỏi lại sau khi cập nhật không
- [ ] 1.3 Ghi kết quả vào design.md; nếu 1.1 hỏng thì chuyển sang phương án hai và cập nhật các task nhóm 4

## 2. Server

- [ ] 2.1 Thêm hai bảng và các truy vấn vào `store.js`, chuyển `openMemory` sang PGlite; test phiên trùng, chồng giờ, streak, hạng bằng nhau
- [ ] 2.2 Thêm kiểm tra phiên và hồ sơ vào `validate.js`; test dữ liệu rác, phiên tương lai, quá 2 giờ, quá 30 ngày
- [ ] 2.3 Viết `study.js` với các API `/api/me*`, giới hạn tần suất và thân yêu cầu; test thiếu token, token giả, gửi lại, xóa dữ liệu
- [ ] 2.4 Viết API xếp hạng và hồ sơ công khai; test mốc thứ Hai giờ Việt Nam, người chưa tham gia, hạng ngoài tốp 50, và không phản hồi nào chứa uid, email hay môn học
- [ ] 2.5 Gắn `profileId` khi vào phòng; test client không tự gửi được và toàn bộ test cũ vẫn qua

## 3. Lịch sử học trên client

- [ ] 3.1 Tạo autoload `StudyStore`: mở, đóng, cắt phiên lúc nửa đêm, lưu mỗi 60 giây; script kiểm headless cho từng scenario của `study-tracking`
- [ ] 3.2 Nối vào mọi chỗ đổi đồng hồ trong `game_store.gd`, đổi `completed_pomodoros` sang số hôm nay; script kiểm trường hợp người khác đặt lại đồng hồ chung
- [ ] 3.3 Đồng bộ: hàng chờ, gửi lại, đổi tài khoản, gộp lịch sử khách; kiểm với server chạy cục bộ, có tắt server giữa chừng
- [ ] 3.4 Tính streak, mục tiêu, cấp độ, huy hiệu và số liệu theo kỳ; script kiểm so với bộ dữ liệu tính tay và so streak với server

## 4. Xác nhận có mặt

- [ ] 4.1 Đưa bộ nhận mặt pico vào `scripts/face_finder.gd`, chạy luồng phụ, ghi giấy phép; script kiểm ảnh có mặt, ảnh trống và thời gian quét dưới 100 ms
- [ ] 4.2 Viết hàm trạng thái có mặt và điểm danh; script kiểm mọi scenario của `focus-presence` bằng thời gian giả
- [ ] 4.3 Lớp đọc webcam cho macOS, Windows: liệt kê, mở, tắt, mất kết nối, bị từ chối; kiểm đèn webcam tắt khi tạm dừng, nghỉ và thoát
- [ ] 4.4 Hộp xin phép, dấu đang mở webcam, thông báo vắng mặt, nút "Vẫn ở đây", câu điểm danh ở cả chế độ mini; kiểm bằng ảnh chụp
- [ ] 4.5 Chỉnh ngưỡng với ít nhất 5 người, có kính, khẩu trang, ánh sáng yếu, cúi viết bài; ghi tỉ lệ nhận đúng vào design.md

## 5. Giao diện

- [ ] 5.1 Thêm icon vào `tools/build_icons.py` và dựng lại; kiểm icon hiện nét ở 16 và 24 px
- [ ] 5.2 Bảng Học tập và thẻ Hồ sơ, lối vào từ sảnh và phòng; ảnh chụp ở 960×600, 1280×800, 1920×1080
- [ ] 5.3 Thẻ Thống kê với bốn biểu đồ và chú thích khi rê chuột; ảnh chụp khi rỗng, một ngày và một năm dữ liệu
- [ ] 5.4 Thẻ Xếp hạng, hồ sơ công khai, bật tắt tham gia; kiểm với hai tài khoản trên server cục bộ và trạng thái khách, đang tải, mất mạng
- [ ] 5.5 Chọn môn và tiến độ hôm nay trong bảng Pomodoro; ảnh chụp không đè lên cụm khác ở 960×600

## 6. Kiểm chứng

- [ ] 6.1 Bản client đã phát hành trước đó vào phòng, chat và chạy đồng hồ được với server mới
- [ ] 6.2 Cập nhật `CLAUDE.md` và README về dữ liệu học, webcam và quyền riêng tư; đọc lại khớp với mã
- [ ] 6.3 Chạy đủ mục "Lệnh" trong `CLAUDE.md`: import, boot thử không có SCRIPT ERROR, `npm test`, dựng lại đồ thị, `openspec validate --all --strict`
