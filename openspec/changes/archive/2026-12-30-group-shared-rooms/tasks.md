# Tasks

## 1. Dữ liệu phòng

- [x] 1.1 Thêm `art` và `about` cho hai mục của `SHARED_ROOMS` trong `scripts/game_data.gd`

## 2. Sảnh

- [x] 2.1 Dựng bảng "Server chung" từ `SHARED_ROOMS`, lưới thẻ cuộn trong khung cỡ cố định (tranh, tên, số người, nút; bấm cả thẻ để vào)
- [x] 2.2 Đặt "Phòng của tôi" thành bảng bên phải, cao bằng bảng phòng chung
- [x] 2.3 Hiện tổng số người ở đầu bảng trong `_refresh_lobby`, ẩn khi chưa có số liệu hoặc bằng 0
- [x] 2.4 Trên sáu phòng thì có ô tìm không dấu và phòng đông người đứng trước

## 3. Tài liệu

- [x] 3.1 Ghi vào `CLAUDE.md` các chỗ cần khai khi thêm phòng chung và thứ tự phát hành (server trước)

## 4. Kiểm chứng

- [x] 4.1 Chụp sảnh với 2, 3, 5 và 60 phòng (thêm mục giả lúc chụp) ở 1280x720, 1920x1080, 960x600; soát chữ, tranh, nút
- [x] 4.2 Bấm thật vào thẻ và vào nút của từng phòng, kiểm tra vào đúng phòng; thử cả khi server tắt
- [x] 4.3 Chạy các lệnh trong mục "Lệnh" của `CLAUDE.md`: import, boot thử không có SCRIPT ERROR, `openspec validate --all --strict`, `npm test`
