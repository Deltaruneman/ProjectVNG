# P2 · Bộ nhớ vật liệu bản đồ khi xuất Windows và Web

## Phạm vi

Trên mốc 41a1730e cộng ba sửa đổi [P1](../performance-p1-2027-01-01/README.md), B1 giữ 22 texture của Medieval Village. Trong bản sao debug, đối chiếu các đường dẫn PNG đang có trong ResourceLoader sau khi vào B1 cho thấy 19 tệp 2048×2048, một tệp 1024×1024 và hai tệp 512×512. Đếm theo đường dẫn và kích thước chỉ để chọn nhóm thử.

Plugin xuất gói thu nhỏ một lần các vật liệu đúng 2048×2048 thuộc bốn loại BaseColor, Normal, Roughness và ORM của bộ này. Chúng dùng tọa độ UV trên lưới 3D. Mỗi ảnh còn 1/4 số texel. Chất lượng nén giữ ở 0,94. Đường dẫn, atlas sprite, ảnh giao diện, .import, mesh, va chạm và bản chạy trong editor không đổi. Muốn hoàn tác chỉ cần bỏ nhánh gọi shrink_x2 trong addons/web_pack/plugin.gd và xuất lại.

## Cách kiểm lại

1. Làm theo [quy trình P0](../performance-p0-2027-01-01/README.md) trên bản sao có save tách riêng. Giữ ba chỉnh sửa P1 cho cả hai lượt. Thư mục ref2 dùng plugin ở 41a1730e, p2 dùng plugin đã sửa. Giữ nguyên probe và danh sách tệp giữa hai lần xuất. Không đặt bài kiểm ảnh hoặc vật liệu vào gói. Mỗi thư mục cần game/project.godot để kiểm tra tên người dùng và win/p0.exe cùng win/p0.pck. Đặt bản Web mới ở p2/web/index.html.
2. Dùng Godot 4.7.2 với `--headless --main-pack <gói.pck> --script <đường dẫn tuyệt đối tới materials.gd> -- control` cho đối chứng. Đổi control thành after cho hai gói P2. Sao chép các tệp .gd.txt thành .gd trong thư mục thử ngoài game. Đọc 22 kích thước qua đúng đường dẫn res://.
3. Đo từng bản Windows bằng measure.ps1 của P0 với `-Trial <thư mục> -Name ref2 -Route short`, đổi tên thành p2 cho bản mới. Mỗi lần dùng thư mục shader mới. Không xóa cache hệ thống. Đo Web bằng web.cjs của P0 trong hồ sơ Edge mới, tên web2. Kiểm log bằng `node ../performance-p0-2027-01-01/summarize.cjs raw/ref2.log raw/p2.log raw/web2.log`.
4. Ảnh chụp tách khỏi lượt đo. Khởi động Godot với APPDATA và LOCALAPPDATA riêng cho mỗi bản, `--main-pack <gói Windows> --rendering-method gl_compatibility --rendering-driver opengl3_angle --windowed --fixed-fps 60 --audio-driver Dummy --script <shots.gd>`. Dùng cùng cache shader từ win3. Ở khung thứ 20 sau tải, lưu ảnh vào user://. So sánh bằng `--headless --script <diff.gd> -- <thư mục ảnh ref2> <thư mục ảnh p2>`. Ảnh chỉ nằm tại máy thử.

## Kiểm tài nguyên và hình ảnh ngày 01/01/2027

- Đối chứng Windows đạt [22/22](raw/ref2-win-p0.log) ở kích thước ban đầu. Hai gói mới [Windows](raw/p2-win-p0.log) và [Web](raw/p2-web-index.log) cùng đạt 22/22 khi đọc bằng Godot headless. Hai danh sách tệp Windows khớp đủ 5.415 đường dẫn, 19 tệp vật liệu giảm tổng cộng 3.391.679 byte. Dung lượng PCK đo thử từ 183.156.144 xuống 179.764.480 byte. Lần đối chiếu đầu dùng gói P1 cũ thừa thiếu 20 mục do ảnh thử Divine Powers nên đã loại, xuất lại đối chứng cùng đầu vào. Gói có probe, ảnh thử và video gốc nên không dùng kích thước này làm kích thước phát hành.
- Đủ bốn cặp ảnh 1280×720 ở cùng tọa độ [trước](raw/ref2-shots.log) và [sau](raw/p2-shots.log). Tỷ lệ điểm có ít nhất một kênh RGB lệch trên 8/255 ở B1, B2, B3, Castle lần lượt 0,437%, 0,476%, 0,058% và 0,050% theo [phép so sánh](raw/shots-diff.log). Bao gồm cả biến động hiệu ứng theo thời gian. Không thấy thiếu vật liệu rõ rệt ở các vị trí đã xem. Chưa kiểm cận cảnh, mọi phòng hoặc 1080p. Các vật liệu có thể giảm chi tiết khi phóng lớn.
- Còn cảnh báo UID BattleFX dùng đường dẫn thay thế. Lượt dò danh sách texture đầu tiên bị ký tự CR cuối dòng, đã tách lại đường dẫn và kiểm tra số lượng. Cả hai bản xuất mới hoàn tất, không thấy báo lỗi xuất hoặc bỏ qua xử lý ảnh do lỗi.

