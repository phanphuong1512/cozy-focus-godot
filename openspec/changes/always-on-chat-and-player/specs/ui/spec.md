## ADDED Requirements

### Requirement: Máy nghe nhạc nhỏ luôn hiện
Trong phòng, một máy nghe nhạc nhỏ SHALL luôn nằm ở giữa cạnh dưới, kể cả ở cửa sổ mini và lúc trang trí, trừ khi máy nghe nhạc đầy đủ đang mở. Nó SHALL có đĩa quay theo nhạc và các nút bài trước, phát hoặc tạm dừng, bài sau; tên bài, tắt tiếng và âm lượng hiện khi đủ chỗ. Nó SHALL không đè lên ô chat hay thanh công cụ ở cửa sổ rộng từ 800 px.

#### Scenario: Mở máy nghe nhạc đầy đủ
- **WHEN** người chơi bấm vào đĩa đang quay
- **THEN** máy nghe nhạc đầy đủ mở ra

#### Scenario: Đang trang trí
- **WHEN** kho đồ đang mở
- **THEN** máy nghe nhạc nhỏ nằm ngay trên kho đồ

### Requirement: Lịch sử chat luôn hiện
Khi ô chat hiện, lịch sử chat của phòng SHALL hiện sẵn ngay phía trên và cuộn tới tin mới nhất. Người chơi SHALL ẩn hoặc hiện nó bằng nút ở ô chat. Vào phòng khác SHALL xóa lịch sử của phòng trước.

#### Scenario: Sang phòng khác
- **WHEN** người chơi rời thư viện và vào văn phòng startup
- **THEN** khung lịch sử không còn tin của thư viện

## MODIFIED Requirements

### Requirement: Máy nghe nhạc
Nút Âm thanh SHALL mở máy nghe nhạc phủ lên căn phòng đã làm mờ, gồm cột đĩa, danh sách bài của đĩa đang xem, tab tiếng nền và thanh phát. Đĩa đang phát SHALL quay khi có nhạc và đứng lại khi dừng, cả ở thanh phát lẫn trên máy nghe nhạc nhỏ.

#### Scenario: Xem đĩa khác khi đang nghe
- **WHEN** người chơi bấm vào một đĩa khác trong cột
- **THEN** danh sách bài đổi theo đĩa đó còn nhạc đang phát không đổi

#### Scenario: Cửa sổ mini
- **WHEN** cửa sổ là 420x420
- **THEN** các đĩa xếp thành hàng ngang và vẫn chọn bài, phát, chỉnh âm lượng được
