# UI, nền gameplay, ấn và checkpoint — 2026-12-07

## Kết quả cuối

- Noto Sans cho nội dung/nút/HUD/hội thoại; VT323 pixel cho tiêu đề. Font ký hiệu được đóng gói và chuẩn hóa baseline để không làm dòng chữ cao gấp đôi.
- Một shader Balatro tím/xanh dùng chung cho menu, Esc/cài đặt, túi đồ, Cổ thư, loading, shop, màn phụ và phần trống sau thế giới 3D. Stage dùng CanvasLayer -100 + Environment.BG_CANVAS, giữ resource môi trường của WorldCycle. SkyAscent B2 giữ canvas khi đổi sky/phản chiếu.
- Shop dùng thẻ có icon/loại/tên/mô tả ngắn/giá/trạng thái thiếu vàng, ví cố định và khung chi tiết. Ba cột ngang, hai cột dọc. Giá và luật giao dịch/chế thuốc/hạt giữ nguyên.
- Foxy gốc được khôi phục ở Player/animation/neo vũ khí, menu/loading/portrait; nguồn đỏ cũ không còn được game tham chiếu. Các tài nguyên/tài liệu tác vụ đỏ trước phiên được giữ lại, không xóa.
- Ba ô ấn dùng chung qua các tầng bằng flags["arcana_inscriptions:slots"]. Receipt phần thưởng và seed offer vẫn riêng từng màn. Save cũ phục hồi ô hiện tại trước rồi bổ sung từ các màn khác theo thứ tự khóa; lọc ID sai/trùng, giữ tối đa ba ô. Global empty có chủ ý không hồi sinh dữ liệu cũ. Thay ấn vẫn cần chọn ô và xác nhận.
- Nổ plasma tím từ pixelfx, 52 frame 224x200/30fps, tốc độ runtime2x, xuất hiện0,45s trước animation sách; chạy trong pause và tự dọn khi hết/đóng/thoát scene.
- Sang scene tầng mới: tự lưu ngay checkpoint thật gần vị trí đến nhất. Castle F1/F2 cùng scene cũng lưu khi đổi tầng trên mặt đất, lọc checkpoint khác floor_level. Chỉ lấy nhóm checkpoint, không lấy cửa; ID/Spawn duy nhất và guard save cũ/Player chết giữ nguyên. Summit được thêm một prefab checkpoint thật trên landing hiện có.

## Kiểm tra UI và menu Esc

Godot4.7.2 Compatibility, bản sao riêng ArcanaVisualTrial-db62161b5cc74b72be1e07992130f236, user:// riêng. release-ui.log:48/48, exit0. Bao gồm dấu tiếng Việt, font body/title, giao dịch bằng pointer thật, bán, thiếu vàng, hạt/chế thuốc, các menu/loading/book, thẻ không tràn chữ/giá và header Esc đủ cả chữ ở1280x720,844x390,720x1280. Ảnh đã xem trong screenshots/. UI chưa kiểm trên điện thoại thật/Safari/Web.

## Kiểm tra nền gameplay

Gameplay-background-final.log:42/42, exit0, B1/B2/B3/Garden/Castle/CastleB2/Summit. Mỗi scene kiểm resource môi trường dùng chung với WorldCycle, canvas nằm sau3D/HUD, không bắt input, shader có màu trong render nền thuần và Player vẫn nhận di chuyển. Ảnh native đã xem. Frame kiểm tra mép bản đồ dịch camera trong fixture; không thay camera/map source. Không kiểm toàn tuyến leo tháp/phản chiếu hay hiệu năng Web.

## Kiểm tra ấn và FX

Inscription-persistence-final.log:57/57, exit0, sau thay đổi checkpoint. Chọn/khắc bằng nút UI thực, real GameManager chuyển B1→B2→B3→Garden→Castle, giữ thứ tự ô, thay ô1 khi đầy, chặn nhận lặp, serializer trên đĩa, tạo lại controller, actual respawn, save cũ/dedup/ID lỗi/giới hạn3, hiệu ứng parry thật sau migration, global-empty và reset new-game. Inscription-restart.log:1/1, exit0, process Godot mới đọc file lưu. Burst được quan sát/kiểm tra chạy khi pause và trước frame sách, tự dọn sau đóng. Pixelfx module check1/1; recolor được xem trên contact sheet và trong game. Không đánh boss tự nhiên để lấy thưởng trong fixture; dùng cờ hoàn thành để cô lập luồng.

