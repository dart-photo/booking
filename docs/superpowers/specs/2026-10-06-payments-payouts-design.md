# Thanh toán, chi trả và doanh thu nền tảng

Ngày: 2026-10-06 · Trạng thái: chờ duyệt · Thay: §3g (tiền treo và chi trả) của spec chính `2026-10-01-remaining-screens.md` ở các điểm nêu dưới; bổ sung spec 2026-10-05 §4.1 (trả 100%, hai mốc). Nghiên cứu nền: [`docs/research/2026-10-06-payments-vietnam.md`](../../research/2026-10-06-payments-vietnam.md). Ghi chú điều khoản: `docs/legal/terms-and-help-notes.md`.

## 1. Quyết định đã chốt

| # | Quyết định |
|---|---|
| M1 | **Mô hình A1**: app là sàn; tiền booking do một **tổ chức trung gian thanh toán có phép** (dịch vụ thu hộ / chi hộ) giữ; app chỉ ra lệnh thu, hoàn, chi. Nền tảng không nhận tiền booking vào tài khoản của mình. |
| M2 | Khách trả **100%** khi đặt; hai mốc chuyển như spec 2026-10-05 và spec bàn giao hai lớp (mốc 1 sau buổi chụp + 24 giờ; mốc 2 sau khi đồng ý ảnh + 48 giờ). Không còn "cọc". |
| M3 | Phương thức lúc ra mắt: **chuyển khoản VietQR** (mặc định) và **ví MoMo, ZaloPay**. Thẻ nội địa và thẻ quốc tế thiết kế sẵn chỗ, bật sau. |
| M4 | **Nền tảng chịu phí cổng và phí chi** giai đoạn đầu; ghi vào sổ cái. |
| M5 | Chi **tự động mỗi ngày**, không ngưỡng tối thiểu; **lần chi đầu của mỗi tài khoản nhận tiền do staff duyệt**. |
| M6 | Tài khoản nhận tiền chỉ hỏi ở lần chi đầu; tên chủ tài khoản phải khớp tên đã xác minh; đổi tài khoản cần OTP và có hiệu lực sau 72 giờ. |
| M7 | Doanh thu nền tảng chỉ đến từ **dịch vụ của chính nền tảng**: hoa hồng sàn (mặc định **0%**, cấu hình), phí xác minh (đang chạy), gói Pro/Studio và đẩy tin (giữ chỗ). |
| M8 | Thợ cá nhân: nền tảng khấu trừ thuế theo Nghị định 117/2025 (đề xuất 5% GTGT + 2% TNCN, chờ kế toán xác nhận, là cấu hình). |

## 2. Hai luồng tiền

| Luồng | Tiền nằm ở đâu | Ai là bên nhận | Hoá đơn |
|---|---|---|---|
| **Tiền booking, vé** (của khách trả cho thợ/studio/chủ sự kiện) | Tài khoản thu hộ/chi hộ của tổ chức trung gian | Thợ/studio (theo mốc); khách (khi hoàn) | Thợ/studio chịu trách nhiệm với khách; nền tảng khấu trừ thuế thay thợ cá nhân |
| **Doanh thu nền tảng** (hoa hồng, phí xác minh, gói, đẩy tin; vé sự kiện do nền tảng tổ chức) | Tài khoản doanh nghiệp của nền tảng | Nền tảng | Nền tảng xuất **hoá đơn điện tử** |

Hoa hồng sàn được tổ chức trung gian **tách khi chi** và chuyển về tài khoản nền tảng (điều kiện chọn đối tác, §10). Phí xác minh, gói, đẩy tin thu thẳng vào tài khoản nền tảng (VietQR/ví), không qua phần giữ hộ.

## 3. Thu tiền

### 3.1 Phương thức

`PaymentProvider` (tổ chức trung gian: `ninepay`, `zalopay`, `vnpay`, `nganluong`, …, chọn ở §10) tách khỏi `PaymentMethod`: `bank_qr` (mặc định), `momo`, `zalopay`; để sẵn `domestic_card`, `intl_card` (tắt bằng cờ cấu hình).

### 3.2 Luồng

