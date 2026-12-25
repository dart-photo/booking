# Chuẩn hoá dữ liệu (S22.06, be#67)

Màn của ra mắt tắt thu phí (Phase 2, be#67): ba đơn đầu của mỗi tài khoản miễn phí; từ đơn thứ tư, tài khoản chưa chuẩn hoá dữ liệu thì tạo đơn (khách) hoặc nhận đơn (studio) bị từ chối với `normalisation_required` (422). Thanh toán, huỷ và nhắn tin không bao giờ bị chặn. Phía nhân viên (dashboard) là S23.30 `/staff/normalisation` ở booking-be (be#67, P12): nhân viên nhập giúp tài khoản nhận tiền, chủ tài khoản xác nhận ở đây.

## S22.06 · Chuẩn hoá dữ liệu

- **Thông tin**: `/money/normalisation` (`NormalisationScreen`, `ScreenCodes.normalisation`) · cả hai · be#67 · Đã làm. Mock `#S22.06`, `#S22.06-confirm`.
- **Mục đích**: người dùng thấy còn bao nhiêu đơn miễn phí, mục nào còn thiếu, và làm tiếp mục đầu tiên chưa xong.
- **Điểm vào → ra**: vào từ lỗi `normalisation_required` khi tạo đơn (S04.03, Chụp ngay S13.01) hoặc nhận đơn (S05.02, S14.02) qua nút "Chuẩn hoá" trên thông báo. Ra: số điện thoại → `/verify/phone?returnTo=/money/normalisation` (S21.01); tài khoản nhận tiền → `/work/earnings/account` (S06.06); Back về màn trước (mở thẳng thì về `/settings`).
- **Bố cục**: Back + "Chuẩn hoá dữ liệu"; "Còn N đơn miễn phí" (ẩn khi N = 0) và một câu: đã hết đơn miễn phí ("Bạn đã dùng hết đơn miễn phí. Hoàn tất các mục dưới đây để tiếp tục nhận đơn."), đã hoàn tất hết, hoặc nhắc hoàn tất sớm; nhóm "Cần hoàn tất": mỗi mục một dòng (biểu tượng đã/chưa, tên, "Đã hoàn tất" | "Đã chuẩn hoá bởi nhân viên" | "Chưa hoàn tất"); nhóm "Nhân viên đã nhập giúp bạn" (chỉ khi có đề xuất `pending`): mỗi đề xuất một dòng mở sheet xác nhận; `AppButton.primary` ở đáy nội dung mở màn của mục chưa xong đầu tiên (không có nút khi đã xong hết).
- **Dữ liệu**: `myNormalisationProvider` (`GET /v1/me/normalisation`) và `myNormalisationProposalsProvider` (`GET /v1/me/normalisation/proposals`), cùng chủ đề realtime `user:<uid>:normalisation`; qua `AsyncView`, skeleton khi tải. Mã mục hôm nay: `phone_verified` (chỉ tự làm), `payout_account` (nhân viên nhập giúp được; chỉ studio có mục này).
- **Trạng thái**: đang tải (skeleton), lỗi (`ErrorState` "Chưa tải được danh sách. Thử lại." + Thử lại), đã xong hết (không nút chính).
- **Tương tác**: chạm dòng đề xuất → sheet; xác nhận hoặc từ chối xong, sheet đóng, SnackBar "Đã xác nhận." / "Đã từ chối. Tài khoản của bạn không thay đổi." và danh sách tự cập nhật qua chủ đề realtime.
- **Chuỗi tiếng Việt**: khoá ARB `normalisation*` (và `freeOrdersLeft` dùng chung với badge ở S04.03).

### Sheet xác nhận (`#S22.06-confirm`)

- Hiện thứ nhân viên đã nhập, **đã che** theo `preview` của máy chủ: ngân hàng, `•••• {4 số cuối}`, tên chủ tài khoản. Số đầy đủ không bao giờ về app.
- `AppButton.primary` "Xác nhận" (`confirmNormalisationProposal`, có `Idempotency-Key`, một khoá cho mỗi lần mở sheet); nút đỏ `AppButton.danger` "Không đúng, từ chối" (`rejectNormalisationProposal`) nằm trong sheet, không phải nút gradient.
- Tài khoản nhận tiền do nhân viên nhập chờ 72 giờ như mọi lần đổi (luật S06.06), sheet nói rõ.
- Lỗi: `not_eligible` (hết hạn hoặc đã trả lời) "Đề xuất này đã hết hạn hoặc đã được trả lời." và `not_found` "Không tìm thấy đề xuất này." khoá hai nút; `conflict` (đang có khoản chi chưa xong) "Đang có khoản chi chưa xong, thử lại sau."; mạng "Chưa gửi được. Thử lại." Không bao giờ hiện mã thô.

### Lỗi `normalisation_required` ở nơi tạo hoặc nhận đơn

- Khách đặt lịch (S04.03): `BookingErrorCode.normalisationRequired` → mở S22.06 (`NeedNormalisation`), bản nháp giữ nguyên.
- Khách Chụp ngay (S13.01): `InstantSubmitNeedsNormalisation` → mở S22.06.
- Studio nhận đơn (S05.02 nhận booking, S14.02 nhận lời mời Chụp ngay): SnackBar "Bạn đã dùng hết đơn miễn phí. Chuẩn hoá dữ liệu để tiếp tục." với nút "Chuẩn hoá" → S22.06.
- **Chấp nhận**: tạo đơn thứ tư khi chưa chuẩn hoá mở S22.06; mục nhân viên đã làm hiện "Đã chuẩn hoá bởi nhân viên"; sheet che số tài khoản; từ chối quay về danh sách.
