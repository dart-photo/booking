# Quét thông tin liên hệ trong ảnh và thang phạt vi phạm (S20.03, S23.24)

Ngày: 2026-12-01 · Trạng thái: chủ dự án đã duyệt thiết kế trong trò chuyện (2026-12-01) · Issue: [booking-be#84](https://github.com/dart-photo/booking-be/issues/84) · Dựa trên:
- `2026-11-20-phase2-backend-api-design.md` (§6.7 job, §6.8 ảnh, §6.9 thông báo);
- `2026-12-01-cloudflare-edge-r2-design.md` (R2 cho ảnh công khai, be#75);
- `packages/domain/src/contact_filter.ts` (`findContactLeak`);
- luật liên hệ trong `AGENTS.md`.

## 1. Vì sao

Luật sản phẩm: số điện thoại, Zalo và WhatsApp chỉ mở sau khi khách trả tiền. Trước đó chỉ có chat "hỏi trước" trong app.

Văn bản tự do đã được lọc (`findContactLeak`: tên dịch vụ đi kèm, tin tuyển thợ). **Ảnh thì chưa.** Thợ hoặc khách có thể đăng số điện thoại, nick Zalo hay mã QR lên avatar, portfolio, bài đăng, hoặc gửi ảnh như vậy trong chat trước khi thanh toán, để kéo nhau ra ngoài app.

Chủ dự án (2026-12-01): ảnh tải lên không được chứa thông tin liên hệ; ai đăng ảnh vi phạm bị phạt theo cấp độ.

## 2. Mục tiêu, không làm, phản mục tiêu

**Mục tiêu**
1. Ảnh ở **những chỗ liên hệ còn khoá** không được đăng nếu chứa thông tin liên hệ:
   - số điện thoại;
   - Zalo, Facebook, Messenger, Instagram, TikTok, Telegram, WhatsApp;
   - link, email, tên tài khoản dạng `@ten`;
   - mã QR.
2. Mỗi lần vi phạm được ghi vào **hồ sơ vi phạm** dùng chung cho ảnh và văn bản, và áp **thang phạt 5 cấp** trong 90 ngày.
3. Người dùng xem được vi phạm của mình và khiếu nại khi máy đọc nhầm. Staff xác nhận hoặc huỷ vi phạm.

**Không làm**
- Không chặn chữ thông thường: logo, watermark tên studio, biển hiệu, chữ trên áo hay bánh (chủ dự án chọn "chỉ thông tin liên hệ").
- Không quét ảnh ở chỗ liên hệ đã mở hoặc không công khai: giấy tờ xác minh (`document`), minh chứng (`claim_proof`), mẫu bàn giao (`delivery_sample`), ảnh chat sau khi đã mở liên hệ.
- Không lọc chữ trong chat ở spec này: phần chữ (chat 1-1 trước khi mở liên hệ, chat nhóm sự kiện, thông báo, chữ sự kiện, đánh giá) do be#18 làm, xem `2026-10-01-remaining-screens.md` §3b.1a. Lần chữ bị từ chối chưa ghi vào hồ sơ vi phạm (C7 ở đó); ghi sau ở issue riêng.
- Không tự khoá tài khoản. Cấp cao nhất chỉ tạo việc cho staff.

**Phản mục tiêu (dù chạy được vẫn coi là hỏng)**
- Ảnh vi phạm kịp lên R2 hoặc CDN, hay hiện cho người khác, trước khi bị chặn.
- Ảnh giấy tờ, minh chứng hay bàn giao bị gửi sang Google.
- Google Vision lỗi hoặc chậm làm người dùng không đăng được ảnh hợp lệ.
- Lưu toàn văn chữ đọc được (có thể chứa số điện thoại) ở dạng rõ.

## 3. Các cách đã cân nhắc

| Cách | Mô tả | Đánh đổi |
|---|---|---|
| A. OCR trên VPS, app kiểm tra trước | PaddleOCR hoặc Tesseract trong worker, ML Kit trong app | $0 phí dịch vụ, ảnh ở trong nước; tốn thêm 1–2 GB RAM và CPU trên VPS; độ chính xác với chữ tiếng Việt cách điệu thấp hơn |
| **B. Google Cloud Vision (chủ dự án chọn)** | Worker gửi ảnh đã xử lý tới Vision `TEXT_DETECTION` | Chính xác hơn; trả tiền theo ảnh (~$1,5 / 1.000 sau 1.000 ảnh mỗi tháng miễn phí); ảnh ra nước ngoài |
| C. Chỉ kiểm tra trong app | ML Kit | Lách được bằng app sửa hoặc gọi thẳng API |

Với B, spec giới hạn **ảnh nào được gửi đi** (§4.1) để ảnh nhạy cảm không bao giờ ra nước ngoài và chi phí thấp.

## 4. Thiết kế

### 4.1 Ảnh nào được quét

| Purpose | Quét? | Ghi chú |
|---|---|---|
| `avatar`, `share`, `portfolio` (công khai: avatar, bài đăng, album, ảnh bìa sự kiện, điểm chụp, studio) | **Có** | Luôn quét |
| `chat` | **Có, khi liên hệ còn khoá** | `POST /v1/files` cho purpose `chat` nhận thêm `chatId` (bắt buộc với purpose này). API kiểm người gọi là thành viên chat, và lấy trạng thái khoá liên hệ của chat lúc tạo upload (`bookingContactUnlocked` và các luật cùng họ). Đã mở thì `scan_status = not_required` |
| `delivery_sample`, `document`, `claim_proof` | **Không** | Không bao giờ gửi Google |

Bảng này nằm trong domain (`IMAGE_PURPOSES[p].contactScan: 'always' \| 'when_locked' \| 'never'`), không viết cứng trong API.

### 4.2 Quét trong `media.process`

Thứ tự trong job, sau khi `sharp` đã xử lý ảnh:

1. Nếu purpose cần quét: tính `sha256` của bản chính đã xử lý. Nếu `image_scan_cache` có kết quả cho hash đó trong 30 ngày thì dùng lại. Nếu không:
   - **Giải mã QR tại chỗ** (thư viện chạy trong worker, không gọi mạng). Có QR là vi phạm loại `qr`, bỏ qua Vision.
   - Gọi **Vision `TEXT_DETECTION`** với bản đã xử lý (đã xoá metadata), thời gian chờ 10 giây.
   - Chữ đọc được đưa qua `findContactLeak` (đã mở rộng, §4.3).
2. **Chỉ sau khi quét sạch** mới ghi bản chính và thumbnail (`put`, có chép sang R2 theo be#75) và đặt `ready`. Ảnh vi phạm không bao giờ tới R2.
3. **Vi phạm:**
   - xoá đối tượng gốc;
   - `files.status = failed`, `failure = contact_info`, `scan_kind`, `scan_evidence` (chỉ đoạn đã che, §4.6);
   - ghi `contact_violations` và áp thang phạt (§4.4);
   - tất cả trong cùng unit of work, rồi đẩy thông báo.
4. **Vision lỗi hoặc quá thời gian:**
   - không chặn: đăng ảnh như thường với `scan_status = unchecked`;
   - job `media.rescan` thử lại sau 15 phút, 1 giờ, 6 giờ, 24 giờ;
   - nếu sau đó phát hiện vi phạm: `files.status = blocked`, xoá bản trên R2 và kho, ghi vi phạm, thực thể đang dùng ảnh hiện ảnh giữ chỗ;
   - quá 24 giờ vẫn lỗi: `scan_status = unchecked_final`, tạo việc cho staff ở S23.24.
5. **Công tắc `IMAGE_SCAN`:**
   - `vision`: production, cần tài khoản Google Cloud có thanh toán và service account chỉ có quyền Vision;
   - `fake`: emulator, dev, test, trả kết quả theo bảng giả, mặc định ở local;
   - `off`: `scan_status = not_required`.

   Thiếu thông tin đăng nhập khi đặt `vision` thì từ chối khởi động. Theo quy ước công tắc Blaze: không bước deploy nào cần Google Cloud có thanh toán mà không có công tắc này.

### 4.3 `findContactLeak` mở rộng

- Kết quả thêm hai loại `social` và `qr`:
  ```
  'phone' | 'email' | 'link' | 'zalo' | 'social' | 'qr' | null
  ```
- `social` bắt:
  - `facebook`, `fb`, `messenger`, `insta`, `instagram`, `ig`, `tiktok`, `tele`, `telegram`, `whatsapp`, `wa`, khi đứng cạnh một tên hoặc số;
  - `@tên` dài 3–30 ký tự.
- Số điện thoại viết bằng chữ hoặc tách rời: "không chín không…", "0 9 x x", dãy chữ số có ký tự lẫn. Bộ đọc chữ số tiếng Việt (`không một hai … chín`, `linh`) đổi chữ thành số trước khi so.
- Chữ đọc từ ảnh thường bị ngắt dòng, nên nối các dòng trước khi so.
- Giữ ngoại lệ tiền (`1.000.000₫` không phải số điện thoại).
- Bản Dart (`app_flutter/lib/core/contact_filter.dart`) dùng cùng bảng ca test, đổi cùng lúc.

### 4.4 Thang phạt (chủ dự án chốt)

Đếm các vi phạm `active` của người dùng trong 90 ngày, tính cả lần vừa xảy ra:

| Lần | Hình thức | Hiệu lực |
|---|---|---|
| 1 | Nhắc quy định, chưa phạt | Thông báo `contact_violation` mức `reminder` |
| 2 | Cảnh cáo chính thức | Thông báo mức `warning`; ghi vào hồ sơ |
| 3 | Khoá tải ảnh 24 giờ | `upload_suspended_until = now + 24h`; `POST /v1/files` trả `upload_suspended` kèm thời điểm hết khoá |
| 4 | Thợ, studio, chủ sự kiện: ẩn khỏi tìm kiếm và không nhận đơn mới 7 ngày. Khách: khoá tải ảnh 7 ngày | `orders_paused_until = now + 7d` (thêm lý do `orders_paused` vào `orderBlocker`, xếp sau `not_accepting_orders` và trước `blocked`; tìm kiếm và gợi ý lọc bỏ) và/hoặc `upload_suspended_until = now + 7d` |
| 5+ | Chuyển staff xem xét khoá tài khoản | `staff_flags` loại `contact_repeat`; không tự khoá |

- Hai khoảng phạt chồng nhau thì lấy thời điểm muộn hơn.
- Booking đã nhận trước khi bị tạm dừng nhận đơn vẫn chạy bình thường.
- Vi phạm từ ảnh (`source = image`) và từ văn bản (`source = text`) dùng chung bộ đếm và chung thang phạt này (be#84): lần 3 khoá tải ảnh, lần 4 tạm dừng nhận đơn cũng áp cho vi phạm chữ.
- **Văn bản (be#151, `2026-10-01-remaining-screens.md` §3b.1a C7):** tin chat (1-1, nhóm studio, nhóm sự kiện, thông báo ghim) bị từ chối thì ghi một vi phạm `source = text`, tối đa một lần mỗi người, mỗi chat, mỗi ngày (giờ Việt Nam), dùng chung thang phạt với ảnh. Các ô biểu mẫu (tên, mô tả, FAQ, add-on, đánh giá, tin tuyển…) chỉ báo lỗi, không ghi vi phạm.
  - `source_ref = text:<chat|pin>:<chatId>:<uid>:<ngày giờ Việt Nam>`; ràng buộc duy nhất `(source, source_ref)` khiến gửi lại hay sửa chữ trong ngày chỉ tính một lần. Chỉ lưu đoạn đã che, `image_sha256` để trống.
  - API vẫn trả `contact_leak` (422) và không lưu tin; vi phạm được ghi trong unit of work riêng, ghi lỗi thì không đổi câu trả lời.
  - D1: chỉ tin nhắn ghi vi phạm, các ô biểu mẫu thì không. D3: thông báo ghim do staff đăng không ghi vi phạm.

### 4.5 Khiếu nại và staff

- **S20.03 "Vi phạm của tôi"** (`/settings/violations`):
  - danh sách vi phạm: ngày, nơi, loại, đoạn đã che, mức phạt;
  - trạng thái khiếu nại;
  - hình phạt đang có hiệu lực và thời điểm hết.
  - Mỗi dòng có "Ảnh không có thông tin liên hệ" (một lần mỗi vi phạm, trong 14 ngày) mở sheet ghi chú tuỳ chọn ≤ 300 ký tự.
- **S23.24 "Ảnh bị chặn và khiếu nại"** (dashboard web, staff `support`/`admin`):
  - hàng đợi khiếu nại và ảnh `unchecked_final`;
  - xem ảnh (presigned GET, kiểm quyền staff) và đoạn đã che;
  - **Giữ vi phạm** hoặc **Huỷ vi phạm (đọc nhầm)**.
  - Huỷ thì vi phạm thành `voided`, hình phạt được tính lại từ các vi phạm còn `active`, và người dùng được đăng lại ảnh (bỏ qua quét một lần cho đúng hash đó).
- Mọi quyết định của staff ghi `audit_log`.

### 4.6 Dữ liệu

| Bảng / cột | Ghi chú |
|---|---|
| `files.scan_status` | `not_required` \| `pending` \| `clean` \| `flagged` \| `unchecked` \| `unchecked_final` |
| `files.scan_kind`, `files.scan_evidence` | Loại vi phạm và đoạn **đã che** (ví dụ `09•• ••• 678`, `zalo: t•••`). Không lưu toàn văn chữ đọc được |
| `files.status` | thêm `blocked` |
| `files.failure` | thêm `contact_info` |
| `files.chat_id` | chỉ với purpose `chat` |
| `image_scan_cache` | `sha256`, `result`, `kind?`, `scanned_at`; xoá sau 30 ngày |
| `contact_violations` | `id`, `user_id`, `source` (`image` \| `text`), `source_ref` (`file_id` hoặc thực thể), `kind`, `evidence` (đã che), `level`, `status` (`active` \| `voided`), `appeal_status` (`none` \| `pending` \| `upheld` \| `voided`), `appeal_note?`, `decided_by?`, `decided_at?`, `created_at` |
| `user_penalties` | `user_id`, `upload_suspended_until?`, `orders_paused_until?`, `updated_at` (một dòng mỗi người) |

Luật thuộc domain (`packages/domain`):
- `contactScanPolicy(purpose, contactLocked)`;
- `violationLevel(activeCountIn90d)`;
- `penaltyFor(level, role)`;
- `recomputePenalties(violations, now)`;
- `maskEvidence(text, kind)`.

### 4.7 API

| Operation | Ghi chú |
|---|---|
| `POST /v1/files` | thêm `chatId` cho purpose `chat`; lỗi mới `upload_suspended` (kèm `until`) |
| `GET /v1/me/violations` | danh sách và hình phạt hiện tại |
| `POST /v1/me/violations/{id}/appeal` | `{ note? }`; `conflict` nếu đã khiếu nại; `deadline_passed` sau 14 ngày |
| `GET /v1/staff/image-flags` | hàng đợi S23.24 |
| `POST /v1/staff/violations/{id}/decision` | `{ decision: 'uphold' \| 'void', note? }` |

Thông báo mới: `contact_violation` (mức `reminder` \| `warning` \| `upload_suspended` \| `orders_paused` \| `staff_review`), `violation_voided`.

Realtime: topic `user:<uid>:violations`.

### 4.8 App

- **Mọi chỗ tải ảnh** (avatar, bài đăng, album, ảnh bìa, chat):
  - tệp `failed` vì `contact_info` thì hiện "Ảnh có thông tin liên hệ (số điện thoại, Zalo, link, mã QR). Liên hệ chỉ mở sau khi thanh toán." kèm link "Xem quy định";
  - bị khoá tải thì hiện "Bạn tạm không tải được ảnh tới {giờ}".
- **Chat:** truyền `chatId` khi tải ảnh.
- **S20.03:** lối vào từ Cài đặt (S09.02), và từ thông báo.
- **Mock:** S20.03, biến thể lỗi tải ảnh, S23.24 vẽ sau khi spec này được duyệt.

## 5. Chi phí Vision

- 1.000 ảnh mỗi tháng miễn phí, sau đó ~$1,5 / 1.000 ảnh.
- Ảnh trùng hash không gửi lại; QR không gọi Vision.

| Quy mô | Ảnh phải quét / tháng (ước tính) | Chi phí |
|---|---|---|
| 1.000 MAU | ~2.000 | ~$1,5 |
| 10.000 MAU | ~20.000 | ~$28 |

Ở 10.000 MAU khoản này gần bằng cả tiền hạ tầng (be#75: ~$20–35). Có thể quay lại cách A khi chi phí vượt ngưỡng chủ dự án đặt; port `ImageTextScanner` giữ chỗ cho việc đổi.

## 6. Cần xác nhận

| Việc | Mặc định | Ai |
|---|---|---|
| Gửi ảnh công khai và ảnh chat trước thanh toán sang Google Vision có ổn với Nghị định 53/2022 và Luật 91/2025 | Chấp nhận cho hai nhóm này; nhóm nhạy cảm không gửi | luật sư |
| Điều khoản dữ liệu của Vision (Google có lưu ảnh không, dùng để huấn luyện không) | Đọc và ghi lại trước khi bật `IMAGE_SCAN=vision` | chủ dự án |
| Ngưỡng chi phí Vision để quay lại cách A | $30/tháng | chủ dự án |

## 7. Để lại cho người viết plan

- Thư viện giải mã QR cho Node (thuần JS hoặc WASM), có test với ảnh QR Zalo mẫu.
- Bảng giả cho `IMAGE_SCAN=fake` (theo hash hoặc theo tên tệp trong seed).
- Cách tìm kiếm và gợi ý lọc bỏ người đang bị tạm dừng nhận đơn trong cụm khám phá (be#52).
- Thứ tự với be#75: nếu be#75 chưa merge, bước "quét trước khi `put`" vẫn đúng với kho một tầng.