## Kết quả Windows

Ryzen 7 8845H, Radeon 780M, ANGLE, 1280×720. Working Set là bộ nhớ thường trú của tiến trình. Private Bytes là bộ nhớ riêng đã cam kết. Bộ đếm texture là số do renderer báo, không cộng với hai chỉ số kia. Lấy mẫu tiến trình khoảng 200 ms một lần.

| Bản | Đỉnh Working Set (MiB) | Đỉnh Private Bytes (MiB) | Vào B1 (s) | Khung chậm nhất ngay sau tải B1 (ms) | Vào Castle (s) |
|---|---:|---:|---:|---:|---:|
| ref2 | 1.480,98 | 2.038,81 | 18,76 | 1.921 | 7,24 |
| p2 | 1.356,93 | 1.799,11 | 18,69 | 2.278 | 8,09 |
| p2-b | 1.608,70 | 1.850,95 | 19,32 | 2.304 | 7,52 |
| ref2-b | 1.639,03 | 2.051,17 | 19,59 | 2.348 | 7,37 |

Đã đảo thứ tự ở cặp thứ hai. Để tính lại cả bốn lượt, thêm `raw/p2-b.log raw/ref2-b.log` vào lệnh tổng hợp. Mỗi cặp giảm 236 MiB bộ nhớ texture ở cả bốn cảnh, B1 từ 1.045,90 xuống 809,90 MiB. Đỉnh Private Bytes giảm 239,70 và 200,22 MiB. Đỉnh Working Set giảm 124,05 và 30,33 MiB. Hai cặp không đủ dự báo RAM trên máy khác.

Trong hai lượt P2, khi đi lại ở B1–B3 và chiến đấu tại Castle, FPS trung bình mỗi đoạn nằm trong khoảng 59,60–60,34. Không có khung quá 50 ms trong các đoạn này, p95 từ 17,86 đến 18,96 ms. Không suy ra tăng FPS. ref2-b có khung bất thường 6,43 giây khi đứng và 479 ms lúc đi ở B1, chưa xác định nguyên nhân. Tải Castle của P2 chậm hơn khoảng 0,85 và 0,15 giây. Chưa loại trừ hồi quy chuyển cảnh. Cả bốn lượt vẫn khựng rõ khi vào B1 lần đầu.

## Web và truy vết lần vẽ đầu

[web2](raw/web2.log) trên Edge headless ANGLE, localhost, hồ sơ riêng. Hoàn thành B1 → B2 → B3 → Castle, đủ lượt hiệu ứng và tiếp xúc trong trận. So với web1 của P0, bộ nhớ texture B1 giảm từ 1.044,79 xuống 808,79 MiB. P0 chưa có sửa P1 nên đây là đối chiếu tham khảo. Không đo RAM toàn bộ trình duyệt. B1 đi lại đạt 60,01 FPS, B2 58,45, B3 59,31, trận Castle 60,01. Hai khoảng đầu sau khi vào B1 là 814,5 và 2.753,2 ms. B2 và B3 vẫn có một khung trên 50 ms mỗi nơi, lần lượt 115,1 và 71 ms. Edge ghi cảnh báo nội bộ về task provider khi khởi động, không thấy lỗi script, shader hoặc lỗi trình duyệt trong log game.

Ở lượt chẩn đoán riêng trên gói Web cũ, dùng đồng hồ performance.now quanh WebGL2RenderingContext.getProgramParameter, chỉ ghi lần gọi trên 6 ms. Gắn mã nguồn theo shaderSource và attachShader để nhận diện nhóm vật liệu qua tên uniform và define. [Trích đoạn](raw/links-b1.log) bắt đầu sau load_b1, kết thúc khi ghi entry_phases_us. Có hai lần đợi 1.046 và 1.092 ms với vật liệu chiếu sáng có m_texture_roughness, lần sau có USE_INSTANCING. Đây là thời gian đợi lệnh WebGL đồng bộ, chưa xác định riêng chi phí GPU hoặc node bằng log này. Không đưa mã đo vào game.

## Chuẩn bị vật liệu vết nứt khi đang tải

