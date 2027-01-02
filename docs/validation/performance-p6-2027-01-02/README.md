# Báo cáo P6 · Khử biên dịch WebGL khung đầu B1, gộp NavigationTrail vào MultiMesh và cắt texture nạp sớm

Ngày đo: 02/01/2027 · Nhánh `feature/maptexture` (trên nền `41a1730e` + P1–P5)  
Phạm vi xem xét: hiển thị bản đồ, giao diện, chuẩn bị tài nguyên và xuất gói (Lâm/Quân). Không chỉnh sửa chiến đấu/kỹ năng của Bảo (`scenes/player/`) hoặc AI/boss của Duy (`scenes/enemies/`). Chưa có xác nhận duyệt độc lập của đội.

## 1. Nguyên nhân gốc phát hiện trước khi sửa

1. **5 chương trình WebGL còn lại trên khung 1 B1 (`glfinal.log`, ~55–63 ms):**  
   - Truy vết GLSL (`diag_p6_shader.cjs.txt`) xác nhận 5 chương trình còn lại có độ dài GLSL trùng `90339..90447` nhưng thuộc một `MaterialKey` khác do `render_mode` / `texture_filter` nằm ở trạng thái pipeline GLES3 chứ không phải chuỗi GLSL.  
   - Quét sai khác các node `VisualInstance3D` chuyển từ ẩn sang hiện đúng khung 1 B1 (`p6_visdiff.gd.txt`) chỉ ra chính xác `/root/Stage/MentorGuide/FlyingBook` (`AnimatedSprite3D`: `billboard=1`, `texture_filter=NEAREST`, `shaded=false`, `alpha_cut=DISABLED`, **`no_depth_test=true`**) chưa từng được khởi động dưới màn tải (nhãn `Label3D` ở P5 chỉ phủ tổ hợp `LINEAR_WITH_MIPMAPS + no_depth_test`, cắt từ 10 xuống 5 chương trình).
2. **`NavigationTrail` gây thừa draw call và tạo mới buffer WebGL ở 12 Hz (`ui/navigation_trail.gd`, `levels/level_1/basement_compact/route_guide.gd`):**  
   - Dựng tới 256 `Sprite3D` rời (~100 chấm ở B1), cập nhật `.frame` trên CPU mỗi 1/12 giây gây đỉnh tạo buffer WebGL; `RouteGuide` chạy lại `find_path()` mỗi 0,2 giây ngay cả khi người chơi đứng yên.
3. **Quét toàn cây định kỳ ở `scenes/camera/wall_occlusion.gd`:**  
   - `_physics_process` gọi `root.find_children("*", "GridMap", true, false)` trên ~3.000 node mỗi 0,25 giây và băm `get_used_cells()` mỗi 0,10 giây cả khi chế độ làm mờ tường tắt.
4. **Texture nạp sớm qua autoload/story/UI và biểu tượng thần lực quá khổ:**  
   - `ui/cheat_story.gd` (qua autoload `InventoryMenu`) nạp sớm `space_cinematic.gd`, `opening_movie.gd`, `ending_art.gd` kéo theo ảnh Space Castle và atlas từ lúc `start`.  
   - `dialog/chapter_film.gd`, `dialog/arcana_story.gd`, `dialog/portraits/story_faces.gd`, `levels/level_1/basement_story.gd` nạp sớm toàn bộ ảnh thoại/chân dung nguyên tố ở mọi tầng.  
   - `ui/astral_teleport_menu.gd` nạp sớm `space_art.gd` (`space.png` 6,29 MiB).  
   - `ui/skill_tree_layout.gd::_build_reward_panel()` gọi `_ensure_inscription_art()` ngay trong `_ready()`, giữ 12,58 MiB ảnh Ấn dù bảng thưởng không mở.  
   - Ba ảnh `assets/ui/divine_powers/{core_of_cronos,portal_of_astral,core_of_orbit}.png` kích thước `1254×1254` (18,87 MiB RGBA8) nhưng chỉ vẽ dạng biểu tượng giao diện (`≤ 60 px` hoặc normalized UV).

## 2. Thay đổi đã triển khai trong P6

