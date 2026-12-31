# Deskmates (Godot client)

Repo là `deskmates-pixel` (trước là `cozy-focus-godot`). Tên cũ của game là Cozy Focus Room; tới bản 1.0.49 `config/name`, file `.app`, `user://cozy_*` và khóa registry còn mang tên đó, nên giữ các chỗ chuyển đổi: `import_old_data`, `_trash_old_mac_app`, đoạn đổi tên `.app` trong `apply_update.sh`, `OLD_UNINST` trong `installer.nsi`. Đổi `config/name` lần nữa thì phải chuyển dữ liệu lần nữa. Service trên Render tên `deskmates-pixel`, phải trùng `name` trong `render.yaml` (lệch thì Render có thể dựng thêm server thứ hai), nhưng địa chỉ vẫn là `cozy-focus-server.onrender.com` vì nó nằm trong app đã cài. Đừng tạo lại repo tên `cozy-focus-godot`: bản đã cài tìm cập nhật ở địa chỉ cũ và nhờ GitHub chuyển hướng. Tên hiển thị đặt ở `config/name_localized` và `get_window().title`.

Game desktop phòng học chung: isometric, multiplayer, Pomodoro. Godot 4.7.2, GDScript thuần. Chữ trên giao diện là tiếng Việt.

## Lệnh

Client không có test suite. Kiểm chứng bằng Godot 4.7.2 (`godot` là đường dẫn tới binary trên máy bạn):

```bash
godot --headless --path . --import                # lần đầu hoặc khi thêm asset
godot --headless --path . --quit-after 120        # boot thử: không được có SCRIPT ERROR
uv run tools/graphify_gd.py                       # dựng lại đồ thị code (~4 giây)
openspec validate --all --strict
web/build.sh thu && python3 -m http.server -d build/web  # bản web; chạy server với WEB_ORIGIN=http://127.0.0.1:8000
cd server && npm ci && npm test                 # backend (~3 giây)
cd server && npm start                            # chạy local cổng 3001, dữ liệu chỉ ở trong bộ nhớ (PGlite)
godot --headless --path . --script tools/check_study.gd   # giờ học, streak, webcam; thêm SERVER=http://127.0.0.1:3001 để kiểm đồng bộ (server chạy với SESSION_SECRET=check)
```

Đừng dùng `--check-only --script`: nó không nạp autoload nên báo lỗi giả "Identifier not found: GameStore".

## Kiến trúc

- `node_2d.tscn` chỉ có 3 node: `Main`, `IsometricRoom`, `UILayer`. Mọi thứ còn lại dựng bằng code, không có trong scene.
- `scripts/game_store.gd` (autoload): toàn bộ state, client Socket.IO viết tay, lưu `user://`, đăng nhập, Pomodoro, auto-update.
- `scripts/game_data.gd` (autoload): `CATALOG_ITEMS`, tạo layout từ mẫu, phép đổi tọa độ `grid_to_screen`/`screen_to_grid`, footprint, cache texture.
- `scripts/isometric_room.gd`: vẽ phòng, input, di chuyển, đặt đồ. `scripts/ui_manager.gd`: toàn bộ UI.
- `scripts/study_store.gd` (autoload): lịch sử học, streak, cấp độ, đồng bộ, xếp hạng. `scripts/study_panel.gd`: bảng Học tập (Hồ sơ, Thống kê, Xếp hạng). `face_cam.gd`, `face_finder.gd`: webcam tùy chọn.
- `server/`: `rooms.js` (phòng, quyền, event), `validate.js` (kiểm tra mọi dữ liệu client gửi), `auth.js` (Google), `store.js` (Postgres), `study.js` (API giờ học, hồ sơ, xếp hạng).
- `avatar_renderer.gd`, `pixel_icons.gd`, `sound_engine.gd` (autoload): ghép avatar, icon pixel, âm thanh (`play_sfx(tên)`, bảng tên ở hằng `SFX`).

Luồng dữ liệu một chiều: input → hàm của `GameStore` → sửa state, lưu file, `emit_socket` → phát signal → UI và phòng vẽ lại. UI và phòng không tự sửa state.

## Dễ sai

