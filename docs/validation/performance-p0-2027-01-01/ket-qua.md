# Kết quả P0 · Khựng khi vào B1 và bộ nhớ trong game

**Ưu tiên lần vẽ đầu tiên sau màn tải B1.** Trên máy thử, hai khung đầu có thể chiếm gần ba giây, dù sau đó đoạn đi lại trong B1 đạt xấp xỉ 60 FPS. Dùng lại cache shader của chính bản thử làm giảm mạnh hai khoảng này. Đây là phép đối chứng để chọn hướng thử, chưa có thay đổi hiệu năng trong bản game chính.

## B1 khi bắt đầu từ tiến trình mới

| Lượt | Cache shader của dự án | Yêu cầu đổi cảnh → trả điều khiển | Khoảng đầu sau đó | Khung thứ hai |
|---|---|---:|---:|---:|
| win1 | Trống | 22,03 s | 671 ms | 2.320 ms |
| win2 | Trống | 19,75 s | 662 ms | 2.170 ms |
| win3 | Trống | 20,39 s | 642 ms | 2.175 ms |
| warm1 | Sao chép riêng shader_cache từ win3 | 3,91 s | 70 ms | 39 ms |
| web1 | Hồ sơ Edge mới | 26,61 s | 899 ms | 2.575 ms |

- Godot 4.7.2, GL Compatibility, máy AMD Ryzen 7 8845H, Radeon 780M, driver 32.0.32031.5009. Windows release ANGLE 1280×720, VSync bật, render scale 1. Web release một luồng, Edge 159.0.4402.78 headless WebGL2 localhost, yêu cầu cửa sổ 1280×720, vùng thực 1246×623. Đây là phép đo chuyển cảnh trong game, không tính tải trang hay phim mở đầu. Cache trống chỉ nói về thư mục thử, không kiểm soát cache tầng hệ điều hành hoặc driver.
- win3 và warm1 chạy cùng gói. Khung thứ hai mất lần lượt 2.151,9 và 18,6 ms từ frame_pre_draw đến frame_post_draw. Trên web1 khoảng này là 2.540,9 ms, trình duyệt ghi khoảng cách rAF tối đa 2.598,8 ms trong pha tương ứng. Chưa tách thời gian biên dịch shader, tải texture lên GPU, chờ driver và các việc khác bên trong giai đoạn vẽ. Mẫu đầu sau chuyển cảnh bắt đầu khi bộ nạp trả điều khiển.
- win1 và win2 dùng phiên bản bộ đo trước khi thêm tín hiệu vẽ và lưu bản tham chiếu cho vòng lặp. win3 kết thúc sớm trong vòng 2 dù mã thoát 0. Chỉ sử dụng các sự kiện đầu đã ghi trọn vẹn của win3 cho đối chứng, loại khỏi đánh giá phiên hoàn chỉnh. Chưa rõ nguyên nhân thoát.
- Đo trên dữ liệu thử đã bỏ qua hướng dẫn. Cần tái hiện khi Chơi mới và Tiếp tục từ menu trên bản phát hành thông thường trước khi suy ra mọi người chơi đều gặp hiện tượng này.

## Các đoạn chơi ngắn

| Tình huống | Windows win1 / win2 · FPS | Windows p99 / đỉnh tệ nhất giữa hai lượt | Web web1 · FPS | Web p99 / đỉnh |
|---|---:|---:|---:|---:|
| Đứng B1, 5 giây | 60,07 / 60,01 | 21,51 / 23,05 ms | 59,70 | 23,80 / 32,40 ms |
| Đi lại B1, 6 giây | 59,87 / 60,02 | 22,93 / 25,27 ms | 59,69 | 24,80 / 26,00 ms |
| B2 ngay sau tải, 4 giây | 59,58 / 59,39 | 21,61 / 48,13 ms | 57,51 | 32,40 / 135,70 ms |
| B3 ngay sau tải, 4 giây | 60,05 / 60,11 | 20,02 / 21,43 ms | 59,32 | 19,00 / 80,70 ms |
| Castle F1, 12 giây | 60,01 / 60,02 | 21,39 / 25,81 ms | 60,03 | 20,50 / 27,50 ms |

Cả hai đỉnh Web ở B2 và B3 đều rơi vào mẫu đầu sau màn tải. Nhiều đoạn chưa đạt đích p95 ≤ 18 ms. B3 có dịch chuyển khi đặt nhân vật nên không suy tốc độ đi từ tổng quãng đường. Castle F1 có **4 địch** trong phòng tiệc và 14 lần nhận tín hiệu hurt mỗi lượt. Kịch bản khác mẫu lịch sử 6 địch. Không so trực tiếp tốc độ hai phiên bản.

Thử riêng năm đòn boss mới trên B1, win1 và win2 mất 5,42–12,21 ms tạo hình lần đầu, dưới 0,25 ms khi lặp. Khoảng đến khung kế tiếp ở lần đầu tối đa 23,29 ms trên hai lượt này, 30,60 ms trên web1. Cần đo thêm khi có AI và nhiều chiêu chồng nhau. Việc nạp cả năm hiệu ứng ở mọi màn chưa có căn cứ.

## Bộ nhớ

