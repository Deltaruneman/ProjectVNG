# Quy tắc làm sheet nhân vật ProjectVNG (đọc hết trước khi làm)

Cập nhật 2026-12-09 (bổ sung mục 11–14 theo lựa chọn của Quỳnh Thư). File này gom mọi quy tắc và lỗi đã gặp. Mỗi lần làm sheet mới: đọc file này, làm theo checklist ở cuối, rồi mới gửi cho Quỳnh Thư.

## 0. Quy tắc số 0: KHÔNG VẼ VŨ KHÍ

- Không vẽ vũ khí dưới bất kỳ dạng nào (kiếm, gậy, đũa phép, cung, dao...) trong BẤT KỲ ô nào, kể cả 4 hàng đánh (11–14). Kiếm do game gắn vào nhân vật.
- Được phép: HIỆU ỨNG đòn đánh theo nguyên tố (vệt chém cong, tia, đốm, nhánh chớp). Hiệu ứng không được có hình lưỡi, cán, chắn kiếm hay đường thẳng dài giống vũ khí.
- Câu "nhân vật sẽ cầm kiếm đánh, thêm hiệu ứng đòn đánh như con cáo" nghĩa là: giữ tay ở điểm cầm, chỉ thêm vệt chém. KHÔNG nghĩa là vẽ kiếm.
- Sheet Foxy (`foxy_hat_full_sheet.png`) có kiếm vẽ sẵn: KHÔNG lấy làm mẫu cho kiếm. Chỉ tham khảo thời điểm và vị trí vệt chém.
- Sự cố 2026-12-09: hiểu sai câu trên và vẽ kiếm vào hàng đánh của Lôi mốc 2. Đã gỡ.
- Tự động kiểm: `python check_no_weapon.py sheet.png builder.py`. Script chỉ bắt được tên hàm vũ khí trong builder và màu nâu của chuôi, không nhận ra hình lưỡi kiếm. Vì vậy vẫn bắt buộc NHÌN 4 hàng đánh phóng to 5× trước khi gửi.

## 1. Hỏi và xác nhận trước khi vẽ

- Lệnh mơ hồ: diễn đạt lại cách hiểu bằng 1–2 câu rõ ràng và chờ xác nhận. Không nhét giả định vào câu hỏi chọn kiểu.
- Câu trả lời "làm theo X" chỉ xác nhận X. Nó không xác nhận các giả định khác đi kèm trong câu hỏi.
- Đề xuất particle, kiểu chết, số hàng, kiểu hiệu ứng cho Quỳnh Thư duyệt TRƯỚC khi dựng.
- Ghi rõ ảnh nào là mô phỏng Python (chưa chạy trong Godot).

## 2. Quy cách sheet

