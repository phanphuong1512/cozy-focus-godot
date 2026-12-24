# Cozy Focus Room (Godot client)

Game desktop phòng học chung: isometric, multiplayer, Pomodoro. Godot 4.7.2, GDScript thuần. Chữ trên giao diện là tiếng Việt.

## Lệnh

Không có test suite. Kiểm chứng bằng Godot 4.7.2 (`godot` là đường dẫn tới binary trên máy bạn):

```bash
godot --headless --path . --import                # lần đầu hoặc khi thêm asset
godot --headless --path . --quit-after 120        # boot thử: không được có SCRIPT ERROR
uv run tools/graphify_gd.py                       # dựng lại đồ thị code (~4 giây)
openspec validate --all --strict
```

Đừng dùng `--check-only --script`: nó không nạp autoload nên báo lỗi giả "Identifier not found: GameStore".

## Kiến trúc

- `node_2d.tscn` chỉ có 3 node: `Main`, `IsometricRoom`, `UILayer`. Mọi thứ còn lại dựng bằng code, không có trong scene.
- `scripts/game_store.gd` (autoload): toàn bộ state, client Socket.IO viết tay, lưu `user://`, đăng nhập, Pomodoro, auto-update.
- `scripts/game_data.gd` (autoload): `CATALOG_ITEMS`, layout mẫu, phép đổi tọa độ `grid_to_screen`/`screen_to_grid`, footprint, cache texture.
- `scripts/isometric_room.gd`: vẽ phòng, input, di chuyển, đặt đồ. `scripts/ui_manager.gd`: toàn bộ UI.
- `avatar_renderer.gd`, `pixel_icons.gd`, `sound_engine.gd` (autoload): ghép avatar, icon pixel, âm thanh (phần lớn tổng hợp bằng code).

Luồng dữ liệu một chiều: input → hàm của `GameStore` → sửa state, lưu file, `emit_socket` → phát signal → UI và phòng vẽ lại. UI và phòng không tự sửa state.

## Dễ sai

- **Push lên `main` là phát hành cho người dùng thật**, app đã cài sẽ tự báo cập nhật. Dùng `[skip release]` trong commit nếu không muốn; xem `paths-ignore` trong `release.yml`.
- Backend là `server/index.ts` trong repo `phanphuong1512/cozy-focus-room`, dùng chung với bản React/Tauri cũ. Client này được port từ `src/` của repo đó. Không đổi tên event, payload hay khóa của layout chỉ ở phía này. Dữ liệu từ server là JSON: số về dạng float, khóa có thể thiếu, nên đọc bằng `.get()` rồi ép kiểu như code hiện có.
- Server gửi lại nguyên `null` mà client đã gửi, và `str(null)` trong GDScript là `"<null>"`, không phải chuỗi rỗng. `str(d.get(k, "")).is_empty()` sai khi khóa có mặt với giá trị null.
- Server không kiểm `catalogId`, nên thêm đồ mới không cần sửa backend, nhưng bản cũ không biết món đó. Bản cũ cũng làm tròn tọa độ đồ sàn xuống số nguyên, nên đồ đặt ở nửa ô sẽ hiện lệch.
- Phòng mới lấy layout mẫu từ `src/shared/catalog.ts` của server. Layout mẫu trong `game_data.gd` chỉ dùng khi ngoại tuyến hoặc ngay lúc reset, trước khi server trả về bản của nó.
- Sửa layout phải đủ các bước như `place_or_update_item`: kiểm `can_build()`, lưu file, `emit_socket`, `layout_changed`, `state_changed`.
- Phòng chỉ dựng lại khi `_compute_layout_signature()` đổi. Thêm thuộc tính ảnh hưởng hình vẽ thì phải thêm vào đó.
- `state_changed` làm mới gần như toàn bộ UI. Đừng phát mỗi frame.
- Tọa độ ô là float bước 0.5 (đồ sàn) hoặc 0.25 (đồ trên bàn), không phải int. Lật món đồ là đổi chỗ dx/dy của footprint.
- Warning của GDScript bị tắt trong `project.godot`, nên editor không cảnh báo giúp.
- Preset export gom mọi `*.json`, `*.png`, `*.wav` vào game. Thư mục công cụ chứa các đuôi này cần file `.gdignore`.

## Quy trình

- **Git**: dự án solo, commit và push thẳng lên `main`, không mở PR. Commit chưa muốn đến tay người dùng thì thêm `[skip release]`; CI chỉ đọc commit cuối của lần push.
- **OpenSpec**: tính năng mới hoặc đổi hành vi thì bắt đầu bằng `/openspec-propose`, xong thì `/openspec-archive-change`. Sửa lỗi nhỏ, chỉnh asset thì làm thẳng. Hành vi hiện tại của các phần cốt lõi nằm ở `openspec/specs/`.
- **Ponytail**: plugin bật sẵn qua `.claude/settings.json`. `/ponytail-review` trước khi commit.
- **Graphify**: hỏi đồ thị trước khi đọc các file hàng nghìn dòng: `graphify callers NAME`, `callees NAME`, `outline ui_manager.gd`, `explain layout_changed`, `query "..."`. Nếu chưa có `graphify-out/` hoặc vừa sửa code, chạy `uv run tools/graphify_gd.py`. **Không chạy `graphify update .` hay `/graphify`**: graphify chưa đọc được GDScript nên phần code game trong đồ thị sẽ thiếu hoặc cũ đi mà không báo.
