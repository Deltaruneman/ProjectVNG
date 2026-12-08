# Mini Map · Design review

**Tower of Arcana: Day & Night** · 06/12/2026 · `features/visualchanged` · HEAD `51f37f86`

Audit tĩnh trên scene, script, resource wave, hội thoại và HUD đang có. Art tham chiếu là mockup Basement_1 ở lượt trước. Bản vẽ giản lược hình học, giữ thứ tự và hướng kết nối chính. Trạng thái đang chơi trong ảnh là ví dụ phục vụ duyệt. Lượt này chưa chạy playtest và chưa triển khai Mini Map.

## Bộ mockup

| Khu vực | Ảnh để duyệt |
| --- | --- |
| Basement_1 | [Trước Dark Fairy](01a-basement-1-truoc.svg) · [Quay lại sau Dark Fairy](01b-basement-1-sau.svg) |
| Basement_2 | [Trước Dark Fairy](02a-basement-2-truoc.svg) · [Quay lại sau Dark Fairy](02b-basement-2-sau.svg) |
| Basement_3 | [Sau Dark Fairy, trước khi nhặt chìa](03-basement-3.svg) |
| Garden | [Khu vườn](04-garden.svg) |
| Castle F1/F2 | [F1](05-castle-f1.svg) · [F2](06-castle-f2.svg) |
| Castle_B2 | [Đại sảnh đang giao chiến](07a-castle-b2-khoa.svg) · [Đã mở Cổng Tháp](07b-castle-b2-mo.svg) |

[Xem toàn bộ mockup](overview.png) · [Trục tiến trình đề xuất](08-truc-tien-trinh.svg) · [Bảng icon theo trạng thái](09-icon-trang-thai.svg).

Tam giác vàng chỉ Foxy, viền vàng sáng dùng cho phòng đang chơi, dấu tích xanh nhạt là phòng đã clear. Mặt phòng mờ và ổ khóa báo lối chưa tiếp cận được ở thời điểm minh họa. Nét đứt báo đường phụ hoặc vách ẩn. Annex Basement dùng sắc vàng/nâu sáng hơn ở phòng đã đi qua và nâu tối ở phòng chưa đi qua. Hình thoi xám là checkpoint chưa kích hoạt, hình thoi xanh dương là đã kích hoạt. Ký hiệu bậc biểu thị cầu thang hay lối chuyển khu, nhãn ghi đích đến. Riêng **Stair-way-to-heaven** có mây và vệt bậc sáng. Basement giữ than–đồng, Garden dùng xanh lá, Castle dùng khung rộng với màu đá tím xám và kim loại sáng.

## Flow đã xác minh

| Khu vực | Tuyến và điều kiện |
| --- | --- |
| **Basement_1** | Room1 là Tutorial có wave tập riêng qua Onboarding. Tuyến xuống B2 qua Room2 và Room3, mỗi phòng có 3 wave. Wave cuối Room3 là Undead Executioner. `ExitToB2` yêu cầu `bsm1_room3`. HUD tuyến chính đếm Room2 và Room3. |
| **Basement_2** | Room1 → Room2 → Room3, mỗi phòng 3 wave. Room3 kết thúc bằng Necromancer. `ExitToB3` yêu cầu `bsm2_room3`. |
| **Basement_3** | Spawn và tù nhân → Dark Fairy → Garden. `bsm3_boss` mở cả lối Garden và cầu thang quay về Annex B2. Quest tù nhân có mạch riêng: nhặt chìa bằng F, mở lồng, trao 1 Bình hồi phục và 2 nông sản Garden để nhận Bùa xích huyết. |
| **Garden** | Cửa tây bắc về Basement_3, cửa đông bắc sang Castle F1. Scene đặt hội thoại lần đầu trước cửa Castle. Khu trồng ở phía nam trục đường, bên cạnh dịch vụ thương nhân và bàn chế thuốc. Hai cửa dùng tuyến riêng với quest tù nhân. |
| **Castle F1** | Vào từ Garden ở phía đông → đại sảnh có Undead Executioner → cầu thang phía tây lên F2 bằng F. Cổng cầu thang thuộc encounter F1 và mở khi boss clear. Scene nối F1/F2 bằng cầu thang vật lý. |
| **Castle F2** | Từ đầu thang phía tây qua Room A → B → C. A/B có wave, C có wave và Necromancer. Cả ba phòng clear thì `castle_f2_cleared` mở `Door_to_next` sang Castle_B2. |
| **Castle_B2** | Từ cửa nam vào Đại sảnh. Kho binh khí rẽ tây, Thư viện rẽ đông, Điện sao phía bắc, Điện canh tháp nối Điện sao và Thư viện. Cả **5 phòng** clear thì bật `castle_b2_cleared`, mở cổng tháp và cho dùng Stair-way-to-heaven. Tại cổng sương, chọn **Có** để sang `castle_summit.tscn`. Ảnh trạng thái khóa biểu diễn Đại sảnh đang giao chiến, khi cổng encounter cản lối, không hàm ý bốn phòng còn lại có thứ tự clear cứng. |

