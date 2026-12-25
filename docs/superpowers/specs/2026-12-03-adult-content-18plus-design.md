# Nội dung 18+: nhãn, xem qua web, luật tuổi và kiểm duyệt ảnh (S31, S23.24–S23.28)

Ngày: 2026-12-03 (sửa 2026-12-04) · Trạng thái: chủ dự án đã duyệt (2026-12-04) · Issue: chưa tạo (§11) · Dựa trên: spec Phase 2 (`2026-11-20-phase2-backend-api-design.md`), `2026-12-01-image-contact-scan-design.md` (be#84, **bị spec này sửa**, §9), `2026-12-01-cloudflare-edge-r2-design.md`, `data-model/relational-schema.md`, các spec S21 (xác minh), thanh toán, bàn giao, và `screens/` báo cáo, kiểm duyệt, booking; luật tiền và liên hệ trong `AGENTS.md`.

## 1. Vì sao

Một số thể loại chụp (nude, bán nude) phải mang nhãn 18+; chỉ người đủ 18 tuổi được xem rõ hay đặt. Lý do của chủ dự án: (1) bảo vệ trẻ vị thành niên; (2) chính sách Google Play và Apple App Store; (3) quản lý nội dung nhạy cảm minh bạch; (4) không để nền tảng thành bình phong môi giới mại dâm. Hôm nay app không lưu ngày sinh, và kiểm duyệt ảnh gắn cứng vào Google Vision.

## 2. Quyết định

### 2.1 Của chủ dự án (cố định)

| # | Quyết định |
|---|---|
| D1 | **Xem kiểu "B":** app **không bao giờ** hiện ảnh 18+ rõ. Mọi người chỉ thấy bản mờ kèm nhãn "18+". Ảnh rõ chỉ xem trên web, với tài khoản 18+. |
| D2 | **Link một lần từ app:** nút "Xem trên web" chỉ cho tài khoản 18+. Link dùng một lần, hạn 10 phút, gắn với tài khoản; trang xem tối giản, ảnh URL ký ngắn hạn, không đăng nhập web, tuổi kiểm ở server. |
| D3 | **Nguồn tuổi:** ngày sinh tự khai, nhập một lần, người dùng không sửa được; app **không** hiện chú thích nào về việc đó. Không xác minh giấy tờ để xem. Chỉ hỏi ngày sinh khi người dùng gặp nội dung hay booking 18+. |
| D4 | **Tuổi đặt lịch:** gói 18+ chỉ từ 18 tuổi. Gói thường **không giới hạn tuổi** ở mọi luồng. **16+ đã bỏ (chủ dự án, 2026-12-04).** |
| D5 | **Ngày chụp 18+:** kiểm CCCD **không bắt buộc**; thợ xác nhận trong app là tuỳ chọn, không chặn gì; **không lưu** số hay ảnh CCCD. Thợ nghi có người dưới 18 thì được huỷ: khách hoàn 100%, thợ không bị phạt. Kiểm CCCD bắt buộc ở "Làm sau" (§10). |
| D6 | **Chống môi giới:** (a) chỉ thợ đã xác minh **và** được staff duyệt riêng cho 18+; (b) mọi bài, album, gói 18+ duyệt **trước** khi hiện; (c) chụp ở studio hoặc địa điểm công khai đã đăng ký, không dịch vụ ngoài chụp ảnh; (d) quét chat thêm từ khoá gạ gẫm; (e) lý do báo cáo mới "mại dâm, gạ gẫm", ưu tiên cao nhất, khoá tài khoản ngay. |
| D7 | **Kiểm duyệt ảnh cắm thêm được:** admin chọn nhà cung cấp trong dashboard (không deploy), **riêng cho từng loại kiểm tra** (chữ liên hệ; ảnh người lớn): `google_vision` \| `third_party` \| `manual`. Ngưỡng riêng theo nhà cung cấp. Mọi thay đổi ghi `audit_log`. |
| D8 | **`manual` cho ảnh công khai:** đăng ngay và vào hàng hậu kiểm; gỡ khi staff tới hoặc có báo cáo. Ngoại lệ: mục đánh dấu 18+ vẫn duyệt trước; thợ chưa có booking hoàn thành bị giữ tới khi được duyệt. |
| D9 | **Trần chi phí tháng** (mặc định $30, be#84 §5): vượt thì loại đó tự sang `manual`, báo admin. |
| D10 | **Bàn giao booking 18+:** xem ảnh trên web qua link một lần; tự duyệt sau **7 ngày** (bàn giao thường 3 ngày). |
| D11 | **Mục 18+ không vào bảng tin Home và gợi ý;** chỉ ở trang thể loại, tìm kiếm, hồ sơ thợ. |

**Ranh giới cứng:** không thiết kế nào cho người dưới 18 đặt gói 18+ hay được chụp trong buổi 18+. Hạ xuống 16+ cho nude đã bị từ chối. **Mọi booking nude hay bán nude cho người dưới 18 nằm ngoài phạm vi, vĩnh viễn.** Google Play và Apple coi mọi người dưới 18 là trẻ vị thành niên.

### 2.2 Đề xuất của Claude, chủ dự án không phản đối (coi như đã chốt)

- **C1** Nhãn theo từng bài, album, gói; bật khi thể loại 18+, thợ tự đánh dấu, hoặc điểm người lớn của ảnh vượt ngưỡng. Chỉ staff gỡ nhãn.
- **C2** Sửa ngày sinh qua staff kèm lý do, mỗi lần một dòng `audit_log`.
- **C3** Ngày sinh là dữ liệu cá nhân (Luật 91/2025): bảng riêng tư; phần còn lại chỉ thấy mức tuổi.
- **C4** Chưa có ngày sinh = coi như dưới 18 (chỉ ảnh mờ, không đặt được gói 18+).
- **C5** Tuổi tính theo ngày lịch Asia/Ho_Chi_Minh.

### 2.3 Quyết định của Claude (sai thì sửa ở đây)

- **K1 (Claude quyết)** Bản mờ do server tạo (cạnh dài 64 px, JPEG q50); app chỉ nhận bản mờ. Trang xem do API render ở `view.<miền>`; link không gắn IP, mỗi lần mở server kiểm lại tài khoản. Tuổi xét lúc tạo booking.
- **K2 (Claude quyết)** Cờ album = thợ đánh dấu, hoặc có ít nhất một bài 18+.
- **K3 (Claude quyết)** Sửa chữ, ảnh **hoặc danh sách địa điểm** của mục 18+ đã duyệt thì về `pending`; sửa giá hay bật/tắt thì không.
- **K4 (Claude quyết)** Staff chỉ gỡ được nhãn nguồn `owner` và `safesearch`; nhãn thể loại mất khi đổi thể loại.
- **K5 (Claude quyết)** Ảnh bị chấm 18+ của người **chưa được duyệt 18+** không báo lỗi: mục vào `pending`, lý do `adult_unapproved`; staff quyết.
- **K7 (Claude quyết)** Địa điểm gói 18+ là danh sách đóng: studio (staff kiểm khi duyệt gói) hoặc `spots` có `adult_allowed`. Dịch vụ đi kèm chỉ `retouch`, `makeup`, `outfit`.
- **K8 (Claude quyết)** Sheet S31.04 tuỳ chọn, chỉ lưu số người và thời điểm. Thợ huỷ vì nghi vấn từ 3 lần trong 90 ngày thì có `staff_flags`, không phạt tự động.
- **K9 (Claude quyết)** Khi đặt gói 18+, ô tuỳ chọn "Mọi người được chụp đều đủ 18 tuổi"; không chặn nếu bỏ trống; lưu `adult_attested_at`.
- **K10 (Claude quyết)** Quét gạ gẫm: tin trúng không gửi, người gửi thấy câu chung, tạo `staff_flags`, không tính vào thang phạt liên hệ. Chạy **cả trước và sau thanh toán**. Từ khoá do admin quản lý trong `app_config` (`adult.solicitationTerms`).
- **K11 (Claude quyết)** Chat của booking 18+ chưa thanh toán **không cho gửi ảnh**; không ảnh nào của chat đó tới nhà cung cấp ngoài (sau thanh toán ảnh chat là ảnh riêng tư).
- **K12 (Claude quyết)** Sửa ngày sinh **vượt ngưỡng 18 theo chiều tăng tuổi** cần người duyệt thứ hai (`staff_approvals` `dob_correction`); `audit_log` chỉ ghi mức tuổi.
- **K13 (Claude quyết)** Ngày sinh từ xác minh danh tính (S21) ghi đè ngày tự khai; lệch nhau thì `staff_flags` `dob_mismatch`.
- **K14 (Claude quyết)** Báo cáo `solicitation` xếp trên `scam`, quá hạn 4 giờ. "Khoá ngay" = khoá tạm 30 ngày bởi một staff (S23.16), ẩn nội dung 18+, đình chỉ quyền 18+ (`suspended`). Hết 30 ngày quyền **không tự trở lại**: về `pending`, cần staff duyệt lại. Booking 18+ sắp tới của thợ bị khoá **tự huỷ, hoàn 100%**.
- **K16 (Claude quyết)** Không có gói 18+ trong Chụp ngay, Đăng việc, sự kiện, điểm chụp, tin tuyển (không duyệt trước được). Studio chỉ giao booking 18+ cho thành viên cũng được duyệt 18+.
- **K17 (Claude quyết)** Seed hai thể loại `specialty`: `nude`, `semi_nude`. Chỉ ở API Phase 2, sau công tắc `ADULT_CONTENT`.
- **K18 (Claude quyết)** Màn duyệt S23.25 ra **trước** công tắc (hàng đợi có người dùng từ khi chấm điểm chạy).
- **K19 (Claude quyết)** Bản mờ của ảnh **riêng tư** (chat, `delivery_sample`) không lên R2: kho riêng, presigned URL riêng ngắn hạn.
- **K20 (Claude quyết)** `reports.target_type` thêm `album`, `service`.
- **K21 (Claude quyết)** Chạm trần thì sang `manual`, không tự quay lại. Nhà cung cấp lỗi: giữ cách be#84.
- **K22 (Claude quyết)** Trên mục 18+ mờ, tài khoản `unknown` thấy nút "Xác nhận tuổi" mở S31.01; xong mà đủ 18 thì hiện "Xem trên web".

## 3. Mục tiêu, không làm, phản mục tiêu

**Mục tiêu:** (1) ảnh 18+ trong app chỉ hiện bản mờ kèm nhãn; (2) người 18+ xem rõ trên web bằng link một lần, server kiểm tuổi; (3) gói 18+ chỉ người đủ 18 đặt được; (4) chỉ thợ đã xác minh và được duyệt 18+ đăng nội dung 18+, duyệt trước, chụp ở địa điểm đã duyệt; (5) báo cáo gạ gẫm tới staff trước mọi việc, khoá ngay được; (6) đổi nhà cung cấp kiểm duyệt ảnh bằng cấu hình, có đường lui `manual`.

**Không làm:** xác minh giấy tờ để xem hay đặt lịch; website công khai có đăng nhập hay danh sách; video 18+; kiểm CCCD bắt buộc hay lưu CCCD; giới hạn tuổi cho gói thường; model chạy trên VPS (chỉ chừa chỗ cắm).

**Phản mục tiêu (chạy được vẫn coi là hỏng):** byte ảnh 18+ rõ tới máy qua app, nằm trên R2, hoặc qua cache Cloudflare; người dưới 18 hay chưa có ngày sinh đặt được gói 18+ hoặc xem được ảnh rõ; ngày sinh lộ ra API cho người khác, log hay `audit_log`; link dùng hai lần, quá 10 phút, hoặc bởi tài khoản bị khoá hay chưa đủ tuổi; mục 18+ hiện trước khi staff duyệt; booking 18+ ngoài danh sách địa điểm; ảnh riêng tư (chat, ảnh mẫu bàn giao, giấy tờ) tới nhà cung cấp ngoài.

**Rủi ro chấp nhận:** khi nhà cung cấp lỗi, ảnh nhạy cảm của người chưa duyệt 18+ có thể hiện tới lần quét lại (tối đa 24 giờ); ở `manual`, ảnh công khai hiện trước khi staff xem (D8); đổi lại không ảnh nào ra khỏi nước.

## 4. Ràng buộc

- **Luật (luật sư xác nhận trước khi bật, Q8):** BLHS Điều 147, 326 và các điều về môi giới mại dâm; ranh giới nude nghệ thuật; Luật 91/2025 và NĐ 53/2022; gửi ảnh công khai sang nhà cung cấp ngoài.
- **Cửa hàng:** Google Play cấm nội dung và dịch vụ tình dục, cần kiểm duyệt, báo cáo, chặn, khai IARC đúng; Apple 1.1.4 và 1.2.
- **Dữ liệu:** ngày sinh, dữ liệu kiểm duyệt và ảnh 18+ rõ chỉ ở trong nước; trang xem không dùng dịch vụ bên thứ ba.

## 5. Các cách đã cân nhắc

- **Xem:** cổng tuổi trong app (ảnh khoả thân nằm trong app, rủi ro nhất với cửa hàng); **app luôn mờ, rõ chỉ trên web (D1)**; không có ảnh 18+ (mất thể loại chủ muốn). Trên web: website có đăng nhập hay dashboard staff (chủ bỏ); **link một lần (D2)**, trang do API render, không thêm nơi deploy.
- **Kiểm duyệt ảnh:** gắn cứng Vision (không đường lui); chỉ `manual` (không chịu nổi khi lớn); **port trung lập ba chế độ (chọn)**.

## 6. Thiết kế

### 6.1 Tuổi

- `user_birthdates` (🔒): chỉ `setMyBirthdate` ghi, một lần; sau đó chỉ staff sửa (S23.27) hoặc S21 ghi đè (K13).
- **Mức tuổi** `ageBand`: `unknown` \| `under_18` \| `adult` (hàm `ageBandOn(dob, todayVN)`). Hệ thống chỉ đọc qua port `AgeGate`. `GET /v1/me` trả `ageBand`; chỉ chủ tài khoản đọc được ngày sinh.
- **S31.01 Nhập ngày sinh (sheet):** "Ngày sinh của bạn", bộ chọn ngày, "Lưu". Không có câu nào về việc không sửa được (D3). Chỉ mở khi người dùng gặp 18+: bấm "Xác nhận tuổi" trên mục 18+ (K22), bấm "Đặt" gói 18+, gửi yêu cầu ở S31.03, hoặc dòng "Ngày sinh" ở Cài đặt S09.02 (có rồi thì chỉ hiện ngày). Không hỏi lúc tạo tài khoản.

### 6.2 Cờ 18+ và duyệt trước

- **Nguồn cờ** `adult_sources`: `genre`, `owner`, `safesearch`, `context` (K2), `staff`. Cờ bật khi có ít nhất một nguồn.
- **Ai đăng được:** nguồn `genre` hoặc `owner` cần `photographer_adult_approvals.status = approved` và `photographers.verified`; không thì `adult_not_approved`. Nguồn `safesearch` ở người chưa duyệt theo K5. Thợ không gỡ được nhãn; staff theo K4 (file đã gỡ ghi `adult_cleared_*`).
- **`moderation_status`:** `not_required` → `pending` (cờ bật, sửa theo K3, hoặc thợ mới bị giữ theo D8) → `approved` \| `rejected`. Người khác chỉ thấy `not_required` hoặc `approved`. Chủ mục thấy chip "Chờ duyệt" hay "Bị từ chối · {lý do}".
- **Thu hồi hay đình chỉ quyền 18+:** mọi mục 18+ của thợ về `pending`, gói không đặt được. Bị khoá thì booking tự huỷ (K14); chỉ thu hồi thì S23.26 liệt kê booking cho staff xử lý.

### 6.3 Kiểm duyệt ảnh cắm thêm được

**Port `ImageModerator`** (tổng quát hoá `ImageTextScanner` của be#84):

```
check(image, kinds: ('contact_text' | 'adult')[]) → {
  contactText?: { text },                         // findContactLeak chạy trong domain
  adult?: { adult: 0..100, suggestive: 0..100 }   // thang chuẩn hoá
}
```

- **Adapter:** `google_vision` (TEXT_DETECTION và SAFE_SEARCH_DETECTION trong **một** request khi cùng dùng Vision); `third_party` (chỉ interface và adapter rỗng; ứng viên Sightengine, AWS Rekognition; model VPS làm sau); `manual` (không gọi ra ngoài). `IMAGE_SCAN=fake|off` như be#84.
- **Cấu hình** (`app_config`, sửa ở S23.28): `moderation.<check>.provider`, `moderation.<check>.thresholds.<provider>`, `moderation.monthlyCapUsd` (30). Mọi thay đổi ghi `audit_log` (`moderation.config`, chỉ admin).
- **Thang chuẩn hoá** 0–100; cache `image_scan_cache` khoá (`sha256`, `check`, `provider`), 30 ngày. Google: `VERY_UNLIKELY` 0, `UNLIKELY` 25, `POSSIBLE` 50, `LIKELY` 75, `VERY_LIKELY` 100; ngưỡng mặc định `adult ≥ 75` hoặc `suggestive = 100`. Nhà cung cấp khác có ngưỡng đặt trước khi bật.
- **Lỗi (K21):** đăng ảnh với `scan_status = unchecked`; `media.rescan` thử lại sau 15 phút, 1, 6, 24 giờ; quá 24 giờ vào hàng staff S23.24. Quét sau mà phát hiện 18+ thì `media.reclassify` và đưa mục vào hàng duyệt.
- **`manual` (D8):** ảnh công khai đăng ngay (`post_review = pending`) và vào tab Hậu kiểm S23.24; staff "Ổn" hoặc "Gỡ" (đánh dấu 18+ rồi reclassify, ghi vi phạm liên hệ, hoặc xoá). Mục đánh dấu 18+ vẫn `pending` ở S23.25; thợ chưa có booking hoàn thành: `pending` lý do `new_photographer`. Không có điểm số nên nhãn `safesearch` không tự bật.
- **Trần (D9):** `moderation_usage` đếm lượt và chi phí ước tính theo tháng, nhà cung cấp, loại. Job `moderation.cost_guard` (mỗi giờ): vượt trần thì loại đó sang `manual` (`audit_log`, người làm `system`) và báo admin (thông báo, `staff_flags`).
- **Giữ nguyên:** ảnh `chat` đã mở liên hệ, `delivery_sample`, `document`, `claim_proof` **không bao giờ** tới nhà cung cấp ngoài, kể cả `third_party`. Chat booking 18+: K11.

**Ảnh vượt ngưỡng:**
- `avatar` → `failed`, `failure = adult_content`; không ghi vi phạm.
- purpose khác → `files.adult = true`; bản xử lý ghi vào khoá `adult/<purpose>/<owner>/<ulid>.jpg` (không chép sang R2); bản mờ `….blur.jpg` (ảnh riêng tư: K19). `POST /v1/files` nhận `adult: true` khi đang soạn mục 18+: ảnh đi thẳng đường riêng tư.
- `media.reclassify` (chịu chạy lại): file công khai đã `ready` mà được gắn vào mục 18+ hoặc quét lại bắt được → chép sang `adult/…`, tạo bản mờ, xoá bản công khai và cache Cloudflare theo URL.
- `MediaUrlResolver`: file `adult` luôn trả bản mờ cho mọi client app, kể cả chủ ảnh. Bản rõ chỉ ở trang xem và dashboard staff (`audit_log` `adult.view`), presigned 5 phút.

### 6.4 Link một lần và trang xem

App `POST /v1/adult/view-links` → URL `view.<miền>/v/<token>` → trình duyệt hệ thống `GET /v/<token>` (tiêu token, cookie phiên) → `GET /v/view` (kiểm lại, render HTML, ảnh presigned 5 phút từ `s3.<miền>`).

- **Token:** 32 byte CSPRNG, chỉ lưu `sha256`, hạn 10 phút; **một lần** nhờ `UPDATE … WHERE used_at IS NULL AND expires_at > now() RETURNING …`.
- **Kiểm lại** khi tạo, mở, và mỗi lần tải `/v/view`: không bị khoá; `ageBand = adult`; mục còn `approved` và người xem thấy được. **Đích:** `post`, `album`, `service`, `chat_file`, `delivery`. **Phiên:** cookie `Secure; HttpOnly; SameSite=Strict`, 30 phút, đúng một đích.
- **Trang:** HTML tĩnh, không JavaScript; tiêu đề, tên thợ, nhãn "18+", ảnh, dòng "Nội dung chỉ dành cho bạn. Không chia sẻ lại."; không link sang mục khác; `no-store`, `noindex`, `no-referrer`, `X-Frame-Options: DENY`, CSP chỉ cho ảnh từ `s3.<miền>`. Mọi lỗi hiện **cùng một trang** "Link đã hết hạn hoặc đã được dùng."
- 20 link/giờ/người; job `content.prune_view_links` xoá dòng sau 30 ngày. Caddy site `view.<miền>`; Cloudflare proxy, bỏ cache; ảnh từ `s3.<miền>` (chỉ DNS).

### 6.5 App: mờ và nhãn

- `NetworkPhoto` nhận `adult`: vẽ bản mờ, chip "18+", không phóng to hay lưu. Test lint cấm `Image.network` và `CachedNetworkImage` ngoài widget này.
- **Nút trên ảnh mờ** ở S02.02, S24.01, S04.01/S03.01, S07.01, S05.06: `adult` → "Xem trên web" mở **S31.02** ("Ảnh rõ chỉ xem trên trình duyệt. Link dùng một lần, hết hạn sau 10 phút.", nút "Mở trình duyệt", mở bằng `ExternalLauncher`); `unknown` → "Xác nhận tuổi" (K22); `under_18` → chỉ nhãn.
- **Chỗ hiện (D11):** trang thể loại, tìm kiếm, hồ sơ thợ, gói, booking, album, đã lưu, chat, bàn giao, màn của chính thợ. **Không hiện** ở Home S02.01, gợi ý, sự kiện S11.05, điểm chụp S29.02.
- **Thông báo, push, chia sẻ:** không ảnh, chữ chung; chia sẻ chỉ gửi link app; xem trước link dùng bản mờ. Test hợp đồng: phản hồi `adult: true` không chứa URL `adult/…` hay presigned bản rõ.

### 6.6 Đặt lịch

- **Cổng tuổi gói 18+** (`bookingAgeGate`, server): `unknown` → `birthdate_required`; `under_18` → `underage {minAge: 18}`; `adult` → được. Gói thường **không có cổng tuổi**.
- App: bấm "Đặt" gói 18+ khi `unknown` mở S31.01 trước; `under_18` thấy gói 18+ bị tắt, dòng phụ "Gói 18+ · cần đủ 18 tuổi".
- `bookings.adult` chụp `services.adult` lúc đặt (K1). Booking cũ không đổi.
- **Địa điểm (K7):** S04.06 gói 18+ chỉ có chip từ `service_adult_places`; server kiểm `adultPlaceId` (`adult_place_required`); add-on cấm → `invalid_argument`. **Tự xác nhận (K9)** ở S04.03. Studio giao việc: `assignee_not_adult_approved` (K16).

### 6.7 Ngày chụp 18+: kiểm tuỳ chọn, huỷ khi nghi vấn

- **S31.04 (sheet thợ, từ S05.02 của booking 18+)**, cho người được giao: ô "Số người được chụp", ô "Tôi đã xem giấy tờ và mọi người đã đủ 18 tuổi", nút "Xác nhận", nút đỏ "Nghi có người dưới 18, huỷ buổi chụp".
- **Không chặn gì:** "Đã chụp xong" và thanh toán chạy như thường dù có xác nhận hay không. Xác nhận chỉ ghi `booking_adult_checks` (số người, thời điểm); **không lưu CCCD**.
- **Huỷ nghi vấn** (`cancelAdultBooking`): booking `cancelled`, `cancelled_by = 'provider'`, `cancel_reason = 'adult_suspected_minor'`, hoàn **100%** theo đường "lỗi không do khách"; không phí, không tính vào tỉ lệ huỷ của thợ. Khách nhận `booking_cancelled_adult_check`. Lạm dụng: K8.

### 6.8 Chống môi giới

Bốn trong năm biện pháp D6 nằm ở chỗ khác: (a) §6.2 và S31.03 (thợ đã xác minh gửi yêu cầu, đồng ý bản quy định 18+ `rules_version`: chỉ chụp ảnh, chỉ địa điểm đã duyệt, không gặp riêng ngoài buổi chụp, không nhận người dưới 18); (b) S23.25; (c) §6.6; (e) `reports.reason = solicitation` (S20.01, thứ hai sau "Spam"), S23.05 chip đỏ, "Khoá ngay" (K14). (d) `findSolicitation(text)`, chuẩn hoá như `findContactLeak`, chạy trên tin chữ và chữ đọc từ ảnh chat, trước và sau thanh toán (K10).

### 6.9 Màn staff (dashboard, `admin`, `support`)

| Mã | Màn | Nội dung |
|---|---|---|
| S23.24 | (mở rộng) Ảnh bị chặn, khiếu nại | Giữ hàng đợi của be#84; thêm tab **Hậu kiểm** (ảnh đăng khi `manual`: "Ổn" hoặc "Gỡ…") |
| S23.25 | Duyệt trước | Hàng đợi bài, album, gói `pending`; lọc lý do (`adult`, `adult_unapproved`, `edited`, `new_photographer`). Chi tiết: ảnh rõ, điểm và nhà cung cấp, nguồn cờ, từ khoá trúng, địa điểm studio. **Duyệt**, **Từ chối…** (`not_artistic` \| `solicitation` \| `bad_place` \| `underage_suspected` \| `other`), **Bỏ nhãn 18+…** (K4). Từ chối `solicitation`/`underage_suspected` mở hộp khoá S23.16 |
| S23.26 | Duyệt thợ 18+ | Hồ sơ, xác minh, portfolio, báo cáo. **Duyệt**, **Từ chối…**, **Thu hồi…** (liệt kê booking 18+ chưa xong); nhận cả thợ hết khoá cần duyệt lại |
| S23.27 | Sửa ngày sinh | Tìm theo email hoặc uid; ngày mới, lý do 5–500 ký tự; vượt ngưỡng 18 qua S23.15 (K12). Yêu cầu đến từ hộp thư S23.06 |
| S23.28 | Nhà cung cấp kiểm duyệt ảnh | Mỗi loại kiểm tra: nhà cung cấp, ngưỡng, trần tháng; chi phí tháng so với trần, số lượt, độ dài hàng hậu kiểm; cảnh báo đã tự sang `manual`. Chỉ admin sửa |
| S23.05 | (sửa) | Lý do `solicitation`, ưu tiên, "Khoá ngay" |

`StaffAction` thêm `adult.review`, `adult.view`, `adult.approve_photographer`, `user.dob_view`, `user.dob_correct`, `spot.adult_allowed`, `moderation.review`, `moderation.config`, `taxonomy.adult` (hai cái cuối chỉ admin); `APPROVAL_KINDS` thêm `dob_correction`. Cờ thể loại và điểm chụp bật ở màn sẵn có (chưa có thì CLI staff).

### 6.10 Dữ liệu

Theo quy ước relational-schema §1 (cập nhật `relational-schema.md` cùng PR). Kiểu và ràng buộc để plan chốt.

- `user_birthdates` 🔒 (`dob`, `source` `self|staff|identity`); `user_birthdate_corrections` 🔒 (ngày cũ, mới, lý do, người làm, `approval_id`).
- `taxonomy_items.adult` (nhóm `specialty`); `spots.adult_allowed`.
- `photographer_adult_approvals` (`status` `pending|approved|rejected|revoked|suspended`, `rules_version`, người quyết).
- `posts`, `albums`, `services`: `adult`, `adult_sources[]` (`adult` ⇔ có nguồn), `adult_cleared_*`, `moderation_status`, `moderation_reason` (`adult|adult_unapproved|edited|new_photographer`), `moderation_code`, `moderated_by/at/note`. Truy vấn công khai chỉ lấy `not_required|approved` và loại 18+ khỏi Home, gợi ý.
- `service_adult_places` (`studio` có tên, địa chỉ, toạ độ; hoặc `spot_id`).
- `files`: `adult`, `adult_score`, `suggestive_score`, `moderation_provider`, `post_review` (`none|pending|ok|removed`), `blur_key`; `failure` thêm `adult_content`; `scan_status` thêm `manual`. `image_scan_cache` thêm `check`, `provider` vào khoá. `moderation_usage` (`month`, `check_kind`, `provider`, `calls`, `cost_usd`).
- `adult_view_links` 🔒 (`token_hash`, `user_id`, đích, `expires_at`, `used_at`, `session_hash`, `session_expires_at`).
- `bookings`: `adult`, `adult_place_id` (bắt buộc khi `adult`), `adult_attested_at`; `cancel_reason` thêm `adult_suspected_minor`, `adult_provider_locked`. `booking_adult_checks` 🔒 (số người, thời điểm; không CCCD).
- `reports.reason` thêm `solicitation`; `reports.target_type` thêm `album`, `service`. `staff_flags.kind` thêm `solicitation_chat`, `adult_cancel_repeat`, `dob_mismatch`, `moderation_cost_cap`; cờ được phép không gắn thợ hay khách.

**Luật trong domain:** `ageBandOn`, `bookingAgeGate`, `adultFlagOf`, `moderationAfterEdit`, `findSolicitation`, `viewLinkUsable`, `normalizeAdultScore`, `adultVerdict`, `manualModeRouting` và các hàm kiểm địa điểm, add-on, sửa ngày sinh. **Mã lỗi mới:** `birthdate_required`, `already_set`, `underage`, `adult_not_approved`, `adult_place_required`, `assignee_not_adult_approved`, `adult_chat_images_locked`.

### 6.11 API và job

- **Endpoint:** `PUT`/`GET /v1/me/birthdate`; `getMe` thêm `ageBand`; `POST /v1/files` thêm `adult?`; bài, album, gói nhận `adult` (gói nhận `adultPlaces[]`); `POST`/`GET /v1/me/adult-approval`; `POST /v1/adult/view-links`; trang HTML `view.<miền>/v/*` (ngoài hợp đồng app); `createBooking` thêm `adultPlaceId?`, `adultAttested?`; `POST /v1/bookings/{id}/adult-check` và `…/adult-cancel` (`Idempotency-Key`).
- **Staff:** `…/staff/content/adult-reviews` và `…/adult-approvals`; `…/staff/moderation/post-reviews`; `GET`/`PUT …/staff/moderation/config`; `…/staff/accounts/users/{uid}/birthdate`; `PATCH` spot và taxonomy.
- **Thông báo:** `adult_review_decided`, `adult_approval_decided`, `booking_cancelled_adult_check`, `moderation_cost_cap` (chữ không nhắc nội dung). **Realtime:** `user:<uid>:adult_approval`; topic bài, album, gói khi `moderation_status` đổi.
- **Job:** `media.reclassify`, `media.safesearch_backfill` (một lần), `moderation.cost_guard` (mỗi giờ), `content.prune_view_links` (hằng ngày), `adult.lock_cancel` (K14).

## 7. Kiểm thử (tiêu chí chấp nhận)

Theo §6.11 của spec Phase 2. Riêng tính năng này, plan phải có test cho:
- **Tuổi:** sinh nhật 18 giờ VN và 29/2; `setMyBirthdate` lần hai `already_set`; chỉ hai endpoint trả `dob`; `audit_log` không chứa ngày; **gói thường đặt được ở mọi tuổi, kể cả `unknown`, ở mọi luồng**.
- **Duyệt:** thợ chưa duyệt bị `adult_not_approved`; mục `pending` và mục 18+ không ở Home, gợi ý; sửa chữ hay địa điểm về `pending`, sửa giá thì không.
- **Kiểm duyệt ảnh:** hợp đồng port cho ba adapter; ngưỡng, cache theo nhà cung cấp; lỗi → 24 giờ vào S23.24; `manual` đăng ngay, mục 18+ vẫn `pending`, thợ mới bị giữ; vượt trần sang `manual` đúng một lần; đổi cấu hình có `audit_log`; ảnh riêng tư không bao giờ tới nhà cung cấp ngoài.
- **Ảnh, link, app:** API chỉ trả bản mờ, không bản rõ trên R2; `media.reclassify` chạy hai lần cùng kết quả; mọi lỗi link ra cùng một trang; nút đúng theo `ageBand`; không còn `Image.network`.
- **Booking, chat:** gói 18+ đúng ba ô §6.6; địa điểm hay add-on cấm bị từ chối; không xác nhận vẫn chụp xong và thanh toán; huỷ nghi vấn hoàn 100%; không lưu CCCD; tin có từ khoá không tới người nhận, trước và sau thanh toán; chat booking 18+ chưa trả tiền từ chối ảnh; "Khoá ngay" huỷ và hoàn booking 18+ sắp tới.
- **Playwright:** support duyệt gói 18+; khách 18+ đặt được, khách 17 tuổi bị từ chối.

## 8. Triển khai

1. **Lớp an toàn, công tắc `ADULT_CONTENT=off`** (`GET /v1/config`): migration; `ImageModerator` và cấu hình; chấm điểm 18+; đường riêng tư, bản mờ; `NetworkPhoto(adult)`; lọc `moderation_status`; **S23.25, tab Hậu kiểm S23.24, S23.28** (K18). Khi tắt: không thể loại 18+, không đánh dấu, không nút web, không cổng tuổi gói 18+. Chấm điểm vẫn chạy: ảnh vượt ngưỡng vào hàng duyệt (K5).
2. **Quét lại ảnh cũ:** job `media.safesearch_backfill` theo lô, có giới hạn tốc độ; ~ $1,5/1.000 ảnh, tính vào trần tháng (chạm trần thì dừng). File vượt ngưỡng qua `media.reclassify`.
3. **Cửa hàng:** cập nhật IARC, Apple age rating và ghi chú cho người duyệt (tài khoản thử 18+) trước bản build bật công tắc. Luật sư xem §4 (Q8) trước khi chạy production.
4. **Bật theo bước** (mỗi bước dừng riêng bằng khoá con `app_config.adult`): (a) S31.01, S31.03, S23.26: duyệt thợ trước, chưa có gói; (b) nội dung 18+, S23.25, trang xem; (c) gói 18+ và S31.04. Người dùng cũ đều `unknown`, không chuyển dữ liệu.
5. **Việc của chủ dự án:** DNS `view.<miền>` (proxy, bỏ cache); token Cloudflare xoá cache `media.<miền>`; bật SafeSearch ở Google Cloud; chọn nhà cung cấp `third_party` nếu dùng.

## 9. Thay đổi cho spec khác

- **`2026-12-01-image-contact-scan-design.md` (be#84): spec này THAY ĐỔI nó.** Sửa spec đó và plan be#84 trước khi code:
  - `ImageTextScanner` thành `ImageModerator` (§6.3); Vision chỉ còn là một adapter, nhà cung cấp chọn bằng `app_config`, riêng cho chữ liên hệ và ảnh người lớn;
  - `image_scan_cache` khoá (`sha256`, `check`, `provider`);
  - thêm `manual` (hàng hậu kiểm ở S23.24), trần tháng, `moderation_usage`; "ngưỡng $30 để quay lại cách A" thành trần tự sang `manual`;
  - `files.failure` thêm `adult_content`; request Vision thêm SafeSearch; ảnh `chat` của booking 18+ không quét (K11).
- **Khác:** R2 không chép khoá `adult/…`, thêm xoá cache; thanh toán §5 (hoàn 100% cho `adult_suspected_minor`, `adult_provider_locked`); bàn giao 18+ tự duyệt sau 7 ngày (D10); S20.01, S23.05, S23.16, S04.03, S04.06, S08.09, S26.

## 10. Câu hỏi mở và việc làm sau

| # | Câu hỏi | Mặc định nếu chưa trả lời | Ai |
|---|---|---|---|
| Q2 | Cần cha mẹ đồng ý khi người dưới 16 nhập ngày sinh không? | Không chặn; chờ luật sư | luật sư |
| Q5 | Sửa ngày sinh vượt ngưỡng 18 có cần giấy tờ không? | Không; người duyệt thứ hai (K12) | chủ dự án |
| Q8 | Nude nghệ thuật so với Điều 326; gửi ảnh công khai sang nhà cung cấp ngoài; giữ số người xác nhận bao lâu | Chưa bật khi chưa có ý kiến luật sư; giữ cùng thời hạn booking | luật sư |
| Q9 | Mức tuổi khai trên Google Play và App Store | Khai có nội dung người lớn do người dùng tạo | chủ dự án |
| Q10 | Ai duyệt bản đầu danh sách từ khoá gạ gẫm? | Claude soạn, chủ dự án duyệt, admin sửa sau | chủ dự án |
| Q11 | S21 có trả ngày sinh không? Nếu không, K13 chưa dùng được | Giả định có; kiểm ở U2 | chủ dự án |
| Q12 | Chọn nhà cung cấp `third_party` nào và ngưỡng | Chưa chọn; chỉ có interface | chủ dự án |

**Làm sau:** kiểm CCCD bắt buộc ở ngày chụp 18+ (xác nhận trước khi bắt đầu; không xác nhận được thì huỷ và hoàn 100%); model kiểm duyệt trên VPS; tự quay lại nhà cung cấp cũ khi sang tháng.

## 11. Chia việc

Mỗi dòng một issue; backend ở booking-be, app ở booking.

| # | Đơn vị | Phạm vi | Bị chặn bởi |
|---|---|---|---|
| U0 | booking · Tài liệu | Mock S31, S23.24–S23.28; `screen_codes.dart`; bảng mã; `relational-schema.md`; sửa spec be#84 | duyệt spec |
| U1 | be · Luật domain | Hàm ở §6.10, mã lỗi, bảng ca test | duyệt spec |
| U2 | be · Tuổi, báo cáo | Ngày sinh, `ageBand`, ghi đè S21, API S23.27; `solicitation`, "Khoá ngay" | U1, be#51 |
| U3 | be · Cổng kiểm duyệt ảnh | `ImageModerator`, adapter, cấu hình, cache, trần chi phí | U1, be#84 |
| U4 | be · Ảnh 18+ | Chấm điểm, đường `adult/`, bản mờ, `media.reclassify`, K11, backfill | U3, be#50, be#75 |
| U5 | be · Cờ, duyệt | Cột 18+, địa điểm gói, duyệt thợ, lọc công khai, hàng giữ thợ mới | U2, U3, be#52 |
| U6 | be · Link, trang xem | `adult_view_links`, `/v/*`, Caddy, Cloudflare | U5, be#47 |
| U7 | be · Booking 18+ | Cổng tuổi gói 18+, địa điểm, add-on, `adult-check`, `adult-cancel`, `adult.lock_cancel` | U2, U5, be#54 |
| U8 | be · Quét gạ gẫm | `findSolicitation`, chặn gửi | U1, be#58 |
| U9a | dashboard · Màn duyệt (ra sớm, K18) | S23.25, S23.24 Hậu kiểm, S23.28 | U3, U5, be#59 |
| U9b | dashboard · Màn còn lại | S23.26, S23.27, S23.05, cờ danh mục | U2, U5, be#59 |
| A1 | booking · Tuổi | S31.01, "Ngày sinh", "Xác nhận tuổi", cổng gói 18+, lý do báo cáo | U2, U0 |
| A2 | booking · Hiển thị 18+ | `NetworkPhoto(adult)`, §6.5, test lint, S31.02 | U4, U5, U6 |
| A3 | booking · Thợ 18+ | S31.03, chip duyệt, khai địa điểm, S04.06, S04.03 | U5, U7, A2 |
| A4 | booking · Ngày chụp | S31.04, hiển thị huỷ | U7, A3 |

- **Song song:** sau U1 thì U2, U3, U8.
- **Thứ tự bật** (§8.4): (a) U2, A1, U5, U9b, A3; (b) U6, A2; (c) U7, A4. U9a ra sớm.
- **Cho người viết plan:** tham số làm mờ `sharp`; API xoá cache Cloudflare cùng fake; chi phí từng lượt; nếu be#84 chưa merge thì U3 cài theo hợp đồng mới.