- **`ui/combat_warmup.gd` & `levels/objects/checkpoint/checkpoint_save_vfx.gd`**:  
  - Khởi động đồng thời một `Label3D` (`WarmupPromptLabel`), một `Sprite3D` khớp `MentorGuide/FlyingBook` (`WarmupOverlaySprite`: `NEAREST + billboard + unshaded + no_depth_test`) và một mẫu 1-instance `NavigationTrail` trong cùng khung `frame_post_draw` dưới màn che tải (không tăng số khung chờ).  
  - Giữ ẩn hai node nội bộ (`Node.INTERNAL_MODE_BACK`, `visible = false`) trong `CombatWarmup` để giữ bộ đếm tham chiếu `StandardMaterial3D` ≥ 1 mà vẫn giữ `get_child_count() == 0` và 0 node ngoài cây. Bỏ tạo/hủy `Label3D` lặp lại ở `checkpoint_save_vfx.warm_up()`.
- **`ui/navigation_trail.gd` & `levels/level_1/basement_compact/route_guide.gd`**:  
  - Thay mảng `Array[Sprite3D]` bằng một `MultiMeshInstance3D` (`TrailBatch`, giữ meta `mentor_route_direction` để `ExplorationFog` tiếp tục loại trừ) với shader unshaded chuẩn GLSL ES 3.0 tự tính khung hoạt ảnh 5×4 (12 Hz) trên GPU qua `TIME` + `INSTANCE_CUSTOM.x`, cập nhật `custom_aabb` theo đường đi, bỏ hoàn toàn `_process()`.  
  - Cache đường đi trong `RouteGuide._show_route()` khi người chơi dịch chuyển `< 0,15 m` và đích/trạng thái chưa đổi; hủy cache tại `_invalidate()`.
- **`scenes/camera/wall_occlusion.gd`**:  
  - Thay quét `find_children` định kỳ 0,25 giây bằng cờ `_scan_dirty` cập nhật qua tín hiệu `node_added` (và khi đổi `wall_occlusion_fade_enabled`); giảm tần suất băm `get_used_cells()` xuống 1,0 giây khi tường thấp đã dựng và không bật fade.
- **Trì hoãn nạp ảnh & giới hạn kích thước biểu tượng khi xuất**:  
  - `ui/cheat_story.gd`: đổi `space_cinematic.gd`, `opening_movie.gd`, `ending_script.gd`, `ending_art.gd` sang `load()` trong `_replay()` (giữ `const FILM` cho tương thích `story_jump_check.gd`).  
  - `dialog/chapter_film.gd`: đổi `void_art.gd` và `chapter_art.gd` sang `load()` trong `play()`.  
  - `dialog/portraits/story_faces.gd`: đổi 6 tờ biểu cảm sang `load()` theo nhu cầu trong `portrait()`.  
  - `dialog/arcana_story.gd`: đổi `story_sprites.gd` sang `load()` trong `_create_picture()`.  
  - `levels/level_1/basement_story.gd`: đổi `opening_movie.gd` sang `load()` trong `_play_opening()`.  
  - `ui/astral_teleport_menu.gd`: đổi `space_art.gd` sang `load()` trong `_ready()`.  
  - `ui/skill_tree_layout.gd`: bỏ gọi `_ensure_inscription_art()` sớm trong `_build_reward_panel()` (`_offer_card()` vẫn nạp đúng lúc dùng).  
  - `addons/web_pack/plugin.gd`: mở rộng trần `384 px` khi xuất Windows/Web cho 3 biểu tượng độc lập trong `assets/ui/divine_powers/`.

## 3. Điều kiện đo và lưu ý tải nền máy chủ

