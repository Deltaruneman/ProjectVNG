# P3 · Khung đầu B1 và bộ nhớ biểu tượng

## Mục tiêu và cách làm

Bản [P2](../performance-p2-2027-01-01/README.md) đã chuẩn bị vật liệu sàn trong lúc tải. Trên Windows, lần vẽ đầu sau khi trao điều khiển vẫn mất 650 ms khi dùng thư mục shader mới. [Truy vết WebGL trước đó](../performance-p2-2027-01-01/raw/links-b1.log) có các biến lip, progress, opacity và alpha_scale. Đối chiếu với shader tại chasm.gdshader, checkpoint_save_vfx.gd, contact_shadow.gd cho thấy ba nhóm có khả năng gây chậm. Thời gian liên kết từng shader phụ thuộc trình điều khiển và thiết bị.

- Khi đổi tầng có pause và có hiển thị, Stage chuẩn bị vật liệu chasm ở các tầng dùng tường thấp, hai shader của checkpoint nếu có điểm lưu trong cây. Dùng mesh không đổ bóng, thu hồi sau lần vẽ đầu. Hệ số alpha của hai hiệu ứng thử bằng 0. Không gọi lưu, hồi máu, âm thanh hoặc camera.
- ContactShadow đặt sẵn mặt phẳng hiện có ở vị trí mục tiêu, opacity 0 trong khi tải. Vẫn cập nhật vị trí, độ đậm và độ dốc bằng raycast thật ở bước vật lý.
- FloorCracks dùng một MultiMesh một phần tử cho lần vẽ sớm. Trước đây chỉ vẽ MeshInstance3D dù vết nứt thật dùng MultiMesh. Không thay seed, raycast hoặc thời điểm rải vết nứt.
- Khi xuất Windows/Web, giới hạn cạnh dài của năm ảnh nút rời back, check, close, reset, warning ở 384 px. Ảnh nguồn, file nhập, ba ảnh 64 px, atlas, vùng chạm và mã UI không đổi. Các nút trong ui/bitmap_symbols.gd hiển thị mặc định ở 22–28 px, mũi tên ui/practice_hud.gd ở 38×31. Không áp dụng giới hạn cho mọi ảnh trong thư mục.

## Đối chứng cho từng thay đổi

Bản sao riêng theo [hướng dẫn P0](../performance-p0-2027-01-01/README.md) và [P2](../performance-p2-2027-01-01/README.md). Dùng cold.tscn như P2, kết thúc sau sample("entry") và mốc end. Godot 4.7.2 Windows ANGLE, 1280×720, mỗi lượt dùng APPDATA và LOCALAPPDATA mới. Thời gian là đồng hồ thực. Không xóa cache của hệ thống.

| Bản debug | Tải B1 | Khung 1 | Khung 2 |
|---|---:|---:|---:|
| [Mã P2](raw/base3.log) | 23,21 s | 680 ms | 110 ms |
| [Chuẩn bị checkpoint và bóng](raw/first3.log) | 24,13 s | 121 ms | 109 ms |
| [Thêm kiểu vẽ tường và vết nứt](raw/second3.log) | 24,19 s | 47 ms | 27 ms |

Hai bước thử đều thực hiện theo nhóm, không tách được phần đóng góp của từng shader. Mã cuối gom việc tạo và dọn vật liệu tạm của tường và checkpoint về Stage. Thử tường trong map_art.gd chỉ có ở bản sao. So sánh release dùng mã cuối.

## Tái lập bản xuất

Dùng cùng probe của P0, dữ liệu và cấu hình xuất thử P2. Tách thư mục P2 (combined) và P3 (p3). Kiểm tra năm tệp P3 trong bản sao khớp với mã cần đo. Giữ các bài thử ngoài gói, xuất Windows Desktop và Web bằng --export-release. Windows dùng measure.ps1 của P0 chế độ short không WarmFrom. Web dùng web.cjs với Edge headless, localhost và hồ sơ riêng từng lần. Không chạy đồng thời hai lượt đo.

