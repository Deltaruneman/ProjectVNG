# N197: Hướng dẫn thực hành bắt buộc và wave mẫu

Đã triển khai trong workspace, chưa commit/push và chưa có đánh giá độc lập của người chơi/teammate.

Người mới nhận một yêu cầu rõ trên HUD tại từng thời điểm: di chuyển3m; nhảy và tiếp đất; chém trúng hình nộm3lần bằng hitbox melee native; lướt ít nhất1m; vào thế đỡ; mở sách/chọn nguyên tố/học phép đầu/đóng sách; thi triển phép; nhấn F tại trạm lưu đầu phòng. Cửa phòng tập đóng trong bài học. Chỉ sau bước F mới có1wave gồm2Skeleton Warriors và1Skeleton Mage hiện có. Hạ hết mới mở cửa và trả lại mục tiêu tuyến chính.

Hình nộm tạm ẩn/loại khỏi autoaim khi wave diễn ra. Quái nằm trong container Room1/Enemies để kế thừa aggro/navigation cả phòng; controller Onboarding sở hữu thời điểm bắt đầu/kết thúc, không thay AI hoặc shared BasementRoom. Native warning rings và khoảng cách5m được giữ. Wave tập không có XP/loot để tránh farm khi thử lại. Tiến độ nằm trong flags b1_practice_v2; chết ở wave chỉ thử lại wave, F dùng checkpoint native lưu kỹ năng trước trận. Save đã hoàn thành hoặc đã qua Room2/Room3/story B1 giữ lối đi mở. Thiếu skill do rollback trước trạm F quay lại bước học. Lượt mới3SP không đổi; legacy chưa tiến xa thiếu điểm chỉ được bù phần thiếu đến2total SP; nếu đã phân bổ nhánh khác, dùng chức năng Hoàn điểm sẵn có. Không ép tuyệt kỹ còn khóa theo level.

## Kết quả native được chọn

- practice-final:66/66, exit0. Input thật cho di chuyển/nhảy/giữ J/lướt/đỡ/mở-đóng sách/thi triển phép/F; chọn node sách qua signal native và click thật nút xác nhận. Đo học đúng thứ tự, không wave sớm, khoảng cách5m tại spawn, đúng3quái/1wave, native room aggro/di chuyển AI, pause, native chết/hồi sinh và kỹ năng giữ qua checkpoint, defeat accounting, gate collision, disk-load hoàn thành, legacy bypass, thiếu SP không cộng dồn.
- edges-final:8/8, exit0. Nhảy/chạy thật không vượt cổng; pause/dialogue không bỏ bước; mất kỹ năng do rollback về học; remap hợp lệ sang E trong memory và cast thật. Không ghi settings thật.
- room-waves-final:512assertions đạt, exit0. Giữ đủ kiểm tra phòng có thưởng: batch/5m/khoảng cách/finite waves/gates/reward uniqueness/restore/teardown. Chỉ lọc hai vòng duyệt bằng parent BasementRoom vì tutorial là provider không rương, được kiểm tra riêng.
- story-final:15/15, exit0. Native New Game3SP, intro, route/arrival/Continue/checkpoint/boss/door flows. Các trận/story dùng fixture điều khiển, không phải tự chơi toàn campaign.

Tổng601assertions đạt trong bốn lane được chọn; không failed assertion hoặc SCRIPT ERROR trong các lane này. Actual wave defeats trong fixture dùng native HurtArea với lethal damage có kiểm soát, không phải bằng chứng cân bằng/độ vui.

## Kiểm tra khác và giới hạn

Compact regression có216/217pass, exit1: kỳ vọng Ossuary1wave nhưng scene trước và sau đợt này đều resolve2waves. Probe native dùng archived B1/onboarding/route trước thay đổi xác nhận cấu hình giống hệt và puzzle không spawner; không sửa tài nguyên tác giả ngoài yêu cầu. Không ghi compact suite là pass. Old opening_onboarding_check mang giả định3bước tùy chọn/bảng thế giới/cửa luôn mở đã được thay thế bởi hai fixture mới, không được tính acceptance.

Known diagnostics: BattleFX invalid-UID fallback và cheat-menu anchor warning có sẵn; native FSM có cảnh báo thử đổi về cùng state ở một số tick. Chi tiết warning/error từng lane ở results.json. Không generator, sửa/discard source cache, production save/settings, export/publication/commit/push. Normal Editor-managed cache/UID updates và tất cả incoming map/combat/UI/NPC work được giữ. Mage5HP trong source được copy vào trial trước hai lane sample/room-waves cuối; source enemy prefab không bị sửa.

Physical mobile/touch/controller/Web/Safari/export, natural campaign/balance/performance, đánh giá khả năng nhận biết/độ vui của người mới và owner/reviewer agreement chưa được kiểm chứng. Binding nhãn đọc từ InputMap/mobile labels; desktop remap đã kiểm tra, thiết bị thật chưa thử. Lượt chơi đang chạy cần restart; dùng New Game để xem đầy đủ vì save đã qua khu tập được bypass.

## Artifacts và tính toàn vẹn

manifest.json ghi mỗi file/mục đích. hashes.json đối chiếu8runtime/testfiles cuối; dependency-hashes.json đối chiếu25dependency hiện có; tất cả source/trial trùng SHA256 tại thời điểm kiểm tra. invariants.json xác nhận toàn bộ packed GridMap cell data B1 nguyên vẹn. Các *.before.txt giữ incoming state trước đợt này. practice-*.png là ảnh native các bước/wave/gate và ba aspect ratios. fixture-history.txt phân biệt lỗi test/setup và lỗi aggro đã sửa, không tính lịch sử đó là pass. Không có teammate/human sign-off được suy diễn.