- Ô 64×64, 4 cột: col 0 trước, col 1 bên phải (game lật cho trái), col 2 sau, col 3 trống (magenta #FF00FF). Frame = hàng×4 + cột. Sprite3D hframes=4.
- Bộ 38 hàng: 0–3 đi, 4–5 idle, 6–8 bị thương, 9 nhún, 10 bật lên, 11–14 đánh, 15–19 đẩy, 20–23 mang, 24–26 chết, 27–30 bay, 31–34 idle thêm (vòng 4→31→32→5→33→34), 35–37 chết thêm (thứ tự chết: 24,25,26,35,36,37).
- Chân ở y=53 (hàng 10 = 49; hàng bay 27–30 = 47–49). Điểm cầm (grip): col 0 (25,45), col 1 và col 2 (39,45); tay (skin) phải nằm đúng đó ở các hàng cầm. Grip không đạt ở các hàng 7, 10, 27–30 là hạn chế đã biết (tay đi theo thân).
- Viền #0E1122, nền magenta. Chỉ dùng màu CÓ TRONG ảnh ref gốc. Không anti-alias, không bán trong suốt. Kiểm: màu ngoài ref = [].
- Đỉnh mũ phải khớp ở 3 hướng (đi [25,24,25,24], idle [24,24,24,25,25,25]).

## 3. Hướng sau không được dẹt

Camera pitch 50° làm đỉnh mũ và vành che thân. Bắt buộc:
- Vành sau mỏng (4–6 hàng), hai đầu hếch nhẹ. Giữ bề rộng vành đúng thiết kế.
- Thân lộ dưới vành ≥ 14 px (thiết kế 15–16 lúc đứng, vì nhún và gập làm mất 1–2 px).
- Áo choàng: vai ≥ 80% vành, eo ≤ vai − 5, gấu loe ≥ eo + 4 và cong chữ U. Đai hoặc viền vàng, hai nếp gấp, rim light bên sáng.
- Bóng vành đổ lên tóc (hàng ngay dưới vành tối hơn các hàng dưới nó), trái sáng phải tối (chênh ≥ 18), ≥ 8 dải màu.
- Tự động kiểm: `python validate_back.py sheet.png 0 1 2 ... 34`. Bỏ qua có lý do: hàng 7 (chớp trắng), 9 (nhún trước khi nhảy), 11–14 (kiếm/hiệu ứng đánh chạm thân làm lệch số đo).
- Kết quả đã đạt: Băng mốc 2 v2 và Lôi mốc 2 qua toàn bộ; bản cũ của Băng trượt 27/28 khung.

## 4. Chuyển động

- Mọi thứ phía trên ủng nhún cùng một giá trị (mũ, đầu, thân, tay). Không để từng phần nhún lệch nhịp.
- Hướng sau dùng cùng nhịp nhún với hướng trước và bên.

## 5. Particle theo nguyên tố

- Lửa: bay lên, to (2×2, vài 3×3), vàng → cam → đỏ, lửa ở chóp mũ, lưỡi lửa phải có hình thật và dính vào mũ.
- Băng: tinh thể và bông tuyết rơi chậm, chữ thập co thành chấm.
- Lôi: chớp tại chỗ, không trôi. Cung điện "(" ")" hai bên đầu (lấy từ ref), tia zigzag 2–6 px ở vai, chấm tĩnh điện đổi màu theo tuổi, tia lửa bám mũ, tia lửa ở gót khi đi.
- 11–19 particle mỗi khung. Particle là hàm thuần của (phase + offset) để vòng lặp khép kín và hai khung liền nhau liên tục.
- Mượt: chấm đứng yên tại chỗ sinh ra, chỉ đổi màu theo tuổi (không nhảy, không rung). Đo độ biến động giữa hai khung liền nhau (tỉ lệ pixel particle đổi), mục tiêu ≤ ~0.65; bản đầu của Lôi là 0.8 và bị coi là giật.
- Particle không được che nhân vật và không đè lên thân.

## 6. Hàng đánh (11–14): chỉ hiệu ứng

- Vệt chém pixel cứng, màu theo nguyên tố: lõi trắng, rìa theo nguyên tố, rìa răng cưa nhẹ. Lôi: lõi trắng, rìa vàng. Băng: lõi trắng, rìa xanh lam. Lửa: lõi vàng, rìa cam. Không bán trong suốt, không phát sáng mờ như Foxy.
- Hàng 11: tụ lực (vài đốm quanh tay). Hàng 12: vệt chém lớn, dày dần về phía trước. Hàng 13: vệt mỏng dần và ngắn lại. Hàng 14: vài đốm tàn.
- Hướng: col 0 vệt bên trái (tay ở x=25), col 1 và col 2 vệt bên phải (tay ở x=39). Vệt không che mặt.
- Tay vẫn đặt đúng grip; không vẽ gì nằm trong tay.

## 7. Chết (6 khung: 24,25,26,35,36,37)

- Phải đọc rõ là chết, không giống "tan chảy". Mỗi nguyên tố một kiểu: Hỏa cháy thành lửa; Băng đóng băng rồi vỡ; Lôi chớp trắng, đảo màu, nổ sáng, rồi mũ rơi.
- Mũ rơi: cắt bỏ da và tóc dưới vành, khép viền dưới bằng viền tối. Mũ nằm cuối cùng trên vết cháy, tuyết, hoặc than.
- Hình dạng lửa phải có lưỡi thật, không phải lưới ô vuông. Vành mũ không được bị cắt cụt.

## 8. Quy trình bắt buộc

1. Đọc file này và `claude/handoff-character-sheets.md`.
2. Xem ref (ảnh 8× → 192×64), liệt kê bảng màu. Đề xuất particle, kiểu chết, số hàng. Chờ Quỳnh Thư xác nhận.
3. Dựng bằng script Python (builder gốc `make_ref_v4_base.py`, đổi màu và ghi đè `back_view`, `particles`, `death`, `render`).
4. Chạy kiểm: màu ngoài ref, grip, đỉnh mũ, số particle, `validate_back.py`, `check_no_weapon.py`, đo độ mượt particle.
5. Xem ảnh bằng mắt: hàng đứng yên/đi, hướng sau, 4 hàng đánh 5×, 6 khung chết. Gửi ảnh có ghi "mô phỏng".
6. Chỉ đưa vào `scenes/dev_preview/sheets/` và `char_swap.gd` KHI được duyệt. Sao lưu `char_swap.gd` thành `.bak_*` trước khi sửa. Mỗi lần đổi số hàng cập nhật `vframes` và danh sách hàng idle/jump/fall/dead.
7. Không sửa file game thật (`scenes/player/*`, `player_anims.tres`, `weapon_attack.gd`) khi chưa hỏi. Không xóa file khi chưa hỏi. Không commit git khi chưa được yêu cầu.

## 9. Checklist trước khi gửi

- [ ] Không có vũ khí trong bất kỳ hàng nào (đã NHÌN hàng 11–14 phóng to; `check_no_weapon.py` PASS).
- [ ] Màu ngoài ref = [].
- [ ] `validate_back.py`: 0 lỗi (chỉ các hàng bỏ qua đã nêu).
- [ ] Đỉnh mũ khớp 3 hướng, grip đúng ở các hàng cầm.
- [ ] Particle 11–19, độ biến động ≤ ~0.65, vòng lặp khép.
- [ ] 6 khung chết đọc rõ, mũ không dính da.
- [ ] Nói rõ ảnh nào là mô phỏng, nêu hạn chế còn lại.
- [ ] Mục 11–14: file mới có số phiên bản, mép ô ≥ 2 px, hurt đứng, ảnh so sánh trước/sau, số đo khung khác nhau và vòng lặp.

## 10. Nhật ký lỗi đã gặp

| Lỗi | Cách tránh |
|---|---|
| Hướng sau dẹt, mũ như đặt trên bệ | Mục 3, chạy `validate_back.py` |
| Nhún lệch nhịp giữa mũ và thân | Mục 4 |
| Chết giống tan chảy; vành mũ bị cắt | Mục 7 |
| Lửa là lưới ô vuông; lửa chóp mũ rời mũ | Mục 5 |
| Mũ rơi lúc chết còn dính da dưới vành | Mục 7 |
| Particle chớp quá nhiều, giật | Mục 5 (chấm đứng yên, đổi màu) |
| Vẽ kiếm vào hàng đánh (2026-12-09) | Mục 0 và mục 1 |
| Vẽ trước khi hỏi, dùng sheet cũ làm mẫu sai | Mục 1, 8 |

## 11. Quy tắc file và game (đã chọn thêm 2026-12-09)

- KHÔNG ghi đè, KHÔNG xóa file. Mỗi lần xuất ra file mới có số phiên bản (v2, v3...). Không đụng bản cũ.
- Mọi pixel (kể cả đốm sáng, tia điện, lửa, vệt chém) cách mép ô 64×64 ít nhất 2 px.
- Hàng bị thương (6–8) là dáng ĐỨNG bị giật lùi (ngả ra sau, đầu ngửa, mắt nhắm), chân ở y=53. KHÔNG vẽ nằm; nằm là việc của hàng chết 24–26.
- Hàng 9 = nhún lấy đà: người thấp 1–2 px, gối khuỵu, chân ở y=53 (cho phép 54). Hàng 10 = dáng bật lên trên không, chân ở y=49.
- Giữ nguyên thiết kế gốc theo ảnh ref: mũ, tóc, màu tóc (tóc kem của Hỏa là chủ ý), tỉ lệ. Không tự đổi.
- Đổi số hàng thì phải cập nhật `vframes` và danh sách hàng idle/jump/fall/dead trong `char_swap.gd` (sao lưu `.bak_*` trước).
- ĐO pixel thật và xem ảnh phóng 5× trước khi nói "đạt". Khi Quỳnh Thư nói "tìm lỗi trước, đừng sửa" thì chỉ điều tra và báo cáo, không sửa.
- Khi ghi file trên máy Windows của Quỳnh Thư phải giữ kiểu xuống dòng gốc (CRLF `\r\n` hay LF). Xóa file phải xin quyền mỗi phiên.

## 12. Ngôn ngữ hình khối theo nguyên tố

- Hỏa: mọi thứ hướng lên trên (lửa, tóc, áo choàng bay lên).
- Phong: mọi thứ quét về MỘT hướng (tóc, áo choàng, hạt).
- Lôi: góc cạnh, tĩnh, tóc nhọn, áo choàng dài đến gối có mép răng cưa, vầng điện.
- Băng: nặng, đối xứng, đứng yên, tinh thể có mặt cắt.
- Không để hai nguyên tố trông như đổi màu của nhau: khác hình bóng, không chỉ khác màu.

## 13. Quy tắc theo mốc (tier)

- Mốc 2: đổi màu vừa phải + hiệu ứng nhỏ; giữ thiết kế mốc 1.
- Mốc 3: dạng mạnh: mắt phát sáng, tóc dài với đầu mút theo nguyên tố, áo choàng dài chạm sàn, phụ kiện theo nguyên tố.
- Cỡ hạt hiệu ứng: tối đa 3×3 px. Mỗi nguyên tố có bảng màu hiệu ứng riêng, không trộn màu nguyên tố khác.

## 14. Quy trình giao bài và kiểm tra thêm

- Mỗi lần giao bản mới: kèm ảnh so sánh với bản trước và ảnh phóng 5× của các hàng chính (đứng, sau, đánh, chết).
- Khung hình khác nhau tối thiểu: các khung đòn đánh và đi bộ liền nhau phải khác nhau đủ để đọc được animation (đo số pixel khác giữa hai khung, báo cáo số liệu); vòng lặp phải khép kín, đo cả cặp khung cuối→đầu.
- Khi giao luôn nêu giới hạn còn lại (ví dụ grip lệch ở hàng 7, 10, 27–30) và những gì chưa test trong Godot.
- Giữ nhật ký phiên bản trong `claude/handoff-character-sheets.md`: mỗi nhân vật một dòng gồm bản nào, ngày, thay đổi, đã vào `char_swap.gd` chưa.
