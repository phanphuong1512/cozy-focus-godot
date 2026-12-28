# Proposal

## Why

App chỉ đếm số phiên đã xong từ lúc mở máy, tắt đi là mất. Người học không thấy mình tiến bộ, không có lý do quay lại mỗi ngày, và không biết bạn cùng phòng học ra sao. Nếu có bảng xếp hạng thì giờ học còn phải đáng tin: bật đồng hồ rồi bỏ đi không được tính.

Tham khảo: *gogh: Focus with Your Avatar* có thống kê giờ tập trung, theo dõi thói quen và thành tựu; *Mini Cozy Room: Lo-Fi* có Pomodoro, đếm xuôi và danh sách việc. Bản này lấy phần thống kê và thành tựu, thêm streak, xếp hạng và xác nhận có mặt.

## What Changes

- Lưu lịch sử học theo từng phiên, kể cả phiên bỏ dở, có nhãn môn học. Khách lưu trên máy; người đăng nhập Google được đồng bộ giữa các máy.
- Chỉ tính giờ khi người học ngồi trước webcam. Ảnh được xử lý ngay trên máy, không lưu, không gửi. Máy không có webcam dùng cách điểm danh ngẫu nhiên.
- Streak theo ngày, mục tiêu phút mỗi ngày.
- Bảng "Học tập" có ba thẻ: Hồ sơ, Thống kê, Xếp hạng. Mở từ sảnh và từ trong phòng.
- Hồ sơ: nhân vật, lời giới thiệu, cấp độ, huy hiệu, tổng giờ, streak hiện tại và dài nhất. Bấm vào người khác trên bảng xếp hạng hoặc trong danh sách phòng để xem hồ sơ công khai.
- Xếp hạng tuần, tháng, mọi lúc và theo streak. Chỉ gồm người đã đăng nhập và tự chọn tham gia.
- Số phiên cạnh quả cà chua đổi từ "từ lúc mở app" sang "hôm nay".

## Capabilities

### New Capabilities
- `study-tracking`: ghi, giữ và đồng bộ lịch sử học; streak và mục tiêu ngày.
- `focus-presence`: xác nhận người học đang ngồi trước máy bằng webcam hoặc điểm danh.
- `study-stats`: tổng hợp và biểu đồ giờ học của chính mình.
- `leaderboard`: xếp hạng giữa những người đã chọn tham gia.
- `study-profile`: hồ sơ cá nhân, cấp độ, huy hiệu, hồ sơ công khai.

### Modified Capabilities
- `pomodoro`: số phiên hoàn thành tính theo ngày, được giữ lại, và chỉ tăng khi người dùng thật sự có mặt trong phiên.

## Impact

- **Giao thức**: có đổi, chỉ thêm. Thêm các API HTTP có xác thực và trường `profileId` tùy chọn trong dữ liệu người chơi. Không đổi event hay trường cũ, bản đã cài chạy bình thường.
- **Server**: hai bảng mới trong Postgres. Thêm `@electric-sql/pglite` vào devDependencies để test chạy SQL thật.
- **Client**: autoload mới cho lịch sử học, module nhận mặt, file giao diện riêng, vài icon mới.
- **Bản cài**: Windows cần thư viện GDExtension đọc webcam vì Godot 4.7.2 chưa làm phần này; macOS cần quyền Camera.

**Ngoài phạm vi**: tiền trong game và mở khóa đồ, kết bạn, đóng băng streak, thống kê việc đã xong, nhận diện danh tính, đo mức chú ý hay hướng mắt, và bản web (đánh giá ở design.md).
