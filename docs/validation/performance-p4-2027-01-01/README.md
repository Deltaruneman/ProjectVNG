# P4 · Giảm bộ nhớ ảnh truyện giữa các trận

## Phạm vi và quyết định

Ở [P3](../performance-p3-2027-01-01/README.md), các script được giữ suốt phiên chơi có tham chiếu tới ảnh của nhiều chương. Sau khi đóng phim, cả 11 ảnh VN trong bài kiểm tra vẫn nằm trong cache.

- Giữ sẵn hai phông rừng và hầm mộ cùng hai bảng trang phục và thi triển phép. Đây là những ảnh hay dùng hoặc tốn thời gian nạp khi đổi hình.
- Mỗi đối tượng phát nạp những ảnh còn lại khi vẽ lần đầu, lưu tham chiếu theo đường dẫn và thả chúng khi đối tượng được giải phóng. Nơi khác còn dùng chung ảnh vẫn có thể giữ ảnh trong bộ nhớ Godot.
- Mười ảnh gồm orchard, awakening_hall, summit, void_halls, pact_scribe, pact_folio, void_knight, Necromancer_creativekind-Sheet, space_horizons và orbit_boss. Giữ tọa độ cắt, kích thước, đường dẫn tài nguyên, nhịp thoại, điều khiển, lưu và logic chiến đấu.
- Thử riêng bóng đèn cục bộ trên bản sao P3. Cả hai lượt có 220 tệp shader, tổng 27.478.430 byte và 1.096.705.840 byte texture tại entry. [Mặc định](raw/std4.log) tải B1 38,52 giây, [thử tắt lọc và atlas bóng đèn cục bộ](raw/pos4.log) mất 32,72 giây. Chưa đủ lượt để tách ảnh hưởng của cache và tải máy. Giữ nguyên cấu hình chiếu sáng.

## Chi phí hiển thị ảnh

[Bài đo](artcheck.gd.txt) trên Windows bằng Godot 4.7.2 ANGLE, 60 bước/giây, âm thanh Dummy, SubViewport 480 × 160. Đo thời gian thực từ lúc cập nhật cảnh tới frame_post_draw, trước khi đọc lại ảnh và băm dữ liệu pixel. Mỗi nhịp chỉ lấy một mẫu, chuyển liên tục không có khoảng chờ đọc thoại. Thời gian này không đại diện cho FPS khi chơi.

| Phiên bản | MiB texture đầu bài | p95 (ms) | Chậm nhất (ms) |
|---|---:|---:|---:|
| [P3](raw/artold.log) | 406,81 | 18,00 | 22,84 |
| [Thử hoãn cả 14 ảnh](raw/artfirst.log) | 316,11 | 50,84 | 78,76 |
| [Giữ lại 4 ảnh trong bài thử](raw/artheld.log) | 344,10 | 28,54 | 35,23 |
| [P4 xuất lại với 4 ảnh nạp sẵn](raw/artnew.log) | 344,10 | 32,40 | 46,67 |

Cả 131 mẫu P4 khớp mã cảnh và mã băm pixel 32 bit của P3, gồm 128 mã băm khác nhau. Sau 5 khung từ queue_free, cả bốn đối tượng StorySprites, ChapterArt, VoidArt, EndingArt đều trở về đúng 4/11 ảnh theo dõi. Bảy ảnh VN nạp theo nhu cầu đã rời cache. Khung chậm nhất P4 là echo của VoidArt. Nạp đồng bộ có thể làm khựng khi đổi hình, nhất là trên thiết bị yếu.

Kiểm tra danh mục gói P3 và P4 thấy đủ 5.415 mục Windows, 5.426 mục Web và đích nạp cho cả 10 đường dẫn. Trong 10 ảnh, 9 tệp nhị phân do plugin xuất lại có mã kiểm tra khác. [Đọc lại pixel](artpixels.gd.txt) bằng Godot Windows trên cả bốn gói cho cùng kích thước, định dạng và mã băm pixel của 10/10 ảnh. Trước khi nạp từng ảnh ở P4, chỉ space_horizons đã có trong cache. Bài này đọc gói Web bằng Godot native, không xác nhận hình ảnh trên trình duyệt.

## Tuyến chơi Windows

