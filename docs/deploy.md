# Tự chạy máy chủ

Server cần chạy liên tục và giữ kết nối WebSocket, chỉ một bản chạy duy nhất.

## Render + Neon (miễn phí)
1. Tạo project Postgres ở [Neon](https://neon.com), vùng Singapore, chép connection string.
2. Mở [Render với Blueprint của repo này](https://render.com/deploy?repo=https://github.com/phanphuong1512/cozy-focus-godot), dán connection string vào `DATABASE_URL`. `SESSION_SECRET` được tạo tự động.
3. Trong Google Cloud Console, thêm `http://127.0.0.1:38417/` và `https://<tên miền>/auth/google/callback` vào Authorized redirect URIs của OAuth client. Game nhận kết quả đăng nhập ở địa chỉ đầu; địa chỉ sau chỉ dùng khi cổng đó đang bận và cho các bản game cũ.
4. Đổi `SERVER_URL` trong `scripts/game_data.gd` sang tên miền mới rồi phát hành client.

Neon được khai báo ở `server/neon.ts`. Máy mới: trong `server/` chạy `neon login`, `neon link`, rồi `neon env pull` để có `.env.local` (không commit). `npm run start:neon` chạy server local trên **chính database thật**; `npm start` vẫn chỉ giữ phòng trong bộ nhớ.

Gói free của Render ngủ sau 15 phút không có ai kết nối, lần vào kế tiếp chờ khoảng một phút. Đừng dùng Postgres free của Render vì nó hết hạn sau 30 ngày.

## Railway
1. Service trỏ tới repo này, nhánh `main`, **Root Directory** là `/server`, file cấu hình là `/server/railway.json`, watch path là `/server/**`.
2. Biến môi trường: `DATABASE_URL` (giữ Postgres đang dùng thì phòng cũ còn nguyên) và `SESSION_SECRET` (chuỗi ngẫu nhiên từ 32 ký tự, tạo bằng `openssl rand -hex 32`). `GOOGLE_CLIENT_ID` là tùy chọn.
3. Giữ nguyên tên miền, vì app đã cài và cấu hình Google OAuth đều trỏ tới đó. Chỉ chạy một replica.
