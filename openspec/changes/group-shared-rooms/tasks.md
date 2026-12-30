# Tasks

## 1. Dữ liệu phòng

- [ ] 1.1 Thêm `art` và `about` cho hai mục của `SHARED_ROOMS` trong `scripts/game_data.gd`

## 2. Sảnh

- [ ] 2.1 Dựng bảng "Phòng chung" từ `SHARED_ROOMS`, thay `_shared_card` bằng hàm dựng một hàng (tranh, tên, số người, giới thiệu, nút; bấm cả hàng để vào)
- [ ] 2.2 Đặt "Phòng của tôi" thành bảng bên phải, cao bằng bảng phòng chung
- [ ] 2.3 Hiện tổng số người ở đầu bảng trong `_refresh_lobby`, ẩn khi chưa có số liệu hoặc bằng 0
- [ ] 2.4 Ẩn câu giới thiệu khi hàng thấp hơn 100 đơn vị

## 3. Tài liệu

- [ ] 3.1 Ghi vào `CLAUDE.md` các chỗ cần khai khi thêm phòng chung và thứ tự phát hành (server trước)

## 4. Kiểm chứng

- [ ] 4.1 Chụp sảnh với 2 phòng và với 5 phòng (thêm mục giả lúc chụp) ở 1280x720, 1920x1080, 960x600; soát chữ, tranh, nút
- [ ] 4.2 Bấm thật vào hàng và vào nút của từng phòng, kiểm tra vào đúng phòng; thử cả khi server tắt
- [ ] 4.3 Chạy các lệnh trong mục "Lệnh" của `CLAUDE.md`: import, boot thử không có SCRIPT ERROR, `openspec validate --all --strict`, `npm test`
