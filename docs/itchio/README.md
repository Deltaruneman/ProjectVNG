# Tower of Arcana — itch.io theme

## Revision requested 2026-12-23 (recorded before implementation)

- User requests Web play at the top, current images instead of old Foxy-era
  captures, and a more suitable font. Scope remains this presentation kit/log.
- Acceptance: actual published Web iframe at the top of the local preview;
  deployed CSS keeps the native game before the description; all old screenshot
  references replaced by inspected mage/HUD captures from December 22–23;
  Cormorant headings and Be Vietnam Pro body, embedded for portable CSS.
- Checks: verify image provenance/copy hashes, font source/license and embedded
  bytes, description synchronization and local links, inspect preview if browser
  access works. No gameplay edits, new gameplay run or public uploads authorized
  or needed. Existing gameplay/UID/export changes remain outside this task.

## Task and review boundary (recorded before implementation)

- Owner/scope: user-requested public page presentation, limited to this folder and
  the cumulative project change record. No gameplay, Godot assets or runtime edits.
- Direction: modern dark fantasy, indigo/violet/gold, using the existing day/night
  tower illustration as an optional uploaded page banner. No new art generation.
- Acceptance: pasteable scoped CSS and description HTML; legible Vietnamese copy;
  existing Web player, downloads, comments and itch.io footer remain available;
  responsive content at 390px and desktop; keyboard focus and reduced motion support.
- User supplied two Fox Pirate references during implementation: updated direction
  to an editorial two-column page, serif headings, fine gold borders, chapter panels,
  screenshot rail and a prominent download panel. Artwork/copy remains Arcana's own.
- Verification plan: inspect current public DOM; render a local representative
  itch.io shell with actual proposed CSS/HTML; check overflow, focus and contrast.
- Existing feature task and validation state read: specs/001-integrate-basement-stage
  and specs/002-mobile-controls. Their gameplay work and outstanding checks are
  unrelated to this page theme and are preserved.
- No cross-owner runtime integration, unresolved gameplay choice or independent
  reviewer approval is required/claimed for this standalone presentation draft.
- Existing dirty UID cache, export preset, art guide and cumulative log preserved.

## Cách áp dụng

1. Cần tài khoản đã được itch.io bật Custom CSS.
2. Mở trang game → Edit Theme → Custom CSS. Sao lưu CSS hiện tại (nếu có),
   dán toàn bộ `theme.css` vào trình chỉnh CSS, rồi lưu.
3. Edit game → Description → nút `<>` (HTML), dán `description.html`.
   Nếu sau này có mô tả khác, sao lưu hoặc gộp nội dung trước khi thay thế.
4. Edit Theme → Header/Banner: tải ảnh có sẵn
   `assets/ui/main_menu/day-night-tower.png` từ dự án lên. Bản xem trước sử dụng
   chính ảnh này. Ảnh có sẵn, không được tạo mới trong tác vụ này.
5. Layout → Screenshots → **Sidebar** để bật cột ảnh như mẫu bạn gửi.
   Edit game → Screenshots: tải bộ ảnh mới trong `docs/itchio/images/` lên.
   `sources.json` ghi nguồn/ngày/hash. Ảnh kỹ năng Lửa/Sét là cảnh thử kỹ năng,
   không phải ảnh bản đồ chiến dịch; có thể bỏ hai ảnh này khi quảng bá.
   Có thể chọn Hidden để dùng một cột; CSS không tự bật lại phần đã bị ẩn.
6. Mở trang khi đăng xuất và trên điện thoại. Kiểm tra Play/fullscreen, Download,
   More information, bình luận và các link footer trước khi chốt.

**Thứ tự mới:** Khung chơi Web → banner → nội dung hai cột → footer.
CSS dùng `display: contents` trên wrapper trình bày và `order` trên các phần;
iframe, wrapper của player, sự kiện và thứ tự DOM được giữ nguyên. Cần kiểm tra
trên trang thật vì những script đo kích thước wrapper có thể cần điều chỉnh.

