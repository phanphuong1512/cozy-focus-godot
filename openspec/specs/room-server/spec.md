# room-server Specification

## Purpose

Máy chủ nhiều người chơi trong `server/`: quyết định ai là chủ phòng, kiểm tra dữ liệu client gửi, phát thay đổi và lưu phòng.

## Requirements

### Requirement: Không lộ thông tin nhận dạng
Server SHALL không gửi khóa chủ phòng hoặc uid của một người cho người chơi khác, và SHALL không công khai mã phòng hay danh sách người chơi qua HTTP.

#### Scenario: Khách nhận layout
- **WHEN** khách nhận layout của phòng
- **THEN** `hostId` rỗng và không có thông tin chủ sở hữu

### Requirement: Chủ phòng cá nhân
Server SHALL giữ quyền chủ phòng cá nhân cho chủ sở hữu kể cả khi họ vắng mặt, và SHALL chấp nhận tài khoản Google đã xác thực từ bất kỳ máy nào.

#### Scenario: Khách vào khi chủ vắng mặt
- **WHEN** khách vào phòng cá nhân lúc chủ không ở đó
- **THEN** khách không thành chủ phòng

#### Scenario: Chủ dùng máy khác
- **WHEN** chủ đã đăng nhập vào phòng của mình từ một máy mới
- **THEN** họ là chủ phòng

### Requirement: Chủ phòng chung
Server SHALL chuyển quyền chủ phòng chung cho người còn lại khi chủ phòng rời đi.

#### Scenario: Chủ phòng rời đi
- **WHEN** chủ phòng rời phòng chung còn người khác
- **THEN** một người còn lại thành chủ phòng

### Requirement: Mời ra khỏi phòng
Server SHALL chỉ cho chủ phòng mời người khác ra, và SHALL chặn người đó vào lại trong 10 phút.

#### Scenario: Vào lại ngay
- **WHEN** người vừa bị mời ra gửi yêu cầu vào lại
- **THEN** server từ chối

### Requirement: Một tài khoản một nhân vật
Server SHALL chỉ giữ một nhân vật cho mỗi tài khoản trên mọi phòng (khách tính theo máy). Lần vào mới nhất SHALL thay lần cũ, và nơi cũ về sảnh kèm lý do. Client tự nối lại sau khi rớt mạng SHALL không giành chỗ của máy khác đang dùng.

#### Scenario: Mở thêm bản web
- **WHEN** người đang ở trong phòng trên máy tính vào phòng bằng bản web cùng tài khoản
- **THEN** chỉ còn nhân vật ở bản web, và bản trên máy tính về sảnh

#### Scenario: Phiên đăng nhập cũ
- **WHEN** app mở với phiên không có mã xác thực, hoặc server từ chối mã đó khi app ở sảnh
- **THEN** app về màn đăng nhập và mời đăng nhập lại, giờ học trên máy vẫn còn

#### Scenario: Máy cũ ngủ dậy
- **WHEN** máy cũ tự nối lại trong lúc tài khoản đang ở trong phòng trên máy khác
- **THEN** máy cũ về sảnh, máy đang dùng không bị ảnh hưởng

### Requirement: Dữ liệu không hợp lệ
Server SHALL bỏ qua dữ liệu sai kiểu hoặc vượt giới hạn mà không dừng tiến trình.

#### Scenario: Gói tin rác
- **WHEN** client gửi payload sai kiểu cho bất kỳ event nào
- **THEN** phòng không đổi và server tiếp tục phục vụ

### Requirement: Pomodoro cho người vào sau
Server SHALL gửi thời gian còn lại thực tế cho người mới vào phòng.

#### Scenario: Vào giữa phiên
- **WHEN** một phiên 25 phút đã chạy 10 phút
- **THEN** người mới vào thấy còn 15 phút

### Requirement: Khởi động an toàn
Server SHALL không khởi động khi không đọc được các phòng đã lưu.

#### Scenario: Cơ sở dữ liệu lỗi
- **WHEN** không kết nối được Postgres lúc khởi động
- **THEN** tiến trình thoát với mã lỗi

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

### Requirement: Nhiều phòng chung
Mỗi phòng chung SHALL luôn lấy từ mẫu của nó, không sửa và không lưu được. `/api/room-details` SHALL trả số người của từng phòng chung và SHALL giữ khóa `GENERAL` cho client cũ.

#### Scenario: Hỏi số người
- **WHEN** sảnh gọi `/api/room-details`
- **THEN** câu trả lời có số người của cả thư viện và văn phòng startup