- Máy đo: AMD Ryzen 7 8845H, Radeon 780M Graphics, Windows, Godot 4.7.2-stable (GL Compatibility / ANGLE D3D11), Edge headless WebGL2 localhost, bản sao riêng `.tile-art-trial/p0-41a1730e/p6` (`ArcanaP0-41a1730e`, tách `APPDATA`/`LOCALAPPDATA` và hồ sơ Edge mới mỗi lượt).
- **Lưu ý quan trọng về điều kiện máy chủ:** Trong buổi đo P6, máy chủ có tải nền GPU/CPU khoảng 48% (`RobloxPlayerBeta` đang chạy song song trên cùng iGPU 780M). Do đó không thể so trực tiếp FPS của P6 với lượt P5 chạy ở buổi máy rảnh trước đó; báo cáo chạy **cặp đối chứng A/B liên tiếp trong cùng buổi** (`p5ab` vs `p6bwarm` trên Windows; `p5abweb` vs `p6bweb` trên Web) bên cạnh các chỉ số xác định không phụ thuộc tải máy (bộ nhớ texture, số node, số draw call, số chương trình WebGL biên dịch).
- Ghi chú kỹ thuật: Ba lượt đo release `p6bwarm`, `p6bweb`, `glp6b` chạy trên bản xuất trước chỉnh 2 dòng `Node.INTERNAL_MODE_BACK` trong `ui/combat_warmup.gd` (chỉ đổi cờ con nội bộ cho `get_child_count() == 0`, không đổi hành vi render/shader). Toàn bộ loạt kiểm tra hồi quy Batch B (771/771), kiểm tra orphan (`p6_lifetime`) và kiểm tra bản đồ (`check_map6`) chạy trên mã cuối đã có `INTERNAL_MODE_BACK`.

## 4. Kết quả đo A/B (cùng buổi, cùng tải nền)

### A. Web release (Edge headless WebGL2, 1280×720, viewport thực 1246×623)

| Chỉ số | P5 buổi rảnh (`p5web`) | P5 cùng buổi (`p5abweb`) | P6 cùng buổi (`p6bweb`) | Chênh P6 vs P5 cùng buổi |
|---|---:|---:|---:|---:|
| `start` texture | 309,88 MiB | 309,88 MiB | **188,14 MiB** | **-121,74 MiB (-39,3%)** |
| **B1 `entry` khung 1 (`max_ms`)** | 101,2 ms | 120,8 ms (`rAF 141,9 ms`) | **53,4 ms** (`rAF 74,3 ms`) | **-67,4 ms (-55,8%)** |
| **B1 `entry` pha vẽ khung 1** | 79,4 ms (`glfinal`) | 82,4 ms | **16,6 ms** (`14,7 ms` ở `glp6b`) | **-65,8 ms (-79,9%)** |
| **Số shader WebGL biên dịch khung 1 B1** | 5 (`glfinal`) | 5 | **0** (`glp6b`) | **-5 → 0 (-100%)** |
| B1 `entry` FPS / p95 / p99 | 57,58 / 20,8 / 43,1 | 44,18 / 33,4 / 48,3 | **50,40 / 28,6 / 44,9** | **+6,22 FPS / -4,8 / -3,4 ms** |
| B1 `idle` FPS / p95 / p99 / >50 ms | 60,03 / 20,1 / 21,7 / 0 | 45,79 / 35,5 / 43,4 / 2 | **54,97 / 26,0 / 31,5 / 0** | **+9,18 FPS / -9,5 / -11,9 ms** |
| B1 `walk` FPS / p95 / p99 / >50 ms | 60,02 / 20,4 / 22,4 / 0 | 46,62 / 31,8 / 50,0 / 2 | **51,44 / 27,1 / 37,3 / 0** | **+4,82 FPS / -4,7 / -12,7 ms** |
| B1 `draws` (`idle` / `walk`) | 253,8 / 254,5 | 253,8 / 254,5 | **234,8 / 235,5** | **-19,0 draws/khung** |
| B2 `draws` | 204,7 | 203,6 | **184,4** | **-19,2 draws/khung** |
| B1 khung 1 `bufferSubData` / `bufferData` | 287 / 443 (`glfinal`) | — | **87 / 343** (`glp6b`) | **-200 (-70%) / -100 (-23%)** |
| B1 / B2 / B3 / Castle texture | 723,58 / 799,40 / 748,04 / 811,05 MiB | 723,58 / 799,40 / 748,04 / 811,05 MiB | **605,93 / 680,69 / 629,33 / 700,32 MiB** | **-117,65 / -118,71 / -118,71 / -110,73 MiB** |
| B1 `load_b1` | 26.160,8 ms | 39.534,7 ms | **38.049,4 ms** | **-1.485,3 ms** |

