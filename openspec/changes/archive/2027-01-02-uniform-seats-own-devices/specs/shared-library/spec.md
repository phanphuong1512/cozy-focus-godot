## ADDED Requirements

### Requirement: Tự chọn món bày ra bàn
Layout mẫu SHALL không bày sẵn laptop, tablet hay sách trước chỗ ngồi, trừ dãy bàn kỹ sư ở `BIG-CORP` có sẵn máy tính. Người chơi ngồi vào bàn trống SHALL lấy ra món mình đã chọn trong ba món laptop, tablet, sách, và SHALL đổi được món khi đang ngồi. Game SHALL nhớ lựa chọn trên máy đó và người khác trong phòng SHALL thấy đúng món.

#### Scenario: Ngồi vào bàn trống
- **WHEN** người chơi ngồi vào bàn không có sẵn máy
- **THEN** sau khi ngồi yên một lát, món đã chọn mới hiện ra trước mặt, và nút chọn Laptop, Tablet, Sách hiện phía trên thanh công cụ

#### Scenario: Đứng dậy
- **WHEN** người chơi rời ghế
- **THEN** món đó được cất, mặt bàn trống lại và nút chọn ẩn đi

#### Scenario: Bàn có sẵn máy tính
- **WHEN** người chơi ngồi vào bàn kỹ sư ở `BIG-CORP`
- **THEN** họ gõ trên máy tính có sẵn, và chỉ chọn giữa Máy tính và Sách

#### Scenario: Bàn nhỏ đã có người bày máy
- **WHEN** người đối diện đã bày máy trên bàn chỉ đủ chỗ cho một máy
- **THEN** người ngồi sau đọc sách, không có hai máy chồng lên nhau

## MODIFIED Requirements

### Requirement: Dáng ngồi khớp với món trước mặt
Người ngồi SHALL chỉ gõ phím khi ngay trước ghế có máy quay về phía họ, dù là máy có sẵn hay máy tự bày. Trường hợp còn lại họ SHALL đọc sách hoặc cầm cốc. Trong layout mẫu, máy SHALL quay màn hình về người ngồi và ghế SHALL sát bàn. Máy SHALL nằm trọn trên mặt bàn. Người ngồi quay lưng về phía người chơi SHALL theo góc isometric như đồ đạc: thân che bớt đùi, mặt ghế che cẳng chân.

#### Scenario: Có laptop trước mặt
- **WHEN** trước mặt người chơi đang ngồi có máy quay về phía mình
- **THEN** ghế trượt sát bàn, hai bàn tay nhân vật nằm trên máy đó và nhân vật gõ

#### Scenario: Đứng dậy
- **WHEN** người chơi rời ghế đã trượt vào bàn
- **THEN** ghế trở về chỗ cũ

#### Scenario: Bàn trống
- **WHEN** người chơi vừa ngồi vào bàn trống, máy chưa lấy ra xong, hoặc trên bàn chỉ có máy quay về người đối diện
- **THEN** nhân vật chưa gõ vào máy của người khác

#### Scenario: Đọc sách ở bàn
- **WHEN** người chơi ngồi vào bàn và chọn sách
- **THEN** hai tay giữ hai mép sách, ghế trượt sát bàn để sách tựa vào mép bàn, không gõ

#### Scenario: Hai người ngồi đối diện
- **WHEN** hai người cùng chọn laptop và ngồi đối diện nhau ở bàn học của thư viện
- **THEN** mỗi người có một laptop riêng trước mặt, hai máy không chồng lên nhau
