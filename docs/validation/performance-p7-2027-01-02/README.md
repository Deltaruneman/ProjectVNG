# P7 · Giảm khựng khi đổi người nói và kiểm tra RAM qua nhiều lần chuyển tầng

Ngày 02/01/2027, nhánh `feature/maptexture` trên nền `41a1730e` kèm P1–P6. Tất cả phép thử trong bản sao tách dữ liệu, không chạy generator, không sửa cache của dự án chính. Phạm vi của Lâm/Quân là trình bày cảnh truyện và kiểm tra bản đồ. Chưa có duyệt của đội.

## Đổi câu trong cảnh mở đầu

Mỗi lần chuyển người nói, `ChapterFilm._next()` thay vùng cắt đang hiển thị. Sau P6, `Faces.current()` chỉ nạp ảnh nguồn đúng lúc cần. Khi vùng cắt cuối cùng của người vừa nói bị thay, Godot có thể bỏ ảnh đó khỏi bộ nhớ. Đo bằng ID của `AtlasTexture.atlas` xác nhận 29 tài nguyên khác nhau trong 30 câu dù chỉ dùng hai đường dẫn.

P7 giữ tham chiếu đến ảnh nguồn gần nhất của từng người đã xuất hiện trong phim. Cách này cho phép bộ nạp Godot dùng lại ảnh. Vẫn tính lại biểu cảm và trang phục theo từng câu bằng `Faces.current()`. Không giữ ảnh của biểu cảm riêng lẻ. Khi kết thúc, bỏ qua hoặc rời cây, `_release()` xóa cả tham chiếu và ảnh đang hiển thị. Không cần thay đổi mã của `story_faces.gd`, dữ liệu thoại hay save.

| Số đo trên cùng kịch bản | [Trước](raw/before.txt) | [Sau](raw/after.txt) |
|---|---:|---:|
| Số ảnh nguồn khác nhau trong mỗi lượt đầy đủ | 29 | 2 |
| Trung vị 87 lần đổi câu, gồm lần đầu người thứ hai xuất hiện | 19,58 ms | 0,40 ms |
| P95 của 87 lần | 24,62 ms | 0,87 ms |
| Chậm nhất trong 87 lần | 46,00 ms | 23,39 ms |
| P95 từ câu 3 đến hết, 84 lần | 23,45 ms | 0,65 ms |
| Đỉnh texture lấy mẫu trong phim | 935,22 MiB | 937,22 MiB |
| Texture sau từng lần thoát, kể cả bỏ qua | 927,22 MiB | 927,22 MiB |

Đánh đổi thêm 2 MiB texture ở đỉnh lấy mẫu để tránh giải mã lại ảnh liên tục. Lần đầu chuyển sang nhân vật thứ hai vẫn mất 15,80–23,39 ms trong ba lượt đầy đủ. Đây là thời gian đồng bộ trong `_next()`, không bao gồm thời gian vẽ, khởi tạo câu đầu hay thời gian người chơi đọc. Không suy từ đây ra FPS toàn game. Lần đầu chạy cảnh, texture toàn tiến trình tăng từ 887,27 lên 927,22 MiB sau khi đóng ở cả hai bản. Hai đường dẫn chân dung đều rời cache, nhưng chưa phân loại hết phần tăng một lần 39,94 MiB. Mức này không tăng tiếp ở ba lượt sau.

### Cách kiểm lại

- Dùng bản sao P0 với hồ sơ `ArcanaP0-41a1730e`, APPDATA và LOCALAPPDATA tách biệt, sao chép shader cache từ win3 vào từng hồ sơ mới. Dùng Godot 4.7.2, ANGLE, Radeon 780M, 1280×720, âm thanh Dummy và `--fixed-fps 60`. Sao chép [bộ đo](check-portraits.gd.txt) ra tệp `.gd` ngoài thư mục game rồi truyền đường dẫn qua `--script`. Bản sau thêm `-- verify` để yêu cầu đúng một ID mỗi đường dẫn.
- Từ B1 chạy phim `opening` ba lượt 30 câu, lần thứ tư bỏ qua sau câu 3. Đợi bốn lần vẽ mỗi câu. Đo bằng `Time.get_ticks_usec()`, tính trung vị và phân vị theo hạng làm tròn lên, loại lượt bỏ qua khỏi thống kê thời gian. Kiểm ID, đường dẫn, vùng ảnh, trạng thái tạm dừng, giải phóng phim và `ResourceLoader.has_cached()` sau 12 khung. Cả hai lượt chạy báo 0 lỗi chức năng. Các tệp số đo lưu nguyên dòng RESULT và CHECK.
- [Tóm tắt hồi quy](raw/checks.txt) trên bản sao với hoạt ảnh lúc bắt đầu P7. Phim đạt 175/175 và giao diện nhân vật đạt 122/122. Bài bản đồ ban đầu đạt 59/61 khi thêm dấu vết. Vùng Space đầu tiên nhận đúng hành động M khi phim đang giữ pause và bản đồ bị ẩn. Bằng chứng này giải thích hai lỗi tái hiện được, chưa đủ để quy lỗi còn lại của lượt P6 cho mất focus.
- Trong `tests/navigation_presentation_check.gd`, kiểm phim vào vùng 0 thực sự ẩn bản đồ, phát tín hiệu nút bỏ qua, kiểm cờ xem phim và bản đồ hiện lại rồi kiểm M. Đồng bộ phép kiểm ẩn/hiện với khung vẽ vì bản đồ cập nhật trong `_process()`. Không bỏ điều kiện cũ. Kết quả 63/63, cả ba vùng mở bản đồ, ẩn khi hội thoại và khôi phục sau đó. Không thay đổi xử lý điều khiển trong game.


