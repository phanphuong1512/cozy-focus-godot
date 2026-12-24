# audio Specification

## Purpose

Nhạc nền, âm nền và hiệu ứng của game, do `scripts/sound_engine.gd` phát.

## Requirements

### Requirement: Danh sách nhạc
Game SHALL phát lần lượt các bài nhạc nền, bắt đầu từ một bài ngẫu nhiên.

#### Scenario: Hết bài
- **WHEN** một bài kết thúc
- **THEN** bài kế tiếp bắt đầu sau khoảng 14 giây yên lặng

### Requirement: Hiệu ứng theo hành động
Game SHALL dùng tiếng riêng cho từng loại hành động và SHALL chỉ báo tin nhắn, người vào, người rời của người chơi khác.

#### Scenario: Có người nhắn tin
- **WHEN** người khác gửi tin nhắn
- **THEN** game phát tiếng báo tin nhắn

### Requirement: Bộ trộn
Mỗi kênh, gồm cả hiệu ứng, SHALL có âm lượng riêng được lưu lại, và tắt tiếng SHALL tắt mọi kênh.

#### Scenario: File cài đặt cũ
- **WHEN** file cài đặt chưa có kênh hiệu ứng
- **THEN** kênh đó dùng mức mặc định, các kênh khác giữ nguyên
