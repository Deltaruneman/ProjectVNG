# Tower of Arcana — Đánh giá cân bằng ngày 22/12/2026

## Cập nhật 23/12 · Giảm sức mạnh vũ khí

**Bốn vũ khí chính chưa tiến hóa đạt 27–28,5 DPS ở cấp 1.** Các mục bên dưới giữ lại số liệu cũ để đối chiếu. [Bài đo](../tests/combat_tuning_check.gd) giữ nút đánh trong 20 giây ở 60 Hz, duy trì hình nộm cách 1,6 m, chưa chọn hệ và không dùng thuốc. DPS kỳ vọng tính từ số nhát trúng thực tế và xác suất chí mạng.

| Vũ khí | Sát thương cấp 1 mỗi nhát | Nhát trúng trong 20 giây | DPS cấp 1 trước → sau | DPS cấp 9 trước → sau |
|---|---:|---:|---:|---:|
| Kiếm cũ | 10 | 41 | 20,5 → 20,5 | 45,1 → 45,1 |
| Kiếm | 11 | 44 | 33,6 → 27,8 | 64,7 → 58,2 |
| Rìu | 19 | 30 | 37,5 → 28,5 | 55,5 → 46,5 |
| Thương | 12 | 45 | 36,0 → 27,0 | 64,8 → 54,0 |
| Dao găm | 10 | 45 | 35,6 → 28,1 | 78,4 → 61,9 |

Chọn hệ cộng 4 sát thương cho vũ khí tiến hóa. Học C nâng tổng thưởng lên 8. Trước đây hai mốc này là 10 và 20. Kỹ năng vẫn nhận một nửa phần sức đánh từ trang bị trước khi áp dụng hệ số. Vũ khí cùng hệ cộng thêm 6 sát thương kỹ năng, trước đây cộng 20. Ví dụ, ở cấp 1 với rìu bậc I, Z Băng gây 23 và X Băng khi chưa kích dấu gây 45. Game giữ phần lẻ trong công thức và làm tròn sau khi tính hết hệ số và phần hấp thụ. Từ 0,5 trở lên làm tròn lên. Đòn xuyên qua phòng thủ còn sát thương dương gây ít nhất 1 HP. Kiếm cũ không tiến hóa.

Đây là phép đo đơn mục tiêu. Cần chơi thêm phòng đông quái để đánh giá lợi thế vung rộng của rìu, tầm thương và tần suất kích dấu.

## Máu khởi đầu và đòn thường của quái

Nhân vật bắt đầu với **50 HP**, tăng 5 HP tối đa mỗi cấp từ cấp 2 đến 9. Khi chưa có giáp, khiên hoặc hồi máu, bốn đòn thường ở Basement để lại 2 HP. Đòn thứ năm hạ nhân vật.

| Khu vực | Sát thương đòn thường | Số đòn để hạ nhân vật có 50 HP | Số đòn để hạ nhân vật có 90 HP |
|---|---:|---:|---:|
| Basement | 12 | 5 | 8 |
| Garden | 15 | 4 | 6 |
| Castle | 18 | 3 | 5 |

Số đòn trong bảng tính theo máu đầy, cùng một loại đòn và không hồi phục giữa các lần trúng. [Bài thử Godot](../tests/combat_stat_scale_check.gd) đo lượng máu mất khi Skeleton đánh trong cảnh thử mang đường dẫn từng khu. Garden chưa có đợt quái thường. Không thêm quái vào bản đồ.

Đòn thường ở Basement tăng từ 8 lên 12. Ở Castle, đòn chém của Grand Warrior giảm từ 24 xuống 18, đòn lao vẫn gây 24. Các đòn cơ bản khác của nhóm tinh nhuệ là Bone Fan, Sun Lance và Lunar Sweep. Giữ nguyên chiêu đặc biệt, đòn nặng và công thức của boss. Số thường giảm từ 15 xuống 12 px. Số chí mạng có dấu **!**, lóe sáng rồi thu về 14 px màu cam sau 0,2 giây.

## Tiến trình mới với 1 SP mỗi cấp

