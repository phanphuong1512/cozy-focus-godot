## ADDED Requirements

### Requirement: Nhiều phòng chung
Mỗi phòng chung SHALL luôn lấy từ mẫu của nó, không sửa và không lưu được. `/api/room-details` SHALL trả số người của từng phòng chung và SHALL giữ khóa `GENERAL` cho client cũ.

#### Scenario: Hỏi số người
- **WHEN** sảnh gọi `/api/room-details`
- **THEN** câu trả lời có số người của cả thư viện và văn phòng startup
