# item-placement Specification

## Purpose
Quy định cách đặt đồ lên sàn, tường và mặt bàn trong phòng isometric, cùng va chạm giữa đồ vật và nhân vật.

## Requirements

### Requirement: Đặt đồ trên sàn theo lưới nửa ô
Hệ thống SHALL bám đồ sàn vào bước 0.5 ô và SHALL từ chối vị trí ra ngoài sàn hoặc chồng lên đồ sàn không `walkable`.

#### Scenario: Chồng một phần
- **WHEN** footprint của món đồ đè lên ít nhất một nửa-ô đã bị đồ khác chiếm
- **THEN** vị trí không hợp lệ và không đặt được

#### Scenario: Thảm
- **WHEN** món đồ có `walkable` là true và nằm trọn trên sàn
- **THEN** được phép đặt chồng lên đồ khác

### Requirement: Đặt đồ lên mặt bàn
Hệ thống SHALL gắn đồ `surface` vào món `isSurface` dưới con trỏ, bám bước 0.25 ô; nếu không có mặt bàn thì đặt xuống sàn.

#### Scenario: Di chuyển bàn
- **WHEN** món đồ cha được dời đi
- **THEN** mọi đồ có `parentSurfaceUid` trỏ tới nó dời theo cùng khoảng cách

#### Scenario: Xóa bàn
- **WHEN** món đồ cha bị xóa
- **THEN** đồ đặt trên nó cũng bị xóa

### Requirement: Treo đồ lên tường
Hệ thống SHALL chỉ cho treo đồ tường khi mọi ô trong bề ngang của nó đều có tường liền kề, ở một trong ba tầng.

#### Scenario: Thiếu ô tường
- **WHEN** đồ rộng 2 ô nhưng chỉ có 1 ô tường
- **THEN** vị trí không hợp lệ

### Requirement: Va chạm khi di chuyển
Nhân vật SHALL không đi xuyên đồ sàn, trừ đồ `walkable` và đồ có `seatSlots`, và SHALL trượt dọc cạnh khi bị chặn một trục.

#### Scenario: Đi chéo vào bàn
- **WHEN** người chơi dùng phím đi chéo vào một cạnh bàn
- **THEN** nhân vật trượt theo trục còn trống

### Requirement: Cửa gắn vào tường
Hệ thống SHALL luôn đưa đồ `wallDoor` về ô sát tường gần nhất còn trống và SHALL vẽ cửa áp vào tường đó.

#### Scenario: Đặt cửa giữa phòng
- **WHEN** người chơi rê cửa ở giữa phòng
- **THEN** cửa bám vào ô sát tường gần nhất

#### Scenario: Phòng lưu từ bản cũ
- **WHEN** cửa đã lưu ở ô không giáp tường
- **THEN** cửa hiện ở ô sát tường gần nhất còn trống

### Requirement: Bề ngang của nhân vật
Nhân vật SHALL không vào được khe hẹp hơn thân mình.

#### Scenario: Khe giữa bàn và tường
- **WHEN** khe hẹp hơn bề ngang nhân vật
- **THEN** nhân vật dừng lại ở ngoài khe

### Requirement: Tìm đường khi bấm chuột
Khi người chơi bấm vào một chỗ đứng được, nhân vật SHALL đi vòng qua đồ vật và qua cầu thang để tới đó nếu có đường.

#### Scenario: Có bàn chắn giữa
- **WHEN** đường thẳng tới chỗ bấm bị bàn chắn
- **THEN** nhân vật đi vòng qua bàn
