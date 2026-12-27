# Spec — Các màn hình còn lại, Sự kiện, liên hệ, vị trí và huy hiệu (Flutter)

Ngày: 2026-10-01 · Branch: `flutter-rewrite` · Trạng thái: chờ review

Bổ sung cho `2026-09-30-photography-marketplace-design.md` (gọi tắt "spec gốc"). Spec này làm các việc:

1. Chốt giao diện theo theme **dark aurora** đang chạy trong app, kèm hai kiểu nút chính (gradient theo theme, hoặc ảnh avatar làm mờ).
2. Đánh **mã màn hình** `S01–S25` để tham chiếu nhanh giữa mock, spec, code và báo lỗi.
3. Đặc tả mọi màn còn lại, kèm danh mục **Sự kiện** và luồng **tạo sự kiện chụp ảnh** (mới).
4. Thêm **kênh liên hệ** (gọi điện, Zalo, WhatsApp) và điều kiện **khách phải có số điện thoại** để đặt lịch (xác minh số làm sau).
5. Thêm **GPS ở Khám phá** để gợi ý sự kiện gần bạn.
6. Đổi **Verified** thành dấu tích xanh nhỏ, và thêm **huy hiệu** cho người dùng (từ đánh giá hoặc từ hệ thống).
7. Thêm màn **thu thập kỹ năng** của nhiếp ảnh gia (S08.02–S08.04) và một **dịch vụ gợi ý chạy riêng** (`services/recommender`) để thuật toán nâng cấp độc lập với ứng dụng.
10. **Sự kiện có timeline gom bài theo hashtag và một nhóm chat riêng** cho người tham gia (mục 3.7, màn S11.05, S11.06).
9. **Tiền treo (escrow)**: mọi khoản cọc và vé nằm ở nền tảng, chỉ chuyển cho nhiếp ảnh gia sau khi buổi chụp / sự kiện hoàn thành để hoàn tiền dễ (mục 3g, màn S06.05, S06.06).
8. Đặc tả chi tiết **từng màn hình** (S01.03–S01.05, S02, S03, S04, S05, S06, S07.01, S08, S09, S10, S11, S12) trong `docs/superpowers/specs/screens/` và **shared component** trong `docs/superpowers/specs/components/shared-components.md`.

Mock hi‑fi: https://claude.ai/artifact/LptNpoqnt5KjQ5tUaPjYDM (bật nút "Debug" để thấy mã ở góc trên trái mỗi màn; thêm `#S05.05` vào link để nhảy tới màn; có công tắc Tối/Sáng và Nút gradient/avatar).

---

## 1. Theme

Nguồn: `design-system/tokens.json` → `lib/core/theme/tokens.g.dart` (sinh bằng `dart run tool/gen_tokens.dart`) → `app_theme.dart`. Mock dùng đúng các giá trị này.

| Mục | Quy tắc |
|-----|---------|
| Nền | Mọi màn bọc trong `AuroraBackground`, `Scaffold` trong suốt. Tối là mặc định (`ThemeModeController`). |
| Màu | Canvas `0B0B10`, surface `17151F`, primary `B08AFF` (tối) / `8338F5` (sáng), focus cyan `14E0F5` (tối). Quy tắc **60-30-10** (quyết định 2026-10-06): **60%** nền và bề mặt (canvas, surface); **30%** trung tính không màu (kính `glass`/`field`/`glass-hi`, chữ phụ `ink-2`/`ink-3`, đường kẻ); **10%** tím, chỉ cho nút chính (`CtaSurface`), tab đang chọn, chip/segment/ô đang chọn, link, thanh tiến trình. Không dùng tím cho tiêu đề section, viền trang trí, icon chưa chọn hay nền thẻ. Phổ màu (cyan, tím, hồng, cam, vàng) chỉ nằm trong loader (`SignatureLoader`, `DotRingLoader`) và vòng logo thương hiệu (`.logo` conic trong mock, logo app), hai chỗ duy nhất dùng phổ; cyan chỉ cho viền focus. Ngoài quy tắc: màu trạng thái (ok, warn, bad, pending, closed), vàng của dấu NAG/Studio và chip giải thưởng, ảnh nội dung, tick xác minh xanh `3D63FF`. |
| Icon | Một bộ duy nhất **Material Symbols Rounded** (weight 400, optical size 24; viền mặc định, đặc FILL 1 khi chọn) qua `AppIcons`/`AppIcon` trong app, `<span class="ms">` trong mock và gallery. Giữ SVG: logo Zalo, WhatsApp, logo ứng dụng, con dấu và tick của `ProviderMark`. Bảng ánh xạ: `components/shared-components.md` → "Icons". |
| Nút chính | `AppButton.primary`, **một nút mỗi màn**, tô bằng `CtaSurface` (hai kiểu bên dưới). Phụ: `AppButton.outline` hoặc nút kính. Huỷ/từ chối: nút đỏ trong sheet xác nhận, hoặc `AppButton.text` đỏ. |
| Thẻ | `GlassCard` (radius 28, blur 24). Viền nổi bật (`highlight: true`, trung tính) chỉ cho **một thẻ chính mỗi màn**. Thẻ list thường dùng `highlight: false`. |
| Chữ | Fraunces 600 cho tiêu đề màn, tên section, số lớn; Be Vietnam Pro cho phần còn lại. Số tiền, ngày giờ dùng `FontFeature.tabularFigures()`. Cả hai font đã kiểm tra đủ glyph tiếng Việt (kể cả `ẳ ữ ệ ₫`). |
| Hình khối | Radius 8 (ảnh nhỏ) · 16 (nút, input; `controlRadius`) · 20 (card) · 28 (kính, sheet). Lưới 4dp. |
| Tab giữa | Vòng tròn 36dp tô bằng `CtaSurface` (cùng kiểu nút chính). |
| Mờ ảnh cho modal và trang giới thiệu | Xem mục 1.2: nền sau sheet/dialog là **ảnh nền đã làm mờ**; trang có ảnh chủ đạo (hồ sơ, sự kiện, đăng nhập) có lớp mờ ảnh lan xuống nền phía sau nội dung. |
| Thanh tab dưới | `NavigationBar` cao **64dp** (Material 3 mặc định 80dp), nhãn luôn hiện, chấm số qua `TabBadge`. Đã làm trong `app_theme.dart`. |

Hai điểm khác bản mock đầu: (a) chip đã chọn trong *bộ lọc* là nền primary đặc, chip *lựa chọn đơn / ngữ cảnh* là nền `primarySubtle` + viền primary; (b) badge "Sắp tới" (vàng) dùng chữ tối (`BookingStatusX.onColor`).

### 1.1 Hai kiểu nút chính

`ButtonStyleMode` lưu `SharedPreferences` khóa `buttonStyle`, chọn ở Cài đặt (S09.02), mặc định `gradient`.

| Kiểu | Cách vẽ | Ghi chú |
|------|---------|---------|
| `gradient` | Tối: gradient **một tông tím** `8A3FFC → 6E2FD6` (90°, trước 2026-10-06 là xanh, tím, hồng); bóng tím `8A3FFC` 35%. Sáng: gradient **cùng tông tím** `8338F5 → 702BDB` (135°), bóng `0 4px 12px` tím 25% | Lý do chế độ sáng: dải đủ màu cạnh tranh với vầng sáng pastel của nền và làm rối mắt. Token `cta-light-start/end`. |
| `avatar` | Ảnh avatar → nâng sáng về 55–100% → blur σ12 → **nhân** (`BlendMode.modulate`) với gradient của theme | Cần `avatarUrl`. Chưa có thì tự dùng `gradient`, dòng chọn ở S09.02 bị khóa kèm lời nhắc "Thêm ảnh đại diện trong hồ sơ để dùng kiểu này." |

Vì phép nhân chỉ làm tối, nút avatar không bao giờ sáng hơn gradient; chữ trắng giữ tương phản của gradient (≥ 4,7:1 dải tối, ≥ 5,5:1 dải sáng) với mọi ảnh. Trong lúc ảnh tải hoặc lỗi, gradient nằm bên dưới nên nút không bao giờ trống. Áp dụng cho `AppButton.primary` và đĩa tab giữa; không áp dụng cho chi tiết nhỏ (ngày chọn, bong bóng chat, thanh tiến độ).

**Đã làm trong code** (`flutter analyze` sạch, 92 test qua): `CtaSurface`, `CtaAvatarScope` (đặt trên `MaterialApp.builder`, nhận avatar từ `main.dart`), `ctaGradientFor`, token `cta-light-*`, `ButtonStyleController`, mục "Kiểu nút chính" ở Cài đặt, `AppButton` và `TabShell` dùng `CtaSurface`, test `cta_surface_test.dart`. Cùng đợt, `AuroraHero` thêm đệm quanh dòng chữ gradient và `height 1.2`, vì mask chỉ cao bằng dòng chữ nên dấu thanh xếp chồng của tiếng Việt (ổ, ụ, ặ) dễ bị cắt.

### 1.2 Mờ ảnh cho modal và trang giới thiệu

Để phân biệt lớp và tạo chiều sâu, dùng **mờ ảnh** (không dùng để người dùng chọn ảnh nền riêng; xem câu hỏi mở 9 đã chốt).

| Dùng ở | Cách làm | Quy tắc |
|--------|----------|---------|
| **Modal** (mọi `AppBottomSheet` và dialog: S04.01–S04.03, S05.03, S11.03, S06.03, S04.05, S02.05, S08.04, sheet xác nhận) | `BlurScrim`: `BackdropFilter` blur σ12–16 trên **chính màn phía sau**, phủ tối nhẹ (tối 35%, sáng đen 25%) thay cho lớp tối phẳng; sheet là mặt kính `surface` ~92% mờ đục + blur 24 | Chữ trong sheet luôn nằm trên mặt gần đặc nên tương phản đo trên mặt sheet, không đo trên ảnh mờ |
| **Trang giới thiệu có ảnh chủ đạo** (S03.01 ảnh bìa, S11.02 ảnh bìa sự kiện, S01.03 đăng nhập, về sau S02.02) | `ImageBackdrop`: chính ảnh chủ đạo, phóng 1,3×, blur σ24, tăng bão hoà 130%, độ mờ đục 50%, nhuộm lên `aurora`, tan dần xuống nền (mặt nạ gradient) và nằm **sau** nội dung | Ảnh mờ chỉ ở nền; mọi chữ nằm trên `GlassCard`/nền tối ưu hoặc có lớp phủ đạt ≥ 4,5:1 |
| Trang không có ảnh (S01.05 và đa số màn khác) | Giữ `AuroraBackground` | Không thêm ảnh ngẫu nhiên |

- **Hiệu năng**: `BackdropFilter` đắt. Mỗi màn tối đa **một** lớp mờ sống động; `ImageBackdrop` được lưu thành ảnh đã mờ trước (`RepaintBoundary` + cache) thay vì mờ mỗi khung hình; máy yếu (RAM thấp/`isLowRamDevice`) dùng lớp tối phẳng.
- **Truy cập**: bật "tương phản cao" (`AccessibilityFeatures.highContrast`) hoặc giảm chuyển động nặng → thay bằng lớp tối đặc, không mờ. Ảnh nền là trang trí, `ExcludeSemantics`.
- **Chuyển động**: scrim mờ dần vào cùng lúc sheet trượt lên (240ms), thoát nhanh hơn (140ms); không hoạt ảnh liên tục.

## 2. Mã màn hình

Mỗi `Sxx` là một **use case** (một luồng việc trọn vẹn của người dùng); mỗi màn trong use case có mã `Sxx.yy` (ví dụ `S04.02` là bước Ngày & giờ của use case Đặt lịch). Sheet, trạng thái riêng của một route và popover cũng có mã riêng khi người dùng nhìn thấy như một màn. Màn mới lấy số `.yy` kế tiếp trong use case của nó; use case mới lấy `Sxx` kế tiếp. Không đánh lại số trong một use case; màn bị bỏ để lại chỗ trống. Mã đánh liên tục `S02.01`–`S07.03`. Cột "Mã cũ" là mã phẳng `S01`–`S67` dùng trước ngày 2026-10-02 (commit, ledger và plan đã chạy vẫn ghi mã cũ); công cụ đổi mã ở `scripts/tools/screen_code_map.py`.