1. **S04.03** (bước 4/4 đặt lịch, đổi tên "Xem lại & thanh toán"): bảng tiền "Thanh toán 100% · {giá}", một dòng chữ phụ "Tiền được giữ tới khi bạn nhận ảnh, chuyển cho thợ theo 2 mốc. Huỷ trước 48 giờ hoàn 100% số đã trả." (không có `EscrowNotice` riêng), chọn phương thức (VietQR chọn sẵn, "Miễn phí · xác nhận ngay"; MoMo; ZaloPay), chính sách huỷ tính trên số đã trả, nút chính **"Thanh toán {giá}"** → callable `createPayment`.
2. `createPayment` tạo `Payment` (`status = created`, `expiresAt` = +15 phút) và yêu cầu thanh toán ở tổ chức trung gian: VietQR động (số tiền + nội dung = mã thanh toán ngắn) hoặc link/deeplink ví.
3. **S04.04** (VietQR): QR lớn, số tiền, nội dung chuyển khoản, đếm ngược, viền "Tạo QR mới" (khoản cũ `expired`, tạo khoản mới), chính "Mở app ngân hàng" (deeplink danh sách app ngân hàng); dòng "Chuyển đúng số tiền và nội dung. Chuyển thiếu, thừa hoặc sau khi QR hết hạn sẽ được hoàn tự động." Ví: mở app ví, quay lại thì về S04.04 chờ kết quả.
4. Tổ chức trung gian gọi **webhook** → `paymentWebhook` (HTTP function, kiểm chữ ký ở Functions) rồi `handleTransferNotification` ở miền (đã xác thực, idempotent theo mã giao dịch của họ, lưu bản gốc) → `Payment.status = paid`, bút toán `payment_received`, booking `draft → requested/accepted`.
5. Job **đối soát** mỗi 5 phút hỏi trạng thái các khoản `created` quá 3 phút; job ngày đối chiếu sao kê của tổ chức trung gian với sổ cái (S23.02).

### 3.3 Chuyển sai (VietQR)

| Trường hợp | Xử lý tự động |
|---|---|
| Đúng số tiền, đúng nội dung, còn hạn | `paid` |
| Thừa tiền | `paid`; phần thừa hoàn về tài khoản đã chuyển (§5) |
| Thiếu tiền | giữ `created` tới hết hạn; hết hạn → hoàn toàn bộ số đã nhận |
| Chuyển sau khi hết hạn | hoàn toàn bộ số đã nhận; booking không tạo |
| Không khớp được khoản nào (sai nội dung) | `needs_review`, staff xử lý ở S23.02 |

`PaymentStatus`: `created`, `paid`, `expired`, `needs_review`, `refunded`, `partially_refunded`.

### 3.4 Webhook của cổng giả và mã chuyển khoản (đã làm ở #129)

Nhà cung cấp `fake` (emulator, dev, test; bị từ chối `404` ở nơi `fakePaymentsAllowed()` sai) dùng `paymentWebhook` (`onRequest`, `?provider=fake`). **Chữ ký**: header `x-pb-signature: sha256=<hex>`, `<hex>` là HMAC-SHA256 của **body thô** với bí mật `FAKE_PAYMENT_WEBHOOK_SECRET` (biến môi trường chứa giá trị thử tự đặt, không phải `defineSecret` để deploy CI không vỡ khi chưa tạo secret; so sánh bằng `timingSafeEqual`). **Body** JSON `{ "txnId": string, "amount": số đồng nguyên, "content": string, "receivedAt": ISO-8601 UTC, "payer"?: { "bankCode"?, "accountMasked"?, "name"? } }`; khoá chống trùng `{provider}_{txnId}` = id của `payment_notifications/{id}` (lưu `provider`, `txnId`, `raw`, `receivedAt`, `outcome`, `paymentId?`); `payer` chỉ nằm trong `raw`. Mã trả về: `200 {ok:true, outcome}` khi đã xử lý hoặc là bản lặp, `400` body sai, `401` chữ ký sai hoặc thiếu, `404` nhà cung cấp lạ hoặc bị tắt, `405` không phải POST, `500` thiếu bí mật hoặc lỗi tạm (để bên cổng gửi lại). Bên cổng thật có chữ ký và bí mật riêng (`defineSecret`), làm cùng đơn vị chọn tổ chức trung gian (§10 và §11). **Mã chuyển khoản**: `"PB "` + 6 ký tự từ bảng `23456789ABCDEFGHJKMNPQRSTVWXYZ` (không có 0/O/1/I/L/U), suy ra từ id khoản bằng băm FNV-1a 32 bit, duy nhất trên mọi khoản; khi đối chiếu, chuyển nội dung thành chữ hoa, bỏ ký tự ngoài `A-Z0-9`, lấy mã `PB` + 6 ký tự hợp lệ đầu tiên chỉ tới một khoản. Hằng số và lý do hoàn của đợt này: `UPFRONT_PERCENT = 100`, `PAYMENT_EXPIRY_MINUTES = 15`, `PAYMENT_RECONCILE_AFTER_MINUTES = 3`, `DRAFT_PAYMENT_GRACE_MINUTES = 5`, `MAX_PAYMENT_ATTEMPTS = 3`; lý do hoàn `overpaid_excess`, `underpaid_expired`, `late_transfer`, `extra_transfer`. Trong bản thử, callable `confirmFakePayment({paymentId, kind})` (chỉ chạy ở nơi `fakePaymentsAllowed()` đúng) dựng một body có ký rồi chạy chính bộ xử lý webhook, với `kind` ∈ `exact`, `under`, `over`, `wrong_content`, để thử từng trường hợp ở bảng §3.3.