*Ghi chú Castle Web:* Trong lượt `p6bweb`, đoạn `fight` bị nhiễu nền nhất thời (55,20 FPS, 6 khung > 50 ms, max 71,3 ms) so với `p5abweb` (58,22 FPS, 0 khung > 50 ms), không xuất hiện trên Windows (`p6bwarm` Castle tốt hơn `p5ab`: 59,51 vs 59,12 FPS, 0 khung > 50 ms). Cần đo lại trọn tuyến Web khi máy chủ hoàn toàn rảnh để xác nhận `entry < 50 ms` và `p95 ≤ 18 ms`.

### B. Windows release (ANGLE D3D11, 1280×720, warm cache)

| Chỉ số | P5 buổi rảnh (`p5warm`) | P5 cùng buổi (`p5ab`) | P6 cùng buổi (`p6bwarm`) | Chênh P6 vs P5 cùng buổi |
|---|---:|---:|---:|---:|
| `start` texture | 310,99 MiB | 310,99 MiB | **189,25 MiB** | **-121,74 MiB** |
| B1 `entry` FPS / p95 / p99 / max / >50 ms | 59,57 / 19,00 / 25,95 / 32,24 / 0 | 56,14 / 25,18 / 38,31 / 56,01 / 1 | **58,55 / 22,47 / 30,61 / 48,67 / 0** | **+2,41 FPS / -7,70 p99 / -7,34 max** |
| B1 `walk` FPS / p99 / max | 59,85 / 22,14 / 30,13 | 58,29 / 30,61 / 35,11 | **59,39 / 26,05 / 34,25** | **+1,10 FPS / -4,56 p99** |
| Castle `fight` FPS / p95 / p99 / max | 60,02 / 19,88 / 21,31 / 23,17 | 59,12 / 22,80 / 26,58 / 33,12 | **59,51 / 22,29 / 26,24 / 31,54** | **+0,39 FPS / -1,58 max** |
| Tải `B1 / B2 / B3 / Castle` (ms) | 3482 / 1382 / 833 / 1337 | 4621 / 1654 / 1086 / 1594 | **4578 / 1554 / 931 / 1441** | **Nhanh hơn cả 4 cảnh (-43 / -100 / -155 / -153 ms)** |
| B1 / B2 / B3 / Castle texture | 724,69 / 800,51 / 749,15 / 812,16 MiB | 724,69 / 800,51 / 749,15 / 812,16 MiB | **607,03 / 681,79 / 630,44 / 701,43 MiB** | **-117,66 / -118,72 / -118,71 / -110,73 MiB** |
| B1 `idle` Private Bytes | 1.406,43 MiB | 1.421,82 MiB | **1.303,30 MiB** | **-118,52 MiB** |
| B1 `walk` Private Bytes | 1.386,31 MiB | 1.443,03 MiB | **1.306,80 MiB** | **-136,23 MiB** |
| Castle `fight` Private Bytes | 1.585,95 MiB | 1.693,86 MiB | **1.580,96 MiB** | **-112,90 MiB** |
| **Peak Private Bytes** | 1.621,66 MiB | 1.743,62 MiB | **1.631,84 MiB** | **-111,78 MiB** |
| **Peak Working Set** | 1.087,73 MiB | 1.663,13 MiB | **1.493,23 MiB** | **-169,90 MiB** |
| B1 số node / `draws` (`idle`) | 3.092 / 239,8 | 3.092 / 239,8 | **2.984 / 220,8** | **-108 node / -19,0 draws** |

*Tổng mức giảm texture tích lũy từ P0 đến P6 tại B1:* `1.045,90 MiB → 607,03 MiB` (**-438,87 MiB, giảm 42,0%** trên Windows; Web còn `605,93 MiB`).

## 5. Kiểm tra hồi quy, vòng đời và hình ảnh

