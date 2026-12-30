# Design

## Context

`_build_lobby_screen` gọi tay `_shared_card` cho từng phòng, tranh và lời giới thiệu viết thẳng ở đó. Tên phòng và số người thì đã đi theo `SHARED_ROOMS` và `shared_counts`. Khung sảnh rộng 920 đơn vị, thẻ cao khoảng 400.

## Goals / Non-Goals

**Goals:**
- Hai phòng nhìn đầy đặn, 60 phòng vẫn cùng một bố cục.
- Thêm phòng ở sảnh chỉ cần khai trong `SHARED_ROOMS`.

**Non-Goals:**
- Không làm danh sách phòng tải từ server: mỗi phòng cần layout và tranh có sẵn trong client.

## Decisions

**Lưới thẻ trong khung cỡ cố định.** Mỗi phòng một hàng thì chỉ hợp tới khoảng năm phòng; kéo ngang thì giấu phòng ngoài màn hình. Khung cao bằng thẻ "Phòng của tôi", bên trong là lưới hai cột tự cuộn, nên 2 hay 60 phòng thì sảnh vẫn một cỡ:

- 1-4 phòng: thẻ giãn cho đầy khung.
- 5 phòng trở lên: thẻ thấp hơn, hàng thứ ba ló ra để biết còn cuộn được.
- Trên 6 phòng: có ô tìm (gõ không dấu cũng ra), phòng đông người đứng trước. Chỉ xếp lại lúc về sảnh, để thẻ không nhảy chỗ dưới con trỏ.

**Hai bảng tỉ lệ khoảng 2:1.** Phòng chung nhiều nội dung hơn, và "Phòng của tôi" giữ nguyên hình dạng thẻ hiện có.

**Mở rộng `SHARED_ROOMS`** bằng `art` và `about`. `template` và `name` giữ nguyên, nên `game_store.gd` không phải sửa. Danh sách mã trong `server/rooms.js` không đổi.

**Một nút hổ phách.** Tới sáu phòng thì phòng đầu giữ nút hổ phách; nhiều hơn thì thứ tự đổi theo số người nên mọi nút đều nâu.

**Tổng số người** cộng từ `shared_counts`; chưa có số liệu hoặc tổng bằng 0 thì ẩn dòng này.

## Risks / Trade-offs

- Tranh hiện tỉ lệ 2:1, trong thẻ bị cắt bớt → dùng `STRETCH_KEEP_ASPECT_COVERED`, soát bằng ảnh chụp với 2, 3, 5 và 60 phòng.
- Câu giới thiệu không còn chỗ trên thẻ → hiện khi rê chuột, và ô tìm tìm cả trong đó.
- Tranh của mọi phòng nạp cùng lúc → khi có vài chục tranh khác nhau thì nên nạp theo chỗ đang cuộn tới.
- Client có mã phòng mà server chưa có thì server coi là phòng thường → khi thêm phòng mới phải cho server lên trước; ghi vào `CLAUDE.md`.
