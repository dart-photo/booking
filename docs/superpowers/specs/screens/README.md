# Đặc tả từng màn hình

Chi tiết cho mọi màn `S01–S17`, `S24`, `S25`, `S27`, `S29`, `S30` của spec `../2026-10-01-remaining-screens.md` (gọi là "spec chính"). Mock hi‑fi: https://claude.ai/artifact/LptNpoqnt5KjQ5tUaPjYDM (bật "Debug" để thấy mã; thêm `#S05.05` vào link để nhảy tới màn). Widget dùng chung có tài liệu riêng ở `../components/shared-components.md`.

## Mục lục

| Tệp | Màn |
|-----|-----|
| [discovery.md](discovery.md) | S02.01 Trang chủ · S02.02 Chi tiết ảnh · S03.01 Hồ sơ nhiếp ảnh gia · S02.06 Tìm thợ ảnh · S02.03 Khám phá · S02.04 Khám phá đã bật vị trí · S02.05 Chọn khu vực |
| [booking.md](booking.md) | S04.01–S04.03, S04.06 Đặt lịch · S04.04 Chờ thanh toán · S05.02 Chi tiết booking · S05.03 Huỷ booking · S07.01 Hội thoại · S05.01 Danh sách đặt lịch · S05.04 Liên hệ · S04.05 Thêm số điện thoại |
| [events.md](events.md) | S11.01 Danh sách sự kiện · S11.02 Chi tiết · S11.03 Đăng ký · S11.04 Vé · S12.01, S12.02 Tạo sự kiện · S12.03 Quản lý sự kiện |
| [photographer.md](photographer.md) | S06.01 Công việc · S06.04 Lịch · S10.01 Đăng bài · S06.02 Empty Công việc · S06.03 Từ chối · S08.01 Thiết lập hồ sơ · S08.05 Khu vực & liên hệ · S08.02–S08.04 Kỹ năng · S08.06, S08.07 Dịch vụ đi kèm · S08.08–S08.10 Gói, bảng giá theo ngày và ngày đặc biệt (spec 11-04) |
| [portfolio-awards.md](portfolio-awards.md) | Thay đổi ở S02.06, S03.01, S08.01, S09.01, S10.01 · S24.01–S24.05 Portfolio album · S25.01–S25.02 Giải thưởng & hạng NAG (spec 10-05) |
| [jobs.md](jobs.md) | S15.01–S15.04 Đăng việc · S16.01–S16.03 Nhận việc đăng (spec 10-05) |
| [instant.md](instant.md) | Chụp ngay phía thợ: S14.01 Live Shutter · S14.02 Lời mời · S13.04 Đã match · S14.03 Việc chụp ngay · S13.08 Huỷ việc · thẻ ở S06.01 (#140); phía khách S13 (chỗ dành cho plan khách) |
| [spots.md](spots.md) | S29.01–S29.06 Điểm chụp đang hot; S29.07–S29.11 chỗ đứng chụp và công cụ thu thập nội bộ (spec 12-01, #362); S29.12–S29.13 check-in: dòng thời gian và bản đồ mật độ (spec 12-12, be#64); S29.07 dẫn đường trong app, S29.15–S29.16 góp đường đi (spec 12-22 sửa 12-27, be#194; S29.14 đã bỏ 2026-12-27) · thay đổi ở S02.01, S02.03, S04 (đặt từ điểm), S06.01, S10.01, S12.01 (spec 10-08) |
| [saved-following.md](saved-following.md) | S19.01 Đã lưu (bài đăng & nhiếp ảnh gia) · S19.02 Đang theo dõi · S19.03 Người theo dõi |
| [disputes-help.md](disputes-help.md) | S18.01 Mở khiếu nại · S18.02 Chi tiết khiếu nại · S18.03 Trợ giúp & chat hỗ trợ |
| [report-block.md](report-block.md) | S20.01 Báo cáo (sheet) · S20.02 Danh sách đã chặn · S20.03 Vi phạm của tôi (spec 12-01, be#84) · Menu "…" (S20.01-menu) · Chặn từ tin nhắn (S20.01-message) · Màn hình bị chặn (S03.01-blocked, S07.01-blocked) (spec 10-07 #144) |
| [recruit.md](recruit.md) | S27.01 Tin tuyển · S27.02 Chi tiết tin · S27.03 Ứng tuyển · S27.04 Đăng / sửa tin · S27.05 Tin của studio và ứng viên · S27.06 Cộng tác (studio, thợ) · S27.07 Nhận việc cộng tác · thay đổi ở S03.01, S05.02, S06.01, S07.01, S07.02, S09.02, S26.02, S26.04 (spec 10-07 tuyển thợ, #151) |
| [organizer.md](organizer.md) | S30.01–S30.07 Chủ sự kiện & vé vào cửa · thay đổi ở S04.03, S05.02, S06.01, S09.02, S11.02, S11.04, S12.01, S12.03, S29.02 (spec 10-12) |
| [account.md](account.md) | S05.05 Đánh giá & chia sẻ · S01.03 Đăng nhập · S01.05 Chọn vai trò · S09.01 Hồ sơ cá nhân · S09.02 Cài đặt · S03.02 Huy hiệu · S01.04 Đăng ký · S09.03 Sửa hồ sơ · S17.01 Thông báo · S17.02 Cài đặt thông báo · S17.03 Xin quyền thông báo |
| [normalisation.md](normalisation.md) | S22.06 Chuẩn hoá dữ liệu và sheet xác nhận dữ liệu nhân viên nhập (be#67); phía nhân viên S23.30 ở booking-be |
| Dashboard web (Phase 1.5) | Khung S23.08–S23.11 và quy ước web: [`../2026-10-08-dashboard-web-design.md`](../2026-10-08-dashboard-web-design.md). Màn của từng ticket: `staff-money.md` (#163), `staff-verification-awards.md` (#164), `staff-disputes-support.md` (#165), `staff-moderation.md` (#166), `studio-web-operations.md` (#167), `staff-config-content.md` (#168), `studio-web-business.md` (#169). Quy ước chung bên dưới chỉ áp dụng cho app Flutter; dashboard theo §8 của spec dashboard. |

## Mẫu cho mỗi màn

Mỗi màn có đúng các mục sau (bỏ mục không áp dụng và ghi "—").

- **Thông tin**: mã, route, vai trò, sub‑project (theo bảng mục 2 của spec chính), trạng thái hiện thực (Đã có / Chưa có).
- **Mục đích**: một câu, việc người dùng làm xong màn này.
- **Điểm vào → điểm ra**: từ đâu vào, đi tiếp đâu.
- **Bố cục**: các khối từ trên xuống, tên widget dùng chung.
- **Dữ liệu**: provider/controller, nguồn (Firestore, Function, cục bộ), phân trang, làm mới.
- **Trạng thái**: loading, empty, lỗi, offline và các trạng thái riêng của màn.
- **Tương tác**: hành động, kiểm tra hợp lệ, phản hồi.
- **Chuỗi tiếng Việt**: các chuỗi chính (khóa ARB `sNN_…`).
- **Phân tích**: sự kiện ghi lại.
- **Chấp nhận**: điều kiện kiểm được để coi là xong.
- **Ghi chú truy cập/responsive**: chỉ khi khác quy ước chung.

## Quy ước chung (áp dụng cho mọi màn, không nhắc lại)

**Cấu trúc code.** Mỗi màn là một thư mục `lib/features/<tên>/` gồm `<tên>_screen.dart`, `<tên>_controller.dart` (Riverpod `AsyncNotifier`), `widgets/` riêng. Màn không gọi repository trực tiếp. Import dạng `package:photobooking/...` và dùng barrel `core/core.dart`. Mỗi màn bọc `ScreenCode(ScreenCodes.sNN, …)`.

**Nền và khung.** `AuroraBackground` + `Scaffold` trong suốt. Màn trong tab nằm dưới `TabShell`; màn ngoài tab là route đẩy lên, có nút Back; sheet dùng `AppBottomSheet`.

**Loading.** Skeleton (`AppSkeleton`) đúng hình khối nội dung, không spinner chặn quá 1 giây. Nút gửi dùng `loading` của `AppButton` và vô hiệu trong lúc chạy.

**Lỗi.** `ErrorState` với thông điệp tiếng Việt suy từ mã lỗi, có "Thử lại". Lỗi thao tác (gửi, huỷ) dùng SnackBar nổi, giữ nguyên dữ liệu đã nhập. Lỗi mạng hiện "Không có kết nối" và vô hiệu nút ghi, không xếp hàng ghi.

**Offline.** Màn đọc dữ liệu từ cache Firestore, hiện dải "Đang xem dữ liệu đã lưu". Màn chỉ ghi (thanh toán, huỷ) hiện lý do không thể.

**Truy cập.** Vùng chạm ≥ 48dp, khoảng cách giữa hai vùng chạm ≥ 8dp. Mọi biểu tượng đứng một mình có `Semantics.label`. Trạng thái không chỉ dựa vào màu (luôn có chữ hoặc biểu tượng). Tiêu điểm bàn phím thấy rõ, thứ tự Tab theo thứ tự thị giác. Tôn trọng `MediaQuery.disableAnimations`.

**Responsive.** Kiểm ở 320, 360, 390, 430dp và ≥ 600dp. Chữ hệ thống tới 1,3× không cắt (xuống dòng; không `ellipsis` cho nội dung chính). Hộp cùng cấp trong một hàng dùng `IntrinsicHeight` + `Expanded`. Màn có danh sách chuyển 2 cột từ 600dp (S02.01, S02.06, S02.03, S11.01, S02.04). Tôn trọng safe area; thanh dưới cố định có đệm cuối để nội dung không bị che.

**Nút dưới cùng.** Nút chính ở đáy màn hoặc đáy sheet cao đúng 52dp và cùng chiều cao trên mọi màn (S04.01–S04.03 cũng vậy); không co giãn theo nội dung sheet. Nút phụ cùng hàng (Quay lại, Lưu nháp) cùng chiều cao với nút chính.

**Số tiền, ngày giờ.** `1.500.000₫` (dấu chấm ngăn nghìn, `₫` sau); rút gọn `1,5M` chỉ trên thẻ nhỏ. Ngày `T7 12/10`, giờ `15:30`, múi giờ Asia/Ho_Chi_Minh. Giá 0 của sự kiện hiển thị tag “Không thu phí”, không bao giờ “0₫”. Số dùng chữ số đều (`tabularFigures`).

**Phân tích.** Mỗi màn gửi `screen_view{code}` khi hiện. Tên sự kiện `snake_case`, tham số không chứa số điện thoại, vị trí chính xác hay nội dung tin nhắn.

**Vai trò.** Màn nói "khách" hay "thợ ảnh" (spec cũ ghi "NAG", cùng nghĩa vai `photographer`) là vai trò được vào; từ 2026-10-05 "NAG" / "Nhiếp ảnh gia" chỉ hạng nghệ sĩ (`providerType = artist`, spec 10-05); vai trò khác vào route thì chuyển về `/home`. Ngoài hai vai trò chọn ở S01.05 còn có quyền nhân viên `admin` và `sales` (custom claim `staffRole`, không tự chọn được); hiện chỉ dùng để tạo và quản lý sự kiện (spec chính mục 3.6).

**Chuỗi.** Mọi chuỗi trong `lib/l10n/app_vi.arb`, khóa `sNN_…` cho chuỗi riêng màn, khóa chung cho chuỗi dùng lại (`commonRetry`, `commonCancel`…). Không hard‑code.

## Kết quả mong đợi khi hoàn tất một màn

1. Khớp mock ở cả hai theme (tối/sáng) và cả hai kiểu nút chính.
2. Qua các kiểm tra responsive ở bảng trên.
3. Có widget test cho trạng thái chính (có dữ liệu, trống, lỗi) và test controller bằng repository giả.
4. Mã màn hiển thị ở chế độ debug, khớp bảng mã.
