## MODIFIED Requirements

### Requirement: Quyền trang trí
Client SHALL chỉ cho sửa sàn, tường và đồ vật khi người chơi là chủ phòng hoặc phòng bật `allowGuestBuild`, và SHALL không cho ai sửa phòng có `locked`.

#### Scenario: Khách không có quyền
- **WHEN** khách bật chế độ xây trong phòng không cho phép
- **THEN** client từ chối và hiện thông báo

#### Scenario: Bị thu quyền giữa chừng
- **WHEN** layout mới từ máy chủ không còn cho khách xây
- **THEN** client thoát chế độ xây

#### Scenario: Phòng bị khóa
- **WHEN** layout có `locked`
- **THEN** không ai trang trí được, kể cả chủ phòng, và nút trang trí bị ẩn
