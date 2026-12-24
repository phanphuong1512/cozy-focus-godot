# Cozy Focus Room — Godot 4.7 Desktop Client

Phiên bản desktop viết bằng **Godot 4.7.2 (Forward+)** của **Cozy Focus Room: Lo-Fi & Together**, kèm backend multiplayer trong thư mục `server/`.

## Backend
- **Multiplayer & Storage Backend (Railway):** `https://cozy-focus-server-production.up.railway.app` (Socket.IO v4 / Engine.IO v4 qua WebSocket + PostgreSQL)
- **Google OAuth 2.0:** Luồng xác thực qua endpoint `/auth/google/start` của server với cùng `GOOGLE_CLIENT_ID`

## Phát hành tự động (CI/CD & Auto-Updater)
- Mọi commit push lên nhánh `main` (trừ `[skip release]`) tự động chạy workflow [release.yml](.github/workflows/release.yml):
  - Tự tăng phiên bản theo dạng `1.0.<GITHUB_RUN_NUMBER>` (ví dụ `v1.0.1`, `v1.0.2`).
  - Export **macOS** (`.dmg` + `_macos.app.zip`) và **Windows 64-bit** (`.exe`).
  - Tạo tệp `latest.json` và publish lên GitHub Releases.
- Trong game, `GameStore` kiểm tra `releases/latest/download/latest.json` định kỳ mỗi 60 giây, khi khởi động và khi cửa sổ được focus lại; khi có bản mới hơn `config/version`, banner cập nhật sẽ xuất hiện để người dùng tải về với thanh tiến trình và tự cài đặt.

## Phát triển
Mở `project.godot` bằng Godot 4.7.2. Kiến trúc, lệnh kiểm chứng và các điểm dễ sai nằm trong [CLAUDE.md](CLAUDE.md).

Công cụ đi kèm (tùy chọn, dành cho làm việc với Claude Code):
```bash
npm install -g @fission-ai/openspec@2.4.2   # quản lý spec trong openspec/
uv tool install graphifyy==0.9.133          # truy vấn đồ thị code
uv run tools/graphify_gd.py                 # dựng đồ thị vào graphify-out/
```
Plugin [Ponytail](https://github.com/DietrichGebert/ponytail) được khai báo trong `.claude/settings.json`; Claude Code sẽ hỏi cài khi bạn tin cậy thư mục này.

## Deploy backend (Railway)
1. Service trỏ tới repo này, nhánh `main`, **Root Directory** là `/server`, file cấu hình là `/server/railway.json`, watch path là `/server/**`.
2. Biến môi trường: `DATABASE_URL` (giữ Postgres đang dùng thì phòng cũ còn nguyên) và `SESSION_SECRET` (chuỗi ngẫu nhiên từ 32 ký tự, tạo bằng `openssl rand -hex 32`). `GOOGLE_CLIENT_ID` là tùy chọn.
3. Giữ nguyên tên miền, vì app đã cài và cấu hình Google OAuth đều trỏ tới đó. Chỉ chạy một replica.
