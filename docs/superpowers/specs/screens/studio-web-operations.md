# S28 · Studio trên web: vận hành (#167)

- **Issue:** #167, epic #83; bản cài đặt trên API là booking-be#44 (2026-12). **Ngày:** 2026-10-08, cập nhật 2026-12-16 cho API Node.js + PostgreSQL. **Trạng thái:** đã cài đặt (booking-be#44).
- **Dựa trên:** `../2026-10-08-dashboard-web-design.md` ("spec dashboard": BFF, phiên, `StudioShell`, thành phần), `../2026-10-06-studio-members-design.md` ("spec studio"), plan `../../plans/2026-10-07-s26-studio-members.md` (#136, chưa merge; "plan S26"), `../2026-10-06-delivery-preview-unlock-design.md` và plan `../../plans/2026-10-07-s05-delivery-two-layer.md` (#152; "plan bàn giao"), plan `../../plans/2026-10-07-s27-studio-recruiting.md` (#151; cộng tác viên).
- **Mock:** `docs/design/dashboard-mock.html#S28.01` … `#S28.05`.
- **Ai dùng:** chủ studio (`photographers.provider_type = 'studio'`), qua `requireStudioOwner()` ở dashboard và `studioOwnerGate()` ở API. Không cần TOTP. Id studio luôn là uid trong token, không bao giờ lấy từ đường dẫn, query hay body.

## 0. Quyết định

| # | Quyết định | Lý do |
|---|---|---|
| W1 | Web **dùng lại đúng operation `/v1` của app** (`assignBooking`, `assignmentOptions`, `declineAssigneeChange`, `transitionBooking`, `submitDelivery`, `answerExtraRound`, `inviteMember`, `respondJoinRequest`, `removeMember`, `cancelInvite`, `searchPhotographersToInvite`, `listCollaborations`…) với ID token của chủ studio. Không có luật nào riêng cho web; operation tự kiểm người gọi. Phần riêng của web chỉ là các **bản đọc** `/v1/studio/*` (§1). | spec dashboard D2 |
| W2 | Thao tác của studio **không ghi `audit_log`** (đó là nhật ký của staff); lịch sử nằm ở dữ liệu sẵn có (`assignments[]`, `studio_members`, vòng bàn giao). | |
| W3 | **Lịch** là lưới tuần: mỗi hàng là một thành viên (và cộng tác viên đang cộng tác), thêm hàng "Chưa giao thợ" ở trên cùng. Giao thợ bằng cách bấm booking rồi chọn người; **chưa có kéo thả** ở đợt này. | đơn giản, đủ dùng |
| W4 | **Nộp bàn giao từ máy tính:** kéo thả nhiều ảnh, trình duyệt nén từng ảnh đúng quy định purpose `delivery_sample` (cạnh dài 1600 px, JPEG q75, bỏ EXIF, ≤ 2 MiB) trước khi tải; tải thẳng lên object storage bằng **presigned POST** của `POST /v1/files` (BFF và API không nhận ảnh); job `media.process` đóng dấu như khi tải từ app. Ảnh gốc vẫn là **link** (Google Drive…), không tải ảnh gốc lên nền tảng. | spec bàn giao, chi phí lưu trữ |
| W5 | **Tuyển thợ (S27) chưa có trên web** ở đợt này; tab Cộng tác viên ở S28.05 chỉ đọc, kèm chữ "Mở trong app" (chưa có deep link nên là văn bản thường). Tin nhắn với khách thuộc #169. | thu hẹp phạm vi |

## 1. Màn và mã (use case mới S28)

| Mã | Màn | Route |
|---|---|---|
| S28.01 | Tổng quan studio: việc cần làm hôm nay | `/studio` |
| S28.02 | Lịch tuần theo thành viên | `/studio/calendar` |
| S28.03 | Booking: danh sách và chi tiết (giao thợ, đổi thợ, yêu cầu đổi của khách, đã chụp xong) | `/studio/bookings`, `/studio/bookings/:id` |
| S28.04 | Nộp bàn giao | `/studio/bookings/:id/delivery` |
| S28.05 | Thành viên: thành viên, lời mời, yêu cầu gia nhập, mời thợ, cộng tác viên | `/studio/members` |

Thanh bên `StudioShell` nhóm "Vận hành": Tổng quan · Lịch · Booking · Bàn giao (lọc booking cần bàn giao) · Thành viên. Số đỏ: booking quá hạn giao thợ, yêu cầu đổi còn dưới 1 giờ (theo mock và cờ `urgent` của API; spec cũ ghi 6 giờ), bàn giao trễ hạn.

### Màn, operation và đường dẫn `/v1`

Mọi đường dẫn `/v1/studio/*` đứng sau `studioOwnerGate()` (không phải chủ studio: 403 `permission_denied`, không có dữ liệu) và trả `cache-control: no-store`.

| Màn | Operation (`operationId`) | Method và đường dẫn | Ghi chú |
|---|---|---|---|
| S28.01 | `getStudioOverview` | `GET /v1/studio/overview` | thẻ việc cần làm, hôm nay, 7 ngày tới |
| S28.02 | `getStudioCalendar` | `GET /v1/studio/calendar?week=YYYY-MM-DD` | một ngày bất kỳ của tuần (tuần bắt đầu thứ Hai, Asia/Ho_Chi_Minh) |
| S28.03 | `listStudioBookings` | `GET /v1/studio/bookings?tab=unassigned\|upcoming\|shot\|revision\|done\|cancelled&after&limit` | `{items, next}` |
| S28.03 | `getStudioBooking` | `GET /v1/studio/bookings/{id}` | booking của studio khác: `404 not_found` |
| S28.03 | `assignmentOptions`, `assignBooking`, `declineAssigneeChange`, `answerExtraRound` | operation của app (booking-be#54, #55) | giao thợ, từ chối đổi thợ, trả lời thêm vòng |
| S28.03 | `transitionBooking` | `POST /v1/bookings/{id}/transitions` với `{action: 'mark_shot'}` | không có operation `markShot` |
| S28.03 | `listCollaborations` | `GET /v1/collaborations?as=studio` | cộng tác viên trong hộp giao thợ |
| S28.04 | `getStudioDeliveryUploads` | `GET /v1/studio/bookings/{id}/delivery-uploads` | `files.status` của ảnh mẫu đã xếp hàng |
| S28.04 | `createFile`, `completeFile` | `POST /v1/files`, `POST /v1/files/{id}/complete` | purpose `delivery_sample` |
| S28.04 | `attachDeliverySample`, `discardDeliverySample` | `PUT`/`DELETE /v1/bookings/{id}/delivery/samples/{fileId}` | xếp ảnh vào vòng bàn giao đang mở |
| S28.04 | `submitDelivery` | `POST /v1/bookings/{id}/delivery/submit` | `{sampleIds, link, photoCount, note?}`, có `Idempotency-Key` |
| S28.05 | `listStudioMembers` | `GET /v1/studio/members` | thành viên, lời mời, yêu cầu gia nhập, cộng tác viên, giới hạn |
| S28.05 | `inviteMember`, `cancelInvite`, `respondJoinRequest`, `removeMember`, `searchPhotographersToInvite` | operation của app (booking-be#54) | |

### Quyết định cài đặt (booking-be#44)

- **R1.** `createDeliveryUploadUrls` **không được xây**: presigned POST của `POST /v1/files` thay thế. Trình duyệt gửi multipart thẳng tới object storage, rồi gọi `completeFile`. Bucket cần CORS cho origin của dashboard (compose: `MINIO_API_CORS_ALLOW_ORIGIN`).
- **R2.** `getStudioDeliveryUploads` tồn tại vì `files.status` (`pending|ready|failed`) là sự thật của "đã đóng dấu", và trang không được hỏi id tệp không thuộc studio.
- **R3.** Các bản đọc studio nằm ở `src/modules/staff/studio/` của booking-be (cluster `staff` giữ các bản đọc của dashboard); hợp đồng ở `api/paths/studio-web.yaml`, `api/schemas/studio-web.yaml`. Không thêm hàng nào vào mô hình dữ liệu, không migration chỉ mục.
- **R4.** Tuyển thợ (S27) ngoài phạm vi (W5): tab cộng tác viên chỉ đọc.
- **R5.** Không kéo thả trên lịch (Q1): bấm rồi chọn.

Các quyết định thay đổi hành vi so với bản thảo đầu:

- **"Đã chụp xong"** là `transitionBooking {action: 'mark_shot'}` (kèm `Idempotency-Key`), không có `markShot`; `markShot` của đồng hồ là bản tự động sau 24 giờ. Nút hiện cho `accepted`, `upcoming`, `shooting` đã qua giờ kết thúc, khi đã có thợ (máy trạng thái cho phép cả ba).
- **Luồng ảnh mẫu:** `createFile` → POST tới object storage → `completeFile` → `attachDeliverySample` → hỏi `getStudioDeliveryUploads` mỗi 3 giây tới khi `ready`/`failed` → `submitDelivery` gửi các id đã xếp hàng. Chỉ **chủ studio** xếp ảnh (`attachDeliverySample` chỉ nhận người cung cấp dịch vụ của booking); thành viên không tải ảnh hộ studio từ web.
- **Cảnh báo giao lại muộn:** hộp đổi thợ cảnh báo "khách được huỷ và hoàn 100%" khi `assigneeChangeRefundsCustomer` của API là đúng, tức là theo luật `isLateReassign` của domain (từ hạn giao thợ trở đi), không phải đúng 24 giờ như cách nói giản lược ở §4. Web không tự tính lại.
- **Cộng tác viên** trong hộp giao thợ lấy từ `listCollaborations?as=studio` (trạng thái `active`); lịch của cộng tác viên không có trong API nên trạng thái hiện "chưa rõ" và chủ studio có thể chọn người đang bận (lời mời sau đó lỗi `day_taken`).
- **Yêu cầu thêm vòng:** `getStudioBooking.extraRound {at, note}` (chỉ khi đang chờ) để chọn nút chính.
- **Liên hệ khách** theo luật mở khoá của domain (`requested`..`approved`, `completed`/`reviewed` trong 30 ngày), không phải "sau thanh toán".
- Đầu trang bàn giao ghi "vòng 1" hoặc "vòng sửa" (DTO không có số vòng và hạn giao); không có % tiến độ tải (fetch không báo tiến độ upload).
- Thao tác của studio không ghi `audit_log`.

## 2. S28.01 · Tổng quan studio

- **Mục đích:** biết việc phải làm ngay trong ngày.
- **Bố cục:** bốn thẻ việc cần làm (mỗi thẻ là link sang danh sách đã lọc):
  - **Chờ giao thợ:** số booking `assignStatus = unassigned`, cái gần hạn nhất ("hạn 14:00 mai"); đỏ khi có cái quá `assignDeadline`.
  - **Khách xin đổi thợ:** `changeRequest.status = pending`, thời gian còn lại tới `respondBy`; đỏ khi còn dưới 1 giờ.
  - **Cần bàn giao:** booking `shot` hoặc `revision_requested`, hạn giao ảnh (`shotAt + deliveryDays`); đỏ khi trễ.
  - **Lời mời / yêu cầu gia nhập** đang chờ.
- Bên dưới: **Buổi chụp hôm nay** (giờ, khách, gói, thợ được giao, địa điểm; booking chưa giao thợ tô đỏ) và **7 ngày tới** (số buổi theo ngày, so với số thành viên rảnh: "4/5 thợ").
- **Dữ liệu:** `getStudioOverview` (booking của studio, `studio_members` đang chờ, tải ngày 7 ngày); làm mới mỗi 30 giây, không SSE.
- **Chấp nhận:** booking quá hạn giao thợ hiện đỏ ở cả thẻ và danh sách hôm nay; bấm thẻ mở S28.03 đúng bộ lọc.

## 3. S28.02 · Lịch

- **Bố cục:** thanh chọn tuần (← tuần này →, "Hôm nay"). Lưới: cột là 7 ngày, hàng là "Chưa giao thợ", từng thành viên (avatar, tên), từng cộng tác viên đang cộng tác (nhãn "CTV"). Ô chứa khối booking (giờ, tên khách, gói), khối booking cá nhân của thành viên (xám, chỉ ghi "Bận · việc riêng", không lộ khách của thợ), ngày nghỉ (`off`, sọc). Đầu mỗi cột: "{n} booking · {k} thợ rảnh"; ngày `full` có chip "Đủ chỗ".
- **Tương tác:** bấm khối booking studio mở `DetailPane` của S28.03 ngay trên lịch. Bấm ô trống không làm gì (studio không tạo booking hộ khách).
- **Dữ liệu:** `getStudioCalendar`: booking của studio trong tuần, ngày của từng thành viên (`availability_days`: `state`; booking cá nhân chỉ trả khoảng giờ và "Bận · việc riêng", không khách, giá, id hay tiêu đề), tải ngày của studio. Làm mới mỗi 30 giây.
- **Chấp nhận:** booking cá nhân của thành viên không lộ tên khách hay giá; booking chưa giao thợ nằm ở hàng trên cùng.

## 4. S28.03 · Booking

- **Danh sách:** tab **Chờ giao thợ** · **Sắp tới** · **Đã chụp, chờ bàn giao** · **Đang sửa** · **Đã xong** · **Đã huỷ**. Bảng: ngày giờ, khách, gói, giá, thợ được giao (hoặc chip "Chưa giao · hạn …"), trạng thái, cờ (yêu cầu đổi thợ, trả việc, giao trễ).
- **Chi tiết** (`DetailPane` rộng 440 px, hoặc trang riêng khi mở bằng link):
  - Booking: mã, khách (tên, số booking trước với studio), gói và điều khoản (`terms`: số ảnh, ngày giao, vòng sửa), địa điểm, giá và hai mốc tiền (đang giữ / đã chuyển).
  - **Thợ chụp:** người được giao, lịch sử giao (`assignments[]`), "Trả việc" của thợ nếu có (lý do).
  - **Yêu cầu đổi thợ** của khách (nếu `pending`): ghi chú của khách, còn {x} giờ; nút chính "Giao người khác" (mở hộp giao thợ) và nút "Từ chối…" mở hộp có nút xác nhận đỏ (lý do 1–300 → `declineAssigneeChange`). Hộp từ chối nói rõ: "Khách được huỷ và hoàn 100%".
  - Liên hệ khách: hiện như app (mở sau khi thanh toán, spec chính §3b); không có trên web khi chưa thanh toán.
- **Hộp giao thợ** (bản web của S26.04): hạn giao ("còn 20 giờ"); danh sách từ `assignmentOptions` (thành viên và cộng tác viên: % cà chua, "Rảnh" / "Bận 15:00–18:00" / "Chưa xác minh", mờ khi không chọn được); chọn cộng tác viên thì thêm ô thù lao (`agreedFee`, plan S27); nút chính "Giao cho {tên}". Đổi thợ muộn (luật `isLateReassign` của domain; API trả `assigneeChangeRefundsCustomer`): hộp cảnh báo "Khách được huỷ và hoàn 100%" trước khi xác nhận.
- **Nút theo trạng thái** (một nút chính mỗi lúc): chưa giao → "Giao thợ"; đã qua giờ kết thúc buổi chụp → "Đã chụp xong" (`transitionBooking` với `mark_shot`); `shot` / `revision_requested` → "Nộp bàn giao" (sang S28.04); `delivered` có yêu cầu thêm vòng → "Trả lời yêu cầu thêm vòng" (`answerExtraRound`).
- **Chấp nhận:** mọi thao tác chạy đúng operation của app và cho cùng kết quả; lỗi `not_eligible`, `member_busy`, `not_accepting_orders` hiện câu tiếng Việt trong hộp.

## 5. S28.04 · Nộp bàn giao

- **Bố cục:** tiêu đề "Bàn giao · {khách} · {ngày chụp}", vòng hiện tại ("Vòng 1" hoặc "Vòng sửa 2/3"), hạn giao.
  1. **Ảnh mẫu (3–20):** vùng kéo thả + nút "Chọn ảnh". Mỗi ảnh một ô: ảnh thu nhỏ, giai đoạn nén → tải → đóng dấu (trạng thái lấy từ `getStudioDeliveryUploads`: `pending` / `ready` / `failed`), nút xoá. Kéo để đổi thứ tự.
  2. **Link ảnh gốc:** ô URL (kiểm như app: https, độ dài), dòng "Khách chỉ mở được link sau khi duyệt bàn giao".
  3. **Số ảnh bàn giao** (`photoCount`), **ghi chú cho khách** (tuỳ chọn).
  4. Nút chính **"Gửi bàn giao"** (bật khi đủ 3 ảnh `ready` và có link) → `submitDelivery` với `{sampleIds, link, photoCount, note}`.
- **Tải lên (W4):**
  - Nén trong trình duyệt: `createImageBitmap` → canvas cạnh dài 1600 px → `toBlob('image/jpeg', 0.75)`; ảnh vẫn trên 2 MiB thì giảm chất lượng từng bước 0,05 tới 0,5, vẫn quá thì báo lỗi ảnh đó. Re-encode bỏ EXIF. Chạy trong Web Worker để trang không đứng.
  - Mỗi ảnh đã nén: `POST /v1/files {purpose: 'delivery_sample', contentType: 'image/jpeg', size}` (size ≤ 2 MiB) trả `{fileId, upload: {url, fields}}`; trình duyệt gửi multipart (các trường theo thứ tự, tệp cuối, không cookie) tới `url`; rồi `POST /v1/files/{fileId}/complete` và `PUT /v1/bookings/{id}/delivery/samples/{fileId}` (chỉ chủ studio của booking đang `shot` / `revision_requested`), và hỏi `getStudioDeliveryUploads` tới khi `ready`. Job `media.process` đọc lại, bỏ EXIF, đóng dấu và xoá bản chưa đóng dấu (không tin ảnh từ client). Chính sách tải hết hạn sau 10 phút: object storage trả 403 "Policy expired" thì xin vé mới đúng một lần.
  - Tải song song tối đa 4 ảnh; mất mạng thì ảnh đó báo "Thử lại".
- **Trạng thái:** ảnh `failed` ("Ảnh không đọc được, chọn ảnh khác"); hết hạn chính sách tải (tự xin vé mới một lần); `not_ready` khi gửi (còn ảnh chưa đóng dấu xong).
- **Chấp nhận:** 20 ảnh 8 MB từ máy ảnh được nén và tải xong không treo trang; khách nhận bàn giao giống hệt khi studio nộp từ app; không tệp nào lên object storage quá 2 MiB.

## 6. S28.05 · Thành viên

- **Bố cục:** dòng "{n}/{max} thợ · còn {k} thao tác hôm nay" (luật spec studio §3.3); nút chính **"Mời thợ"**.
  - Tab **Thành viên:** bảng tên, % cà chua cá nhân, việc đang giao, thành viên từ; menu "…" → "Bỏ khỏi studio…" (nút đỏ trong hộp; bị khoá thì hộp nói lý do, ví dụ "Còn 2 buổi chụp được giao").
  - Tab **Đang chờ:** lời mời đã gửi (hạn còn lại, "Huỷ lời mời") và yêu cầu gia nhập ("Duyệt", "Từ chối").
  - Tab **Cộng tác viên** (W5): đang cộng tác, số job, job chưa trả công; chỉ đọc, link "Mở trong app".
- **Hộp "Mời thợ"** (bản web của S26.02): ô tìm tên (≥ 2 ký tự, `searchPhotographersToInvite`), mỗi kết quả: avatar, tên, %, khu vực, nút viền "Mời"; mờ "Đang ở {Studio}" hoặc "Mời được từ {ngày}"; dòng "Lời mời hết hạn sau 7 ngày · tối đa 5 lời mời chờ".
- **Lỗi:** `studio_full`, `rate_limited`, `membership_conflict`, `cooldown`, `member_busy` → câu tiếng Việt như app.
- **Chấp nhận:** số thao tác còn lại giảm sau mỗi lần mời / huỷ / duyệt / bỏ; studio chưa xác minh không mời quá 3.

## 7. Backend

- Chỉ thêm các bản đọc `GET /v1/studio/*` (bảng ở §1) sau `studioOwnerGate()`; mọi thao tác ghi dùng operation của #136, #152, #151 và `/v1/files` nguyên trạng. Không có operation mới cho upload (R1).
- Mọi truy vấn lọc theo `photographer_id = studioId` lấy từ token; booking của studio khác là `not_found`, không bao giờ `permission_denied`. Luật (hạn giao thợ, `isDeliveryLate`, mở khoá liên hệ, `isLateReassign`, giới hạn thành viên) lấy từ `packages/domain`, web không tính lại.
- Dashboard là BFF Next.js: server gọi API bằng ID token của người dùng (`__session`), không import `firebase*`; ảnh không đi qua BFF.
- Không migration, không chỉ mục mới (`ix_bookings_photographer` đủ cho các tab); tab "Chờ giao thợ" sẽ chậm dần khi một studio có rất nhiều booking.

## 8. Chi phí

- Các bản đọc studio là truy vấn PostgreSQL có chỉ mục, làm mới mỗi 30 giây khi trang mở: không tính theo lượt đọc.
- Ảnh mẫu: tối đa 20 × 2 MiB mỗi vòng, như từ app. Một `POST /v1/files` và một `complete` cho mỗi ảnh.

## 9. Kiểm thử

- **API (Vitest + Testcontainers):** cổng chủ studio (freelancer, khách, staff không có hồ sơ studio: 403; không token: 401; `studioId` trong query hay body bị bỏ qua); mỗi bản đọc chỉ thấy studio của mình, booking studio khác là 404; lịch che booking cá nhân của thành viên; `getStudioDeliveryUploads` chỉ trả ảnh `delivery_sample` của chủ studio, đúng trạng thái booking; hạn mức thành viên theo domain.
- **Dashboard (Vitest):** nén ảnh (6000×4000 → cạnh dài 1600, JPEG, không EXIF, ≤ 2 MiB, hạ chất lượng từng bước 0,05 tới 0,5); hàng đợi 4 ảnh song song; hộp giao thợ (cộng tác viên, cảnh báo giao muộn); nút chính theo trạng thái booking; hộp thành viên và câu lỗi.
- **Playwright trên compose (`apps/dashboard/e2e/studio-ops.spec.ts`):** chủ studio seed giao thợ cho booking chưa giao (`assignee` được đặt); nộp 3 ảnh JPEG 6000×4000 có EXIF và một link: ảnh gửi lên object storage là JPEG cạnh dài 1600, không có EXIF (`hasExifSegment`), ≤ 2 MiB, booking thành `delivered`, khách thấy 3 ảnh mẫu qua `listDeliveryRounds`; URL booking của studio khác ra trang 404; thợ tự do vào `/studio` ra trang 403; câu trả lời "Policy expired" của MinIO đúng là chuỗi `postToStorage` nhận ra.

## 10. Phụ thuộc

- Cứng: #162 (nền tảng, `StudioShell`), #136 (S26), #152 (bàn giao).
- Mềm: #151 (cộng tác viên trong lịch và hộp giao thợ; chưa có thì chỉ thành viên), #147 (quy định nén `deliverySample`).

## 11. Câu hỏi mở (có mặc định)

| # | Câu hỏi | Mặc định |
|---|---|---|
| Q1 | Kéo thả để giao thợ trên lịch? | Chưa; bấm rồi chọn |
| Q2 | Tải ảnh gốc lên nền tảng thay cho link? | Không; vẫn là link (spec bàn giao) |
| Q3 | Tuyển thợ (S27) trên web? | Chưa; dùng app |
| Q4 | Studio có nhiều người quản lý? | Không (spec studio T12) |
