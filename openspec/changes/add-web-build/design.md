# Design

## Context

Đã xuất mã hiện tại (gồm `add-study-profile`) sang web không luồng và chạy trong Chromium với server cục bộ:

| Đo | Kết quả |
| :--- | :--- |
| Vào phòng chung | Được, hình đúng như bản cài |
| Dung lượng tải (gzip) | 10 MB engine, 13 MB dữ liệu |
| Ẩn tab, bản thường | Mất kết nối sau khoảng 7 giây, đồng hồ đứng |
| Ẩn tab, có nhịp ngầm 250 ms | Kết nối giữ suốt 18 giây thử, đồng hồ trôi chậm khoảng một nửa |
| Trình duyệt hạ còn 1 khung/giây | Kết nối còn, đồng hồ trôi chậm 4 đến 8 lần |
| Gọi `/api/room-details` | Bị chặn vì server chưa có CORS |

Chưa đo được độ mượt thật: máy thử không có card hình, chạy 7 khung/giây bằng phần mềm. Tab ẩn được giả lập bằng cách chặn `requestAnimationFrame`, chưa thử trên Chrome, Safari, Firefox thật.

Server đợi pong khoảng 11 giây (`pingInterval` 5 s, `pingTimeout` 6 s).

## Goals / Non-Goals

**Goals:** mở link là vào được phòng; chuyển tab học bài mà không bị văng; một mã nguồn cho mọi bản.

**Non-Goals:** ngang hàng với bản cài; điện thoại.

## Decisions

**Xuất Godot, không viết lại.** Bản thử đã chạy. Viết lại bằng thư viện khác nghĩa là nuôi hai game.

**Không dùng luồng.** Bản có luồng đòi header COOP/COEP mà GitHub Pages không đặt được. Đổi lại, âm thanh có thể rè khi khung hình tụt; kiểm ở bước đo.

**Nhịp ngầm trong trang vỏ.** Trang HTML bọc `requestAnimationFrame`: khi `document.hidden`, một Web Worker gõ mỗi 250 ms để chạy khung hình đang chờ. Worker không bị hãm như timer thường. Cách khác là tăng `pingTimeout`, nhưng khi đó người rời đi thật vẫn đứng lại trong phòng lâu, ảnh hưởng mọi bản. Trình duyệt vẫn có thể đóng băng tab để tiết kiệm pin; khi đó app nối lại như lúc mất mạng.

**Đồng hồ theo giờ thật.** Godot giới hạn thời gian mỗi khung nên `Timer` 1 giây trôi chậm khi ít khung hình. `tick_pomodoro` đổi sang so với đồng hồ hệ thống và bù đủ số giây đã qua. Bản cài cũng được lợi. Khoảng trống trên 60 giây (máy ngủ, tab bị đóng băng) thì đồng hồ vẫn trôi đúng nhưng `StudyStore` không cộng giờ học, vì không biết người học còn ngồi đó không.

**GitHub Pages.** Repo công khai nên miễn phí, tách khỏi server Render để lưu lượng tải không làm nặng server. Cloudflare Pages giới hạn 25 MB mỗi file, engine 39 MB không vừa.

**Đăng nhập bằng cửa sổ của Google.** Trình duyệt không mở được cổng `127.0.0.1` như bản cài, và trang tự nhận token trên web từng bị Safe Browsing gắn cờ. Thư viện Google Identity Services mở cửa sổ của chính Google rồi trả token cho trang đang chạy, nên không cần trang nhận token và game không tải lại. Token gửi tới `POST /api/auth/google/token`; server kiểm `aud` như luồng cũ rồi trả phiên. Không cần `state` vì token không đi qua địa chỉ trang. Origin của trang phải có trong Authorized JavaScript origins.

**CORS hẹp.** Chỉ trả `Access-Control-Allow-Origin` cho địa chỉ trong biến `WEB_ORIGIN`, có mặc định là trang Pages, và trả lời `OPTIONS`. Không cho phép cookie vì server không dùng.

**Phát hiện web bằng `OS.has_feature("web")`** ở một hàm của `GameStore`, UI hỏi hàm đó.

## Risks / Trade-offs

- [Máy yếu chạy giật] → Đo trên máy thật ở bước 1, trước khi làm phần còn lại. Dưới 30 khung/giây trên laptop thường thì dừng và bàn lại.
- [Gõ tiếng Việt (Unikey, Telex của macOS) lỗi trên canvas] → Kiểm ở bước 1 vì trò chuyện và tên đều cần.
- [Tải lần đầu khoảng 23 MB] → Trang vỏ có thanh tiến độ, tên game và nút tải bản cài trong lúc chờ.
- [Trình duyệt xóa dữ liệu, Safari có thể xóa sau 7 ngày không mở] → Nói rõ trong hồ sơ và mời đăng nhập.
- [Nhiều khách vào phòng chung hơn] → Quyền và giới hạn của khách giữ như hiện nay; theo dõi số người qua `/api/health`.

## Migration Plan

Server có CORS lên trước hoặc cùng lúc. Trang web chỉ xuất hiện khi Pages được bật. Gỡ bằng cách tắt Pages, không ảnh hưởng bản cài.
