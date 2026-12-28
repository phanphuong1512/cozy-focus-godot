# Tasks

## 1. Đo trên máy thật trước

- [x] 1.1 Thêm preset "Web" và trang vỏ có nhịp ngầm; xuất được và vào phòng trong Chromium với server cục bộ
- [ ] 1.2 Đưa chủ dự án bản thử; đo khung hình, âm thanh, gõ tiếng Việt và ẩn tab 10 phút trên Chrome, Safari hoặc Firefox máy thật. Dưới 30 khung/giây hoặc không gõ được tiếng Việt thì dừng để bàn lại

## 2. Đồng hồ theo giờ thật

- [x] 2.1 `tick_pomodoro` bù số giây thật đã qua; script kiểm khung hình thấp, máy ngủ qua lúc hết phiên, đồng hồ chung
- [x] 2.2 `StudyStore` nhận số giây bị dồn, bỏ khoảng trên 60 giây; thêm ca vào `tools/check_study.gd`, các ca cũ vẫn qua

## 3. Bản web

- [x] 3.1 Ẩn các nút không dùng được, thêm nút tải bản cài và ghi chú giờ học trong trình duyệt; ảnh chụp ở 1280×800 và 960×600
- [x] 3.2 Trang vỏ: tiến độ tải, nút tải bản cài, báo khi thiếu WebGL 2 hoặc trên điện thoại; kiểm bằng Playwright
- [x] 3.3 Lưu dữ liệu qua lần tải lại trang; kiểm nhân vật và giờ học còn
- [x] 3.4 CORS trong `server/app.js` cho `WEB_ORIGIN`; test địa chỉ đúng, địa chỉ lạ, `OPTIONS`
- [x] 3.5 Ẩn tab 60 giây bằng Playwright: kết nối còn, đồng hồ lệch không quá 2 giây, người khác vẫn thấy

- [x] 3.6 Đăng nhập bằng cửa sổ của Google; test server, và Playwright với thư viện Google giả: thành công, đóng cửa sổ, thư viện bị chặn

## 4. Phát hành

- [x] 4.1 `web.yml` dựng và đăng lên GitHub Pages, tôn trọng `[skip release]`, tên file theo phiên bản để không trộn cache
- [x] 4.2 Chủ dự án bật Pages (Settings, Pages, GitHub Actions); mở link thật và vào phòng được
- [x] 4.4 Chủ dự án thêm `https://phanphuong1512.github.io` vào Authorized JavaScript origins; đăng nhập thật trên trang
- [x] 4.3 Thêm link chơi thử vào README, thêm mục bản web vào `CLAUDE.md`

## 5. Kiểm chứng

- [ ] 5.1 Chạy đủ mục "Lệnh" trong `CLAUDE.md`, và bản cài đã phát hành vẫn vào phòng được với server mới