### Kiểm lại với hoạt ảnh mới

Trong lúc đo có cập nhật độc lập ở `dialog/story_sprites.gd` và `tests/chapter_film_check.gd`. Đã đồng bộ hai tệp này vào bản sao và đối chiếu mã của phim với bản làm việc. [Kết quả tích hợp](raw/integrated.txt) cho thấy vẫn đúng hai ID nguồn mỗi phim, trung vị 0,40 ms, P95 0,59 ms và tối đa 20,54 ms trên 87 lần. Texture đỉnh 921,22 MiB, sau khi đóng 911,22 MiB ở cả bốn lượt. Mức tăng so với trước lần mở đầu còn 23,95 MiB. Chênh lệch so với bộ số đo ban đầu có cả thay đổi hoạt ảnh, không ghi nhận là lợi ích riêng của P7.

Lượt kiểm phim với `--max-fps 60` báo `travel timeout garden` trước phần kiểm lời thoại. Đổi sang hồ sơ mới với `--fixed-fps 60` như lượt đầu và chạy lại cùng mã, kết quả 175/175. [Nhật ký](raw/checks.txt) giữ cả hai kết quả. Chưa kết luận nguyên nhân chậm khi tải Garden.

## Chạy lại tuyến và kiểm tra bộ nhớ

Dùng [bộ đo P0](../performance-p0-2027-01-01/probe.gd.txt) đã đối chiếu bản sao từng byte. Hai bản xuất đã có thay đổi P7 của ChapterFilm và cờ node nội bộ cuối P6. Xuất trước khi tích hợp thay đổi hoạt ảnh song song của StorySprites. Tuyến P0 bỏ qua hội thoại bằng các cờ truyện và thử theo thứ tự B1, B2, B3, Castle F1. Kết quả này đánh giá tổng thể bản đang phát triển. Lợi ích riêng của P7 được đo bằng bài đổi câu ở trên.

- Windows dùng ANGLE D3D11, Ryzen 7 8845H và Radeon 780M. Chạy [measure.ps1](../performance-p0-2027-01-01/measure.ps1) với `-Route loops -WarmFrom win3`. Ghi Private Bytes (bộ nhớ riêng đã cam kết) và Working Set (trang đang ở RAM, có thể dùng chung) mỗi khoảng 200 ms. Không cộng hai chỉ số này với bộ đếm texture của Godot.
- Web dùng [web.cjs](../performance-p0-2027-01-01/web.cjs) và Edge headless, hồ sơ mới trên localhost. [summarize.cjs](../performance-p0-2027-01-01/summarize.cjs) kiểm tổng thời gian các khung, số khung và điều kiện giao chiến. Không đo RAM toàn trình duyệt.
- Bản Windows được yêu cầu 1920×1080 ở bốn lượt ngắn dùng `-Route short -WarmFrom win3 -FullHD`. Thứ tự 100%, 75%, 75%, 100%. Hai lượt 75% chỉ đổi `render_scale=0.75` trong phần `[settings]` của `user://settings.cfg` với `[meta]` có `version=1` ở hồ sơ riêng. VSync bật, MSAA tắt, không đặt trần FPS. Xem kích thước thực trong bảng. Không sửa cấu hình người chơi.
- Máy có tiến trình RobloxPlayerBeta lúc lấy mẫu nền Windows, tải CPU tổng 23,35–29,75% ở năm mốc 13:22:47 đến 13:22:56. Không đo mức sử dụng GPU riêng từng tiến trình. Chạy một lượt cho mỗi tuyến 720p và Web, hai lượt cho mỗi mức kết xuất 1080p. Không coi số đo giữa các buổi là cặp kiểm soát, chưa kết luận độ mượt khi máy rảnh.


