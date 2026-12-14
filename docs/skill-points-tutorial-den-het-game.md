# Skill Points từ Tutorial đến hết game

Ngày đối chiếu: 14/12/2026. Sinh từ resource của bản hiện tại bằng `tools/campaign_progression_report.tscn`. Đây là phép tính theo dữ liệu, không phải kết quả chơi liên tục toàn game.

## Quy tắc

- New Game: level 1, 0 EXP, **3 SP khởi đầu**. Mỗi lần lên level: **+3 SP**. Mỗi đơn vị EXP pickup hiện cho **10 EXP**.
- EXP lên level kế: `120 + (level − 1) × 60`. EXP dư được giữ. Tổng EXP để đạt level L: `30 × (L − 1) × (L + 2)`.
- Tổng SP đã cấp = `3 + 3 × (level − 1)`. SP còn dùng = tổng đã cấp trừ SP đã phân bổ. Bảng không tự quyết định cách build.
- Tutorial ở **B1/Room1**: dummy và 1 Warrior của Wave mẫu **0 EXP**, không lên level. Học 1 hệ (1 SP) + skill Z (1 SP) thường còn 1 SP; nếu chi thêm thì số còn lại khác. Skip không tự cho thêm EXP.
- Bảng giả định New Game, nhặt đủ EXP, dọn mỗi encounter đúng một lần, không chết/rollback, không cheat. Quái triệu hồi của Executioner/Necromancer, bản sao Ninja: **0 EXP**, nên không farm thêm SP từ chúng.
- Dark Fairy có drop thường 0 nhưng thưởng defeat **5 đơn vị = 50 EXP**; Demon Slime thưởng defeat **10 đơn vị = 100 EXP**. Chỉ tính một lần, không cộng thêm drop 0. Chronos cho **0 EXP** hiện tại.
- Rương loot, puzzle, NPC, Garden shop/trồng cây, đi cầu thang và chuyển màn không tự cấp EXP trong tuyến này. Reward API cũ không phải bằng chứng được gọi trong gameplay.

## Lộ trình quét sạch dùng để tính

B1 chính → B2 chính → Dark Fairy B3 → quay lại nhánh B2 (SealedArchive, RitualStudy, Warden) → nhánh B1 (Ossuary, WardenStores, Demon Slime) → trở về B3 → Garden → Castle (Bringer rồi Nightborne, F2 A/B/C) → Castle B2 (Hall, Armory, Archives, Observatory, Sanctum) → Summit/Chronos. Khu phụ có thể đi ở thời điểm khác sau khi mở khóa; đổi thứ tự sẽ đổi phòng lên level. Thứ tự hạ quái trong cùng wave không cố định, vì vậy chỉ xác định **wave và lượng EXP cần nhặt trong wave**, không gán cứng con quái thứ mấy.

## Toàn bộ mốc theo từng Wave — có dọn nhánh phụ

