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
- **WHEN** người chơi mở bảng khung cảnh và hộp Pomodoro đủ dài để bị bảng đó đè lên
- **THEN** Pomodoro co lại còn hàng đồng hồ và phình ra lại khi đóng bảng kia

#### Scenario: Hai bảng đủ chỗ
- **WHEN** người chơi mở bảng khung cảnh mà nó không chạm tới hộp Pomodoro
- **THEN** Pomodoro giữ nguyên

### Requirement: Máy nghe nhạc
Bấm đĩa ở thanh nhạc (hoặc nút Âm thanh ở cửa sổ mini) SHALL mở máy nghe nhạc phủ lên căn phòng đã làm mờ, gồm cột đĩa, danh sách bài của đĩa đang xem, tab tiếng nền và thanh phát. Đĩa đang phát SHALL quay khi có nhạc và đứng lại khi dừng, cả trong cột đĩa lẫn trên thanh nhạc. Thanh phát SHALL là chính thanh nhạc của căn phòng: mở hay đóng máy nghe nhạc, đĩa và thanh giữ nguyên vị trí và kích thước. Bấm đĩa lần nữa SHALL đóng máy nghe nhạc.

#### Scenario: Xem đĩa khác khi đang nghe
- **WHEN** người chơi bấm vào một đĩa khác trong cột
- **THEN** danh sách bài đổi theo đĩa đó còn nhạc đang phát không đổi

#### Scenario: Cửa sổ mini
- **WHEN** cửa sổ là 420x420
- **THEN** các đĩa xếp thành hàng ngang và vẫn chọn bài, phát, chỉnh âm lượng được