## Extra room và Annex

| Khu | Điều kiện tìm được |
| --- | --- |
| **Annex B1/B2** | `FairySeal` và `FairyPassage` cùng kiểm `bsm3_boss`. Hội thoại sau Dark Fairy mô tả đúng đường quay lại **B3 → Annex B2 → Annex B1**, có đường về tương ứng. Trạng thái “sau” cho thấy hành lang và phòng phụ có thể tiếp cận. |
| **B1.5** | `HiddenGate_B1_5` trong scene đặt `hits_required = 3`. `secret_wall.gd` mở và lưu trạng thái khi đủ đòn. Đây là nhánh riêng với cờ Dark Fairy. Ảnh trước dùng viền nét đứt vàng/nâu và ổ khóa xám ở lối vào. Ảnh sau minh họa B1.5 đã khám phá và rương chưa mở. Hai trạng thái minh họa này độc lập với việc hạ Dark Fairy. |
| **B1 Annex** | Clear Ossuary đặt `b1_annex_1`, sau đó **F** mở Vault. Kéo cần ở WardenStores đặt `b1_annex_2`, cho kiểm tra vách của Forgotten Cache và Slime Arena. Các phòng này còn bước tương tác riêng. |
| **B2 Annex** | Clear SealedArchive đặt `b2_annex_1`, sau đó **F** kiểm tra vách Vault. Kích hoạt hai ấn ở RitualStudy đặt `b2_annex_2`, cho kiểm tra vách của Forgotten Cache và Sealed Arena. Các phòng này còn bước tương tác riêng. |
| **Castle_B2** | Reliquary, Scribe, Alchemy và Treasury lần lượt cần clear Kho binh khí, Thư viện, Điện sao và Điện canh tháp rồi kiểm tra lối ẩn bằng F. Mockup giữ các phòng bí mật chưa khám phá ngoài mặt bằng. |

### Đối chiếu “Mục tiêu & Nhiệm vụ”

`RouteGuide` dùng dấu vàng và tiến độ phòng cho B1/B2, hiển thị wave đang đánh và gợi ý gần cơ quan Annex. B3 hiện mục tiêu Garden sau clear và thêm dòng Giải cứu tù nhân. Túi đồ dùng cùng dữ liệu quest để chỉ dẫn thu hoạch và quay lại B3. Castle có chỉ báo wave Cổ thư. Castle_B2 có bộ đếm `CỔNG LÊN THÁP · n/5 phòng` ở gần góc phải. Khi duyệt HUD cần chốt cách đặt bộ đếm cạnh Mini Map để hai khối không đè nhau.

### Còn cần xác nhận trước khi triển khai

