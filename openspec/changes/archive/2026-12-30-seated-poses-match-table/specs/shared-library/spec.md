## ADDED Requirements

### Requirement: Dáng ngồi khớp với món trước mặt
Người ngồi SHALL chỉ gõ phím khi ngay trước ghế có máy quay về phía họ. Trường hợp còn lại họ SHALL đọc sách hoặc cầm cốc. Trong layout mẫu, máy SHALL quay màn hình về người ngồi và ghế SHALL sát bàn.

#### Scenario: Có laptop trước mặt
- **WHEN** người chơi ngồi ghế có laptop quay về phía mình
- **THEN** nhân vật gõ phím trên laptop đó

#### Scenario: Bàn trống
- **WHEN** người chơi ngồi ghế không có máy trước mặt, hoặc máy quay về người đối diện
- **THEN** nhân vật đọc sách hoặc cầm cốc, không gõ

#### Scenario: Hai người ngồi đối diện
- **WHEN** hai người ngồi đối diện nhau ở bàn học của thư viện
- **THEN** mỗi người có một laptop riêng trước mặt, hai máy không chồng lên nhau
