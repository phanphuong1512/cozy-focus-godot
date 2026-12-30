## ADDED Requirements

### Requirement: Thanh nhạc luôn hiện
Trong phòng, thanh phát của máy nghe nhạc SHALL luôn nằm ở giữa cạnh dưới, kể cả ở cửa sổ mini và lúc trang trí, trừ khi máy nghe nhạc đầy đủ đang mở. Nó SHALL có đĩa quay theo nhạc và các nút bài trước, phát hoặc tạm dừng, bài sau; trộn bài, lặp lại, tắt tiếng, âm lượng và chỉnh tiếng nền hiện khi đủ chỗ. Nó SHALL không đè lên ô chat hay thanh công cụ ở cửa sổ rộng từ 800 px.

#### Scenario: Mở máy nghe nhạc đầy đủ
- **WHEN** người chơi bấm vào đĩa đang quay
- **THEN** máy nghe nhạc đầy đủ mở ra

#### Scenario: Đang trang trí
- **WHEN** kho đồ đang mở
- **THEN** thanh nhạc nằm ngay trên kho đồ

### Requirement: Lịch sử chat luôn hiện
Khi ô chat hiện, lịch sử chat của phòng SHALL hiện sẵn ngay phía trên và cuộn tới tin mới nhất. Người chơi SHALL ẩn hoặc hiện nó bằng nút ở ô chat. Vào phòng khác SHALL xóa lịch sử của phòng trước.

#### Scenario: Sang phòng khác
- **WHEN** người chơi rời thư viện và vào văn phòng startup
- **THEN** khung lịch sử không còn tin của thư viện

### Requirement: Mở và thu hộp Pomodoro
Pomodoro SHALL là một khung duy nhất: hàng đồng hồ phình ra thành hộp đầy đủ và co lại tại chỗ, không mở thêm hộp khác. Cạnh số giờ SHALL có một nút ghi "Thu gọn" khi hộp Pomodoro đang mở và "Mở ra" khi đang đóng, kèm mũi tên chỉ hướng. Bấm vào số giờ cũng SHALL mở hoặc thu hộp.

#### Scenario: Thu rồi mở lại
- **WHEN** người chơi bấm "Thu gọn" rồi bấm "Mở ra"
- **THEN** khung co lại còn hàng đồng hồ rồi phình ra lại, nút vẫn nằm nguyên chỗ

## MODIFIED Requirements

### Requirement: Nút trong phòng gom theo cụm
Nút trong phòng SHALL gom thành: một thanh ở giữa cạnh trên (về sảnh, tên phòng, số người, chép mã phòng, các nút cửa sổ), Pomodoro (trên phải, thẳng mép trên với thanh giữa), trò chuyện (dưới trái), thanh nhạc (giữa cạnh dưới), thanh công cụ có chữ dưới icon (dưới phải). Các khung ở hàng dưới SHALL cùng bề dày; ô chat, thanh công cụ và Pomodoro SHALL cùng bề ngang. Phần giữa SHALL để trống cho căn phòng, và bảng mở thêm SHALL không đè lên nhau.

#### Scenario: Cửa sổ hẹp
- **WHEN** cửa sổ là 960x600
- **THEN** các cụm và bảng đang mở không đè lên nhau, thanh ở giữa cạnh trên nhích sang trái nếu cần

#### Scenario: Chép mã phòng
- **WHEN** người chơi bấm "Chép mã" ở thanh trên
- **THEN** mã phòng nằm trong bộ nhớ tạm và nút ghi "Đã chép" trong chốc lát

#### Scenario: Mở bảng khi Pomodoro đang mở
- **WHEN** người chơi mở bảng khung cảnh
- **THEN** Pomodoro co lại còn hàng đồng hồ và phình ra lại khi đóng bảng kia


### Requirement: Máy nghe nhạc
Bấm đĩa ở thanh nhạc (hoặc nút Âm thanh ở cửa sổ mini) SHALL mở máy nghe nhạc phủ lên căn phòng đã làm mờ, gồm cột đĩa, danh sách bài của đĩa đang xem, tab tiếng nền và thanh phát. Đĩa đang phát SHALL quay khi có nhạc và đứng lại khi dừng, cả ở thanh phát lẫn trên thanh nhạc.

#### Scenario: Xem đĩa khác khi đang nghe
- **WHEN** người chơi bấm vào một đĩa khác trong cột
- **THEN** danh sách bài đổi theo đĩa đó còn nhạc đang phát không đổi

#### Scenario: Cửa sổ mini
- **WHEN** cửa sổ là 420x420
- **THEN** các đĩa xếp thành hàng ngang và vẫn chọn bài, phát, chỉnh âm lượng được