## Kiểm tra tự lưu checkpoint

Nearest-arrival-final.log:62/62, exit0. Chuyển scene thật tới B2/B3/Garden/Castle/CastleB2/Summit; mọi trường hợp đã ghi checkpoint/gold/snapshot xuống đĩa khi Player chưa chạm trụ (overlap=false, khoảng cách2–6m). Mỗi scene dùng actual respawn để kiểm đúng Spawn và snapshot. CastleF2 vô hiệu contact activation trước khi Player đáp trên sàn, vẫn tự lưu đúng tầng; kiểm guard chết và disk continue. Ấn đi cùng snapshot/save. Summit checkpoint ở(3,1,-4), Spawn thuộc prefab, trên landing16m hiện có. Không sửa floor/GridMap/collision/generator.

## Hồi quy và giới hạn còn lại

- Garden trade34/34; thương nhân B2/B3:87/87, native exit0. Fixture đã đổi kiểm ví vàng/widget icon theo UI mới và tên B3 đúng scene authored hiện có là "Thương nhân Garden"; scene B3 không sửa.
- Foxy parry pose720 checks,0fail, exit0; six presentation source files khôi phục đúng HEAD đã xem diff.
- Broad weapon_combo_check132/157,25fail, exit1; day_night_indicator_check38/46,8fail, exit1. Không tuyên bố hai bộ này đạt, không xác định nguyên nhân hoặc gán là lỗi có sẵn chỉ từ static diff. Các lỗi là combo/recovery/aerial và clock/morph/input timing; log giữ nguyên. Không sửa gameplay ngoài các yêu cầu trong phiên để làm xanh các fixture này.
- Import cuối verified-import-result.json exit0, không Script/Parse/Shader error trong các lượt đạt cuối. Còn UID fallback vendor, cảnh báo anchors cheat-menu và diagnostics RID/texture/shaped-font/ObjectDB/resource khi đóng; không tuyên bố warning-free.
- Không dùng save/settings thật, không import/hand-edit cache source, không chạy generator, không export/publish/stage/commit/push. .godot/uid_cache.bin và export_presets.cfg đã dirty từ đầu và được giữ. Không có nghiệm thu độc lập từ đồng đội/mentor/reviewer.
- Những lượt đầu34/36 UI, lỗi parse fixture/asset chưa import, UI trước chỉnh font, gameplay41/42 do B2 override và floor86/87 do expectation tên cũ đều bị loại khỏi acceptance. Kết quả đạt ghi ở các mục riêng ở trên.

## Nguồn và giấy phép

[Shader người dùng yêu cầu, xxidbr9](https://godotshaders.com/shader/balatro-background-shader/): thích nghi canvas coordinates, pixel quantization, palette tối và tốc độ; trang nguồn ghi nguồn Shadertoy/CC BY-NC-SA3.0. Giữ provenance trong shader; không đưa ra khẳng định cấp phép thương mại.

[VT323/Peter Hull](https://github.com/google/fonts/tree/main/ofl/vt323), OFL1.1, file license đi kèm. Noto Sans và Symbols dùng font/license đã có trong dự án. Nguồn tham khảo shop: [Slay the Spire merchant](https://playcraft.space/gallery/slay-the-spire/merchant-shop-cards-relics/) và [Brotato shop](https://brotato.wiki.spellsandguns.com/Shop), chỉ nghiên cứu pattern thẻ/giá/ví, không sao chép ảnh game.

Pixelfx existing plasma-explosion, MIT, Patch và Hugo Duprez; module ghi adaptation từ [Sprite Fusion energy](https://www.spritefusion.com/pixel-art-vfx/energy). Palette/seed/export metadata trong assets/effects/pixelfx/explosions/plasma-explosion/SOURCES.txt. Giữ nguyên slash và ice-shield.

## File inventory và tái lập

file-purposes.json ghi từng file và mục đích. source-trial-hashes.json ghi nguồn/bản sao; khác biệt fixture cũ chỉ là private-user-dir guard được ghi rõ. project.godot bản sao khác ở đường dẫn autoload/isolated user dir/window mode; không khẳng định config byte-equal. Bản sao và user data chỉ dùng để kiểm thử; ảnh/log cần bàn giao đã lưu ở thư mục này.