## 4. Giữ tiền và chuyển mốc

Sổ cái của app quản lý (giữ nguyên nguyên tắc §3g.1, §3g.5, thay "cọc" bằng toàn bộ tiền đã trả). Mỗi `Payment` có các `Milestone` (spec 2026-10-05 §4.2, cài đặt tại `payments/{id}/milestones` và phản chiếu ở `bookings/{id}/milestones`, #152). Bước `releaseMilestones` là một bước trong cronjob `bookingClock` (chạy định kỳ mỗi 5–15 phút), duyệt qua các booking/payment để ghi `escrow_released` khi đủ điều kiện:

| Mốc | Điều kiện |
|---|---|
| `shoot` | `shot` + 24 giờ khiếu nại không có khiếu nại |
| `delivery` | `approved` + 48 giờ kiểm tra không có "Báo vấn đề" (`completed`) |

Khiếu nại → mốc liên quan `disputed`, chi trả `on_hold` (§3g.2 giữ nguyên). Tổ chức trung gian phải cho giữ tiền tới khi lệnh chi được gửi (có thể 30–60 ngày, §10).

## 5. Hoàn tiền

| Phương thức gốc | Cách hoàn |
|---|---|
| Ví MoMo / ZaloPay | API hoàn của ví (toàn bộ hoặc một phần) |
| VietQR | **Chi một khoản** về tài khoản đã chuyển (số tài khoản, tên, ngân hàng lấy từ webhook). Khách xác nhận ở **S22.04 Tài khoản nhận hoàn** (sheet): "Hoàn về Vietcombank •••• 6789 · NGUYEN THANH HA"; nút chính "Hoàn về tài khoản này", liên kết "Dùng tài khoản khác" (form như S06.06, có tra tên). Thiếu thông tin người chuyển → bắt buộc khai tài khoản. |
| Thẻ (khi bật) | API hoàn của cổng; quá thời hạn hoàn của cổng → chi về tài khoản khách khai |

`Refund` thêm `method` (`gateway` \| `bank_transfer`), `destinationAccount?` (che, mã hoá), `providerRef`, `failureReason?`. Hoàn sau khi đã chi cho thợ: bút toán `adjustment` trừ vào lần chi sau (§3g.3 giữ nguyên). Chính sách hoàn giữ nguyên, tính trên toàn bộ số đã trả; lỗi của thợ/studio hoàn 100%.

**Đã làm ở #201 (V2 hoàn tiền về tài khoản người chuyển)**:
- Ghi nhận tài khoản người chuyển (`payer`) từ lần chuyển tiền đầu tiên được chấp nhận (`partial` hoặc `paid`), lưu mã hoá AES-256-GCM qua `AccountCipher` với khoá `PAYOUT_ACCOUNT_KEY`, che số tài khoản chỉ lưu 4 số cuối (Decisions 2, 12).
- Xác định phương thức và đích hoàn tiền (`method = refundMethodOf(payment.method)`): thanh toán qua `bank_qr` hoàn về `bank_transfer` tới `payment.payer`; nếu chưa có thông tin người chuyển chuyển trạng thái sang `awaiting_account` chờ khách xác nhận ở S22.04 (#141) (Decision 3).
- Bổ sung trường `Payment.refundedAmount` theo dõi tổng tiền đã hoàn trên payment (Decision 4).
- Gửi lệnh hoàn tiền qua `sendRefundOnce` với cơ chế retry tối đa 6 lần (`REFUND_MAX_ATTEMPTS`) qua cronjob `paymentClock` (`resend` mỗi 10 phút, `REFUND_RESEND_AFTER_MINUTES`), thay thế bước `refund_resend` của `eventClock` (Decisions 5, 7, 8).
- Nhận kết quả hoàn tiền qua webhook `paymentWebhook?provider=...` với định dạng sự kiện `{type: 'refund', refundId, status, providerRef?, failureReason?}` và hợp nhất kết quả an toàn bằng `mergeRefundOutcome` (Decisions 6, 9).

**Đã làm ở #141 (S22.04 Tài khoản nhận hoàn, cửa sổ 24 giờ)**:
- Hoàn **theo chính sách** (`fromEscrow`) của khoản `bank_qr` (khách huỷ, thợ huỷ, bị từ chối, yêu cầu hết hạn, huỷ do lỗi studio, huỷ vé, sự kiện huỷ, kết quả khiếu nại `refund`/`split`) bắt đầu ở `awaiting_account` (`applyRefundToPayment({waitForAccount: true})`) và không gửi ngay:
  - **Có tài khoản người chuyển**: đích hoàn điền sẵn (`destination.source = payer`), `confirmBy = createdAt + 24 giờ` (`REFUND_ACCOUNT_CONFIRM_HOURS`). Khách không chọn thì bước `confirmDueRefundAccounts` của `paymentClock` (5 phút một lần, bước cuối, try/catch riêng) gửi về tài khoản đã chuyển.
  - **Không có tài khoản người chuyển**: không có `confirmBy`, lệnh hoàn chờ tới khi khách khai tài khoản ở S22.04; không bao giờ tự gửi. Dòng S22.01 hiện "Cần tài khoản" kèm nút "Chọn tài khoản nhận hoàn".
- Không chờ: hoàn về ví (MoMo/ZaloPay); hoàn thừa/trễ (`overpaid_excess`, `late_transfer`, `extra_transfer`, `underpaid_expired`, §3.3 "hoàn tự động") và hoàn của `booking_payment_paths` (`late_payment_draft_expired`, `provider_not_accepting`) giữ cách của #201: gửi ngay về tài khoản người chuyển, thiếu thì chờ (không có `confirmBy`). Chụp ngay và phí S21 không có lối chọn: lệnh chờ của hai chủ thể này là việc của staff (S23.03).
- Callable: `pendingRefund({bookingId} | {eventId, registrationId} | {disputeId})` trả lệnh hoàn đang chờ (số tiền, ngân hàng · 4 số cuối · tên người chuyển, `confirmBy`) hoặc null; `lookupRefundAccount({refundId, bankCode, accountNumber})` tra tên chủ tài khoản (cổng giả `FakeAccountNameLookup` của #134; bản thật của tổ chức trung gian để sau), lưu tài khoản mã hoá ở `Refund.candidate`, tối đa 20 lần mỗi lệnh hoàn mỗi ngày giờ Việt Nam (lần 21 `limit_exceeded`, tính cả khi không tìm thấy); `chooseRefundAccount({refundId, use: "payer"})` hoặc `({refundId, use: "candidate", bankCode, accountLast4})`. `pendingRefund` qua booking hoặc vé cũng trả lệnh hoàn khiếu nại đang chờ (cũ nhất), và `chooseRefundAccount` nhận đúng `refundId` đang hiện. Khách không gõ tên; không cần trùng tên với người chuyển (câu hỏi chủ 2, mặc định).
- **Một lần gửi**: chọn và mặc định 24 giờ cùng đọc lại lệnh hoàn trong một giao dịch; chỉ bên đưa được `awaiting_account → pending` gửi lệnh (`sendRefundOnce` theo id). Chọn `candidate` phải trùng ngân hàng và 4 số cuối của tài khoản app đã hiện, không thì `conflict` (một lần tra sau ghi đè `candidate`). Lệnh đã rời trạng thái chờ: chọn lại đúng đích trả trạng thái hiện tại; khác đích (vd chọn tài khoản khác nhưng mặc định 24 giờ đã gửi về tài khoản người chuyển) trả `conflict`, app đọc lại và báo tiền đã về đâu.
- Bản sao cho app: `bookings/{id}.refundAccountNeeded` (thẻ "Bạn được hoàn …" ở S05.02, tắt cùng giao dịch khi lệnh hoàn rời trạng thái chờ); vé giữ `refundStatus` (`awaiting_account` đọc "Đang hoàn"); khiếu nại không có cờ, S18.02 gọi `pendingRefund({disputeId})`; lệnh hoàn khiếu nại của booking/vé không bật `refundAccountNeeded` (chỉ hoàn theo chính sách của `commit_transition` bật), lối vào của nó là S22.01 và S18.02. Lệnh hoàn mất khoản thanh toán không gọi được tên booking (`Refund` không có `subjectId`), nên cờ không hạ được ở nhánh đó; staff giữ lệnh hoàn (`failed`, `payment_missing`).
- Dòng S22.01 (bản sao người trả): bản làm mới của một người trả đọc cả `users/{payer}/private/paymentTotals` trong cùng giao dịch, nên hai lần làm mới đồng thời tranh nhau và tổng không lệch; yêu cầu Chụp ngay đổi trạng thái làm mới dòng (`onInstantRequestWrite`); làm mới theo chủ thể chạy hết mọi khoản rồi mới ném lỗi đầu tiên.
- Thông báo: `notifyRefundAccountNeeded` trong `packages/domain/src/notification_hooks.ts` (#138) ("Chọn tài khoản nhận hoàn"), mục tiêu `/me/payments`. Chỗ gọi duy nhất là trigger `onRefundWritten` (`announceRefundAccountNeeded`, khi lệnh hoàn booking/vé/khiếu nại vừa vào `awaiting_account`; #138 chống trùng theo id lệnh hoàn).
- Lệnh quá hạn mà mặc định không gửi được (mất khoản thanh toán; hoặc không có tài khoản người chuyển, hoặc là Chụp ngay / phí S21) rời hàng đợi: mất khoản → `failed` + `manual`; còn lại xoá `confirmBy`, chờ khách hoặc staff.

## 6. Chi trả

### 6.1 Lịch và số tiền

- Job `createPayouts` chạy **mỗi ngày** (đề xuất 10:00 giờ Việt Nam): gom các khoản `released` chưa chi theo người nhận thành một `Payout`, gọi API chi hộ kèm `idempotencyKey`; webhook hoặc truy vấn trạng thái → `paid` / `failed` (thử lại tối đa 3 lần, rồi `on_hold` cho staff).
- Số tiền chi = Σ `escrow_released` − `platform_fee` (hoa hồng, mặc định 0%) − `tax_withheld` (thợ cá nhân) ± `adjustment`. Phí cổng và phí chi do nền tảng chịu: bút toán `gateway_fee`, `payout_fee` ghi vào doanh thu âm của nền tảng, không trừ vào thợ.
- **Lần chi đầu của mỗi tài khoản nhận tiền** vào hàng chờ staff (S23.02); staff duyệt rồi mới gửi. Từ lần sau tự động.
- Chưa có tài khoản nhận tiền: khoản giữ ở `released`, thông báo "Thêm tài khoản để nhận {số tiền}" (một lần, kèm banner ở S06.05).
- Hook: `notifyPayoutAccountNeeded` trong `packages/domain/src/notification_hooks.ts` (#138); `payout_released` ("Đã chuyển {số tiền} cho bạn") do `onPayoutWritten` gửi khi `Payout` chuyển sang `paid`, mục tiêu `/work/earnings`.

`Payout` thêm `provider`, `providerPayoutId`, `idempotencyKey`, `amountGross`, `platformFee`, `taxWithheld`, `amountNet`, `attempts`, `firstPayout: bool`, `approvedBy?`.

**Đã làm (#134, cổng giả)**: job `createPayouts` chạy 10:00 mỗi ngày giờ Việt Nam (`maxInstances` 1, không thử lại; ở chế độ `off` chỉ ghi log), tạo lô cho mọi người nhận có tài khoản đang hiệu lực rồi chuyển mọi lô `pending`, một lỗi không chặn các lô khác. Staff dùng CLI `npm run payouts -- approve <payoutId> --actor <uid>` để duyệt lô `needs_approval`, và `npm run payouts -- run-daily --actor <uid>` chạy một vòng ngay (chỉ chế độ giả; in `DailyPayoutReport`). Mỗi lô ghi `feeRateBp`/`taxRateBp` đã dùng; thuế 7% cho cá nhân và nghệ sĩ, 0% cho studio (kế toán xác nhận).

### 6.2 Tài khoản nhận tiền (S06.06)

- Hỏi khi có khoản `released` đầu tiên (không hỏi trong S21.02).
- **Ngân hàng**: chọn từ danh sách VietQR (tên, tên viết tắt, logo, tìm kiếm). **Số tài khoản**: một ô nhập. **Tên chủ tài khoản**: app tự tra qua API của tổ chức trung gian, người dùng không gõ.
- Tên tra được phải **khớp họ tên đã xác minh** (bỏ dấu, không phân biệt hoa thường, chuẩn hoá khoảng trắng). Studio đã xác minh doanh nghiệp: khớp tên doanh nghiệp hoặc tên chủ. Không khớp → không lưu, báo "Tên chủ tài khoản không khớp tên đã xác minh"; ngân hàng không hỗ trợ tra tên → lưu ở `pending_review`, staff đối chiếu.
- Lưu: `bankBin`, `bankName`, `accountNumberEnc` (mã hoá), `accountLast4`, `holderName`, `nameMatched`, `verifiedAt`, `activeFrom`.
- **Đổi tài khoản**: OTP qua số điện thoại đã xác minh; tài khoản mới `activeFrom` = +72 giờ; trong 72 giờ đó tạm dừng chi; gửi thông báo và email (nếu có) về việc đổi; tài khoản mới chi lần đầu cũng qua staff duyệt.
- Hook: `notifyPayoutAccountChanged` trong `packages/domain/src/notification_hooks.ts` (#138) (thông báo quan trọng, không tắt được).

**Đã làm (#134, cổng giả)**: cổng tra tên `AccountNameLookup` và `FakeAccountNameLookup` nằm ở `packages/domain/src/account_lookup.ts` (S22.04 dùng lại, không thêm bản giả thứ hai): lặp lại tên đã xác minh của người gọi, riêng số kết thúc `4321` ra `TRAN VAN B`, `9999` ra chưa hỗ trợ, `0404` ra không tìm thấy; tối đa 20 lần tra mỗi người mỗi ngày giờ Việt Nam. OTP (`FakeOtpSender`) chỉ chạy trên emulator và project dev (`fakePaymentsAllowed`), mã nằm trong log (`fake otp`); nơi khác `requestPayoutOtp` trả `not_eligible` cho tới khi chọn nhà cung cấp SMS. Tài khoản đổi có `activeFrom` = +72 giờ, chưa có lô nào được tạo hay chuyển trước đó.

### 6.3 Thu nhập (S06.05)

Ba ô: Đang giữ · Chờ chi trả · Đã nhận. Danh sách theo booking/sự kiện, trạng thái từng khoản (Đang giữ, Chờ chi trả, Đã chuyển, Đang khiếu nại); mở một khoản thấy: đã chuyển theo mốc, hoa hồng (khi > 0), thuế khấu trừ, thực nhận. Dòng "Chi tự động mỗi ngày · lần chi đầu do staff duyệt"; dòng "Tài khoản nhận tiền · {ngân hàng} •••• {4 số}" → S06.06.

## 7. Thuế

- Thợ cá nhân: khấu trừ trên phần chi theo Nghị định 117/2025; đề xuất 5% GTGT + 2% TNCN, tỉ lệ và ngưỡng miễn là **cấu hình** (`tax.individual`). Số định danh lấy từ xác minh (spec xác minh §3) dùng làm mã số thuế.
- Studio là doanh nghiệp/hộ kinh doanh đã xác minh: theo hướng dẫn của kế toán (mặc định không khấu trừ).
- Bút toán `tax_withheld`; báo cáo khấu trừ theo kỳ cho kế toán (xuất tệp, S23.02).

## 8. Doanh thu nền tảng

| Loại (`RevenueKind`) | Trạng thái | Thu thế nào |
|---|---|---|
| `platform_fee` (hoa hồng sàn) | có sẵn, **0%** | tỉ lệ cấu hình theo loại nhà cung cấp (`individual`, `artist`, `studio`), trừ khi chi; đổi tỉ lệ phải báo trước cho thợ (đề xuất 30 ngày) và chỉ áp cho booking tạo sau ngày hiệu lực |
| `verification_fee` | chạy ngay | 99.000đ thợ / 299.000đ studio (cấu hình), thu thẳng VietQR/ví (spec xác minh §4) |
| `subscription` | giữ chỗ | gói Pro/Studio theo tháng; chưa thiết kế |
| `promotion` | đã thiết kế ([#431](https://github.com/dart-photo/booking/issues/431)) | vị trí tài trợ nội bộ (studio, thợ ảnh, nhà cung cấp trang phục, trang điểm…) nhãn "Được tài trợ", AdMob nhãn "Quảng cáo" làm dự phòng; chỉ hai chỗ: ô chờ đơn (S05.02 khi `requested`, S13.03) và mở khóa thêm thợ (S02.06, S02.07); không bao giờ trên thanh toán, chat, khiếu nại/trợ giúp hay màn làm việc của thợ; bật/tắt và ngưỡng ở mục `ads` của `GET /v1/config`, nhà tài trợ quản lý ở bảng `sponsored_ads` (booking-be); giá bán vị trí tài trợ chưa thiết kế |
| `event_ticket` | có (spec chính) | vé sự kiện do nền tảng tổ chức |

Mỗi khoản doanh thu xuất **hoá đơn điện tử** (nhà cung cấp hoá đơn chọn trong plan). `LedgerEntryType` sau thay đổi: `payment_received`, `ticket_received`, `refund_issued`, `escrow_released`, `payout_paid`, `platform_fee`, `tax_withheld`, `gateway_fee`, `payout_fee`, `revenue_received`, `adjustment` (thay `deposit_received`, `fee_charged`).

## 9. Cổng kỹ thuật

`packages/domain`:
- `PaymentGateway { provider, createPayment, queryTransfers, issueRefund }` (vé thanh toán như booking từ #200, không còn `checkPaymentStatus`). Lệnh `issueRefund(params)` nhận `{ refundId, paymentId, providerRef?, amount, reason?, method, destination? }` trong đó `destination?: PayerBankAccount` (số tài khoản giải mã trong bộ nhớ, không lưu/log), trả về `{ success, providerRef?, pending?, error? }` (#201).
- `PayoutGateway { lookupAccountName, createPayout, queryPayout }`
- Luật: trạng thái `Payment`, khớp tên, lịch chi, tính số tiền chi, chuyển sai.
- Điểm mở rộng chủ thể thanh toán (V1, #200): `SubjectSettler` cho từng chủ thể (`booking`, `event_registration`, `instant_request`, `verification_fee`), gom qua `SettlementDeps.subjects` và `liveSettlementDeps()` ở Functions. Mọi khoản chuyển khoản được xử lý thống nhất qua `settleTransfer`: phân bổ theo `subjectType`, ghi `TransferRecord` chống trùng độc lập cho từng chủ thể, và gọi settler tương ứng để cập nhật thực thể nghiệp vụ (`Booking`, `EventRegistration`...) cùng các bút toán ký quỹ.

Bản cài đặt: `Fake*Gateway` (emulator, dev, test; mô phỏng webhook và chuyển sai) và bản thật của tổ chức trung gian được chọn. Webhook là HTTP function (`onRequest`) có kiểm chữ ký; mọi lệnh gọi ra ngoài có `idempotencyKey`. Vì `packages/domain` không được import Node, `verifyWebhook` **không** nằm trên cổng miền: Functions kiểm chữ ký rồi đưa cho miền một `TransferNotification` đã xác thực (cổng miền: `createPayment`, `queryTransfers`, `issueRefund` và `provider`). Cờ `REAL_PAYMENTS` chỉ bật sau khi xong §11.

## 10. Chọn tổ chức trung gian

Ứng viên (nghiên cứu §B): 9Pay, ZaloPay, VNPay, Ngân Lượng, Bảo Kim, MoMo. Điều kiện bắt buộc khi hỏi:
1. Có dịch vụ thu hộ/chi hộ cho sàn và **giữ tiền tới khi có lệnh chi**, tối đa bao lâu (cần ≥ 60 ngày), có tính phí giữ không.
2. VietQR động + webhook có thông tin tài khoản người chuyển; MoMo và ZaloPay qua cùng đối tác hoặc tích hợp riêng.
3. API chi hộ tới mọi ngân hàng NAPAS 247, có `idempotency`, có **tra tên chủ tài khoản**.
4. **Tách phần phí của nền tảng** khi chi (cho `platform_fee`).
5. Hoàn về ví; giới hạn số ngày hoàn.
6. Sandbox, phí từng dịch vụ, thời gian ký hợp đồng.

## 11. Việc pháp lý trước khi bật tiền thật

1. Luật sư: xác nhận mô hình A1 (Nghị định 52/2024), hợp đồng ba bên (khách – thợ/studio – nền tảng), điều khoản sử dụng.
2. **Đăng ký sàn giao dịch thương mại điện tử** với Bộ Công Thương (online.gov.vn) trước khi mở cho người dùng thật.
3. Hợp đồng với tổ chức trung gian (§10).
4. Kế toán: khấu trừ thuế (Nghị định 117/2025), hoá đơn điện tử cho doanh thu nền tảng, xử lý phí cổng.
5. Hồ sơ đánh giá tác động dữ liệu cá nhân (spec xác minh §9).
6. Nếu gọi vốn nước ngoài: cấu trúc công ty và giới hạn sở hữu nước ngoài với dịch vụ sàn.

## 12. Màn hình

| Mã | Thay đổi |
|---|---|
| S04.03 | đổi tên "Đặt lịch 4/4 · Xem lại & thanh toán"; bảng tiền 100%, chọn phương thức, nút "Thanh toán {giá}" |
| S04.04 | màn VietQR / chờ ví (§3.2) |
| S06.05, S06.06 | §6.2, §6.3 |
| S22.01 | lịch sử thanh toán: bỏ chữ "cọc", thêm phương thức, hoàn tiền đang xử lý (đã làm ở #141) |
| **S22.04** | **Tài khoản nhận hoàn** (sheet, mới; đã làm ở #141, §5) |
| S23.02 | duyệt lần chi đầu, khoản `needs_review`, đối soát ngày, xuất báo cáo thuế |
| S23.03 | hoàn tiền thủ công (giữ) |

Mock đổi mọi chữ "cọc" sang mô hình 100%.

## 13. Kiểm thử

- Domain: máy trạng thái `Payment`; bảng chuyển sai §3.3; tính số tiền chi (hoa hồng 0% và > 0%, thuế, điều chỉnh); khớp tên (dấu, hoa thường, khoảng trắng); 72 giờ đổi tài khoản; lần chi đầu chờ duyệt; idempotency.
- Functions: webhook sai chữ ký bị từ chối; webhook lặp chỉ ghi một lần; job đối soát; `createPayouts` với `FakePayoutGateway` (thành công, thất bại, thử lại).
- Rules: client không ghi `Payment`, `Payout`, `ledger_entries`, tài khoản nhận tiền; số tài khoản chỉ đọc dạng che.
- App: S04.03, S04.04 (đếm ngược, tạo QR mới), S06.05, S06.06 (khớp, không khớp, chờ 72 giờ), S22.04.

## 14. Chia việc

1. Domain + cổng giả + Functions: `createPayment`, webhook, đối soát, chuyển sai, hoàn tiền.
2. Mốc và chi trả: `releaseMilestones`, `createPayouts`, duyệt lần chi đầu, thuế, hoa hồng cấu hình.
3. Tài khoản nhận tiền và S22.04.
4. App: S04.03, S04.04, S06.05, S06.06, S22.01; sửa chữ "cọc" toàn app.
5. Bản cài đặt thật sau khi chọn tổ chức trung gian (§10) và xong §11.
