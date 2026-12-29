## MODIFIED Requirements

### Requirement: Văn phòng startup
Phòng `STARTUP-OFFICE` SHALL luôn dùng layout văn phòng startup trên một mặt sàn cùng độ cao, với vật liệu riêng (mặt kính, thành phố phía sau). Các khu SHALL ngăn nhau bằng tường có lối đi, nhân vật SHALL không đi xuyên qua tường ngăn, và mọi chỗ ngồi SHALL đi bộ tới được từ điểm vào.

#### Scenario: Vào văn phòng từ sảnh
- **WHEN** người chơi bấm thẻ Văn phòng startup
- **THEN** họ đứng ở sảnh lễ tân và không thấy người đang ở thư viện

#### Scenario: Sang khu bên kia tường
- **WHEN** người chơi bấm vào một chỗ ở bên kia tường ngăn
- **THEN** nhân vật đi vòng qua lối đi gần đó, không xuyên qua tường

## ADDED Requirements

### Requirement: Nhìn xuyên vật che nhân vật
Khi tường ngăn hay món đồ đứng trước và che nhân vật của người chơi, hệ thống SHALL làm mờ dần đúng phần quanh nhân vật, và SHALL hiện lại dần khi vật đó không còn che. Trong chế độ trang trí SHALL không làm mờ.

#### Scenario: Đi ra sau tường
- **WHEN** nhân vật của người chơi đi ra sau một bức tường ngăn
- **THEN** phần tường quanh nhân vật mờ dần, phần còn lại giữ nguyên

#### Scenario: Đi khỏi tường
- **WHEN** nhân vật đi khỏi chỗ bị che
- **THEN** bức tường hiện lại dần như cũ