### 12 vòng trên Windows

[Khung hình và tài nguyên](raw/p7loops.log) · [1.653 mẫu bộ nhớ](raw/p7loops.csv). Tổng 356,55 giây, 1280×720. Mỗi vòng đi B2 → menu → Continue B1 → hồi sinh B1, đợi 10 giây rồi lấy trung vị 10 giây tiếp. Tất cả mốc cùng vị trí, không di chuyển, không bị đánh hay tạm dừng. Bỏ hai vòng làm nóng.

| Chỉ số ở B1 | Trung vị vòng 3–5 | Trung vị vòng 10–12 | Thay đổi |
|---|---:|---:|---:|
| Private Bytes | 1.541,77 MiB | 1.563,73 MiB | +1,42% |
| Working Set | 1.475,33 MiB | 1.407,37 MiB | −4,61% |
| Đối tượng / node / tài nguyên | 12.122 / 2.984 / 2.905 | 12.122 / 2.984 / 2.905 | 0 |
| Texture | 662,56 MiB | 662,56 MiB | 0 |

- Cả 12 mốc đều có cùng số đối tượng, node, tài nguyên và byte texture. Trên [mốc P0](../performance-p0-2027-01-01/ket-qua.md) từng tăng 17 đối tượng mỗi vòng. Private Bytes vẫn tăng 21,96 MiB giữa hai nhóm dù dưới ngưỡng 5%. Chưa xác định phần tăng này sẽ dừng ở đâu trong phiên dài hơn.
- Khoảng giây 329,77, gần hết vòng 11, Working Set giảm từ 1.397,37 xuống 778,12 MiB trong khi Private Bytes giữ 1.563,31 MiB. Trung vị vòng 12 chỉ còn 806,30 MiB. Chưa xác định nguyên nhân. Không quy phần giảm đột ngột này cho thay đổi game.
- Đỉnh Private Bytes đạt 1.723,49 MiB và Working Set đạt 1.629,20 MiB. [Mốc P0](../performance-p0-2027-01-01/ket-qua.md) cùng tuyến từng có đỉnh tương ứng 2.199,50 MiB và 1.960,91 MiB. Hai lượt khác buổi, khác tải nền và bao gồm nhiều đợt sửa.
- Đo hiệu ứng gọi thử tại B1. Năm lượt đầu tạo hiệu ứng mất 9,80–22,06 ms cho bước chuẩn bị, lần thứ hai 0,27–0,55 ms. Bài này không giao chiến với Chronos. Cần đo tại đúng đấu trường trước khi quyết định nạp sớm hay kéo dài thời gian giữ hiệu ứng.

### Kết quả từng đoạn

#### Windows 720p · kích thước (1280, 720) · kết xuất 100%

[Khung hình](raw/p7loops.log) và [bộ nhớ](raw/p7loops.csv). Đỉnh Private Bytes 1723,49 MiB, Working Set 1629,20 MiB.

Tải B1, B2, B3 và Castle lần lượt mất 6,19 s, 1,81 s, 1,01 s và 2,09 s.

| Đoạn | FPS | P95 ms | P99 ms | Max ms | >33,3 ms | >50 ms | Texture MiB |
|---|---:|---:|---:|---:|---:|---:|---:|
| Vào B1 | 49,14 | 35,94 | 47,52 | 48,84 | 10 | 0 | 607,03 |
| Đứng B1 | 55,53 | 25,62 | 33,44 | 38,30 | 3 | 0 | 607,03 |
| Đi B1 | 45,55 | 34,49 | 45,94 | 53,58 | 16 | 1 | 607,03 |
| Đi B2 | 48,96 | 40,11 | 54,67 | 56,14 | 16 | 3 | 681,79 |
| Đi B3 | 54,65 | 28,29 | 34,54 | 36,76 | 5 | 0 | 630,44 |
| Đánh tại Castle | 58,22 | 26,21 | 32,79 | 41,20 | 6 | 0 | 701,43 |

#### Web · kích thước (1246, 623) · kết xuất 100%

[Khung hình](raw/p7web.log)

Tải B1, B2, B3 và Castle lần lượt mất 48,31 s, 2,72 s, 1,48 s và 15,75 s.