Đọc lại bằng `node ../performance-p0-2027-01-01/summarize.cjs ../performance-p2-2027-01-01/raw/combined.log raw/p3cold.log raw/fullweb.log raw/p3web.log`. Dòng P0F entry ghi hai khoảng đầu theo micro giây. Số tải đo từ yêu cầu đổi cảnh đến khi bộ nạp trả quyền điều khiển. Bộ đếm texture của renderer không phải RAM của tiến trình. Working Set là bộ nhớ thường trú và Private Bytes là phần bộ nhớ riêng đã cam kết.

## Kết quả Windows 1280×720

Ryzen 7 8845H, Radeon 780M, ANGLE. So [combined của P2](../performance-p2-2027-01-01/raw/combined.log) với [p3cold](raw/p3cold.log). Các số đỉnh dùng cặp CSV cùng tên, lấy mẫu khoảng 200 ms. Cùng danh sách 5.415 đường dẫn. Thư mục thử có probe và các tệp chẩn đoán được tách khỏi bản phát hành.

| Chỉ số | P2 | P3 |
|---|---:|---:|
| Tải B1 đến khi trao điều khiển | 21,90 s | 22,08 s |
| Hai khoảng đầu | 650,05 / 100,11 ms | 39,80 / 27,77 ms |
| Đổi cảnh đến hết hai khoảng | 22,65 s | 22,15 s |
| Texture ở B1 | 809,90 MiB | 787,40 MiB |
| Đỉnh Working Set | 1.277,46 MiB | 1.266,21 MiB |
| Đỉnh Private Bytes | 1.784,91 MiB | 1.769,46 MiB |
| Tải Castle | 7,78 s | 7,84 s |

Trong lượt P3, không có khung trên 50 ms ở sáu đoạn lấy mẫu, gồm cả lúc vừa vào B1. Khi đi B1/B2/B3 và đánh Castle, FPS trung bình từng đoạn là 59,99 / 59,74 / 60,05 / 60,03. p95 còn 18,88–19,71 ms, cao hơn đích 18 ms. Không suy ra tốc độ ổn định ở mọi phòng, trong toàn thời gian chuyển cảnh hoặc trên cấu hình khác. Bước chuẩn bị chuyển một phần công việc sang màn tải. Chênh 0,50 giây tổng ở lần đo release này nhỏ so với dao động máy và lượt debug có tổng chờ tăng. Không kết luận tổng tải rút ngắn.

## Kiểm biểu tượng

Chép symbols.gd.txt thành symbols.gd ngoài game. Dùng Godot với APPDATA và LOCALAPPDATA riêng, `--main-pack <gói Windows> --rendering-method gl_compatibility --rendering-driver opengl3_angle --fixed-fps 60 --audio-driver Dummy --script <symbols.gd> -- control` cho P2. Thay control bằng after cho P3. Xem user://icons.png trong thư mục thử. [P2](raw/combined-symbols.log) và [P3](raw/p3-symbols.log) đọc đủ 8 ảnh. Bốn ảnh 1536×1024 còn 384×256, reset 1261×1247 còn 384×380, ba ảnh 64×64 giữ nguyên. Xem ảnh kết xuất thật trên nền tối ở 22, 28, 38 và 64 px, phân biệt được từng ký hiệu. Có thể thấy khác biệt ở viền khi phóng lớn. Không giả định cả năm ảnh đều nằm trong bộ nhớ ở mọi thời điểm.

## Kết quả Web

[Đối chứng Web P2 có vết nứt](raw/fullweb.log) và [bản P3](raw/p3web.log) dùng hồ sơ Edge mới. Cả hai đều đi hết tuyến, đủ hiệu ứng và có giao chiến thực trong bài tự động. Bản P2 trước khi chuẩn bị shader vết nứt từng mất 2.753 ms ở khung thứ hai. Đo lại sau P2 còn 138 ms.

| Chỉ số | P2 | P3 |
|---|---:|---:|
| Tải B1 | 26,14 s | 26,76 s |
| Hai khoảng đầu | 829,3 / 138,2 ms | 181,3 / 34,5 ms |
| Đổi cảnh đến hết hai khoảng | 27,10 s | 26,98 s |
| Texture B1 | 808,79 MiB | 786,29 MiB |
| Khung dài nhất khi đi B2 | 122,2 ms | 63,6 ms |
| Khung dài nhất khi đi B3 | 73,6 ms | 19,5 ms |
| Tải Castle | 9,18 s | 9,56 s |

