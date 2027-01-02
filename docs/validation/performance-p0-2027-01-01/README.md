# Đo P0 trên bản sao của Tower of Arcana

Bộ đo chỉ chạy trong bản sao có thư mục người dùng riêng. Giữ ngoài bản phát hành. Tệp `probe.gd.txt` ở dưới `docs/.gdignore` để tránh đưa mã kiểm thử vào dự án chính. Không dùng save cá nhân.

## Dựng lại bản đo

1. Từ mốc 41a1730e, tạo thư mục mới có `.gdignore` ở cấp ngoài. Trong đó tạo `game`, `win`, `web`. Sao chép vào `game` các thư mục addons, assets, dialog, levels, scenes, scripts, ui cùng project.godot, export_presets.cfg, icon.svg, icon.svg.import, run.res và bản dẫn xuất exported/opening.ogv cùng exported/.gdignore. Giữ addons/dialogic/Editor. Nếu dùng cache nhập sẵn, chỉ sao chép và bỏ qua thư mục .godot/editor và .godot/shader_cache. Không sửa cache gốc.
2. Trong bản sao đặt `application/config/name` và `application/config/custom_user_dir_name` thành `ArcanaP0-41a1730e`, bật `application/config/use_custom_user_dir`. Đặt chế độ cửa sổ 0 và `application/run/main_scene` thành `res://probe.tscn`. Chép probe.gd.txt thành game/probe.gd, tạo game/probe.tscn theo mẫu dưới đây.

```ini
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://probe.gd" id="1"]
[node name="P0" type="Node"]
script = ExtResource("1")
```

3. Dùng Godot 4.7.2, APPDATA và LOCALAPPDATA riêng có template Windows x86_64 release và Web không luồng. Chạy lần lượt `--headless --path <game> --import`, `--headless --path <game> --export-release "Windows Desktop" <win/p0.exe>` và `--headless --path <game> --export-release Web <web/index.html>` với đường dẫn tuyệt đối. Kiểm tra lỗi import và xuất trước khi thử. Không dùng --headless hoặc --fixed-fps cho lúc chạy Windows.
4. Từ thư mục tài liệu này, chạy các lệnh dưới trong PowerShell riêng. Thay biến bằng đường dẫn bản sao và Edge. Mỗi lượt dùng tên mới. Chờ từng lượt kết thúc trước khi bắt đầu lượt khác.

```powershell
./measure.ps1 -Trial $trial -Name fresh -Route short
./measure.ps1 -Trial $trial -Name warm -Route short -WarmFrom fresh
./measure.ps1 -Trial $trial -Name cycles -Route loops
node web.cjs $trial browser $edge
node summarize.cjs "$trial/fresh.log" "$trial/warm.log" "$trial/cycles.log" "$trial/browser.log"
```

## Phạm vi và cách đọc

- Windows dùng ANGLE, VSync, cửa sổ yêu cầu 1280×720, tùy chọn `-FullHD` yêu cầu 1920×1080. Ghi kích thước thực trong log. `-WarmFrom` chỉ sao chép shader_cache của lần đo trước, giữ riêng các dữ liệu khác. Web dùng Edge headless WebGL2 trên localhost, mỗi lượt dùng hồ sơ mới. Số liệu Web chỉ dùng sàng lọc và cần xác nhận trên cửa sổ trình duyệt thật.
- `short` đi thẳng vào màn tải B1, bỏ phim/thoại, cho nhân vật bất tử, đi trái/phải bằng input 0,4 giây mỗi hướng quanh vị trí vào B1–B3. Dùng BattleVFX.boss_fx tại B1 cho từng hình ảnh mới hai lần, cách nhau khoảng 0,8 giây. Không có AI boss trong phép đo này. Tại Castle F1, cố định người chơi ở (87, 1.04, 29), tắt physics riêng trên player và đếm lần hurt trong phòng tiệc. Ghi số địch thực có, không ép số lượng.
- `loops` nối tiếp 12 vòng B2 → menu → phục hồi bản lưu thử B1 giống nhau → Continue → gọi respawn → đứng yên 20 giây. Bỏ 2 vòng đầu, dùng 10 giây cuối của mỗi vòng. Có gọi luồng hồi sinh, chưa tái hiện thao tác chết và chọn hồi sinh. `long` tăng thời gian đo các đoạn chính lên 90 giây, chạy 12 vòng và đi lại B1 đến ít nhất phút 30.
- Dòng P0F ghi micro giây, tính theo đồng hồ thực từ đầu đoạn đến process_frame tiếp theo, rồi giữa các process_frame. Mẫu đầu sau tải bắt đầu ngay khi bộ nạp trả điều khiển. Các khoảng đo theo tín hiệu frame_pre_draw và frame_post_draw chỉ giúp định vị giai đoạn chậm, không đo riêng thời gian GPU. Ghi lô sau từng đoạn. Số của hiệu ứng gồm setup và khoảng từ lúc gọi đến process_frame sau frame_post_draw. RAF của Web đo cả khoảng giữa hai sự kiện ghi log, có thể gồm cả lúc chờ.
- CSV theo PID mỗi khoảng 200 ms. Working Set là lượng trang bộ nhớ thường trú của tiến trình, có thể gồm phần dùng chung. Private Bytes là bộ nhớ cam kết riêng. Không cộng hai số. Đỉnh lấy trên các mẫu toàn tiến trình. Các đoạn chơi lấy trung vị theo giờ hệ thống. Thống kê texture do renderer trả về là chỉ số riêng. Bộ đếm cache PixelFX và PVFX dựa trên mỗi mục có một cặp frames và metadata.
- summarize.cjs kiểm tra kết thúc, số khung và tổng thời lượng từng đoạn, pause, giao chiến và số lần gọi hiệu ứng. p95 và p99 theo thứ hạng làm tròn lên, đếm ngưỡng nghiêm ngặt > 33,3 ms và > 50 ms. Đọc thêm log lỗi gốc. Các đoạn ngắn chỉ có vài khung cần xem số thô.

## Kiểm tra vòng đời độc lập

Chỉ sau khi xuất xong bản đo tốc độ, chép lifetime.gd.txt thành game/lifetime.gd bên cạnh probe.gd. Tạo game/lifetime.tscn giống probe.tscn, thay đường dẫn script bằng res://lifetime.gd. Trong bản sao riêng, dùng Godot editor binary với `--path <game> --rendering-method gl_compatibility --rendering-driver opengl3_angle --fixed-fps 60 --audio-driver Dummy --quit-after 4500 --log-file <log> res://lifetime.tscn`. Kiểm tra mốc end, 10 dòng LIFE, lỗi script và số ID còn hợp lệ. Không dùng FPS của lượt này. Chỉ lưu ID số để tránh chính phép đo giữ tham chiếu tới nhân vật. Không sửa hay giải phóng node trong bài đo.

Để tính lại các phiên đầy đủ đã lưu tại đây, chạy `node summarize.cjs raw/win1.log raw/win2.log raw/warm1.log raw/web1.log`. win3 dừng trước mốc end nên bộ tổng hợp phải từ chối. Log LIFE ghi tuyến khác và được đọc riêng.