| Màn / phòng | Wave / nguồn EXP | EXP nhận | EXP tích lũy | Level sau mốc | EXP dư / cần tiếp | SP mới | Tổng SP đã cấp |
|---|---|---:|---:|---:|---:|---:|---:|
| B1 / Room1 Tutorial | Dummy + 1 Warrior tập | 0 | 0 | 1 | 0/120 | 3 ban đầu | 3 |
| basement_1 / B1/Room2 | Wave 1: 3 skeleton_warrior | 30 | 30 | 1 | 30/120 | — | 3 |
| basement_1 / B1/Room2 | Wave 2: 2 skeleton_warrior, 2 skeleton_mage | 40 | 70 | 1 | 70/120 | — | 3 |
| basement_1 / B1/Room2 | Wave 3: 4 skeleton_warrior, 1 skeleton_mage, 1 evil_wizard_1 | 80 | 150 | 2 | 30/180 | +3 | 6 |
| basement_1 / B1/Room3 | Wave 1: 4 skeleton_warrior | 40 | 190 | 2 | 70/180 | — | 6 |
| basement_1 / B1/Room3 | Wave 2: 3 skeleton_warrior, 3 skeleton_mage | 60 | 250 | 2 | 130/180 | — | 6 |
| basement_1 / B1/Room3 | Wave 3: 1 undead_executioner | 10 | 260 | 2 | 140/180 | — | 6 |
| basement_2 / B2/Room1 | Wave 1: 2 skeleton_warrior, 1 skeleton_mage | 30 | 290 | 2 | 170/180 | — | 6 |
| basement_2 / B2/Room1 | Wave 2: 1 skeleton_warrior, 2 skeleton_mage, 1 evil_wizard_2 | 60 | 350 | 3 | 50/240 | +3 | 9 |
| basement_2 / B2/Room1 | Wave 3: 2 skeleton_warrior, 2 skeleton_mage, 1 evil_wizard_1, 1 evil_wizard_2 | 100 | 450 | 3 | 150/240 | — | 9 |
| basement_2 / B2/Room2 | Wave 1: 2 skeleton_warrior, 1 skeleton_mage | 30 | 480 | 3 | 180/240 | — | 9 |
| basement_2 / B2/Room2 | Wave 2: 1 skeleton_warrior, 2 skeleton_mage, 1 evil_wizard_2 | 60 | 540 | 4 | 0/300 | +3 | 12 |
| basement_2 / B2/Room2 | Wave 3: 2 skeleton_warrior, 2 skeleton_mage, 1 evil_wizard_1, 1 evil_wizard_2 | 100 | 640 | 4 | 100/300 | — | 12 |
| basement_2 / B2/Room3 | Wave 1: 2 skeleton_warrior, 1 skeleton_mage, 1 evil_wizard_2 | 60 | 700 | 4 | 160/300 | — | 12 |
| basement_2 / B2/Room3 | Wave 2: 2 skeleton_warrior, 2 skeleton_mage, 1 evil_wizard_1, 1 evil_wizard_2 | 100 | 800 | 4 | 260/300 | — | 12 |
| basement_2 / B2/Room3 | Wave 3: 1 necromancer | 100 | 900 | 5 | 60/360 | +3 | 15 |
| basement_3 / B3/BossRoom | Wave 1: 1 darkfairy | 50 | 950 | 5 | 110/360 | — | 15 |
| basement_2 / B2/Expansion/SealedArchive | Wave 1: 2 skeleton_warrior, 1 skeleton_mage | 30 | 980 | 5 | 140/360 | — | 15 |
| basement_2 / B2/Expansion/SealedArchive | Wave 2: 2 skeleton_warrior, 1 evil_wizard_1, 1 evil_wizard_2 | 80 | 1060 | 5 | 220/360 | — | 15 |
| basement_2 / B2/Expansion/RitualStudy | Puzzle / loot, không có Wave | 0 | 1060 | 5 | 220/360 | — | 15 |
| basement_2 / B2/Expansion/SealedArena/Warden | Wave 1: 3 skeleton_warrior | 30 | 1090 | 5 | 250/360 | — | 15 |
| basement_2 / B2/Expansion/SealedArena/Warden | Wave 2: 1 undead_executioner | 10 | 1100 | 5 | 260/360 | — | 15 |
| basement_1 / B1/Expansion/Ossuary | Wave 1: 3 skeleton_warrior | 30 | 1130 | 5 | 290/360 | — | 15 |
| basement_1 / B1/Expansion/Ossuary | Wave 2: 2 skeleton_warrior, 2 skeleton_mage | 40 | 1170 | 5 | 330/360 | — | 15 |
| basement_1 / B1/Expansion/WardenStores | Puzzle / loot, không có Wave | 0 | 1170 | 5 | 330/360 | — | 15 |
| basement_1 / B1/Expansion/SlimeArena/DemonSlime | Wave 1: 3 skeleton_warrior | 30 | 1200 | 6 | 0/420 | +3 | 18 |
| basement_1 / B1/Expansion/SlimeArena/DemonSlime | Wave 2: 1 demon_slime | 100 | 1300 | 6 | 100/420 | — | 18 |
| castle / UndeadExecutionerEncounter/UndeadExecutioner | Boss ngoài Wave | 100 | 1400 | 6 | 200/420 | — | 18 |
| castle / NecromancerEncounter/Necromancer | Boss ngoài Wave | 100 | 1500 | 6 | 300/420 | — | 18 |
| castle / F2/Rooms/RoomA | Wave 1: 3 castle_grandwarrior | 30 | 1530 | 6 | 330/420 | — | 18 |
| castle / F2/Rooms/RoomA | Wave 2: 2 castle_grandwarrior, 2 castle_grandmage | 40 | 1570 | 6 | 370/420 | — | 18 |
| castle / F2/Rooms/RoomA | Wave 3: 4 castle_grandwarrior, 2 castle_grandmage | 60 | 1630 | 7 | 10/480 | +3 | 21 |
| castle / F2/Rooms/RoomB | Wave 1: 2 castle_grandwarrior, 1 castle_grandmage | 30 | 1660 | 7 | 40/480 | — | 21 |
| castle / F2/Rooms/RoomB | Wave 2: 1 castle_grandwarrior, 2 castle_grandmage, 1 castle_lunar | 60 | 1720 | 7 | 100/480 | — | 21 |
| castle / F2/Rooms/RoomB | Wave 3: 2 castle_grandwarrior, 2 castle_grandmage, 1 castle_solar, 1 castle_lunar | 100 | 1820 | 7 | 200/480 | — | 21 |
| castle / F2/Rooms/RoomC | Wave 1: 2 castle_grandwarrior, 1 castle_grandmage | 30 | 1850 | 7 | 230/480 | — | 21 |
| castle / F2/Rooms/RoomC | Wave 2: 1 castle_grandwarrior, 2 castle_grandmage, 1 castle_lunar | 60 | 1910 | 7 | 290/480 | — | 21 |
| castle / F2/Rooms/RoomC | Wave 3: 2 castle_grandwarrior, 2 castle_grandmage, 1 castle_solar, 1 castle_lunar | 100 | 2010 | 7 | 390/480 | — | 21 |
| castle_b2 / Rooms/Hall | Wave 1: 2 castle_grandwarrior, 1 castle_grandmage | 30 | 2040 | 7 | 420/480 | — | 21 |
| castle_b2 / Rooms/Hall | Wave 2: 2 castle_grandwarrior, 1 castle_lunar, 1 castle_grandmage | 60 | 2100 | 8 | 0/540 | +3 | 24 |
| castle_b2 / Rooms/Armory | Wave 1: 2 castle_grandwarrior, 1 castle_grandmage | 30 | 2130 | 8 | 30/540 | — | 24 |
| castle_b2 / Rooms/Armory | Wave 2: 2 castle_grandwarrior, 1 castle_lunar, 1 castle_grandmage | 60 | 2190 | 8 | 90/540 | — | 24 |
| castle_b2 / Rooms/Archives | Wave 1: 2 castle_grandmage, 1 castle_grandwarrior | 30 | 2220 | 8 | 120/540 | — | 24 |
| castle_b2 / Rooms/Archives | Wave 2: 1 castle_solar, 1 castle_lunar, 2 castle_grandwarrior | 80 | 2300 | 8 | 200/540 | — | 24 |
| castle_b2 / Rooms/Observatory | Wave 1: 2 castle_grandmage, 1 castle_grandwarrior | 30 | 2330 | 8 | 230/540 | — | 24 |
| castle_b2 / Rooms/Observatory | Wave 2: 1 castle_solar, 1 castle_lunar, 2 castle_grandwarrior | 80 | 2410 | 8 | 310/540 | — | 24 |
| castle_b2 / Rooms/Sanctum | Wave 1: 2 castle_grandwarrior, 1 castle_grandmage | 30 | 2440 | 8 | 340/540 | — | 24 |
| castle_b2 / Rooms/Sanctum | Wave 2: 2 castle_grandwarrior, 1 castle_lunar, 1 castle_grandmage | 60 | 2500 | 8 | 400/540 | — | 24 |
| castle_summit / Arena/Chronos | Boss ngoài Wave | 0 | 2500 | 8 | 400/540 | — | 24 |