Đỉnh Windows win1 / win2 trên toàn tiến trình đạt 1.535 / 1.468 MiB Working Set và 2.051 / 2.036 MiB Private Bytes. Riêng đoạn đi lại B1 có trung vị Working Set 1.378 / 1.317 MiB và Private Bytes 1.808 / 1.805 MiB. Bộ đếm texture do Godot báo khoảng 1.046 MiB ở B1, tăng khoảng 22,25 MiB sau khi thử cả năm hiệu ứng. Các chỉ số có thể chồng lấn. Không cộng chúng và không suy ra mức VRAM vật lý. Web chưa đo RAM.

### Chuyển cảnh và hồi sinh liên tục trên Windows

warm1 kéo dài 349,66 giây từ đầu bộ đo, hoàn tất 12 vòng. Mỗi vòng trở lại tọa độ (13,0, 0,952752, 15,0) tại B1, đứng yên, không pause, không nhận đòn. Dùng 10 giây cuối, bỏ hai vòng làm nóng. So trung vị của ba vòng đầu và ba vòng cuối trong 10 vòng còn lại.

| Chỉ số | Vòng 3–5 | Vòng 10–12 | Thay đổi |
|---|---:|---:|---:|
| Working Set | 1.645,53 MiB | 1.708,07 MiB | +3,80% |
| Private Bytes | 1.997,63 MiB | 2.023,11 MiB | +1,28% |
| Số đối tượng Godot | 12.340 | 12.459 | +119 |

Đỉnh toàn phiên đạt 1.960,91 MiB Working Set và 2.199,50 MiB Private Bytes. Suốt 12 mốc đối chiếu, cây có 3.084 node, 2.945 tài nguyên, bộ đếm texture 1.150.261.262 byte. Số đối tượng từ 12.289 đến 12.476, thêm đúng 17 sau mỗi vòng. Private Bytes tăng qua từng mốc. **Chưa thể coi bộ nhớ đã ổn định**, dù mức tăng tương đối dưới 5%. Không suy dung lượng từng đối tượng hoặc mức tăng dài hạn từ phép đo này.

## Bằng chứng về node ngoài cây cảnh

Chạy riêng Godot 4.7.2 bản debug, ANGLE, fixed-fps 60, âm thanh Dummy. Bộ đo chỉ giữ ID và đường dẫn. Bắt đầu với 0 node ngoài cây, đi B1 → B2 → menu ba lần, lấy mẫu sau 6 khung mỗi lần tải. Trong [log vòng đời](raw/life3.log), khi về menu số người chơi còn sống luôn bằng 0 nhưng số node ngoài cây lần lượt là **7, 14, 21**. Các ID mới khớp với ba nhóm dưới đây.

- 6 FSM người chơi, một mỗi lượt vào B1 hoặc B2. `scenes/player/player.gd:306` tạo FSM, `scripts/fsm/fsm.gd` kế thừa Node. Sáu ID FSM vẫn hợp lệ sau khi ID nhân vật tương ứng mất hiệu lực.
- 3 FSM của TrainingDummy ở B1. `scenes/enemies/training_dummy.gd` gọi khởi tạo của `scenes/enemies/crab/barrel.gd:7`. Bài đo thấy đúng đường dẫn của hình nộm khi FSM được tạo.
- 12 Label khớp ID của `_reward_detail` trong `ui/skill_tree_layout.gd:1921`. Mỗi màn có một SkillTree dưới Player/Hud và một dưới Hud mà `levels/stage.gd:24–25` tạo thêm. HUD trùng được xếp lịch xóa trong `ui/player_hud.gd`, sau khi con đã sẵn sàng. Nhãn chỉ được gắn vào cây khi đi theo nhánh phần thưởng ở dòng 1958. Tuyến thử không đi qua nhánh này.

Đây là bằng chứng tích lũy node qua chuyển cảnh. Tuyến debug khác tuyến release 12 vòng. Chưa thể quy toàn bộ mức tăng 17 đối tượng/vòng hoặc số MiB RAM cho 7 node của tuyến ngắn.

## Việc nên thử tiếp, theo phạm vi duyệt

1. **Bảo và Duy** rà cách để vòng đời FSM theo đối tượng tạo nó. Xác nhận không hủy khi tạm tháo khỏi cây để tái sử dụng. **Bảo và Lâm/Quân** rà tạo nhãn khi cần hoặc gắn nhãn ẩn ngay từ đầu, kiểm tra trước khi tạo HUD trùng. Chạy lại ba vòng, yêu cầu không tích lũy FSM hay nhãn đã quan sát tại menu. Thử chiến đấu, mất máu, bảng kỹ năng, vị trí HUD, hồi sinh và 12 vòng release.
2. **Lâm/Quân, Bảo và Duy** đo cụ thể những vật liệu lần đầu được vẽ sau `ui/scene_loading.gd` trả điều khiển. Thử chuẩn bị đúng những biến thể đó khi còn màn che. Kiểm tra độc lập trên thư mục shader trống. Đo cả thời gian tải và khung sau tải. Không phát hành cache của máy thử, không cho gameplay chạy sau màn che, không làm mất pause hay tăng thời gian tải quá ngân sách.
3. **Phần còn thiếu** gồm phiên 30 phút, đủ ba lượt độc lập mỗi cấu hình, 1080p, máy yếu và thiết bị cảm ứng, bộ nhớ Web, thử từ menu có phim và âm thanh thực tế, nhiều phòng và boss đang chiến đấu, thời điểm save so với các khung chậm. Chưa có trần RAM cụ thể hay duyệt độc lập. Xem [hướng dẫn chạy](README.md) và [kế hoạch](../../ke-hoach-toi-uu-hieu-nang.md).
