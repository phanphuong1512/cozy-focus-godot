# Design

## Context

- `tick_pomodoro` trong `game_store.gd` là chỗ duy nhất đếm giờ; `completed_pomodoros` chỉ ở trong bộ nhớ. Đồng hồ phòng có thể bị người khác thay bằng `pomodoro:updated`.
- Server có token HMAC theo Google uid (`readToken`). Bảng định tuyến trong `app.js` khớp đúng `METHOD path`. Client chỉ nối WebSocket khi vào phòng, nên sảnh chỉ dùng được HTTP.
- Render gói free ngủ khi vắng và mất khoảng một phút để thức.
- Đã kiểm tra mã nguồn Godot 4.7.2: camera có thật trên macOS và Linux, còn `modules/camera/camera_win.cpp` là khung rỗng.
- Updater Windows chỉ thay một file `.exe`; file DLL đặt cạnh nó sẽ không tới được người dùng đang có app.

## Goals / Non-Goals

**Goals:** đếm giờ đúng khi mất mạng, khi nhiều máy, khi đồng hồ chung bị đổi; không để lộ hình ảnh và danh tính.

**Non-Goals:** chống gian lận tuyệt đối. Client do người dùng nắm giữ nên có thể bị sửa; server chỉ chặn số liệu vô lý.

## Decisions

### 1. Lưu từng phiên, không lưu tổng ngày
Mỗi phiên có `id` ngẫu nhiên do client sinh, nên gửi lại hay gộp nhiều máy đều không cộng đôi. Lưu tổng theo ngày thì gọn hơn nhưng không gộp được hai máy. Trường: `id, day, hour, sec, done, subject, source, endedAt`.

Phiên mở khi Focus bắt đầu chạy và đóng khi hết giờ, đặt lại, đổi chế độ, bị `pomodoro:updated` hoặc `room:init` thay bằng trạng thái khác, đăng xuất hoặc thoát. Tạm dừng không đóng phiên. Qua nửa đêm thì cắt làm hai; đoạn sau nhớ số giây của đoạn trước để xét mốc 80%.

### 2. Autoload riêng `StudyStore`
`game_store.gd` đã 1997 dòng. `scripts/study_store.gd` giữ lịch sử, hàng chờ gửi, hồ sơ, bảng xếp hạng; `GameStore` chỉ gọi vào ở các chỗ đổi đồng hồ và đăng nhập. Luồng một chiều giữ nguyên. Tín hiệu riêng `study_changed`, không phát theo giây. File máy: `user://cozy_study_<khóa>.json`, khóa là `guest` hoặc băm của uid.

### 3. HTTP thay vì event Socket.IO
Dùng được ở sảnh, có phản hồi để biết phiên nào đã nhận. Token gửi ở header `Authorization`.

| API | Việc |
|---|---|
| `POST /api/me/sessions` | nhận tối đa 200 phiên, trả `accepted`, `rejected` |
| `GET /api/me` | hồ sơ và toàn bộ phiên của mình |
| `POST /api/me/profile` | tên, nhân vật, giới thiệu, mục tiêu, bật tham gia |
| `DELETE /api/me` | xóa hồ sơ và phiên |
| `GET /api/leaderboard?board=week\|month\|all\|streak` | 50 người đầu và hạng của mình |
| `GET /api/profile?id=` | thẻ công khai, 404 nếu chưa tham gia |

Giới hạn 60 yêu cầu mỗi phút cho mỗi uid; dữ liệu đi qua `validate.js`. Giới hạn thân yêu cầu của `readJson` thành tham số để nhận 200 phiên. Bảng xếp hạng được nhớ 30 giây, xóa bộ nhớ khi có người tắt tham gia hoặc xóa dữ liệu.

### 4. Hai bảng, tính bằng SQL
`profiles(uid, public_id, is_public, data, created_at)` và `focus_sessions(uid, id, ..., PRIMARY KEY(uid, id))`, tạo bằng `CREATE TABLE IF NOT EXISTS` như bảng `rooms`. Phiên không nạp vào bộ nhớ vì sẽ tăng mãi. Phiên chồng giờ bị loại trong chính câu `INSERT`; các `INSERT` của một uid chạy nối tiếp. Streak tính bằng cách nhóm ngày liên tiếp, bảng streak chỉ lấy chuỗi kết thúc hôm nay hoặc hôm qua.

`openMemory` và test chạy PGlite (Postgres dạng WASM, chỉ ở devDependencies) để một bộ SQL dùng cho mọi nơi. Đã chạy thử: khởi động 1,5 giây; chèn trùng, chồng giờ, streak và hạng ra đúng. Cách khác là viết bản giả bằng JS, nhưng khi đó SQL thật không được test.

### 5. Danh tính công khai
`public_id` ngẫu nhiên. Lúc vào phòng, server tự gắn `profileId` từ token nếu người đó tham gia; client không gửi được trường này. Cấp độ và huy hiệu suy ra từ tổng nên không lưu.

### 6. Nhận mặt bằng pico, viết bằng GDScript
Pico là bộ cây quyết định nhỏ (file 234 KB, giấy phép MIT). Bản dịch thử chạy trên Godot 4.7.2 ở ảnh 160×120:

| Ảnh thử | Kết quả | Thời gian |
|---|---|---|
| Có mặt người | tìm thấy, điểm 9–12 | 25 ms (mặt từ 40 px), 79 ms (từ 24 px) |
| Có mặt, tối còn 1/4 | tìm thấy, điểm 5–11 | 22–78 ms |
| Ảnh trống, ảnh lộn ngược | không báo nhầm | 4–87 ms |