**Kết thúc quét sạch: 2500 EXP, level 8, 400/540 EXP tới level kế; 21 SP đã kiếm từ lên level + 3 SP ban đầu = 24 SP tổng cộng.**

## Danh sách lần nhận thêm Skill Point

| Level đạt | Màn / phòng / wave | Ngưỡng EXP toàn game | EXP cần thu trong wave đó | SP nhận | Tổng SP đã cấp |
|---:|---|---:|---:|---:|---:|
| 2 | basement_1 / B1/Room2 — Wave 3: 4 skeleton_warrior, 1 skeleton_mage, 1 evil_wizard_1 | 120 | 50/80 | +3 | 6 |
| 3 | basement_2 / B2/Room1 — Wave 2: 1 skeleton_warrior, 2 skeleton_mage, 1 evil_wizard_2 | 300 | 10/60 | +3 | 9 |
| 4 | basement_2 / B2/Room2 — Wave 2: 1 skeleton_warrior, 2 skeleton_mage, 1 evil_wizard_2 | 540 | 60/60 | +3 | 12 |
| 5 | basement_2 / B2/Room3 — Wave 3: 1 necromancer | 840 | 40/100 | +3 | 15 |
| 6 | basement_1 / B1/Expansion/SlimeArena/DemonSlime — Wave 1: 3 skeleton_warrior | 1200 | 30/30 | +3 | 18 |
| 7 | castle / F2/Rooms/RoomA — Wave 3: 4 castle_grandwarrior, 2 castle_grandmage | 1620 | 50/60 | +3 | 21 |
| 8 | castle_b2 / Rooms/Hall — Wave 2: 2 castle_grandwarrior, 1 castle_lunar, 1 castle_grandmage | 2100 | 60/60 | +3 | 24 |

