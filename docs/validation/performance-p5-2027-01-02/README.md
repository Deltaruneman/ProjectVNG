# P5 · Khung đầu sau màn tải

## Nguyên nhân và thử nghiệm

Từ [P4](../performance-p4-2027-01-01/README.md) trên bản sao, Edge headless localhost, hồ sơ mới, 1280 × 720. Dùng cùng tuyến P0 và cờ cốt truyện, không dùng save cá nhân. Ghi thời gian đồng hồ thực. Các lượt truy vết can thiệp vào API vẽ nên phải kiểm lại bản xuất bình thường.

- Sau tín hiệu vào B1, [truy vết WebGL](raw/gl5.log) đếm 10 chương trình, 20 shader và 242 lần tạo buffer trong lần cập nhật đầu. Thời gian trong getShaderParameter khoảng 73 ms và getProgramParameter khoảng 16,8 ms, có thể gồm chờ driver. B2 tạo 220 buffer và không có đợt tạo shader tương tự. Không quy toàn bộ thời gian khung cho một nguyên nhân.
- [Đối chiếu Windows trước khi sửa](raw/track0.log) cho thấy lớp hiển thị xây 440, 406 và 125 mesh tường gần lúc trả điều khiển tại B1, B2, B3. Điểm lưu B1 và B2 khởi tạo thêm 2 sprite động, 26 đốm sáng, 2 vòng và một cột sáng. Việc gom vị trí trang trí sàn cũng chạy sau khi bỏ pause.
- [Thử 1](raw/gltrial1.log) dựng tường dưới màn che và vẽ thử Label3D. B1 giảm từ 186,1 xuống 130,9 ms, số chương trình mới giảm từ 10 xuống 5. [Thử 2](raw/gltrial2.log) thêm một số biến thể billboard từng khung, còn 5. [Thử 3](raw/gltrial3.log) tách thời điểm các phần hiệu ứng trong bản sao. Cả 5 chương trình đều xuất hiện trước âm báo, vòng sáng và sprite. Không giữ cách tách thời điểm hoặc các billboard thêm vào khi thử.
## Đo bản xuất không gắn công cụ truy vết

P4 và P5 đều dùng bản sao có scene đo P0, cùng cấu hình xuất, 720p. Mỗi bản xuất giữ đủ 5.426 mục Web, 5.415 mục Windows, không mất đường dẫn. Đo từ lúc chuyển quyền điều khiển tới khung tiếp theo. Thời gian tải tính riêng. Các mốc P4 lưu trước đó khác buổi, nên đây là các lượt đo mẫu trên cùng máy.

| Edge headless, hồ sơ mới | [P4](../performance-p4-2027-01-01/raw/p4web.log) | [P5](raw/p5web.log) |
|---|---:|---:|
| Tải B1 | 27,05 s | 26,16 s |
| Khung 1 / 2 khi vào B1 | 186,0 / 46,2 ms | 101,2 / 43,1 ms |
| Tải B2 | 2,14 s | 2,13 s |
| Khung 1 / 2 khi đi B2 | 76,8 / 37,8 ms | 32,2 / 31,9 ms |
| Khung >50 ms trong 6 đoạn lấy mẫu | 2 | 1 |
| Texture B1 / B2 | 723,58 / 799,40 MiB | 723,58 / 799,40 MiB |
| Castle giao chiến, FPS / p95 | 60,03 / 18,2 ms | 60,02 / 19,3 ms |

Khung đầu giảm khoảng 45,6% ở B1 và 58,1% ở B2. P5 vẫn còn khựng ở B1. P95 không cải thiện đồng đều. Các số cho trình duyệt đến từ Edge headless WebGL2 cục bộ, không tính thời gian truyền qua mạng hoặc tổng RAM các tiến trình trình duyệt.

| Windows, cache có sẵn | [P4 lần 2](../performance-p4-2027-01-01/raw/p4again.log) | [P5](raw/p5warm.log) |
|---|---:|---:|
| Tải B1 / B2 | 3,57 / 1,37 s | 3,48 / 1,38 s |
| Khung đầu vào B1 / đi B2 | 35,66 / 31,96 ms | 32,24 / 12,67 ms |
| Max trong sáu đoạn | 35,66 ms | 32,24 ms |
| Khung >50 ms | 0 | 0 |
| Texture B1 / B2 | 724,69 / 800,51 MiB | 724,69 / 800,51 MiB |
| Private Bytes khi đứng yên B1 | 1.408,82 MiB | 1.406,43 MiB |
| Đỉnh Private Bytes | 1.631,46 MiB | 1.621,66 MiB |
| Đỉnh Working Set | 1.077,97 MiB | 1.087,73 MiB |
| Castle giao chiến, FPS / p95 | 60,02 / 19,43 ms | 60,02 / 19,88 ms |

Lượt P4 có cache đầu tiên từng có khung 170,96 ms ở Castle. Cả P4 lần 2 và P5 không tái hiện. Không kết luận đã sửa lỗi giật ngẫu nhiên. [CSV P5](raw/p5warm.csv) lấy mẫu tiến trình mỗi khoảng 200 ms. Private Bytes giảm 9,8 MiB trong khi Working Set tăng 9,76 MiB ở đỉnh. Không có bằng chứng giảm thêm RAM ổn định trong P5. Không cộng texture, Private Bytes và Working Set.

