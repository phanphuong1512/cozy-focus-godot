# Design

## Context

`_build_lobby_screen` gọi tay `_shared_card` cho từng phòng, tranh và lời giới thiệu viết thẳng ở đó. Tên phòng và số người thì đã đi theo `SHARED_ROOMS` và `shared_counts`. Khung sảnh rộng 920 đơn vị, thẻ cao khoảng 400.

## Goals / Non-Goals

**Goals:**
- Hai phòng nhìn đầy đặn, năm phòng vẫn cùng một bố cục.
- Thêm phòng ở sảnh chỉ cần khai trong `SHARED_ROOMS`.

**Non-Goals:**
- Không làm danh sách phòng tải từ server: mỗi phòng cần layout và tranh có sẵn trong client.

## Decisions

**Danh sách hàng, không phải lưới thẻ.**

```
┌ Phòng chung ───────── 5 người đang ở đây ┐ ┌ Phòng của tôi ──┐
│ [tranh]  Thư viện chung            [Vào] │ │                 │
│          ● 3 người đang học              │ │     [tranh]     │
│          Ngồi học giữa những kệ sách     │ │                 │
│ ──────────────────────────────────────── │ │ Căn phòng riêng │
│ [tranh]  Văn phòng startup         [Vào] │ │ để bạn tự bày   │
│          ● 2 người đang học              │ │                 │
│          Xưởng nhỏ quanh một bàn lớn     │ │ [Vào phòng...]  │
└──────────────────────────────────────────┘ └─────────────────┘
```

Lưới hai cột thì số lẻ để hở một ô và phải đổi chiều cao mỗi lần thêm phòng. Kéo ngang thì giấu phòng ở ngoài màn hình. Hàng có `SIZE_EXPAND_FILL` tự chia chiều cao: hai phòng thì hàng cao, tranh lớn; năm phòng thì hàng thấp dần tới mức tối thiểu 76 đơn vị (tổng khoảng 420, gần bằng chiều cao hiện tại). Từ bốn phòng trở lên thì tranh nhỏ lại và ẩn câu giới thiệu.

**Hai bảng tỉ lệ khoảng 2:1.** Phòng chung nhiều nội dung hơn, và "Phòng của tôi" giữ nguyên hình dạng thẻ hiện có.

**Mở rộng `SHARED_ROOMS`** bằng `art` và `about`. `template` và `name` giữ nguyên, nên `game_store.gd` không phải sửa. Danh sách mã trong `server/rooms.js` không đổi.

**Một nút hổ phách.** Hàng đầu giữ nút hổ phách, các hàng sau dùng nút nâu, theo quy tắc nút của dự án.

**Tổng số người** cộng từ `shared_counts`; chưa có số liệu hoặc tổng bằng 0 thì ẩn dòng này.

## Risks / Trade-offs

- Tranh hiện tỉ lệ 2:1, trong hàng bị cắt nhỏ → dùng `STRETCH_KEEP_ASPECT_COVERED`, soát bằng ảnh chụp với 2 và 5 phòng.
- Câu giới thiệu dài làm hàng cao lên → rút ngắn còn một dòng, dài quá thì cắt bằng dấu ba chấm.
- Client có mã phòng mà server chưa có thì server coi là phòng thường → khi thêm phòng mới phải cho server lên trước; ghi vào `CLAUDE.md`.
