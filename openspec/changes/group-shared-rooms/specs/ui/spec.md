# Spec Delta

## ADDED Requirements

### Requirement: Sảnh gom các phòng chung vào một mục
Sảnh SHALL trình bày mọi phòng chung trong một mục "Phòng chung", tách khỏi "Phòng của tôi". Mỗi phòng SHALL có tranh, tên, số người đang ở trong và một nút vào; bấm bất cứ đâu trên hàng của phòng cũng SHALL vào phòng đó. Đầu mục SHALL hiện tổng số người ở các phòng chung khi đã biết số liệu.

#### Scenario: Vào một phòng chung
- **WHEN** người chơi bấm vào hàng "Văn phòng startup"
- **THEN** họ vào phòng `STARTUP-OFFICE`

#### Scenario: Có người đang học
- **WHEN** thư viện có 3 người và văn phòng có 2 người
- **THEN** từng hàng hiện số người của phòng đó và đầu mục hiện 5 người

#### Scenario: Chưa nối được máy chủ
- **WHEN** chưa có số liệu từ máy chủ
- **THEN** sảnh không hiện số người và vẫn bấm vào phòng được

### Requirement: Thêm phòng chung không đổi bố cục sảnh
Danh sách phòng chung ở sảnh SHALL lấy từ `SHARED_ROOMS`. Với tối đa năm phòng chung, sảnh SHALL vừa trong cửa sổ 1280x720 mà không phải cuộn.

#### Scenario: Khai thêm phòng
- **WHEN** `SHARED_ROOMS` có thêm một mục
- **THEN** sảnh có thêm một hàng cho phòng đó mà không cần sửa code giao diện