Ryzen 7 8845H, Radeon 780M, ANGLE, 1280 × 720. Hai cặp có cache chạy theo thứ tự P3, P4, P4, P3. Lượt P3 cache mới từ [lần đo trước](../performance-p3-2027-01-01/README.md) khác buổi. Mỗi lượt gồm vào B1, đứng yên, di chuyển B1, thử 5 hiệu ứng boss hai lần, đi B2, B3 và giao chiến Castle 12 giây với 4 địch, 14 lần nhận sát thương. Không tính thời gian chuyển tầng vào FPS.

| Cache, lượt | Tải B1 (s) | Texture B1 | Private B1 đứng yên | Đỉnh Private | Đỉnh Working Set |
|---|---:|---:|---:|---:|---:|
| Có, [P3 lần 1](raw/ref4.log) | 4,29 | 787,40 | 1.568,79 | 1.807,00 | 1.779,17 |
| Có, [P4 lần 1](raw/p4warm.log) | 4,28 | 724,69 | 1.485,30 | 1.838,77 | 1.472,74 |
| Có, [P4 lần 2](raw/p4again.log) | 3,57 | 724,69 | 1.408,82 | 1.631,46 | 1.077,97 |
| Có, [P3 lần 2](raw/ref4again.log) | 3,47 | 787,40 | 1.495,25 | 1.706,55 | 1.154,67 |
| Mới, [P3](../performance-p3-2027-01-01/raw/p3cold.log) | 22,08 | 787,40 | 1.526,88 | 1.769,46 | 1.266,21 |
| Mới, [P4](raw/p4cold.log) | 22,73 | 724,69 | 1.455,25 | 1.694,63 | 1.177,23 |

Bộ nhớ tính bằng MiB. Texture lấy từ Godot. Private Bytes là bộ nhớ riêng đã cam kết cho tiến trình. Working Set là các trang đang nằm trong RAM, có thể gồm bộ nhớ dùng chung. Hai cột đỉnh lấy từ CSV theo PID mỗi khoảng 200 ms, có thể bỏ sót đỉnh ngắn. Không cộng ba chỉ số với nhau.

Hai cặp có cache giảm 83,49 và 86,43 MiB Private Bytes khi đứng yên ở B1. Texture giảm 62,71 MiB ở B1 và B3, 50,32 MiB ở B2. Tại Castle lượt thứ hai giảm từ 874,88 xuống 812,16 MiB. Đỉnh Private Bytes tăng 31,77 MiB ở cặp đầu và giảm 75,09 MiB ở cặp sau. Chưa đủ bằng chứng về mức giảm đỉnh RAM ổn định hoặc cải thiện thời gian tải.

| Cache, lượt | FPS Castle | p95 Castle (ms) | Max Castle (ms) | Khung > 50 ms trong 6 đoạn | Max 6 đoạn (ms) | Khung > 33,3 ms/phút quy đổi |
|---|---:|---:|---:|---:|---:|---:|
| Có, P3 lần 1 | 59,94 | 18,69 | 33,22 | 3 | 65,80 | 7,04 |
| Có, P4 lần 1 | 58,53 | 19,02 | 170,96 | 4 | 170,96 | 12,33 |
| Có, P4 lần 2 | 60,02 | 19,43 | 22,01 | 0 | 35,66 | 1,76 |
| Có, P3 lần 2 | 60,03 | 19,43 | 22,43 | 0 | 36,45 | 1,76 |
| Mới, P3 | 60,03 | 19,36 | 22,42 | 0 | 41,05 | 3,52 |
| Mới, P4 | 60,02 | 19,34 | 23,61 | 0 | 47,95 | 3,52 |

Hai khung đầu ở P4 lần 1 mất 51,61 và 62,05 ms. Castle có hai khung 170,96 và 151,29 ms. Hai lượt P4 còn lại không tái hiện chúng. Chưa xác định nguyên nhân. P95 còn cao hơn mục tiêu 18 ms. Thời gian thực hiện từng hiệu ứng boss ghi riêng trong effects_ms ngoài sáu đoạn.

## Web

[Edge P3](../performance-p3-2027-01-01/raw/p3web.log) và [Edge P4](raw/p4web.log) dùng hồ sơ mới, headless trên localhost, khác buổi. Texture ở B1 giảm từ 786,29 xuống 723,58 MiB, ở Castle từ 873,77 xuống 811,05 MiB. Chưa đo tổng RAM trình duyệt. Tải B1 26,76 và 27,05 giây. Khung đầu B1 181,3 và 186 ms, khung đầu đi B2 63,6 và 76,8 ms. Cả hai lượt có hai khung trên 50 ms. Castle P4 đạt 60,03 FPS, p95 18,2 ms. Edge báo fallback task provider. Chưa xác nhận cải thiện độ mượt Web.