Quét mỗi 3 giây trên luồng phụ nên không giật hình. Mới thử trên một ảnh, nên ngưỡng phải chỉnh lại bằng webcam thật ở nhiều góc và ánh sáng. OpenCV hoặc ONNX chính xác hơn nhưng nặng hàng chục MB và phải dựng riêng cho từng hệ.

Trạng thái có mặt: thấy mặt, hoặc trong 5 phút sau lần thấy cuối còn chuyển động quanh chỗ đó. Quá 60 giây không có dấu hiệu nào thì vắng và trừ lại phần chờ. Phần này là hàm thuần nhận (thời điểm, có mặt, có chuyển động) để kiểm được không cần webcam.

### 7. Đọc webcam
macOS dùng `CameraServer` có sẵn, thêm quyền Camera và câu giải thích vào preset. Windows dùng `godot-cameraserver-extension` (MIT, hỗ trợ Godot 4.7+, Media Foundation), ghim đúng phiên bản và mã băm. DLL được gói trong `.exe` rồi chép ra `user://` và nạp bằng `GDExtensionManager.load_extension` lúc cần, vì updater chỉ thay `.exe`. Tải hay nạp lỗi thì coi như không mở được webcam và chuyển sang điểm danh.

**Bước này là rủi ro lớn nhất và phải thử trên máy thật trước khi làm phần còn lại của webcam.** Nếu không nạp được từ `user://`, phương án hai là bộ cài và updater mang theo DLL.

### 8. Giao diện
Dựng trong `scripts/study_panel.gd`, dùng lại các hàm nút, thẻ và màu của `ui_manager.gd`. Một bảng ba thẻ thay vì ba cửa sổ. Biểu đồ vẽ bằng `_draw`, một màu hổ phách theo độ đậm. Bảng "Nhân vật" cũ giữ nguyên, mở từ hồ sơ. Trong phòng, thêm một ô ở thanh dưới phải và dòng "Hôm nay 50/100 phút" trong bảng Pomodoro. Chế độ mini chỉ có dấu webcam và câu điểm danh.

### 9. Có nên phát hành bản web?
**Chưa nên làm bản chính; có thể làm bản dùng thử sau.** Không phải viết lại bằng Three.js: xuất thử từ mã hiện tại không sửa dòng nào, màn đăng nhập hiện đúng trong Chromium sau 3,3 giây (chạy trên máy cục bộ).

- Tải lần đầu khoảng 23 MB sau nén, chấp nhận được.
- Trình duyệt ngừng `requestAnimationFrame` ở thẻ bị ẩn, mà Godot chạy theo nó. Người học chuyển sang thẻ tài liệu thì đồng hồ, kết nối phòng và kiểm tra webcam dừng theo; server ngắt kết nối sau khoảng 11 giây (`pingInterval` 5 giây, `pingTimeout` 6 giây).
- Xử lý được, chưa thử trên game này: tính đồng hồ theo giờ thật; đưa hẹn giờ, chuông, kết nối phòng và nhận mặt sang JavaScript với Web Worker; Godot chỉ vẽ và lấy lại trạng thái khi thẻ hiện lại. Cái giá là hai bản của phần mạng và đồng hồ phải giữ khớp nhau.
- Chưa đo độ mượt trong phòng, trên Safari hay máy yếu.
- Phải làm lại đăng nhập Google (app đang mở cổng nội bộ), thêm CORS cho API; bỏ cửa sổ mini luôn nổi và tự cập nhật. Webcam cần viết cầu nối JavaScript riêng.

Hướng hợp lý là một trang dùng thử: vào phòng chung với tư cách khách, không tính giờ, có nút tải app. Làm thành thay đổi riêng sau khi bản này ổn định.

## Risks / Trade-offs

- [Webcam Windows không chạy hoặc bị phần mềm diệt virus chặn] → thử trước ở nhóm 1; luôn lùi về điểm danh.
- [App macOS ký tạm nên hệ điều hành có thể hỏi lại quyền Camera sau mỗi bản cập nhật] → kiểm ở nhóm 1; muốn hết hẳn cần tài khoản Apple Developer.
- [Đưa ảnh chụp trước webcam vẫn lừa được] → chấp nhận; không quảng cáo là chống gian lận.
- [Người có webcam rút ra để dùng điểm danh] → chấp nhận; bảng xếp hạng chỉ đánh dấu.
- [Nhận mặt kém hơn với khẩu trang, góc nghiêng, ánh sáng yếu hoặc một số màu da] → thử với nhiều người, có 60 giây chờ và luật chuyển động; có nút "Vẫn ở đây" chuyển phiên đó sang điểm danh.
- [Đồng hồ máy sai làm phiên bị từ chối] → giữ phiên trên máy, báo cần chỉnh giờ.
- [Dữ liệu phiên lớn dần] → khoảng 100 byte mỗi phiên; chỉ mục theo `(uid, day)` và `(day)`.

## Migration Plan

1. Đưa server lên trước; chỉ thêm bảng và API nên bản đã cài không bị ảnh hưởng.
2. Phát hành client. Số phiên cũ không được lưu nên không có gì để chuyển.
3. Lùi lại: hoàn tác commit; hai bảng mới để nguyên không ảnh hưởng server cũ.
