# P1 · Vòng đời FSM, nhãn Skill Tree và HUD

## Phạm vi

Ba thay đổi so với [mốc P0](../performance-p0-2027-01-01/ket-qua.md) trên 41a1730e.

- `scripts/fsm/fsm.gd` gắn FSM làm con nội bộ của nhân vật. Khi đổi cha hoặc tạm đưa nhân vật ra khỏi cây, FSM vẫn đi cùng nhân vật. Khi giải phóng nhân vật, Godot thu hồi FSM. Giữ lớp Node và lời gọi cập nhật từ BaseCharacter. Không dùng tín hiệu thoát cây để hủy FSM.
- `ui/skill_tree_layout.gd` gắn nhãn mô tả vào bảng thưởng đang ẩn ngay từ khi dựng. Khi đưa nội dung và các dòng lựa chọn vào vị trí 2 và 3, nhãn tự nằm ở vị trí 4, phía trên hàng hành động. Không cần người chơi từng mở phần thưởng để giải phóng nhãn.
- `levels/stage.gd` bỏ lần tạo HUD dự phòng nếu Player đã có Hud. Trước đó PlayerHUD tự xóa bản trùng chỉ sau khi các node con đã dựng xong. Vẫn giữ HUD có sẵn ở Stage và nhánh dự phòng nếu thiếu cả hai.

## Cách thử lại

1. Theo [hướng dẫn P0](../performance-p0-2027-01-01/README.md) trên bản sao riêng. Đối chiếu nội dung ba tệp trên với bản cần đo. Dùng lại `probe.gd`, `probe.tscn`, `lifetime.gd`, `lifetime.tscn` của P0.
2. Chép lifetime_check.gd.txt thành lifetime_check.gd cạnh lifetime.gd. Dùng scene như probe.tscn, đổi script thành res://lifetime_check.gd. Chạy debug ANGLE, fixed-fps 60, Dummy trên bản sao với tên riêng ArcanaP0-41a1730e. Yêu cầu 82 kiểm tra, không lỗi script, đủ 10 mẫu LIFE và mốc end. Mỗi lần xem xét gồm số node ngoài cây, FSM con, số bảng kỹ năng, nhãn có cha, thứ tự chuyển qua lại hai lần và ID đã hết hiệu lực ở menu.
3. Để đo Windows, chỉ đóng gói probe.gd và probe.tscn cùng game. Loại các scene chẩn đoán khác khỏi bản đo, giữ nguyên preset của dự án chính. Tạo thư mục thử mới theo bố cục cũ, sao chép đúng shader_cache của win3 P0 vào vị trí nguồn cho `-WarmFrom win3`. Chạy measure.ps1 của P0 với `-Name p1warm -Route loops -WarmFrom win3`. Đọc lại bằng `node ../performance-p0-2027-01-01/summarize.cjs ../performance-p0-2027-01-01/raw/warm1.log raw/p1warm.log` từ thư mục này.
4. Kiểm tra hồi quy bằng bản sao riêng với tên người dùng thử `ArcanaVisualTrial-P1-ArcanaFeel1231-ArcanaWebPerf-20261205`. Chép actors_check.gd.txt thành tests/actors_check.gd và dùng scene gốc kiểu Node tương tự probe.tscn trỏ tới script đó. Chạy bài này với --headless. Chép các scene, script combat_feel_check, divine_powers_check và web_performance_check cùng arcane_weapons_z_check.gd từ tests gốc. Tách APPDATA mỗi lượt. Chạy ba bài có hình ANGLE fixed-fps 60, Dummy. Đọc kết quả tổng và lỗi script. Các lượt này chỉ kiểm chức năng.
5. Không ghi vào cache hoặc save chính. Không dùng các tệp thử làm scene mở đầu bản phát hành.

## Kết quả ngày 01/01/2027

Đã xác nhận lỗi tồn đọng trên đúng tuyến B1 → B2 → menu của P0 giảm từ 7, 14, 21 node ngoài cây còn 0, 0, 0 node sau ba lần về menu. Không có FSM hoặc nhãn cũ tồn tại tại mốc đối chiếu. [Lượt kiểm vòng đời](raw/p1life.log) đạt 82/82. [Năm scene địch](raw/actors-final.log) đều giữ FSM khi đổi cha và giải phóng khi xóa nhân vật. Hai lần đầu bài địch lỗi suy kiểu bool rồi gán script Node3D cho Node. Đã chỉnh bài thử, chạy lại headless và đọc đủ 5/5. Các bài có hình trên Windows đạt [chiến đấu 39/39](raw/p1-combat_feel_check.log), [quyền năng 51/51](raw/p1-divine_powers_check.log), [tải cảnh và cache 177/177](raw/p1-web_performance_check.log). Bài cuối chạy native, cố ý thử tải icon.svg làm cảnh. Còn cảnh báo UID BattleFX cũ.

