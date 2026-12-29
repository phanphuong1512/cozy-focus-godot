## MODIFIED Requirements

### Requirement: Danh sách nhạc
Nhạc SHALL chia thành các đĩa. Game SHALL phát lần lượt các bài của đĩa đang chọn rồi quay lại từ đầu đĩa, và SHALL nhớ đĩa, bài và trạng thái phát cho lần mở sau. Lần đầu mở game, bài SHALL được chọn ngẫu nhiên.

#### Scenario: Hết bài
- **WHEN** một bài kết thúc
- **THEN** bài kế tiếp trong đĩa bắt đầu sau một quãng nghỉ ngắn

#### Scenario: Phát ngẫu nhiên và lặp một bài
- **WHEN** người chơi bật phát ngẫu nhiên hoặc lặp một bài
- **THEN** bài kế tiếp là một bài khác bất kỳ trong đĩa, hoặc chính bài đó

## ADDED Requirements

### Requirement: Dừng và phát tiếp
Tạm dừng, tắt tiếng hoặc kéo âm lượng nhạc về 0 SHALL giữ nguyên chỗ đang nghe. Bấm phát SHALL luôn nghe thấy nhạc, kể cả khi đang tắt tiếng.

#### Scenario: Tạm dừng rồi phát tiếp
- **WHEN** người chơi tạm dừng rồi bấm phát
- **THEN** bài đang nghe chạy tiếp từ chỗ dừng