## Kiểm tra tích hợp và cách tái lập

- Ngày 02/01/2027, sau khi lượt đầu bị ngắt, chạy lại trên bản sao Windows có hình và dữ liệu riêng. [chapter_film_check](raw/chapter_film_check.log) đạt 175/175, gồm điều khiển khi đọc và bỏ qua cảnh, khôi phục pause và trang phục. [ending_check](raw/ending_check.log) đạt 51/51, gồm bảy kết thúc, phát lại, lưu và NG+. Còn cảnh báo UID BattleFX dùng đường dẫn dự phòng. Không thấy lỗi nạp ảnh trong hai lượt hoàn tất.
- Dùng [quy trình bản sao và hồ sơ riêng P0](../performance-p0-2027-01-01/README.md). Mốc P3 có các thay đổi trước P4. Để tái lập P3 từ bản sao P4 của lượt này, dùng riêng bốn script dialog của mốc 41a1730e trong thư mục thử. Giữ scene đo, phiên bản engine, cấu hình, driver, tài nguyên và tối ưu P1–P3 như nhau. Bản đo có scene khởi động riêng, không dùng để phát hành.
- Chạy measure.ps1 của P0 với tên riêng, -Route short. Lượt cache mới bỏ -WarmFrom. Lượt có cache dùng -WarmFrom win3 với cùng shader_cache Windows từ P0 cho cả hai bản. Tách APPDATA, LOCALAPPDATA mỗi lượt. Chạy web.cjs của P0 cho Web. Giữ log và CSV cùng tên.
- Chép artcheck.gd.txt và artpixels.gd.txt thành tệp .gd ngoài dự án thử. Với từng bài, chạy Godot từ thư mục win với `--main-pack <pck> --rendering-method gl_compatibility --rendering-driver opengl3_angle --windowed --fixed-fps 60 --audio-driver Dummy --script <script> --log-file <log>`. Dùng đường dẫn tuyệt đối, cùng shader cache như trên. Đặt tên log như trong raw, trong đó p3-pixelswin, p4-pixelswin, p3-pixelsweb, p4-pixelsweb là kết quả của artpixels. Lệnh compare-art bên dưới đọc hai log khung hình truyền vào và bốn log pixel trong raw.
- Thử nghiệm trung gian artfirst thay cả 14 preload bằng đường dẫn và dùng hàm lưu ảnh theo đối tượng. artheld dùng cùng gói thử nhưng giữ tham chiếu costumes, casting, forest_path, crypt trước khi đo. Hai lượt này dùng để chọn phạm vi. P4 cuối dùng preload sẵn có cho bốn ảnh đó.
- Với tests/chapter_film_check.tscn và tests/ending_check.tscn, dùng bản sao có tên và thư mục người dùng ArcanaVisualTrial-P4-ArcanaP0. Giữ nguyên bảo vệ save. Chạy Godot có hiển thị, ANGLE, fixed-fps 60, Dummy, giới hạn 11.500 khung mỗi lượt.

Từ thư mục P4 chạy lại hai lệnh dưới đây.

```powershell
node compare-art.cjs raw/artold.log raw/artnew.log
node ../performance-p0-2027-01-01/summarize.cjs raw/ref4.log raw/p4warm.log raw/p4again.log raw/ref4again.log ../performance-p3-2027-01-01/raw/p3cold.log raw/p4cold.log ../performance-p3-2027-01-01/raw/p3web.log raw/p4web.log
```

## Giới hạn và hoàn tác

Đợt này dùng tuyến ngắn để tách chi phí ảnh và kiểm tra lưu, điều khiển trong các cảnh bị ảnh hưởng. Chưa đo phiên 30 phút, máy yếu, mobile, 1080p hoặc chơi tay toàn tuyến. Chưa chốt trần RAM, máy đích hoặc có duyệt từ đội. Ưu tiên tiếp theo là truy vết hai khung chậm trên Web và đo nạp sớm trong khoảng chuyển cảnh cho VoidArt. Nếu cần hoàn tác, khôi phục riêng cách preload và truyền ảnh của dialog/story_sprites.gd, dialog/chapter_art.gd, dialog/void_art.gd và dialog/ending_art.gd, rồi xuất và đo lại.
