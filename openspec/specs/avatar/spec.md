# avatar Specification

## Purpose

Dáng, màu và cách vẽ nhân vật người chơi, do `scripts/avatar_renderer.gd` và `scripts/isometric_room.gd` đảm nhiệm.

## Requirements

### Requirement: Dáng và màu nhân vật
Người chơi SHALL chọn được một trong 12 nhân vật và đổi riêng màu tóc, da, áo, quần. Mọi tư thế SHALL dùng cùng màu đã chọn.

#### Scenario: Không đổi màu nào
- **WHEN** người chơi lưu với mọi màu là "Gốc"
- **THEN** trang phục được lưu là chính nhân vật đó, không phải `custom`

#### Scenario: Avatar lưu từ bản cũ
- **WHEN** avatar tự tạo không có khóa `base`
- **THEN** game chọn nhân vật gần nhất theo kiểu tóc đã lưu

### Requirement: Ngồi trên đồ vật
Người đang ngồi SHALL được vẽ phía trước món đồ mình ngồi.

#### Scenario: Hai người cùng ngồi sofa
- **WHEN** cả hai chỗ của sofa có người
- **THEN** cả hai đều thấy rõ, không ai bị lưng ghế che
