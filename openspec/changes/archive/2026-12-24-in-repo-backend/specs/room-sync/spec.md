## ADDED Requirements

### Requirement: Bị mời ra khỏi phòng
Client SHALL về sảnh và không tự vào lại phòng khi bị mời ra.

#### Scenario: Chủ phòng mời ra
- **WHEN** client nhận `room:kicked`
- **THEN** màn hình chuyển về sảnh và hiện lý do