| Đoạn | FPS | P95 ms | P99 ms | Max ms | >33,3 ms | >50 ms | Texture MiB |
|---|---:|---:|---:|---:|---:|---:|---:|
| Vào B1 | 39,65 | 36,20 | 115,10 | 134,10 | 10 | 2 | 605,93 |
| Đứng B1 | 51,16 | 27,10 | 34,10 | 36,10 | 3 | 0 | 605,93 |
| Đi B1 | 45,92 | 31,70 | 34,30 | 39,20 | 5 | 0 | 605,93 |
| Đi B2 | 45,93 | 30,70 | 46,80 | 49,90 | 6 | 0 | 680,69 |
| Đi B3 | 50,18 | 28,40 | 41,50 | 61,80 | 5 | 1 | 629,33 |
| Đánh tại Castle | 53,86 | 30,80 | 34,50 | 45,90 | 12 | 0 | 700,32 |

#### Windows 100% lượt 1 · kích thước (1920, 1080) · kết xuất 100%

[Khung hình](raw/p7full.log) và [bộ nhớ](raw/p7full.csv). Đỉnh Private Bytes 1699,24 MiB, Working Set 1572,44 MiB.

Tải B1, B2, B3 và Castle lần lượt mất 4,93 s, 1,60 s, 0,96 s và 1,63 s.

| Đoạn | FPS | P95 ms | P99 ms | Max ms | >33,3 ms | >50 ms | Texture MiB |
|---|---:|---:|---:|---:|---:|---:|---:|
| Vào B1 | 49,89 | 32,46 | 41,74 | 44,89 | 6 | 0 | 621,66 |
| Đứng B1 | 55,98 | 27,25 | 36,25 | 45,01 | 5 | 0 | 621,66 |
| Đi B1 | 57,50 | 25,13 | 31,93 | 45,78 | 2 | 0 | 621,66 |
| Đi B2 | 60,11 | 18,28 | 20,01 | 23,91 | 0 | 0 | 696,38 |
| Đi B3 | 60,12 | 17,90 | 19,24 | 19,75 | 0 | 0 | 645,18 |
| Đánh tại Castle | 59,61 | 20,10 | 24,58 | 35,84 | 1 | 0 | 716,18 |

#### Windows 75% lượt 1 · kích thước (1920, 1080) · kết xuất 75%

[Khung hình](raw/p7scale.log) và [bộ nhớ](raw/p7scale.csv). Đỉnh Private Bytes 1680,74 MiB, Working Set 1492,18 MiB.

Tải B1, B2, B3 và Castle lần lượt mất 8,55 s, 1,88 s, 1,04 s và 2,61 s.

| Đoạn | FPS | P95 ms | P99 ms | Max ms | >33,3 ms | >50 ms | Texture MiB |
|---|---:|---:|---:|---:|---:|---:|---:|
| Vào B1 | 25,99 | 56,44 | 74,59 | 74,59 | 54 | 7 | 630,56 |
| Đứng B1 | 31,33 | 45,70 | 52,07 | 52,21 | 51 | 4 | 630,56 |
| Đi B1 | 33,75 | 41,02 | 47,68 | 49,83 | 51 | 0 | 630,56 |
| Đi B2 | 35,63 | 39,77 | 44,80 | 45,34 | 23 | 0 | 705,27 |
| Đi B3 | 38,43 | 34,71 | 36,60 | 39,64 | 14 | 0 | 654,08 |
| Đánh tại Castle | 37,73 | 38,14 | 43,40 | 45,20 | 55 | 0 | 725,08 |

#### Windows 75% lượt 2 · kích thước (1920, 1080) · kết xuất 75%

[Khung hình](raw/p7scale2.log) và [bộ nhớ](raw/p7scale2.csv). Đỉnh Private Bytes 1682,55 MiB, Working Set 1566,70 MiB.

Tải B1, B2, B3 và Castle lần lượt mất 7,47 s, 1,83 s, 0,97 s và 2,62 s.

| Đoạn | FPS | P95 ms | P99 ms | Max ms | >33,3 ms | >50 ms | Texture MiB |
|---|---:|---:|---:|---:|---:|---:|---:|
| Vào B1 | 26,10 | 55,23 | 70,02 | 70,02 | 52 | 9 | 630,56 |
| Đứng B1 | 26,15 | 50,48 | 57,35 | 61,92 | 91 | 8 | 630,56 |
| Đi B1 | 26,59 | 53,19 | 57,61 | 67,19 | 102 | 16 | 630,56 |
| Đi B2 | 35,17 | 39,44 | 45,13 | 50,39 | 23 | 1 | 705,27 |
| Đi B3 | 40,85 | 29,94 | 39,91 | 43,29 | 5 | 0 | 654,08 |
| Đánh tại Castle | 36,99 | 37,90 | 44,41 | 48,51 | 52 | 0 | 725,08 |