Bản P3 còn một khung trên 50 ms khi vào B1 và một khi đi B2. Các đoạn đi B1–B3 và đánh Castle đạt 59,25–60,10 FPS. Màn tải dài hơn, chênh lệch tổng thời gian đến hết hai khoảng đầu chỉ 0,13 giây khi tính từ số chưa làm tròn. Không đo RAM tiến trình Edge. Edge báo lỗi nội bộ liên quan task provider khi khởi động cả hai lượt. Không thấy lỗi script hoặc shader trong log. Bài [kiểm kích thước Web](raw/webicons.log) dùng Godot --headless với --main-pack trỏ đến index.pck, symbols.gd và cờ after, đọc đúng 8/8. Đây là kiểm tài nguyên tách khỏi chạy game trên trình duyệt.

## Kiểm dưới màn tải và khi trả điều khiển

Đặt p3verify.gd.txt thành p3verify.gd cạnh symbols.gd, dùng cùng lệnh với bản P3 Windows và tên người dùng thử của P0. Script đi qua B1, B2, B3 và Castle, đọc trạng thái checkpoint B1 dưới màn tải, đếm vật liệu tạm và lần vẽ, kiểm bóng, vết nứt và hiệu ứng sau khi vào. Phiên kiểm không dùng để đo FPS. Lượt đầu đếm sai vòng sáng thứ hai do Godot đặt tên tự động khi trùng tên. Đã sửa bài thử nhận diện QuadMesh trong SaveBurstEffects theo trục mặt phẳng. Không sửa hiệu ứng để vượt kiểm tra.

[Kết quả](raw/p3verify.log) có 4, 4, 4 và 3 vật thể tạm, đều hiện dưới màn che khi pause trong đúng một khung rồi được giải phóng. Chưa ghi nhận checkpoint f1_start khi xem trước. Sau khi vào B1 đã ghi nhận điểm lưu và một đợt hiệu ứng gồm hai vòng, một cột sáng. Kiểm không đếm tổng số lần ghi tệp lưu hoặc đo âm thanh. Có 39, 41, 12 và 31 dấu trên sàn. Mặt phẳng bóng ở cả bốn cảnh tìm thấy sàn và trở về opacity 0,42. Đã xem ảnh B1, B3 cục bộ. Còn cảnh báo UID BattleFX khi xuất.

Để hoàn tác riêng P3, bỏ bước vẽ sớm ở Stage, checkpoint và bóng, đổi phần xem trước vết nứt về MeshInstance3D của P2, bỏ giới hạn 384 px cho năm ký hiệu rồi xuất lại. Giữ các thay đổi P1 và nhóm ảnh 2K của P2.

## Windows đã có cache và kiểm hồi quy

- [p3warm](raw/p3warm.log) và [CSV](raw/p3warm.csv) dùng measure.ps1 với -Name p3warm -Route short -WarmFrom p3cold. Chỉ sao chép shader_cache của lượt trước sang hồ sơ mới. Thêm raw/p3warm.log vào lệnh tổng hợp. B1 tải 3,58 giây, hai khung đầu 34,70 và 21,19 ms. Castle tải 1,27 giây. Không khung >50 ms trong sáu đoạn đo. Từng đoạn đi B1/B2/B3 và giao chiến đạt 59,54–60,08 FPS. Đỉnh Working Set 1.150,28 MiB, Private Bytes 1.708,19 MiB. Không so chênh lệch tải giữa cache có sẵn và cache trống như lợi ích riêng của thay đổi P3.
- [web_performance_check](raw/p3-web_performance_check.log) trên bản sao Windows native có hình, fixed-fps 60, Dummy, tên thư mục người dùng thử như P2, đạt 177/177. Có cảnh báo UID BattleFX và tình huống cố ý mở icon.svg như scene. Không chạy lại bài menu bị vướng hội thoại trong P2. Chưa chơi tay toàn tuyến, đo phiên dài 30 phút, xem 1080p, xác nhận trên mobile hoặc máy yếu. Chưa có xác nhận duyệt kết quả của đội.