Các đoạn vào B1, đứng yên, đi B1/B2/B3 và giao chiến đều không có khung bị pause. Castle có 4 địch và ghi nhận 14 lần tiếp xúc gây sát thương mỗi lượt. Trong 6 đoạn, số khung trên 33,3 ms/phút quy đổi lần lượt từ 7,05 xuống 5,28 trên Web và 1,76 xuống 0 trên Windows. Không cộng thời gian chuyển tầng hay mười lần thử riêng hiệu ứng boss vào sáu đoạn này.

## Kiểm tra tích hợp

- [fog_performance_check](raw/fog_check.log) đạt 41/41 trên Windows có hình với ArcanaFogPerf-P5. Kiểm việc cập nhật sương, khu vực ở xa và khôi phục layer khi quay lại.
- [web_performance_check](raw/loading_check.log) đạt 177/177 trên Windows native với ArcanaSceneLoading-20261128-ArcanaWebPerf-20261205-P5. Cảnh báo nạp icon.svg là tình huống thử cố ý, sau khi quay lại đã nhả pause và khóa chuyển cảnh. Tên bài có chữ Web nhưng phép đo trình duyệt thật nằm trong các log Edge.
- Cả hai dùng bản sao, fixed-fps 60, Dummy và APPDATA riêng. Không sửa kịch bản kiểm thử dự án. Không chạm save cá nhân.

## Cách chạy lại

1. Tạo hai thư mục thử tách save và shader theo [P0](../performance-p0-2027-01-01/README.md). Giữ các bước P1–P4. Để đối chiếu, dùng bản trước P5 của riêng ba tệp nêu trên. P4 đã có phần chuẩn bị shader ở floor_cracks.gd và checkpoint_save_vfx.gd. Không lấy thẳng hai tệp từ HEAD làm mốc P4. Không chạy scene đo trên dự án phát hành.
2. Xuất Web và Windows từ bản sao. Dùng web.cjs của P0 với hồ sơ mới, và measure.ps1 -Route short -WarmFrom win3 với cùng thư mục shader_cache Windows đã có của P0. Không dùng chung save. Đọc số liệu bằng các lệnh dưới đây từ thư mục P5. Mốc Windows đối chiếu dùng lần 2 có cache của P4, lần 1 của P4 cũng được lưu để thấy mức dao động.
3. Để xem số lần gọi WebGL, dùng trace-web.cjs thay cho web.cjs với cùng ba đối số là thư mục chứa web, tên lượt mới và đường dẫn Edge. Công cụ dừng sau B2, chỉ dùng để truy vết. Mỗi mục trong FRAME có số lần và tổng ms của hàm. Chỉ thu 230 ms đầu sau load_b1 và load_b2. Công cụ trong thư mục đã bỏ phần trích nội dung shader thăm dò lúc phát triển. Các tệp gl*.log giữ những dòng về khung và lệnh vẽ liên quan. Dòng SH5 và TEST5 ở các lượt tách hiệu ứng là mốc chẩn đoán trong bản sao, không có trong game.
4. Chép check-map.gd.txt và respawn.gd.txt ra ngoài dự án thử, đổi đuôi thành .gd. Dùng Godot với `--path <game> --rendering-method gl_compatibility --rendering-driver opengl3_angle --windowed --fixed-fps 60 --audio-driver Dummy --script <script> --log-file <log>`. Cần đường dẫn tuyệt đối, APPDATA và LOCALAPPDATA riêng, project dùng ArcanaP0-41a1730e. Với đối chứng check-map thay --path bằng --main-pack trỏ tới win/p0.pck của P4 và thêm `-- reference` cuối lệnh. Tệp track0.log là trích đoạn ghi node_added theo khung trong bản sao trước P5.

```powershell
node compare-map.cjs raw/ref_map.log raw/final_map.log
node ../performance-p0-2027-01-01/summarize.cjs ../performance-p4-2027-01-01/raw/p4web.log raw/p5web.log ../performance-p4-2027-01-01/raw/p4again.log raw/p5warm.log
```

## Giới hạn và hoàn tác

Chưa xác nhận trên thiết bị yếu, Web có giao diện, mobile, 1080p hoặc phiên dài 30 phút. Bài đo dùng tuyến ngắn để cô lập chi phí đổi tầng. Chưa chốt trần RAM, chưa có duyệt kết quả từ đội. Còn cảnh báo UID dự phòng BattleFX khi xuất và thông báo fallback task provider từ Edge. Cần truy vết phần khung B1 còn lại và thử lại tình huống giật Castle đã thấy ở một lượt P4. Nếu cần hoàn tác, bỏ phần dựng tường sớm, đưa thu thập tọa độ về sau hai bước vật lý và bỏ riêng nhãn Web của P5. Giữ nguyên phần chuẩn bị mesh của P3 và các thay đổi khác.
