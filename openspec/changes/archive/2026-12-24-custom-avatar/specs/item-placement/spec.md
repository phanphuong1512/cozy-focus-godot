## ADDED Requirements

### Requirement: Cửa gắn vào tường
Hệ thống SHALL chỉ cho đặt đồ `wallDoor` ở ô sát tường và SHALL vẽ cửa áp vào tường đó.

#### Scenario: Đặt cửa giữa phòng
- **WHEN** ô được chọn không sát tường
- **THEN** vị trí không hợp lệ và gợi ý nói cửa cần gắn vào ô sát tường

### Requirement: Bề ngang của nhân vật
Nhân vật SHALL không vào được khe hẹp hơn thân mình.

#### Scenario: Khe giữa bàn và tường
- **WHEN** khe hẹp hơn bề ngang nhân vật
- **THEN** nhân vật dừng lại ở ngoài khe
