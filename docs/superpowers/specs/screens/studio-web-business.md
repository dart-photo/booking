# S28 · Studio trên web: kinh doanh (#169)

- **Issue:** #169, epic #83; bản cài đặt trên API là booking-be#46 (2026-12). **Ngày:** 2026-10-09, cập nhật 2026-12-16 cho API Node.js + PostgreSQL. **Trạng thái:** đã cài đặt trên nhánh của booking-be#46 (chưa merge).
- **Dựa trên:** `../2026-10-08-dashboard-web-design.md` ("spec dashboard"), `./studio-web-operations.md` (#167, W1–W5, `StudioShell`), spec 10-05 §5 và plan `../../plans/2026-10-07-s15-s16-job-posts.md` (#139; việc đăng, báo giá), plan `../../plans/2026-10-07-s06-work-earnings.md` (#134, đã merge; thu nhập, chi trả), spec cà chua/gạch 10-06 và spec studio §6 (đánh giá hai bên), plan `../../plans/2026-10-07-s07-chat.md` (#131, đã merge; hội thoại). Cách làm theo API: `./studio-web-operations.md` (booking-be#44).
- **Mock:** `docs/design/dashboard-mock.html#S28.06` … `#S28.10`.
- **Ai dùng:** chủ studio, qua `requireStudioOwner()` ở dashboard và `studioOwnerGate()` ở API. Không cần TOTP. Id studio luôn là uid trong token, không bao giờ lấy từ đường dẫn, query hay body.

## 0. Quyết định

| # | Quyết định | Lý do |
|---|---|---|
| B1 | Như #167 W1: web dùng lại đúng operation `/v1` của app (`createService`, `updateService`, `submitQuote`, `sendMessage`…) với ID token của chủ studio, không có luật riêng. Gói dịch vụ không có endpoint "ghi trực tiếp" riêng cho web: hộp thêm/sửa gọi `createService` / `updateService`, kiểm bằng `validateServiceInput` của domain như app. Phần riêng của web chỉ là ba **bản đọc** `GET /v1/studio/{packages,earnings,reviews}` (§1). | spec dashboard D2 |
| B2 | **Đổi tài khoản nhận tiền vẫn làm trong app** (cần OTP và tra tên, plan S06 Decision 8–12); web chỉ hiện tài khoản (•••• 4 số) và link "Đổi trong app". | an toàn tài khoản tiền |
| B3 | **Trả lời đánh giá chưa có** (app cũng chưa có); web chỉ xem. Ghi là câu hỏi mở. | chưa có trong spec nào |
| B4 | Tin nhắn trên web: chữ và ảnh. Ảnh đi đúng đường của app: `createFile` với purpose `chat` (presigned POST, trình duyệt nén trước theo quy định ảnh chat), `completeFile`, rồi `sendMessage` với `fileId`; luật hỏi trước, chặn và đóng hội thoại giữ nguyên (`sendMessage`). Không có callable `createChatImageUploadUrl`. | D2, #131 |
| B5 | Thu nhập có nút **"Tải CSV theo tháng"** (route handler của BFF dựng tệp từ lớp đọc); không có số tài khoản trong tệp. | studio cần cho kế toán |

## 1. Màn và mã

| Mã | Màn | Route |
|---|---|---|
| S28.06 | Gói dịch vụ: danh sách, thêm, sửa, ẩn | `/studio/packages` |
| S28.07 | Báo giá: việc đang tuyển phù hợp, báo giá của tôi, gửi báo giá | `/studio/quotes` |
| S28.08 | Thu nhập và chi trả | `/studio/earnings` |
| S28.09 | Đánh giá của studio | `/studio/reviews` |
| S28.10 | Tin nhắn | `/studio/messages`, `/studio/messages/:chatId` |

Thanh bên `StudioShell` nhóm "Kinh doanh": Gói dịch vụ · Báo giá · Thu nhập · Đánh giá · Tin nhắn (số tin chưa đọc).

### Màn, operation và đường dẫn `/v1`

Các đường dẫn `/v1/studio/*` (ba bản đọc của S28.06, S28.08, S28.09 và hai operation của S28.10 ở §6.1) đứng sau `studioOwnerGate()` (không phải chủ studio: 403 `permission_denied`, không có dữ liệu) và trả `cache-control: no-store`. Các operation còn lại là của app, tự kiểm người gọi.

| Màn | Operation (`operationId`) | Method và đường dẫn | Ghi chú |
|---|---|---|---|
| S28.06 | `listStudioPackages` | `GET /v1/studio/packages` | mọi gói của studio, gói ẩn gồm cả (`active: false`), kèm `bookings90d` |
| S28.06 | `createService` | `POST /v1/me/photographer/services` | thêm gói; có `Idempotency-Key` |
| S28.06 | `updateService` | `PATCH /v1/me/photographer/services/{serviceId}` | sửa gói; **ẩn gói = `{active: false}`**, không xoá |
| S28.07 | `listOpenJobs` | `GET /v1/jobs?mode=fit\|near&specialtyId&budgetOnly` | việc đang tuyển phù hợp với studio |
| S28.07 | `getJob` | `GET /v1/jobs/{jobId}` | chi tiết việc cho hộp gửi báo giá |
| S28.07 | `submitQuote` | `PUT /v1/jobs/{jobId}/quotes/me` | một báo giá mỗi (việc, thợ); PUT idempotent nên không cần `Idempotency-Key`; lỗi liên hệ có `details.field` |
| S28.07 | `withdrawQuote` | `POST /v1/jobs/{jobId}/quotes/me/withdraw` | rút khi còn `submitted` |
| S28.07 | `listMyQuotes` | `GET /v1/me/quotes` | tab "Báo giá của tôi" |
| S28.08 | `getStudioEarnings` | `GET /v1/studio/earnings?month=YYYY-MM` | ba ô, bảng khoản theo booking, lần chi trả của tháng, tài khoản đã che |
| S28.08 | (BFF, không phải `/v1`) | `GET /studio/earnings/export?month=YYYY-MM` | CSV dựng từ `getStudioEarnings`; 401 / 403 / 400 theo mã trạng thái |
| S28.09 | `getStudioReviews` | `GET /v1/studio/reviews?verdict&photographerId&after&limit` | `{tomatoPercent, count, brickReasons, members, page}` |
| S28.10 | `listChats` | `GET /v1/chats` | hội thoại của studio, chưa đọc kèm theo |
| S28.10 | `listChatMessages` | `GET /v1/chats/{chatId}/messages?since` | tin mới nhất trước; `since` chỉ lấy tin mới hơn |
| S28.10 | `sendMessage` | `POST /v1/chats/{chatId}/messages` | `clientId` là khoá chống ghi hai lần |
| S28.10 | `markChatRead` | `PUT /v1/chats/{chatId}/read` | mở hội thoại thì đánh dấu đã đọc |
| S28.10 | `createFile`, `completeFile` | `POST /v1/files`, `POST /v1/files/{fileId}/complete` | purpose `chat`, ảnh đính kèm |
| S28.10 | `createGroupChat` | `POST /v1/chats/groups` | tạo nhóm `{title, memberIds}`; có `Idempotency-Key`; §6.1 |
| S28.10 | `listChatMembers` | `GET /v1/chats/{chatId}/members?includeFormer` | thành viên (tên, ảnh, vai, phía), không có liên hệ |
| S28.10 | `addGroupChatMembers` | `POST /v1/chats/{chatId}/members` | chủ nhóm thêm 1–19 người |
| S28.10 | `removeGroupChatMember` | `DELETE /v1/chats/{chatId}/members/{userId}` | chủ nhóm xoá một người |
| S28.10 | `leaveGroupChat` | `POST /v1/chats/{chatId}/leave` | thành viên (trừ chủ nhóm) rời nhóm |
| S28.10 | `updateGroupChat` | `PATCH /v1/chats/{chatId}` | đổi tên nhóm `{title}` |
| S28.10 | `closeGroupChat` | `POST /v1/chats/{chatId}/close` | đóng nhóm, cuối cùng |
| S28.10 | `openStudioChat` | `POST /v1/studio/chats` | `{customerId}` → `{chatId}`: mở hoặc tạo chat 1-1 do studio bắt đầu (sau `studioOwnerGate()`) |
| S28.10 | `listStudioChatCandidates` | `GET /v1/studio/chat-candidates?q&side&limit` | người có thể chọn trong hộp "Tin nhắn mới" (sau `studioOwnerGate()`) |

### Quyết định cài đặt (booking-be#46)

- **R1.** `createChatImageUploadUrl` và `markChatRead` kiểu callable **không được xây**: presigned POST của `POST /v1/files` (purpose `chat`) và `PUT /v1/chats/{chatId}/read` thay thế. Ảnh đã tải xong mà `sendMessage` trả `not_ready` (job `media.process` chưa chạy xong) thì web gửi lại cùng `clientId` tối đa 10 lần, mỗi lần cách 1 giây; quá 10 giây thì báo lỗi.
- **R2.** `saveServicePackage`, `hideServicePackage`, `validateServicePackage` **không được xây**: `createService` / `updateService` và `validateServiceInput` của domain đã có. Dịch vụ không có cột số vòng sửa nên bảng gói **không có "số vòng sửa"** (bản thảo ghi có). Không có "Hiện lại": gói đã ẩn chỉ hiện lại được trong app. `updateService` không nhận `null`, nên **số ảnh, số ảnh chỉnh, ngày giao đã đặt không bỏ trống được từ web** (báo "nhập 0 nếu không áp dụng"); gói chưa đặt thì để trống được.
- **R3.** Giá cuối tuần (dart-photo/booking#316) **chưa có**: S28.06 chỉ hiện và sửa đúng các trường của gói hiện tại (tên, giá, thời lượng, số ảnh, số ảnh chỉnh, ngày giao). Khi spec của dart-photo/booking#316 được duyệt thì thêm trường đó vào hộp sửa và vào `listStudioPackages`.
- **R4.** Đánh giá: đầu trang và danh sách là các dòng `subject_type = 'studio'` của studio (mới nhất trước, `deleted_at is null`); tỉ lệ cà chua của từng thành viên là các dòng `subject_type = 'photographer'` có `via_studio_id = studioId`. "Chụp bởi" lấy `assignee_name` của dòng studio, không có thì của dòng thợ qua studio; lọc theo thợ dựa trên dòng thợ đó. Đầu trang và phần thành viên **không đổi theo bộ lọc**. Danh sách không có nút trả lời (B3).
- **R5.** Thu nhập đọc qua các hàm của domain (`earningsOf`, `earningItemOf`, `summarizeEarnings`) trên bảng `payments` và `payouts`, không viết lại luật tiền bằng SQL. Tháng là **ngày chụp** (`bookings.day`, Asia/Ho_Chi_Minh) của khoản booking. Ba ô cộng **thực nhận** của các dòng **không bị khiếu nại**, nên tổng ba ô ở web khác `getMyEarnings` của app đúng phần khoản đang khiếu nại (dòng khiếu nại vẫn nằm trong bảng và trong CSV, trạng thái "Đang khiếu nại"). Booking chia mốc thì phần giữ / chờ chi trả / đã nhận được co theo thực nhận (phần dư vào mốc lớn nhất), nên có thể lệch vài đồng giữa các ô. Lần chi trả của tháng là các `payouts` tạo trong tháng đó, số tiền là `amount_net`. Đọc toàn bộ khoản của studio rồi lọc tháng ở tầng ứng dụng nên chậm dần khi lịch sử dài.
- **R6.** Các bản đọc nằm ở `src/modules/staff/studio/` của booking-be (`routes-business.ts`, `pg/packages_reader.ts`, `pg/earnings_reader.ts`, `pg/reviews_reader.ts`); hợp đồng ở `api/paths/studio-web-business.yaml`, `api/schemas/studio-web-business.yaml`. Không thêm hàng nào vào mô hình dữ liệu; chỉ thêm chỉ mục từng phần `ix_reviews_via_studio (via_studio_id, created_at desc)`.

Các quyết định thay đổi hành vi so với bản thảo đầu:

- **Số booking 90 ngày** đếm booking của gói không ở trạng thái nháp / huỷ / từ chối / hết hạn có **ngày chụp** từ hôm nay trừ 90 ngày tới hôm nay (Asia/Ho_Chi_Minh); booking tương lai không tính.
- **Báo giá:** hộp gửi báo giá là **khung bên cạnh danh sách** (theo mock), không phải hộp thoại. Form dùng "Ảnh chỉnh" và "Số vòng sửa" bắt buộc (theo `submitQuote`) thay cho "số ảnh". Không có số đếm trên tab và không có bộ lọc trạng thái ở "Báo giá của tôi".
- **Thu nhập:** nút CSV là nút phụ (mock không vẽ nút chính ở màn này). Bảng lần chi trả có (spec có, mock không vẽ). Banner chưa có tài khoản ghi số tiền = đang giữ + chờ chi trả.
- **Đánh giá:** không có dòng phụ "gạch nhiều nhất" của mock (danh sách lý do đã cho cùng số liệu).
- **Tin nhắn:** API danh sách hội thoại không có tên khách, nên dashboard gọi `getUser` cho từng hội thoại (mỗi 30 giây và cho số chưa đọc ở thanh bên) và `getChat` mỗi 10 giây khi lấy tin mới: nhiều lời gọi với studio có nhiều hội thoại.

## 2. S28.06 · Gói dịch vụ

- **Bố cục:** bảng gói (tên, giá, thời lượng, số ảnh chỉnh, ngày giao, trạng thái Đang bán / Đã ẩn, số booking 90 ngày; không có số vòng sửa, R2); nút chính "Thêm gói". Bấm dòng mở hộp sửa.
- **Hộp thêm / sửa:** các trường như S08.01 (thời lượng chọn 1, 2, 3, 4, 6, 8 giờ; giá nguyên VND; số ảnh chụp, số ảnh chỉnh, ngày giao tuỳ chọn). "Ẩn gói" là nút phụ trong hộp (không xoá; booking cũ giữ bản chụp điều khoản).
- **Operation:** `createService` (thêm) và `updateService` (sửa; ẩn là `{active: false}`), kiểm bằng `validateServiceInput` của domain (thời lượng thuộc `SERVICE_DURATIONS`, giá nguyên > 0, tên không rỗng); không có operation riêng cho web (R2). Booking đã tạo giữ điều khoản lúc đặt (`service_price`, `service_name` nằm trên booking).
- **Chấp nhận:** gói sửa trên web hiện đúng trên hồ sơ studio (`listServices`); booking đã tạo không đổi điều khoản.

## 3. S28.07 · Báo giá

Luật của #139: ai thấy việc, một báo giá mỗi (việc, thợ), giới hạn số báo giá, lọc liên hệ trong nội dung, việc "linh hoạt" thì thợ đề xuất ngày. Việc có `allowedProviders = 'artist'` (chỉ nghệ sĩ) hiện khoá với studio; `'all'` và `'studio'` thì gửi được.

- Tab **Việc đang tuyển** (bản web của S16.01–S16.02): việc phù hợp với studio (khu vực, thể loại, ngân sách), sắp theo độ phù hợp; mỗi dòng: tiêu đề, khu vực, ngày (hoặc khoảng ngày), ngân sách, số báo giá đã có, hạn nhận báo giá. Bấm mở chi tiết việc và **hộp gửi báo giá** (bản web của S16.03): giá, gói tham chiếu (tuỳ chọn), ngày giờ đề xuất khi việc linh hoạt, ảnh chỉnh, ngày giao, số vòng sửa, lời nhắn (bộ lọc liên hệ báo lỗi ngay dưới ô lời nhắn, `details.field`) → `submitQuote`. Việc lấy từ `listOpenJobs` và `getJob`.
- Tab **Báo giá của tôi:** trạng thái (`submitted`, `withdrawn`, `accepted`, `not_selected`, `declined`), "Rút báo giá…" khi còn `submitted`. Báo giá được chọn mở booking ở S28.03.
- **Chấp nhận:** lỗi `day_taken`, `limit_exceeded`, `contact_blocked` (tên mã theo #139; `details.field = message.contact` cho lỗi liên hệ) hiện đúng chỗ; báo giá gửi từ web khách thấy như từ app.

## 4. S28.08 · Thu nhập và chi trả

- **Bố cục:** ba ô như S06.05: Đang giữ · Chờ chi trả · Đã nhận (theo tháng chọn). Bảng khoản theo booking (ngày, khách, gói, số tiền gộp, mốc đã chuyển "1/2", trạng thái: Đang giữ / Chờ chi trả / Đã chuyển / Đang khiếu nại); bung một dòng thấy chi tiết mốc và thực nhận (studio không bị khấu trừ thuế, #134 Decision 1). Bảng **lần chi trả** (ngày, số tiền, trạng thái, mã tham chiếu).
- Dòng "Tài khoản nhận tiền · {ngân hàng} •••• {4 số}" và link "Đổi trong app" (B2); chưa có tài khoản thì banner "Thêm tài khoản trong app để nhận {số tiền}".
- Nút phụ **"Tải CSV tháng này"** (B5): cột ngày chụp, mã booking, khách, gói, gộp, phí, thực nhận, trạng thái, ngày chi.
- **Dữ liệu:** `getStudioEarnings` (`payments` / `payouts` của studio qua domain, `payout_accounts` chỉ trả ngân hàng và 4 số cuối; số đầy đủ chỉ nằm mã hoá trong cơ sở dữ liệu). Quy tắc ba ô và tháng: R5.
- **Chấp nhận:** tổng ba ô bằng tổng bảng không kể dòng đang khiếu nại (R5); CSV mở đúng dấu trong Excel (UTF-8 có BOM); không có số tài khoản ở bất kỳ đâu.

## 5. S28.09 · Đánh giá

- **Bố cục:** đầu trang: % cà chua của studio, số lượt, phân bố lý do gạch (`slow_response`, `price_changed`, `late_assignment`, `poor_assignment`, `other`). Danh sách đánh giá studio (`reviews` `subject_type = 'studio'`, `subject_id = studioId`): cà chua / gạch, lý do, nhận xét, khách, ngày, tag "Chụp bởi {thợ}". Lọc: chỉ gạch, theo thợ.
- Bên phải: % cà chua cá nhân của từng thành viên từ booking studio (đánh giá thợ có `via_studio_id`), để studio biết ai được khen hay bị chê.
- Không có nút trả lời (B3). Bộ lọc không đổi đầu trang và phần thành viên (R4).

## 6. S28.10 · Tin nhắn

- **Bố cục:** như S23.06 nhưng cho studio: danh sách hội thoại (khách hỏi trước, hội thoại booking; chưa đọc lên đầu, chip "Hỏi trước" / booking), hội thoại đang mở (tin, ảnh, thẻ ngữ cảnh booking như S07.01), ô trả lời (Enter gửi), nút đính ảnh.
- Luật giữ nguyên #131: hỏi trước tối đa 3 tin chưa được trả lời, đóng sau 14 ngày, booking xong 7 ngày thì chỉ đọc, bị chặn thì đóng; liên hệ ngoài app chỉ hiện sau khi thanh toán (spec chính §3b).
- **Làm mới:** như S23.06 (danh sách 30 giây, hội thoại đang mở 10 giây chỉ lấy tin mới). Đánh dấu đã đọc qua `markChatRead` (R1).
- **Chấp nhận:** tin gửi từ web hiện ngay trên app của khách; ảnh tải bằng presigned POST không lớn hơn giới hạn ảnh chat của #147; hội thoại đã đóng không gửi được.

### 6.1 Nhóm chat và nhắn tin chủ động

Issue booking-be#137. Chủ studio bắt đầu hội thoại từ web (mở chat 1-1 với khách của studio, hoặc tạo nhóm). Nhóm gồm chủ studio, thành viên studio đang hoạt động và tối đa một khách. Mock: `dashboard-mock.html` (`#S28.10`, `#S28.10-new-customer`, `#S28.10-new-group`, `#S28.10-group`, `#S28.10-contact-leak`, `#S28.10-closed`); phía app: S07.01 (nhóm), S07.02, S07.03 trong `ui-mock.html`.

- **D1 Loại chat và id.** `kind = 'group'`, id `group_<ULID>`. Chủ nhóm là studio (`chats.photographer_id`), `customer_id` rỗng, có `title` 1–60 ký tự sau khi cắt khoảng trắng.
- **D2 Ai tạo.** Chỉ chủ studio (`photographers.provider_type = 'studio'`) và chỉ khi `CHAT_GROUPS_ENABLED=true`. Thợ tự do, khách và thành viên: `permission_denied`.
- **D3 Ai được vào nhóm.** Chủ nhóm cộng tối đa 19 người khác (`GROUP_CHAT_MAX_MEMBERS = 20` thành viên hiện tại). Người được mời là **thành viên studio đang hoạt động** (`studio_members.status = 'active'`), hoặc **khách của studio**: có booking không phải nháp với studio, hoặc có chat `inquiry` / `booking` với studio đã có ít nhất một tin. **Tối đa một khách mỗi nhóm** (`GROUP_CHAT_MAX_CUSTOMERS = 1`): khách không bao giờ thấy tên khách khác hay biết có khách khác làm việc với studio. Cộng tác viên (S27) và người khác bị từ chối (cộng tác viên vào nhóm để sau).
- **D4 Không tiết lộ việc chặn.** Người được mời có quan hệ chặn (hai chiều) với chủ nhóm hoặc thành viên hiện tại bị từ chối bằng đúng `not_eligible` như người không đủ điều kiện (cùng trạng thái, mã, thông điệp, không có `details`). Hai thành viên chặn nhau về sau vẫn ở trong nhóm; máy chủ ẩn tin của cặp bị chặn như nhóm sự kiện (be#13).
- **D5 Khoá liên hệ (quy tắc bảo mật).** Nhóm **bị khoá liên hệ** trừ khi khách của nhóm có booking với studio mà `bookingContactUnlocked(booking, now)` đúng. Nhóm không có khách (chỉ đội studio) thì không khoá. Khi khoá: tin văn bản mà `findContactLeak` bắt được (số điện thoại, email, link, mạng xã hội) bị từ chối `contact_leak` (422), không lưu gì, với mọi người gửi kể cả phía studio; ảnh tải lên kèm `chatId` để quét ảnh (be#84, purpose `chat` quét khi khoá); tin vị trí được gửi. **Tên nhóm** luôn bị lọc (`contact_leak`, field `title`) dù khoá hay không, vì khách vào sau sẽ đọc tên. Trạng thái khoá tính lại mỗi lần gửi từ khách hiện tại, không lưu. Banner: "Chưa mở liên hệ: số điện thoại, email và link sẽ bị chặn cho tới khi khách thanh toán".
- **D6 Lịch sử.** Thành viên chỉ đọc tin gửi từ lúc `joined_at` (người bị xoá rồi thêm lại bắt đầu lại, như chat 1-1 đã có). Khách không bao giờ đọc tin cũ của đội studio.
- **D7 Thành viên.** Chủ nhóm thêm, xoá, đổi tên và đóng nhóm (`read_only_at = now`, cuối cùng, không mở lại). Thành viên (trừ chủ nhóm) được rời. Người bị xoá hoặc đã rời mất quyền đọc ngay. Mỗi thay đổi ghi một dòng hệ thống: `group_created`, `member_joined`, `member_left`, `member_removed`, `group_renamed`, `group_closed`. App v1 không có hành động nào cho chủ nhóm; khách và thành viên chỉ có "Rời nhóm" (nút đỏ trong sheet xác nhận, S07.03).
- **D8 Tên, không liên hệ.** Thành viên hiện `displayName` và `avatarUrl` của hồ sơ công khai. Không có số điện thoại, email, Zalo, WhatsApp trong DTO, log, nội dung thông báo hay payload realtime.
- **D9 Chat 1-1 do studio bắt đầu.** `POST /v1/studio/chats` với `customerId` trả chat `customer_studio` đã có của khách của studio (định nghĩa ở D3); chưa có thì tạo chat `inquiry` với `startedBy = 'photographer'` (bộ đếm #139: studio gửi tối đa 3 tin khi khách chưa trả lời). Người khác: `not_eligible`. Không mở khoá liên hệ, không vượt qua `closed`, `read_only` hay `blocked`.
- **D10 Bản app cũ.** `listChats` bỏ chat `group` trừ khi `includeGroups=true`. `getChat` của nhóm chỉ trả cho thành viên. Thông báo đẩy của tin nhóm dùng route `/chat/<id>` như chat 1-1. Khi cờ tắt thì không có nhóm nào; chỉ bật cờ sau bản app đã có S07.03.

**Mã lỗi** (đều có sẵn trong `ERROR_CODES` / `HTTP_STATUS`):

| Mã | HTTP | Khi nào |
|---|---|---|
| `permission_denied` | 403 | không phải thành viên, không phải chủ nhóm, không phải studio; chat không tồn tại trả như chat của người khác |
| `not_eligible` | 409 | người mời không đủ điều kiện hoặc bị chặn, chủ nhóm rời nhóm, nhóm đã đóng, cờ tắt |
| `limit_exceeded` | 409 | quá 20 thành viên hoặc quá 1 khách |
| `contact_leak` | 422 | D5 |
| `invalid_argument` | 400 | tên sai, danh sách thành viên rỗng hoặc trùng, quá 19 id một yêu cầu |

**Giao diện web:** nút phụ "Tin nhắn mới" ở đầu trang (nút chính duy nhất vẫn là Gửi). Hộp thoại có hai tab: **Khách** (tìm và chọn một khách → mở hội thoại) và **Nhóm** (tên, "Thành viên studio", "Khách (tối đa 1)", bộ đếm n/20, "Tạo nhóm"). Hàng nhóm trong danh sách: ảnh xếp chồng, tên, nhãn "Nhóm", số người, xem trước "Tên: nội dung". Nhóm đang mở: tiêu đề, nút "Thành viên" mở panel (Chủ studio / Thành viên studio / Khách; Thêm người, xoá × có xác nhận, Đổi tên, Đóng nhóm màu đỏ có xác nhận). Mỗi cụm tin có ảnh và tên người gửi; dòng hệ thống căn giữa; lỗi `contact_leak` hiện thông báo và giữ nguyên nội dung ô nhập; nhóm đã đóng ghi "Nhóm đã đóng, chỉ để đọc".

**Chấp nhận:** tin chứa số điện thoại gửi vào nhóm có khách chưa thanh toán bị 422 và không có tin, thông báo hay sự kiện realtime nào; sau khi booking của khách ở `requested` thì gửi được; tên nhóm "Nhóm zalo minhtri" bị 422; người ngoài nhóm đọc nhóm nhận 403 giống như id không có; `listChats` không `includeGroups` không bao giờ trả nhóm.

## 7. Backend

- Nhóm chat và chat do studio bắt đầu (§6.1): `POST /v1/chats/groups`, `GET|POST /v1/chats/{chatId}/members`, `DELETE /v1/chats/{chatId}/members/{userId}`, `POST /v1/chats/{chatId}/leave`, `PATCH /v1/chats/{chatId}`, `POST /v1/chats/{chatId}/close` (app và web, tự kiểm người gọi); `POST /v1/studio/chats` và `GET /v1/studio/chat-candidates` sau `studioOwnerGate()`. `listChats` thêm `includeGroups`. Luật ở `packages/domain` (`group_chat.ts`), cờ `CHAT_GROUPS_ENABLED`.
- Ngoài phần trên, chỉ thêm ba bản đọc `GET /v1/studio/packages`, `/v1/studio/earnings`, `/v1/studio/reviews` (bảng ở §1) sau `studioOwnerGate()`; mọi thao tác ghi và các danh sách khác dùng operation của app nguyên trạng. Không có callable mới (R1, R2).
- Mọi truy vấn lọc theo id studio lấy từ token; luật tiền lấy từ `packages/domain` (R5), web không tính lại.
- Route handler `GET /studio/earnings/export?month=YYYY-MM` (BFF, chỉ chủ studio) trả CSV UTF-8 có BOM, CRLF, 9 cột, chuỗi bắt đầu bằng `=`, `+`, `-`, `@` được chặn công thức; không ghi gì và không có số tài khoản.
- Chỉ mục: `ix_reviews_via_studio` (R6); `payments` dùng `ix_payments_payee`, `jobs` dùng truy vấn của #139.

## 8. Chi phí

Các bản đọc là truy vấn PostgreSQL có chỉ mục, không tính theo lượt đọc. Thu nhập đọc toàn bộ khoản của studio rồi lọc tháng (R5); đánh giá phân trang 50; tin nhắn làm mới 30 giây / 10 giây như S23.06.

## 9. Kiểm thử

- **API (Vitest + Testcontainers):** cổng chủ studio cho ba bản đọc (freelancer 403, không token 401); `listStudioPackages` kèm gói ẩn và số booking 90 ngày; `getStudioEarnings` ba ô, trạng thái và mốc, không lộ số tài khoản; `getStudioReviews` lọc và con trỏ; dữ liệu của studio khác không lộ.
- **Dashboard (Vitest):** CSV đúng cột, có BOM, không có số tài khoản; ba ô thu nhập bằng tổng bảng không kể khoản khiếu nại; báo giá bị lọc liên hệ hiện lỗi dưới ô lời nhắn; gói đã đặt số không bỏ trống được.
- **Playwright trên compose (`apps/dashboard/e2e/studio-business.spec.ts`, dữ liệu seed `seedStudioBusinessFixtures`):** chủ studio sửa giá một gói → `listServices` (hồ sơ công khai) có giá mới, booking cũ giữ giá cũ; trả lời một hỏi trước → khách thấy tin qua API; tải CSV tháng seed: có BOM, đủ số dòng, không có số tài khoản seed; báo giá chứa số điện thoại bị từ chối dưới ô lời nhắn; thợ tự do vào `/studio/earnings` ra trang 403.

## 10. Phụ thuộc

- Cứng: #162, #167 (`StudioShell`, cổng chủ studio và `studioOwnerGate()`, booking-be#44). Đã dùng: booking-be#51 (gói), #53 (tiền), #55 (đánh giá), #57 (việc và báo giá), #58 (chat), #50 (tệp). Tag "Chụp bởi" và % theo thành viên cần #136.

## 11. Câu hỏi mở (có mặc định)

| # | Câu hỏi | Mặc định |
|---|---|---|
| Q1 | Studio trả lời công khai một đánh giá? | Chưa có (cả app); cần spec riêng |
| Q2 | Đổi tài khoản nhận tiền trên web? | Không; làm trong app (OTP) |
| Q3 | Studio chia thu nhập cho thành viên trong app? | Không (spec studio T11) |
