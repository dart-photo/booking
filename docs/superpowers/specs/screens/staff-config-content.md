# S23 · Cấu hình & nội dung (#168)

- **Issue:** #168, epic #83; triển khai trên API tự host ở booking-be#45 (booking-be PR #159, 2026-12-21). **Ngày:** 2026-10-09, cập nhật 2026-12-21. **Trạng thái:** đã làm (API + dashboard).
- **Dựa trên:** `../2026-10-08-dashboard-web-design.md` ("spec dashboard": quyền, `audit_log`, `staff_approvals` §5.4), spec API phase 2 `../2026-11-20-phase2-backend-api-design.md` (§6.2, §6.4, §6.5, §6.7, §6.13), spec chính §3 (sự kiện, §3.6 quyền tạo), `./events.md` (S12.01–S12.03 của app), `../2026-10-01-instant-booking-design.md` (cấu hình Chụp ngay), S17 thông báo (loại `promo`), `../2026-10-06-studio-members-design.md` (bộ đếm studio), `./staff-money.md` (ngưỡng hai người M2).
- **Hợp đồng API:** `api/paths/staff-content.yaml`, `api/schemas/staff-content.yaml` của booking-be (bản chụp ở `app_flutter/test/data/contracts/openapi.yaml`). Bảng: `../data-model/relational-schema.md` §2.7 (`promo_campaigns`, `promo_quota`, `promo_deliveries`, `config_history`).
- **Mock:** `docs/design/dashboard-mock.html#S23.18` … `#S23.23`.

## 0. Quyết định