| Mã | Màn hình | Route | Vai trò | Sub‑project | Trạng thái (2026-10-02) | Mã cũ |
|----|----------|-------|---------|-------------|------------|-------|
| **S01** | **Vào app & tài khoản** | | | | | |
| S01.01 | Splash (khôi phục phiên, tải hồ sơ) | `/splash` | — | 1 · **đã có** | ✅ đã làm | S66 |
| S01.02 | Lỗi phiên (không tải được hồ sơ) | `/session-error` | — | 1 · **đã có** | ✅ đã làm | S67 |
| S01.03 | Đăng nhập | `/login` | — | 1 · **đã có** | ✅ đã làm · khớp mock (#149); mock thêm dòng Đăng ký | S28 |
| S01.04 | Đăng ký | `/register` | — | 1 · **đã có** | ✅ đã làm · khớp mock (#149) | S41 |
| S01.05 | Chọn vai trò | `/onboarding/role` | — | 1 · **đã có** | ✅ đã làm · khớp mock (#149) | S29 |
| **S02** | **Khám phá & tìm thợ** | | | | | |
| S02.01 | Trang chủ | `/home` | cả hai | 3 | ✅ đã làm (3b4) · điểm chụp: [#194](https://github.com/dart-photo/booking/issues/194) · Chụp ngay: [#140](https://github.com/dart-photo/booking/issues/140) | S01 |
| S02.02 | Chi tiết ảnh | `/p/:postId` | cả hai | 3 | ✅ đã làm (3b4) · vuốt trong phạm vi album hoãn (plan C, quyết định 9: S24.01 mở `/p/:id` như Dòng thời gian) | S02 |
| S02.03 | Khám phá (chưa hỏi vị trí) | `/explore` | cả hai | 3 | ✅ đã làm · khớp mock (mock-parity-1) · điểm chụp: [#194](https://github.com/dart-photo/booking/issues/194) | S13 |
| S02.04 | Khám phá, đã bật vị trí | `/explore` | cả hai | 3 | ✅ đã làm · khớp mock (mock-parity-1) | S35 |
| S02.05 | Chọn khu vực thủ công (sheet) | `/explore/area` | cả hai | 3 | ✅ đã làm · khớp mock (mock-parity-1) | S36 |
| S02.06 | Tìm thợ ảnh | `/action` (khách) | khách | 3 | ✅ đã làm (3b4) · mock thiếu hàng sắp xếp và ghi chú fallback · chip 🍅 90%+ (#130) · Chụp ngay: [#140](https://github.com/dart-photo/booking/issues/140) | S04 |
| S02.07 | Tìm kiếm: ô tìm, nhóm Dịch vụ / Phong cách / Địa điểm / Thợ ảnh, không kết quả có "Xem tất cả thợ ảnh" | `/explore/search` | cả hai | 3 | ⬜ có mock, có plan (#132) | — |
| **S03** | **Xem hồ sơ nhiếp ảnh gia** | | | | | |
| S03.01 | Hồ sơ nhiếp ảnh gia | `/u/:uid` | cả hai | 2 | ✅ đã làm · khớp mock: nút lưu & chia sẻ/tuỳ chọn trên ảnh bìa, nút theo dõi xs, bố cục header · loại nhà cung cấp: đã làm (a1) · biến thể NAG và hàng giải thưởng: ✅ đã làm (b1) · bản chưa nhận đơn: ✅ (#133) · % cà chua và tab Đánh giá: ✅ (#130) · [#136](https://github.com/dart-photo/booking/issues/136) · giá theo ngày, bảng giá (S03.01-prices): ✅ [#316](https://github.com/dart-photo/booking/issues/316) | S03 |
| S03.02 | Huy hiệu | `/u/:uid/badges` | cả hai | 6 | ✅ đã làm (10a) · "Được đánh giá cao" theo % cà chua (#130) | S37 |
| **S04** | **Đặt lịch** | | | | | |
| S04.01 | Đặt lịch 1/4 · Gói | `/u/:uid/book` (bước `service`) | khách | 4 | ✅ đã làm (4b) · bước địa điểm chưa có bản đồ · khối dịch vụ đi kèm: [#232](https://github.com/dart-photo/booking/pull/232) · giá theo ngày (S04.01-dayprice): ✅ [#316](https://github.com/dart-photo/booking/issues/316) | S05 |
| S04.02 | Đặt lịch 2/4 · Ngày & giờ | bước `datetime` | khách | 4 | ✅ đã làm (4b) · bước địa điểm chưa có bản đồ · điểm chụp: [#194](https://github.com/dart-photo/booking/issues/194) · giá dưới ngày, ngày lễ (S04.02-dayprice): ✅ [#316](https://github.com/dart-photo/booking/issues/316) | S06 |
| S04.03 | Đặt lịch 4/4 · Xem lại & thanh toán (100%, VietQR/ví; đổi 2026-10-06) | bước `review` (bước 3 Địa điểm dùng chung layout S04.01) | khách | 4 | ✅ thanh toán 100%, VietQR (#129) · bước địa điểm chưa có bản đồ · dòng dịch vụ đi kèm: [#232](https://github.com/dart-photo/booking/pull/232) · S30: biến thể vé vào cửa (S04.03-entry) [#223](https://github.com/dart-photo/booking/issues/223) · giá theo ngày (S04.03-dayprice): ✅ [#316](https://github.com/dart-photo/booking/issues/316) | S07 |
| S04.04 | Chờ thanh toán | `/b/:id/pay`, `/e/:eventId/pay/:regId` | khách | 4 | ✅ thanh toán 100%, VietQR (#129) · dùng chung mọi chủ thể (PR #200) · S30: vé vào cửa [#223](https://github.com/dart-photo/booking/issues/223) | S08 |
| S04.05 | Thêm số điện thoại (sheet) | `/profile/phone?returnTo=…` | khách | 2 | ✅ đã làm · khớp mock (mock-parity-1) | S33 |
| S04.06 | Đặt lịch 3/4 · Địa điểm (bản đồ nhỏ, ô địa điểm, chip gợi ý); ô **Điểm đón** khi có dịch vụ xe đưa đón | bước `place` | khách | spec 10-08 dịch vụ đi kèm | ✅ bước có sẵn (4b), chưa có bản đồ · ô Điểm đón: [#232](https://github.com/dart-photo/booking/pull/232) | — |
| **S05** | **Theo dõi buổi chụp (khách)** | | | | | |
| S05.01 | Danh sách đặt lịch | `/bookings` (khách) | khách | 4 | ✅ đã làm (4c) · Vé sự kiện đã bật (10c) | S14 |
| S05.02 | Chi tiết booking | `/b/:id` | cả hai | 4 | ✅ đã làm (4c) · Nhắn tin/Đổi lịch/Đánh giá chờ 4d–4e · khối dịch vụ đi kèm: [#232](https://github.com/dart-photo/booking/pull/232) · bàn giao: ✅ (#152) · huỷ phần bàn giao: ✅ ([#207](https://github.com/dart-photo/booking/issues/207)) · [#136](https://github.com/dart-photo/booking/issues/136) · S30: biến thể mã gặp thợ, "Đang chụp" và câu hỏi buổi chụp (S05.02-pass, S05.02-askshot) [#223](https://github.com/dart-photo/booking/issues/223) | S09 |
| S05.03 | Huỷ booking (sheet) | `/b/:id/cancel` | khách | 4 | ✅ đã làm (4c) · ScreenCode ✅ (#152) · S30: công tắc "Giữ vé vào cửa" [#223](https://github.com/dart-photo/booking/issues/223) | S10 |
| S05.04 | Liên hệ **sau khi đã đặt** (nút nhỏ bung gọi/Zalo/WhatsApp, không phải sheet) | — (popover, không có route) | cả hai | 2 | ✅ đã làm (`ContactDial`, plan 2b) | S32 |
| S05.05 | Đánh giá & chia sẻ | `/b/:id/review` | khách | 6 | ✅ đã làm (4e) · cà chua/gạch ✅ (#130) · [#136](https://github.com/dart-photo/booking/issues/136) | S12 |
| S05.06 | Xem bàn giao & duyệt (ảnh mẫu có watermark, link ảnh gốc mở khi đồng ý, 48 giờ kiểm tra) | `/b/:id/delivery` | khách | spec 10-06 bàn giao | ✅ đã làm (#152) | — |
| S05.07 | Yêu cầu chỉnh sửa (sheet) | — (sheet) | khách | spec 10-06 bàn giao | ✅ đã làm (#152) | — |
| S05.08 | Huỷ phần bàn giao khi trễ hạn (sheet: hoàn mốc 2, thợ giữ mốc 1) | — (sheet) | khách | spec 10-05 §4.1.5 | ✅ đã làm ([#207](https://github.com/dart-photo/booking/issues/207), kế hoạch `2026-10-18-s05-late-delivery-cancel.md`) | — |
| **S06** | **Nhận việc (nhiếp ảnh gia)** | | | | | |
| S06.01 | Công việc | `/bookings` (nhiếp ảnh gia) | NAG | 5 | ✅ đã làm (4c) · nhãn Giao bởi {Studio} (#134, dữ liệu #136) · ẩn Sự kiện của tôi · Chờ bàn giao ✅ (#152) · [#136](https://github.com/dart-photo/booking/issues/136) · điểm chụp: [#194](https://github.com/dart-photo/booking/issues/194) · Live Shutter: [#140](https://github.com/dart-photo/booking/issues/140) · S30: biến thể quét mã khách (S06.01-scan) [#223](https://github.com/dart-photo/booking/issues/223) | S19 |
| S06.02 | Empty state Công việc | `/bookings` khi trống | NAG | 1 (đã có dạng chung) | ✅ · biến thể chưa nhận đơn (#134) · nút "Bắt đầu nhận đơn" mở S21.02 (#135 ✅) | S22 |
| S06.03 | Từ chối yêu cầu (sheet) | `/b/:id/decline` | NAG | 5 | ✅ đã làm (4c) | S23 |
| S06.04 | Lịch của tôi | `/work/calendar` | NAG | 2 | ✅ đã làm (2d1) | S20 |
| S06.05 | Thu nhập (đang giữ, chờ chi trả, đã nhận) | `/work/earnings` | NAG | 5 | ✅ (10b, #134) · thuế khấu trừ, chi tự động mỗi ngày · theo mốc ✅ (#152) | S43 |
| S06.06 | Tài khoản nhận tiền | `/work/earnings/account` | NAG | 5 | ✅ (10b, #134) · tra tên, OTP, 72 giờ (cổng giả) · S30: mở cho chủ sự kiện [#223](https://github.com/dart-photo/booking/issues/223) | S44 |
| S06.07 | Nộp bàn giao (sheet; booking studio: chỉ studio) | — (sheet) | thợ ảnh · studio | spec 10-06 bàn giao | ✅ đã làm (#152) | — |
| **S07** | **Hội thoại** | | | | | |
| S07.01 | Hội thoại | `/chat/:chatId` | cả hai | 4d | ✅ đã làm (4d) · ảnh, gửi lại ảnh (#131) | S11 |
| S07.02 | Danh sách hội thoại | `/chats` | cả hai | 4d | ✅ đã làm (4d) · badge trạng thái thật, hỏi trước đã đóng (#131) | — (mới) |
| S07.03 | Thành viên nhóm (sheet), Rời nhóm | — (sheet từ `/chat/:chatId`) | cả hai | be#137 (`screens/studio-web-business.md` §6.1) | ⬜ có mock | — |
| **S08** | **Thiết lập hồ sơ nhiếp ảnh gia** | | | | | |
| S08.01 | Thiết lập hồ sơ, bước 1–2 (giới thiệu, gói) | `/setup/:step` | NAG | 2 | ✅ đã làm (2d1, a1) · khớp mock (#146) · bước 2 dùng form S08.09, danh sách có dòng giá theo ngày: ✅ [#316](https://github.com/dart-photo/booking/issues/316) | S24 |
| S08.02 | Kỹ năng, phần 1 (thể loại, mức độ) · bước 3/4 | `/setup/3`, `/profile/skills` | NAG | 2 | ✅ đã làm (2c) · khớp mock (#146) | S38 |
| S08.03 | Kỹ năng, phần 2 (phong cách, kỹ năng thêm, ngôn ngữ, khách phù hợp) | cùng màn S08.02, cuộn xuống | NAG | 2 | ✅ đã làm (2c) · khớp mock (#146) | S39 |
| S08.04 | Minh chứng kỹ năng (sheet) | `/profile/skills/evidence?skill=…` | NAG | 2 | ✅ đã làm (2c) · khớp mock (#146) | S40 |
| S08.05 | Thiết lập hồ sơ, bước 4/4 (khu vực, liên hệ) | `/setup/4` | NAG | 2 | ✅ đã làm · khớp mock, có bản studio (#146) | S34 |
| S08.06 | Dịch vụ đi kèm: "{n}/10 dịch vụ đang bật", danh sách theo loại, công tắc bật/tắt | `/me/addons` | thợ ảnh · studio | spec 10-08 dịch vụ đi kèm | [#232](https://github.com/dart-photo/booking/pull/232) | — |
| S08.07 | Thêm/sửa dịch vụ đi kèm (sheet) | — (sheet) | thợ ảnh · studio | spec 10-08 dịch vụ đi kèm | [#232](https://github.com/dart-photo/booking/pull/232) | — |
| S08.08 | Gói dịch vụ của tôi: danh sách, dòng giá theo ngày, bật/tắt, sắp xếp; lối vào Giá theo ngày | `/me/packages` | thợ ảnh · studio | spec 11-06 chuỗi giá | ✅ đã làm [#316](https://github.com/dart-photo/booking/issues/316) (làm lại chuỗi giá 2026-11-06) | — |
| S08.09 | Thêm/sửa gói: thông tin gói, một ô giá ngày thường, thẻ chuỗi giá của gói | `/me/packages/new`, `/me/packages/:id` | thợ ảnh · studio | spec 11-06 chuỗi giá | ✅ đã làm [#316](https://github.com/dart-photo/booking/issues/316) (làm lại chuỗi giá 2026-11-06) | — |
| S08.10 | Giá theo ngày: lịch tháng có ngày âm, chuỗi giá lặp lại (sheet Đặt giá, sửa một ngày, danh sách chuỗi) | `/me/day-pricing`, `/me/day-pricing/rules` | thợ ảnh · studio | spec 11-06 chuỗi giá | ✅ đã làm [#316](https://github.com/dart-photo/booking/issues/316) (làm lại chuỗi giá 2026-11-06) | — |
| S08.11 | Hồ sơ đối tác & liên kết (loại dịch vụ, xác minh S21, lối vào dịch vụ & thu nhập, lời mời & thợ đang liên kết) | `/me/partner` | đối tác | spec 12-07 đối tác | ✅ đã làm [be#61](https://github.com/dart-photo/booking-be/issues/61) | — |
| S08.12 | Đối tác liên kết của thợ / studio (danh sách đối tác, trạng thái liên kết, mời đối tác) | `/me/partners` | thợ ảnh · studio | spec 12-07 đối tác | ✅ đã làm [be#61](https://github.com/dart-photo/booking-be/issues/61) | — |
| **S09** | **Hồ sơ cá nhân & cài đặt** | | | | | |
| S09.01 | Hồ sơ cá nhân (bài đăng của mình) | `/profile` | cả hai | 1 · **đã có**, làm lại ở 3 | ✅ làm lại theo mock (#148) · lưới bài đăng, chip theo loại | S30 |
| S09.02 | Cài đặt | `/settings` | cả hai | 1 · **đã có**, thêm kiểu nút, chế độ, đăng xuất | ✅ khớp mock (#148) · dòng "Xác minh & nhận đơn" đã bật (#135; phụ đề "Còn {n} bước", "Đang chờ duyệt", "Đã xác minh", "Chưa được duyệt", "Đã thu hồi") · dòng studio: [#136](https://github.com/dart-photo/booking/issues/136) · S30: nhóm "Tổ chức sự kiện" [#223](https://github.com/dart-photo/booking/issues/223) | S31 |
| S09.03 | Sửa hồ sơ | `/settings/profile` | cả hai | 1 · **đã có**, thêm ảnh đại diện, số điện thoại và công tắc liên hệ | ✅ đã làm · khớp mock (mock-parity-1) | S42 |
| S09.04 | Đăng nhập Web / Desktop (sheet) | `/scan?mode=web-login` | staff · chủ studio | Phase 1.5 (#436, `screens/account.md`) | [#436](https://github.com/dart-photo/booking/issues/436) · xác nhận đăng nhập dashboard bằng mã QR: thiết bị, IP che, giờ, chọn 1 trong 3 số | — |
| **S10** | **Đăng bài** | | | | | |
| S10.01 | Đăng bài | `/action` (NAG) | NAG | 3 | ✅ đã làm (3c) · khớp mock, ảnh nén theo mục đích (#147) · điểm chụp: [#194](https://github.com/dart-photo/booking/issues/194) | S21 |
| **S11** | **Tham gia sự kiện** | | | | | |
| S11.01 | Danh sách sự kiện | `/events` | cả hai | 3b | ✅ đã làm (10c) | S15 |
| S11.02 | Chi tiết sự kiện | `/e/:eventId` | cả hai | 3b | ✅ đã làm (10c) · S30: biến thể địa điểm đồng ý (S11.02-venue-consent), dòng phí quản lý địa điểm [#223](https://github.com/dart-photo/booking/issues/223) | S16 |
| S11.03 | Đăng ký sự kiện (sheet) | `/e/:eventId/join` | khách | 3b | ✅ đã làm (10c) · thanh toán qua S04.04 (PR #200) · S30: dòng phí quản lý địa điểm [#223](https://github.com/dart-photo/booking/issues/223) | S17 |
| S11.04 | Vé sự kiện | `/bookings?tab=events` | khách | 3b | ✅ đã làm (10c) · thanh toán tiếp qua S04.04 (PR #200) · S30: biến thể vé vào cửa (S11.04-entry) [#223](https://github.com/dart-photo/booking/issues/223) | S18 |
| S11.05 | Timeline sự kiện (bài theo hashtag) | `/e/:eventId/timeline` (cũng là tab ở S11.02) | cả hai | 3b | ✅ đã làm (10c) | S45 |
| S11.06 | Nhóm chat sự kiện | `/e/:eventId/chat` | thành viên (người đăng ký, chủ sự kiện, staff) | 3b | ✅ đã làm (10c) | S46 |
| **S12** | **Tổ chức sự kiện** | | | | | |
| S12.01 | Tạo sự kiện 1/2 | `/events/new` (bước `info`) | NAG · admin · sales | 3b | ✅ đã làm (10c) · điểm chụp: [#194](https://github.com/dart-photo/booking/issues/194) · S30: khối Địa điểm (S12.01-venue) [#223](https://github.com/dart-photo/booking/issues/223) | S25 |
| S12.02 | Tạo sự kiện 2/2 | bước `schedule` | NAG · admin · sales | 3b | ✅ đã làm (10c) | S26 |
| S12.03 | Quản lý sự kiện | `/events/:eventId/manage` | NAG chủ · admin · sales (người tạo) | 3b | ✅ đã làm (10c) · S30: biến thể vé vào cửa (S12.03-entry), dòng trạng thái địa điểm [#223](https://github.com/dart-photo/booking/issues/223) | S27 |
| **S13** | **Chụp ngay (khách)** | | | | | |
| S13.01 | Chụp ngay: gói, kiểu chụp, điểm hẹn, giá; "Xem nhiếp ảnh gia phù hợp" | `/instant` | khách | I5 | [#140](https://github.com/dart-photo/booking/issues/140) | S47 |
| S13.02 | Chụp ngay: vuốt chọn nhiếp ảnh gia (5 thẻ) | `/instant/:id` (`choosing`) | khách | I5 | [#140](https://github.com/dart-photo/booking/issues/140), [#202](https://github.com/dart-photo/booking/issues/202) | — (mới) |
| S13.03 | Đang chờ trả lời (người đã mời, trạng thái từng người) | `/instant/:id` (`searching`) | khách | I5 | [#140](https://github.com/dart-photo/booking/issues/140) | S48 |
| S13.04 | Đã match (chuyển tiếp, cả hai bên) | — (khách: trạng thái của `/instant/:id` trước S13.05; thợ: trên S14.02) | cả hai | I4 · I5 | [#140](https://github.com/dart-photo/booking/issues/140) | — (mới) |
| S13.05 | Đã có người nhận / đang đến (bản đồ, ETA) | `/instant/:id` (`assigned`…`arrived`) | khách | I5 | [#140](https://github.com/dart-photo/booking/issues/140) | S49 |
| S13.06 | Đang chụp / chờ xác nhận hoàn thành | `/instant/:id` (`in_progress`) | khách | I5 | [#140](https://github.com/dart-photo/booking/issues/140) | S50 |
| S13.07 | Không tìm được người | `/instant/:id` (`no_match`) | khách | I5 | [#140](https://github.com/dart-photo/booking/issues/140) | S51 |
| S13.08 | Huỷ chụp ngay (sheet) và màn đã đóng | — (sheet trên `/instant/:id` và S14.03; màn đã đóng `/instant/:id`) | cả hai | I4 · I5 | [#140](https://github.com/dart-photo/booking/issues/140), [#202](https://github.com/dart-photo/booking/issues/202) | S55 |
| S13.09 | Tìm nhau trên bản đồ 3D | `/instant/:id/meet` · `/work/instant/:id/meet` | cả hai | I4 · I5 | — | — |
| **S14** | **Chụp ngay (nhiếp ảnh gia)** | | | | | |
| S14.01 | Live Shutter (công tắc, bảng giá) | `/work/instant` | NAG | I4 | [#140](https://github.com/dart-photo/booking/issues/140) | S52 |
| S14.02 | Lời mời việc (chồng tới 3 lời mời, đếm ngược 60 giây) | `/work/instant/offer/:offerId` | NAG | I4 | [#140](https://github.com/dart-photo/booking/issues/140) | S53 |
| S14.03 | Đang đến / đã đến / đang chụp | `/work/instant/:id` | NAG | I4 | [#140](https://github.com/dart-photo/booking/issues/140) | S54 |
| **S15** | **Đăng việc (khách)** | | | | | |
| S15.01 | Đăng việc (2 bước: việc gì; khi nào, ở đâu, ngân sách, ai được báo giá) | `/jobs/new` | khách | D (spec 10-05) | ✅ đã làm (#139) | S56 |
| S15.02 | Việc của tôi (tab "Việc đăng" của S05.01) / chi tiết việc | `/bookings?tab=jobs`, `/jobs/:id` | khách | D (spec 10-05) | ✅ đã làm (#139) | S57 |
| S15.03 | Danh sách báo giá | `/jobs/:id/applications` | khách | D (spec 10-05) | ✅ đã làm (#139) | S58 |
| S15.04 | Chi tiết báo giá ("Chọn và thanh toán") | `/jobs/:id/applications/:quoteId`, `…/:quoteId/pay` | khách | D (spec 10-05) | ✅ đã làm (#139) | S59 |
| **S16** | **Nhận việc đăng (thợ ảnh)** | | | | | |
| S16.01 | Chi tiết việc (thợ ảnh) | `/jobs/:id` | thợ ảnh | D (spec 10-05) | ✅ đã làm (#139) | S60 |
| S16.02 | Việc đang tuyển (tab trong Công việc) | `/bookings?tab=jobs`, `?tab=quotes` | thợ ảnh | D (spec 10-05) | ✅ đã làm (#139) | S61 |
| S16.03 | Gửi báo giá (sheet) | `/jobs/:id/quote` | thợ ảnh | D (spec 10-05) | ✅ đã làm (#139) | S62 |
| **S17** | **Thông báo** | | | | | |
| S17.01 | Thông báo (hộp thư trong app) | `/notifications` | cả hai | N | ✅ đã làm (10a) · đủ loại + hook (#138) | S63 |
| S17.02 | Cài đặt thông báo | `/settings/notifications` | cả hai | N | ✅ đã làm (10a) | S64 |
| S17.03 | Xin quyền thông báo (sheet) | `/notifications/permission` | cả hai | N | ✅ (10a) · thêm sau khi mua vé (#138) | S65 |
| **S18** | **Khiếu nại & hỗ trợ** | | | | | |
| S18.01 | Mở khiếu nại (sheet): chọn buổi chụp/vé còn trong cửa sổ khiếu nại, lý do, mô tả, ảnh bằng chứng ≤ 5 | `/b/:id/dispute` (sheet trên S05.02; `?from=delivery` từ S05.06) · sheet trên S11.04 (vé) | khách | mới | [#142](https://github.com/dart-photo/booking/issues/142) | — |
| S18.02 | Chi tiết khiếu nại: trạng thái, tiền đang tạm giữ, trao đổi với hỗ trợ, kết quả (thả / hoàn / chia) | `/disputes/:id` | khách · NAG | mới | [#142](https://github.com/dart-photo/booking/issues/142) | — |
| S18.03 | Trợ giúp: câu hỏi thường gặp theo chủ đề, "Liên hệ hỗ trợ" (chat với hộp thư hỗ trợ) | `/help`, `/help/chat` | cả hai | mới | ✅ đã làm (#204) | — |
| **S19** | **Lưu & theo dõi** | | | | | |
| S19.01 | Đã lưu: SegmentedTabs Bài · Nhiếp ảnh gia, lưới bài đã lưu, danh sách PhotographerCard đã lưu | `/me/saved` | cả hai | mới | ✅ đã làm (#143) | — |
| S19.02 | Đang theo dõi: danh sách nhiếp ảnh gia đang theo dõi, bỏ theo dõi | `/me/following` | cả hai | mới | ✅ đã làm (#143) | — |
| S19.03 | Người theo dõi (của nhiếp ảnh gia) | `/me/followers` | NAG | mới | ✅ đã làm (#143) | — |
| **S20** | **Báo cáo & chặn** | | | | | |
| S20.01 | Báo cáo (sheet dùng chung cho người dùng, bài, tin nhắn, sự kiện): lý do, mô tả tuỳ chọn, tuỳ chọn chặn luôn | — (sheet) | cả hai | mới | ✅ đã làm (#144) | — |
| S20.02 | Người đã chặn: danh sách, bỏ chặn | `/settings/blocked` | cả hai | mới | ✅ đã làm (#144) | — |
| S20.03 | Vi phạm của tôi: vi phạm chia sẻ liên hệ (ảnh), mức phạt đang có hiệu lực, khiếu nại "Ảnh không có thông tin liên hệ" | `/settings/violations` | cả hai | spec 12-01 quét ảnh | ✅ đã làm ([be#84](https://github.com/dart-photo/booking-be/issues/84)) · lệch mock ghi ở `handover/ledger-image-contact-scan.md` | — |
| **S21** | **Xác minh** | | | | | |
| S21.01 | Xác minh số điện thoại (OTP) | `/verify/phone` | cả hai | mới | ✅ đã làm (#135) · danh tính/thuế giả lập | — |
| S21.02 | Bắt đầu nhận đơn: danh sách bước (SĐT, phí xác minh, danh tính, quy định), chờ duyệt, bị từ chối | `/verify/start` | thợ ảnh · studio | spec 10-06 xác minh | ✅ đã làm (#135, phí xác minh #203) · danh tính/thuế giả lập | — |
| S21.03 | Xác minh danh tính (VNeID / chip CCCD) | `/verify/identity` | thợ ảnh · studio | spec 10-06 xác minh | ✅ đã làm (#135) · danh tính/thuế giả lập | — |
| S21.04 | Xác minh doanh nghiệp (studio) | `/verify/business` | studio | spec 10-06 xác minh | ✅ đã làm (#135) · danh tính/thuế giả lập · S30: mở cho chủ sự kiện [#223](https://github.com/dart-photo/booking/issues/223) | — |
| **S22** | **Thanh toán & tài khoản** | | | | | |
| S22.01 | Lịch sử thanh toán: đã trả, đang giữ (kể cả Chụp ngay chưa tìm được người), hoàn tiền, phương thức, trạng thái từng khoản | `/me/payments` | khách | mới | [#141](https://github.com/dart-photo/booking/issues/141) | — |
| S22.02 | Xoá tài khoản: điều kiện (không còn buổi chụp, vé hay tiền đang giữ), hậu quả, xác nhận | `/settings/delete-account` | cả hai | mới | ✅ đã làm (#205) | — |
| S22.03 | Quyền riêng tư & dữ liệu: ẩn hồ sơ khỏi gợi ý, tải bản sao dữ liệu | `/settings/privacy` | cả hai | mới | ✅ đã làm (#205) · link tải trong app | — |
| S22.04 | Tài khoản nhận hoàn (sheet; hoàn VietQR) | — (sheet) | khách | spec 10-06 thanh toán | [#141](https://github.com/dart-photo/booking/issues/141) | — |
| S22.05 | Khôi phục tài khoản (trong 30 ngày sau khi xoá) | — (router guard khi tài khoản chờ xoá) | cả hai | mới | ✅ đã làm (#205) | — |
| S22.06 | Chuẩn hoá dữ liệu: danh sách mục cần hoàn tất, số đơn miễn phí còn lại, dữ liệu nhân viên nhập giúp chờ xác nhận (sheet xác nhận / từ chối) | `/money/normalisation` | cả hai | spec ra mắt tắt thu phí (be#67) | ✅ đã làm (be#67) · có mock | — |
| **S23** | **Vận hành nội bộ (staff)** | | | | | |
| S23.01 | Khiếu nại: hàng đợi và chi tiết (bằng chứng, hai mốc tiền, hội thoại ba bên, thả / hoàn / chia; hoàn từ 10 triệu cần người thứ hai) | `/staff/disputes` (web) · `/internal/staff/disputes` (app) | admin · support (quyết định) · finance (xem số tiền) | Phase 1.5 (`screens/staff-disputes-support.md`, #165) | ✅ đã làm (be#42): màn `/staff/disputes` trên dashboard (quyết định thả / hoàn / chia, hoàn từ 10 triệu cần người thứ hai, xem chat booking có audit), Playwright `disputes.spec.ts` · CLI `npm run disputes` không còn là đường chính · bản app: ✅ đã làm (be#215): xem, trao đổi, xin bằng chứng | — |
| S23.02 | Chi trả: duyệt lần chi đầu, tạm giữ, thất bại, đang xử lý quá lâu | `/staff/payouts` (web) · `/internal/staff/payouts` (app) | admin · finance | Phase 1.5 (`screens/staff-money.md`, #163) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#163) · bản app: ✅ đã làm (be#216): xem, tạm giữ | — |
| S23.03 | Hoàn tiền: thất bại, chờ quá lâu, ghi nhận hoàn thủ công, tiền giữ lâu | `/staff/refunds` (web) · `/internal/staff/refunds` (app) | admin · finance | Phase 1.5 (`screens/staff-money.md`, #163) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#163) · bản app: ✅ đã làm (be#216): chỉ xem | — |
| S23.04 | Duyệt xác minh: danh tính, doanh nghiệp, thu hồi, khôi phục (hai người) | `/staff/verifications` (web) · `/internal/staff/verifications` (app) | admin · support | Phase 1.5 (`screens/staff-verification-awards.md`, #164) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#164) · tạm duyệt bằng CLI (`npm run verifications`) · bản app: ✅ đã làm (be#216): chỉ xem hàng đợi | — |
| S23.05 | Kiểm duyệt báo cáo, gộp theo nội dung (người dùng, bài, tin nhắn, sự kiện, việc đăng, tin tuyển) | `/staff/reports` (web) · `/internal/staff/reports` (app) | admin · support | Phase 1.5 (`screens/staff-moderation.md`, #166) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#166) · bản app: ✅ đã làm (be#214): bỏ qua, gỡ, khoá 7/30 ngày | — |
| S23.06 | Hộp thư hỗ trợ: hội thoại trợ giúp và hội thoại khiếu nại, nhận xử lý, ghi chú nội bộ | `/staff/inbox` (web) · `/internal/staff/inbox` (app) | admin · support · sales (chỉ trợ giúp) | Phase 1.5 (`screens/staff-disputes-support.md`, #165) | ✅ đã làm (be#42): màn `/staff/inbox` trên dashboard (nhận xử lý, trả lời ký "Hỗ trợ", ghi chú nội bộ, đóng), Playwright `inbox.spec.ts` · CLI `npm run support` không còn là đường chính · bản app: ✅ đã làm (be#213): nhận, trả lời, ghi chú, đóng | — |
| S23.07 | Duyệt giải thưởng (hạng NAG chỉ cấp khi đã xác minh S21): xem minh chứng, Duyệt / Cần bổ sung / Từ chối / Thu hồi | `/staff/awards` (web) · `/internal/staff/awards` (app) | admin · support | Phase 1.5 (`screens/staff-verification-awards.md`, #164) | ✅ đã làm (be#41): màn `/staff/awards` trên dashboard, thẻ `awards_pending`, Playwright `awards.spec.ts` · CLI `scripts/awards-local.sh` / `npm run awards` vẫn chạy · bản app: ✅ đã làm (be#215): duyệt, cần bổ sung, từ chối | — |
| S23.08 | Đăng nhập dashboard & xác thực hai lớp (TOTP cho staff) | `/login` (web) | staff · chủ studio | Phase 1.5 (`2026-10-08-dashboard-web-design.md`) | ✅ đã làm (#162) · QR từ app (#436): production chỉ đăng nhập bằng mã QR quét ở S09.04 | — |
| S23.09 | Tổng quan staff: hàng đợi, số việc, việc quá hạn | `/staff` (web) · `/internal/staff` (app) | mọi staff | Phase 1.5 (`2026-10-08-dashboard-web-design.md`) | ✅ đã làm (#162) · bản app: ✅ đã làm (be#210 màn khoá, be#212 tổng quan hàng đợi, be#219 thông báo việc đến hạn mở màn này, be#217 kiểm ranh giới vai trò và trợ năng cho cả nhóm S23) | — |
| S23.10 | Staff: cấp, đổi, bỏ vai trò; đặt lại xác thực hai lớp | `/staff/team` (web) | admin | Phase 1.5 (`2026-10-08-dashboard-web-design.md`) | ✅ đã làm (#162) | — |
| S23.11 | Nhật ký kiểm toán | `/staff/audit` (web) | admin | Phase 1.5 (`2026-10-08-dashboard-web-design.md`) | ✅ đã làm (#162) | — |
| S23.12 | Chuyển khoản chưa khớp (`needs_review`): gán, hoàn cho người chuyển, đóng | `/staff/transfers` (web) | admin · finance | Phase 1.5 (`screens/staff-money.md`, #163) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#163) | — |
| S23.13 | Báo cáo thuế theo tháng, xuất CSV | `/staff/tax` (web) | admin · finance | Phase 1.5 (`screens/staff-money.md`, #163) | ✅ đã làm (#343) | — |
| S23.14 | Đối soát sao kê ngày (chỉ thiết kế, làm khi chọn tổ chức trung gian) | `/staff/reconciliation` (web) | admin · finance | Phase 1.5 (`screens/staff-money.md`, #163) | ⬜ chỉ thiết kế, chưa có mock | — |
| S23.15 | Chờ duyệt lần hai (thao tác tiền từ 10 triệu, khôi phục xác minh) | `/staff/approvals` (web) | ai có quyền duyệt | Phase 1.5 (`2026-10-08-dashboard-web-design.md` §5.4, #162) | ✅ đã làm (#162) | — |
| S23.16 | Tài khoản bị khoá: khoá tạm 7/30 ngày, khoá hẳn (hai người khi thợ còn booking hoặc tiền), mở khoá | `/staff/suspensions` (web) | admin · support (khoá tạm) | Phase 1.5 (`screens/staff-moderation.md`, #166) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#166) | — |
| S23.17 | Cờ tuyển thợ: chưa trả công (gỡ khoá đăng tin, xoá cờ), lôi kéo thợ | `/staff/recruit-flags` (web) | admin · support | Phase 1.5 (`screens/staff-moderation.md`, #166) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#166) | — |
| S23.18 | Sự kiện: danh sách (nền tảng và tạo hộ) | `/staff/events` (web) | admin · sales (của mình) | Phase 1.5 (`screens/staff-config-content.md`, #168) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#168) | — |
| S23.19 | Tạo / sửa sự kiện (như S12.01–S12.02) | `/staff/events/new` (web) | admin · sales | Phase 1.5 (`screens/staff-config-content.md`, #168) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#168) | — |
| S23.20 | Quản lý sự kiện: đăng ký, FAQ, thông báo, kiểm duyệt, huỷ (hai người khi hoàn từ 10 triệu) | `/staff/events/:id` (web) | admin · sales (của mình) | Phase 1.5 (`screens/staff-config-content.md`, #168) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#168) | — |
| S23.21 | Khuyến mãi (promo): soạn, xem trước, gửi thử, gửi (1 promo / người / 7 ngày) | `/staff/promos` (web) | admin · sales | Phase 1.5 (`screens/staff-config-content.md`, #168) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#168) | — |
| S23.22 | Cấu hình: Chụp ngay, kiểm soát tiền, lịch sử phiên bản (trường tiền cần admin thứ hai) | `/staff/config` (web) | admin | Phase 1.5 (`screens/staff-config-content.md`, #168) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#168) | — |
| S23.23 | Chỉ số studio (bộ đếm vi phạm) | `/staff/studios` (web) | admin · support | Phase 1.5 (`screens/staff-config-content.md`, #168) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#168) | — |
| S23.24 | Ảnh bị chặn và khiếu nại: hàng đợi khiếu nại và ảnh chưa quét được, xem ảnh và đoạn đã che, Giữ / Huỷ vi phạm | `/staff/image-flags` (web) | admin · support | spec 12-01 quét ảnh | ✅ đã làm ([be#84](https://github.com/dart-photo/booking-be/issues/84), dashboard) · lệch mock ghi ở `handover/ledger-image-contact-scan.md` | — |
| S23.30 | Khách cần chuẩn hoá dữ liệu: hàng đợi theo mục còn thiếu, nhân viên nhập giúp tài khoản nhận tiền để chủ tài khoản xác nhận (không hiện số đầy đủ) | `/staff/normalisation` (web) | admin · sales (support xem) | be#67 | ⬜ chưa làm ([booking-be](https://github.com/dart-photo/booking-be), be#67 P12) | — |
| **S24** | **Portfolio album** | | | | | |
| S24.01 | Chi tiết album | `/u/:uid/albums/:albumId` | cả hai | C (spec 10-05) | ✅ đã làm (c2) · khớp mock | — |
| S24.02 | Album của tôi (sắp xếp, "Chưa xếp album") | `/me/albums` | thợ ảnh | C (spec 10-05) | ✅ đã làm (c3) · khớp mock | — |
| S24.03 | Tạo / sửa album (sheet) | — (sheet) | thợ ảnh | C (spec 10-05) | ✅ đã làm (c3) · khớp mock | — |
| S24.04 | Thêm bài vào album (sheet) | — (sheet) | thợ ảnh | C (spec 10-05) | ✅ đã làm (c3) · khớp mock | — |
| S24.05 | Chọn album khi đăng (sheet trên S10.01) | — (sheet) | thợ ảnh | C (spec 10-05) | ✅ đã làm (c1) · khớp mock | — |
| **S25** | **Giải thưởng & hạng Nhiếp ảnh gia (NAG)** | | | | | |
| S25.01 | Giải thưởng của tôi (tiến độ lên NAG, trạng thái từng giải) | `/me/awards` | thợ ảnh | B (spec 10-05) | ✅ đã làm (b1) · khớp mock (#145) | — |
| S25.02 | Thêm / sửa giải thưởng (sheet) | — (sheet) | thợ ảnh | B (spec 10-05) | ✅ đã làm (b1) · có mock | — |
| **S26** | **Studio và thành viên** | | | | | |
| S26.01 | Thành viên studio | `/studio/members` | studio | spec 10-06 Studio | [#136](https://github.com/dart-photo/booking/issues/136) | — |
| S26.02 | Mời thợ (sheet) | — (sheet) | studio | spec 10-06 Studio | [#136](https://github.com/dart-photo/booking/issues/136) | — |
| S26.03 | Studio của tôi | `/me/studio` | thợ ảnh | spec 10-06 Studio | [#136](https://github.com/dart-photo/booking/issues/136) | — |
| S26.04 | Giao thợ (sheet) | — (sheet) | studio | spec 10-06 Studio | [#136](https://github.com/dart-photo/booking/issues/136) | — |
| S26.05 | Xin đổi thợ (sheet) | — (sheet) | khách | spec 10-06 Studio | [#136](https://github.com/dart-photo/booking/issues/136) | — |
| **S27** | **Studio tuyển thợ** | | | | | |
| S27.01 | Tin tuyển: danh sách, lọc khu vực / thể loại / loại (tab "Tuyển thợ" trong S06.01) | `/recruit` | thợ ảnh · studio | spec 10-07 tuyển thợ | [#151](https://github.com/dart-photo/booking/issues/151) | — |
| S27.02 | Chi tiết tin tuyển | `/recruit/:postId` | thợ ảnh · studio | spec 10-07 tuyển thợ | [#151](https://github.com/dart-photo/booking/issues/151) | — |
| S27.03 | Ứng tuyển (sheet) | — (sheet) | thợ ảnh | spec 10-07 tuyển thợ | [#151](https://github.com/dart-photo/booking/issues/151) | — |
| S27.04 | Đăng / sửa tin (studio) | `/studio/recruit/new` | studio | spec 10-07 tuyển thợ | [#151](https://github.com/dart-photo/booking/issues/151) | — |
| S27.05 | Tin của studio và ứng viên | `/studio/recruit` | studio | spec 10-07 tuyển thợ | [#151](https://github.com/dart-photo/booking/issues/151) | — |
| S27.06 | Cộng tác (studio và thợ) | `/collab` | thợ ảnh · studio | spec 10-07 tuyển thợ | [#151](https://github.com/dart-photo/booking/issues/151) | — |
| S27.07 | Nhận việc cộng tác (sheet) | — (sheet) | thợ ảnh | spec 10-07 tuyển thợ | [#151](https://github.com/dart-photo/booking/issues/151) | — |
| **S28** | **Studio trên web** (dashboard Phase 1.5, chỉ chủ studio) | | | | | |
| S28.01 | Tổng quan studio: chờ giao thợ, khách xin đổi thợ, cần bàn giao, buổi chụp hôm nay | `/studio` (web) | chủ studio | Phase 1.5 (`screens/studio-web-operations.md`, #167) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#167) | — |
| S28.02 | Lịch tuần theo thành viên (hàng "Chưa giao thợ", cộng tác viên) | `/studio/calendar` (web) | chủ studio | Phase 1.5 (`screens/studio-web-operations.md`, #167) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#167) | — |
| S28.03 | Booking: danh sách và chi tiết (giao thợ, đổi thợ, trả lời yêu cầu đổi, đã chụp xong) | `/studio/bookings` (web) | chủ studio | Phase 1.5 (`screens/studio-web-operations.md`, #167) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#167) | — |
| S28.04 | Nộp bàn giao từ máy tính (kéo thả, nén trong trình duyệt, link ảnh gốc) | `/studio/bookings/:id/delivery` (web) | chủ studio | Phase 1.5 (`screens/studio-web-operations.md`, #167) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#167) | — |
| S28.05 | Thành viên: thành viên, lời mời, yêu cầu gia nhập, mời thợ, cộng tác viên (chỉ đọc) | `/studio/members` (web) | chủ studio | Phase 1.5 (`screens/studio-web-operations.md`, #167) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#167) | — |
| S28.06 | Gói dịch vụ: thêm, sửa, ẩn | `/studio/packages` (web) | chủ studio | Phase 1.5 (`screens/studio-web-business.md`, #169) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#169) | — |
| S28.07 | Báo giá: việc đang tuyển, gửi và rút báo giá | `/studio/quotes` (web) | chủ studio | Phase 1.5 (`screens/studio-web-business.md`, #169) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#169) | — |
| S28.08 | Thu nhập và chi trả, tải CSV theo tháng | `/studio/earnings` (web) | chủ studio | Phase 1.5 (`screens/studio-web-business.md`, #169) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#169) | — |
| S28.09 | Đánh giá của studio (chỉ xem) | `/studio/reviews` (web) | chủ studio | Phase 1.5 (`screens/studio-web-business.md`, #169) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#169) | — |
| S28.10 | Tin nhắn: hỏi trước và hội thoại booking, chữ và ảnh; tin nhắn mới tới khách, nhóm chat (thành viên studio + tối đa 1 khách) | `/studio/messages` (web) | chủ studio | Phase 1.5 (`screens/studio-web-business.md`, #169) | ⬜ có mock (`dashboard-mock.html`), chưa có plan (#169) | — |
| **S29** | **Điểm chụp đang hot** | | | | | |
| S29.01 | Điểm chụp: danh sách, lọc khu vực / "Đang vào mùa" / "Cuối tuần này có thợ" (+ khu ở S02.01, lưới tab Địa điểm ở S02.03) | `/spots` | khách · thợ ảnh · studio | spec 10-08 điểm chụp | [#194](https://github.com/dart-photo/booking/issues/194) | — |
| S29.02 | Trang điểm chụp: mô tả, mẹo, bản đồ (khối chỗ đứng chụp: S29.02-viewpoints, #362); thợ nhận chụp theo ngày; gói chia suất; sự kiện; ảnh (trống ngày, ngoài mùa) | `/spots/:spotId` | khách · thợ ảnh · studio | spec 10-08 điểm chụp | [#194](https://github.com/dart-photo/booking/issues/194) · S30: vào cửa (S29.02-entry) [#223](https://github.com/dart-photo/booking/issues/223) | — |
| S29.03 | Lịch tại điểm của tôi | `/me/spot-schedules` | thợ ảnh · studio | spec 10-08 điểm chụp | [#194](https://github.com/dart-photo/booking/issues/194) | — |
| S29.04 | Thêm / sửa lịch tại điểm | `/me/spot-schedules/new`, `/me/spot-schedules/:id/edit` | thợ ảnh · studio | spec 10-08 điểm chụp | [#194](https://github.com/dart-photo/booking/issues/194) · S30: ghi chú vé vào cửa [#223](https://github.com/dart-photo/booking/issues/223) | — |
| S29.05 | Gói chia suất (sheet) | — (sheet) | thợ ảnh · studio | spec 10-08 điểm chụp | [#194](https://github.com/dart-photo/booking/issues/194) | — |
| S29.06 | Chọn suất (sheet, phía khách) | — (sheet) | khách | spec 10-08 điểm chụp | [#194](https://github.com/dart-photo/booking/issues/194) | — |
| S29.07 | Bản đồ chỗ đứng chụp: khu, độ cao hoặc tầng; vị trí trực tiếp và dẫn đường (S29.07-live, -nav), đồng ý và lời mời góp đường đi (S29.07-consent, -prompt), [be#194](https://github.com/dart-photo/booking-be/issues/194) (biến thể nội bộ cho creator/admin: S29.07-internal) | `/spots/:spotId/map` | khách · thợ ảnh · studio · creator · admin | spec 12-01 chỗ đứng chụp | [#362](https://github.com/dart-photo/booking/issues/362) | — |
| S29.08 | Chỗ đứng chụp (sheet) và đường đi có mặt cắt độ cao (S29.08-route) | — (sheet), `/spots/:spotId/map?vp=:id`; S29.08-route `/spots/:spotId/map/route?vp=:id` | khách · thợ ảnh · studio | spec 12-01 chỗ đứng chụp | [#362](https://github.com/dart-photo/booking/issues/362) | — |
| S29.09 | Thêm / sửa chỗ đứng: vị trí GPS, ảnh, mô tả (nội bộ) | `/internal/viewpoints/new`, `/internal/viewpoints/:id/edit` | creator · admin | spec 12-01 chỗ đứng chụp | [#362](https://github.com/dart-photo/booking/issues/362) | — |
| S29.10 | Chỗ đứng của tôi · Chờ duyệt (nội bộ) | `/internal/viewpoints` | creator · admin | spec 12-01 chỗ đứng chụp | [#362](https://github.com/dart-photo/booking/issues/362) | — |
| S29.11 | Duyệt chỗ đứng, từ chối kèm lý do (nội bộ) | `/internal/viewpoints/:id/review` | admin | spec 12-01 chỗ đứng chụp | [#362](https://github.com/dart-photo/booking/issues/362) | — |
| S29.12 | Dòng thời gian check-in của tôi: danh sách và bản đồ, công tắc cho người khác xem (xem người khác: `/users/:uid/checkins`) | `/me/checkins` | khách · thợ ảnh · studio | spec 12-12 check-in | [be#64](https://github.com/dart-photo/booking-be/issues/64) | — |
| S29.13 | Bản đồ mật độ check-in trên S29.01 (dải Danh sách / Bản đồ, lớp nhiệt, ghim điểm từ zoom 15) | `/spots?view=map` | khách · thợ ảnh · studio | spec 12-12 check-in | [be#64](https://github.com/dart-photo/booking-be/issues/64) | — |
| S29.14 | **Đã bỏ 2026-12-27**, không dùng lại mã (trước là màn ghi tay "Ghi điểm mới") | — | — | spec 12-22 góp đường đi (sửa 12-27) | [be#222](https://github.com/dart-photo/booking-be/issues/222) | — |
| S29.15 | Xác nhận đường đi: điểm mới, bổ sung điểm đã có (S29.15-fill), sửa đoạn gửi (S29.15-trim), xoá (S29.15-delete) | `/spots/walk/review` | khách · thợ ảnh · studio | spec 12-22 góp đường đi (sửa 12-27) | [be#194](https://github.com/dart-photo/booking-be/issues/194) | — |
| S29.16 | Đóng góp của tôi: trạng thái đóng góp và lần giảm giá | `/me/spot-walks` | khách · thợ ảnh · studio | spec 12-22 góp đường đi (sửa 12-27) | [be#194](https://github.com/dart-photo/booking-be/issues/194) | — |
| **S30** | **Chủ sự kiện & vé vào cửa** | | | | | |
| S30.01 | Trở thành chủ sự kiện | `/organizer/apply` | mọi người dùng | spec 10-12 chủ sự kiện | ✅ [#223](https://github.com/dart-photo/booking/issues/223) (PR #314) | — |
| S30.02 | Nhận quản lý điểm chụp (minh chứng, staff duyệt) | `/organizer/spots/claim` | chủ sự kiện | spec 10-12 chủ sự kiện | ✅ [#223](https://github.com/dart-photo/booking/issues/223) (PR #314) | — |
| S30.03 | Quản lý điểm: thông tin vào cửa, giờ mở cửa, thợ tại điểm | `/organizer/spots/:spotId` | chủ sự kiện | spec 10-12 chủ sự kiện | ✅ [#223](https://github.com/dart-photo/booking/issues/223) (PR #314) | — |
| S30.04 | Tạo / sửa vé vào cửa: loại vé, khoảng ngày, ngày nghỉ, sức chứa/ngày | `/organizer/entry/new`, `/organizer/entry/:eventId/edit` | chủ sự kiện | spec 10-12 chủ sự kiện | ✅ [#223](https://github.com/dart-photo/booking/issues/223) (PR #314) | — |
| S30.05 | Mua vé vào cửa: ngày và số lượng theo loại | `/spots/:spotId/tickets` | khách | spec 10-12 chủ sự kiện | ✅ [#223](https://github.com/dart-photo/booking/issues/223) (PR #314) | — |
| S30.06 | Nhân viên soát vé | `/organizer/gate-staff` | chủ sự kiện | spec 10-12 chủ sự kiện | ✅ [#223](https://github.com/dart-photo/booking/issues/223) (PR #314) | — |
| S30.07 | Quét mã: soát vé ở cổng, thợ gặp khách ("Đang chụp") | `/scan` | chủ sự kiện · nhân viên soát vé · thợ ảnh · studio | spec 10-12 chủ sự kiện | ✅ [#223](https://github.com/dart-photo/booking/issues/223) (PR #314) | — |

Use case S15, S16 (**Đăng việc**), S24 (**Portfolio album**) và S25 (**Giải thưởng & hạng NAG**) có mock và đặc tả ở [`2026-10-05-provider-types-portfolio-jobs-design.md`](2026-10-05-provider-types-portfolio-jobs-design.md) (mục 3j); từ ngày đó cột "Vai trò" ghi "thợ ảnh" cho vai `photographer`, còn "NAG" chỉ hạng Nhiếp ảnh gia (các dòng cũ ghi "NAG" hiểu là "thợ ảnh"); S18–S23 bổ sung ngày 2026-10-02 (mục 3i), chưa có mock; S17 thuộc Thông báo (mục 3h). S13 và S14 là Chụp ngay, đặc tả ở [`2026-10-01-instant-booking-design.md`](2026-10-01-instant-booking-design.md) (sub‑project I1–I6; giai đoạn 1 chạy trên Functions + Firestore, hộp ở mục 5 của spec đó); từng màn của cả hai phía (S14.01–S14.03, thẻ ở S06.01; S13.01–S13.08, lối vào ở S02.01 và S02.06; S13.04 và S13.08 có cả hai phía) ở [`screens/instant.md`](screens/instant.md). Cả hai phía thuộc #140 (PR 1 điều phối và app thợ, PR 2 app khách); tiền ở #202.

Use case S26 (**Studio và thành viên**) đặc tả ở [`2026-10-06-studio-members-design.md`](2026-10-06-studio-members-design.md); S05.06, S05.07, S06.07 (bàn giao hai lớp) ở [`2026-10-06-delivery-preview-unlock-design.md`](2026-10-06-delivery-preview-unlock-design.md); đánh giá cà chua/gạch (S05.05) ở [`2026-10-06-tomato-brick-reviews-design.md`](2026-10-06-tomato-brick-reviews-design.md).

Use case S29 (**Điểm chụp đang hot**) đặc tả ở [`2026-10-08-trending-spots-design.md`](2026-10-08-trending-spots-design.md); bản đồ mật độ và dòng thời gian check-in (S29.12–S29.13) ở [`2026-12-12-checkin-heatmap-design.md`](2026-12-12-checkin-heatmap-design.md); dẫn đường trong app và góp đường đi (S29.07, S29.15–S29.16, biến thể S29.02-walk, S29.02-directions, S13.09-collect, S22.03-map, S04.03-reward; S29.14 và S29.01-add đã bỏ 2026-12-27) ở [`2026-12-22-user-spot-walks-design.md`](2026-12-22-user-spot-walks-design.md); biến thể ở màn đã có: S02.01, S02.03, S04.02, S10.01, S12.01 (mock `-spots` / `-spot`). Mã S28 để dành cho studio trên web (#161), chưa có màn trong app.

S08.08–S08.10 (**gói và bảng giá theo ngày**) đặc tả ở [`2026-11-06-day-pricing-redesign.md`](2026-11-06-day-pricing-redesign.md) (#316, thay `2026-11-04-day-pricing-design.md`); biến thể ở màn đã có (mock đặt trong khu S08): S08.01-packages, S03.01-prices, S04.01-dayprice, S04.02-dayprice, S04.03-dayprice.

Use case S30 (**Chủ sự kiện & vé vào cửa**) đặc tả ở [`2026-10-12-spot-organizer-entry-tickets-design.md`](2026-10-12-spot-organizer-entry-tickets-design.md); biến thể ở màn đã có (mock đặt trong khu S30): S29.02-entry, S04.03-entry, S05.02-pass, S05.02-askshot, S06.01-scan, S11.02-venue-consent, S11.04-entry, S12.01-venue, S12.03-entry. Spec đó thêm trạng thái booking `shooting` (thợ quét mã của khách) giữa `upcoming` và `shot`.

### 2.1 Hiển thị mã trong app (chế độ debug)

- Mỗi màn bọc bằng `ScreenCode(ScreenCodes.home, child: …)` ở `lib/core/widgets/screen_code.dart`. Hằng số nằm ở `lib/core/screen_codes.dart` (`static const home = 'S02.01'`, …), một nguồn duy nhất, khớp bảng trên.
- Widget vẽ một nhãn nhỏ (nền `#FF2D95`, chữ trắng, font monospace 11, radius 6) ở **góc trên trái của màn**, dưới status bar (`SafeArea`), bọc `IgnorePointer` để không chặn chạm. Với sheet, nhãn nằm ở góc trên trái của sheet.
- Chỉ hiện khi `kDebugMode && showScreenCodesProvider`. Trong release, `ScreenCode` trả thẳng `child`, không thêm node nào.
- Bật/tắt: công tắc "Hiện mã màn hình" trong Cài đặt (S09.02), chỉ render khi `kDebugMode`; lưu `SharedPreferences` cùng chỗ với `themeMode`.
- Component con quan trọng có thể gắn mã phụ dạng `S05.02:timeline` bằng `ScreenCode(…, label: 'timeline')`.
- Test: widget test kiểm tra (1) nhãn hiện khi bật, (2) không hiện khi tắt, (3) không làm đổi layout của `child`.

Quy ước khi nhờ chỉnh sửa: nêu mã, ví dụ "S04.03: đổi nút MoMo/VNPay thành radio".

## 3. Danh mục Sự kiện (mới)

### 3.1 Khái niệm

Sự kiện chụp ảnh là buổi **nhóm** do nhiếp ảnh gia tổ chức, nhiều khách cùng đăng ký và trả vé: photo walk, mini session theo suất, workshop, cosplay/nhóm sở thích. Khác với booking 1‑1:

| | Booking (spec gốc) | Sự kiện |
|---|---|---|
| Bên cung | 1 nhiếp ảnh gia | 1 chủ sự kiện (nhiếp ảnh gia) |
| Bên cầu | 1 khách | Nhiều khách, có sức chứa |
| Thanh toán | Cọc 30%, phần còn lại tại chỗ | Trả đủ giá vé khi đăng ký (hoặc không thu phí khi giá bằng 0) |
| Xác nhận | Nhiếp ảnh gia nhận trong 24 giờ | Tự động khi thanh toán xong (còn chỗ) |
| Chứng từ | Timeline | Vé có mã QR để check‑in |

**Đã chốt**: người tạo sự kiện là **nhiếp ảnh gia**, hoặc **tài khoản quản trị (`admin`) / kinh doanh (`sales`)** của ứng dụng (mục 3.6). Khách chỉ đăng ký. Khách tạo "dự án mở" vẫn ngoài phạm vi v1.

### 3.2 Điểm vào

Không thêm tab thứ sáu (tối đa 5 tab).

| Vai trò | Điểm vào | Dẫn tới |
|---------|----------|---------|
| Cả hai | Khám phá (S02.03/S02.04): section "Sự kiện chụp ảnh" hoặc "Sự kiện gần bạn" + "Xem tất cả" | S11.01 |
| Cả hai | Link `/e/{eventId}` (chia sẻ, push) | S11.02 |
| Khách | Tab Đặt lịch → nhóm "Vé sự kiện" | S11.04 |
| NAG | Tab giữa Đăng bài → nhóm "Sự kiện" | S12.01 |
| NAG | Công việc → section "Sự kiện của tôi" | S12.03 |

### 3.3 Dữ liệu (Firestore)

```
events/{eventId}
  host: {type: "photographer", id: uid} | {type: "platform"}   # ai tổ chức, hiển thị ở S11.01/S11.02
  createdBy, createdByRole       # uid người tạo; "photographer" | "admin" | "sales"
  title, description, coverUrl
  hashtag                        # duy nhất, chữ không dấu + số; tự sinh, khoá sau khi có đăng ký/bài
  chatId                         # nhóm chat sự kiện (Chat.kind = event_group)
  type: "photo_walk" | "mini_session" | "workshop" | "cosplay" | "other"
  startAt, endAt                 # timestamp; hiển thị theo múi giờ Asia/Ho_Chi_Minh
  location: {name, meetingPoint?, geo, geohash}
  capacity: int                  # >= 1
  price: int                     # VNĐ mỗi người; 0 = không thu phí (hiện tag/banner “Không thu phí”)
  registrationDeadline           # mặc định = startAt - 12h
  status: "draft" | "open" | "full" | "closed" | "cancelled" | "completed"
  registeredCount, heldCount     # do Functions tính, client chỉ đọc
  faq: [{question, answer}]      # O2: chỉ sự kiện của nền tảng, staff nhập ở S12.02; ≤ 10 cặp, 120/500 ký tự
  hostConsent?: "pending" | "accepted" | "declined" | "expired"   # O1: chỉ sự kiện staff tạo hộ
  hostConsentExpiresAt?          # lúc mời + 24 giờ
  createdAt, updatedAt

events/{eventId}/registrations/{regId}
  userId, name, quantity (1–4)   # số điện thoại chỉ ở registrations/{regId}/private/contact, chỉ vé trả tiền
  contactEligible: bool          # O3: true chỉ khi vé trả tiền đã paid; vé không thu phí luôn false
  refundDue?: bool               # sự kiện bị huỷ khi tiền vé còn treo: clock hoàn 100%
  refundId?, refundStatus?: "pending" | "done" | "failed"   # khoản hoàn của vé, "Đang hoàn" tới khi done
  amount                         # quantity * price tại thời điểm đăng ký
  status: "held" | "paid" | "cancelled" | "refunded"
  holdExpiresAt                  # now + 10 phút khi status = held
  ticketCode                     # dạng VE-7K2Q-0420, duy nhất
  paymentId?, checkedInAt?, cancelledAt?, refundPercent?
```

`payments/{id}` của vé có thêm `eventId` (subjectType `event_registration`, subjectId = regId) để clock đóng dấu `releaseAfter` và tìm khoản cần hoàn.

Chỉ mục: `events (status, startAt)`, `events (type, startAt)`, `events (location.geohash, startAt)`, `events (hostId, startAt)`, collection group `registrations (userId, status)`.

Tương tác với availability: tạo sự kiện đánh dấu ngày đó của chủ là `booked` (`availability/{uid}/days/{date}` có `eventId`) và bị từ chối nếu ngày đã `booked`/`pending`. Huỷ sự kiện nhả lại ngày.

### 3.4 Trạng thái

```
draft ──"Đăng sự kiện"──▶ open ──registeredCount+heldCount = capacity──▶ full
open/full ──quá registrationDeadline──▶ closed ──sau endAt──▶ completed
draft/open/full/closed ──chủ huỷ──▶ cancelled (hoàn 100% mọi vé đã trả)
```

Đăng ký: `held` (giữ chỗ 10 phút) → thanh toán `paid` → vé hiệu lực. Hết hạn giữ chỗ mà chưa `paid` thì Function nhả chỗ. Sự kiện không thu phí (`price = 0`) đi thẳng `held → paid`.

**Sự kiện không thu phí (`price = 0`)**: mọi nơi hiện giá thay “0₫” bằng tag xanh **“Không thu phí”** (`FreeTag`); trang chi tiết S11.02 có thêm **banner** “Không thu phí · Đăng ký để giữ chỗ, không cần thanh toán”; có chip lọc “Không thu phí” ở S11.01 và S02.04; S11.03 bỏ cổng thanh toán và nút là “Xác nhận đăng ký”; không có hoàn tiền; ô doanh thu ở S12.03 hiện “—”. Chỉ áp cho sự kiện; gói dịch vụ luôn có giá > 0 (S08.01).

Hoàn vé khi khách huỷ (**đã chốt**): trước `startAt` ≥ 48 giờ hoàn 100%, sau đó không hoàn. Chủ huỷ: hoàn 100%. Tiền vé nằm ở trạng thái treo cho tới khi sự kiện `completed` rồi mới chuyển cho chủ sự kiện (mục 3g).

### 3.5 Cloud Functions

| Function | Việc |
|----------|------|
| `registerEvent` (callable) | Transaction kiểm tra `capacity - registeredCount - heldCount ≥ quantity` và khách **có số điện thoại hợp lệ** (mục 3b), tạo registration `held`, trả `payUrl` qua cùng cổng `createDeposit` (amount = vé). Lỗi `sold_out`, `deadline_passed`, `limit_exceeded`, `phone_required`. |
| `paymentWebhook` (dùng lại) | Nhận IPN; nếu `payments` gắn registration thì set `paid`, tăng `registeredCount`, giảm `heldCount`, sinh `ticketCode`, gửi push. |
| `releaseExpiredHolds` (cron 1 phút) | Registration `held` quá `holdExpiresAt` → `cancelled`, giảm `heldCount`. |
| `cancelRegistration` (callable) | Tính hoàn theo 3.4, hoàn từ số tiền treo (mục 3g.3). |
| `releaseEscrow` (cron + trigger) | Khi booking/sự kiện `completed` và hết cửa sổ khiếu nại: `held → released`, ghi bút toán, tạo `Payout` cho người nhận (mục 3g.2). |
| `executePayout` (callable, admin) | Duyệt và đánh dấu chi trả; sau này gọi API chi hộ. |
| `openDispute` / `resolveDispute` | Khách khiếu nại trong cửa sổ; admin xử lý (thả, hoàn hoặc chia). |
| `createEvent` / `updateEvent` (callable) | Chỉ nhiếp ảnh gia (đã `onboardingComplete`) hoặc tài khoản có `staffRole` ∈ {`admin`, `sales`} gọi được; ghi `createdBy`, `createdByRole`; kiểm tra lược đồ và ngày (mục 3.6). Client không ghi `events` trực tiếp. |
| `linkEventPosts` (trigger bài đăng) | Đọc hashtag trong chú thích, ghi `post_hashtags` và `event_posts` (visible/pending) cho sự kiện khớp. |
| `joinEventChat` / `leaveEventChat` (trigger đăng ký) | Thêm vào nhóm chat khi vé `paid`, gỡ khi `refunded`/`cancelled`; mở/đóng nhóm theo thời gian sự kiện. |
| `moderateEventContent` (callable, điều hành) | Ẩn bài khỏi timeline, duyệt bài `pending`, ghim/xoá tin, tắt tiếng hoặc gỡ thành viên. |
| `cancelEvent` (callable, người quản lý) | Đặt `cancelled`, hoàn mọi vé `paid`, push cho người tham gia, nhả availability. |
| `checkInRegistration` (callable, chủ) | Nhận `ticketCode`, set `checkedInAt`; lỗi nếu đã check‑in hoặc sai sự kiện. |
| `closeEvents` (cron giờ) | `open/full → closed` quá hạn đăng ký; `closed → completed` sau `endAt`. |

Rules: client không ghi `status`, `registeredCount`, `heldCount`, `ticketCode`, `checkedInAt`; tạo/sửa `events` chỉ qua `createEvent`/`updateEvent` (người quản lý: nhiếp ảnh gia là host, hoặc `staffRole` admin; sales chỉ sự kiện do mình tạo) khi `draft`/`open` (sau khi có người đăng ký chỉ sửa mô tả, ảnh bìa, địa điểm; không giảm `capacity` dưới số đã bán). Khách đọc `events` có `status != draft`, đọc registration của chính mình.

### 3.6 Quyền tạo và quản lý sự kiện

| Vai trò | Tạo | Quản lý (sửa, huỷ, check‑in, nhắn nhóm) |
|---------|-----|------------------------------------------|
| Khách | Không | Chỉ xem và đăng ký |
| Nhiếp ảnh gia | Có, host luôn là chính mình | Sự kiện của mình |
| `sales` | Có, host là "Nền tảng" hoặc một nhiếp ảnh gia (tạo hộ) | Sự kiện do mình tạo |
| `admin` | Có, như `sales` | Mọi sự kiện |

- `admin` và `sales` **không** nằm trong `users.role` và không chọn được ở S01.05. Chúng là custom claim `staffRole` do hàm `setStaffRole` đặt, chỉ `admin` gọi được và có nhật ký. Rules và Functions kiểm claim; client chỉ dùng claim để ẩn/hiện nút.
- Màn tạo (S12.01, S12.02) và quản lý (S12.03) dùng chung cho cả ba vai trò. Chỉ staff thấy thêm ô **"Tổ chức bởi"** (Nền tảng hoặc chọn một nhiếp ảnh gia) ở S12.01. Nút "Tạo sự kiện" nằm ở S11.01 và, với staff, ở S09.02 (hàng "Quản lý sự kiện"); staff không có tab Đăng bài.
- Sự kiện `host.type = "platform"`: S11.01/S11.02 hiện "Do ứng dụng tổ chức" thay hàng nhiếp ảnh gia; không có `availability` để đánh dấu; doanh thu thuộc nền tảng; không có nút "Nhắn tin hỏi trước": S11.02 hiện mục **Câu hỏi thường gặp** do staff nhập ở S12.02 (`Event.faq`, tối đa 10 cặp hỏi–đáp, câu hỏi ≤ 120, trả lời ≤ 500 ký tự) và một dòng email hỗ trợ cố định cho tới khi có S23.06 (O2, 2026-10-06; dòng email ẩn cho tới khi chủ dự án cho địa chỉ).
- Sự kiện tạo hộ cho nhiếp ảnh gia (O1, 2026-10-06, đã chốt): được phép, nhưng là nháp cho tới khi nhiếp ảnh gia đồng ý. `hostConsent: pending → accepted | declined | expired`, `hostConsentExpiresAt` = lúc mời + 24 giờ; nhiếp ảnh gia nhận thông báo `event_host_invited` (chạm mở S11.02 với Chấp nhận / Từ chối); chỉ `accepted` mới đăng được và mới đánh dấu `availability`; từ chối hoặc quá hạn thì nháp bị huỷ; sửa trường quan trọng sau khi đã đồng ý đưa về `pending`.

### 3.7 Timeline và nhóm chat của sự kiện

Mỗi sự kiện có hai không gian chia sẻ: **timeline** công khai gom bài theo hashtag và **nhóm chat** riêng cho người tham gia.

**Hashtag sự kiện.** `Event.hashtag`: duy nhất toàn hệ thống, 3–40 ký tự, chỉ chữ không dấu và số, không khoảng trắng, không phân biệt hoa thường. Tự sinh từ tên và ngày (ví dụ `PhotoWalkPhoCo1020`), chủ sự kiện sửa được ở S12.02 cho tới khi có người đăng ký hoặc có bài; sau đó khoá. Hiển thị `#PhotoWalkPhoCo1020`.

**Timeline.**
- Bất kỳ bài đăng nào có `#hashtag` của sự kiện trong chú thích (không phân biệt hoa thường) tự lên timeline của sự kiện, sắp mới nhất trước. Trigger `linkEventPosts` đọc hashtag trong chú thích vào `post_hashtags`, khớp `events.hashtag` và ghi `event_posts` (nguồn `hashtag`). Bài đăng từ nút "Đăng ảnh" trong S11.05 được chèn sẵn hashtag và ghi nguồn `explicit`.
- **Ai đăng:** người tham gia (vé `paid`/đã check‑in) đăng bài loại mới **`event_share`** (1–10 ảnh + chú thích) từ S11.05; nhiếp ảnh gia, chủ sự kiện và staff đăng bài `work` thường (S10.01) có hashtag. Bài `event_share` hiện ở timeline và hồ sơ người đăng; chỉ vào feed Trang chủ khi chủ sự kiện hoặc staff "đề cử".
- **Kiểm duyệt:** bài của tác giả là người tham gia, nhiếp ảnh gia, chủ sự kiện hoặc staff hiện ngay (`visible`). Bài có hashtag của người khác ở trạng thái `pending` cho tới khi chủ sự kiện hoặc staff duyệt; chủ sự kiện/staff có thể `hidden` bất kỳ bài nào khỏi timeline (bài vẫn còn trên hồ sơ tác giả). Có nút báo cáo.
- **Xem:** mọi người xem được timeline (không cần vé) khi sự kiện không phải `draft`; mở bằng tab "Timeline" ở S11.02 hoặc thẳng S11.05. Đăng mới được tới 30 ngày sau `completed`, sau đó chỉ xem.

**Nhóm chat (`Chat.kind = event_group`).**
- Thành viên: người có đăng ký `paid` (mỗi tài khoản một lần dù mua nhiều vé; sự kiện không thu phí tính khi đăng ký xong), chủ sự kiện và staff tạo. Tự thêm khi vé `paid`, tự gỡ khi vé `refunded`/`cancelled`. Giới hạn bằng sức chứa (tối đa 500).
- Thời gian: mở từ lúc có thành viên đầu tiên đến 7 ngày sau `completed`, sau đó chỉ đọc 30 ngày rồi lưu trữ.
- Quyền: thành viên gửi chữ, ảnh, vị trí. Chủ sự kiện và staff là **điều hành** (`moderator`): ghim tin, xoá tin, tắt tiếng hoặc gỡ thành viên, bật chế độ "chỉ điều hành nhắn". "Nhắn nhóm" ở S12.03 là **ghim thông báo** trong nhóm kèm push (thay cho thông báo một chiều trước đây).
- Riêng tư: thành viên chỉ thấy tên hiển thị và avatar của nhau, không thấy số điện thoại hay email. Có báo cáo tin nhắn, giới hạn 20 tin/phút/người, bộ lọc spam; tắt tiếng nhóm được, mặc định chỉ thông báo tin ghim và khi được nhắc tên.

**Câu hỏi trước khi đăng ký.**
- Sự kiện do nhiếp ảnh gia tổ chức: nút "Nhắn tin hỏi trước" mở chat `inquiry` với nhiếp ảnh gia (mục 3b.1).
- Sự kiện do nền tảng tổ chức (`host.type = platform`), O2 (2026-10-06, đã chốt): **không** có chat hỏi trước. S11.02 hiện **Câu hỏi thường gặp** (`Event.faq`, staff nhập ở S12.02) và một dòng email hỗ trợ cố định cho tới khi có hộp thư hỗ trợ S23.06. Dòng email đang ẩn cho tới khi chủ dự án cho địa chỉ thật.
- Sau khi đăng ký, trao đổi chung chuyển sang nhóm chat.

## 3b. Liên hệ và số điện thoại

### 3b.1 Quy tắc sản phẩm

- **Khách muốn đặt lịch (booking hoặc vé sự kiện) phải có số điện thoại** trong hồ sơ. Chưa có thì mọi điểm vào đặt lịch (S02.02 "Đặt gói này", S03.01 "Đặt lịch", S02.06 "Đặt T7", S11.02 "Đăng ký") mở S04.05 trước, lưu xong quay lại đúng bước đang làm (`returnTo`). Không chặn xem, lướt, lưu, nhắn trong app.
- **Xác minh số điện thoại làm sau.** Bản này chỉ kiểm tra định dạng. Dữ liệu có sẵn cờ `phoneVerified: false`; UI chưa hiện dấu xác minh cho số. Khi làm xác minh (Firebase Phone Auth, OTP) chỉ cần bật cờ và thêm bước vào S04.05.
- **Kênh ngoài chỉ mở sau khi đã đặt.** Nhiếp ảnh gia chọn bật kênh nào (Gọi điện, Zalo, WhatsApp) ở S08.05, cần ít nhất một số điện thoại. Nhưng khách **chỉ thấy và dùng** các kênh đó sau khi "mở khoá liên hệ":
  - Booking ở `requested` (đã cọc), `accepted`, `upcoming`, hoặc `completed` (trong 30 ngày sau); hoặc vé sự kiện **trả tiền** đã `paid` (`contactEligible: true`, cho tới 7 ngày sau sự kiện, chỉ khi chủ là nhiếp ảnh gia). Vé không thu phí cũng ở `paid` nhưng **không** mở liên hệ (O3, 2026-10-06): chỉ mở nhóm chat sự kiện và chat trong app. `declined`, `expired`, `cancelled`, `refunded` thì khoá lại.
  - **Trước khi đặt** (S03.01, S11.02) chỉ có nút **Nhắn tin hỏi trước** trong app. Đó là chat `inquiry` với quy tắc: (1) khách gửi **tối đa 3 tin** khi nhiếp ảnh gia chưa trả lời; (2) **ngay khi nhiếp ảnh gia trả lời tin đầu tiên, giới hạn được gỡ vĩnh viễn và hai bên nhắn tin tự do với nhau** (văn bản, ảnh, vị trí), không còn đếm tin; (3) cuộc trò chuyện tự đóng sau 14 ngày không có tin nào từ cả hai phía (mỗi tin mới đặt lại bộ đếm 14 ngày), và mở lại được khi một bên nhắn tiếp; khi khách đặt lịch, cùng cuộc trò chuyện gắn `bookingId` và thành chat booking (S07.01). Nhiếp ảnh gia có thể tắt nhận tin hỏi trước (`acceptInquiries`).
  - **Chat hỏi trước đã đóng và mở lại** (chốt 2026-10-07, #131): (1) một chat `inquiry` đóng khi `bây giờ ≥ (lastMessageAt ?? createdAt) + 14 ngày`; trạng thái "đã đóng" được tính, không lưu, và mọi tin mới mở lại; chat chưa có tin nào đóng sau 14 ngày kể từ lúc tạo; nhiếp ảnh gia tắt nhận tin hỏi trước **không** làm đóng các chat đang có (khách vẫn nhắn tiếp chat còn mở). (2) Khách nhắn vào chat đã đóng khi nhiếp ảnh gia đã tắt `acceptInquiries` bị từ chối (`not_eligible`, vì mở lại là một cuộc hỏi mới); nhiếp ảnh gia luôn trả lời và mở lại được; đóng không đặt lại giới hạn 3 tin. (3) Chat booking đã chuyển chỉ đọc (sau 7 ngày) mà khách bấm "Nhắn tin hỏi trước" thì thành chat `inquiry` lại trong cùng cuộc trò chuyện (lịch sử giữ nguyên, `bookingId` và `readOnlyAt` rỗng, giữ `photographerRepliedAt` hoặc đặt bằng lúc đó nên không bị giới hạn 3 tin); bị từ chối `not_eligible` khi đã tắt nhận tin hỏi trước. Nếu không, vì id chat là `customer_photographer`, khách cũ không bao giờ nhắn lại được cho tới khi có booking mới. Chat mang `bookingStatus` (bản sao trạng thái booking gắn vào, máy chủ ghi mỗi lần đổi, kể cả `upcoming` và `reviewed`) để S07.02 hiện badge mà không đọc thêm.
  - Mục đích: giữ giao dịch trong nền tảng (không chốt giá ngoài rồi bỏ cọc) nhưng vẫn cho khách hỏi trước khi quyết định.
- **Nhóm chat của studio:** lọc số điện thoại, email, link, mạng xã hội cho tới khi khách trong nhóm đã thanh toán (`screens/studio-web-business.md` §6.1, D5; tên nhóm luôn bị lọc).
- Số của khách **chỉ hiện với nhiếp ảnh gia sau khi khách đặt cọc** (booking ở `requested` trở đi, hoặc vé sự kiện trả tiền đã `paid` với chủ sự kiện; vé không thu phí không bao giờ lộ số, O3). Trước đó nhiếp ảnh gia không thấy số.

### 3b.1a Lọc liên hệ trong chữ (be#18)

Chủ dự án chốt 2026-12-20 (be#18): **chặn**, không che, không chỉ cảnh báo, cùng cơ chế với nhóm chat studio (be#137, `assertNoContactLeak` / `findContactLeak` trong `packages/domain`). Máy chủ là nơi quyết định; ứng dụng có thể kiểm tra trước nhưng không thay được máy chủ.

- **C1 Chặn, không che.** Chữ chứa số điện thoại (kể cả tách nhóm hay đọc bằng chữ tiếng Việt), email, link, Zalo hoặc tên mạng xã hội bị trả `contact_leak` (422) kèm `details.field`. Không lưu gì: không có tin, không tăng chưa đọc, không đổi xem trước, không sự kiện realtime, không thông báo. Đoạn chữ bị bắt không bao giờ được trả lại hay ghi log.
- **C2 Chat 1-1 (`inquiry`, `booking`):** kiểm tra khi liên hệ của cặp khách–nhiếp ảnh gia (hoặc studio, tính cả booking của studio) còn khoá, tức chưa có booking nào thoả `bookingContactUnlocked` và chưa có yêu cầu Chụp ngay đã trả tiền thoả `instantContactUnlocked`. Áp dụng cho cả hai phía (khách và nhiếp ảnh gia, kể cả thành viên studio được giao). Khoá được tính mỗi lần gửi chữ, không lưu. Chat `collab` (S27) không lọc; nhóm chat studio giữ quy tắc be#137. `getChat` trả `contactLocked` cho cả chat `inquiry` / `booking` để S07.01 hiện dải khoá trước khi người dùng gõ.
- **C3 Luôn kiểm tra chat nhóm sự kiện và thông báo ghim:** mọi người gửi (chủ, người điều hành, staff, người tham gia), dù vé đã trả tiền hay không, vì nhóm trộn cả vé miễn phí và vé trả tiền.
- **C4 Luôn kiểm tra chữ công khai:** tên, mô tả và từng câu hỏi / trả lời FAQ của sự kiện (cả sự kiện vé vào cửa), khi lưu nháp, sửa và đăng; nội dung đánh giá và phần đánh giá studio; chú thích và địa điểm của bài đăng (S10.01), tên và mô tả album (S24.03, chỉ các ô được gửi), chú thích ảnh chia sẻ lên timeline sự kiện (S11.05, trước khi thêm hashtag sự kiện) (be#153).
- **C5 Dữ liệu cũ không bị sửa.** Tin, sự kiện, đánh giá lưu trước be#18 giữ nguyên. Sự kiện cũ có liên hệ trong tên / mô tả / FAQ bị `contact_leak` ở lần lưu hoặc đăng kế tiếp (kiểm tra trên giá trị sau khi gộp) cho tới khi chủ sửa; lỗi nêu đúng ô. Bài đăng, album và ảnh chia sẻ lưu trước be#153 giữ nguyên; bài đăng và ảnh chia sẻ không sửa được, album chỉ kiểm tra ô được sửa.
- **C6 Ảnh và vị trí không đổi:** ảnh chat theo be#84 (quét OCR, `contact_violations`); tin vị trí không có chữ.
- **C7 Ghi vi phạm tin nhắn (be#151).** Tin chat (1-1, nhóm studio, nhóm sự kiện, thông báo ghim) bị từ chối thì ghi một vi phạm `source = text`, tối đa một lần mỗi người, mỗi chat, mỗi ngày (giờ Việt Nam), dùng chung thang phạt với ảnh. Các ô biểu mẫu (tên, mô tả, FAQ, add-on, đánh giá, tin tuyển…) chỉ báo lỗi, không ghi vi phạm.
  - Câu trả lời không đổi: vẫn `contact_leak` (422) cùng `details.field`, không lưu tin. Vi phạm được ghi trong một unit of work riêng sau khi lần gửi bị huỷ; ghi lỗi thì chỉ ghi log (không có chữ, không có đoạn che) và vẫn trả `contact_leak`.
  - Chỉ lưu đoạn đã che (`maskEvidence`, ví dụ `09•• ••• 678`), không bao giờ lưu chữ gốc; `image_sha256` để trống.
  - Chống đếm trùng: `source_ref = text:<chat|pin>:<chatId>:<uid>:<ngày giờ Việt Nam>` là duy nhất, nên gửi lại (cùng `clientId`), bấm gửi lần nữa hay sửa chữ nhiều lần trong ngày chỉ tính một lần; ngày khác hoặc chat khác tính tiếp. Đoạn che là của lần đầu.
  - **D1 Phạm vi:** chỉ tin nhắn mới ghi vi phạm, vì đó là lần cố chuyển liên hệ cho người khác. Tên nhóm, tên / mô tả / FAQ sự kiện, add-on, quy tắc giá, headline đối tác, tên điểm chụp, slot, tin tuyển, đánh giá, báo giá, chú thích / địa điểm bài đăng, tên / mô tả album, chú thích ảnh chia sẻ sự kiện (be#153) vẫn chỉ trả `contact_leak` dưới ô; issue sau có thể mở rộng.
  - **D3 Staff không bị ghi:** thông báo ghim do staff (vai trò staff) đăng vẫn bị chặn nhưng không ghi vi phạm.
  - Lỗi thành viên / quyền / chỉ đọc / giới hạn 3 tin hỏi không ghi gì; cặp đã mở khoá, chat `collab` và nhóm studio đã mở khoá không bị chặn nên không ghi.
  - Thông báo `contact_violation` / `violation_voided` và hàng đợi S23.24 mang `source` (`text` hiện "Tin nhắn", không có ảnh); S20.03 đã liệt kê `source`, ứng dụng không đổi.
- **C8 Ứng dụng không phải nơi quyết định.** Ứng dụng giữ các kiểm tra `findContactLeak` cục bộ nơi đã có, nhưng mọi quy tắc trên do API ép.
- **Thứ tự lỗi:** lỗi thành viên / quyền / chặn / chỉ đọc / giới hạn 3 tin hỏi trước đứng **trước** kiểm tra liên hệ, nên người lạ không biết được một đoạn chữ có bị lọc hay không. Chia sẻ timeline: không có vé / không phải người quản lý và timeline đã đóng đứng trước kiểm tra liên hệ; sửa album: không phải chủ album đứng trước (be#153).
- **`details.field`:** `body` (chat 1-1 và chat sự kiện), `text` (thông báo, đánh giá), `studio.text` (phần đánh giá studio), `title`, `description`, `faq` (sự kiện), `caption`, `locationName` (bài đăng, ảnh chia sẻ sự kiện), `title`, `description` (album).
- **Hiển thị:** S07.01 chat 1-1 đang khoá có dải "Số điện thoại, email và link chưa gửi được. Liên hệ mở sau khi thanh toán."; S11.06 và sheet "Nhắn nhóm" của S12.03: "Không gửi số điện thoại, email hay link trong nhóm sự kiện."; S12.01, S05.05, S10.01, S24.03 và S11.05: lỗi dưới ô "Không ghi số điện thoại, email hay link ở đây." Chữ bị từ chối luôn được trả lại ô soạn, không mất.

### 3b.2 Dữ liệu

`users/{uid}` đọc được bởi mọi người đã đăng nhập (test rules hiện có khẳng định không lưu email/uid ở đây), nên **số điện thoại không đặt ở đó**.

```
users/{uid}/private/contact            # chỉ chủ đọc/ghi
  phone: "+84903123456"                # E.164
  phoneVerified: false                 # dành cho bước xác minh sau
  allowZalo: bool, allowWhatsApp: bool # cho phép nhiếp ảnh gia dùng kênh nào
  updatedAt

photographers/{uid}.contactChannels    # công khai, CHỈ là cờ, không có số
  call: bool, zalo: bool, whatsapp: bool, acceptInquiries: bool

photographers/{uid}/private/contact    # chỉ chủ đọc/ghi
  phone                                # E.164
  zaloPhone?                           # mặc định dùng phone
  whatsappPhone?                       # số riêng nếu khác, định dạng quốc tế

chats/{chatId}.kind: "inquiry" | "booking"   # inquiry: chưa có bookingId

bookings/{id}/private/contact          # chụp lại lúc tạo draft, khách luôn đọc được, thợ chỉ đọc khi contact_unlocked
  name, phone, allowZalo, allowWhatsApp
```

- `createBookingDraft` và `registerEvent` đọc `users/{uid}/private/contact`, từ chối với `phone_required` nếu thiếu hoặc sai định dạng (ép ở server, không chỉ ở UI), rồi sao chụp vào `bookings/{id}/private/contact` / `registrations.phone`.
- Function xoá tài liệu snapshot `bookings/{id}/private/contact` ngay khi `declined`/`expired`/`cancelled`, và 30 ngày sau `completed` (câu hỏi mở 4).
- **Số của nhiếp ảnh gia không bao giờ nằm trong tài liệu đọc được công khai.** Ứng dụng nhận đường dẫn gọi qua hàm callable `getContactLink({bookingId | registrationId, channel})`: Function kiểm tra điều kiện "mở khoá liên hệ" (mục 3b.1) rồi trả đúng một URL (`tel:`, `https://zalo.me/…`, `https://wa.me/…`); chưa đủ điều kiện thì trả lỗi `contact_locked`. Client không lưu số.
- Rules: `users/{uid}/private/contact` và `photographers/{uid}/private/contact` chỉ chủ đọc/ghi; `photographers/{uid}.contactChannels` chỉ chủ ghi; `bookings/{id}/private/contact` chỉ ghi qua Function, khách đọc luôn được, thợ đọc chỉ khi mở khoá liên hệ; client không tạo được `chats` kind `booking`.

### 3b.3 Định dạng và chuẩn hoá

- Bỏ khoảng trắng, dấu chấm, gạch ngang. Số Việt Nam hợp lệ: `^(?:\+84|0)(3|5|7|8|9)\d{8}$`; chuẩn hoá về `+84` + 9 chữ số. Số WhatsApp riêng nhận `^\+\d{8,15}$`.
- `PhoneField`: tiền tố `+84` cố định, bàn phím số (`TextInputType.phone`), dán được, tự định dạng `903 123 456`, lỗi cụ thể dưới ô ("Số cần 10 chữ số, bắt đầu bằng 0").

### 3b.4 Mở ứng dụng ngoài

Dùng `url_launcher` để mở URL do `getContactLink` trả về (mục 3b.2). Mọi liên kết là `https`/`tel` nên không cần khai báo scheme riêng của Zalo/WhatsApp.

| Kênh | URL | Ghi chú |
|------|-----|---------|
| Gọi điện | `tel:+84903123456` | Ẩn nếu `canLaunchUrl` sai (máy tính bảng không có điện thoại) |
| Zalo | `https://zalo.me/84903123456` | Mở app Zalo nếu có, không thì trang web; kiểm tra định dạng số trên máy thật |
| WhatsApp | `https://wa.me/84903123456` (không có `+`) | Tương tự |

- Android 11+: thêm `<queries>` cho `tel` và `https` `VIEW` vào `AndroidManifest.xml`.
- Giao diện không hiển thị số điện thoại; số chỉ đi vào ứng dụng ngoài (quay số, Zalo, WhatsApp), giảm bị thu thập hàng loạt.
- Nhãn "Zalo", "WhatsApp" chỉ là chữ. Dùng logo chính thức từ bộ nhận diện của hãng khi có giấy phép; không tự vẽ lại.
### 3b.6 Biểu tượng Zalo và WhatsApp

- Dùng **đúng biểu tượng của hãng**, không tự vẽ lại. Bản dev dùng glyph đơn sắc từ bộ Simple Icons (CC0) đặt ở `app_flutter/assets/social/zalo.svg`, `whatsapp.svg` (kèm `SIMPLE-ICONS-LICENSE-CC0.md`); khai báo sẵn vì `pubspec.yaml` đã liệt kê cả thư mục `assets/social/`. Hiển thị bằng `flutter_svg` (`SvgPicture.asset(…, colorFilter: ColorFilter.mode(color, BlendMode.srcIn))`).
- **Trước khi phát hành**: thay bằng tài nguyên chính thức từ trang thương hiệu của Zalo và WhatsApp và làm theo hướng dẫn sử dụng (khoảng trống quanh logo, không đổi tỉ lệ). Biểu tượng chỉ là dấu hiệu chức năng "Mở Zalo" / "Mở WhatsApp", không ngụ ý hai hãng bảo trợ ứng dụng. Cần xác nhận pháp lý (câu hỏi mở 15).
- **Màu**: glyph đơn sắc theo màu chữ chính (`onSurface`) trong vòng tròn nền `surfaceMuted`, để đạt tương phản ≥ 3:1 ở cả hai theme. Không dùng xanh lá WhatsApp hoặc xanh Zalo làm nền vì chữ/biểu tượng trắng trên xanh lá WhatsApp chỉ đạt khoảng 2:1.
- Mỗi biểu tượng luôn kèm nhãn chữ bên dưới và `Semantics(label: 'Zalo')`/`'WhatsApp'`, vì không phải ai cũng nhận ra biểu tượng.

### 3b.5 Nút liên hệ gọn (`ContactDial`)

Các kênh liên hệ **không bày sẵn**. Mặc định chỉ có một nút nhỏ (biểu tượng điện thoại 48dp, hoặc nút "Liên hệ" thấp 38dp khi nằm trong hàng nút). Các lựa chọn chỉ xuất hiện, kèm animation, lúc người dùng bấm nút đó.

| Hành vi | Quy tắc |
|---------|---------|
| Bung | Bấm nút → **một khay** (nền surface, radius 28, bóng) trồi lên phía trên nút, căn phải theo nút, chứa **tối đa ba biểu tượng tròn 44dp** xếp ngang: Gọi, Zalo, WhatsApp, mỗi biểu tượng có nhãn chữ 10,5 bên dưới. Khay dịch 10dp + phóng 0,92 → 1, mờ → rõ, 240ms, đường cong ra có nảy nhẹ; ba biểu tượng vào so le 40ms từ phải sang. Nút đổi viền và biểu tượng sang primary khi đang mở. |
| Đóng | Bấm ra ngoài, bấm lại nút, nút Back hệ thống, hoặc chọn một lựa chọn. Đóng nhanh hơn mở (140ms, không so le). Animation ngắt được: bấm khi đang chạy thì đảo chiều ngay. |
| Mở khoá | **Trước khi đặt** (`ContactAccess.locked`): nút chỉ là biểu tượng chat "Nhắn tin hỏi trước", bấm mở thẳng chat `inquiry`, không bung. **Sau khi đặt** (`unlocked`): bung khay các kênh ngoài mà nhiếp ảnh gia đã bật (Gọi, Zalo, WhatsApp). "Nhắn tin trong app" **không** nằm trong khay vì đã có nút "Nhắn tin" riêng cạnh nút Liên hệ. |
| Một kênh | Nếu chỉ còn một kênh khả dụng (ví dụ chỉ nhắn tin trong app) thì bấm nút mở thẳng kênh đó, không bung. |
| Vị trí | Neo vào nút bằng `OverlayPortal` + `CompositedTransformFollower`; mở lên trên, đổi hướng xuống nếu thiếu chỗ; không che nút chính ("Đặt lịch") và không làm đổi layout. |
| Giảm chuyển động | Khi `MediaQuery.disableAnimations` hoặc hệ thống bật giảm chuyển động: hiện/ẩn tức thì, không dịch và không phóng. |
| Truy cập | Nút là `Semantics(button, label: 'Liên hệ', expanded)`. Khi mở, tiêu điểm chuyển vào lựa chọn đầu, Tab/mũi tên đi theo thứ tự hiển thị, Esc đóng và trả tiêu điểm về nút. Mỗi lựa chọn có nhãn chữ nên không dựa vào biểu tượng. Vùng chạm ≥ 44dp, cách nhau 8dp. |
| Phản hồi | Chạm nhẹ (`HapticFeedback.selectionClick`) khi mở; không có hiệu ứng chuyển động nào khác khi nút ở trạng thái nghỉ. |

- Ghi sự kiện phân tích `contact_tapped{channel, source: S03.01|S05.02|S11.02}`; không ghi số.

## 3c. Vị trí và gợi ý "gần bạn"

### 3c.1 Hành vi

- Khám phá hỏi quyền **đúng lúc người dùng muốn**: thẻ "Sự kiện gần bạn" (S02.03) có nút "Cho phép" và "Để sau". Chỉ bấm "Cho phép" mới gọi hộp thoại quyền của hệ điều hành. Không hỏi lúc mở app.
- Đã cho phép (S02.04): lấy vị trí **gần đúng** (Android `ACCESS_COARSE_LOCATION`, iOS `NSLocationWhenInUseUsageDescription`, `LocationAccuracy.low`), sắp xếp sự kiện theo khoảng cách rồi `startAt`, mỗi thẻ có khoảng cách làm tròn 0,1 km. Chip bán kính 10/25/50 km (mặc định 25), chip "Tuần này", "Cuối tuần", "Không thu phí".
- Chọn "Để sau", từ chối, từ chối vĩnh viễn, hoặc dịch vụ vị trí tắt: thẻ thu thành chip "Chọn khu vực", mở S02.05 để chọn quận/thành phố thủ công. Từ chối vĩnh viễn có thêm nút "Mở Cài đặt để bật vị trí" (`Geolocator.openAppSettings`).
- Khu vực chọn thủ công dùng thay vị trí và cũng áp cho S02.06 (Tìm thợ ảnh) và sắp xếp "Gần tôi" ở S11.01.

### 3c.2 Quyền riêng tư và kỹ thuật

- Toạ độ chính xác **ở lại trên máy**; không ghi lên Firestore. Truy vấn dùng tiền tố geohash cùng 8 ô lân cận; độ dài tiền tố chọn theo bán kính (5 ký tự cho ≤ 4 km, 4 ký tự cho ≤ 17 km, 3 ký tự cho ≤ 140 km) để chín ô luôn phủ hết bán kính trên chỉ mục `events (location.geohash, startAt)`, rồi lọc và sắp theo khoảng cách (haversine) ở client.
- Khu vực chọn thủ công lưu `SharedPreferences` (`area`: tên + geohash 5), không lưu server trừ khi người dùng tự điền "Thành phố" trong hồ sơ.
- Vị trí cũ hơn 30 phút thì làm mới khi vào màn, dùng bản cũ trong lúc chờ; quá 8 giây không có vị trí thì chuyển sang khu vực đã lưu hoặc S02.05.
- Sự kiện không có `geo` bị loại khỏi mục "gần bạn" nhưng vẫn ở "Xem tất cả".
- Lời giải thích quyền (tiếng Việt): "Chúng tôi dùng vị trí gần đúng của bạn để gợi ý sự kiện quanh đây. Vị trí không được lưu lên máy chủ."
- Không phụ thuộc bản đồ; khoảng cách luôn có chữ để đọc được bằng trình đọc màn hình.

Gói: `geolocator` (đã có trong kế hoạch spec gốc) và bộ tính geohash nhỏ tự viết (hoặc `geoflutterfire_plus`). `LocationRepository` có bản giả để test.

## 3d. Dấu tích xanh và huy hiệu

### 3d.1 Dấu tích xanh (Verified)

> **Đổi 2026-10-06**: dấu tích nghĩa là **đã xác minh danh tính và được staff duyệt để nhận đơn** (có phí); bỏ điều kiện ≥ 3 buổi. Xem [`2026-10-06-identity-verification-design.md`](2026-10-06-identity-verification-design.md).

- Thay nhãn chữ "Verified" bằng **một dấu tích xanh nhỏ** (vòng tròn 14dp, dấu ✓ trắng, nền xanh `ctaStart` `3D63FF`) đặt ngay sau tên và nâng cao hơn tên một chút (khoảng 3dp, kiểu chỉ số trên). Không có chữ, không có viền; widget `VerifiedMark`.
- Nghĩa vẫn là `photographers.verified` do admin duyệt (spec gốc). Dấu tích **không** thay cho huy hiệu và không có cấp độ.
- Truy cập: `Semantics(label: 'Đã xác minh')`, tooltip khi nhấn giữ. Xuất hiện cạnh tên nhiếp ảnh gia ở S02.02, S03.01, S02.06, S11.02, S12.03 và danh sách người theo dõi. Không hiện cho khách.
- Màu xanh này chỉ dành cho dấu tích; huy hiệu dùng màu khác (mục 3d.2) để không bị nhầm.

### 3d.2 Huy hiệu (badges)

Huy hiệu ghi nhận người dùng (cả khách và nhiếp ảnh gia) và đến từ hai nguồn:

| Nguồn | Ý nghĩa | Ví dụ (danh mục khởi đầu) |
|-------|---------|---------------------------|
| `review` | Suy ra từ đánh giá | "Được đánh giá cao" (thợ ảnh: `tomatoPct ≥ 95` và `reviewCount ≥ 20`, lúc đạt ghi "{pct}% cà chua từ {n} đánh giá"; đổi 2026-10-06, làm trong #130: chỉ số `rating` của `BADGE_METRICS` thành `tomatoPct`), "Khen nhiều về đúng giờ" (≥ 5 đánh giá nhắc từ khoá "đúng giờ"), "Nhận xét chi tiết" (khách: ≥ 5 nhận xét ≥ 50 ký tự) |
| `system` | Hệ thống trao theo hoạt động | "Thành viên mới" (30 ngày đầu), "Hồ sơ đầy đủ" (≥ 6 ảnh và ≥ 1 gói), "Phản hồi nhanh" (trung vị ≤ 60 phút trong 10 yêu cầu gần nhất), "10 / 50 / 100 buổi chụp", "Chủ sự kiện" (≥ 1 sự kiện hoàn thành), "Khách thân thiết" (≥ 3 buổi hoàn thành), "Người chia sẻ" (≥ 5 bài "Buổi chụp thật") |

Dữ liệu:

```
badges/{badgeId}                         # danh mục, chỉ admin ghi
  name, description, icon, order
  source: "review" | "system"
  audience: "photographer" | "customer" | "both"
  rule: {metric, op, threshold, minSample?}

users/{uid}/badges/{badgeId}             # đã đạt; chỉ Functions ghi; mọi người đã đăng nhập đọc
  awardedAt, snapshot?                   # ví dụ giá trị đạt được

users/{uid}/private/badgeProgress        # chỉ chủ đọc; Functions ghi
  {badgeId: {current, target}}           # hiển thị tiến độ ở S03.02 của chính mình
```

- Trao qua Functions: `onReviewWrite`, `onBookingComplete`, `onEventComplete`, `onPostWrite`, và cron đêm `reconcileBadges` (tính lại huy hiệu dựa trên chỉ số, ví dụ điểm tụt dưới ngưỡng thì gỡ). Client không tự ghi.
- Chống thổi phồng: mỗi huy hiệu từ đánh giá có `minSample`; đánh giá chỉ tính từ booking `completed`.
- Hiển thị: tối đa 3 huy hiệu trên thẻ và hàng tên (ưu tiên theo `order`); hồ sơ (S03.01, S09.01) hiện một hàng chip + "Xem tất cả" → S03.02. S03.02 chia nhóm "Từ đánh giá" và "Từ hệ thống"; của chính mình hiện cả huy hiệu chưa đạt (mờ) kèm thanh tiến độ "2 / 3 buổi", của người khác chỉ hiện huy hiệu đã đạt.
- Phân biệt với tích xanh: tích xanh là **một dấu nhỏ cạnh tên**; huy hiệu là **chip có biểu tượng + tên** (hoặc ô lớn trong S03.02), nền kính và biểu tượng tô `CtaSurface`.
- Widget: `VerifiedMark`, `BadgeChip`, `BadgeTile`.

### 3d.3 Chấm số trên thanh tab

Thanh tab dưới dùng `TabBadge` (bong bóng đỏ, chữ trắng, "9+" từ mười trở lên, ẩn khi 0), cho phép **bất kỳ tab nào** có chấm số; hai tab dùng ngay:

| Tab | Ý nghĩa số | Khi nào xoá |
|-----|-----------|-------------|
| Công việc (nhiếp ảnh gia) | Số yêu cầu đang chờ nhận | Khi không còn yêu cầu chờ (không xoá khi chỉ mở tab) |
| **Khám phá** | Số sự kiện mới trong khu vực của bạn kể từ lần mở Khám phá gần nhất (nếu chưa có vị trí/khu vực thì tính toàn bộ sự kiện mới) | Khi mở tab Khám phá; đếm lại từ 0 |
| **Hồ sơ** | Số thông báo chưa đọc (`users/{uid}/private/inbox.unreadCount`, mục 3h); thay chuông ở đầu trang (quyết định 2026-10-05) | Khi thông báo được đọc (không xoá khi chỉ mở tab) |

- Số lấy từ `tabBadgesProvider` (`Map<AppTab, int>`), mỗi feature ghi đè khi có dữ liệu; **đã có trong code** (`TabBadge`, `tabBadgesProvider`, `TabShell`, test `tab_badge_test.dart`), giá trị mặc định rỗng nên chưa có chấm nào hiện.
- Trình đọc màn hình đọc "Khám phá, 3 mục mới" (`Semantics.value`). Chấm không phụ thuộc màu: luôn có số.
- Mốc "lần mở gần nhất" lưu `SharedPreferences` (`exploreSeenAt`); đếm bằng truy vấn `events` có `createdAt > exploreSeenAt` trong geohash của khu vực, tối đa 10 (đủ để hiển thị "9+").

## 3e. Kỹ năng nhiếp ảnh gia và dịch vụ gợi ý

### 3e.1 Nguyên tắc

- **Dữ liệu có cấu trúc, không gõ tự do.** Nhiếp ảnh gia chọn từ danh mục chuẩn (id ổn định, nhãn tiếng Việt) để thuật toán so khớp được và đổi nhãn không làm hỏng dữ liệu.
- **Thuật toán nằm ngoài ứng dụng.** Ứng dụng chỉ biết một giao diện (`RecommendationRepository`); mọi cách xếp hạng nằm trong dịch vụ riêng `services/recommender`, nâng cấp hoặc thay mới mà không phát hành lại ứng dụng.
- **Giải thích được.** Mỗi gợi ý trả kèm lý do ngắn bằng tiếng Việt ("Chuyên sâu chân dung · 1,2 km · rảnh T7"), hiển thị ở S02.01, S02.06.
- **Luôn có đường lui.** Dịch vụ lỗi hoặc chậm thì ứng dụng tự xếp theo điểm đánh giá (`smoothedScore`, spec 2026-10-06) và khoảng cách.

### 3e.2 Thu thập kỹ năng (S08.02–S08.04)

| Nhóm | Nội dung | Giới hạn |
|------|----------|----------|
| Thể loại chụp (`specialties`) | Chân dung, Cưới, Cặp đôi, Gia đình, Kỷ yếu, Sự kiện, Sản phẩm, Du lịch, Thời trang, Ẩm thực, Bất động sản, Em bé… kèm **mức độ** 1 Cơ bản · 2 Thành thạo · 3 Chuyên sâu | Tối đa 6 thể loại; tối đa 3 thể loại mức 3; mức 3 cần ≥ 1 ảnh minh chứng |
| Phong cách (`styles`) | Ánh sáng tự nhiên, Film, Tối giản, Editorial, Tư liệu… | Tối đa 4 |
| Kỹ năng thêm (`extras`) | Hậu kỳ, Chỉ đạo tạo dáng, Quay video, Flycam, Studio, Chụp trẻ em, Thú cưng, Thiếu sáng, Ngoài trời | Tối đa 8 |
| Ngôn ngữ (`languages`) | vi, en, zh, ko, ja | Phải có ít nhất 1 |
| Khách phù hợp (`audiences`) | Cặp đôi, Gia đình có bé nhỏ, Doanh nghiệp, Khách nước ngoài, Người ngại ống kính | Tối đa 4 |
| Kinh nghiệm | Số năm (0–50) | Một số |
| Minh chứng (`evidencePostIds`) | 1–3 bài đăng của chính họ cho mỗi thể loại | Chỉ chọn trong bài đã đăng |

- **Độ khớp hồ sơ** (`skills.completeness`, 0–100): 25 điểm thể loại (≥ 1) + 20 mức độ đã đặt cho mọi thể loại + 20 minh chứng cho mọi thể loại mức 3 + 10 phong cách + 10 ngôn ngữ + 10 khách phù hợp + 5 kỹ năng thêm. Do Function `onPhotographerWrite` tính (app không tính), lưu cùng `completenessNext` (mã bước còn thiếu đầu tiên: `specialties | levels | evidence | styles | languages | audiences | extras`, `null` khi đủ 100) và `completenessNextAfter` (điểm sau khi làm bước đó); chỉ để nhắc nhiếp ảnh gia; không hiện cho khách.
- Danh mục lấy từ `taxonomy/skills` (Firestore, bản sao Remote Config), thêm kỹ năng mới không cần phát hành lại ứng dụng. Mỗi mục có `id`, `group`, `labels.vi`, `order`, `active`. Mục bị gỡ (`active: false`) vẫn hiện ở hồ sơ cũ nhưng không chọn mới được. Id chỉ duy nhất **trong một nhóm**: `couple` vừa là thể loại vừa là khách phù hợp, nên mọi tra cứu dùng cặp (`group`, `id`).
- Vào từ bước 3/4 của thiết lập hồ sơ (S08.02) hoặc từ Hồ sơ → "Kỹ năng" (sửa lúc nào cũng được). Lưu mỗi lần đổi bước hoặc thoát; thoát giữa chừng hỏi lưu nháp.

### 3e.3 Dữ liệu

```
photographers/{uid}.skills
  schemaVersion: 1
  specialties: [{id: "portrait", level: 3, years?: 6, evidencePostIds: [postId]}]
  styles: ["natural_light", "film"]
  extras: ["retouch", "posing"]
  languages: ["vi", "en"]
  audiences: ["couple", "shy_subjects"]
  yearsExperience: 6
  completeness: 72            # Function tính
  completenessNext: "audiences"  # Function ghi; null khi đủ 100
  completenessNextAfter: 85   # Function ghi: điểm sau khi làm bước kế tiếp
  evidenceRemovedAt           # Function ghi khi gỡ minh chứng không hợp lệ
  updatedAt

taxonomy/skills/items/{id}
  group: "specialty" | "style" | "extra" | "language" | "audience"
  labels: {vi}, order, active
```

- Công khai (đọc bởi mọi người đã đăng nhập), chỉ chủ ghi `skills` (trừ `completeness`, `completenessNext`, `completenessNextAfter`, `updatedAt`, `evidenceRemovedAt` do Function ghi). Rules hiện kiểm: id nằm trong danh sách cố định của từng nhóm, đúng giới hạn số lượng, mức 3 cần ≥ 1 minh chứng, client không ghi các trường do server sở hữu (`completeness`, `completenessNext`, `completenessNextAfter`, `skills.updatedAt`, `evidenceRemovedAt`).
- Cách kiểm hiện tại: rules so id với danh sách cố định trong `firestore.rules` (sao từ danh mục tích hợp; test `rules_catalogue_sync_test.dart` giữ hai bên trùng nhau, nên thêm mục danh mục cần deploy rules), kiểm giới hạn, mức 3 cần ≥ 1 minh chứng, không cho client đổi `completeness`/`skills.updatedAt`. Việc `evidencePostIds` thuộc bài của chính họ **không** kiểm trong rules (cần một lần đọc cho mỗi bài, vượt giới hạn 10 lần đọc); hiện chỉ sheet S08.04 giới hạn việc chọn trong bài của mình. Function `onPhotographerWrite` kiểm quyền sở hữu minh chứng (gỡ id không phải bài còn sống của chính họ, hạ "Chuyên sâu" không còn minh chứng xuống "Thành thạo", ghi `evidenceRemovedAt`) và tính `completeness`; app không tính điểm (spec `2026-10-02-photographer-write-function-design.md`).
- Function `onPhotographerWrite` (Firestore trigger `photographers/{uid}`, `asia-southeast1`; backend phase 1, Task 10–14) đọc lược đồ bằng `parseSkills` (`packages/domain`), kiểm `evidencePostIds` bằng một lần `getAll`, tính `completeness`/`completenessNext`/`completenessNextAfter`, ghi một lần với precondition `lastUpdateTime`; bỏ qua lần ghi chỉ đổi trường server. Báo dịch vụ gợi ý cập nhật chỉ mục (3e.4) để plan recommender.

### 3e.4 Dịch vụ gợi ý chạy riêng

```
Ứng dụng ──callable `recommend` (Firebase Auth + App Check, giới hạn tần suất)──▶ Cloud Run `recommender-service` (riêng tư, IAM)
                                                                                          │ đọc: photographers, availability, events, stats
                                                                                          └ ghi: recommendation_logs (chỉ tín hiệu, không dữ liệu nghiệp vụ)
```

- Thư mục `services/recommender/` trong repo, build và triển khai độc lập (Cloud Run). Hợp đồng API là tệp **`services/recommender/api/openapi.yaml`** (có phiên bản `/v1`); ứng dụng và Functions sinh kiểu dữ liệu từ đó, nên đổi thuật toán không đổi hợp đồng.
- **Triển khai theo giai đoạn (không cần hệ thống riêng ngay)**: *Giai đoạn 1 (ra mắt)*: logic xếp hạng là gói TypeScript thuần `packages/recommender-core` (không phụ thuộc Firebase), chạy **trong hàm `recommend`** và có `LocalRecommender` dự phòng ở ứng dụng; chưa dựng Cloud Run. *Giai đoạn 2*: bọc cùng gói đó thành dịch vụ Cloud Run khi chạm ngưỡng: ≥ 5.000 nhiếp ảnh gia hoạt động, p95 > 400 ms, cần đặc trưng hoặc mô hình tính ngoại tuyến (nhúng ảnh, học xếp hạng), hoặc có client thứ hai (web, quản trị). Hợp đồng `openapi.yaml` và `RecommendationRepository` **không đổi** giữa hai giai đoạn.
- **Xếp hạng khác ghép cặp**: v1 chỉ *xếp hạng* gợi ý cho khách tự chọn. *Ghép cặp tự động* (nhận yêu cầu của khách, chọn và mời nhiếp ảnh gia phù hợp, xử lý nhiều khách tranh một nhiếp ảnh gia) là sản phẩm khác và cần dịch vụ điều phối riêng. **Đã chốt 2026-10-01**: làm dạng "Chụp ngay" kiểu Uber, xem [`2026-10-01-instant-booking-design.md`](2026-10-01-instant-booking-design.md); module chấm điểm dùng chung với `recommender-core`.
- Ứng dụng **không gọi thẳng** dịch vụ: gọi hàm callable `recommend` (xác thực, App Check, giới hạn tần suất, rút gọn dữ liệu), hàm này gọi dịch vụ bằng danh tính dịch vụ. Dịch vụ không mở công khai.
- **Bộ xếp hạng cắm được**: mỗi thuật toán là một `Scorer` đăng ký tên (`rules-v1`, sau này `ltr-v2`…). Tham số `algorithm` chọn bản; không truyền thì dùng bản mặc định trong cấu hình. Trọng số và ngưỡng nằm trong cấu hình (Remote Config / tài liệu `config/recommender`), đổi không cần phát hành.
- **Thử nghiệm A/B**: `experiment` + hash `userId` chọn bản; mỗi phản hồi trả `algorithm`, `algorithmVersion`, `requestId` để gắn vào nhật ký.
- **Hiệu năng**: mục tiêu p95 < 400 ms; ứng dụng đặt thời hạn 800 ms. Có bộ nhớ đệm theo (bộ lọc, ô geohash, ngày) 60 giây.
- **Dự phòng ở ứng dụng**: `RecommendationRepository` có hai cài đặt, `RemoteRecommendationRepository` (gọi `recommend`) và `LocalRecommender` (xếp theo điểm cà chua/gạch đã làm mượt và khoảng cách, dùng khi lỗi, quá hạn, offline và trong test). Giao diện không đổi khi nâng cấp.
- **Chỉ mục**: v1 đọc thẳng Firestore có đệm; khi số nhiếp ảnh gia lớn thì dựng chỉ mục riêng (bảng đặc trưng) mà không đổi API.

### 3e.5 API tóm tắt

| Phương thức | Việc |
|-------------|------|
| `POST /v1/recommend/photographers` | Xếp hạng nhiếp ảnh gia theo ngữ cảnh: `specialty`, `date`, `geohash6`, `budgetMax`, `limit`, `cursor`, `excludeIds` |
| `GET /v1/recommend/photographers/{id}/similar` | Thợ ảnh tương tự (S03.01) |
| `POST /v1/feedback` | Nhận lô tín hiệu `impression`, `click`, `inquiry`, `booking` kèm `requestId` |
| `GET /v1/health` | Kiểm tra sống, trả phiên bản thuật toán đang chạy |

Phản hồi: `requestId`, `algorithm`, `algorithmVersion`, `items[{photographerId, rank, score, reasons[{code, text}]}]`, `nextCursor`. Đặc tả đầy đủ ở `openapi.yaml`. Vị trí gửi lên chỉ là **geohash độ dài 6** (ô ≈ 1,2 km), không phải toạ độ.

### 3e.6 Thuật toán v1 (`rules-v1`, giải thích được)

`score = 0,30·skill + 0,12·style + 0,15·geo + 0,15·availability + 0,12·quality + 0,06·price + 0,05·response + 0,05·fresh`, mỗi thành phần chuẩn hoá về [0, 1].

| Thành phần | Cách tính |
|------------|-----------|
| `skill` | Với thể loại truy vấn: trọng số mức 0,4 / 0,7 / 1,0; nhân 0,85 nếu thể loại mức 3 thiếu minh chứng. Cộng tối đa 0,15 theo trùng `audiences` và `extras` liên quan. Không có thể loại → trung bình thể loại mạnh nhất. |
| `style` | Jaccard giữa phong cách của khách (từ tín hiệu, mục 3e.7) và `styles`; không có tín hiệu → 0,5 trung tính. |
| `geo` | `exp(−d / 8 km)`; trong `serviceArea` thì ≥ 0,7. Khoảng cách tính từ tâm ô geohash. |
| `availability` | Rảnh đúng ngày = 1; chờ = 0,5; kín/nghỉ = 0 (loại khỏi kết quả nếu khách đã chọn ngày). Không chọn ngày: theo `nextFreeDate` trong 7 ngày. |
| `quality` | `smoothedScore = (v·score + m·C)/(v + m)` với `v = reviewCount`, `m = 10`, `C = 0,6` (điểm cà chua/gạch −1…+1, spec 2026-10-06); cộng nhẹ theo `log(số buổi hoàn thành)`, kẹp 0…1. |
| `price` | 1 nếu `startingPrice ≤ budgetMax`, giảm tuyến tính tới 0 ở 1,5 × ngân sách; thiếu dữ liệu → 0,5. |
| `response` | 1 nếu thời gian phản hồi trung vị ≤ 60 phút, giảm dần tới 0 ở 24 giờ. |
| `fresh` | Tăng tối đa 0,05 trong 30 ngày đầu của hồ sơ đủ thông tin (cho nhiếp ảnh gia mới có cơ hội, tránh vòng lặp "người nổi tiếng thắng"). |

- **Đa dạng**: sau khi chấm, chọn lại bằng MMR (λ = 0,8) theo thể loại mạnh nhất và khu vực để top 10 không đồng nhất.
- **Lý do**: mỗi thành phần cao nhất (tối đa 3) sinh một mã lý do (`skill_match`, `near`, `free_on_date`, `top_rated`, `fast_reply`, `new_talent`) và câu tiếng Việt.
- **Không dùng** huy hiệu hay tích xanh làm điểm trong v1 (tránh tự củng cố); xem xét ở bản sau.

### 3e.7 Tín hiệu và nhật ký

- Ứng dụng gửi lô tín hiệu qua hàm `recommendFeedback`: `impression` (thẻ hiện ≥ 50% trong ≥ 1 giây), `click` (mở S03.01), `inquiry` (mở S05.04 hoặc gửi tin nhắn), `booking` (cọc thành công). Mỗi tín hiệu mang `requestId`, `photographerId`, `rank`, `algorithmVersion`.
- Chỉ lưu mã người dùng đã băm, không lưu SĐT, vị trí chính xác hay nội dung tin nhắn. Giữ nhật ký 180 ngày.
- Sở thích rõ ràng của khách (chọn "Bạn cần chụp gì?") là câu hỏi mở số 12; v1 dùng tín hiệu ngầm (thể loại đã xem, đã lưu, đã tìm). "Theo dõi" là tín hiệu đẩy bài mới (trong vòng 7 ngày) của thợ ảnh lên đầu bảng tin trang chủ (S19 #143).

### 3e.8 Đánh giá và nâng cấp

| Việc | Cách làm |
|------|----------|
| Đo | Offline: NDCG@10, tỉ lệ nhiếp ảnh gia xuất hiện (độ phủ). Online: tỉ lệ bấm, tỉ lệ liên hệ, tỉ lệ đặt lịch trên lượt xem. |
| Nâng bản | Triển khai `Scorer` mới cạnh bản cũ, chạy **shadow** (tính nhưng không hiển thị, so sánh kết quả), rồi A/B 10% → 50% → 100%. Quay về bản cũ bằng cấu hình. |
| Hướng v2 | Nhúng ảnh portfolio, học xếp hạng từ nhật ký (`ltr-v2`), lọc cộng tác theo hành vi, gợi ý sự kiện (cùng API). |
| Công bằng | Giám sát độ phủ theo thể loại/khu vực; cảnh báo nếu top 10 bị chiếm bởi một nhóm nhỏ. |

### 3e.9 Điểm gắn trong ứng dụng

| Màn | Dùng gợi ý |
|-----|-----------|
| S02.01 | Thứ tự "Dành cho bạn", "Rảnh tuần này" |
| S03.01 | Mục "Thợ ảnh tương tự" |
| S02.06 | Sắp xếp mặc định "Phù hợp nhất" (cùng "Gần tôi", "Giá", "Đánh giá"); chip lý do trên thẻ |
| S02.04 | Giai đoạn sau: gợi ý sự kiện cùng API |

> **2026-10-07 (Quyết định 1, #132)**: Giữ `LocalRecommender` cho giai đoạn 1 ra mắt. Chưa dựng Cloud Run recommender riêng hay callable `recommend`. Chuyển sang dịch vụ độc lập chỉ khi đạt một trong các ngưỡng: ≥ 5.000 nhiếp ảnh gia hoạt động; p95 > 400 ms; cần mô hình/đặc trưng ngoại tuyến; hoặc có client web/thứ hai. Chi tiết xem `services/recommender/README.md`.

## 3g. Tiền treo (escrow) và chi trả

> **Đổi 2026-10-06**: khách trả 100% (không còn cọc 30%); tiền do tổ chức trung gian thanh toán có phép giữ (mô hình A1); VietQR + ví; chi tự động mỗi ngày; thuế khấu trừ; doanh thu nền tảng tách luồng. Xem [`2026-10-06-payments-payouts-design.md`](2026-10-06-payments-payouts-design.md); các mục dưới giữ cho nguyên tắc sổ cái và khiếu nại.

Thay thế phần "cọc chuyển thẳng tới tài khoản nền tảng và trả hàng tuần" ở mục 8 của spec gốc.

### 3g.1 Nguyên tắc (đã chốt)

- Mọi khoản khách trả qua ứng dụng (tiền cọc booking, tiền vé sự kiện) vào **tài khoản của nền tảng** và ở trạng thái **treo (`held`)**. Nhiếp ảnh gia hoặc chủ sự kiện **chỉ nhận tiền sau khi buổi chụp / sự kiện hoàn thành** (`completed`). Nhờ đó hoàn tiền chỉ là trả lại số đang treo, không phải đòi lại từ nhiếp ảnh gia.
- Phần còn lại sau cọc (70%) khách trả tại buổi chụp, không đi qua nền tảng.
- Mỗi khoản thanh toán có `escrowStatus`:

```
held ──(booking/sự kiện completed + hết cửa sổ khiếu nại)──▶ released ──(đưa vào lô chi trả, chuyển khoản xong)──▶ paid_out
 │ ├──(hoàn một phần)──▶ partially_refunded            released: số dư chờ chi trả của người nhận
 │ └──(hoàn toàn bộ)───▶ refunded
 └──(khách khiếu nại)──▶ disputed ──(admin xử lý)──▶ released | refunded | partially_refunded
```

### 3g.2 Khi nào thả tiền (theo 2 mốc, #152)

Khách trả 100% trước, tiền được chia thành hai mốc (`PaymentMilestone` tại `payments/{id}/milestones` và `bookings/{id}/milestones` theo tỷ lệ 50/50, quyết định Decision 7):

| Khoản / Mốc | Điều kiện thả (`held → released`) | Người nhận |
|-------|-----------------------------------|------------|
| Mốc 1: Buổi chụp (`shoot`, 50%) | `Booking.status = shot` (thợ/studio xác nhận chụp xong) + 24 giờ không có khiếu nại | Nhiếp ảnh gia / Studio |
| Mốc 2: Bàn giao (`delivery`, 50%) | `Booking.status = approved` (khách duyệt hoặc tự động duyệt sau 72h) + 48 giờ kiểm tra không có báo vấn đề (`completed`) | Nhiếp ảnh gia / Studio |
| Phần không hoàn khi huỷ muộn | Sau thời điểm `start` của buổi lẽ ra diễn ra + cửa sổ khiếu nại | Nhiếp ảnh gia (bồi thường huỷ muộn) |
| Vé sự kiện (host nhiếp ảnh gia) | `Event.status = completed` (sau `endAt`), chỉ vé còn hiệu lực; hết cửa sổ khiếu nại | Nhiếp ảnh gia host |
| Vé sự kiện (host `platform`) | Sau `completed` | Giữ ở nền tảng (doanh thu), không chi trả |

Khách khiếu nại trong cửa sổ khiếu nại → khoản/mốc thành `disputed`, khoản chi trả liên quan `on_hold` cho tới khi `admin` xử lý.

### 3g.3 Hoàn tiền

- Hoàn tiền **chỉ lấy từ số đang treo**, theo chính sách đã chốt: booking huỷ ≥ 48 giờ hoàn 100%, 24–48 giờ hoàn 50%, < 24 giờ không hoàn; nhiếp ảnh gia huỷ, từ chối hoặc hết hạn nhận → hoàn 100%; vé sự kiện huỷ ≥ 48 giờ hoàn 100%, sau đó không hoàn; chủ huỷ sự kiện hoàn 100%.
- Hoàn qua cổng gốc (MoMo/VNPay) về đúng phương thức khách đã trả; cổng không hỗ trợ hoàn tự động → đánh dấu `manual` và tạo việc cho `admin`.
- Sau khi tiền đã `released`/`paid_out` mà phát sinh hoàn (khiếu nại muộn): trừ vào lần chi trả kế tiếp (bút toán `adjustment`), không đòi trực tiếp.

### 3g.4 Chi trả cho nhiếp ảnh gia

- Nhiếp ảnh gia khai **tài khoản nhận tiền** (ngân hàng) ở S06.06 trước khi nhận được tiền; thiếu thì khoản vẫn tích luỹ ở `released` và ứng dụng nhắc thêm tài khoản.
- ~~Giai đoạn đầu `admin` duyệt từng lô và chuyển khoản thủ công (xuất tệp đối soát).~~ Đã thay (#134): chi tự động mỗi ngày (gạch dưới), staff chỉ duyệt lần chi đầu vào mỗi tài khoản nhận tiền; chuyển khoản thật qua API chi hộ của trung gian thanh toán khi có nhà cung cấp. Mỗi lô `Payout` gồm nhiều khoản `released`, trạng thái `needs_approval`/`pending → processing → paid` (hoặc `failed`, `on_hold`).
- v1 không thu hoa hồng, nhưng sổ cái có sẵn bút toán `fee` để bật sau.
- Chi trả chạy mỗi ngày bằng job `createPayouts` (10:00 giờ Việt Nam) với cổng giả cho tới khi có nhà cung cấp ngân hàng; nhân viên duyệt lần chi đầu bằng CLI `npm run payouts -- approve` cho tới khi có S23; ứng dụng chỉ đọc kết quả ở S06.05. Thuế khấu trừ và hoa hồng tính theo từng khoản (spec thanh toán §6 và §7).

### 3g.5 Sổ cái (ledger)

Mọi biến động tiền là một **bút toán bất biến** (append‑only) trong `ledger_entries`: `deposit_received`, `ticket_received`, `refund_issued`, `escrow_released`, `payout_paid`, `tax_withheld`, `platform_fee`, `fee_charged`, `adjustment`. Số dư treo của một khoản = tổng bút toán; không sửa/xoá bút toán, chỉ thêm bút toán đảo. Đối soát hằng ngày: tổng `*_received` − `refund_issued` phải khớp báo cáo của cổng. Dữ liệu và bảng ở [data-model](data-model/).

### 3g.6 Hiển thị trong ứng dụng

- Khách: S04.03 có một dòng chữ phụ "Tiền được giữ tới khi bạn nhận ảnh, chuyển cho thợ theo 2 mốc. Huỷ trước 48 giờ hoàn 100% số đã trả."; `EscrowNotice` "Đã thanh toán {số tiền}, tiền được giữ an toàn" ở S05.02 (vé: "Tiền vé được giữ an toàn trên ứng dụng cho tới khi sự kiện kết thúc.") ở S11.03, S11.04.
- Nhiếp ảnh gia: S05.02 ghi rõ "Cọc {số tiền} đang được giữ, chuyển cho bạn sau khi hoàn thành"; S06.01 ô số liệu "Đang giữ"; **S06.05 Thu nhập** (đang giữ, chờ chi trả, đã nhận, lịch sử, từng khoản) và **S06.06 Tài khoản nhận tiền**.
- Staff `admin`: màn duyệt lô chi trả và khiếu nại nằm ở bảng điều khiển quản trị (ngoài phạm vi ứng dụng khách; câu hỏi mở 18).

### 3g.7 Pháp lý

Việc nền tảng nhận và giữ tiền hộ bên thứ ba có thể thuộc **dịch vụ trung gian thanh toán** cần giấy phép của Ngân hàng Nhà nước, hoặc phải đi qua cổng/ngân hàng cung cấp dịch vụ ký quỹ hợp pháp. Cần tham vấn pháp lý trước khi ra mắt (câu hỏi mở 19).

## 3h. Thông báo (S17)

Hộp thư thông báo trong app (S17.01), cài đặt thông báo (S17.02) và sheet xin quyền (S17.03). Push dùng FCM; token lưu ở `devices/{uid}_{installId}` theo kế hoạch [`2026-10-01-instant-i4-photographer-app.md`](../plans/2026-10-01-instant-i4-photographer-app.md). Mock: mục "Thông báo" trong `docs/design/ui-mock.html`.

### 3h.1 Hành vi

- **Điểm vào** (đổi 2026-10-05): **không có chuông ở đầu trang**. Số chưa đọc hiện bằng `TabBadge` trên tab **Hồ sơ** (mục 3d.3), giống chấm số của tab Khám phá; S09.01 có dòng "Thông báo" ngay dưới tên (số chưa đọc + thông báo mới nhất) mở S17.01; push mở thẳng màn đích. Cài đặt (S09.02) → "Thông báo" → S17.02; biểu tượng bánh răng ở S17.01 → S17.02. `NotificationBell` gỡ khỏi S02.01, S02.03, S02.04, S06.01.
- **Chấm số**: đọc từ `users/{uid}/private/inbox.unreadCount` (tài liệu riêng của chủ, không nằm trên `users/{uid}` công khai, 2026-10-06), "9+" từ mười trở lên, ẩn khi 0. Trình đọc màn hình đọc "3 thông báo chưa đọc", không đọc số trần.
- **Danh sách (S17.01)**: chia mục Hôm nay / 7 ngày qua / Trước đó; lọc bằng `SegmentedTabs` (khách: Tất cả · Đặt lịch · Sự kiện · Hệ thống; NAG: Tất cả · Công việc · Sự kiện · Hệ thống). Mỗi dòng lưu trường `tab` (`activity` · `events` · `system`) do server gán theo `type`, và bộ lọc truy vấn theo `tab`, **không** theo `type`: một `shoot_reminder` là "Đặt lịch" với khách nhưng "Công việc" với NAG, nên `activity` là một mục với nhãn đổi theo vai trò (2026-10-06). Mỗi dòng: biểu tượng loại trong vòng tròn tô nhạt, tiêu đề đậm, nội dung tối đa 2 dòng, thời gian tương đối ("5 phút"), chưa đọc = chấm tím bên trái **và** nhãn ngữ nghĩa "Chưa đọc" (không chỉ dựa vào màu), thumbnail 40dp tuỳ chọn (booking, sự kiện).
- **Gom nhóm**: các thông báo cùng `groupKey` gộp thành một dòng, ví dụ "3 nhiếp ảnh gia đã báo giá cho việc 'Chụp kỷ yếu'" → mở S15.03. Phía server cập nhật dòng gộp (tăng `actorIds`, đẩy `createdAt`, xoá `readAt`) thay vì tạo dòng mới. Nội dung dòng gộp nêu tên 2 người gửi mới nhất kèm "N người khác" (ví dụ "Minh Trí, Lan Chi và 1 người khác. Xem và so sánh báo giá."); avatar chồng tối đa 3 người; một dòng đã đọc thì dòng kế tiếp bắt đầu lại từ 1 người. Dòng gộp nhớ 20 mã sự kiện gần nhất (`recentEventIds`, mới nhất trước): một sự kiện đã có trong dòng chưa đọc là bản trùng, không đếm lại (ví dụ báo giá của p1, p2 rồi p1 sửa giá: đếm 2 thợ); dòng đã đọc bắt đầu lại với danh sách mới.
- **Chạm** = đánh dấu đã đọc + đi tới `target` (deep link). **Nhấn giữ** mở menu "Đánh dấu đã đọc / Tắt loại thông báo này" (không có thao tác chỉ vuốt). Hành động đầu trang: "Đánh dấu tất cả đã đọc".
- **Phân trang**: 30 mục mỗi trang, skeleton khi tải. Empty state có một hành động ("Khám phá nhiếp ảnh gia" cho khách, "Mở Công việc" cho NAG).
- **Lời mời Chụp ngay không là thông báo trong hộp thư**: chúng mở thẳng màn toàn hình S14.02 (giữ nguyên spec Chụp ngay). Hộp thư chỉ ghi một dòng "Bạn đã bỏ lỡ một lời mời" sau khi hết hạn.

### 3h.2 Các loại thông báo

Danh mục đầy đủ của `NOTIFICATION_TYPES` (`packages/domain/src/notification.ts`; nguồn duy nhất cho nhóm S17.02, mục lọc và "quan trọng"); nội dung (tiêu đề và nội dung, tiếng Việt) chỉ nằm ở một bảng trong `notification_render.ts`, app không tự dựng chữ. Biểu tượng và tông nằm ở `notification_visuals.dart` (`AppIcons`); `target` chỉ được mở nếu khớp danh sách cho phép trong `notification_targets.dart`. "Quan trọng" = luôn có dòng trong hộp thư và push phát âm cả trong giờ yên lặng (mục 3h.5).

| `type` | Vai trò | Biểu tượng · tông | Mục lọc | `target` | Nhóm S17.02 | Ghi chú |
|--------|---------|-------------------|---------|----------|-------------|---------|
| `booking_request` | thợ ảnh | `calendar` · vàng | Công việc | `/bookings` (S06.01) | Đặt lịch và thanh toán | Còn 24 giờ để nhận |
| `booking_accepted` | khách | `calendar` · xanh | Đặt lịch | `/b/:id` (S05.02) | Đặt lịch và thanh toán | |
| `booking_declined` | khách | `calendar` · đỏ | Đặt lịch | `/b/:id` | Đặt lịch và thanh toán | Nêu hoàn tiền: "Đã hoàn {percent}% số bạn đã trả. Xem các nhiếp ảnh gia còn rảnh."; hết hạn: "Yêu cầu đã hết hạn. Đã hoàn {percent}% số bạn đã trả." |
| `booking_cancelled` | khách và thợ ảnh (bên còn lại; cả hai khi hệ thống huỷ) | `calendar` · đỏ | Đặt lịch / Công việc | `/b/:id` | Đặt lịch và thanh toán | Quan trọng; khách nhận kèm "Hoàn {percent}% số bạn đã trả" |
| `refund_done` | khách | `payment` · xanh | Đặt lịch | `/b/:id` | Đặt lịch và thanh toán | Quan trọng; "Tiền buổi chụp #… đã về tài khoản của bạn." |
| `shoot_reminder` | khách và thợ ảnh | `camera` · tím | Đặt lịch / Công việc | `/b/:id` | Đặt lịch và thanh toán | Trước 24 giờ và/hoặc 2 giờ theo S17.02 |
| `payout_released` | thợ ảnh, studio | `payment` · xanh | Hệ thống | `/work/earnings` (S06.05) | Đặt lịch và thanh toán | Quan trọng; gửi khi khoản chi chuyển sang `paid` (#138) |
| `payout_account_needed` | thợ ảnh, studio | `payment` · vàng | Hệ thống | `/work/earnings/account` (S06.06) | Đặt lịch và thanh toán | Có tiền sẵn sàng chi nhưng chưa có tài khoản nhận (#134) |
| `payout_account_changed` | thợ ảnh, studio | `lock` · vàng | Hệ thống | `/work/earnings/account` | Đặt lịch và thanh toán | Quan trọng; "Không phải bạn đổi? Liên hệ hỗ trợ ngay." (#134) |
| `delivery_submitted` | khách | `image` · vàng | Đặt lịch | `/b/:id/delivery` | Đặt lịch và thanh toán | Ảnh mẫu đã gửi, xem và đồng ý để nhận ảnh gốc (#152) |
| `delivery_revision_requested` | người bàn giao | `image` · vàng | Công việc | `/b/:id` | Đặt lịch và thanh toán | Khách xin chỉnh sửa vòng {n} |
| `delivery_approved` | người bàn giao | `image` · xanh | Công việc | `/b/:id` | Đặt lịch và thanh toán | Tiền chuyển sau 48 giờ kiểm tra |
| `delivery_auto_approve_soon` | khách | `schedule` · vàng | Đặt lịch | `/b/:id/delivery` | Đặt lịch và thanh toán | Còn 24 giờ trước khi ảnh mẫu tự được đồng ý; một lần mỗi vòng |
| `delivery_extra_round` | khách | `image` · tím | Đặt lịch | `/b/:id/delivery` | Đặt lịch và thanh toán | Người bàn giao cho thêm hoặc không cho thêm một vòng sửa |
| `studio_invite` | thợ ảnh | `store` · vàng | Hệ thống | `/me/studio` | Đặt lịch và thanh toán | Hết hạn sau 7 ngày (#136) |
| `studio_join_request` | studio | `store` · vàng | Hệ thống | `/studio/members` | Đặt lịch và thanh toán | |
| `studio_invite_accepted` | studio | `store` · xanh | Hệ thống | `/studio/members` | Đặt lịch và thanh toán | |
| `studio_join_approved` | thợ ảnh | `store` · xanh | Hệ thống | `/me/studio` | Đặt lịch và thanh toán | |
| `studio_removed` | thợ ảnh | `store` · xám | Hệ thống | `/me/studio` | Đặt lịch và thanh toán | |
| `studio_invite_expiring` | thợ ảnh | `store` · vàng | Hệ thống | `/me/studio` | Đặt lịch và thanh toán | 1 ngày trước hạn |
| `booking_assigned` | khách, thợ được giao | `calendar` · xanh | Đặt lịch / Công việc | `/b/:id` | Đặt lịch và thanh toán | Mỗi bên một nội dung; studio là người gửi |
| `booking_reassigned` | khách, thợ cũ, thợ mới | `calendar` · tím | Đặt lịch / Công việc | `/b/:id` | Đặt lịch và thanh toán | Cùng một cặp thợ cũ → mới (kèm `reassignedAt`) chỉ báo một lần |
| `assign_reminder` | studio | `calendar` · vàng | Công việc | `/b/:id` | Đặt lịch và thanh toán | Còn 48 giờ / 26 giờ để giao thợ |
| `assign_overdue` | khách, studio | `calendar` · đỏ | Đặt lịch / Công việc | `/b/:id` | Đặt lịch và thanh toán | Quan trọng; khách có thể chờ hoặc huỷ và được hoàn 100% |
| `change_requested` | studio | `swap` · vàng | Công việc | `/b/:id` | Đặt lịch và thanh toán | Khách xin đổi thợ, hạn trả lời `respondBy` |
| `change_answered` | khách | `swap` · tím | Đặt lịch | `/b/:id` | Đặt lịch và thanh toán | Đã đổi / không đổi / hết hạn |
| `assignment_returned` | studio | `calendar` · vàng | Công việc | `/b/:id` | Đặt lịch và thanh toán | Thợ "Trả việc" |
| `verification_approved` | thợ ảnh, studio | `verified` · xanh | Hệ thống | `/verify/start` (S21.02) | Đặt lịch và thanh toán | Quan trọng: quyết định về quyền nhận đơn (#135) |
| `verification_rejected` | thợ ảnh, studio | `verified` · đỏ | Hệ thống | `/verify/start` | Đặt lịch và thanh toán | Quan trọng |
| `verification_revoked` | thợ ảnh, studio | `verified` · đỏ | Hệ thống | `/verify/start` | Đặt lịch và thanh toán | Quan trọng |
| `verification_reminder` | thợ ảnh, studio | `schedule` · vàng | Hệ thống | `/verify/start` | Đặt lịch và thanh toán | Một lần, sau 24 giờ bỏ dở |
| `business_verified` | studio | `store` · xanh | Hệ thống | `/verify/business` (S21.04) | Đặt lịch và thanh toán | Quan trọng |
| `business_rejected` | studio | `store` · đỏ | Hệ thống | `/verify/business` | Đặt lịch và thanh toán | Quan trọng |
| `dispute_opened` | bên cung cấp (thợ ảnh, studio, chủ sự kiện) | `flag` · vàng | Công việc | `/disputes/:id` (S18.02) | Đặt lịch và thanh toán | Quan trọng; không gửi cho sự kiện nền tảng (#142) |
| `dispute_resolved` | các bên của khiếu nại | `payment` · xanh | Đặt lịch / Công việc | `/disputes/:id` | Đặt lịch và thanh toán | Quan trọng; thả / hoàn / chia, nêu số tiền |
| `dispute_message` | bên kia của khiếu nại | `chat` · tím | Đặt lịch / Công việc | `/disputes/:id` | Đặt lịch và thanh toán | Gom theo khiếu nại (`dispute:<id>`), "{n} tin nhắn mới" |
| `support_reply` | người hỏi | `supportAgent` · tím | Đặt lịch / Công việc | `/disputes/:id` hoặc `/help/chat` | Đặt lịch và thanh toán | Quan trọng |
| `refund_account_needed` | khách | `payment` · vàng | Đặt lịch | `/me/payments` | Đặt lịch và thanh toán | Quan trọng; sau 24 giờ tiền tự về tài khoản đã chuyển nếu có (#141) |
| `quote_new` | khách | `work` · tím | Đặt lịch | `/jobs/:id/applications` (S15.03) | Việc đăng tuyển | Gom theo `groupKey = job:<id>:quotes`, nội dung nêu 2 tên mới nhất kèm "N người khác", avatar chồng tối đa 3; mỗi thợ chỉ tính một lần cho một việc |
| `quote_withdrawn` | khách | `work` · tím | Đặt lịch | `/jobs/:id/applications` (S15.03) | Việc đăng tuyển | Gồm rút tự động khi thợ kín lịch |
| `job_expiring` | khách | `calendar` · vàng | Đặt lịch | `/jobs/:id/applications` (S15.03) | Việc đăng tuyển | 24 giờ trước hạn, khi có ≥ 1 báo giá |
| `job_expired` | khách | `calendar` · xám | Đặt lịch | `/jobs/:id` (S15.02) | Việc đăng tuyển | |
| `job_match` | thợ ảnh | `work` · tím | Công việc | `/jobs/:id` (S16.01) | Việc đăng tuyển | |
| `job_invited` | thợ ảnh | `work` · tím | Công việc | `/jobs/:id` (S16.01) | Việc đăng tuyển | |
| `quote_accepted` | thợ ảnh | `work` · xanh | Công việc | `/b/:id` (S05.02) | Việc đăng tuyển | Khách đã chọn và trả tiền; **thay `job_selected`** |
| `quote_not_selected` | thợ ảnh | `work` · xám | Công việc | `/jobs/:id` (S16.01) | Việc đăng tuyển | Việc awarded / expired / closed, hoặc khách từ chối |
| `job_selected` | thợ ảnh | `work` · xanh | Công việc | — | Việc đăng tuyển | Bỏ: **thay bằng `quote_accepted`**; không được phát (not emitted); còn trong danh mục để dòng cũ vẫn có biểu tượng, không còn hook |
| `recruit_post_new` | thợ ảnh khớp tin | `work` · tím | Công việc | `/recruit/:id` (S27) | Việc đăng tuyển | Tối đa 3 mỗi thợ mỗi ngày (#151) |
| `recruit_application_new` | studio | `work` · vàng | Công việc | `/studio/recruit?post=<id>` | Việc đăng tuyển | Gom theo tin (`recruit:<postId>:apps`) |
| `recruit_application_result` | thợ ảnh | `work` · theo kết quả (nhận: xanh; từ chối, hết hạn: xám) | Công việc | `/recruit/:id` | Việc đăng tuyển | Nhận làm cộng tác viên / thành viên, từ chối (cả khi studio đóng tin), hết hạn; khoá `recruit_application_result:{postId}:{outcome}` |
| `collab_invite` | cộng tác viên | `handshake` · vàng | Công việc | `/collab` | Việc đăng tuyển | Hết hạn sau 7 ngày; khoá kèm `invitedAt` |
| `collab_invite_result` | studio | `handshake` · theo kết quả (nhận: xanh; từ chối, hết hạn: xám) | Công việc | `/collab` | Việc đăng tuyển | |
| `collab_assignment_offer` | cộng tác viên | `handshake` · vàng | Công việc | `/collab?offer=<bookingId>` | Việc đăng tuyển | Quan trọng: lời đề nghị có hạn trả lời (6 giờ); khoá kèm `offerAt` nên offer lần sau cho cùng người vẫn được gửi |
| `collab_assignment_result` | studio | `handshake` · theo kết quả (nhận: xanh; từ chối, hết hạn: xám; quan hệ đã kết thúc: tím) | Công việc | `/b/:id` | Việc đăng tuyển | Kết quả `accepted`, `declined`, `expired`, `ended` ("Cộng tác với {tên} đã kết thúc" khi quan hệ kết thúc lúc offer còn chờ); từ chối, hết hạn nêu "Giao người khác trước {hạn}." |
| `collab_pay_due` | studio | `payment` · vàng | Công việc | `/collab` | Việc đăng tuyển | Thù lao trả ngoài app, đến hạn |
| `collab_pay_reported` | cộng tác viên | `payment` · tím | Công việc | `/collab` | Việc đăng tuyển | Bấm "Đã nhận" hoặc "Chưa nhận"; khoá kèm `reportedAt` (báo lại sau khiếu nại vẫn gửi) |
| `collab_pay_disputed` | studio | `payment` · đỏ | Công việc | `/collab` | Việc đăng tuyển | Phía staff chỉ là cờ `unpaidFlags` tới khi S23 có hộp thư; khoá kèm `disputedAt` |
| `instant_assigned` | khách | `instant` · xanh | Đặt lịch | `/instant/:id` (S13.05) | Chụp ngay | |
| `instant_missed` | thợ ảnh | `instant` · xám | Công việc | `/work/instant` (S14.01) | Chụp ngay | Bản ghi "bỏ lỡ lời mời" |
| `instant_round_ended` | khách | `instant` · vàng | Đặt lịch | `/instant/:id` | Chụp ngay | "Chưa ai nhận. Chọn thêm người nhé." (#140); một dòng mỗi lượt; không có dòng khi mọi người của lượt đều bận lúc gửi (khách biết ngay trong câu trả lời của `inviteInstant`) |
| `instant_no_match` | khách | `instant` · vàng | Đặt lịch | `/instant/:id` | Chụp ngay | Tiền vẫn được giữ, huỷ thì hoàn đủ; khi chưa trả (mọi yêu cầu của #140) nội dung là "Hiện chưa có nhiếp ảnh gia sẵn sàng gần bạn", không bao giờ "0₫ vẫn được giữ"; khoá chống trùng theo lượt |
| `instant_arrived` | khách | `instant` · xanh | Đặt lịch | `/instant/:id` | Chụp ngay | |
| `instant_finished` | khách | `instant` · vàng | Đặt lịch | `/instant/:id` | Chụp ngay | Xác nhận trong 2 giờ, nếu không tự hoàn thành |
| `instant_cancelled` | bên còn lại (thợ hoặc khách) | `instant` · đỏ | Đặt lịch / Công việc | thợ: `/work/instant/:id`; khách: `/instant/:id` | Chụp ngay | Quan trọng; thợ nhận kèm phí đi lại nếu có |
| `event_soon` | khách (và thợ ảnh) có vé đã thanh toán | `ticket` · tím | Sự kiện | `/e/:id` (S11.02) | Sự kiện | Một lần mỗi vé khi sự kiện bắt đầu trong vòng 48 giờ (xem dưới); thumbnail là ảnh bìa |
| `event_host_invited` | thợ ảnh | `ticket` · vàng | Sự kiện | `/events/:id/manage` (S12.03) | Sự kiện | Quan trọng; nhân viên tạo sự kiện cho thợ, trả lời trong 24 giờ (O1) |
| `review_tomato` | thợ ảnh, studio | `favorite` · xanh | Hệ thống | `/u/:uid?tab=reviews` | Huy hiệu và đánh giá | "Bạn nhận 🍅 ×{n} từ buổi chụp {ngày}" (#130) |
| `review_brick` | thợ ảnh, studio | `chat` · vàng | Hệ thống | `/u/:uid?tab=reviews` | Huy hiệu và đánh giá | "Có góp ý mới về buổi chụp {ngày}" |
| `review_new` | thợ ảnh | `star` · tím | Hệ thống | `/u/:uid?tab=reviews` | Huy hiệu và đánh giá | Review kiểu sao cũ: không còn phát khi #130 gọi `notifyReviewVerdict`; dòng cũ vẫn hiện |
| `badge_new` | cả hai | `award` · tím | Hệ thống | `/u/:uid/badges` (S03.02) | Huy hiệu và đánh giá | |
| `award_reviewed` | thợ ảnh | `award` · theo kết quả | Hệ thống | `/me/awards` (S25.01) | Huy hiệu và đánh giá | Duyệt (xanh) / cần bổ sung (vàng) / từ chối, thu hồi (đỏ) |
| `artist_granted`, `artist_revoked` | thợ ảnh | `award` · xanh / tím | Hệ thống | `/me/awards` (S25.01) | Huy hiệu và đánh giá | Lên / mất hạng Nhiếp ảnh gia |
| `chat_message` | cả hai | `chat` · tím | Hệ thống | `/chat/:roomId` (S07.01) | Tin nhắn | Chỉ khi app ở nền; gom theo phòng |
| `promo` | cả hai | `info` · tím | Hệ thống | theo `target` | Khuyến mãi | Tắt mặc định (S17.02); chưa có nơi phát (cần công cụ staff) |

Mỗi loại đúng một biểu tượng; tông màu theo ngữ nghĩa (xanh = thành công, vàng = cần hành động, đỏ = bị từ chối hoặc huỷ, xám = đã qua, tím = mặc định). Loại lạ hiện biểu tượng `info` tông tím. Hàng "Đặt lịch và thanh toán" của S17.02 không tắt được kênh Trong app; dòng quan trọng luôn vào hộp thư dù kênh tắt. Tông "theo kết quả" của ba loại `*_result` của S27 đọc từ `variant` (= `outcome` của nội dung) trong `notificationVisualOf`; hộp thư hiện chưa truyền `variant` nên các dòng này hiện tím cho tới khi dòng thông báo mang kết quả (#151, sổ bàn giao `ledger-s27-studio-recruiting.md`).

Bảy loại `instant_*` của bảng là dòng hộp thư; chủ phát duy nhất là trigger `onInstantRequestWrite` (#140) qua bộ quyết định thuần `instantNotices(before, after)`. Lời mời (S14.02) là push riêng `offerPushMessage` ("Lời mời chụp ngay" / "{kiểu chụp} {thời lượng} · {khu} · bạn nhận {số tiền}. Còn 60 giây."), kênh `default` ưu tiên cao kể cả giờ yên lặng, không có dòng hộp thư. Một yêu cầu có thể được nhận lại sau khi thợ huỷ, nên khoá chống trùng của `instant_assigned`, `instant_arrived`, `instant_finished`, `instant_cancelled` kèm mốc nhận việc (`assignedAt` tính bằng ms), của `instant_no_match` kèm số lượt; nội dung và `target` không đổi.

**Nhắc sự kiện (`event_soon`)**: `eventClock` (5 phút một lần, không thêm job) tìm sự kiện `open`, `full` hoặc `closed` chưa có `soonNoticeAt`, bắt đầu trong 48 giờ tới; gửi một thông báo cho mỗi vé `paid` (khoá chống trùng `event_soon_{eventId}_{regId}`), rồi đặt `Event.soonNoticeAt` **chỉ khi mọi vé `paid` đều đã được nhắc**. Sau mỗi lượt, sự kiện ghi các vé đã gửi xong vào `soonNotifiedRegIds` (chỉ máy chủ ghi); lỗi thì tick sau chỉ gửi cho các vé chưa có trong danh sách, nên người tắt hộp thư "Sự kiện" nhưng bật push không nhận push lặp lại; danh sách được xoá khi đặt `soonNoticeAt`. Tiêu đề theo ngày lịch Việt Nam: từ 2 ngày "… bắt đầu sau {n} ngày", "… bắt đầu ngày mai", "… bắt đầu hôm nay"; nội dung "Tập trung {HH:mm} tại {điểm hẹn hoặc tên địa điểm}. Mang vé trong mục Vé." Vé mua sau lượt này không nhận nhắc; sự kiện tạo trước thay đổi này (không có trường) không được nhắc; dời giờ bắt đầu không đặt lại `soonNoticeAt`. Câu hỏi mở với chủ dự án: người giữ vé có nhận thông báo khi sự kiện bị huỷ (hoàn tiền) hoặc đổi giờ không; hiện **không có** loại `event_cancelled` / `event_changed`.

**Hook theo use case**: mỗi loại chưa có chỗ phát có đúng một hook trong `packages/domain/src/notification_hooks.ts` (chữ ký `(deps: NotifyDeps, e) => Promise<NotifyResult | NotifyResult[]>`), và đúng một chủ phát, chỉ gọi sau khi giao dịch ghi xong (từ trigger hoặc callable, với `liveNotifyDeps()`), không bao giờ trong transaction; hook lỗi thì trigger thử lại, không huỷ việc đã ghi. Hook tự chọn người nhận, nội dung, `target`, khoá chống trùng hoặc `groupKey`, người gửi (tên lấy từ `deps.users`). Bảng theo chủ phát (issue):

| Chủ phát | Hook |
|----------|------|
| #139 (đăng việc, báo giá) | `notifyQuoteNew` (gọi cho mỗi báo giá; báo giá lặp lại của cùng thợ trong dòng chưa đọc không tăng số đếm), `notifyQuoteWithdrawn`, `notifyJobExpiring`, `notifyJobExpired`, `notifyJobMatch`, `notifyJobInvited`, `notifyQuoteAccepted`, `notifyQuoteNotSelected` |
| #140 (Chụp ngay) | `notifyInstantAssigned`, `notifyInstantMissed`, `notifyInstantRoundEnded`, `notifyInstantNoMatch`, `notifyInstantArrived`, `notifyInstantFinished`, `notifyInstantCancelled`; cùng chỗ gọi primer `CustomerInstantPrimer` (S13.03) và `PhotographerPrimer` (S14.01) |
| #130 (đánh giá cà chua/gạch) | `notifyReviewVerdict` (gọi từ `onReviewWrite` thay cho `review_new`; booking studio gọi hai lần, một cho thợ và một cho studio) |
| #152 (bàn giao, tách từ #130) | `notifyDeliverySubmitted`, `notifyDeliveryRevisionRequested`, `notifyDeliveryApproved`, `notifyDeliveryAutoApproveSoon`, `notifyDeliveryExtraRound` |
| #136 (studio, giao thợ) | `notifyStudioInvite`, `notifyStudioJoinRequest`, `notifyStudioInviteAccepted`, `notifyStudioJoinApproved`, `notifyStudioRemoved`, `notifyStudioInviteExpiring`, `notifyBookingAssigned`, `notifyBookingReassigned` (truyền `reassignedAt`), `notifyAssignReminder`, `notifyAssignOverdue`, `notifyChangeRequested`, `notifyChangeAnswered`, `notifyAssignmentReturned` |
| #134 (chi trả) | `notifyPayoutAccountNeeded`, `notifyPayoutAccountChanged` |
| #135 (xác minh) | `notifyVerificationDecision`, `notifyBusinessDecision`, `notifyVerificationReminder` |
| #142 (khiếu nại, hỗ trợ) | `notifyDisputeOpened`, `notifyDisputeResolved`, `notifyDisputeMessage` (truyền `messageId`), `notifySupportReply` |
| #141 (tài khoản nhận hoàn) | `notifyRefundAccountNeeded` |
| #151 (tuyển thợ, cộng tác viên) | `notifyRecruitPostNew`, `notifyRecruitApplicationNew`, `notifyRecruitApplicationResult`, `notifyCollabInvite`, `notifyCollabInviteResult`, `notifyCollabAssignmentOffer`, `notifyCollabAssignmentResult`, `notifyCollabPayDue`, `notifyCollabPayReported`, `notifyCollabPayDisputed` |
| #138 (use case này) | `notifyPayoutReleased` (từ `onPayoutWritten` khi khoản chi chuyển sang `paid`), `sendEventSoonNotices` (từ `eventClock`); các loại booking, nhắc lịch, huy hiệu, giải thưởng, chat, mời làm chủ sự kiện đã có chỗ phát từ trước |

Mỗi hook được liệt kê trong sổ bàn giao `docs/superpowers/handover/ledger-s17-notifications.md` cùng chữ ký đầy đủ, `target` và khoá chống trùng. Danh sách `target` cho phép (app) là `/e/:id`, `/events/:id/manage`, `/work/earnings`, `/work/earnings/account`, `/jobs/:id`, `/jobs/:id/applications`, `/instant/:id`, `/work/instant`, `/work/instant/:id`, `/work/instant/offer/:id`, `/b/:id/delivery`, `/studio/members`, `/me/studio`, `/verify/start`, `/verify/business`, `/disputes/:id`, `/help/chat`, `/me/payments`, `/recruit/:id`, `/collab` cùng các đường đã có từ trước; chỉ `/studio/recruit?post=<id>` và `/collab?offer=<id>` được mang query (đúng một khóa, giá trị là id). Kế hoạch của chủ phát không sửa `safeTarget`; một dòng chỉ xuất hiện khi chủ phát gọi hook, trong cùng kế hoạch đăng ký route.

### 3h.3 Dữ liệu

```
users/{uid}/notifications/{id}
  type, title, body
  target            # đường dẫn deep link, ví dụ "/b/01J…"
  tab, category     # `activity|events|system` và nhóm S17.02, server gán theo `type`
  groupKey?         # gom dòng (xem 3h.1)
  actors?           # tối đa 3 {id, name, avatarUrl?} để vẽ avatar; tổng số nằm trong `count`
  thumbUrl?, count?
  createdAt, readAt?   # readAt null = chưa đọc

users/{uid}/private/inbox                    # {unreadCount, unreadCountAt}, chỉ chủ đọc, chỉ server ghi; Functions tính lại (đếm) mỗi khi một dòng đổi
users/{uid}/private/notification_prefs       # S17.02, chỉ chủ đọc/ghi
  channels: {booking, jobs, instant, events, chat, badges, promo}: {push: bool, inApp: bool}
  quietHours: {enabled, from: "22:00", to: "07:00"}
  reminders: {h24: bool, h2: bool}
devices/{uid}_{installId}                    # token FCM (kế hoạch I4)
```

- **Chỉ server ghi** thông báo và `unreadCount`. Client chỉ được đặt `readAt` (rule Firestore giới hạn đúng trường này); "Đánh dấu tất cả đã đọc" gọi callable `markAllNotificationsRead`.
- Mặc định `prefs`: mọi loại bật Push và Trong app, riêng `promo` tắt cả hai; giờ yên lặng 22:00–07:00 bật; nhắc 24 giờ và 2 giờ bật.
- Tôn trọng `prefs` ở server: kênh Trong app tắt thì không tạo dòng; kênh Push tắt thì không gửi FCM.

### 3h.4 Pin và dữ liệu mạng

- Không polling. Chỉ lắng nghe 30 mục mới nhất **khi S17.01 đang mở**; ở nơi khác chỉ lắng nghe trường `unreadCount` của `users/{uid}/private/inbox`.
- Đánh dấu đã đọc được gom lô (debounce ~1 giây hoặc khi rời màn) thành một `WriteBatch`; cập nhật lạc quan ở UI.
- Push chỉ mang `type`, `target` và tiêu đề/nội dung ngắn; chi tiết đọc lại từ Firestore khi mở.

### 3h.5 Giờ yên lặng

Mặc định 22:00–07:00 (múi giờ Asia/Ho_Chi_Minh): push đến im lặng (không âm, không rung), vẫn vào hộp thư. Ngoại lệ, vẫn phát âm: **giao dịch quan trọng** là lời mời Chụp ngay khi NAG đang bật "Live Shutter", thanh toán và hoàn tiền, huỷ lịch (kể cả huỷ Chụp ngay), quyết định xác minh, khiếu nại và phản hồi của hỗ trợ, đổi tài khoản nhận tiền, giao thợ quá hạn và lời đề nghị cộng tác có hạn trả lời (các dòng "Quan trọng" ở mục 3h.2). Nhắc buổi chụp trước 24 giờ và 2 giờ bật/tắt riêng.

### 3h.6 Thời điểm xin quyền (S17.03)

- Chỉ hỏi **sau một hành động có ý nghĩa**, không bao giờ khi mở app lần đầu. Khách: sau khi đặt lịch, mua vé hoặc gửi yêu cầu Chụp ngay ("Bật thông báo để biết khi Minh Trí nhận lịch"). Sau khi mua vé (miễn phí hoặc đã thanh toán) app về tab Vé sự kiện với vé vừa mua và hỏi **một lần**: "Bật thông báo để được nhắc trước khi {sự kiện} bắt đầu" kèm lợi ích "Nhắc trước khi sự kiện bắt đầu, kèm giờ và điểm tập trung"; mở tab Vé bình thường không hỏi. Thợ ảnh mua vé về tab công việc và không bị hỏi. NAG: khi bật "Live Shutter" hoặc khi nhận booking đầu tiên.
- Sheet nêu lợi ích, nút chính "Bật thông báo" (gọi hộp thoại quyền của hệ điều hành), nút phụ "Để sau". "Để sau" lưu thời điểm và hỏi lại sau **7 ngày**, tại một hành động có ý nghĩa kế tiếp. Nếu OS đã từ chối vĩnh viễn thì không hỏi lại mà dùng banner của S17.02 ("Mở Cài đặt").
- Android 13+ cần `POST_NOTIFICATIONS`; iOS xin `UNAuthorizationOptions`.

### 3h.7 Cloud Functions

`notify(uid, type, payload)` dùng chung: kiểm tra `prefs`, ghi `notifications/{id}`, cập nhật `unreadCount` và `unreadCountAt` (trong `users/{uid}/private/inbox`), gửi FCM tới mọi `devices/{uid}_*`. Được gọi từ các trigger booking, báo giá, sự kiện, huy hiệu, chi trả, và cron nhắc lịch; mỗi loại mới có một hook trong `notification_hooks.ts` do một use case khác gọi (mục 3h.2, "Hook theo use case"). `markAllNotificationsRead` (callable) đặt `readAt` hàng loạt và đưa `unreadCount` về 0.

## 3i. Use case bổ sung (2026-10-02)

Rà lại toàn bộ spec, mô hình dữ liệu và backend đã thiết kế thì thấy sáu luồng có thật nhưng chưa có màn: backend hoặc quy tắc đã nhắc tới (`openDispute`, `photographers.verified` "do admin duyệt", "Đã lưu, đang theo dõi" ở S09.01, nút báo cáo ở nhóm chat, hoàn tiền `manual` "tạo việc cho admin") nhưng người dùng chưa có chỗ để làm. Mã theo quy tắc mục 2 (use case mới lấy `Sxx` kế tiếp). Mỗi use case cần mock và đặc tả màn trước khi viết plan.

### 3i.1 S18 · Khiếu nại & hỗ trợ
- **Vì sao cần**: tiền treo (mục 3g) có trạng thái `disputed` và cửa sổ khiếu nại, S06.05 có "Đang khiếu nại", nhưng khách chưa có màn để mở khiếu nại hay xem kết quả.
- **Luồng**: S05.02 / S11.04 hiện "Báo vấn đề" khi booking `completed` hoặc vé đã dùng và còn trong `dispute_window_hours` → S18.01 → `openDispute` (khoản tiền `held → disputed`, khoản chi trả `on_hold`) → S18.02 theo dõi; nhiếp ảnh gia nhận thông báo, xem S18.02 và gửi giải trình; staff xử lý ở S23.01 (`resolveDispute`: thả / hoàn / chia), hai bên nhận thông báo và tiền đi theo kết quả.
- **Quy tắc**: một khiếu nại mở cho mỗi booking hoặc vé; quá cửa sổ thì nút ẩn và S18.03 giải thích; ảnh bằng chứng lưu riêng tư (chỉ hai bên và staff đọc); không có kênh liên hệ ngoài app mới nào được mở vì khiếu nại.
- **S18.03 Trợ giúp**: câu hỏi thường gặp tĩnh (tiền treo, huỷ, hoàn, Chụp ngay) và "Liên hệ hỗ trợ" mở chat với hộp thư hỗ trợ (S23.06, câu hỏi mở 16).
- **Đã chốt khi viết plan #142/#204 (2026-10-07, tách 2026-10-08)**:
  - Khách chỉ mở khiếu nại trong cửa sổ thời hạn (sau buổi chụp 24h hoặc kiểm tra bộ ảnh gốc 48h; vé sự kiện có phí trong 24h sau kết thúc; vé miễn phí không có khiếu nại).
  - Tiền tạm dừng chuyển cho mốc/khoản bị khiếu nại. Kết quả gồm: thả (chuyển thợ), hoàn (cho khách), hoặc chia theo tỉ lệ %. Tiền hoàn chỉ từ số đang giữ.
  - Hội thoại khiếu nại gồm 3 bên (khách, bên cung cấp, hỗ trợ).
  - Trợ giúp S18.03 gồm FAQ tĩnh và chat hỗ trợ 1-1 qua `support_threads/help_{uid}`. Khiếu nại dùng chung nền tảng `support_threads` này.
- **Như đã làm ở #142**: cửa sổ đi theo mốc của booking (`shot`: 24 giờ sau buổi chụp, giữ mốc 1; `approved`: 48 giờ kiểm tra bộ ảnh gốc, giữ mốc 2; booking không có mốc: 24 giờ sau khi hoàn thành, giữ cả khoản), vé có phí 24 giờ sau khi sự kiện kết thúc (không cần check-in). "Một khiếu nại mở" nghĩa là đang mở: khiếu nại mốc 1 đã có kết quả thì mốc 2 vẫn khiếu nại được trong cửa sổ của nó. Staff xử lý bằng callable `resolveDispute` hoặc CLI `npm run disputes` tới khi có S23.01. Chi tiết: `screens/disputes-help.md`, ledger `../handover/ledger-s18-disputes.md`.

### 3i.2 S19 · Lưu & theo dõi
- **Vì sao cần**: S09.01 có hàng số "đang theo dõi · đã lưu" đang ẩn vì chưa có danh sách; nút lưu ở S02.02 và tín hiệu "đã lưu" của gợi ý (mục 3e.7) cần nơi xem lại.
- **Ô số ở S09.01 (từ #148)**: hai ô "đang theo dõi" và "đã lưu" đã có sẵn trong `ProfileTab`, ẩn sau `savedListsReadyProvider` (`lib/features/settings/settings_links.dart`, mặc định false). Khi `/me/following` và `/me/saved` có, plan S19 bật cờ, nối số thật (hai ô đang hiện "—" vì chưa có nguồn số) và cho ô mở danh sách tương ứng.
- **Quy tắc**: lưu bài và lưu nhiếp ảnh gia là hai danh sách riêng; theo dõi chỉ áp dụng cho nhiếp ảnh gia; bài mới của người mình theo dõi ưu tiên trong feed "Dành cho bạn"; danh sách người theo dõi chỉ chủ hồ sơ xem; số đếm công khai.

### 3i.3 S20 · Báo cáo & chặn
- **Vì sao cần**: có chat 1‑1, nhóm chat sự kiện, timeline hashtag và bài công khai; spec đã nhắc "báo cáo tin nhắn" (mục 3.7) và câu hỏi mở 21, nhưng chưa có luồng chung. Cửa hàng ứng dụng cũng yêu cầu báo cáo và chặn cho nội dung do người dùng tạo.
- **Luồng**: menu "…" trên hồ sơ, bài, tin nhắn (nhấn giữ), sự kiện → S20.01 (lý do cố định + mô tả, tuỳ chọn "Chặn người này") → hàng đợi S23.05.
- **Chặn**: hai bên không thấy bài của nhau trong feed, không nhắn được, không đặt lịch được với nhau (booking đang có vẫn giữ để không mất tiền; liên hệ đi qua hỗ trợ); bỏ chặn ở S20.02.
- **Đã chốt khi viết plan #144**:
  - Máy chủ kiểm tra và từ chối ở mọi ngõ giao dịch và tương tác (`createBookingDraft`, `createPayment`, `openInquiry`, `sendMessage`, `getContactLink`, `registerEvent`), trả về mã `blocked`.
  - Hạn chế hiển thị (ẩn hồ sơ, bài viết, tin nhắn, sự kiện) thực hiện ở máy khách dựa vào chỉ mục `users/{uid}/private/blocks` do máy chủ duy trì.
  - Báo cáo lưu trữ tại `reports/{id}` kèm bản chụp ngữ cảnh (snapshot), không cho máy khách đọc; giới hạn 20 báo cáo/ngày.
  - Quản trị viên xử lý báo cáo qua CLI `npm run reports` trong giai đoạn 1; hàng đợi web S23.05 làm ở giai đoạn 1.5.


### 3i.4 S21 · Xác minh
- **S21.01 SĐT** (câu hỏi mở 6): S21.01 dùng Firebase Auth phone (emulator khi dev); khách chưa phải OTP khi đặt (plan S21 Decision 21). Bật cờ `phoneVerified` sau OTP; khi bật thì S04.05 thêm bước OTP. Chọn nhà cung cấp OTP trước khi làm.
- **Đổi 2026-10-06**: S21.02–S21.04 thay bằng luồng "Bắt đầu nhận đơn" có phí trong [`2026-10-06-identity-verification-design.md`](2026-10-06-identity-verification-design.md); đoạn dưới là bản cũ.
- **S21.02 Dấu tích xanh**: nhiếp ảnh gia đủ điều kiện (đề xuất: hồ sơ hoàn thiện ≥ 80%, ≥ 3 buổi `completed`, không khiếu nại thua trong 90 ngày) gửi yêu cầu kèm giấy tờ tuỳ thân và link portfolio; staff duyệt ở S23.04; kết quả ghi `photographers.verified` (chỉ server ghi). Giấy tờ lưu riêng tư, xoá sau khi duyệt xong 30 ngày.

### 3i.5 S22 · Thanh toán & tài khoản
- **S22.01**: khách xem mọi khoản đã trả và đang được giữ, kể cả tiền Chụp ngay đang treo khi chưa tìm được người (spec Chụp ngay), hoàn tiền đang xử lý và đã xong; mỗi dòng mở chi tiết booking/vé/yêu cầu. Nhiếp ảnh gia đã có S06.05 cho tiền nhận.
  - Bản đã làm (#141): mỗi khoản đã nhận tiền có một dòng do máy chủ ghi ở `users/{uid}/payments/{paymentId}` (trigger `onPaymentWritten`, `onRefundWritten` và đổi trạng thái booking), tổng "Đang giữ · Đang hoàn" ở `users/{uid}/private/paymentTotals`; một mã trạng thái mỗi dòng (`held`, `disputed`, `released`, `refund_account_needed`, `refunding`, `refunded`, `partially_refunded`); tiêu đề do app ghép từ các phần (tên thợ, gói, sự kiện, số vé, khu Chụp ngay); 20 dòng mỗi trang, "Xem thêm". Màn ở [`screens/account.md`](screens/account.md#s2201--lịch-sử-thanh-toán).
- **S22.04 Tài khoản nhận hoàn** (sheet, #141): khoản hoàn theo chính sách của khoản trả bằng chuyển khoản QR (khách huỷ, bị từ chối, hết hạn, sự kiện huỷ, kết quả khiếu nại) chờ khách chọn tài khoản: có tài khoản đã chuyển thì sau 24 giờ không chọn tự hoàn về đó; không có thì chờ khách khai. Hoàn tiền thừa/chuyển trễ và hoàn về ví không chờ. Chi tiết ở [spec thanh toán §5](2026-10-06-payments-payouts-design.md#5-hoàn-tiền) và [`screens/account.md`](screens/account.md#s2204--tài-khoản-nhận-hoàn-sheet).
- **S22.02 Xoá tài khoản** (bắt buộc với Google Play và App Store khi có đăng ký tài khoản): chặn khi còn booking chưa xong, vé chưa diễn ra, tiền đang giữ hoặc khiếu nại mở (liệt kê từng thứ kèm lối đi); xoá dữ liệu cá nhân, giữ bút toán sổ cái ẩn danh theo yêu cầu kế toán; bài công khai gỡ xuống. Khoá ngay, xoá hẳn sau 30 ngày; đăng nhập lại trong 30 ngày thì khôi phục được (S22.05).
- **S22.03**: ẩn hồ sơ khỏi gợi ý và tìm kiếm (nhiếp ảnh gia vẫn nhận khách cũ), tải bản sao dữ liệu (link tải trong app, 7 ngày; xem câu hỏi 1 kế hoạch S22).

### 3i.6 S23 · Vận hành nội bộ (staff)
- **Vì sao cần**: `resolveDispute`, `executePayout`, hoàn tiền `manual`, duyệt dấu tích xanh, kiểm duyệt báo cáo và hộp thư hỗ trợ đều cần người của nền tảng thao tác (vai trò `admin`, `sales`, có thể `finance`, câu hỏi mở 18).
- **Nền tảng (đã chốt 2026-10-08, câu hỏi mở 22):** dashboard web riêng (Next.js + BFF), vai trò `admin`, `finance`, `support`, `sales`, staff bắt buộc TOTP; xem `2026-10-08-dashboard-web-design.md`. Route web của S23.01–S23.07 do spec màn của từng ticket chốt; tới lúc đó cột Route ghi "nội bộ".
- **Bản điện thoại (đã chốt 2026-12-27, D1b của `2026-10-08-dashboard-web-design.md`, #444):** nhóm màn `/internal/staff…` trong app chỉ để trả lời, kiểm duyệt, tạm giữ khoản chi và khoá tạm; tiền đi, giấy tờ xác minh, khoá hẳn và cấu hình vẫn chỉ ở dashboard. Màn chính là S23.09; mock là các khung `S23.xx-*` trong `docs/design/ui-mock.html`. S23.08 (đăng nhập) và S23.10 trở đi chỉ có trên web.
- **Quy tắc**: mọi quyết định của staff ghi nhật ký kiểm toán (ai, lúc nào, lý do); tiền chỉ di chuyển qua callable phía server, không sửa tay dữ liệu.

## 3j. Loại nhà cung cấp, portfolio album, giải thưởng, hợp đồng và Đăng việc (2026-10-05)

Đặc tả đầy đủ ở [`2026-10-05-provider-types-portfolio-jobs-design.md`](2026-10-05-provider-types-portfolio-jobs-design.md) ("spec 10-05"); màn ở [`screens/portfolio-awards.md`](screens/portfolio-awards.md) và [`screens/jobs.md`](screens/jobs.md). Tóm tắt:

- **Ba loại nhà cung cấp**: Photographer (cá nhân, `individual`), Nhiếp ảnh gia (NAG, `artist`, hạng nâng cấp do server cấp khi có ≥ 3 giải đã duyệt), Studio (`studio`). Chọn Cá nhân / Studio ở S08.01. Dấu: tích xanh tròn, tích vàng tròn, con dấu viền răng cưa tích vàng; NAG và Studio có nhãn chữ.
- **Giải thưởng** (S25, duyệt ở S23.07): danh sách trên hồ sơ, không gắn từng bài; minh chứng riêng tư.
- **Portfolio album** (S24): tab Portfolio có Album / Dòng thời gian; mỗi bài thuộc tối đa một album; S10.01 thay công tắc "Thêm vào portfolio" bằng ô "Album". Bản đầu chỉ ảnh, mô hình chừa `PostMedia` cho video.
- **Hợp đồng đặt lịch kiểu freelancer** (đề xuất, câu hỏi mở 26): trả 100% qua app, thả theo 2 mốc (sau buổi chụp; khi khách duyệt bàn giao hoặc tự duyệt sau 3 ngày), có bàn giao, chỉnh sửa và trễ hạn. Thay "cọc 30% + 70% tại buổi chụp" ở mục 3g khi được chốt.
- **Đăng việc** (S15–S16): khách đăng việc, thợ ảnh báo giá, khách chọn và trả tiền; báo giá thành booking `source = quote` ở `accepted`.
- **Thông báo**: bỏ chuông ở đầu trang, số chưa đọc nằm trên tab Hồ sơ (mục 3d.3, 3h.1).

## 4. Thành phần dùng chung cần viết trước

Đặc tả từng widget (API, biến thể, trạng thái, truy cập, test) ở [`components/shared-components.md`](components/shared-components.md); bảng dưới là danh sách tóm tắt.

Đưa vào `lib/core/widgets/` và export qua `core.dart` (theo quy ước `package:photobooking/...`, không dùng import tương đối).

| Widget | Dùng ở | Ghi chú |
|--------|--------|---------|
| `CtaSurface` | `AppButton`, tab giữa | **Đã có** (mục 1.1) |
| `ScreenCode` | mọi màn | mục 2.1 |
| `VerifiedMark` | S02.02, S03.01, S02.06, S11.02, S12.03 | mục 3d.1 |
| `BadgeChip`, `BadgeTile` | S03.01, S09.01, S03.02, thẻ nhiếp ảnh gia | mục 3d.2; chip tối đa 3 trên thẻ |
| `PhotoCard` | S02.01, S02.03, S10.01 | ảnh 4:5/3:4, pill trái/phải, lớp phủ đáy |
| `PhotographerCard` | S02.01, S02.06 | hero 16:9 + hàng meta + 2 nút |
| `BookingCard` | S05.02, S05.01, S06.01, S07.01 | thumb, tên + gói, ngày giờ, badge; slot hành động dưới |
| `EventCard` | S02.03, S11.01, S12, S02.04 | khối ngày (`DateBlock`), tên, chủ, tag loại, giá, số chỗ, khoảng cách; biến thể "nổi bật" ảnh lớn |
| `BlurScrim`, `ImageBackdrop` | mọi sheet/dialog; S03.01, S11.02, S01.03 | Lớp mờ ảnh (mục 1.2) |
| `AppBottomSheet` | S04.01–S04.03, S05.03, S11.03, S06.03, S04.05, S02.05 | radius 28, tối đa 88% cao, nút chính ở đáy, xác nhận khi đóng với dữ liệu đã nhập |
| `StepProgress` | S04.01–S04.03, S08.01, S12.01, S12.02, S08.05, S08.02 | chỉ báo "n / N" + thanh tiến độ gradient |
| `SkillChip`, `LevelSelector`, `EvidencePicker`, `CompletenessMeter` | S08.02–S08.04 | Chip chọn từ danh mục, chọn mức 3 nấc, chọn ảnh minh chứng, thanh độ khớp hồ sơ |
| `ReasonChips` | S02.01, S02.06 | Lý do gợi ý (tối đa 2 chip), từ `reasons[].text` |
| `AvailabilityCalendar` | S04.02, S06.04, tab Lịch ở S03.01 | 4 trạng thái ngày, ngày chọn tô gradient |
| `StatusTimeline` | S05.02 | 7 bước, bước hiện tại nổi |
| `StatTile` | S06.01, S12.03 | Số lớn (Fraunces, tabular) + nhãn một dòng bên dưới. Ba ô cùng một hàng bằng `IntrinsicHeight` + `Expanded`; nhãn dùng `FittedBox(scaleDown)` để không xuống dòng khi chữ hệ thống phóng 1,3×; nhãn màu `foregroundSecondary` (≥ 4,5:1) |
| `CapacityBar` | S11.02, S12.03 | thanh + chữ "14 / 20 đã đăng ký"; không chỉ dựa vào màu |
| `TicketCard` | S11.04 | thẻ `highlight`, QR (`qr_flutter`), mã vé chọn‑copy được |
| `ContactDial` | S05.02, S11.02 (sau khi có vé), S06.01, S12.03 (bung thành S05.04); S03.01, S11.02 trước khi đặt chỉ là nút chat | Nút gọn; chỉ bung các kênh khi bấm (mục 3b.5). Kênh lấy từ `photographers.contact` (hoặc `customerContact` ở S06.01/S12.03); ẩn kênh không dùng được |
| `PhoneField` | S04.05, S08.05, S09.03, S11.03 | mục 3b.3 |
| `LocationPromptCard` | S02.03 | trạng thái: chưa hỏi, đang hỏi, từ chối |
| `SegmentedTabs` | S03.01, S05.01, S11.04, S06.01, S10.01 | thay cho `seg` của mock |
| `FilterChip` biến thể | S02.01, S02.06, S04.02, S11.01, S02.04 | hai kiểu như mục 1 |

## 5. Đặc tả từng màn

Bảng dưới là bản tóm tắt. **Đặc tả đầy đủ từng màn (mục đích, điểm vào, bố cục, dữ liệu, trạng thái, tương tác, chuỗi hiển thị, sự kiện phân tích, tiêu chí chấp nhận)** nằm trong `docs/superpowers/specs/screens/`; xem `README.md` ở đó để tra theo mã.

Mọi màn dùng chung: loading = skeleton (không spinner chặn > 1 giây); lỗi = thông điệp tiếng Việt + nút thử lại; offline đọc cache, nút ghi bị vô hiệu kèm giải thích; vùng chạm ≥ 48dp, khoảng cách giữa hai vùng chạm ≥ 8dp; chữ hệ thống tới 1,3× không cắt (xuống dòng, không `ellipsis` cho nội dung chính); layout kiểm tra ở 320/360/390/430dp và ≥ 600dp (2 cột cho S02.01, S02.06, S02.03, S11.01, S02.04). Controller là `AsyncNotifier` theo spec gốc; UI không gọi repository trực tiếp.

### Khách

| Mã | Nội dung chính | Trạng thái & ràng buộc | Chấp nhận |
|----|----------------|------------------------|-----------|
| S02.01 | Header chào + chuông + chat; chip danh mục; thẻ ảnh lớn; "Rảnh tuần này" ngang; "Buổi chụp thật" | ✅ Đã xong (#132). Dữ liệu thật: Rảnh tuần này (`stats.nextFreeDate`), giá từ (`startingPrice`), số buổi (`completedCount`). Feed phân trang 20/lần. | Chạm ảnh → S02.02; chạm tên → S03.01; pill "Rảnh T7" hiện đúng ngày thật. |
| S02.02 | Ảnh lớn, tác giả + `VerifiedMark`, mô tả, like/save/vị trí/chia sẻ, gói gắn bài, "Thêm của …" | ✅ Đã xong (#132). Đếm thích/lưu thật (`likeCount`, `saveCount`), lạc quan + hoàn tác khi lỗi. Bài `real_shoot` hiện "Chụp bởi … · gói …". | "Đặt gói này" mở S04.01 đã chọn gói (bỏ bước 1); thiếu SĐT → S04.05 trước. |
| S03.01 | Hero, avatar, tên + `VerifiedMark`, thống kê, bio, **hàng huy hiệu** (+ "Xem tất cả" → S03.02), tab Portfolio/Gói/Lịch/Đánh giá; nút cố định gồm nút **Nhắn tin hỏi trước** (biểu tượng chat, mở chat `inquiry`) + **Đặt lịch** | Tab Lịch dùng `AvailabilityCalendar` chỉ đọc. Chưa có đánh giá → empty có chữ rõ. Chưa có huy hiệu → ẩn hàng. | Nút chat mở chat hỏi trước (không có gọi/Zalo/WhatsApp trước khi đặt); "Đặt lịch" mở S04.01 (qua S04.05 nếu thiếu SĐT). |
| S02.06 | Chip lọc đã điền (khu vực, ngày, dịch vụ, giá, % cà chua), đếm kết quả, danh sách `PhotographerCard` (tên + `VerifiedMark`, tối đa 2 huy hiệu) | ✅ Đã xong (#132). Chỉ thợ nhận đơn (`acceptingOrders == true`), pool 10 phút, `LocalRecommender` dự phòng. | "Đặt T7" mở S04.02 với ngày và dịch vụ sẵn (qua S04.05 nếu thiếu SĐT). |
| S04.01 | Chọn gói (thumb, mô tả, giá); tổng tiền trên nút | Bước 3 Địa điểm: bản đồ nhỏ + ô địa chỉ, mặc định từ lọc. Đóng sheet khi đã chọn → hỏi xác nhận. | Chuyển bước giữ lựa chọn khi quay lại. |
| S04.02 | Lưới tháng 4 trạng thái; chip giờ theo `durationMinutes`; gợi ý giờ của nhiếp ảnh gia | Ngày "Chờ" xem được, không chọn được. Kiểm tra lại availability khi vào bước 4. | Ngày bị chiếm → lỗi `day_taken`, quay S04.02 với ngày gạch. |
| S04.03 | Tóm tắt booking, hàng **Ghi chú + SĐT của bạn** (lấy từ hồ sơ, sửa được), bảng tiền hai hàng ("Gói {tên}", "Thanh toán 100%"), một dòng chữ phụ về giữ tiền và huỷ, chọn phương thức (Chuyển khoản QR chọn sẵn · MoMo · ZaloPay) | Nút "Thanh toán {số tiền}" loading + vô hiệu mọi điều khiển khi đang gọi `createPayment`. SĐT sai/thiếu → lỗi dưới ô, không gọi `createPayment`. | Thành công sang S04.04; client không tin redirect, chờ `bookings.status`. |
| S04.04 | Chuyển khoản QR: QR, số tiền, "{tên} · {gói}" + badge "Chờ thanh toán", `CountdownPill` "Còn mm:ss", ngân hàng / số tài khoản / nội dung `PB XXXXXX` + "Sao chép", "Tạo QR mới" + "Mở app ngân hàng". Ví: vòng chờ "Đang chờ xác nhận", "Kiểm tra lại" + "Mở lại {ví}" | Hiện ngay sau `createPayment`. Hết 15 phút: QR mờ "QR đã hết hạn", chỉ còn "Tạo QR mới" (tối đa 3 khoản mỗi booking). Sau `payableUntil` booking `draft` bị dọn → "Yêu cầu đã hết hạn" + "Đặt lại". | "Kiểm tra lại" (ví) gọi `checkPayment` hỏi cổng; `requested` → tự chuyển S05.02. Bản thử có "Giả lập chuyển khoản". |
| S05.02 | Toast "Đã thanh toán {số tiền}, tiền được giữ an toàn.", `BookingCard`, `StatusTimeline`, hàng hai nút "Nhắn tin" + `ContactDial` "Liên hệ", nút chữ Huỷ; "Đổi lịch" nằm trong menu `…` ở thanh trên | Một màn cho mọi trạng thái; hành động hiện theo trạng thái. Hôm diễn ra: nút "Chỉ đường". | "Liên hệ" bung S05.04; huỷ mở S05.03 kèm số tiền hoàn. |
| S05.03 | Bảng hoàn tiền (tính trên số đã trả), dòng áp dụng nổi bật, số tiền nhận lại, lý do, Giữ lịch / Huỷ | Lý do mặc định "Đổi kế hoạch". Nút đỏ chỉ trong sheet này. | Sau huỷ: `cancelled`, toast, availability được nhả. |
| S07.01 | Thanh ngữ cảnh booking, hành động nhanh, bong bóng, ô nhập + gửi + ảnh | Realtime qua snapshot; gửi lỗi → thử lại tại chỗ. Tin `system` cho đổi lịch. | Gửi ảnh nén 1280px q75, bỏ EXIF (`ImagePurpose.chat`, #147). |
| S05.05 | `VerdictPad` cà chua/gạch (1–10 hit; gạch kèm lý do), nhận xét (bắt buộc), lưới chọn ảnh chia sẻ (≤ 10) | Chưa chọn ảnh: một nút "Gửi đánh giá"; có ảnh: "Chỉ đánh giá" + "Gửi & chia sẻ n ảnh". Chỉ mở khi `isReviewable` (hiện `completed`), đã đánh giá thì xem lại (`reviewedAt`). | Tạo `reviews/{bookingId}` (doc id theo `reviewDocId`) + post `real_shoot`; booking không đổi `status`; có thể kích hoạt huy hiệu. |
| S02.03 | Ô tìm kiếm; nhóm Dịch vụ/Địa điểm/Phong cách/Thợ ảnh; **thẻ "Sự kiện gần bạn"** xin vị trí; section Sự kiện chụp ảnh | ✅ Đã xong (#132). Ô tìm kiếm dẫn sang S02.07; ô ảnh có số gói thật (`catalog/explore`); vị trí chưa hỏi (thẻ) / đã cho phép / từ chối. | Chỉ bấm "Cho phép" mới hiện hộp thoại quyền; "Xem tất cả" → S11.01. |
| S02.07 | Tìm kiếm: ô gõ trực tiếp + phân nhóm Dịch vụ/Phong cách/Địa điểm/Thợ ảnh | ✅ Đã xong (#132). Gõ không dấu ra có dấu, lọc pool thợ ảnh nhận đơn, chuyển tiếp sang S02.06 hoặc S03.01. | Tìm tức thì với debounce 250ms; kết quả rỗng có nút "Xem tất cả thợ ảnh". |
| S05.01 | `SegmentedTabs` Sắp tới / Đang chờ / Đã xong; `BookingCard` có hành động | Empty mỗi nhóm có hành động riêng. Đã xong chưa review: nút "Đánh giá". | Chạm card → S05.02. |
| S02.04 | Dòng "Quanh Quận 1 · vị trí gần đúng" + Đổi, chip bán kính/thời gian, thẻ sự kiện nổi bật, danh sách sắp theo khoảng cách | Không có sự kiện trong bán kính → gợi ý tăng bán kính hoặc tạo sự kiện (NAG). Khoảng cách làm tròn 0,1 km. | Đổi khu vực → S02.05; chạm thẻ → S11.02. |
| S02.05 | Sheet chọn quận/thành phố (radio), "Mở Cài đặt để bật vị trí" (chỉ khi từ chối vĩnh viễn), "Dùng khu vực này" | Nhớ khu vực lần trước. Đóng không chọn = giữ trạng thái cũ. | Lưu khu vực ở máy; S02.06, S11.01 dùng chung. |
| S05.04 | `ContactDial` đã bung **sau khi đã đặt**: khay phía trên nút với ba biểu tượng tròn xếp ngang (Gọi, Zalo, WhatsApp), mỗi biểu tượng có nhãn chữ; Zalo và WhatsApp dùng đúng biểu tượng của hãng (mục 3b.6) | Chỉ có khi booking/vé đã mở khoá liên hệ (mục 3b.1); trước đó S03.01/S11.02 chỉ có nút chat hỏi trước. Mặc định chỉ thấy nút nhỏ. Chỉ kênh nhiếp ảnh gia bật và máy mở được; còn một kênh thì bấm nút mở thẳng. Mỗi lựa chọn gọi `getContactLink` rồi mở ứng dụng ngoài. | Gọi mở trình quay số với số đúng; Zalo/WhatsApp mở đúng cuộc trò chuyện; chưa mở khoá thì không có kênh nào ngoài chat. |
| S04.05 | `PhoneField` (+84), hai công tắc cho phép Zalo/WhatsApp, ghi chú riêng tư, "Lưu và tiếp tục" | Lưu vào `users/{uid}/private/contact`. Hợp lệ mới bật nút. Đóng sheet = huỷ đặt lịch, quay lại màn trước. | Lưu xong quay lại đúng bước qua `returnTo`; hồ sơ có số thì sheet không hiện nữa. |
| S03.02 | Tiêu đề "Huy hiệu" + đếm đã đạt; nhóm "Từ đánh giá" và "Từ hệ thống"; `BadgeTile` (biểu tượng, tên, điều kiện); của mình có huy hiệu chưa đạt (mờ) + tiến độ | Của người khác: chỉ huy hiệu đã đạt, ẩn tiến độ. Chưa có huy hiệu: empty nêu huy hiệu gần nhất có thể đạt. Chạm ô → sheet nhỏ nêu điều kiện, ngày đạt. | Tiến độ khớp `badgeProgress`; huy hiệu mới đạt có chấm "Mới" đến lần mở kế tiếp. |

### Sự kiện

| Mã | Nội dung chính | Trạng thái & ràng buộc | Chấp nhận |
|----|----------------|------------------------|-----------|
| S11.01 | AppBar + biểu tượng lịch; chip loại; thẻ nổi bật; danh sách `EventCard`; sắp xếp "Sớm nhất / Gần tôi" | Chỉ `open/full`. Hết chỗ vẫn hiện, ghi "Hết chỗ" bằng chữ. Empty: "Chưa có sự kiện" + (NAG) nút "Tạo sự kiện". | Lọc theo loại giữ khi quay lại; tablet 2 cột. |
| S11.02 | Ảnh bìa, tag loại, tên (Fraunces), `SegmentedTabs` **Thông tin / Timeline / Nhóm chat** (tab Nhóm chat chỉ mở cho thành viên; người khác thấy khoá và lý do), chủ sự kiện + `VerifiedMark` + nút **Nhắn tin hỏi trước** (sau khi có vé: `ContactDial`), ngày giờ (thêm vào lịch), địa điểm + điểm hẹn, `CapacityBar`, mô tả; thanh dưới giá + "Đăng ký tham gia" | `full`/`closed`/`cancelled`: nút thành trạng thái chữ. Đã đăng ký: nút thành "Xem vé" → S11.04. Chủ xem: nút "Quản lý" → S12.03. | Deep link `/e/:id` mở được sau khi qua login (giữ `from`). |
| S11.03 | Stepper số vé (1–4), họ tên, SĐT, bảng tiền, chính sách huỷ, MoMo/VNPay, nút thanh toán | Giữ chỗ 10 phút có đếm ngược. Không thu phí: bỏ cổng, nút thành “Xác nhận đăng ký”. `sold_out` → quay S11.02. Họ tên, SĐT lấy sẵn từ hồ sơ; thiếu SĐT → S04.05. | Thanh toán xong → S11.04 với vé mới. |
| S11.04 | `SegmentedTabs` Buổi chụp / Vé sự kiện; `TicketCard` (QR, mã vé, Chỉ đường, Thêm vào lịch); Huỷ vé; vé chờ thanh toán | Vé sắp diễn ra là thẻ `highlight`. Huỷ vé cần xác nhận, hiện số tiền hoàn. Vé đã qua mờ, không QR. | QR chứa `ticketCode`; mã chọn‑copy được. |

### Nhiếp ảnh gia

| Mã | Nội dung chính | Trạng thái & ràng buộc | Chấp nhận |
|----|----------------|------------------------|-----------|
| S06.01 | Buổi hôm nay (thẻ `highlight`), Yêu cầu mới (Nhận · đếm ngược / Từ chối), hàng KPI (`StatTile` ×3: Tháng này · **Đang giữ** · Buổi sắp tới; số lớn ở trên, nhãn một dòng bên dưới, cùng một hàng và cao bằng nhau; chạm ô "Đang giữ" → S06.05), section **Sự kiện của tôi**; thẻ yêu cầu có `ContactDial` liên hệ khách khi đã cọc | Đếm ngược theo `acceptDeadline`; hết hạn → thẻ biến mất, toast. Số khách chỉ hiện sau cọc (mục 3b.1). | Nhận → `accepted` + mở chat; Từ chối → S06.03. |
| S06.04 | Chọn tháng, lưới 4 trạng thái, chú giải, danh sách buổi trong ngày, "Đánh dấu nghỉ" | Chạm ngày trống → `off` (hoàn tác bằng snackbar). Ngày có sự kiện hiện chấm riêng và mở S12.03. | Khách thấy cùng trạng thái ở S04.02. |
| S10.01 | `SegmentedTabs` **Bài đăng / Sự kiện**; Bài đăng: lưới ảnh (≤ 10), mô tả, gói (bắt buộc), địa điểm, phong cách, "Thêm vào portfolio". Sự kiện: chuyển sang S12.01 | Thiếu gói → nút Đăng vô hiệu và lỗi dưới trường. Nháp tự lưu cục bộ. | Đăng xong về S02.01 với bài mới ở đầu. |
| S06.02 | Empty "Buổi chụp tiếp theo bắt đầu từ đây" + một hành động nuôi vòng lặp | Chọn câu và hành động theo số ảnh portfolio hiện có. | Nút dẫn tới S10.01. |
| S06.03 | Lý do (radio, bắt buộc), thông báo hoàn cọc, Quay lại / Từ chối | Nút đỏ chỉ sáng sau khi chọn lý do. | `declined` + hoàn cọc 100%; khách nhận push kèm lý do. |
| S08.01 | `StepProgress` bước 1 (giới thiệu) và 2 (gói: danh sách gói, form thêm gói) | Cần ≥ 1 gói mới sang bước 3 (kỹ năng). Chưa xong thì không đổi được vai trò (chặn ở nút "Chuyển qua chế độ nhiếp ảnh" của S09.02). | Sang S08.02. |
| S08.02 | `StepProgress` 3/4; thể loại (chip, tối đa 6), mức độ từng thể loại (`LevelSelector`), thanh độ khớp, dòng minh chứng | Mức "Chuyên sâu" tối đa 3 và cần ≥ 1 ảnh minh chứng (S08.04). Lưu nháp tự động. Thoát giữa chừng hỏi lưu nháp. | Ít nhất 1 thể loại mới sang S08.05; `skills.completeness` do Function tính sau khi lưu; S08.02 hiện số đó ở lần mở sau. |
| S08.03 | Cùng màn S08.02, phần cuộn: phong cách, kỹ năng thêm, ngôn ngữ, khách phù hợp, số năm kinh nghiệm | Giới hạn theo mục 3e.2; ít nhất 1 ngôn ngữ. | Giá trị lưu đúng id trong `taxonomy`. |
| S08.04 | Sheet chọn 1–3 ảnh portfolio làm minh chứng cho một thể loại, bộ đếm "n / 3" | Chỉ hiện bài của chính mình; chưa có bài nào → empty nêu "Đăng bài trước" kèm nút tới S10.01. | Lưu `evidencePostIds`; ảnh minh chứng hiện huy hiệu nhỏ trên thẻ ở S03.01. |
| S08.05 | `StepProgress` 4/4; khu vực phục vụ, SĐT bắt buộc, ba công tắc kênh (Gọi, Zalo, WhatsApp kèm số riêng) | Cần ≥ 1 SĐT hợp lệ; WhatsApp bật mà để trống thì dùng SĐT chính nếu hợp lệ quốc tế, không thì báo lỗi. | Hoàn tất → `onboardingComplete = true`, ghi `photographers/{uid}.contact`. |
| S12.01 | `StepProgress` 1/2; ảnh bìa 16:10, tên (bắt buộc), loại (chip đơn), mô tả | Nháp tự lưu mỗi lần đổi bước; "Quay lại" khi có dữ liệu → hỏi lưu nháp. | Sang S12.02 giữ dữ liệu. |
| S12.02 | Ngày, giờ bắt đầu/kết thúc, sức chứa, địa điểm, giá, hạn đăng ký, thẻ **xem trước** (`EventCard`), Lưu nháp / Đăng sự kiện | Kiểm tra: `endAt > startAt`, `startAt` ở tương lai, `capacity ≥ 1`, `price ≥ 0` (0 = không thu phí), hạn đăng ký ≤ `startAt`, ngày chưa bị `booked`. Lỗi dưới từng trường, có tóm tắt lỗi khi submit thất bại. | Đăng xong: toast, mở S12.03. Sự kiện hiện ở S11.01/S02.03 ngay. |
| S12.03 | `EventCard`, KPI (đăng ký/sức chứa, doanh thu, ngày còn lại), danh sách người tham gia kèm trạng thái và `ContactDial` từng người, "Nhắn nhóm", "Quét mã check‑in", "Huỷ sự kiện" | Quét QR (`mobile_scanner`) gọi `checkInRegistration`; đã check‑in → báo rõ. Huỷ mở sheet xác nhận nêu số vé và tổng tiền sẽ hoàn. | Check‑in cập nhật dòng tương ứng trong < 2 giây. |

| S06.05 | Ba ô `StatTile` (Đang giữ · Chờ chi trả · Đã nhận), danh sách khoản thu theo booking/sự kiện kèm trạng thái tiền (Đang giữ, Chờ chi trả, Đã chuyển, Đang khiếu nại), thẻ "Tài khoản nhận tiền" (ngân hàng •••• 4 số) | Thiếu tài khoản nhận tiền → dải nhắc "Thêm tài khoản để nhận tiền" (→ S06.06). Chỉ khoản của chính mình. | Số khớp sổ cái (mục 3g.5); khoản đang khiếu nại hiện lý do tạm giữ. |
| S06.06 | Chọn ngân hàng, số tài khoản, tên chủ tài khoản (tự điền theo tra cứu nếu có), xác nhận | Số tài khoản chỉ lưu mã hoá và hiện che ("•••• 3456"); đổi tài khoản cần xác nhận lại mật khẩu/OTP khi có. | Tài khoản hợp lệ mới bật nút; chi trả dùng tài khoản đang bật. |

| S11.05 | Tên sự kiện + `SegmentedTabs` Thông tin / **Timeline** / Nhóm chat; chip hashtag `#PhotoWalkPhoCo1020` + số bài; lưới masonry 2 cột bài viết (tác giả phủ chữ); thanh dưới "Đăng ảnh với #hashtag" | Mọi người xem; nút đăng chỉ cho người tham gia/chủ/staff; bài `pending` chỉ chủ/staff thấy ở tab "Chờ duyệt"; empty "Chưa có ảnh, hãy là người đầu tiên"; tải theo trang 20. | Bài có hashtag trong chú thích tự xuất hiện trong vài giây; chủ sự kiện ẩn được bài; chạm bài → S02.02 kèm chip sự kiện. |
| S11.06 | Tên sự kiện + "n thành viên"; tin ghim ở đầu; danh sách tin (tên người gửi hiện trên tin của người khác); ô nhập (ảnh, vị trí) | Chỉ thành viên vào; hết hạn → chỉ đọc kèm dải "Nhóm đã đóng"; điều hành có menu (ghim, xoá, tắt tiếng, gỡ); tin mới theo thời gian thực. | Vé `paid` tự vào nhóm; vé hoàn thì bị gỡ; không thấy số điện thoại của nhau; "Nhắn nhóm" ở S12.03 hiện ở đây dạng tin ghim. |

### Đã có (S01.03, S01.05, S09.01, S09.02)

Thay đổi: **S09.01 thành danh sách bài đăng của chính người dùng** (cả khách lẫn nhiếp ảnh gia: lưới 3 cột, chip lọc theo loại `work` / `real_shoot` / `event_share`, hàng số bài đăng · đang theo dõi · đã lưu, **hàng huy hiệu** → S03.02). **Đổi chế độ và đăng xuất chuyển sang S09.02**, cùng các hàng "Số điện thoại" (→ S04.05), "Kỹ năng" (→ S08.02) và "Xem hồ sơ công khai"; S09.02 có thêm "Kiểu nút chính" (**đã làm**), công tắc debug "Hiện mã màn hình" (mục 2.1), giao diện và kiểu nút dạng `SegmentedTabs`. S09.03 Sửa hồ sơ thêm `PhoneField`; hồ sơ nhiếp ảnh gia có hàng "Kỹ năng" mở S08.02.

## 6. Thứ tự triển khai

Giữ khung sub‑project của spec gốc, thêm **3b**. Mỗi bước: kế hoạch ngắn → code → test → review.

| Bước | Nội dung | Màn |
|------|----------|-----|
| 0 | `ScreenCode` + `screen_codes.dart` + công tắc debug; áp mã lên màn hiện có | — |
| 1 | Widget dùng chung ở mục 4 (kèm golden sáng/tối, chữ 1,3×), gồm `VerifiedMark` | — |
| 2 | Hồ sơ nhiếp ảnh gia, thiết lập, lịch, **liên hệ và SĐT**, **kỹ năng** | S03.01, S06.04, S08.01, S05.04, S04.05, S08.05, S08.02–S08.04, S09.03 |
| 3 | Nội dung và khám phá, **vị trí** | S02.01, S02.02, S02.06, S02.03, S10.01, S02.04, S02.05 |
| 3r | **Dịch vụ gợi ý** v1: `services/recommender`, hàm `recommend`/`recommendFeedback`, `RecommendationRepository` (+ `LocalRecommender`) | dùng ở S02.01, S03.01, S02.06 |
| 3b | **Sự kiện**: model, repo, rules, Functions, màn khách, màn NAG | S11.01–S11.04, S12 |
| 4 | Đặt lịch, thanh toán, chat (có chặn `phone_required`) | S04.01–S04.04, S05.02, S05.03, S07.01, S05.01 |
| 5 | Công việc | S06.01, S06.02, S06.03 |
| 6 | Hậu buổi chụp và **huy hiệu** (cần đánh giá để tính) | S05.05, S03.02 |

Lý do đặt 3b sau 3: sự kiện dùng lại hồ sơ nhiếp ảnh gia, `EventCard` cùng họ với `PhotoCard`, vị trí ở bước 3, và luồng thanh toán MoMo/VNPay của bước 4. Để không chặn nhau, 3b dùng cổng thanh toán giả (Function mock trả `paid`); bật cổng thật khi bước 4 xong.

## 7. Kiểm thử bổ sung

- **Unit**: tính hoàn vé theo thời điểm; `registerEvent` không bán quá `capacity` khi nhiều yêu cầu đồng thời (emulator, chạy song song); `releaseExpiredHolds`; sinh `ticketCode` không trùng; validate form S12.02; **chuẩn hoá và kiểm tra số điện thoại** (ví dụ hợp lệ/không hợp lệ: `0903123456`, `+84 903 123 456`, `090312345`, `0123456789`); dựng URL `tel`/`zalo.me`/`wa.me`; máy trạng thái quyền vị trí (chưa hỏi, cho phép, từ chối, từ chối vĩnh viễn, dịch vụ tắt), geohash lân cận và khoảng cách; **luật huy hiệu** (đạt ngưỡng, dưới `minSample`, bị gỡ khi chỉ số tụt, trao không trùng).
- **Gợi ý**: `LocalRecommender` và `RemoteRecommendationRepository` cùng qua bộ test hợp đồng; test `rules-v1` với tập nhiếp ảnh gia mẫu (thể loại, ngày, ngân sách) kiểm thứ tự và lý do; lọc ngày kín; MMR giữ đa dạng; dịch vụ chậm quá 800 ms thì ứng dụng dùng dự phòng; validate lược đồ `skills` (giới hạn số lượng, id lạ, mức 3 thiếu minh chứng).
- **Rules**: client không ghi `registeredCount/heldCount/status/ticketCode/checkedInAt`; khách khác không đọc registration người khác; chỉ chủ sửa sự kiện của mình; **`users/{uid}/private/contact` và `badgeProgress` chỉ chủ đọc/ghi**; `users/{uid}/badges` client không ghi; `customerContact` chỉ ghi bởi Function và chỉ hai bên đọc; `transitionBooking` từ chối `phone_required`.
- **Widget/golden**: `StatTile` (ba ô 320dp, chữ 1,3×: không tràn, nhãn một dòng), `EventCard`, `TicketCard`, `CapacityBar`, `StepProgress`, `ScreenCode`, `ContactDial` (bung/đóng, một kênh, giảm chuyển động), `PhoneField`, `LocationPromptCard`, `VerifiedMark`, `BadgeChip`, `BadgeTile` (sáng/tối, chữ 1,3×, 320dp). **Đã có**: `CtaSurface` (gradient sáng/tối, kiểu avatar) và `ButtonStyleController`.
- **Integration (emulator)**: tạo sự kiện → khách đăng ký → thanh toán giả → vé → check‑in; hết chỗ; hết hạn giữ chỗ; chủ huỷ hoàn mọi vé; khách chưa có SĐT bị chặn rồi đặt được sau khi thêm; hoàn thành booking và review kích hoạt huy hiệu.
- **Thủ công**: checklist ui‑ux‑pro‑max — tương phản ≥ 4,5:1 cả hai theme và với mọi ảnh avatar (thử ảnh trắng, đen, nhiều màu), tích xanh và huy hiệu không chỉ dựa vào màu (có nhãn đọc màn hình), `reduced motion`, focus rõ, vùng chạm ≥ 48dp; thử mở Zalo/WhatsApp trên máy có và không có app; thử từ chối quyền vị trí hai lần.

## 8. Câu hỏi mở

1. **Ai tạo sự kiện?** (đã chốt): nhiếp ảnh gia, hoặc tài khoản `admin`/`sales` của ứng dụng (mục 3.6). Khách và tổ chức bên ngoài (CLB, trường) không tạo trong v1.
2. **Hoàn vé** (đã chốt): huỷ trước 48 giờ hoàn 100%, sau đó không hoàn; chủ huỷ hoàn 100%. O4 (2026-10-06): khách vẫn huỷ được vé trả tiền trong 48 giờ cuối, không hoàn; chỗ được nhả, tiền vé vẫn treo và chuyển cho chủ sự kiện sau sự kiện như dự kiến (chủ huỷ sự kiện sau đó thì hoàn cả khoản này).
3. **Tiền vé và cọc** (đã chốt): treo ở nền tảng, chỉ chuyển cho nhiếp ảnh gia / chủ sự kiện sau khi hoàn thành (mục 3g). Còn mở: độ dài cửa sổ khiếu nại (đề xuất 24 giờ) và số ngày tối đa từ lúc hoàn thành tới lúc chi trả.
4. **Quyền riêng tư số của khách**: đề xuất chỉ hiện sau cọc và xoá khỏi `customerContact` 30 ngày sau hoàn thành. Có cần giữ lâu hơn (bảo hành ảnh, tranh chấp)?
5. **Liên hệ ngoài app** (đã chốt): gọi/Zalo/WhatsApp chỉ mở sau khi đã đặt; trước đó chỉ có chat hỏi trước trong app (mục 3b.1). Còn mở: sau `completed` giữ kênh mở bao lâu (đề xuất 30 ngày).
6. **Xác minh SĐT** (làm sau): dùng Firebase Phone Auth (OTP SMS, có chi phí SMS ở VN) hay xác minh qua Zalo? Quyết định trước khi mở rộng để tránh đổi cấu trúc dữ liệu.
\1 (đã được xác nhận) Còn mở: có cần lọc từ khoá (số điện thoại, "chuyển khoản") trong tin hỏi trước để chống lách nền tảng không?
8. **Nhắn nhóm** ở S12.03: thông báo một chiều (đề xuất) hay phòng chat nhóm?
9. **Ảnh avatar làm nút** (đã chốt): chỉ dùng avatar, không cho chọn ảnh khác. Hiệu ứng mờ ảnh dùng cho modal và trang giới thiệu (mục 1.2).
10. **Huy hiệu**: danh mục khởi đầu ở mục 3d.2 có đủ không, ai duyệt thêm/bớt (admin trong console hay màn riêng)? Huy hiệu của khách có công khai không (đề xuất: công khai trên hồ sơ, chỉ khi khách bật)? Có cấp bậc (đồng, bạc, vàng) cho huy hiệu số lượng không?
15. **Biểu tượng Zalo/WhatsApp**: bản Simple Icons dùng tạm cho dev. Cần lấy tài nguyên chính thức của hai hãng và xác nhận điều khoản dùng thương hiệu trước khi phát hành.
16. **Hỏi trước sự kiện của nền tảng** (đã chốt O2, 2026-10-06): không có chat hỏi trước; S11.02 hiện FAQ do staff nhập và một email hỗ trợ cố định cho tới khi có S23.06. Còn mở: địa chỉ email hỗ trợ (dòng email ẩn cho tới khi có).
21. **Kiểm duyệt timeline và nhóm chat**: ai chịu trách nhiệm nội dung (chủ sự kiện, staff), có cần bộ lọc ảnh nhạy cảm tự động và nút báo cáo gửi về đâu? Bài của người ngoài chờ duyệt có làm chủ sự kiện quá tải không (đề xuất: bật tự duyệt theo người theo dõi)?
17. **Tạo hộ nhiếp ảnh gia** (đã chốt O1, 2026-10-06): bắt buộc nhiếp ảnh gia đồng ý trong 24 giờ (`hostConsent`), xem mục 3.6. Còn làm sau: ô chọn nhiếp ảnh gia cho staff ở S12.01.
18. **Đã chốt 2026-10-08** (`2026-10-08-dashboard-web-design.md` §4): có vai trò `finance` (chỉ màn tiền), thêm `support`; màn tiền là S23.02/S23.03 trên dashboard web. Bản cũ: **Quản trị chi trả**: bảng điều khiển duyệt lô chi trả, khiếu nại và đối soát cổng nằm ở đâu (web nội bộ riêng, Firebase console + callable tạm thời)? Có cần vai trò `finance` ngoài `admin`/`sales`?
19. **Đã chọn hướng 2026-10-06** (spec thanh toán §1, §11): mô hình A1, chờ luật sư xác nhận. Bản cũ: **Pháp lý giữ tiền hộ**: tham vấn xem mô hình treo tiền có cần giấy phép trung gian thanh toán hay đi qua cổng có sản phẩm ký quỹ; quyết định trước khi bật cổng thật.
20. **Phần không hoàn khi huỷ muộn** (50% hoặc 100% giữ lại): giả định chuyển cho nhiếp ảnh gia như bồi thường; xác nhận hoặc cho nền tảng giữ một phần.
11. **Kỹ năng và gợi ý**: danh mục khởi đầu (3e.2) có đủ cho thị trường Việt Nam không, ai duy trì `taxonomy`? Có cho nhiếp ảnh gia tự đề xuất kỹ năng mới không (qua duyệt)?
12. **Sở thích của khách**: có thêm câu hỏi khởi đầu "Bạn cần chụp gì?" (và ngân sách, phong cách) để bớt phụ thuộc tín hiệu ngầm không?
13. **Hạ tầng gợi ý** (đề xuất, cần xác nhận): làm theo hai giai đoạn ở mục 3e.4, bắt đầu bằng `recommender-core` trong hàm `recommend`, tách Cloud Run khi chạm ngưỡng.
22. **Đã chốt 2026-10-08** (`2026-10-08-dashboard-web-design.md`): web nội bộ riêng (2026-12-27, D1b: thêm bản điện thoại giới hạn trong app, #444); giấy tờ xác minh và bằng chứng khiếu nại chỉ `admin` và `support` xem, qua URL ký 5 phút có ghi nhật ký. Bản cũ: **Công cụ vận hành (S23)**: web nội bộ riêng hay chế độ staff trong app? Ai được thấy giấy tờ xác minh và bằng chứng khiếu nại?
23. **Đã chốt 2026-10-06** (spec xác minh): có phí, bỏ ngưỡng thành tích. Bản cũ: **Điều kiện dấu tích xanh (S21.02)**: ngưỡng đề xuất ở mục 3i.4 có hợp lý không? Có thu phí xác minh không?
24. **Đã chốt 2026-10-07** (plan #144): giữ booking và liên hệ qua hỗ trợ (không tự ý huỷ để tránh mất tiền/thiệt hại bên còn lại); chat 1‑1 và thông tin liên lạc ngoài bị khoá. Bản cũ: **Chặn khi đang có booking (S20)**: đề xuất giữ booking và liên hệ qua hỗ trợ; hay cho huỷ không mất cọc?

25. **Xoá tài khoản (S22.02)**: thời gian lưu sổ cái ẩn danh và bài công khai (gỡ ngay hay sau 30 ngày cho phép khôi phục)? Đã chốt 2026-10-07: 30 ngày.
26. **Hợp đồng kiểu freelancer** (spec 10-05 mục 4): trả 100% qua app theo 2 mốc thay cho cọc 30%? Tỉ lệ mốc, số ngày tự duyệt, cách bàn giao (link ngoài hay lưu trên app), hoa hồng. Chi tiết ở câu hỏi mở 3–7 của spec 10-05.
27. **Hạng NAG** (spec 10-05 mục 2.3): ngưỡng 3 giải đã duyệt, có tính trọng số theo kết quả hay cấp cuộc thi không?
28. **Chip lọc "Loại"** ở S02.06 (Photographer / Nhiếp ảnh gia / Studio): có cần không?
14. Giữ nguyên các câu hỏi mở 1–4 của spec gốc (cổng thanh toán, admin, tỉ lệ cọc, tên/applicationId).