- **Push lên `main` là phát hành cho người dùng thật**, app đã cài sẽ tự báo cập nhật. Dùng `[skip release]` trong commit nếu không muốn; xem `paths-ignore` trong `release.yml`. Windows và macOS phát hành riêng, bản nào dựng xong trước lên trước (`.github/scripts/publish_release.py`).
- Backend nằm ở `server/` (Node, Socket.IO, Postgres). App đã cài không cập nhật cùng lúc với server, nên đổi event hay payload phải chạy được với cả bản client trước.
- Server thật chạy trên Render (`render.yaml`, tự deploy khi push `main`), dữ liệu ở Neon (`server/neon.ts`). `npm run start:neon` nối thẳng vào database thật.
- `hostId`, `ownerUid`, `ownerGoogleUid` trong layout đã lưu là bí mật. Chỉ gửi layout ra ngoài qua `layoutFor()` trong `server/rooms.js`.
- App đã cài không vẽ món nó chưa biết. Layout mẫu dùng món mới thì phải thêm món thay thế vào `forOldApp` trong `server/rooms.js` và tăng `CATALOG_REV` ở cả đó lẫn `game_data.gd`, rồi thêm tên món vào test tương ứng trong `server.test.js`.
- Trường mới do client gửi phải thêm vào `server/validate.js`, nếu không server sẽ bỏ nó.
- Dữ liệu từ server là JSON: số về dạng float, khóa có thể thiếu, nên đọc bằng `.get()` rồi ép kiểu như code hiện có.
- Năm layout mẫu (`default`, `personal`, `mansion`, `office`, `corp`) do `tools/build_layouts.py` ghi ra `server/layouts.json` và `data/layouts.json` (hai file giống nhau; bản sau dùng khi ngoại tuyến hoặc lúc reset). Sửa script, đừng sửa JSON.
- Có ba phòng chung, khai ở `SHARED_ROOMS` trong cả `server/rooms.js` lẫn `game_data.gd` (sảnh dựng danh sách từ đây; thêm phòng thì cần mẫu trong `build_layouts.py`, tranh `art` trong `sprites/menu/`, và server phải lên trước client): `GENERAL` (thư viện, mẫu `mansion`), `STARTUP-OFFICE` (văn phòng nhỏ, mẫu `office`) và `BIG-CORP` (một tầng tháp kính, mẫu `corp`). Vật liệu khác nhau theo `style` của layout (`LIBRARY_LOOK` và bảng `LOOKS` trong `isometric_room.gd`), loại sàn theo `sheet` của khu. Cả ba đều `locked` (không ai sửa được, server không lưu), chia khu theo `zones`: thư viện nhiều độ cao, văn phòng startup là một căn phòng phẳng, bừa và ấm (dãy bàn, quầy lễ tân, cao ốc kính thuộc về `BIG-CORP`, phẳng và chia khu bằng tường ngăn). Mỗi phòng một thế giới đồ đạc: chỉ dùng lại món của phòng khác khi cùng chất, đồ gỗ cổ và đồng của thư viện không vào văn phòng; thiếu thì vẽ mới. Khu có `floor` là "." chỉ để trang trí: tháp sách, các khối nhà quanh văn phòng; `face` là ảnh mặt trước riêng (buồng thang sau cửa), `drop` là độ sâu trước khi mờ hẳn. Mỗi ô chỉ có một độ cao. `zones` phải xếp từ sau ra trước vì thứ tự là độ sâu (`RANK`); script tự báo lỗi nếu sai. Độ cao lấy qua `_height_at`, chọn ô qua `_pick_ground`, tìm đường qua `_walk_to`. Phòng không có `zones` vẽ phẳng như cũ. Tường ngăn khai ở `inner` của khu (`p` sơn, `g` kính, `-` lối đi), chặn người qua `_solid_walls`; `glassFront` là vách kính bao phía trước, `openFront` là để trống không lan can. Tường hay đồ cao che nhân vật của mình thì mờ quanh người (`_update_see_through`): nút muốn mờ được phải có meta `quad` hoặc `item_path`, và không được dùng `material` cho việc khác.
- Giờ học chỉ ghi qua `StudyStore.tick/finish/close/follow`; chỗ nào đổi `pomodoro` trong `game_store.gd` phải gọi hàm tương ứng. `STREAK_SEC` ở `study_store.gd` và `server/store.js` phải bằng nhau. Mã Google (`uid`), môn học và lịch từng ngày không bao giờ ra khỏi server cho người khác: chỉ gửi qua `publicCard()` trong `server/study.js`.
- Người chơi phải tự chọn nhân vật trước khi vào phòng: `has_customized_character` chỉ đúng khi `has_look()`. Lúc đăng nhập đừng gọi `update_local_profile`, vì nó gửi nhân vật ở máy này lên đè nhân vật của tài khoản.
- Phiên không có hoặc sai `token` thì server coi là khách, kéo theo hai nhân vật cùng tài khoản và không đồng bộ. Client phải bắt đăng nhập lại (`expire_session`), không chạy tiếp như đã đăng nhập.
- Nhân vật và tên đi theo tài khoản: mỗi lần `StudyStore.refresh()` (về sảnh, cửa sổ được chọn) lấy bản trên server, trừ khi máy này còn sửa đổi chưa gửi (`_profile_dirty`).
- Webcam không bắt buộc và mọi lỗi webcam đều phải tính giờ như bình thường. Ảnh chỉ ở trong bộ nhớ. Godot 4.7.2 chưa đọc được webcam trên Windows (`FaceCam.supported()`).
- Sửa layout phải đủ các bước như `place_or_update_item`: kiểm `can_build()`, lưu file, `emit_socket`, `layout_changed`, `state_changed`.
- Phòng chỉ dựng lại khi `_compute_layout_signature()` đổi. Thêm thuộc tính ảnh hưởng hình vẽ thì phải thêm vào đó.
- `state_changed` làm mới gần như toàn bộ UI. Đừng phát mỗi frame.
- Tọa độ ô là float bước 0.5 (đồ sàn) hoặc 0.25 (đồ trên bàn), không phải int. Lật món đồ là đổi chỗ dx/dy của footprint.
- Warning của GDScript bị tắt trong `project.godot`, nên editor không cảnh báo giúp.
- Nhân vật là các lớp trong `sprites/avatar/` do `tools/build_avatar.py` dựng, đầu tách từ tranh cũ (đọc bằng git ở commit `SOURCE`, đừng squash commit đó), rồi `avatar_renderer.gd` ghép và đổi màu. Alpha 255 là màu cố định, `254 - n` là vùng đổi màu thứ n. Thêm món thì sửa script lẫn `AVATAR_PARTS` trong `game_data.gd`, và soát bằng mắt mọi tổ hợp áo × quần × dáng với cả màu rất sáng và rất tối. Avatar gửi đi phải có `base` để bản cũ vẽ được. Thân người là tranh trong `tools/avatar_art/` (dáng đứng ở `idle.png`; 8 khung đi, mỗi bảng một bộ đồ, một hướng), không vẽ hay bóp bằng code (trừ dáng ngồi nhìn từ sau): muốn sửa thì vẽ lại lên bảng, giữ nguyên lưới 4×2, đầu mẫu và màu áo cam, quần xanh vì script tách lớp theo màu; dời chỗ thì đo lại `NECKS`. Nhún và ngả người (`BOB`, `LEAN`) phải khớp tranh. Bốn dáng ngồi là bảng `*_sit.png` (lưới 2×2, theo thứ tự `SIT`); đồ cầm tay vẽ màu xanh lá để script tách khỏi áo và giữ nguyên màu.
- Cửa (`wallDoor`) chỉ đặt ở ô sát tường, vẽ qua `_door_placement`; vị trí lưu sai được `_snap_door` đưa về tường. Nhân vật có bề ngang `BODY_R` khi xét va chạm.
- Ảnh đồ nội thất do `tools/build_furniture.py` tạo ra (cùng cỡ pixel, góc 2:1, viền), nên `scale` luôn là `ITEM_SCALE`; muốn đổi cỡ hay hình thì sửa script. Tranh gốc của đồ thư viện và vách kệ sách nằm trong `tools/furniture_art/` (nền hồng để tách), cắt theo bảng `LIBRARY`. Món dài phải đúng góc 2:1 để đặt sát nhau thì thẳng hàng: tranh lệch góc thì đo độ dốc hai trục rồi ghi vào `ISO` (nắn affine, mặt bàn không bị gãy), hoặc dùng `true_box`. Đổi hình ghế thì soát lại khung `FRONT` với người ngồi: khung không được lấn vào đệm. Đồ treo tường vẽ theo tường phải và tự lật khi ở tường trái. Ghế có `frontSprite` (lưng, tay vịn) vẽ đè lên người ngồi; `liftPx` của `seatSlots` là độ cao mặt ngồi.
- Người ngồi chỉ gõ phím khi trước ghế có máy quay về phía họ (`typing` trong `CATALOG_ITEMS` là hướng nhìn của người dùng máy đó), không thì đọc sách hoặc cầm cốc. `_seat_view` tính mọi thứ về cách vẽ người ngồi: hông lùi vào lòng ghế (`back` của `seatSlots`), ghế trượt vào bàn tới khi tay chạm bàn phím (`HANDS_AT`) hoặc sách tựa lên bàn (`BODY_TO_TABLE`; mép mặt bàn lùi vào bao nhiêu thì ghi `topInset`). Chỉ là hình vẽ, tọa độ ghế không đổi. Người ở phía xa nằm sau bàn nên hai tay vẽ thêm một lớp `ARMS` trên mặt bàn. Vẽ lại tay ở dáng gõ thì chỉnh lại `HANDS_AT` và `HELD_BOOK`.
- Dáng ngồi nhìn từ sau (`sit_typing_nw`) dựng từ khối 3D trong `tools/build_body.py` rồi in vào bảng `*_sit.png` và `*_taps.png` (khung nhấc tay): muốn đổi tư thế thì sửa tọa độ khớp ở đó, đừng vẽ tay. Cẳng chân buông ở phía bên kia ghế, vì vậy mặt ghế phải che cẳng chân: `over_shins` trong `build_furniture.py` cắt lớp `frontSprite` theo bảng `SHINS`. Ghế mới cho người quay lưng thì phải thêm vào bảng đó, không thì trông như ngồi xổm. Máy có hai mặt: `laptops` cho người ngồi phía gần, `laptop_back` cho phía xa. Trong layout mẫu, đặt đồ trước ghế bằng `Room.use` và ghế bằng `chairs`/`swivels`/`shells` (tự đẩy sát bàn), đừng gõ tọa độ tay. Bàn học bốn người dùng `Room.study` (`study_table`, 2 × 2 ô); `reading_table` chỉ sâu một ô, không đủ cho hai laptop đối diện.
- Ghế bàn, bàn tròn, kệ sắt và toàn bộ `sprites/office/` dựng từ khối 3D trong `tools/furniture_models.py` (bộ vẽ ở `tools/iso3d.py`), nên luôn đúng góc và đúng ô. Cỡ người: cẳng chân 14 pixel, mặt ghế 18, mặt bàn 32; đổi độ cao mặt ngồi thì đo lại `liftPx`.
- Sàn gỗ, gạch, thảm (`sprites/tiles/`) do `tools/build_floor.py` tạo ra: bảng 4×4 ô, vân gỗ liền qua các ô, thảm tự có viền theo ô bên cạnh. Tường vẽ bằng code (`_WallPainter`). Mức zoom 100% là vừa thấy cả phòng (`_fit_camera`), không phải hằng số. Đường lưới chỉ vẽ khi trang trí.
- Nút: phẳng, có gờ tối ở đáy (`_btn_box`). Hổ phách chỉ cho một nút chính mỗi bảng; đang chọn thì nền `COL_ON`, viền vàng khi chọn ảnh hay cọ; lựa chọn loại trừ nhau dùng `_segments`/`_segment`; bật tắt dùng `_toggle_row`.
- UI: chữ tiếng Việt viết hoa đầu câu, không Title Case; nút rộng chỉ có chữ; icon lấy từ `PixelIcons` và luôn lọc tuyến tính, không `NEAREST`; ảnh icon do `tools/build_icons.py` ghép từ bộ icon có sẵn, thêm icon thì sửa script. Trong phòng, nút nằm sát mép, phần giữa để trống: phòng và cửa sổ ở giữa cạnh trên (`_place_topbar`), Pomodoro góc trên phải, chat và thanh công cụ ở hai góc dưới, thanh nhạc ở giữa cạnh dưới (`MusicPanel.Bar`, chỉ có một: mở máy nghe nhạc thì nó được chuyển lên trên lớp mờ và phải đứng yên tại chỗ; `_layout_bottom` bớt nút theo chỗ trống); đồ mở thêm nằm trong hai cột `_bottom_left`, `_bottom_right`. Thông báo cập nhật và cụm zoom nằm trong container của từng màn hình, đừng đặt đè bằng tọa độ. Kiểm bằng ảnh chụp ở nhiều cỡ cửa sổ, kể cả mini 420×420.
- Chữ dùng `GameData.ui_font()` (Nunito cho câu dài; `PIXEL_FONT` cho tiêu đề và nút lớn, nút nhỏ và số dùng Nunito đậm; `PIXEL_FONT_SMALL` chỉ cho thẻ tên trên đầu nhân vật), không dùng `SystemFont`.
- Ảnh ở `sprites/menu/` và `docs/images/` do `tools/stage_shots.gd` chụp trong game rồi `tools/build_shots.py` cắt ghép; `icon.png` (cũng là logo trong game), `icon.ico` do `tools/build_icon.py` dựng từ `tools/icon_art/ban_hoc.svg`, cỡ từ 48 px trở xuống từ `ban_hoc_nho.svg`. Kịch bản chụp phải gọi `GameStore.set_process(false)`, nếu không nó vào phòng thật.
- Đăng nhập Google: `google_login.gd` nhận token ở `http://127.0.0.1:38417/`, phải trùng Authorized redirect URI. Đừng quay lại trang `/auth/google/callback` của máy chủ: Safe Browsing đã gắn cờ nó.
- Nhạc chia theo đĩa ở `ALBUMS` (`game_data.gd`): thêm bài thì sửa cả `SONGS` trong `tools/build_audio.py` (dựng riêng bằng `--music tên`), tranh đĩa do `tools/build_discs.py` vẽ. Máy nghe nhạc là `scripts/music_panel.gd`, chỉ đọc state; điều khiển qua `play_track`, `step_track`, `toggle_music` của `GameStore`. Tắt tiếng hay tạm dừng thì nhạc dừng tại chỗ, không nhảy bài.
- File trong `sounds/` do `tools/build_audio.py` tạo ra; sửa script rồi dựng lại, đừng sửa file. Nguồn và giấy phép ghi ở `sounds/CREDITS.txt`.
- Bộ cài Windows là `.github/windows/installer.nsi` (NSIS, thử bằng `wine`), chỉ gói file `_windows_x64.exe`; `latest.json` vẫn phải trỏ tới `_windows_x64.exe` vì app tự thay file, không chạy bộ cài. Cài cho riêng người dùng để thư mục ghi được.
- File `.dmg` do `.github/macos/make_dmg.sh` gói từ `.app.zip` (dmgbuild; bản 1.6.5 không hiện nền trên macOS 15, giữ 2.0.0). Nền và ảnh bên bộ cài Windows do `tools/build_installer_art.py` vẽ; vị trí hai icon nằm ở cả script đó lẫn `dmg_settings.py`. Tên hiện dưới icon trên Mac do `set_name.sh` ghi vào app rồi ký lại. Tên file là `deskmates-pixel.app`; đừng đổi nữa, vì người dùng kéo vào Applications phải đè được bản cũ.
- Cập nhật trên Windows thay file bằng `_swap_windows_exe` (đổi tên `.exe` đang chạy rồi chép bản mới vào). Người dùng bản cũ vẫn chạy updater cũ, nên giữ `_finish_windows_update`: nó sửa ca bản mới bị mở từ `user://updates`.
- Bản web (`web/`, `web.yml` đăng lên GitHub Pages, tách khỏi `release.yml`) là bản chơi thử cho khách; chỗ nào khác bản cài thì hỏi `GameStore.on_web`. Trình duyệt không vẽ khi tab ẩn, nên `web/shell.html` gõ nhịp thay bằng worker, nếu không server ngắt sau vài giây. Đăng nhập Google trên web dùng cửa sổ của Google Identity Services (`deskmatesLogin` trong `shell.html`). Server chỉ cho trang ở `WEB_ORIGIN` đọc API; đổi địa chỉ trang thì đổi theo trong `server/app.js` và Authorized JavaScript origins của OAuth client.
- Đồng hồ Pomodoro đếm theo giờ hệ thống (`_run_clock`), đừng quay lại `Timer`: Godot chặn delta nên nó trôi chậm khi ít khung hình. Khoảng đứng quá `MAX_GAP_SEC` thì đồng hồ trôi nhưng không cộng giờ học.
- Preset export gom mọi `*.json`, `*.png`, `*.wav` vào game. Thư mục công cụ chứa các đuôi này cần file `.gdignore`.

## Quy trình

- **Git**: dự án solo, commit và push thẳng lên `main`, không mở PR. Commit chưa muốn đến tay người dùng thì thêm `[skip release]`; CI chỉ đọc commit cuối của lần push.
- **OpenSpec**: tính năng mới hoặc đổi hành vi thì bắt đầu bằng `/openspec-propose`, xong thì `/openspec-archive-change`. Sửa lỗi nhỏ, chỉnh asset thì làm thẳng. Hành vi hiện tại của các phần cốt lõi nằm ở `openspec/specs/`.
- **Ponytail**: plugin bật sẵn qua `.claude/settings.json`. `/ponytail-review` trước khi commit.
- **Graphify**: hỏi đồ thị trước khi đọc các file hàng nghìn dòng: `graphify callers NAME`, `callees NAME`, `outline ui_manager.gd`, `explain layout_changed`, `query "..."`. Nếu chưa có `graphify-out/` hoặc vừa sửa code, chạy `uv run tools/graphify_gd.py`. **Không chạy `graphify update .` hay `/graphify`**: graphify chưa đọc được GDScript nên phần code game trong đồ thị sẽ thiếu hoặc cũ đi mà không báo.