Chơi mới có 1 SP. Chọn hệ miễn phí. Z tốn 1 SP và mở X cùng các nội tại. X tốn 1 SP, C tốn 2 SP sau X. Mỗi hệ có 3 nội tại, mỗi nội tại tối đa 3 bậc và mỗi bậc tốn 1 SP. Dẫn Điện cần Chí Mạng bậc 1. Có thể hoàn SP để đổi hệ. Các bảng về ba điểm đầu bên dưới là số liệu trước đợt thay đổi này.

| Cấp | EXP tích lũy cần đạt | Tổng SP từ chơi mới | HP tối đa cơ bản | Sức đánh cơ bản | Ví dụ lựa chọn |
|---|---:|---:|---:|---:|---|
| 1 | 0 | 1 | 50 | 10 | Học Z |
| 2 | 120 | 2 | 55 | 12 | Học X hoặc một nội tại |
| 3 | 300 | 3 | 60 | 13 | Để dành điểm hoặc nâng nội tại |
| 4 | 540 | 4 | 65 | 15 | Đủ Z/X/C nếu chưa mua nội tại |
| 9 | 2.640 | 9 | 90 | 22 | Ba chiêu và năm bậc nội tại |
| 13 | 5.400 | 13 | 90 | 22 | Đủ cả cây của một hệ |

Từ cấp 2 đến 9, sức đánh tăng 2 ở cấp chẵn và 1 ở cấp lẻ, tổng cộng 12. EXP được tính từ [cấu hình cấp](../scripts/skill_progression.gd). Các mốc không bao gồm trang bị, bùa, buff hay điểm hoàn từ bản cũ. Tăng HP tối đa giữ nguyên HP hiện tại. Điểm dư vẫn được giữ. Khi tải bản cũ, hoàn chi phí các node nhân vật đã bỏ, phần mua hệ và phần chênh của C theo số điểm ghi nhận. Điều này cho phép nhân vật cũ hoàn thiện cây sớm hơn.

**Cân bằng cần theo dõi**

- **Sức mạnh đầu game.** Trang bị tiến hóa ngay khi chọn hệ. Giới hạn tăng trưởng tự động ở +40 HP và +12 sức đánh từ cấp 9. Thử so sánh thời gian qua B2 và Castle F2 cùng số thuốc tiêu thụ khi dành điểm học C sớm so với ưu tiên nội tại. Nếu C luôn là lựa chọn tốt nhất, điều chỉnh sức mạnh tiến hóa trước khi tăng giá C.
- **Chí mạng và khống chế.** Chí mạng đòn thường tối đa 35%, Dẫn Điện có thời gian chờ 2 giây. Giáp Băng tồn tại 2 giây và hồi trong 5 giây. Gió được tăng tốc chạy, hoàn hồi lướt. Không tăng thời gian choáng và đóng băng. Khi thử trên nhóm quái, theo dõi tần suất dùng lại X và tỷ lệ thời gian quái không thể hành động.
- **Vũ khí.** Bài đo 20 giây ở 1,6 m cho kiếm, rìu, thương và dao găm lần lượt đạt 33,6 / 37,5 / 36,0 / 35,6 DPS kỳ vọng ở cấp 1 và 64,7 / 55,5 / 64,8 / 78,4 ở cấp 9, chưa chọn hệ. Lượt thử Băng Z–X ở phần dưới dùng 2 SP cấp sẵn tại cấp 1 để đối chiếu sát thương. Khi chơi mới phải đến cấp 2 mới mua được cả Z và X.
- **Điểm dư.** Một hệ tiêu hết 13 SP. Chưa đo cấp kết thúc chiến dịch. Nếu nhiều lượt đã dư SP trước Summit, ưu tiên thêm nâng cấp biến đổi cách dùng X hoặc C sau khi có dữ liệu.
- **Hiển thị.** Sao vàng báo chí mạng cận chiến. Vòng sáng theo màu hệ báo kích dấu, tối đa một lần mỗi 0,3 giây. Cần xem thêm độ rõ khi có nhiều mục tiêu và trên màn hình nhỏ.

