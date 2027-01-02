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

### Requirement: Nhìn xuyên vật che nhân vật
Khi tường ngăn hay món đồ đứng trước và che nhân vật của người chơi, hệ thống SHALL làm mờ dần đúng phần quanh nhân vật, và SHALL hiện lại dần khi vật đó không còn che. Trong chế độ trang trí SHALL không làm mờ.

#### Scenario: Đi ra sau tường
- **WHEN** nhân vật của người chơi đi ra sau một bức tường ngăn
- **THEN** phần tường quanh nhân vật mờ dần, phần còn lại giữ nguyên

#### Scenario: Đi khỏi tường
- **WHEN** nhân vật đi khỏi chỗ bị che
- **THEN** bức tường hiện lại dần như cũ

### Requirement: Văn phòng startup là một căn phòng chung
Phòng `STARTUP-OFFICE` SHALL luôn dùng layout văn phòng startup: một căn phòng phẳng không chia khu, có một bàn lớn chung ở giữa, với vật liệu riêng (tường bê tông, nhà gạch phía sau). Căn phòng SHALL trông là một phần của tòa nhà, sau cửa ra vào là buồng thang. Đồ đạc SHALL cùng một phong cách và không dùng đồ gỗ cổ của thư viện. Nhân vật SHALL không ra khỏi mặt sàn của phòng, và mọi chỗ ngồi SHALL đi bộ tới được từ điểm vào.

#### Scenario: Vào văn phòng từ sảnh
- **WHEN** người chơi bấm thẻ Văn phòng startup
- **THEN** họ đứng trong phòng, gần cửa, và không thấy người đang ở thư viện

#### Scenario: Ngồi vào bàn chung
- **WHEN** người chơi bấm vào một ghế trống ở bàn lớn
- **THEN** nhân vật đi vòng qua đồ đạc tới ghế đó và ngồi xuống

### Requirement: Văn phòng tập đoàn là phòng chung thứ ba
Phòng `BIG-CORP` SHALL luôn dùng layout văn phòng tập đoàn: một tầng tháp kính phẳng, chia khu bằng tường ngăn, tách biệt với phòng `STARTUP-OFFICE`. Đồ đạc SHALL không gồm ghế, bàn và cửa gỗ cổ của thư viện. Mọi chỗ ngồi SHALL đi bộ tới được từ điểm vào.

#### Scenario: Vào từ sảnh
- **WHEN** người chơi bấm thẻ Văn phòng tập đoàn
- **THEN** họ đứng ở sảnh lễ tân của phòng đó và không thấy người đang ở văn phòng startup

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
