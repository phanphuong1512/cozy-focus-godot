## REMOVED Requirements

### Requirement: Văn phòng startup

**Reason**: văn phòng không còn chia khu bằng tường ngăn.
**Migration**: xem "Văn phòng startup là một căn phòng chung".

## ADDED Requirements

### Requirement: Văn phòng startup là một căn phòng chung
Phòng `STARTUP-OFFICE` SHALL luôn dùng layout văn phòng startup: một căn phòng phẳng không chia khu, có một bàn lớn chung ở giữa, với vật liệu riêng (tường bê tông, nhà gạch phía sau). Căn phòng SHALL trông là một phần của tòa nhà, sau cửa ra vào là buồng thang. Đồ đạc SHALL cùng một phong cách và không dùng đồ gỗ cổ của thư viện. Nhân vật SHALL không ra khỏi mặt sàn của phòng, và mọi chỗ ngồi SHALL đi bộ tới được từ điểm vào.

#### Scenario: Vào văn phòng từ sảnh
- **WHEN** người chơi bấm hàng Văn phòng startup
- **THEN** họ đứng trong phòng, gần cửa, và không thấy người đang ở thư viện

#### Scenario: Ngồi vào bàn chung
- **WHEN** người chơi bấm vào một ghế trống ở bàn lớn
- **THEN** nhân vật đi vòng qua đồ đạc tới ghế đó và ngồi xuống
