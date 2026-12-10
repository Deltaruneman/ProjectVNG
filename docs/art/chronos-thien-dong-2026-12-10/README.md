# Chronos Thiên Đồng

Gói hình ảnh dùng mẫu A cho pha Ngày và mẫu B cho pha Đêm, theo lựa chọn đã duyệt ngày 10/12/2026. Mở [bản phát thử](preview.html) để chọn clip, tạm dừng hoặc xem từng khung.

## Tài nguyên Godot

| Tệp | Nội dung |
| --- | --- |
| [chronos_anims.tres](../../../scenes/enemies/chronos/chronos_anims.tres) | Thư viện AnimationPlayer của scene boss, gồm 16 clip thân và RESET. |
| [chronos_body.tres](../../../assets/bosses/chronos/chronos_body.tres) | SpriteFrames của bộ ảnh gốc dùng để đối chiếu với atlas. |
| [chronos_effects.tres](../../../assets/bosses/chronos/chronos_effects.tres) | 23 mục gồm hiệu ứng, đạo cụ và trạng thái mốc giờ. |
| [chronos_body.png](../../../assets/bosses/chronos/chronos_body.png) | Atlas thân boss RGBA. |
| [chronos_effects.png](../../../assets/bosses/chronos/chronos_effects.png) | Atlas hiệu ứng và đạo cụ RGBA. |

Mỗi ô atlas là 96 × 96 px, tám ô trên mỗi hàng. Mở [scene Chronos](../../../scenes/enemies/chronos/chronos.tscn), chọn AnimationPlayer và tua trực tiếp các khóa texture của Sprite3D. Hiệu ứng riêng phát từ SpriteFrames và dùng bộ lọc Nearest. Thân boss hướng về phía dưới màn hình. Điểm neo mặc định của ô là (48, 48). Khi đặt boss theo điểm chạm sàn, mốc đáy của dạng đứng xấp xỉ (48, 73) trong ô. Hai kim có trục hình tại khoảng (42, 51) với kim giờ và (37, 51) với kim phút. Đỉnh hẹp của bóng kim ở khoảng (17, 51).

## Chuyển động

| Clip thân | Khung | Phát |
| --- | --- | --- |
| day_idle, night_idle | 4 | Vòng lặp 1 giây. |
| day_attack, night_attack | 8 | 14 FPS. Lấy đà ở khung 2–4, ra đòn ở khung 5–6 và thu thế ở khung 7–8. |
| day_cast, night_cast | 8 | 12 FPS. Giữ ở khung 4, tung phép ở khung 5, sau đó thu thế. |
| day_heavy_attack, night_heavy_attack | 8 | Đập Trục Giờ giữ tư thế lấy đà ở khung 4. Method key lóe sáng ở 0,81 giây và chạm đất ở 1,05 giây. |
| day_hit, night_hit | 3 | 14 FPS, một lượt. |
| day_defeat, night_defeat | 5 | 9 FPS, giữ khung cuối lâu hơn. |
| day_to_night, night_to_day | 16 | 4 giây. Các khung giữa giữ vòm mở và lõi lộ. |
| day_to_night_chaos, night_to_day_chaos | 16 | 3 giây cho Phase 3. Giảm thời gian giữ vòm mở. |

Các mốc khung ở bảng này đếm từ 1. Chiều Đêm → Ngày phát đảo thứ tự của dải chuyển dạng. Khung đầu và cuối dùng đúng texture chờ của form tương ứng. Đòn thường và phép có dải chuyển động riêng cho mỗi dạng. Các đòn cụ thể dùng lại hai dải thân và phát hiệu ứng đi kèm theo bảng dưới.

## Hiệu ứng và đạo cụ

| Đòn hoặc cơ chế | Clip hoặc đạo cụ |
| --- | --- |
| Kim Phút Quét | minute_sweep, minute_hand |
| Nhật Luân Chém | solar_gears, day_warning |
| Sao Băng Ban Ngày | day_meteor |
| Chính Ngọ | high_noon, hour_hand, hand_shadow |
| Thời Gian Đóng Băng | freeze_time |
| Giờ Hấp Hối | dying_hour |
| Cát Chảy | quicksand |
| Nửa Đêm | midnight |
| Lắp Kim Phút và gọi vật cản | install_minute_hand, rolling_obstacle |
| Thời Gian Rối Loạn | time_chaos, hour_hand, minute_hand |
| Giờ Tận | switch_ready, switch_active, last_hour_burst |
| Tua Kim và Đồng Bộ | switch_ready, switch_active, switch_cooldown, switch_broken, synchronize |
| Lộ lõi và báo pha | exposed_core, day_warning, night_warning |

Các vòng cảnh báo Ngày có vạch chéo. Các vòng cảnh báo Đêm có chấm vuông. Khi triển khai trận đấu, dùng clip minute_sweep cho hình báo đòn, rồi xoay đạo cụ minute_hand quanh trục để có cú quét liên tục. Dùng ba bản thể solar_gears với quỹ đạo riêng. Dải Sao Băng tái sử dụng tại từng tâm AoE. Xoay bóng và góc trống của Chính Ngọ theo hướng kim giờ. Đặt cùng bộ sprite mốc tại 12 vị trí và kích sáng từng mốc theo trình tự của trận. last_hour_burst dùng ở đoạn nổ cuối.

Thời lượng trong SpriteFrames phục vụ phát thử hình ảnh. Cơ chế chiến đấu, vùng trúng đòn, quỹ đạo, âm thanh báo, trình tự 12 mốc giờ và các HUD cần được nối với encounter khi triển khai gameplay.

## Nguồn hình ảnh

Dùng trình tạo ảnh tích hợp. Các nhóm prompt lần lượt yêu cầu giữ nguyên tạo hình A và B theo ảnh duyệt, dùng lưới bốn cột bốn hàng, tạo chuyển động thân thường và tung phép ở tám tư thế, tạo 16 tư thế mở vòm và đổi giáp giữa hai dạng, vẽ các đòn Ngày và Đêm theo concept, rồi vẽ hiệu ứng Phase 2–3 cùng đạo cụ. Atlas nguồn được tách theo ô, xử lý nền chroma thành alpha, thu theo Nearest và đóng gói để nạp trong Godot.