#### Windows 100% lượt 2 · kích thước (1920, 1080) · kết xuất 100%

[Khung hình](raw/p7full2.log) và [bộ nhớ](raw/p7full2.csv). Đỉnh Private Bytes 1724,46 MiB, Working Set 1643,07 MiB.

Tải B1, B2, B3 và Castle lần lượt mất 5,20 s, 1,54 s, 0,87 s và 1,53 s.

| Đoạn | FPS | P95 ms | P99 ms | Max ms | >33,3 ms | >50 ms | Texture MiB |
|---|---:|---:|---:|---:|---:|---:|---:|
| Vào B1 | 59,04 | 24,14 | 41,06 | 41,06 | 2 | 0 | 621,66 |
| Đứng B1 | 60,01 | 21,20 | 23,10 | 25,86 | 0 | 0 | 621,66 |
| Đi B1 | 59,70 | 20,56 | 25,24 | 32,05 | 0 | 0 | 621,66 |
| Đi B2 | 60,17 | 18,36 | 21,68 | 24,46 | 0 | 0 | 696,38 |
| Đi B3 | 60,05 | 17,56 | 19,95 | 24,75 | 0 | 0 | 645,18 |
| Đánh tại Castle | 59,63 | 19,46 | 23,53 | 40,47 | 3 | 0 | 716,18 |

### Cài đặt đề xuất trên máy thử

Giữ tỷ lệ kết xuất 3D 100% tại 1920×1080, VSync bật và MSAA tắt. Đây là hai cấu hình cục bộ chỉ khác tỷ lệ kết xuất. Không thử thay VSync hoặc MSAA để kết luận hiệu quả riêng của hai tùy chọn đó.

| So sánh trên sáu đoạn, không tính màn tải | 100% | 75% |
|---|---:|---:|
| Tổng số khung trên 50 ms theo lượt | 0 và 0 | 11 và 34 |
| FPS khi đi B1 | 57,50 và 59,70 | 33,75 và 26,59 |
| FPS khi đánh tại Castle | 59,61 và 59,63 | 37,73 và 36,99 |
| P95 lúc đánh tại Castle | 20,10 và 19,46 ms | 38,14 và 37,90 ms |
| Texture B1 | 621,66 MiB | 630,56 MiB |

Đỉnh Private Bytes khi dùng 75% thấp hơn trong các lượt này, song không bù được độ trễ tăng. Dù đổi thứ tự, tỷ lệ 75% vẫn chậm hơn ở cả hai lượt. Chưa xác định nguyên nhân ở bộ kết xuất hoặc tải nền. Không suy rộng sang máy khác hoặc khẳng định 1080p tốt hơn 720p vì lượt 720p khác thời điểm và thời lượng.

## Giới hạn và kiểm tra tiếp theo

- Windows dùng hồ sơ shader của win3. Không đo lại khởi động với shader cache trống. Lần xuất Windows đầu trỏ đến APPDATA của lượt thử phim, thiếu export template. Đã đưa về hồ sơ xuất thử P0 và xuất thành công cả hai nền tảng. Vẫn có cảnh báo UID BattleFXFree dùng đường dẫn dự phòng ở bản chạy Godot.
- Web có hai khoảng đầu sau tải B1 là 134,1 và 115,1 ms. Trong khoảng đầu, các phần trước vẽ, vẽ và sau vẽ lần lượt mất 46,5, 35,1 và 52,5 ms. Lần này không đếm biên dịch WebGL. Không thể kết luận biên dịch shader quay trở lại hoặc thay đổi chân dung gây chậm. Ưu tiên đo lại lúc máy rảnh, kèm dấu vết khi tải B1 và Castle.
- Chưa xác nhận P95 ≤ 18 ms và P99 ≤ 25 ms trên mọi đoạn. Cần phiên 30 phút để kiểm mức tăng bộ nhớ riêng, chạy trên máy yếu, điện thoại thật, đo RAM trình duyệt và chơi tay toàn chiến dịch. Cần kiểm lại lần đầu nạp chân dung và lần hết thời gian tại Garden.
- Hoàn tác riêng P7 bằng cách bỏ trường `_portrait_sheets` và phần giữ, xóa ảnh trong `_next()` và `_release()` ở ChapterFilm, khôi phục hai dòng gán ảnh của P6. Nếu cần hoàn tác bài thử, chỉ gỡ phần kiểm phim vào vùng và đồng bộ khung sau hội thoại ở `tests/navigation_presentation_check.gd`. Giữ các sửa đổi P1–P6, hoạt ảnh và công việc khác.