Để có nút **Run game** giống ảnh tham khảo: **Edit game → Embed options →
Embed in page**, bật **Click to Play** và **Fullscreen Button**. Chọn kích thước
phù hợp bản Web (ví dụ 960×540); CSS không ghi đè kích thước iframe của itch.io.
Đây là cài đặt trên itch.io; dán CSS không tự bật Click to Play.

Font mới: **Cormorant** cho tiêu đề và **Be Vietnam Pro** cho nội dung tiếng Việt,
nhúng trong CSS để không phụ thuộc Google Fonts hoặc đường dẫn máy tính.
Giấy phép kèm trong `font-licenses/`. CSS khoảng 1,14 MB do chứa font.

Không dán iframe `itch.io/embed/5443687` vào Description: đó là widget quảng bá
để nhúng game lên website khác. Khung chơi Web trên trang hiện tại đã có sẵn.
CSS trang cha không chỉnh được nội dung bên trong iframe game/widget khác nguồn.

## Xem trước

`preview.html` mở trực tiếp từ thư mục này, dùng CSS/HTML cùng bộ ảnh dự án.
Đây là mô hình bố cục itch.io, không phải trang itch.io đã được cập nhật.
Nút **Chơi ngay** ở đầu bản xem trước chỉ tạo iframe khi được bấm, tải bản Web
đang phát hành từ URL đã quan sát trên itch.io. Khi cập nhật bản Web trên itch.io,
URL tài nguyên có thể thay đổi; cần cập nhật URL trong launcher của preview.
Không dán script launcher của preview lên itch.io: dịch vụ có nút Run game riêng.
Link tải/bình luận mở trang dịch vụ thật. Iframe ngoài nguồn có thể bị trình duyệt
chặn trong file local; có link mở trực tiếp trang game ngay bên dưới.
Phần mô tả được nhúng giống hệt `description.html`; khi chỉnh mô tả, cần đồng bộ
lại phần nằm giữa DESCRIPTION START/END trong preview.

## References

- https://itch.io/docs/creators/css-guide
- https://itch.io/docs/creators/design
- https://itch.io/docs/creators/html5
- https://grandcasterikari.itch.io/tower-of-arcana

## Validation state

- Implemented `theme.css`, `description.html` and `preview.html`. The current public
  DOM was inspected read-only: native Web player 640×360, Download links, footer
  and one logo screenshot; no existing description. Built-in header/player structure
  supplied the selectors. CSS uses documented hooks where available; additional
  download/player hooks need rechecking if itch.io changes its markup.
- Static checks (initial version): matching CSS brace counts; all description classes use
  `custom-`; no description scripts; preview description exactly matches the paste
  file; all 11 local asset/link references exist; Download anchor present.
  These are structural checks, not proof that a CSS parser or HTML sanitizer accepts
  every rule/tag on the service.
- Current gallery uses inspected December 22–23 mage/HUD/skill-book captures;
  no old menu, Foxy-era gameplay or old inventory image remains referenced.
  Sources are isolated test runs, not proof of the currently published build.
  Feature/control copy follows the current project README; check against the
  uploaded release before publishing if its version differs.
- Visual/runtime checks remain **unverified**: in-app localhost navigation timed
  out and the native-browser inspection failed with an expired continuation.
  No desktop/mobile render, focus, contrast, fullscreen or download purchase flow
  is claimed tested with this theme. No live CSS, Description or image uploads,
  publishing, commit or teammate aesthetic acceptance performed.
- Next: open `preview.html` locally, review at desktop/390px, then apply on itch.io
  and verify while logged out. Add gameplay screenshots via itch.io's editor; the
  local preview's gallery does not automatically upload them.

### Revision verification (2026-12-23)

Source screenshots visually inspected (mage combat, Fire skill, updated skill book).
New image copies/embedded font bytes, paths, description synchronization, launcher
syntax and order checked statically. Browser access to the local file was blocked
by the browser tool URL policy; no workaround attempted. Current visual layout,
font rendering, actual launch/fullscreen and mobile interaction remain unverified.
Earlier browser failures apply to the initial draft. No live edits, uploads or
independent reviewer acceptance claimed for this revision.