## Kết quả cân bằng vũ khí trước khi đổi cách lên cấp

**Bốn vũ khí ở bậc gốc đạt 33,6–37,5 DPS kỳ vọng** khi đánh liên tục một mục tiêu ở khoảng cách 1,6 m. Tỷ lệ cao nhất trên thấp nhất giảm từ 2,65 xuống 1,11. Kiếm cũ giữ nhịp khởi đầu và được tính riêng. Đòn thường tiếp tục bỏ qua vị trí con trỏ.

| Vũ khí | Sát thương mỗi nhát trước chí mạng | Trúng trong 20 giây | DPS gốc trước → sau | DPS với 3 điểm Tấn Công trước → sau |
|---|---:|---:|---:|---:|
| Kiếm cũ | 10 | 41 | 20,5 → 20,5 | Chưa đo → 45,1 |
| Kiếm | 13 | 45 | 23,6 → 33,6 | 58,9 → 64,7 |
| Rìu | 25 | 30 | 45,0 → 37,5 | 67,5 → 55,5 |
| Thương | 15 | 48 | 48,0 → 36,0 | 84,0 → 64,8 |
| Dao găm | 10 | 57 | 18,1 → 35,6 | 45,3 → 78,4 |

[Đo lại bằng Godot](../tests/combat_tuning_check.gd) trong bản sao riêng với 60 bước vật lý mỗi giây. Bài thử giữ nút đánh, đếm số lần máu hình nộm giảm và kiểm tra từng lần trúng có sát thương hợp lệ. Công thức DPS bên dưới dùng xác suất chí mạng để so sánh các lượt thử.

- **Nhịp đánh.** Dao găm có chuỗi ba nhát. Kiếm thường hồi 0,35 giây cuối chuỗi, còn 0,28 giây khi dùng Gió. Mỗi nhát xét chí mạng riêng. Kiếm cũ và ba vũ khí còn lại hồi 0,5 giây khi chưa có Gió.
- **Ba điểm đầu.** Tấn Công cộng 4 mỗi bậc. Kiếm cũ lần lượt đạt 10, 14, 18 và 22. Kỹ năng dùng 50% phần sức đánh từ vũ khí, kể cả tiến hóa, trước khi nhân hệ số chiêu. Cộng hưởng cùng hệ vẫn cộng 20. Mua Băng, Z và X với ba điểm đầu cho kết quả sau.

| Vũ khí bậc I | Z | X riêng lẻ | Tổng Z rồi X khi còn dấu |
|---|---:|---:|---:|
| Kiếm | 16,5 | 33 | 69,5 |
| Rìu | 42,5 | 85 | 177,5 |
| Thương | 17,5 | 35 | 72,5 |
| Dao găm | 15 | 30 | 65 |

Cả ba cột đều đo bằng mức giảm máu của hình nộm. Rìu vẫn vượt trội khi kết hợp với Băng nhờ cộng hưởng. Phần thưởng khi X kích hoạt dấu Z được làm tròn lên theo đơn vị nội bộ. Cần theo dõi lợi thế này trong phòng đông quái.

- **Nộ và khống chế.** Trong 600 bước với Gió bậc I, dao găm trúng 33 lần và đầy Nộ sau khoảng 2,9 giây. Thương trúng 30 lần và đầy Nộ sau 3,1 giây. Với Sét, hình nộm chịu choáng 326/600 bước khi dùng dao găm, dài nhất 35 bước liên tiếp, so với 312/600 và 13 bước của thương. Giữ mức Nộ và choáng hiện tại, cần thử thêm khi có nhiều quái. Dao găm có lợi thế rõ ở cự ly gần khi đã nâng.
- **Castle F2 phòng A.** Grand Warrior ban ngày giảm từ 360 còn 324 HP và vẫn gây 24 sát thương cơ sở. Ba đợt có 972, 696 và 1.344 HP, tổng 3.012 so với 3.336 trước đây. Chưa đo thời gian dọn phòng. Không đổi cấu hình đợt hay quái B2.
- **Giờ Tận.** Trong Summit, kiểm tra trực tiếp lúc nổ. Đứng trên mốc sáng cuối giữ đủ máu. Đứng ngoài mốc khi không phòng thủ còn 14/100 hoặc 28/200 HP. Đòn thử 10% thông thường vẫn trừ 24/200 HP theo hệ số Castle. Người dùng xác nhận Duy đồng ý hai thay đổi về quái và boss.

