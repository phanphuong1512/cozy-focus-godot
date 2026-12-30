# Spec Delta

## ADDED Requirements

### Requirement: Sảnh gom các phòng chung vào một mục
Sảnh SHALL trình bày mọi phòng chung trong một mục "Server chung", tách khỏi "Phòng của tôi". Mỗi phòng SHALL có tranh, tên, số người đang ở trong và một nút vào; bấm bất cứ đâu trên thẻ của phòng cũng SHALL vào phòng đó. Đầu mục SHALL hiện tổng số người ở các phòng chung khi đã biết số liệu.

#### Scenario: Vào một phòng chung
- **WHEN** người chơi bấm vào thẻ "Văn phòng startup"
- **THEN** họ vào phòng `STARTUP-OFFICE`

#### Scenario: Có người đang học
- **WHEN** thư viện có 3 người và văn phòng có 2 người
- **THEN** từng thẻ hiện số người của phòng đó và đầu mục hiện 5 người

#### Scenario: Chưa nối được máy chủ
- **WHEN** chưa có số liệu từ máy chủ
- **THEN** sảnh không hiện số người và vẫn bấm vào phòng được

### Requirement: Thêm phòng chung không đổi bố cục sảnh
Danh sách phòng chung ở sảnh SHALL lấy từ `SHARED_ROOMS`. Khung "Server chung" SHALL giữ nguyên kích thước với mọi số phòng và tự cuộn bên trong. Khi có trên sáu phòng, khung SHALL có ô tìm theo tên, gõ không dấu cũng ra, và SHALL xếp phòng đông người lên trước mỗi lần về sảnh.

#### Scenario: Khai thêm phòng
- **WHEN** `SHARED_ROOMS` có thêm một mục
- **THEN** sảnh có thêm một thẻ cho phòng đó mà không cần sửa code giao diện

#### Scenario: Có 60 phòng
- **WHEN** `SHARED_ROOMS` có 60 phòng
- **THEN** sảnh cao bằng lúc có hai phòng và người chơi lăn chuột trong khung để xem thêm

#### Scenario: Tìm phòng
- **WHEN** có trên sáu phòng và người chơi gõ "van phong"
- **THEN** khung chỉ còn những phòng có "Văn phòng" trong tên hoặc lời giới thiệu
