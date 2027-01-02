# avatar Specification

## Purpose

Dáng, màu và cách vẽ nhân vật người chơi, do `scripts/avatar_renderer.gd` và `scripts/isometric_room.gd` đảm nhiệm.

## Requirements

### Requirement: Ngồi trên đồ vật
Người đang ngồi SHALL được vẽ phía trước món đồ mình ngồi.

#### Scenario: Hai người cùng ngồi sofa
- **WHEN** cả hai chỗ của sofa có người
- **THEN** cả hai đều thấy rõ, không ai bị lưng ghế che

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

### Requirement: Dáng ngồi khớp với ghế
Mọi chỗ ngồi SHALL có mặt ngồi cao bằng nhau, và mọi bàn kê ghế SHALL có mặt bàn cao bằng nhau. Người ngồi SHALL chạm mặt ghế và chân gần chạm sàn ở mọi loại ghế và cả hai chiều lật. Khi học, hai tay SHALL gõ luân phiên còn hông và ghế đứng yên; hình SHALL không bị kéo giãn.

#### Scenario: Ngồi học ở bàn
- **WHEN** nhân vật ngồi vào ghế bàn
- **THEN** tay nhấc lên hạ xuống từng bên, thân nhấp nhô nhẹ theo nhịp thở

#### Scenario: Đổi loại bàn
- **WHEN** nhân vật chuyển từ bàn học sang bàn tròn hay bàn họp
- **THEN** hai tay vẫn nằm đúng trên mặt bàn