Chưa chơi hết hành trình hoặc đối chiếu trên thiết bị di động thật. Ưu tiên tiếp theo là đo dọn phòng nhiều mục tiêu, số thuốc tiêu thụ và khả năng áp sát liên tục khi dùng dao găm.

---

## Số liệu và đề xuất trước khi nâng cấp

Các phần dưới đây giữ lại mốc so sánh trước khi chỉnh chỉ số.

## Vũ khí nào có lợi khi giữ đánh?

Trên Godot 4.7.2, mỗi vũ khí đánh một hình nộm trong 1.200 bước vật lý ở 60 Hz. Bài đo duy trì khoảng cách 1,6 m để cả thương khi lao lên và dao găm khi đứng yên đều có cơ hội chạm mục tiêu. Dùng vũ khí bậc gốc, không hệ, không kỹ năng, không thuốc. Số lần trúng được ghi khi máu hình nộm giảm. Đây là khả năng gây sát thương khi liên tục đánh trúng. Di chuyển, đánh nhiều mục tiêu, tầm với, khống chế và thời gian né đòn có thể thay đổi thứ hạng trong phòng thật.

| Vũ khí | Số lần trúng trong 20 giây | DPS kỳ vọng khi chưa nâng | DPS kỳ vọng khi nâng Tấn Công 3 bậc |
|---|---:|---:|---:|
| Kiếm cũ | 41 | 20,5 | Chưa đo |
| Kiếm | 41 | 23,6 | 58,9 |
| Rìu | 30 | 45,0 | 67,5 |
| Thương | 48 | 48,0 | 84,0 |
| Dao găm | 29 | 18,1 | 45,3 |

DPS kỳ vọng = số lần trúng × sát thương mỗi nhát × (1 + xác suất chí mạng) / 20. Chí mạng nhân đôi, kiếm có 15%, dao găm 25%. Phép tính dùng [đơn vị hiển thị](../scripts/combat_stats.gd) và loại bớt ảnh hưởng của may rủi trong lượt đo ngắn. Ở bậc gốc, thương có tầm xa nhất và DPS đơn mục tiêu cao gấp 2,65 lần dao găm. Rìu đánh rộng, có thêm lợi thế khi quái tụ lại.

**Thử nghiệm trên bản sao.** [Dao găm](../scenes/player/states/weapon_attack.gd) chỉ có một nhát mỗi chuỗi, nên gần như nhát nào cũng phải chờ 0,5 giây. Chỉ đổi số nhát từ 1 thành 3, vẫn giữ thời gian hồi và các [chỉ số vũ khí](../scripts/item_catalog.gd). Kết quả lên 57 lần trúng, tương đương 35,6 DPS ở bậc gốc và 89,1 DPS với ba điểm Tấn Công. Khi đã nâng, dao găm nhỉnh hơn thương khoảng 6% ở cự ly gần.

**Đề xuất thử tiếp.** Cho dao găm chuỗi ba nhát, chưa tăng sát thương mỗi nhát. So với thương ở phòng trống và phòng đông. Đo cả thời gian đầy Nộ vì mỗi lần trúng có thể cộng Nộ. Nếu dao găm áp đảo khi dùng hệ Gió hoặc Sét, thử chuỗi hai nhát trước khi giảm hiệu ứng nguyên tố. Với kiếm, thử giảm hồi cuối chuỗi từ 0,5 xuống 0,35 giây riêng cho kiếm thường và đo lại. Chưa có kết quả cho phương án kiếm.

## Nâng cấp và độ khó theo khu vực

