# Bản chơi thử trên trình duyệt

## Why

Muốn thử Deskmates hiện phải tải và cài. Một đường link mở được ngay giúp người mới vào phòng chung trong vài giây rồi mới quyết định cài. Bản thử nghiệm đã xuất từ mã hiện tại và vào được phòng chung trong Chromium, nên không cần viết lại game.

## What Changes

- Thêm bản web xuất từ cùng mã nguồn, tự dựng và đăng lên GitHub Pages khi push `main`.
- Bản web vào với tư cách khách hoặc bằng tài khoản Google, dùng được phòng chung, trò chuyện, Pomodoro, giờ học và bảng xếp hạng, kèm nút tải bản cài.
- Tab bị ẩn vẫn giữ kết nối và đồng hồ vẫn chạy.
- Đồng hồ Pomodoro trên mọi bản tính theo giờ thật thay cho đếm từng nhịp, nên không còn chạy chậm khi máy hoặc trình duyệt giật.
- Ẩn những nút trình duyệt không làm được: ghim cửa sổ, mini, webcam, cập nhật.
- Server cho phép trang web chính thức đọc các API công khai.

Giao thức client-server không đổi: event và payload giữ nguyên, server chỉ thêm header CORS và một API đổi token Google cho bản web. Bản đã cài không bị ảnh hưởng.

**Ngoài phạm vi**: điện thoại và máy tính bảng, chạy ngoại tuyến (PWA), webcam, tên miền riêng. Bản cài vẫn là bản chính.

## Capabilities

### New Capabilities
- `web-client`: bản chơi thử trên trình duyệt, gồm vào phòng, chạy khi tab ẩn, lưu dữ liệu và đường sang bản cài.

### Modified Capabilities
- `pomodoro`: đồng hồ chạy theo giờ thật.
- `study-tracking`: cách tính giờ học khi các nhịp đồng hồ bị dồn. Capability này do `add-study-profile` tạo, phải archive thay đổi đó trước.
- `app-update`: phát hành từ `main` có thêm bản web.

## Impact

- Client: `game_store.gd` (nhịp đồng hồ), `study_store.gd`, `ui_manager.gd` (ẩn nút, nút tải), `main.gd`, `export_presets.cfg`, trang HTML vỏ mới.
- Server: `app.js` thêm CORS cho một địa chỉ. Không đổi database.
- CI: workflow mới `web.yml`, tách khỏi `release.yml` để bản web hỏng không chặn bản cài.
- Chủ repo phải bật GitHub Pages một lần (Settings, Pages, nguồn "GitHub Actions").