Các lượt trên đo riêng bước thu nhỏ vật liệu. Bước sau sửa levels/objects/floor_cracks.gd. Trước đây sàn phải đợi hết pause và hai khung vật lý để tìm chỗ rải vết nứt. Giữ nguyên thời điểm đó cho raycast và rải vết nứt. Trong lúc tải, vẽ một lần mặt phẳng dùng chung vật liệu vết nứt rồi xóa sau khung đầu. Chỉ làm điều này với Stage có trong ROOM_BUDGET khi đang đổi cảnh và tạm dừng, bỏ qua headless. Nếu cần hoàn tác, bỏ đoạn tạo CrackWarmup.

- Đối chứng [stone0](raw/stone0.log) và thử nghiệm [stone1](raw/stone1.log) dùng Godot Windows debug với thư mục shader mới, chưa qua plugin xuất. Để lặp lại, sao chép probe.gd thành cold.gd và kết thúc ngay sau sample("entry") bằng cách in số node trong nhóm floor_cracks, số con của FloorCracks, kích thước _placed, gọi report("end") và get_tree().quit(). Dùng cold.tscn tương tự probe.tscn, ANGLE, 1280×720. Không dùng fixed-fps cho bước này.
- Thời gian tải B1 tăng từ 21,71 lên 23,59 giây. Hai khung đầu lần lượt từ 681 và 2.069 ms xuống 663 và 107 ms. Tổng thời gian từ yêu cầu đổi cảnh đến hết hai khung giảm từ 24,46 còn 24,36 giây trong cặp này. Khác biệt tổng nhỏ, lợi ích chính là giảm thời gian phải đợi sau khi đã thấy game. Vẫn còn khựng khung đầu. Hai lượt có cùng 39 vết nứt, 20 nhóm và không còn node con tạm.
- [Kiểm trực tiếp](raw/p2-check.log) bằng check.gd.txt đặt thành check.gd cạnh probe.gd, tạo check.tscn tương tự probe.tscn. Chạy ANGLE, fixed-fps 60, audio Dummy và shader cache win3. B1 → B2 → B3 → Castle → B1 đều chỉ có một frame_pre_draw với vật liệu tạm khi pause, đang tải và màn che có alpha bằng 1. Không còn instance tạm khi trao điều khiển. Lần lượt có 39, 41, 12, 31 và 39 vết nứt.

## Bản Windows gộp cả hai thay đổi

Đã đối chiếu nội dung năm tệp mã P1 và P2 trong bản sao, xuất lại với cùng danh sách 5.415 đường dẫn và chạy [combined](raw/combined.log) với [số liệu tiến trình](raw/combined.csv). Dùng cùng lệnh short của P0 với tên combined, không chép shader_cache. Thêm raw/combined.log vào lệnh tổng hợp. Đây là một lượt, không thay thế hai cặp đo riêng ở trên.

- B1 tải 21,90 giây. Hai khung đầu 650 và 100 ms, so với 623 và 1.921 ms ở ref2, 668 và 2.348 ms ở ref2-b. Tổng thời gian tới hết hai khung là 22,65 giây, so với 21,30 và 22,61 giây. Thời gian chờ chuyển vào màn tải, chưa chứng minh giảm tổng thời gian. Castle tải 7,78 giây.
- B1 dùng 809,90 MiB texture. Đỉnh Working Set 1.277,46 MiB, đỉnh Private Bytes 1.784,91 MiB. Đi B1/B2/B3 và đánh Castle đạt lần lượt 59,99 / 59,58 / 60,08 / 60,02 FPS. Bốn đoạn không có khung trên 50 ms, nhưng p95 còn 18,88–19,38 ms. Chưa đạt mục tiêu p95 ≤ 18 ms và hai khung đầu vẫn trên 50 ms.
- Chạy bài hồi quy trên bản sao ANGLE, fixed-fps 60, Dummy với tên người dùng thử ArcanaSceneLoading-20261128-ArcanaWebPerf-20261205, APPDATA tách riêng từng lượt. [web_performance_check](raw/p2-web_performance_check.log) native đạt 177/177. [scene_loading_check mới](raw/p2-scene_loading_check.log) và [đối chứng với floor_cracks.gd gốc](raw/ref2-scene_loading_check.log) cùng đạt bảy kiểm đầu rồi lỗi ba kiểm tra pause, Escape và nút về menu. Ảnh cục bộ lúc nhấn Escape ở bản mới vẫn hiển thị thoại Cổ Thư. Bài thử truy cập button.pressed khi button là null ở dòng 94, không có kết quả tổng dù tiến trình thoát 0. Không sửa bài cũ hay thay hành vi hội thoại để vượt kiểm tra.
- Chưa chạy lại Web sau khi thêm bước chuẩn bị vật liệu sàn. Chưa đo thiết bị di động, phiên 30 phút, toàn chiến dịch, chất lượng cận cảnh hoặc duyệt của nhóm.