- `tests/fog_performance_check.gd`: **41/41 PASS** (`raw/fog_check.log`).
- `tests/web_performance_check.tscn`: **177/177 PASS** (`raw/web_performance_check.log`, gồm lỗi nạp `icon.svg` chủ ý và `get_child_count() == 0`).
- `tests/story_jump_check.gd`: **145/145 PASS** (`raw/story_jump_check.log`).
- `tests/chapter_film_check.tscn`: **175/175 PASS** (`raw/chapter_film_check.log`).
- `tests/divine_powers_check.tscn`: **51/51 PASS** (`raw/divine_powers_check.log`).
- `tests/checkpoint_astral_teleport_check.tscn`: **60/60 PASS** (`raw/checkpoint_astral_teleport_check.log`).
- `tests/the_unknow_ui_check.tscn`: **122/122 PASS** (`raw/the_unknow_ui_check.log`).
- `tests/navigation_presentation_check.tscn`: Toàn bộ kiểm tra `NavigationTrail` & `RouteGuide` ở B2, Castle F1/F2, Castle B2 và Tower Ascent đạt; đã xem trực tiếp ảnh `navigation-check-b2-compact.png`, `navigation-check-castle.png`, `navigation-check-tower.png` xác nhận dải chấm vàng sắc nét, đúng độ cao và loại trừ sương. (3 kiểm tra phím `M` mở biểu đồ Space vùng 0 bị mất tiêu điểm cửa sổ khi chạy song song ứng dụng nền; vùng 1 & 2 đạt).
- `lifetime.gd.txt` (3 vòng `B1 → B2 → menu`): **0 node ngoài cây** (`orphan_total=0`, `players_observed=6`, `players_alive=0`, `raw/p6_lifetime.log`).
- `check-map.gd.txt` (4 cảnh B1/B2/B3/Castle): **`CHECK_ERRORS 0`** (`raw/check_map6.log`), toàn bộ 4 mã băm tường (`3148309468`, `3797421735`, `2413667037`, `4100093049`) và 4 mã băm vết nứt sàn (`147226386`, `2256668917`, `1068647729`, `3970052237`) khớp 100% với P5 `final_map.log`.
- `check_icons.gd.txt`: cả hai gói PCK Windows và Web đều chứa 3 biểu tượng `divine_powers/*.png` ở đúng `(384, 384)` `PortableCompressedTexture2D`.
- Ba bài thử cũ (`wall_occlusion_check`, `route_guide_motion_check`, `b2_route_arrow_check`) tham chiếu tài nguyên/chữ ký đã bỏ trước P0 (`basement_full.tscn`, `ArcanaRewards`, `_set_arrow_route` 3 tham số); các mục kiểm tra còn hiệu lực trong `b2_route_arrow_check` đạt 46/48.

## 6. Giới hạn, lỗi còn lại và hướng tiếp theo

- Cần chạy lại 1 lượt đo Web/Windows khi máy chủ hoàn toàn rảnh (không có trò chơi 3D chạy nền) để chốt số `max_ms < 50 ms` trên B1 Web và đánh giá lại `p95 ≤ 18 ms` cùng phiên dài 12–30 phút.
- Cần xuất lại gói cuối nếu phát hành trực tiếp từ cây hiện tại để bao gồm sửa 2 dòng `INTERNAL_MODE_BACK` trong `ui/combat_warmup.gd`.
- Vẫn còn các cảnh báo nền có trước P0: UID `BattleFXFree` dùng đường dẫn dự phòng, thông báo `fallback_task_provider` của Edge, và 18–19 ObjectDB khi thoát engine.
- Chưa đo 1080p, RAM toàn trình duyệt Web, thiết bị yếu/di động hoặc chơi tay toàn chiến dịch; chưa có duyệt của Lâm/Quân và đội.

## 7. Hoàn tác

Hoàn tác toàn bộ P6 bằng cách trả lại 13 tệp mã sau về trạng thái P5 (giữ nguyên P1–P5):  
`ui/combat_warmup.gd`, `levels/objects/checkpoint/checkpoint_save_vfx.gd`, `ui/navigation_trail.gd`, `levels/level_1/basement_compact/route_guide.gd`, `scenes/camera/wall_occlusion.gd`, `ui/cheat_story.gd`, `dialog/chapter_film.gd`, `dialog/portraits/story_faces.gd`, `dialog/arcana_story.gd`, `levels/level_1/basement_story.gd`, `ui/astral_teleport_menu.gd`, `ui/skill_tree_layout.gd`, `addons/web_pack/plugin.gd`.
