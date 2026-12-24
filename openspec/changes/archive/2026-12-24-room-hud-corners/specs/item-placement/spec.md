## MODIFIED Requirements
### Requirement: Cửa gắn vào tường
Hệ thống SHALL luôn đưa đồ `wallDoor` về ô sát tường gần nhất còn trống và SHALL vẽ cửa áp vào tường đó.

#### Scenario: Đặt cửa giữa phòng
- **WHEN** người chơi rê cửa ở giữa phòng
- **THEN** cửa bám vào ô sát tường gần nhất

#### Scenario: Phòng lưu từ bản cũ
- **WHEN** cửa đã lưu ở ô không giáp tường
- **THEN** cửa hiện ở ô sát tường gần nhất còn trống
