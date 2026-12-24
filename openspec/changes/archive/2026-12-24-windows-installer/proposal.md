## Why

Trên Windows, file tải về chính là game: bấm vào là chạy ngay, không chọn được thư mục, không có lối tắt để mở lần sau.

## What Changes

- Mỗi bản phát hành có thêm bộ cài `_windows_setup.exe`: chọn thư mục, tạo lối tắt, gỡ được trong Settings. Đây là file tải chính.
- File chạy thẳng `_windows_x64.exe` giữ nguyên cho chức năng tự cập nhật.

## Capabilities

### New Capabilities

### Modified Capabilities
- `app-update`: thêm yêu cầu về bộ cài Windows

## Impact

`.github/windows/`, `release.yml`, `publish_release.py`, README. Code game không đổi.