| # | Quyết định | Nguồn |
|---|---|---|
| C1 | **Sự kiện làm đủ trên web:** danh sách, tạo / sửa (hai phần như S12.01–S12.02), quản lý (đăng ký, FAQ, thông báo, kiểm duyệt timeline và nhóm chat, huỷ). Đọc của staff ở `/v1/staff/events/*`; ghi dùng đúng use case sự kiện của booking-be#56 (`saveEventDraft`, `publishEvent`, `updateEvent`, `postEventAnnouncement`, `moderateEventTimeline`, `moderateEventChat`) với token của staff; huỷ qua `staffCancelEvent`. Huỷ sự kiện có tổng tiền hoàn từ ngưỡng hai người (mặc định 10.000.000₫) cần người thứ hai (`kind: event_cancel`). | chủ dự án 2026-10-09 |
| C2 | **Đổi cấu hình liên quan tiền cần admin thứ hai** (`kind: config_change`): phí nền tảng, giá gói và hệ số giá thành phố Chụp ngay, tỉ lệ chia khi huỷ, ngưỡng duyệt hai người. Bật / tắt Chụp ngay, thêm hoặc sửa tên thành phố, khung toạ độ, khu vực: một admin là đủ. Mỗi lần áp dụng ghi `config_history` để quay lại. | chủ dự án 2026-10-09 |
| C3 | **Promo:** tối đa **1 promo mỗi người mỗi 7 ngày**; chỉ gửi người đã tự bật promo (mặc định tắt, S17.02); tôn trọng giờ yên lặng như mọi thông báo; xem trước và gửi thử cho chính mình trước khi gửi; không cần người thứ hai. | chủ dự án 2026-10-09 |
| C4 | Ngưỡng hai người của #163 (M2) là `app_config` khoá `money` (`twoPersonThreshold`), đọc qua port `MoneyControlsReader`; thiếu dòng thì dùng `DEFAULT_MONEY_CONTROLS` (10.000.000₫). | #163 M2 |
| C5 | Tỉ lệ thuế khấu trừ và hoa hồng của booking (`DEFAULT_PAYOUT_POLICY`, #134) **vẫn là hằng số trong code**: đổi thuế là việc pháp lý, cần PR có người duyệt. | #134 Decision 1 |
| C6 | ~~Chạy trên emulator cho tới khi bật Blaze~~ Không còn áp dụng: mọi thứ chạy trên API tự host (booking-be, Fastify + PostgreSQL, pg-boss cho lô promo); Firebase chỉ còn Auth, FCM và App Check. | booking-be#60, be#45 |

### 0.1 Phán quyết khi làm be#45

| # | Phán quyết |
|---|---|
| R1 | Use case sự kiện (tạo, sửa, thông báo, kiểm duyệt) nằm ở booking-be#56; endpoint của chúng nhận người gọi là staff qua `request.staff` (không qua custom claim, spec API §6.5). be#45 chỉ thêm phần riêng của staff: danh sách mọi sự kiện, huỷ với duyệt lần hai, danh sách kiểm duyệt, tìm thợ để tạo hộ. |
| R2 | `createEventCoverUploadUrl` của bản cũ **không làm**; ảnh bìa đi qua `createUpload` / `completeUpload` của booking-be#50 (`POST /v1/files` purpose `share`, 1600 px, JPEG 80, ≤ 2 MiB; `POST /v1/files/{id}/complete`). |
| R3 | `staffCancelEvent` gọi đúng use case huỷ của booking-be#56 (`cancelEventWithRefunds`), trực tiếp hoặc trong `execute` của yêu cầu duyệt, nên tiền hoàn giống hệt chủ sự kiện tự huỷ. `getStaffEventCancelPreview` là một tổng SQL; test so nó với số thực hoàn. `execute` của người duyệt kiểm lại sự kiện và tổng hoàn trước khi chạy. |
| R4 | Cấu hình Chụp ngay là một dòng `app_config` khoá `instant` (be#57, không có bảng `dispatch.cities` / `dispatch.instant_packages`); tiền là `app_config` khoá `money`. Cả hai đọc/ghi qua port của domain (`InstantConfigReader`, `MoneyControlsReader` và bộ ghi tương ứng). |
| R5 | Opt-in promo đọc `notification_prefs.channels.promo`; hạn mức là `promo_quota`; mỗi chiến dịch tới mỗi người một lần nhờ khoá `promo_deliveries (campaign_id, user_id)`. |
| R6 | Bộ đếm studio đọc các cột đếm của `photographers` (relational-schema §2.12), booking tạo trong 90 ngày và cờ chưa trả công 90 ngày (`recruit_counters.unpaid_flags`, cửa sổ của `addUnpaidFlag`); màn chỉ đọc. |
| R7 | Danh sách tải lại mỗi 30 giây; hẹn giờ gửi promo chưa làm (Q2); không check-in vé trên web (Q3). |

## 1. Màn và mã

| Mã | Màn | Route | Vai trò |
|---|---|---|---|
| S23.18 | Sự kiện: danh sách | `/staff/events` | admin (mọi sự kiện) · sales (sự kiện mình tạo) |
| S23.19 | Tạo / sửa sự kiện | `/staff/events/new`, `/staff/events/:id/edit` | admin · sales |
| S23.20 | Quản lý sự kiện: đăng ký, FAQ, thông báo, kiểm duyệt, huỷ | `/staff/events/:id` | admin · sales (của mình) |
| S23.21 | Khuyến mãi (promo): danh sách và soạn | `/staff/promos` | admin · sales |
| S23.22 | Cấu hình: Chụp ngay, kiểm soát tiền, lịch sử phiên bản | `/staff/config` | admin |
| S23.23 | Chỉ số studio (bộ đếm vi phạm) | `/staff/studios` | admin · support |

Thanh bên nhóm "Nội dung": Sự kiện · Khuyến mãi · Cấu hình; nhóm "Hàng đợi" (hoặc "Hệ thống") thêm Chỉ số studio. Thẻ S23.09 của sales: sự kiện của mình sắp diễn ra, sự kiện chờ thợ đồng ý tổ chức (tạo hộ). Vai trò không có quyền mở URL nhận trang 403.

## 2. Sự kiện (S23.18–S23.20)

Luật giữ nguyên spec chính §3.6: `admin` quản lý mọi sự kiện, `sales` chỉ sự kiện mình tạo (`events.created_by` = uid của sales, lọc ngay trong SQL); tạo hộ một thợ cần thợ đồng ý trong 24 giờ (`respondToHostConsent`); sự kiện của nền tảng không có chat hỏi trước, có FAQ (`Event.faq`). Sự kiện của sales khác: đọc là `not_found` (trang 404), ghi là `permission_denied`.

### S23.18 · Danh sách

- `listStaffEvents` (`GET /v1/staff/events?tab&organizer&creator&after&limit`) và `getStaffEventCounts` (`GET /v1/staff/events/counts`).
- Tab **Sắp diễn ra** (`upcoming`: mở hoặc đầy, chưa kết thúc; sớm nhất trước) · **Bản nháp** (`draft`) · **Đã qua** (`past`) · **Đã huỷ** (`cancelled`); lọc: người tổ chức (`organizer` = `platform | photographer | organizer`), người tạo (`creator`, chỉ admin có `event.view_all`; sales luôn chỉ thấy của mình).
- Bảng: tên, loại, ngày giờ, địa điểm, đã đăng ký / sức chứa, giá vé ("Không thu phí" khi 0), người tổ chức, trạng thái (chip "Chờ thợ đồng ý" cho sự kiện tạo hộ). Nút chính **"Tạo sự kiện"**.

### S23.19 · Tạo / sửa

- Một trang hai phần, nút lưu cuối trang, giống nội dung S12.01–S12.02:
  - **Thông tin:** ảnh bìa (nén trong trình duyệt 1600 px, JPEG, ≤ 2 MiB rồi tải qua `createUpload` purpose `share` + `completeUpload`, R2), tên, loại, mô tả, người tổ chức ("Nền tảng" hoặc "Tạo hộ thợ", tìm thợ theo tên qua `searchHostsForStaff` — `GET /v1/staff/events/hosts?q=`, ít nhất 2 ký tự, tối đa 20 dòng), hashtag (tự sinh, khoá khi đã có đăng ký).
  - **Lịch & vé:** bắt đầu, kết thúc, địa điểm (nơi công cộng kèm cam kết của nền tảng, hoặc nơi thu phí vào cửa; điểm hẹn, toạ độ chọn trên bản đồ vẽ như app), sức chứa, giá vé (0 = Không thu phí, bước 1.000₫), hạn đăng ký (mặc định trước giờ bắt đầu 12 giờ), FAQ (chỉ sự kiện nền tảng; tối đa 10 câu).
- Nút: chính **"Đăng sự kiện"** (`publishEvent`, sau khi `saveEventDraft`); phụ "Lưu nháp". Form kiểm trước điều kiện của `publishEvent` (có ảnh bìa và địa điểm, bắt đầu sau ít nhất 2 giờ, bắt đầu và kết thúc cùng một ngày giờ Việt Nam). Khi sửa sự kiện đã có đăng ký: các trường bị khoá theo `updateEvent` hiện mờ kèm lý do.
- Lỗi: mã lỗi của API sự kiện → câu tiếng Việt như app.

### S23.20 · Quản lý

- `getStaffEvent` (`GET /v1/staff/events/{id}`; `ticketRevenue` = tổng vé đã trả, không số điện thoại), `listStaffEventRegistrations` (`…/registrations?after&limit`), `listStaffEventModeration` (`…/moderation`, tối đa 50 bài và 50 tin, mới nhất trước).
- Đầu trang: ảnh bìa, tên, ngày giờ, trạng thái, "{n}/{sức chứa} đã đăng ký", tổng tiền vé đã thu (`MoneyText`), link xem như khách (`/e/{id}` trên app).
- Tab **Đăng ký:** bảng người đăng ký (tên, trạng thái thanh toán, đã check-in, lúc đăng ký); không có số điện thoại. Check-in làm trên app (quét QR), web chỉ xem.
- Tab **FAQ:** sửa câu hỏi thường gặp (sự kiện nền tảng) → `updateEvent`.
- Tab **Thông báo:** gửi thông báo cho người đã đăng ký (`postEventAnnouncement`, ≤ 500 ký tự).
- Tab **Kiểm duyệt:** bài timeline và tin nhóm chat mới nhất, ẩn / gỡ bằng `moderateEventTimeline` / `moderateEventChat` (admin mọi sự kiện; sales cho sự kiện của mình). Báo cáo về sự kiện từ S23.05 trỏ vào đây (#166).
- Nút đỏ **"Huỷ sự kiện…"** (trong `DecisionDialog`): số vé sẽ hoàn và tổng tiền hoàn lấy từ `getStaffEventCancelPreview` (`GET …/cancel-preview`: mọi vé đang giữ tiền mà huỷ sẽ hoàn 100%; `needsSecondApproval` khi tổng ≥ ngưỡng), bắt lý do 5–500 ký tự (gửi kèm thông báo huỷ cho người đăng ký) → `staffCancelEvent` (`POST …/cancel`). Dưới ngưỡng: huỷ ngay, hoàn mỗi vé một lần, một dòng `audit_log` `event.cancel`. Từ ngưỡng: nút thành "Gửi duyệt lần hai", mở `staff_approvals` `event_cancel` (người duyệt: admin khác người đề xuất, ở S23.15); yêu cầu thứ hai khi đang chờ là `approval_pending`. Huỷ lại sự kiện đã huỷ trả kết quả đã lưu, không hoàn lần nữa; sự kiện đã kết thúc là `not_eligible`.
- **Chấp nhận:** sales mở URL sự kiện của người khác nhận 404, gọi ghi nhận 403; sự kiện tạo bằng web hiện trên app giống hệt sự kiện tạo bằng app; tổng ở hộp xác nhận bằng đúng số `staffCancelEvent` hoàn; 9.999.999₫ huỷ ngay, 10.000.000₫ chờ duyệt.

## 3. S23.21 · Khuyến mãi (promo)

Bảng `promo_campaigns`, `promo_quota`, `promo_deliveries` (relational-schema §2.7; chỉ server ghi, app không đọc):

```
promo_campaigns     id, title (≤ 60 ký tự), body (≤ 160), target, audience all | customers | providers,
                    status draft | sending | sent | cancelled, created_by, created_at, sent_by?, sent_at?,
                    next_cursor (lô kế tiếp), eligible, sent, skipped_recent, skipped_opt_out, version
promo_quota         user_id, last_promo_at
promo_deliveries    (campaign_id, user_id), delivered_at
```

- `target` phải nằm trong danh sách cho phép `PROMO_TARGETS` của domain (`/home`, `/explore`, `/events`, `/instant`, `/spots`, `/e/:id`, `/spots/:id`, `/u/:id`; `:id` là một id), trả về trong `targets` của `listPromoCampaigns`.
- **Bố cục:** danh sách chiến dịch (`listPromoCampaigns`, `GET /v1/staff/promos`: tên, đối tượng, trạng thái, đã gửi / đủ điều kiện, lúc gửi); nút chính "Soạn khuyến mãi". Trang soạn: tiêu đề, nội dung, nơi mở khi chạm (chọn từ `targets`), đối tượng; **xem trước** đúng hình thông báo trên điện thoại; ước tính "Khoảng {n} người sẽ nhận (đã bật khuyến mãi, chưa nhận trong 7 ngày)" (`estimatePromoAudience`, `GET /v1/staff/promos/estimate?audience`). Lưu bằng `savePromoDraft` (`POST /v1/staff/promos`) hoặc `updatePromoDraft` (`PUT /v1/staff/promos/{id}`, chỉ khi `draft`). Nút phụ "Gửi thử cho tôi", nút chính "Gửi" (sau hộp xác nhận).
- **Gửi:** `sendPromoCampaign` (`POST …/{id}/send`) đặt `status = sending` và xếp lô đầu tiên trong cùng unit of work; job pg-boss `staff.sendPromoBatch` mỗi lần một giao dịch lấy 500 người tiếp theo sau `next_cursor`, đúng đối tượng, chỉ người có kênh `promo` bật, `promo_quota.last_promo_at` cũ hơn 7 ngày; ghi `promo_deliveries` trước rồi mới gửi thông báo loại `promo` qua tầng thông báo (giờ yên lặng do tầng đó xử lý); cập nhật `last_promo_at` và bốn số đếm; hết người thì `sent`. Gửi lần hai là `conflict`. Gửi thử: `sendPromoTest` (`POST …/{id}/test`) chỉ tới người gọi qua tầng thông báo (prefs và giờ yên lặng của chính người gọi; `suppressed` khi người gọi tắt promo), không tính quota, không ghi `promo_deliveries`.
- Không sửa được chiến dịch đã gửi; "Huỷ" (`cancelPromoDraft`, `POST …/{id}/cancel`) chỉ khi đang `draft`.
- Mỗi thao tác ghi một dòng `audit_log`: `promo.save_draft`, `promo.send`, `promo.cancel`.
- **Chấp nhận:** người tắt promo không nhận (đếm vào `skipped_opt_out`); người vừa nhận promo 6 ngày trước bị bỏ qua và được đếm vào `skipped_recent`, 8 ngày trước thì nhận; gửi hai lần cùng một chiến dịch hay chạy lại một lô sau sự cố không gửi lại.

## 4. S23.22 · Cấu hình

### 4.1 Lưu và duyệt

- Mỗi nhóm cấu hình là một dòng `app_config`: khoá `instant` (cấu hình Chụp ngay, be#57) và khoá `money` (C4). App đọc phần công khai qua `GET /v1/config` như hiện tại; chỉ server ghi.
- `getStaffConfig` (`GET /v1/staff/config`): giá trị hiện tại của hai khoá, mỗi khoá kèm thay đổi đang chờ duyệt (`pending`); `instant.value` là null khi cấu hình lưu không parse được (Chụp ngay khi đó không dùng được); `money.value` là mặc định khi chưa có dòng.
- `proposeConfigChange` (`POST /v1/staff/config/{key}/propose`, `key` = `instant` | `money`, body `{patch, reason}`): domain (`config_change.ts`) áp patch lên giá trị hiện tại và kiểm bằng parser (`parseInstantConfig`; ngưỡng > 0). Patch `instant` nhận `enabled`, `platformFeeBp` (0–10000), `instantArrivedCancelPhotographerPercent` (0–100) và cả danh sách `packages`, `cities`, `areas`; patch `money` nhận `twoPersonThreshold`. Trường tiền (`MONEY_FIELDS`: `platformFeeBp`, `instantArrivedCancelPhotographerPercent`, `packages.*.priceVnd`, `cities.*.surgeBp`, `twoPersonThreshold`; gói mới mang giá, thành phố mới mang hệ số) được tách bằng cách so trước / sau. Không có trường tiền thì ghi ngay; có thì tạo `staff_approvals` `config_change` và không đổi gì cho tới khi admin khác duyệt ở S23.15 — patch trộn (ví dụ `enabled` + phí) cũng chờ cả. Khi chạy, bản duyệt kiểm lại giá trị đang sống vẫn đúng là bản đã xem. Patch không đổi gì trả `unchanged`; khi một khoá đang có thay đổi chờ, đề xuất khác của khoá đó là `approval_pending`.
- Đổi giá gói (hay thêm gói) tăng `priceListVersion` đúng một lần dù đổi bao nhiêu giá; yêu cầu Chụp ngay đang chạy giữ bảng giá cũ.
- Mỗi lần áp dụng: một dòng `config_history` `{key, before, after, proposed_by, approved_by?, reason, at}` và một dòng `audit_log` `config.change` (diff là các trường đổi). `listConfigHistory` (`GET /v1/staff/config/history?key&after&limit`) đọc lịch sử.
- **Quay lại phiên bản cũ:** chọn một dòng lịch sử → "Dùng lại bản này…" tạo một đề xuất mới với giá trị cũ, theo đúng luật duyệt ở trên.

### 4.2 Bố cục

- Tab **Chụp ngay:**
  - Công tắc "Bật Chụp ngay" (`enabled`).
  - Phí nền tảng (% nhập, lưu `platformFeeBp`); tỉ lệ thợ nhận khi khách huỷ lúc thợ đã tới (`instantArrivedCancelPhotographerPercent`).
  - Bảng gói: mã, thời lượng, số ảnh, giá. Đổi giá tăng `priceListVersion`; hộp xác nhận nói rõ "Thợ đang bật Chụp ngay phải đồng ý bảng giá mới trước khi nhận việc tiếp" (luật `price_changed` của #140) và "Yêu cầu đang chạy giữ giá cũ".
  - Thành phố: tên, khung toạ độ (Nam, Tây, Bắc, Đông), hệ số giá (`surgeBp`); khu vực gợi ý: tên, toạ độ.
  - Ô là trường tiền có dấu "cần admin thứ hai".
- Tab **Kiểm soát tiền:** ngưỡng duyệt hai người (₫), mặc định 10.000.000.
- Tab **Lịch sử:** bảng thay đổi (lúc, nhóm, trường đổi, người đề xuất, người duyệt, lý do); bấm mở diff.
- Thay đổi chờ duyệt hiện banner "Đang chờ duyệt lần hai" trên tab, các ô của khoá đó khoá tới khi có quyết định.
- **Chấp nhận:** sửa phí nền tảng chỉ có hiệu lực (ở `GET /v1/config` của app) sau khi admin thứ hai duyệt; người đề xuất không tự duyệt được; tắt Chụp ngay có hiệu lực ngay; quay lại phiên bản cũ tạo đúng một dòng lịch sử mới.

## 5. S23.23 · Chỉ số studio

- `listStudioStats` (`GET /v1/staff/studios?sort&after&limit`) và `getStudioStats` (`GET /v1/staff/studios/{id}`), quyền `studio_stats.view` (admin, support).
- Bảng studio (`provider_type = 'studio'`): tên, số thành viên, đã xác minh doanh nghiệp, booking tạo trong 90 ngày, `lateAssignCount`, `changeDeclinedCount`, `lateReassignCount`, `lateDeliveryCount` (spec studio §3.1; chỉ server ghi, chưa công khai), cờ chưa trả công 90 ngày (S23.17). Sắp theo `lateDeliveryCount` (mặc định), `lateAssignCount`, `bookings90d` (cao trước) hoặc `name` (A–Z); hoà thì theo id, phân trang keyset. Bấm dòng mở `DetailPane` với link sang S23.04, S23.16, S23.17; nguyên nhân theo từng booking của bộ đếm **không được ghi lại** nên không hiện.
- Chỉ đọc (hợp đồng không có thao tác ghi ở đường dẫn này); xử lý bằng các màn đã có (khoá, gỡ khoá đăng tin).
- Studio ít nên một CTE tính mọi dòng; không cần index riêng.

## 6. Bảng quyền và backend

**`StaffAction` thêm:** `event.view_all`, `event.manage_any`, `config.view`, `config.change`, `config.decide` (admin); `event.create`, `event.manage_own`, `promo.view`, `promo.send` (admin, sales); `studio_stats.view` (admin, support). `APPROVAL_KINDS` thêm `event_cancel` (yêu cầu: `event.manage_own`, duyệt: `event.manage_any`), `config_change` (yêu cầu: `config.change`, duyệt: `config.decide`). Sales được yêu cầu `event_cancel` nên thấy "Chờ duyệt".

| Màn | Operation (`operationId`) | Method và đường dẫn | Quyền | Nơi làm |
|---|---|---|---|---|
| S23.18 | `listStaffEvents`, `getStaffEventCounts` | `GET /v1/staff/events`, `/counts` | `event.manage_own` (admin thấy mọi sự kiện) | be#45 |
| S23.19 | `saveEventDraft`, `publishEvent`, `updateEvent` | như booking-be#56 | domain kiểm `staffMay` | booking-be#56 |
| S23.19 | `createUpload`, `completeUpload` | như booking-be#50 | người gọi | booking-be#50 |
| S23.19 | `searchHostsForStaff` | `GET /v1/staff/events/hosts?q=` | `event.create` | be#45 |
| S23.20 | `getStaffEvent`, `listStaffEventRegistrations`, `listStaffEventModeration`, `getStaffEventCancelPreview` | `GET /v1/staff/events/{id}`, `/registrations`, `/moderation`, `/cancel-preview` | `event.manage_own` | be#45 |
| S23.20 | `staffCancelEvent` | `POST /v1/staff/events/{id}/cancel` | `event.manage_own` | be#45 trên booking-be#56 |
| S23.20 | `postEventAnnouncement`, `moderateEventTimeline`, `moderateEventChat` | như booking-be#56 | domain kiểm | booking-be#56 |
| S23.21 | `listPromoCampaigns`, `getPromoCampaign`, `estimatePromoAudience` | `GET /v1/staff/promos`, `/{id}`, `/estimate` | `promo.view` | be#45 |
| S23.21 | `savePromoDraft`, `updatePromoDraft`, `sendPromoTest`, `sendPromoCampaign`, `cancelPromoDraft` | `POST /v1/staff/promos`, `PUT /{id}`, `POST /{id}/test\|send\|cancel` | `promo.send` | be#45 |
| S23.22 | `getStaffConfig`, `listConfigHistory` | `GET /v1/staff/config`, `/history` | `config.view` | be#45 |
| S23.22 | `proposeConfigChange` | `POST /v1/staff/config/{key}/propose` | `config.change` | be#45 |
| S23.23 | `listStudioStats`, `getStudioStats` | `GET /v1/staff/studios`, `/{id}` | `studio_stats.view` | be#45 |

- Mọi quyết định của staff ghi đúng một dòng `audit_log` trong cùng unit of work; lý do 5–500 ký tự. Lệnh ghi nhận `Idempotency-Key`.
- Domain (`packages/domain`): `promo.ts` (`validatePromoDraft`, `promoEligible`, use case gửi lô, port), `config_change.ts` (`MONEY_FIELDS`, `applyInstantPatch`, `applyMoneyPatch`, tách trường tiền), `MoneyControlsReader` (mặc định hằng số), `requiresTwoPeople` đọc ngưỡng từ port.
- App không đọc `promo_campaigns`, `promo_quota`, `promo_deliveries`, `config_history`; cấu hình công khai vẫn qua `GET /v1/config`.

## 7. Chi phí

- Chạy trên API tự host: không tính theo lượt đọc/ghi. Promo: mỗi chiến dịch quét người dùng theo lô 500 (≈ số người dùng / 500 giao dịch) và ghi một `promo_deliveries`, một `promo_quota` và một thông báo cho mỗi người nhận; FCM miễn phí.
- Sự kiện, cấu hình, chỉ số studio: vài truy vấn mỗi lần mở, danh sách tải lại mỗi 30 giây.

## 8. Kiểm thử

- **Domain:** `promoEligible` (tắt promo, sai đối tượng, nhận 6 ngày trước, nhận 8 ngày trước); `validatePromoDraft` (độ dài, target ngoài danh sách); tách trường tiền / không tiền, patch trộn; `priceListVersion` tăng đúng một lần; ngưỡng ≤ 0 bị từ chối; quyền và kind duyệt mới.
- **API (Vitest + Testcontainers):** sales đọc / huỷ sự kiện của người khác → `not_found` / `permission_denied`, danh sách không có nó; xem trước bằng số thực hoàn, 9.999.999 / 10.000.000, huỷ lặp không hoàn lại; `sendPromoCampaign` hai lần và chạy lại lô chỉ gửi một lần; `proposeConfigChange` đổi `platformFeeBp` tạo yêu cầu và người đề xuất không tự duyệt, đổi `enabled` ghi ngay; bộ đếm studio và ma trận phân quyền.
- **Dashboard:** form sự kiện khoá trường theo trạng thái; ước tính số người nhận promo; banner chờ duyệt khoá ô.
- **Playwright** (`apps/dashboard/e2e/`, seed `CONTENT_CONFIG` của `src/tools/contract-world.ts`): sales tạo và đăng sự kiện nền tảng không thu phí → API sự kiện công khai liệt kê nó; huỷ sự kiện lớn (3 vé 4.000.000₫) chuyển sang duyệt lần hai; sự kiện của người khác là trang 404; sales gửi promo → chỉ khách đã bật promo nhận, khách đã tắt không; admin A đề xuất phí 5%, admin B duyệt ở S23.15 → `GET /v1/config` của app thấy giá trị mới và lịch sử có một dòng; sales / finance mở cấu hình, promo, chỉ số studio nhận 403.

## 9. Phụ thuộc

- Đã land: #162 (nền tảng staff), booking-be#56 (sự kiện), booking-be#50 (tệp), booking-be#57 (Chụp ngay trên PostgreSQL), #163 (kiểm soát tiền), S17 (thông báo, loại `promo`), cờ chưa trả công (`recruit_counters.unpaid_flags`, S23.17), be#45 (màn này).

## 10. Câu hỏi mở (có mặc định)

| # | Câu hỏi | Mặc định |
|---|---|---|
| Q1 | Lọc promo theo thành phố? | Chưa; hồ sơ người dùng chưa có thành phố chung |
| Q2 | Hẹn giờ gửi promo? | Chưa (R7); cần lịch hẹn của job |
| Q3 | Check-in vé trên web? | Không; dùng app quét QR |
| Q4 | Sales có thấy doanh thu vé của sự kiện mình tạo? | Có, chỉ tổng số tiền (`ticketRevenue`) |
