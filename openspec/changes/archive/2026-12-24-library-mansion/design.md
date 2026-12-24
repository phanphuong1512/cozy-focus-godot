## Context
Giao thức chỉ có tọa độ (gx, gy), và app đã cài không cập nhật cùng lúc với server.

## Decisions
- **Mỗi ô có đúng một độ cao.** Vị trí người chơi vẫn chỉ là (gx, gy), client tự suy ra độ cao từ `zones`. Đổi lại không có chỗ đi bên dưới cầu.
- **`zones` là các hình chữ nhật không chồng nhau**, xếp sẵn từ sau ra trước. Thứ hạng trong danh sách cộng vào độ sâu, nên cách xếp lớp cũ vẫn đúng trong từng khu. `tools/build_layouts.py` kiểm tra thứ tự này.
- **Cầu thang chỉ đi lên về phía sau** (gx hoặc gy giảm), vì phía ngược lại người chơi không thấy bậc.
- **Phòng chung không lưu.** Hàng `GENERAL` cũ trong database được giữ nguyên nhưng không đọc nữa.
- **Client cũ sửa phòng khóa** thì server gửi lại layout để hủy thay đổi ở máy họ.

## Risks
Client cũ thấy phòng chung phẳng, rất rộng và thiếu các món đồ mới cho tới khi cập nhật.