**Ba điểm đầu.** Bài kiểm tra dùng số điểm của [Chơi mới](../scripts/autoload/game_manager.gd) và mua qua hệ thống kỹ năng. Kiếm cũ lần lượt tăng từ 10 lên 15, 20 và 25 sát thương. Một lựa chọn khác với cùng ba điểm là mở hệ Băng cùng Z và X. Khi đó chỉ số sát thương cơ sở của Z là 60 với rìu, 20 với kiếm hoặc dao găm. [Công thức kỹ năng](../scenes/player/states/skillstate.gd) tính cả sức đánh của vũ khí và cộng hưởng. Nên đo cả chuỗi Z, X và đánh thường trên cùng boss trước khi chỉnh. Nếu rìu vẫn vượt trội, thử chỉ cho 50% phần cộng sát thương riêng của vũ khí đi vào kỹ năng, giữ nguyên thưởng cộng hưởng.

**Phân bố máu theo đợt.** Bảng tính từ cấu hình phòng và chỉ số scene sau khi áp dụng hệ số [Basement](../scripts/basement_mob_balance.gd) hoặc [Castle](../scripts/castle_mob_balance.gd) vào từng quái, ở trạng thái ban ngày.

| Phòng | Đợt 1 | Đợt 2 | Đợt 3 | Tổng HP |
|---|---:|---:|---:|---:|
| [Basement B2 phòng 1](../levels/level_1/b2_regular_waves.tres) | 176 | 312 | 408 | 896 |
| [Basement B2 phòng 2](../levels/level_1/b2_room_2_waves.tres) | 232 | 256 | 408 | 896 |
| [Castle F2 phòng A](../levels/level_1/castle_guard_waves.tres) | 1.080 | 768 | 1.488 | 3.336 |

Hai phòng B2 đổi nhịp mà vẫn giữ tổng HP. Ở Castle F2, riêng ba chiến binh đợt đầu đã có 1.080 HP. Mỗi chiến binh có 360 HP, pháp sư chỉ có 24 HP, cả hai có sát thương cơ sở 24. Tổng máu cho thấy nguy cơ trận kéo dài sau khi giết pháp sư. Người chơi đã đi qua Garden và có thể mạnh hơn đáng kể khi tới Castle.

**Đề xuất kiểm chứng.** Dùng trang bị người chơi thực sự có lúc đến mỗi khu. Ghi thời gian dọn phòng, HP mất và số lần dùng thuốc trong ít nhất 5 lượt mỗi kiểu xây dựng nhân vật. Nếu thời gian dọn Castle F2 A cao hơn gấp đôi B2 mà phần lớn thời gian chỉ còn chiến binh, thử giảm 10–15% HP riêng chiến binh Castle trước khi giảm sát thương toàn tầng.

## Giờ Tận của Chronos

Trong [Summit](../levels/level_1/castle_summit.tscn), bài kiểm tra kích hoạt trực tiếp đoạn kết của [Giờ Tận](../scenes/enemies/chronos/chronos.gd#L372). Nhân vật ngoài mốc sáng, đủ 100 HP, không có khiên, không đỡ và không bất tử. Sau vụ nổ, HP về 0 và trạng thái kế tiếp là Dead. Sát thương trước phòng thủ bằng 86% máu tối đa nhân hệ số Castle 1,2, tức **103,2% máu tối đa**. Tăng máu đơn thuần không giúp sống sót.

Nếu muốn người chơi có thể cứu vãn sau một sai lầm, thử bỏ hệ số Castle riêng cho Giờ Tận, giữ 86% và cơ chế mốc sáng. Nếu chủ đích là bắt buộc đứng đúng mốc, nên báo rõ nguy cơ tử vong từ đầu đếm ngược và nhấn mạnh mốc cuối. Cần chơi trọn trận để đánh giá độ dễ đọc khi các hiệu ứng chồng lên nhau.

Chưa thử trên điện thoại thật, chưa đo nhiều người chơi hoặc chơi hết hành trình. Các mục tiêu thời gian và mức chỉnh là đề xuất để thử, chưa phải kết quả cân bằng đã được nhóm duyệt.
