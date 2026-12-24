## ADDED Requirements

### Requirement: Phòng khóa trang trí
Server SHALL từ chối mọi thay đổi sàn, tường và đồ ở phòng có `locked`, SHALL gửi lại layout cho người vừa sửa, và SHALL không lưu phòng đó.

#### Scenario: Client cũ đặt đồ ở phòng chung
- **WHEN** một client gửi `room:place_item` trong phòng chung
- **THEN** phòng không đổi và client đó nhận lại layout gốc

### Requirement: Điểm vào phòng
Client SHALL đặt nhân vật ở `spawn` của phòng khi vào phòng. Server SHALL đưa người có vị trí nằm ngoài sàn về `spawn` và bỏ chỗ ngồi không có trong phòng, để người mất mạng rồi nối lại vẫn ở chỗ cũ.

#### Scenario: Mất mạng khi đang ngồi
- **WHEN** người đang ngồi trong phòng chung kết nối lại
- **THEN** họ vẫn ở chỗ ngồi cũ
