# S23 · Kiểm duyệt (#166)

- **Issue:** #166, epic #83. **Ngày:** 2026-10-08. **Trạng thái:** đã làm trên API tự host và dashboard (be#43, 2026-12): `/v1/staff/reports`, `/v1/staff/suspensions`, `/v1/staff/accounts`, `/v1/staff/recruit-flags`, màn `/staff/reports`, `/staff/suspensions`, `/staff/recruit-flags`. Chạy trên PostgreSQL, không dùng Firestore, trigger, callable hay rules; các khối dữ liệu dạng Firestore bên dưới là thiết kế gốc, bảng thật ở `data-model/relational-schema.md` §2.11 và §2.13.
- **Dựa trên:** `../2026-10-08-dashboard-web-design.md` ("spec dashboard": quyền, `audit_log`, `staff_approvals` §5.4, mẫu hàng đợi), spec chính §3i.3 (S20), plan `../../plans/2026-10-07-s20-report-block.md` (#144, chưa merge; "plan S20"), plan `../../plans/2026-10-07-s27-studio-recruiting.md` (#151, chưa merge; "plan S27"), plan `../../plans/2026-10-07-s15-s16-job-posts.md` (#139).
- **Mock:** `docs/design/dashboard-mock.html#S23.05`, `#S23.16`, `#S23.17`.
- **Vai trò:** `admin`, `support`. Khoá hẳn chỉ `admin` đề xuất.

## 0. Quyết định

| # | Quyết định | Nguồn |
|---|---|---|
| D1 | Hai mức khoá tài khoản: **khoá tạm** 7 hoặc 30 ngày (admin, support) và **khoá hẳn** (chỉ admin đề xuất). Khoá hẳn tài khoản thợ đang có booking chưa xong hoặc tiền đang giữ cần người thứ hai (`staff_approvals`, `kind: account_ban`, người duyệt admin hoặc support). Admin mở khoá được. Thay "takedown user = disable vĩnh viễn" của plan S20 Decision 10. | chủ dự án 2026-10-08 |
| D2 | **Không tự ẩn** nội dung theo số báo cáo. Báo cáo được gộp theo nội dung; nội dung có từ 3 người báo cáo khác nhau, hoặc có lý do `scam`, đứng đầu hàng đợi và tô đỏ. | chủ dự án 2026-10-08 |
| D3 | Khoá (tạm hoặc hẳn) thì: Auth `disabled` + thu hồi token; với thợ, `photographers/{uid}.suspended = true` để cổng nhận đơn (`ProviderOrderGate`) từ chối và Tìm thợ không hiện. Booking đang chạy **không** tự huỷ; màn liệt kê chúng để hỗ trợ liên hệ khách. | luật tiền: không tự di chuyển tiền |
| D4 | Khoá tạm không đụng chi trả (tiền của việc đã làm). Khoá hẳn tạm giữ mọi khoản chi đang mở (`holdReason: 'account_banned'`); finance quyết ở S23.02 sau khi xem xét. | luật tiền, #163 |
| D5 | Staff xem được **5 tin trước và 5 tin sau** một tin nhắn bị báo cáo (người báo cáo là thành viên cuộc trò chuyện), mỗi lần xem ghi `audit_log` (`report.context_view`). | cần ngữ cảnh để phân xử quấy rối |
| D6 | Báo cáo mở rộng cho **việc đăng** (`job`, S15) và **tin tuyển** (`recruit_post`, S27). Gỡ = đóng tin bằng use case đóng có sẵn của #139 / #151 với lý do `staff_removed`. Điểm vào "Báo cáo" trên các màn đó do plan #166 thêm sau khi #139 / #151 merge. | các plan đó để staff tools cho #83 |

## 1. Màn và mã

| Mã | Màn | Route |
|---|---|---|
| S23.05 | Kiểm duyệt báo cáo (người dùng, bài, tin nhắn, sự kiện, việc đăng, tin tuyển) | `/staff/reports` |
| S23.16 | Tài khoản bị khoá: khoá, mở khoá, gia hạn | `/staff/suspensions` |
| S23.17 | Cờ tuyển thợ: chưa trả công, lôi kéo thợ | `/staff/recruit-flags` |

Thanh bên: nhóm "Hàng đợi" thêm Báo cáo · Cờ tuyển thợ; nhóm "Hệ thống" thêm Tài khoản bị khoá. Thẻ S23.09: báo cáo đang mở (đỏ khi có nội dung ưu tiên quá 24 giờ), cờ tuyển thợ mới.

## 2. S23.05 · Kiểm duyệt báo cáo

### 2.1 Gộp theo nội dung

Thiết kế gốc: trigger `onReportCreated` (không đổi `submitReport` của plan S20) cập nhật `report_targets/{targetType}_{targetKey}`. **Trên API (be#43)** không có trigger hay bảng gộp: view `report_targets_v` gộp `reports` mỗi lần đọc, cùng các trường dưới đây (`target_key` là `message:<chatId>~<id>` với tin nhắn, `<loại>:<id>` với loại khác; `snapshot` của báo cáo đầu tiên; `open_since` là báo cáo mở cũ nhất, hàng đợi và "quá hạn" tính theo nó, nên một nhóm đã xử lý lâu rồi mở lại vì báo cáo mới không nhảy ngay thành quá hạn; `status` là `open` hoặc `handled`).

```
report_targets/{id}
  targetType     user | post | message | event | job | recruit_post
  targetKey, targetId, chatId?, ownerId?
  snapshot       bản chụp của báo cáo đầu tiên {name, excerpt, imageUrl}
  reporterCount  số người báo cáo khác nhau
  reasons        {scam: 2, harassment: 1, …}
  priority       true khi reporterCount ≥ 3 hoặc có scam
  status         open | dismissed | actioned
  firstAt, lastAt, decidedBy?, decidedAt?, staffNote?, action?
```

Quyết định trên một nhóm đóng mọi báo cáo `open` của nó (`reports.status`, ghi chú, `decided_by`, `decided_at` như plan S20) trong một giao dịch. Báo cáo mới tới sau khi đã quyết thì nhóm mở lại (`status = open`), giữ lịch sử quyết định cũ. Quyết định lại một nhóm không còn báo cáo mở không đổi gì và trả quyết định đã lưu (`alreadyDecided: true`).

### 2.2 Bố cục

- Tab **Đang mở** · **Đã xử lý** (30 ngày); lọc theo loại nội dung.
- Bảng: loại (icon + nhãn), nội dung (tên hoặc trích ≤ 80 ký tự), chủ nội dung, số người báo cáo, lý do chính (chip; `scam` đỏ), báo cáo đầu lúc. Sắp: ưu tiên quá hạn, ưu tiên, rồi cũ nhất.
- `DetailPane`:
  - **Nội dung:** bản chụp lúc báo cáo cạnh **nội dung hiện tại** (đã xoá thì ghi "Đã bị xoá bởi chủ"). Ảnh của bài là ảnh công khai. Tin nhắn: nút "Xem ngữ cảnh" (D5).
  - **Chủ nội dung:** tên, vai trò, tuổi tài khoản, đã xác minh chưa, số lần bị xử lý trước, trạng thái khoá; link S23.04 (thợ) và S23.16.
  - **Các báo cáo:** mỗi dòng người báo cáo (tên, tuổi tài khoản), lý do, ghi chú, lúc. Tài khoản báo cáo tạo dưới 7 ngày có chip "Tài khoản mới" (dấu hiệu báo cáo hàng loạt).
  - Chân: chính **"Gỡ nội dung…"** (người dùng: **"Khoá tài khoản…"**); phụ **"Bỏ qua…"**.
- **Gỡ nội dung…** → hộp: hậu quả theo loại (bài: xoá bài và ẩn khỏi timeline sự kiện; tin nhắn: tin biến mất khỏi cuộc trò chuyện (be#43: **chưa có** dòng "Tin nhắn đã bị gỡ", xem §5.2); việc đăng / tin tuyển: đóng tin, báo giá hoặc đơn ứng tuyển đang mở được đóng theo luật của tin; sự kiện: không gỡ ở đây, chỉ một dòng chữ chỉ sang màn quản lý sự kiện, chưa có link cho tới khi màn đó có (#168, be#45)), ô đánh dấu "Khoá luôn chủ nội dung" mở thêm lựa chọn 7 ngày / 30 ngày / khoá hẳn (khoá hẳn chỉ admin), ghi chú 5–500 ký tự, nút đỏ "Gỡ".
- **Bỏ qua…** → ghi chú → `dismiss`.
- **Quá hạn:** nội dung ưu tiên quá 24 giờ, còn lại quá 72 giờ.

### 2.3 Chấp nhận

Ba người báo cáo cùng một bài cho ra một dòng có số 3 và tô đỏ; gỡ bài đóng cả ba báo cáo; người báo cáo không nhận tên staff; mỗi lần xem ngữ cảnh tin nhắn có một dòng audit; báo cáo sự kiện không có nút gỡ.

## 3. S23.16 · Tài khoản bị khoá

Thiết kế gốc (trên API là bảng `moderation` và `moderation_history`, `relational-schema.md` §2.11):

```
moderation/{uid}                      (server-only)
  status       active | suspended | banned
  until        thời điểm hết khoá tạm, null khi khoá hẳn
  reason       mã: harassment | scam | spam | inappropriate | stolen_photos | impersonation | fake_account | other
  note, by, at
  history[]    các lần khoá / mở trước
```

- **Bố cục:** tab **Đang khoá** · **Lịch sử**. Bảng: người dùng, vai trò, mức (Tạm 7 ngày / Tạm 30 ngày / Khoá hẳn), tới lúc, lý do, người khoá. `DetailPane`: lịch sử khoá, báo cáo liên quan, **booking chưa xong** (vai trò khách hoặc thợ, link), **tiền đang giữ và khoản chi đang mở** (chỉ số tiền). Nút chính "Khoá tài khoản…" ở đầu trang (tìm theo email hoặc uid bằng `findAccountForStaff`, `POST /v1/staff/accounts/find`, quyền `account.suspend`; be#43 thay `findUserForStaff` vốn chỉ dành cho admin). Trong chi tiết: "Gia hạn…", "Chuyển thành khoá hẳn…" (admin), "Mở khoá…" (admin).
- **Khoá** → hộp: mức, lý do, ghi chú; hộp nêu số booking chưa xong và số tiền đang giữ. Khoá hẳn thợ có booking chưa xong hoặc tiền đang giữ → "Gửi duyệt lần hai".
- **Hết hạn khoá tạm:** job `staff.liftExpiredSuspensions` chạy **mỗi giờ** (`0 * * * *`, be#43; spec gốc ghi hằng ngày): đặt `moderation` về `active`, `suspended = false`, ghi `moderation_history`, audit `account.suspension_expire` với actor `system`, rồi đồng bộ Auth. Cổng truy cập của API đã tự tôn trọng `until`, nên tài khoản dùng lại API ngay khi hết hạn; riêng Firebase Auth thì khi khoá tạm, API xếp thêm một lần đồng bộ trễ đúng lúc `until` (`staff.syncAccountAccess`), nên Auth bật lại ngay lúc đó chứ không chờ tới lượt job theo giờ.
- **App (nhỏ, cùng plan):** đăng nhập gặp `auth/user-disabled` thì S01.03 hiện "Tài khoản đang bị khoá. Liên hệ hỗ trợ: {SUPPORT_EMAIL}" (ẩn email khi chưa cấu hình); S03.01 của thợ `suspended` hiện như "Chưa nhận đơn". **Chưa làm ở app (be#43 chỉ làm API):** S01.03 "Tài khoản đang bị khoá" phải xử lý cả `403 account_suspended` của API (token cấp trước lúc khoá vẫn hợp lệ cho tới khi hết hạn) lẫn `user-disabled` của Firebase; đã báo ở #51 và be#60.
- **Chấp nhận:** thợ bị khoá tạm không xuất hiện ở Tìm thợ và không nhận được booking mới (`not_accepting_orders`); hết hạn thì tự mở; khoá hẳn tạm giữ khoản chi đang mở với lý do `account_banned`; khoá tạm thì không.

## 4. S23.17 · Cờ tuyển thợ

Plan S27: job cộng tác còn `due` 7 ngày sau hạn, hoặc `disputed`, thêm một cờ vào `unpaidFlags` của studio; 3 cờ trong 90 ngày đặt `recruitBlockedUntil = now + 30 ngày`; cờ không tự xoá; tín hiệu lôi kéo thợ ghi `staff_flags/poach_{photographerId}_{customerId}`, chỉ để staff xem.

- **Tab Chưa trả công:** studio có cờ trong 90 ngày. Bảng: studio, số cờ, khoá đăng tin tới, cờ mới nhất. `DetailPane`: từng cờ (job cộng tác, cộng tác viên, thù lao, lý do `overdue` / `disputed`, ngày), trạng thái trả công của job (`due`, `paid_reported`, `disputed`), link hội thoại cộng tác (chỉ đọc, ghi audit như D5). Thao tác: **"Gỡ khoá đăng tin…"** (xoá `recruitBlockedUntil`, giữ cờ) và **"Xoá cờ…"** (cờ sai, ví dụ hai bên đã xác nhận đã trả), cả hai bắt ghi chú.
- **Tab Lôi kéo thợ:** `staff_flags` `kind = collab_poaching` chưa xử lý. Bảng: thợ, khách, studio, số booking riêng kể từ job cộng tác, ngày. `DetailPane`: các job cộng tác và booking riêng (ngày, giá). Thao tác: "Đánh dấu đã xem…" (ghi chú). Không có hình phạt tự động; staff muốn xử lý thì dùng S23.16.
- **Chấp nhận:** gỡ khoá đăng tin cho studio đăng tin ngay; xoá một cờ làm giảm số cờ trong 90 ngày nhưng không tự gỡ khoá đang có.

## 5. Bảng quyền và backend

**`StaffAction` thêm:** `report.view`, `report.decide`, `report.context_view`, `account.suspend`, `recruit_flag.view`, `recruit_flag.decide` (admin, support); `account.ban`, `account.unsuspend` (admin); `account.ban.decide` (admin, support). `APPROVAL_KINDS` thêm `account_ban` (cần hai người khi chủ tài khoản là thợ có booking chưa xong hoặc tiền đang giữ).

| Thao tác | Operation (API `/v1/staff`, `api/paths/staff-moderation.yaml`) | Quyền | Ghi chú |
|---|---|---|---|
| Hàng đợi báo cáo | `GET /reports` (`listStaffReports`), `GET /reports/{targetKey}` (`getStaffReport`) | `report.view` | Một dòng mỗi nhóm nội dung (§2.1). Chi tiết có bản chụp và nội dung hiện tại, chủ nội dung và trạng thái khoá, từng báo cáo. |
| Xem ngữ cảnh tin nhắn | `GET /reports/{targetKey}/context` (`getReportContext`) | `report.context_view` | Chỉ nhóm `message`: 5 tin trước, 5 tin sau; mỗi lần xem một dòng audit `report.context_view`. |
| Quyết định | `POST /reports/{targetKey}/decide` (`decideStaffReport`, domain `decideReportTarget`, body `{action: 'dismiss' \| 'takedown', suspend?: {level: 'd7' \| 'd30' \| 'ban', reason}, note}`) | `report.decide`; `suspend` cần thêm `account.suspend` (d7, d30) hoặc `account.ban` (ban) | Đóng mọi báo cáo mở của nhóm và gỡ nội dung, khoá chủ nội dung trong cùng một giao dịch; một dòng audit `report.decide` (`diff.takedown = staff_removed`). Báo cáo `user` chỉ gỡ được bằng cách khoá (`suspend` bắt buộc). |
| Danh sách khoá | `GET /suspensions` (`listStaffSuspensions`), `GET /suspensions/{uid}` (`getStaffSuspension`) | `account.suspend` (admin, support; spec không có quyền xem riêng) | Tab Đang khoá · Lịch sử; dòng có `actorName` (tên trong Auth, rồi email, rồi tên hồ sơ; `null` cho `system`). Chi tiết: lịch sử, báo cáo liên quan, booking chưa xong, tiền đang giữ và khoản chi đang mở (chỉ số tiền), yêu cầu khoá hẳn đang chờ. |
| Tìm tài khoản | `POST /accounts/find` (`findAccountForStaff`) | `account.suspend` | Theo email hoặc uid (trong thân yêu cầu, không nằm trên URL). |
| Khoá tạm, gia hạn | `POST /accounts/{uid}/suspend` (`suspendAccount`, `{level: 'd7' \| 'd30', reason, note}`, không nhận trường nào khác) | `account.suspend` | D3; đang khoá tạm thì gia hạn tới mốc mới; audit `account.suspend`. |
| Khoá hẳn | `POST /accounts/{uid}/ban` (`banAccount`, `{reason, note}`, không nhận trường nào khác) | `account.ban` (chỉ admin) | D3, D4. Còn booking chưa xong, tiền đang giữ hoặc khoản chi đang mở thì mở yêu cầu `account_ban` ở `staff_approvals` (người duyệt có `account.ban.decide`: admin, support, không phải người đề xuất); khi duyệt mới khoá và giữ khoản chi. |
| Mở khoá | `POST /accounts/{uid}/lift` (`liftSuspension`, `{note}`, không nhận trường nào khác) | `account.unsuspend` (chỉ admin) | Không tự tiếp tục khoản chi đang giữ; audit `account.unsuspend`. |
| Cờ chưa trả công | `GET /recruit-flags/unpaid` (`listStaffUnpaidFlags`), `GET /recruit-flags/unpaid/{studioId}` (`getStaffUnpaidFlags`), `GET …/chats/{chatId}` (`getRecruitFlagChat`) | `recruit_flag.view` | Xem hội thoại cộng tác chỉ đọc, audit `recruit_flag.chat_view` (như D5). |
| Xoá cờ | `POST /recruit-flags/unpaid/{studioId}/flags/{flagId}/remove` (`removeUnpaidFlag`) | `recruit_flag.decide` | id cờ `<bookingId>~<collaboratorId>~overdue\|dispute`; bỏ một phần tử của `unpaid_flags`, giữ mốc `*_flagged_at` của job (quét không thêm lại), không gỡ khoá đang có; audit `recruit_flag.remove`. |
| Gỡ khoá đăng tin | `POST /recruit-flags/unpaid/{studioId}/lift-block` (`liftRecruitBlock`) | `recruit_flag.decide` | Xoá `recruit_blocked_until`, giữ cờ; audit `recruit_flag.lift_block`. |
| Cờ lôi kéo thợ | `GET /recruit-flags/poaching` (`listStaffPoachingFlags`), `GET …/{flagId}` (`getStaffPoachingFlag`), `POST …/{flagId}/review` (`reviewStaffFlag`) | `recruit_flag.view`; đánh dấu đã xem cần `recruit_flag.decide` | `staff_flags` thêm `reviewed_by`, `reviewed_at`, `review_note`; audit `recruit_flag.review`. |

Mọi thao tác ghi (trừ tìm tài khoản) cần ghi chú 5–500 ký tự, nhận `Idempotency-Key`, và ghi `audit_log` trong cùng giao dịch. Finance và sales nhận 403 ở mọi đường dẫn trên.

### 5.1 Thao tác của API (be#43)

- **Cổng truy cập:** hook toàn cục trả `403 account_suspended` cho tài khoản đang khoá (tạm còn hạn hoặc hẳn), cả khi token còn hạn (token cấp trước lúc khoá vẫn dùng được cho tới khi hết hạn, chỉ nhận 403). `ensureProfile` (`PUT /v1/me`) được miễn để app lấy được hồ sơ trước khi hiện S01.03; lời gọi có cổng đầu tiên sau đó nhận `account_suspended`.
- **Nhận đơn và Tìm thợ:** `photographers.suspended` (chỉ máy chủ ghi, cùng giao dịch với `moderation`); cột dẫn xuất `accepting_orders = verified and onboarding_complete and not suspended`, nên mọi cổng nhận đơn và Tìm thợ (`/v1/discovery/candidates`) loại thợ bị khoá mà không cần sửa từng nơi. Domain `acceptsOrders` cũng thêm `suspended` cho Functions.
- **Firebase Auth** theo `moderation` qua job `staff.syncAccountAccess` sau khi giao dịch commit (tắt và thu hồi token khi đang khoá, bật lại khi không); job đọc trạng thái lúc chạy nên chạy lại hay chạy trễ đều cho cùng kết quả, và lỗi Firebase chỉ làm hỏng job (pg-boss thử lại), không bao giờ làm hỏng thao tác khoá.
- **Gỡ bài:** xoá mềm bài (mất khỏi feed và hồ sơ), xoá các dòng `event_posts` của bài và đếm lại `post_count` của từng sự kiện. Bài cũng rời album của nó trong cùng giao dịch: album đếm lại số bài, ảnh bìa chuyển sang ảnh đầu của bài đầu tiên còn lại (hoặc bỏ trống), album không còn bài thì ẩn; ảnh bìa album, thẻ Chụp ngay và ảnh đánh giá đều bỏ qua bài đã xoá.
- **Gỡ tin nhắn:** xoá nội dung, tệp, toạ độ và đặt `deleted_at`; xem trước của danh sách chat tính lại từ tin mới nhất còn lại (null khi không còn), ghim trên tin đó bị gỡ; màn chat đang mở bỏ tin ngay.
- **Gỡ việc đăng, tin tuyển:** dùng use case riêng của staff, `closeJobByStaff` và `closeRecruitPostByStaff`, **không** phải use case đóng của chủ tin (#139 / #151): không kiểm chủ tin (đóng được tin của bất kỳ ai), không trừ lượt thao tác trong ngày của studio, và tin không còn mở hoặc không còn tồn tại thì không làm gì (nhóm báo cáo vẫn đóng `actioned`) (trả `false`, không báo `conflict` như khi chủ tin đóng). Phần dọn dẹp giống khi chủ tin đóng: báo giá đang gửi thành `not_selected`, lời mời và ghép đôi đang mở đóng theo; tin tuyển giảm số tin đang mở một lần và từ chối mọi đơn còn `applied`. Việc đăng đang có khách thanh toán dở thì vẫn `conflict` như khi chủ tin đóng. Lý do `staff_removed` chỉ nằm ở audit (không có cột lý do đóng).
- **Sự kiện:** `decideStaffReport` với `takedown` trả `not_eligible`, `details.screen = 'events'`; dashboard hiện chữ chỉ sang màn quản lý sự kiện, không link.
- **Khoá tài khoản nhân viên:** khoá tạm hay khoá hẳn một nhân viên đang hoạt động chỉ admin làm được (support nhận `staff_forbidden`); không ai tự khoá mình (`409 conflict`, `details.reason = 'self'`); không khoá được khi sau đó không còn admin hoạt động nào khác ngoài người bị khoá và người thao tác (`409 last_admin`), nên đội chỉ có hai admin phải hạ quyền một người trước. Luật này nằm ở domain và áp cho mọi đường khoá: khoá tạm, khoá hẳn, quyết định báo cáo kèm khoá, và lúc duyệt `account_ban`. Dashboard chưa có câu riêng cho trường hợp tự khoá (hiện câu "Dữ liệu vừa thay đổi").
- **Khoá hẳn cần người thứ hai:** quyết định báo cáo kèm khoá hẳn vẫn đóng nhóm báo cáo (`actioned`) ngay, còn việc khoá chờ duyệt (`suspension.status = awaiting_second_approval`); yêu cầu đang chờ hiện ở S23.15 và ở chi tiết S23.16. Khi duyệt, `run` của `account_ban` khoá và chuyển khoản chi `needs_approval` / `pending` sang `on_hold` với `holdReason: 'account_banned'`.
- **Thẻ S23.09:** `reports_open` (nhóm đang mở; trễ khi nhóm ưu tiên mở quá 24 giờ, nhóm khác quá 72 giờ, tính theo `open_since`); `recruit_flags_new` = cờ lôi kéo chưa xem + cờ chưa trả công thêm trong 7 ngày; trễ khi cờ lôi kéo chưa xem quá 72 giờ (cờ chưa trả công không có bước xem nên không bao giờ trễ).
- Migration `1797200000001_staff_moderation`: `moderation`, `moderation_history`, cột thật của `reports` (`chat_id`, `target_owner_id`, `snapshot`, `blocked`), `target_type` thêm `job`, `recruit_post`, `photographers.suspended`, `staff_flags` thêm cột xem xét, view `report_targets_v`. **Không** có bảng cờ chưa trả công riêng (`relational-schema.md` §2.13).

### 5.2 Giới hạn đã biết và khác biệt

- **Tin nhắn bị gỡ biến mất, không có dòng "Tin nhắn đã bị gỡ"** như §2.2: hiện dòng đó cần đổi hợp đồng đọc chat và app; đã ghi là lỗ hổng của app (#58).
- **Luồng SSE đang mở không bị cắt** khi khoá: tài khoản chỉ nhận sự kiện của chính mình, luồng đóng khi token hết hạn.
- **Tạm ngưng đối tác dịch vụ đi kèm (be#61)** là chuyện khác: `partner_profiles.suspended_at` chỉ tắt hồ sơ đối tác, còn S23.16 khoá cả tài khoản; hai cái không gộp.
- **Hết hạn khoá tạm mỗi giờ** thay vì hằng ngày (§3).
- **App:** S01.03 chưa xử lý `403 account_suspended` (§3; #51, be#60).
- CLI `npm run reports` của `firebase/functions/tools` vẫn chạy trên Firestore khi Firebase còn đóng băng; đường chính của staff là dashboard và API này.

## 6. Chi phí

PostgreSQL tự host: không tính theo lượt đọc. Không có trigger; view `report_targets_v` gộp theo chỉ mục `ix_reports_target` mỗi lần đọc (vài chục nhóm mở). Job hết hạn mỗi giờ: một truy vấn theo `ix_moderation_status_until`, tối đa 500 tài khoản mỗi lượt. Mỗi lần khoá: một hoặc hai job đồng bộ Auth. Cộng thêm **~$0**.

## 7. Kiểm thử

- **Domain (`packages/domain`), API (`test/staff/` của booking-be)**, thay cho Functions và Rules của thiết kế gốc:
- **Domain:** gộp báo cáo (ba người khác nhau → `reporterCount` 3, `priority`; một người báo hai lần không tăng); quyết định đóng mọi báo cáo mở; báo cáo sau khi quyết mở lại; `acceptsOrders` false khi `suspended`; khoá hẳn thợ có tiền giữ đi qua `staff_approvals`, khoá tạm thì không; `liftExpiredSuspensions` chỉ mở khoá đã hết hạn.
- **Functions:** support không khoá hẳn được; finance, sales bị từ chối mọi thao tác; `banAccount` giữ khoản chi `pending`/`needs_approval` với `account_banned`; `getReportContext` chỉ cho `message`.
- **Rules:** client không đọc `report_targets`, `moderation`, `staff_flags`.
- **App:** S01.03 với `auth/user-disabled` hiện câu khoá (có và không có `SUPPORT_EMAIL`).
- **API:** cổng `403 account_suspended` (miễn `ensureProfile`), thợ bị khoá không nhận đơn và không ở Tìm thợ, gỡ từng loại nội dung, khoá hẳn có tiền đi qua người thứ hai và giữ khoản chi khi duyệt, job hết hạn và đồng bộ Auth chạy lại không đổi kết quả, xoá cờ không bị quét thêm lại; finance, sales nhận 403.
- **Playwright (`apps/dashboard/e2e/moderation.spec.ts`, seed `SEED_MODERATION` của `contract-world.ts`):** support gỡ bài bị ba người báo cáo và khoá chủ bài 7 ngày (không có lựa chọn "Khoá hẳn") → chủ bài nhận `403 account_suspended`, không còn ở Tìm thợ, S23.16 có dòng tới đúng 7 ngày sau và tên người khoá; admin khoá hẳn thợ còn khoản chi → chờ người thứ hai; support duyệt ở S23.15 → khoản chi `on_hold` (`account_banned`) ở S23.02; S23.17 hiện studio có ba cờ và cờ lôi kéo. Chạy trên docker compose với `MFA_DEV_BYPASS=1`.

## 8. Phụ thuộc

- Cứng: #162, #144 (S20). S23.17 cần #151 (S27); báo cáo việc đăng cần #139.
- Plan có thể chia: S23.05 + S23.16 sau #144; S23.17 và các loại `job` / `recruit_post` sau #151 / #139.

## 9. Câu hỏi mở (có mặc định)

| # | Câu hỏi | Mặc định |
|---|---|---|
| Q1 | Bài của tài khoản bị khoá hẳn có tự ẩn khỏi feed? | Không; gỡ từng bài qua báo cáo. Hồ sơ thợ hiện như "Chưa nhận đơn" |
| Q2 | Người báo cáo có được báo kết quả? | Không gửi thông báo |
| Q3 | Tiền của thợ bị khoá hẳn sau khi xét xong | Finance quyết ở S23.02 (chi hoặc giữ chờ khiếu nại); chưa có luật tự động |

## 10. S23.24 · Ảnh bị chặn và khiếu nại (be#84)

Thêm sau #166, spec [`../2026-12-01-image-contact-scan-design.md`](../2026-12-01-image-contact-scan-design.md) §4.5. Mock `dashboard-mock.html#S23.24`, `#S23.24-void`.

- `/staff/image-flags`, quyền `admin` và `support`; mục "Ảnh bị chặn" trong nhóm Hàng đợi, sau "Báo cáo".
- Tab **Khiếu nại** (cũ nhất trước, quá 24 giờ thì đỏ), **Chưa quét được** (`unchecked_final`), **Đã xử lý**.
- Khung chi tiết: ảnh qua liên kết nội bộ 1 giờ, khung đỏ quanh vùng chữ máy đọc được; đoạn đã che, nguồn, lý do khiếu nại, các vi phạm trong 90 ngày, hình phạt đang có; ô ghi chú.
- **Giữ vi phạm** (nút chính) gửi kết quả cho người dùng. **Huỷ vi phạm (đọc nhầm)…** mở hộp xác nhận hiện hình phạt trước và sau khi tính lại; nút không đỏ.
- Tab Chưa quét được: "Gỡ ảnh và ghi vi phạm…" hoặc "Ảnh sạch".
- Mọi quyết định ghi `audit_log`.