- **Traveler ở Basement_1.** Scene có NPC ở nhánh phía đông và cờ thưởng hội thoại riêng. Chưa xác minh được cờ mở cửa riêng của phòng NPC. Traveler đặt tại (110, 1, 54) phía đông B1. Ảnh giữ đoạn Hallway giản lược và dùng dấu hỏi xanh lá trước khi nhận quà, xám khi cờ `b1_side_room_research_reward` đã ghi nhận phần thưởng. Đây là marker NPC. Tuyến đi chính xác tới Traveler chưa được kiểm trong gameplay.
- **Mức lộ phòng bí mật.** Cần chốt việc hiện biểu tượng khóa mờ của B1.5 và Vault từ xa hay chỉ sau khi gặp dấu hiệu trong game. Các mockup dùng biểu tượng để thảo luận quy tắc hiển thị.
- **Nguồn “Mục tiêu & Nhiệm vụ”.** Đã đối chiếu HUD, Túi đồ và hội thoại trong project. Chưa tìm thấy một màn hình hoặc tài liệu riêng mang đúng tên này trong cây nguồn đã rà.


## Cập nhật để duyệt

- Castle F1 dùng đường biên xám dày cho arena. Icon Executioner là búa, Dark Fairy là cánh, Necromancer là đầu lâu. Các icon xuất hiện tại các encounter tương ứng đã đối chiếu.
- Prisoner dùng dấu chấm than vàng khi nhiệm vụ chưa xong và xám khi `b3_prisoner_rescue.phase` là `complete`. Ảnh B3 lấy mốc ngay sau boss. Bảng icon minh họa trạng thái hoàn thành ở lượt quay lại trao vật phẩm.
- B1.5 có rương `basement_b1_secret`. Vault của Annex B1 và B2 có rương riêng `b1_annex_secret_1` và `b2_annex_secret_1`. Mockup minh họa Vault B1 đã mở rương và Vault B2 chưa mở rương. Đây là mốc khám phá ví dụ. Quyết định cần duyệt là có giữ icon “đã mở” trên Mini Map hay thu nó sau khi người chơi nhặt xong. Script rương có thể bỏ node hiển thị sau khi mở, nên icon đánh dấu lịch sử sẽ cần đọc trạng thái đã lưu.
- Trục đề xuất đi qua Annex theo thứ tự B2 rồi B1 trước Garden. Trong gameplay đã audit, Castle và Garden vẫn dùng các cửa hiện tại. Người chơi có thể lên Garden ngay sau Dark Fairy, hoặc quay lại B3 từ Annex B2 để dùng lối Garden. Cần duyệt việc trình bày nhánh Annex như bước gợi ý hay mục tiêu phụ. Chưa xác minh đường nối trực tiếp Annex B1 → Garden.
- Scene đỉnh tháp hiện chỉ là điểm đến/cửa quay lại. **Heaven** và **Giant Boss sau Heaven** được ghi là nội dung dự kiến trên trục, chưa có mặt bằng, vị trí spawn hay điều kiện mở được xác minh.

### Nguồn trong project

- Scene tuyến chính trong `levels/level_1`. Cổng và vòng đời phòng trong `levels/objects/room/basement_room.gd` và `floor_exit.gd`.
- Bí mật và Annex trong `levels/level_1/secret_wall.gd`, `b1_relic_vault_door.gd`, `basement_expansion/{fairy_seal,fairy_passage,hidden_passage}.gd`, `basement_compact/mechanism_room.gd` và `dialog/timelines/basement_annex_opened.dtl`.
- Castle trong `levels/level_1/{castle_floors,castle_f2_progress}.gd` và `castle_b2/{castle_b2,tower_ascent,mist_gate,secret_passage}.gd`.
- HUD và quest trong `levels/level_1/basement_compact/route_guide.gd`, `ui/{inventory_menu,arcana_rewards}.gd` và `scripts/b3_rescue_quest.gd`.
