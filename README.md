# Tower of Arcana

**Tower of Arcana** là game nhập vai hành động kết hợp nhân vật pixel art với bản đồ 3D.
Bạn điều khiển **The Unknown** cùng Cổ Thư tìm đường về nhà qua bốn tháp.
Những quyết định ở Garden dẫn tới **bảy kết thúc**.

![Menu chính của Tower of Arcana với nhân vật The Unknown và các lựa chọn chơi](docs/validation/feature-removal-2026-12-12/main-menu.png)

## Chạy game

Dùng **Godot 4.7.2** để khớp với phiên bản nhóm đã kiểm thử. Dự án dùng
**GL Compatibility** và đã kèm plugin [Dialogic](addons/dialogic/).

1. Trên GitHub, chọn **Code → Download ZIP** rồi giải nén vào thư mục `Tower of Arcana`. Nếu dùng Git, sao chép URL trong **Code → HTTPS** và chạy `git clone "<URL>" "Tower of Arcana"` với URL vừa sao chép.
2. Trong Godot Project Manager, chọn **Import**, mở [project.godot](project.godot) và chờ Godot nhập tài nguyên.
3. Nhấn **F5** để mở [menu chính](ui/main_menu.tscn).
4. Chọn **Chơi mới** để bắt đầu tại [Basement B1](levels/level_1/basement_1.tscn), hoặc **Tiếp tục** để trở lại checkpoint đã lưu. Nếu chưa có bản lưu hoặc checkpoint không tương thích, nút **Tiếp tục** sẽ bị khóa.

> [!WARNING]
> **Chơi mới** và **New Game+** sẽ xóa tiến trình lượt cũ sau khi bạn xác nhận ở menu. Danh sách kết thúc đã mở được giữ lại.
> Phím F9 không còn đặt lại tiến trình. Cài đặt cá nhân nằm riêng trong `user://settings.cfg`.

## Hành trình

**Basement B1 → B2 → B3 → Garden → Thời Gian → Không Gian → Trọng Lực → Hư Không → Garden**

