# Bộ asset 6 NPC — 2026-12-04

Tạo bằng công cụ **image_gen tích hợp**, một lần tạo sheet cho mỗi NPC. Bộ này gồm **6 sheet PNG gốc và 96 PNG rời nền trong suốt**. Các ảnh gốc được sao chép nguyên byte từ thư mục generated_images vào dự án; PNG rời là các vùng cắt giữ nguyên pixel và alpha, không resize hoặc tô sửa.

Mở [preview.html](preview.html) để xem toàn bộ ảnh. Asset nằm tại `assets/npc/expansion_v1/`.

| Thư mục NPC | Nhân vật | Đạo cụ/icon |
|---|---|---|
| `escaped_prisoner` | Tù nhân đào tẩu | Chìa khóa, cùm gãy, bản đồ trốn thoát, thùng tiếp tế |
| `lost_scholar` | Học giả mất trí nhớ | Sổ nghiên cứu, bản thảo, kính lúp, rương lưu trữ |
| `lantern_keeper` | Người giữ đèn | Đèn lồng, đuốc tắt, phiến đá ký hiệu, dầu đèn |
| `wandering_swordmaster` | Kiếm sư lưu lạc | Kiếm gỗ, khiên tập, hình nộm, huy chương |
| `garden_alchemist` | Dược sư làm vườn | Bình thuốc, bó thảo dược, cối chày, chậu cây |
| `lost_courier` | Người đưa thư lạc đường | Thư niêm phong, cuộn thư, túi đưa thư, biển chỉ đường |

Mỗi thư mục chứa:

- `sheet.png`: sheet gốc 1254 × 1254, bố cục 4 cột × 4 hàng.
- `sprites/{front,right,back,left}.png`: 4 hướng đứng.
- `idle/frame_01.png` đến `frame_04.png`: 4 khung thở/chớp mắt nhìn chính diện.
- `portraits/{neutral,happy,concerned,determined}.png`: 4 chân dung hội thoại.
- `props/*.png`: 4 đạo cụ riêng, tên mô tả trong assets-manifest.json.

Sheet gốc là đầu ra AI với bố cục gần lưới, không phải sprite sheet có kích thước cell hoàn toàn chính xác. Công cụ xuất tìm khoảng trống gần đường chia hàng để không cắt bàn chân hoặc phần cuối chân dung; tọa độ và kích thước thực nằm trong `validation.json`. Dùng PNG rời khi tích hợp, không đặt hframes/vframes=4 cho sheet gốc. Giữ Texture Filter = Nearest trong Godot, căn foot anchor và scale theo NPC hiện tại trước khi sử dụng.

## Trạng thái và kiểm chứng

- [x] Đủ bộ hình cho cả 6 NPC được đề xuất; đã xem cả 6 sheet sau tạo.
- [x] 6 bản sao sheet trùng SHA256 với nguồn, giải mã ảnh đầy đủ.
- [x] 96 vùng cắt trùng pixel RGBA đã giải mã của vùng ảnh nguồn; mỗi vùng có pixel trong suốt và pixel nhìn thấy.
- [x] Các vùng cắt phủ toàn bộ sheet chính xác một lần; kiểm tra nét sát cạnh và điều chỉnh đường chia hàng theo khoảng trống.
- [ ] Chưa gắn vào scene/Dialogic/nhiệm vụ, chưa kiểm tra import hoặc chạy Godot với bộ hình này.
- [ ] Idle là khung tạo mới bằng AI, chưa nghiệm thu độ mượt, tính nhất quán trang phục và anchor. Chưa có walk/attack/death animation.
- [ ] Chưa có xác nhận thẩm mỹ của người dùng hoặc đồng thuận của reviewer/teammate.

Phong cách pixel art theo mẫu Traveler hiện có, không bảo đảm lưới pixel gốc 64 × 64. Giữ nguyên các pixel alpha rất thấp của ảnh sinh ra, kể cả một số RGB đỏ bão hòa ở alpha 1–2/255; không xóa alpha hoặc tách nền bằng color key. Bộ tù nhân có vài dấu biểu cảm nhỏ cạnh chân dung. Đây là dữ liệu hình ảnh, không xác nhận hành vi NPC hay gameplay đã được triển khai.

## Hồ sơ

- `prompts.json`: toàn bộ prompt cuối, định nghĩa nhân vật/đạo cụ, công cụ và đường dẫn nguồn.
- `outputs.json`: liên kết nguồn → đích và SHA256 sheet.
- `assets-manifest.json`: tất cả PNG và mục đích riêng, SHA256.
- `validation.json`: kết quả alpha, visible bounds, tọa độ crop và so khớp pixel.
- `export-assets.ps1`: công cụ xuất PNG và gallery bằng System.Drawing trên Windows; mặc định từ chối ghi đè. `-Rebuild` chỉ ghi lại các file đầu ra đã định nghĩa. Cần ảnh nguồn tại đường dẫn được ghi trong prompts.json để xuất lại; PNG bàn giao không phụ thuộc đường dẫn đó.
- `preview.html`: gallery mở trực tiếp, không cần mạng.

Lỗi lịch sử khi chuẩn bị exporter: PowerShell here-string lồng nhau gây parse error trước khi ghi script; lần chạy đầu thiếu assembly System.Private.Windows.GdiPlus/Core, đã bổ sung. Cắt theo lưới đều ban đầu chạm nét ở 12 ô của Người giữ đèn; đã thay bằng cắt theo khoảng trống và kiểm tra lại. Không coi các lần này là kết quả cuối.

Phạm vi: thêm asset và hồ sơ xuất ảnh. Không thay đổi map, NPC hiện tại, gameplay, economy, save, combat hoặc hệ thống chung; không chạy generator map, không chỉnh cache bằng tay, không export/publish/commit/push. Giữ các thay đổi đã có ở `.godot/uid_cache.bin`, `levels/level_1/basement_1.tscn`, `project.godot`. Quyền tích hợp của Lam/Quan/Bao/Duy vẫn theo constitution; không suy diễn đồng thuận review từ yêu cầu tạo asset.