### Đối chiếu 12 vòng

Windows release, Ryzen 7 8845H, Radeon 780M, ANGLE, 1280×720. Dùng lại cùng nguồn shader_cache, không đồng thời xuất game. Cả hai lượt chạy 12 vòng B2 → menu → nạp cùng dữ liệu → Continue B1 → gọi respawn, đứng yên 20 giây và lấy 10 giây cuối. p1warm kéo dài 363,64 giây. Số phần trăm tăng RAM so ba vòng 10–12 với 3–5 theo trung vị.

| Chỉ số | [P0 warm1](../performance-p0-2027-01-01/raw/warm1.log) | [P1 p1warm](raw/p1warm.log) |
|---|---:|---:|
| Đối tượng Godot tại vòng 1 → 12 | 12.289 → 12.476 | 12.254 → 12.255 |
| Node đang trong cây tại B1 | 3.084 | 3.087 |
| Tài nguyên tại B1 | 2.945 | 2.945 |
| Bộ đếm texture tại B1 | 1.150.261.262 byte | 1.150.261.262 byte |
| Private Bytes đỉnh | 2.199,50 MiB | 2.195,98 MiB |
| Private Bytes thay đổi | +1,28% | +3,17% |
| Working Set đỉnh | 1.960,91 MiB | 1.529,07 MiB |
| Working Set thay đổi | +3,80% | −2,13% |
| Castle F1, 4 địch, 14 lần hurt | 59,93 FPS | 60,03 FPS |

Ba node trong cây tăng thêm phù hợp với việc FSM giờ có cha trong màn B1. Không còn mức tăng 17 đối tượng mỗi vòng tại mốc thử. Mức cam kết bộ nhớ đỉnh gần như không đổi. Working Set bị ảnh hưởng bởi cách hệ điều hành quản lý trang nhớ, không suy tỷ lệ tiết kiệm RAM từ hai lượt. Private Bytes vẫn tăng. FPS đứng yên của p1warm giảm từ khoảng 60 xuống thấp nhất 42,37 ở vòng 7 và 55,17 ở vòng 12. Lượt P0 ban đầu xấp xỉ 60 FPS suốt 12 vòng. Cần tách vấn đề này khỏi kết quả vòng đời.

### Giới hạn

Thử riêng trên bản sao với cache shader mới, dựng tường sớm ở B1 vẫn mất khoảng 1,94 giây trong pha vẽ khung thứ hai. Thử riêng cập nhật bóng và ánh sáng trong khi tải vẫn mất khoảng 2,23 giây. Không giữ hai thử nghiệm này. Chưa xử lý khựng ở lần render đầu, dung lượng texture hay xác nhận mức giảm RAM toàn game. Chưa đo 30 phút, Web sau sửa, máy yếu, thiết bị thật hoặc chơi toàn chiến dịch. Không thay thời điểm trả điều khiển.

### Kiểm tra lại khi tốc độ dao động

Sau khi kết thúc các bài hồi quy, chạy liền nhau bản gốc [control2](raw/control2.log) rồi bản sửa [after2](raw/after2.log), dùng cùng nguồn shader_cache như lượt dài, mỗi bản một tiến trình, tùy chọn short. Có thể tính lại bằng summarize.cjs của P0 với hai đường dẫn log này.

| Đoạn | FPS gốc | FPS sửa | Đỉnh khung gốc / sửa |
|---|---:|---:|---:|
| Đi lại B1 | 50,43 | 40,28 | 40,41 / 56,26 ms |
| B2 | 49,35 | 58,63 | 64,14 / 55,66 ms |
| B3 | 51,68 | 59,11 | 45,72 / 33,98 ms |
| Castle F1 | 54,55 | 55,96 | 38,92 / 49,45 ms |

Cả bản gốc cũng xuống dưới 60 FPS. Ở lần thử ngắn B1 bản sửa có 4 khung vượt 50 ms khi đi lại. Chưa xác định nguyên nhân biến động, chưa loại trừ hồi quy. Trước khi xác nhận tốc độ cần lặp lại trên máy có tải nền ổn định và đảo thứ tự thử. Giữ bản sửa vì kết quả kiểm trực tiếp vòng đời tài nguyên, không công bố tăng FPS hay phần trăm giảm RAM.