Khi về Garden, bạn có thể đọc lại ký ức trong từng dấu ấn. Bỏ qua phim vẫn cho bạn tự chọn. Sau khi mở kết thúc 05 hoặc 06, chọn **Chơi mới → New Game+** để bắt đầu từ cấp 1 với lời thoại mới. Trên PC, nhấn **P → Xem lại hoạt cảnh** để xem lại các kết thúc đã mở. [Điều kiện của cả bảy kết thúc, có tiết lộ cốt truyện](docs/cot-truyen-tower-of-arcana.md#bay-ket-thuc).

- **Basement** có các phòng chiến đấu theo đợt, bẫy và rương thưởng. Từ B3, bạn có thể đi qua nhánh Annex ở B2 và B1 rồi trở lại B3. Sau khi hạ boss B3, nhấn `F` tại cổng Garden để kích hoạt, thả phím và nhấn lại khi cổng sẵn sàng.
- **Garden** có điểm nghỉ để chuyển giữa ngày và đêm. Một số loại quái thay đổi tốc độ và nhịp tấn công theo thời điểm bạn vào phòng.
- **Castle** có hai tầng trong cùng một scene. Hoàn thành các phòng ở tầng trên để mở đường xuống Castle B2. Sau khi vượt qua các phòng ở B2, đi qua cổng sương để lên [Summit](levels/level_1/castle_summit.tscn).

Bạn bắt đầu với **1 SP** và nhận **1 SP mỗi lần lên cấp**. Chọn hệ miễn phí trong Sách rồi dùng điểm đầu tiên học `Z`. Sau đó bạn có thể mua nội tại hoặc học `X` với 1 SP. Tuyệt kỹ `C` cần `X` và 2 SP. Các chiêu tự trang bị khi học.

Mỗi hệ có ba nội tại, mỗi nội tại có ba bậc giá 1 SP mỗi bậc. Ngoài nâng sát thương Z, Gió tăng tốc chạy và giúp hồi lướt khi kích dấu, Lửa tăng sát thương đòn thường lên mục tiêu cháy hoặc ít máu, Băng tăng thời gian đỡ và tạo giáp khi kích dấu, Sét tăng chí mạng và giúp hồi Z/X khi đánh chí mạng. Kích dấu bằng cách đánh trúng với Z rồi dùng đòn thường hoặc kỹ năng gây sát thương trong 4 giây.

Từ cấp 2 đến 9, mỗi cấp tự cộng 5 HP tối đa. Sức đánh tăng 2 ở cấp chẵn và 1 ở cấp lẻ. Sát thương được làm tròn đến đơn vị HP sau khi tính các hệ số và phần hấp thụ. Xem chỉ số ở trang Nhân vật. Hoàn điểm để đổi hệ vẫn giữ phần tăng theo cấp.

## Điều khiển

Đây là phím mặc định trong [project.godot](project.godot). Để xem hoặc đổi phím,
vào **Cài đặt → Điều khiển** rồi chọn **Áp dụng** để lưu.

| Hành động | Phím hoặc chuột |
| --- | --- |
| Di chuyển | `W` `A` `S` `D` hoặc các phím mũi tên |
| Tấn công liên tục | Giữ `J` hoặc chuột trái |
| Lướt | `Shift` hoặc `K` |
| Đỡ đòn | `L` hoặc chuột phải |
| Dùng kỹ năng | `Z` hoặc `X` cho từng ô, `U` cho ô đang chọn |
| Dùng tuyệt kỹ đã mở khóa | `C` khi đầy Nộ và chiêu đã hồi |
| Ném vũ khí chính ở dạng thường | `E` |
| Nhấc hoặc ném vật thể | `G` |
| Tương tác | `F` |
| Dùng vật phẩm nhanh | `Q` |
| Mở túi đồ hoặc sách kỹ năng | `B` mở túi, `T` mở sách |
| Mở rộng hoặc thu gọn bản đồ sau phần hướng dẫn | `M` |
| Tạm dừng khi đang chơi | `Tab` hoặc `Esc` |
| Chuyển tiếp hội thoại | `Enter`, `Space`, `X` hoặc chuột trái |

**Khi đánh thường**, `J` và chuột trái đều tự nhắm. Nhân vật ưu tiên quái theo
hướng di chuyển, rồi mới chọn quái gần nhất. Khi đứng yên, nhân vật chọn quái
gần nhất trong tầm. Di chuột không đổi hướng chém.

**Khi phòng thủ**, lướt để ngắt đòn đánh ngay hoặc nhấn đỡ khi nhát chém sắp kết thúc.
Lướt tốn 20 thể lực, đỡ tốn 15. Nếu dùng hết thể lực, bạn vẫn hoàn thành động tác
rồi mới kiệt sức trong một giây.

**Khi dùng kỹ năng**, nhấn nhanh để tự ngắm mục tiêu gần nhất hoặc giữ phím
để ngắm bằng chuột rồi thả. Trong hội thoại, game tạm dừng và `X` dùng để đọc tiếp.
Khi thấy dấu nguyên tố trên đầu quái, hãy đánh thường vào quái đó trước khi dấu
biến mất để gây thêm sát thương và hồi thể lực.

**Trên màn hình cảm ứng**, dùng cần điều khiển bên trái để di chuyển. Giữ **ĐÁNH**
để tấn công liên tục, kéo để chỉnh hướng. Các nút **DÙNG** và **MANG** xuất hiện
theo ngữ cảnh.

## Dành cho người phát triển

| Thư mục | Nội dung |
| --- | --- |
| [levels/level_1/](levels/level_1/) và [levels/objects/](levels/objects/) | Bản đồ, phòng, cửa, checkpoint và cơ chế chuyển tầng |
| [scenes/player/](scenes/player/) và [scenes/enemies/](scenes/enemies/) | Nhân vật, trạng thái chiến đấu, quái và boss |
| [scripts/](scripts/) và [scripts/autoload/](scripts/autoload/) | Logic dùng chung, tiến trình, lưu game, cài đặt và nhạc nền |
| [ui/](ui/) và [dialog/](dialog/) | Menu, HUD, bản đồ, điều khiển cảm ứng và hội thoại |
| [assets/](assets/) | Đồ họa, âm thanh, hiệu ứng và tài nguyên bên thứ ba |
| [tests/](tests/) và [tools/](tools/) | Scene kiểm thử và công cụ hỗ trợ phát triển |

### Chạy thử và xuất game

**F6** chạy scene đang mở. Khi chạy trực tiếp một màn bằng `--scene`,
[GameManager](scripts/autoload/game_manager.gd) bỏ qua việc khôi phục vị trí checkpoint
lúc khởi động. Game vẫn có thể ghi tiến trình. Dùng **F5** để kiểm tra luồng từ menu.

Trên Windows, chạy lệnh sau từ thư mục gốc để tạo bản sao có dữ liệu người dùng riêng.
Thay đường dẫn mẫu bằng đường dẫn đến Godot trên máy của bạn.

```powershell
.\tools\run_visual_trial.ps1 -PrepareOnly -GodotPath "C:\Godot\Godot_v4.7.2-stable_win64.exe"
```

Với `-PrepareOnly`, [script](tools/run_visual_trial.ps1) chỉ tạo bản sao.
Tìm đường dẫn trong trường `project` của kết quả rồi mở `project.godot` tại đó.

Để xuất game, vào **Project → Export** và chọn một trong bốn [preset](export_presets.cfg)
cho Web, Linux, Windows Desktop hoặc Android. Chọn lại đường dẫn đầu ra trên máy của bạn.

### Phạm vi đã kiểm thử

- [Kiểm thử màn chơi và hội thoại](specs/001-integrate-basement-stage/validation.md) ghi nhận 41/41 kiểm tra đạt trên Windows ngày 15/12/2026 cho các tình huống hội thoại, tạm dừng đợt quái và chuyển cảnh.
- [Kiểm thử cảm ứng và Web](specs/002-mobile-controls/validation.md) ghi nhận các lần chạy trên Windows và Edge giả lập Android. Các kết quả này chưa bao phủ toàn bộ hành trình từ đầu đến cuối hay trải nghiệm trên thiết bị Android và iPhone thật.

### Đóng góp và giấy phép

Đọc [quy ước dự án](.specify/memory/constitution.md) và [hướng dẫn làm việc](AGENTS.md)
trước khi sửa. Trao đổi với người phụ trách hệ thống liên quan, ghi lại thay đổi và
kết quả kiểm thử trong [nhật ký dự án](docs/project-changes-2026-11-14.txt).

Kho mã chưa có giấy phép chung cho toàn dự án. Một số gói trong [assets/vendor/](assets/vendor/)
có giấy phép riêng. Hãy kiểm tra điều khoản của từng gói và xin phép chủ sở hữu
trước khi sử dụng lại nội dung chưa được cấp phép.