## Tuyến chính nếu bỏ toàn bộ nhánh Expansion

Cùng thứ tự ở trên, bỏ SealedArchive/RitualStudy/Warden/Ossuary/WardenStores/Demon Slime. Bảng sau ghi mọi lần lên level, giúp so sánh chênh lệch khi bỏ khu phụ.

| Level đạt | Màn / phòng / wave | Ngưỡng EXP toàn game | EXP cần thu trong wave đó | SP nhận | Tổng SP đã cấp |
|---:|---|---:|---:|---:|---:|
| 2 | basement_1 / B1/Room2 — Wave 3: 4 skeleton_warrior, 1 skeleton_mage, 1 evil_wizard_1 | 120 | 50/80 | +3 | 6 |
| 3 | basement_2 / B2/Room1 — Wave 2: 1 skeleton_warrior, 2 skeleton_mage, 1 evil_wizard_2 | 300 | 10/60 | +3 | 9 |
| 4 | basement_2 / B2/Room2 — Wave 2: 1 skeleton_warrior, 2 skeleton_mage, 1 evil_wizard_2 | 540 | 60/60 | +3 | 12 |
| 5 | basement_2 / B2/Room3 — Wave 3: 1 necromancer | 840 | 40/100 | +3 | 15 |
| 6 | castle / F2/Rooms/RoomA — Wave 2: 2 castle_grandwarrior, 2 castle_grandmage | 1200 | 20/40 | +3 | 18 |
| 7 | castle / F2/Rooms/RoomC — Wave 3: 2 castle_grandwarrior, 2 castle_grandmage, 1 castle_solar, 1 castle_lunar | 1620 | 60/100 | +3 | 21 |
| 8 | castle_b2 / Rooms/Sanctum — Wave 2: 2 castle_grandwarrior, 1 castle_lunar, 1 castle_grandmage | 2100 | 10/60 | +3 | 24 |

Tuyến chính kết thúc: **2150 EXP, level 8, 50/540 EXP, tổng 24 SP**.

## Giá Skill Point và ảnh hưởng cân bằng

- Mỗi rank nhánh nhân vật: 1 SP. Tấn Công có 3 rank, mới cộng +5/+10/+15 sát thương thường so với rank 0.
- Mỗi hệ: mở hệ 1 SP, Z 1 SP, X 1 SP, tuyệt kỹ 4 SP; đủ một hệ cần 7 SP.
- Thương mọi bậc: reach 1,9 → 1,71 (−10%); width và bonus sát thương giữ nguyên.
- Có thể xem SP khả dụng thực tế trong Book; tổng trong bảng bao gồm điểm đã tiêu.

## Nguồn và giới hạn

`scripts/skill_progression.gd`, `scripts/autoload/game_manager.gd::award_experience`, `levels/level_1/basement_onboarding.gd::_on_sample_enemy`, `scripts/enemy.gd`, `scenes/enemies/darkfairy/darkfairy.gd::_finish_defeat`, `scenes/enemies/demon_slime/demon_slime.gd`, và các scene/resource wave liệt kê trong census JSON. Bản B3 đang chơi là `basement_3.tscn`; không tính scene thử cũ `basement_b3.tscn`, `basement_full.tscn` hoặc resource wave không còn gắn vào tuyến.

Các mốc là phép tính theo resource và thứ tự giả định. Chưa xác nhận bằng một lượt chơi tự nhiên toàn tuyến, chưa có reviewer/teammate sign-off. Nếu đổi roster, reward hoặc đường đi, cần sinh lại báo cáo.
