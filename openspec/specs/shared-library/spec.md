# shared-library Specification

## Purpose

Phòng chung là một thư viện nhiều độ cao dùng chung cho mọi người, cùng cách vẽ, đi lại và camera của phòng có nhiều độ cao.

## Requirements

### Requirement: Phòng nhiều độ cao
Hệ thống SHALL vẽ sàn, đồ và nhân vật theo độ cao của khu trong `zones`, và khu ở phía trước SHALL che khu ở phía sau. Phòng không có `zones` SHALL phẳng như trước.

#### Scenario: Đi lên cầu thang
- **WHEN** nhân vật đi dọc cầu thang
- **THEN** nhân vật lên cao dần và tới đúng độ cao của khu phía trên

#### Scenario: Đi ra mép
- **WHEN** nhân vật đi tới mép có chênh lệch độ cao mà không có cầu thang
- **THEN** nhân vật dừng lại ở mép

### Requirement: Phòng chung là thư viện
Phòng `GENERAL` SHALL luôn dùng layout thư viện, và mọi khu SHALL đi bộ tới được từ điểm vào.

#### Scenario: Vào phòng chung
- **WHEN** người chơi vào phòng chung từ một phòng khác
- **THEN** họ đứng ở sảnh vào

### Requirement: Camera trong phòng lớn
Trong phòng có `zones`, camera SHALL đi theo nhân vật, và SHALL dừng đi theo khi người chơi tự kéo cho tới khi nhân vật đi tiếp.

#### Scenario: Kéo xem chỗ khác
- **WHEN** người chơi kéo phòng rồi đứng yên
- **THEN** camera ở nguyên chỗ vừa kéo tới

### Requirement: Văn phòng startup
Phòng `STARTUP-OFFICE` SHALL luôn dùng layout văn phòng startup với vật liệu riêng (mặt kính, lan can kính, thành phố phía sau), và mọi chỗ ngồi SHALL đi bộ tới được từ điểm vào.

#### Scenario: Vào văn phòng từ sảnh
- **WHEN** người chơi bấm thẻ Văn phòng startup
- **THEN** họ đứng ở sảnh lễ tân và không thấy người đang ở thư viện
