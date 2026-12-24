## REMOVED Requirements

### Requirement: Dáng và màu nhân vật
**Reason**: thay bằng nhân vật tự phối từng món.
**Migration**: nhân vật cũ được đổi sang bộ gần giống nhất.

## ADDED Requirements

### Requirement: Nhân vật tự phối
Mọi người chơi SHALL dùng chung một thân và một cỡ đầu, và SHALL chọn riêng được da, tóc, mắt, miệng, kính, áo, quần, giày cùng màu của chúng. Mọi tư thế SHALL dùng cùng các món đã chọn.

#### Scenario: Đổi một món
- **WHEN** người chơi chọn kiểu tóc khác
- **THEN** chỉ tóc thay đổi, các món còn lại giữ nguyên ở mọi tư thế

#### Scenario: Món không có trong game
- **WHEN** dữ liệu nhận về có món lạ hoặc mã màu hỏng
- **THEN** món đó được thay bằng mặc định và nhân vật vẫn vẽ được

### Requirement: Tương thích nhân vật cũ
Game SHALL đổi nhân vật của bản cũ sang bộ gần giống nhất và giữ màu đã chọn, và SHALL gửi kèm nhân vật `base` để bản cũ vẽ được.

#### Scenario: Người chơi còn dùng bản cũ
- **WHEN** nhận trang phục `c1` tới `c12`, hoặc `custom` không có `v` là "2"
- **THEN** nhân vật được vẽ bằng bộ gần giống nhất
