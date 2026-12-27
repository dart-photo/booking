# Góp đường đi khi dùng bản đồ để thêm và bổ sung điểm chụp, thưởng giảm giá

Ngày: 2026-12-22 · Trạng thái: **chủ dự án duyệt 2026-12-22** (gồm các mục [ĐX]) · Ticket: [#425](https://github.com/dart-photo/booking/issues/425) · Mock: `docs/design/ui-mock.html`, khu S29 (be#222) · Dựa trên:
- `2026-10-08-trending-spots-design.md` (S29, điểm chụp);
- `2026-12-01-viewpoints-field-collector-design.md` (chỗ đứng chụp, độ cao, hàng đợi ngoại tuyến);
- `2026-10-06-payments-payouts-design.md` (trả 100% trước, hai mốc);
- be#67 (cờ thu phí, 3 đơn đầu miễn phí).

> **Sửa 2026-12-27 [CDA]:** bỏ màn ghi tay S29.14 và nút S29.01-add. Đường đi được ghi tự động khi người dùng đang mở bản đồ hoặc dẫn đường trong app. Phần server (§6–§9) không đổi, trừ việc lưu sự đồng ý (§9, §10). Ticket: be#194.

Quy ước trong tài liệu: **[CDA]** = chủ dự án đã quyết; **[ĐX]** = đề xuất của người viết, sửa được khi duyệt.

## 1. Vì sao

Bản đồ điểm chụp hiện chỉ có những nơi staff thêm vào. Người dùng mở bản đồ để tìm đường quanh điểm chụp hoặc tìm người hẹn. Đường họ đi bộ lúc đó chính là phần bản đồ còn thiếu. App ghi lại đoạn đó, hỏi một câu khi có đoạn dùng được, rồi gửi. Server tính toán sau và cập nhật bản đồ. Người đóng góp được giảm giá ở đơn kế tiếp.

## 2. Quyết định

| # | Quyết định | Nguồn |
|---|---|---|
| W1 | (thay 2026-12-27) Không có tính năng ghi tay. App ghi đường đi khi người dùng đang dùng bản đồ hoặc dẫn đường trong app với vị trí đang bật, ở S29.07, S13.09 và S14.03 | [CDA] 2026-12-27 |
| W2 | Bản ghi qua hết bước kiểm tra thì **tự động lên bản đồ**, không chờ `admin` | [CDA] 2026-12-22 |
| W3 | Phần thưởng: **giảm cho khách số tiền bằng phí nền tảng của một đơn**, nền tảng chịu; thợ nhận như đơn thường | [CDA] 2026-12-22 |
| W4 | Phần thưởng có giá trị khi `admin` bật thu phí (`monetization.enabled`) | [CDA] 2026-12-22 |
| W5 | Bản ghi còn nghi ngờ vào hàng chờ của `admin`; `admin` gỡ được điểm bất cứ lúc nào | [ĐX] |
| W6 | Chỉ **giữ lại và hỏi gửi** ở **nơi còn thiếu dữ liệu**: nơi chưa có trên bản đồ, hoặc điểm đã có nhưng thiếu ranh giới hay đường đi bộ. Điểm đã đủ cả hai thì không giữ, không thưởng | [CDA] 2026-12-22; phần "điểm đã có nhưng thiếu" là cách hiểu của người viết |
| W6b | Ở điểm đã có, bản ghi **chỉ điền phần đang trống**, không bao giờ ghi đè dữ liệu có sẵn; thưởng như điểm mới | [ĐX] |
| W7 | Mọi tài khoản đã đăng nhập và có số điện thoại hợp lệ (cùng điều kiện như đặt lịch, `requireCustomerPhone`) đều góp được, kể cả thợ và studio. Không đòi số **đã xác thực**, vì hiện chỉ nhà cung cấp xác thực được; phần thưởng dùng khi họ đặt đơn với vai trò khách | [ĐX] |
| W8 | S29.07 dẫn đường ngay trong app: vị trí trực tiếp, hướng, khoảng cách, đường tới điểm hoặc chỗ đứng. Google Maps vẫn là một lựa chọn | [CDA] 2026-12-27 |
| W9 | Việc ghi dùng lại vị trí mà bản đồ đang nhận, không mở thêm nguồn GPS nào | [CDA] 2026-12-27 |
| W10 | Mục đích nói với người dùng: **định hướng và nâng cao trải nghiệm bản đồ điểm chụp**. Có công tắc tắt ở Cài đặt | [CDA] 2026-12-27 |
| W11 | Hỏi đồng ý một lần, bằng thao tác rõ ràng, trước lần ghi đầu tiên. Đồng ý thì công tắc bật; từ chối vẫn dùng được bản đồ và dẫn đường | [ĐX], theo luật và Google Play |
| W12 | Đường đi nằm trên máy cho tới khi người dùng bấm "Gửi". Bổ sung điểm đã có: một chạm. Điểm mới: tên và một ảnh | [CDA] 2026-12-27; "không tự gửi" là [ĐX] vì người ghi phải tự xác nhận đây là nơi công cộng |

**Thay đổi so với spec cũ:** W2 mở ngoại lệ cho T1 của spec 10-08 (staff tạo danh sách điểm) và cho hai dòng "không cho khách hay thợ đóng góp", "khách thấy điểm chưa duyệt" của spec 12-01 §2. Ngoại lệ chỉ áp dụng cho điểm người dùng góp. Chỗ đứng chụp (viewpoint) vẫn chỉ `admin` duyệt.

## 3. Mục tiêu, không làm, phản mục tiêu

**Mục tiêu**
1. Dẫn đường trong app chạy được khi mất mạng nếu bản đồ và dữ liệu điểm đã tải; đoạn đường đã đi không mất khi app bị tắt giữa chừng.
2. Từ một bản ghi, server dựng được: ranh giới, tâm, bán kính, đường đi bộ và mặt cắt độ cao.
3. Điểm đạt hiện ở S29.01, S29.02 và S29.07 như mọi điểm khác.
4. Mỗi bản ghi được đăng (điểm mới hoặc phần bổ sung) tạo đúng một phần thưởng, dùng đúng một lần.
5. Ghi đường đi không làm tăng số lần lấy vị trí so với chỉ dùng bản đồ.

**Không làm ở bản này:** ghi tay, tự tính đường đi trên đường phố (app không có máy chủ tìm đường), chỉ dẫn từng ngã rẽ bằng giọng nói, sửa hay thay ranh giới, đường đi đã có, gộp bản ghi của nhiều người, bản đồ trong nhà, người dùng thêm chỗ đứng chụp, chuyển phần thưởng cho người khác, mã giảm giá nói chung.

**Phản mục tiêu (dù chạy được vẫn coi là hỏng)**
- App ghi đường đi khi người dùng chưa đồng ý, đã tắt công tắc, hoặc bản đồ không mở.
- Người từ chối đồng ý không dùng được bản đồ hay dẫn đường.
- Đường đi rời máy trước khi người dùng bấm "Gửi".
- Người dùng bị hỏi dồn: quá một lời mời mỗi ngày, hoặc hỏi lại về nơi họ vừa bỏ qua.
- Người khác thấy đường đi thô, giờ đi hay tên người ghi.
- Thợ nhận ít hơn vì khách của họ có phần thưởng.
- Hoàn cho khách nhiều hơn số khách đã trả.
- App tự tính kết quả kiểm tra, số tiền giảm hoặc phần thưởng.

## 4. Các cách đã cân nhắc

**Tính toán ở đâu**

| | Cách | Được | Mất | Chọn |
|---|---|---|---|---|
| A | **Gửi điểm GPS, server tính bằng job (pg-boss + PostGIS)** | Sửa thuật toán rồi tính lại được; khó gian lận hơn; hạ tầng đã có | Phải giữ đường đi thô một thời gian | **Có** (đúng W1) |
| B | App tính ranh giới, chỉ gửi kết quả | Ít dữ liệu cá nhân hơn | Server không kiểm chứng được, không hợp với đăng tự động | Không |

**Phần giảm giá**

| | Cách | Được | Mất | Chọn |
|---|---|---|---|---|
| 1 | **`payments.amount` là số khách thật trả; thêm `discount_amount`; phí của thợ bằng 0 ở đơn này** | Hoàn tiền, giữ tiền, hai mốc đang tính trên `amount` nên giữ nguyên; tiền giữ luôn đủ để trả thợ | Chỗ nào coi giá đơn = số đã trả phải sửa (§8.4) | **Có** |
| 2 | Giữ `amount` = giá gốc, nền tảng nạp phần thiếu vào tiền giữ | Báo cáo theo giá gốc không đổi | Phải có luồng tiền nền tảng nạp vào bên giữ tiền; hoàn tiền phải tách hai nguồn | Không |
| 3 | Hoàn lại cho khách sau buổi chụp | Không đụng lúc thanh toán | Khách không thấy giảm giá lúc trả; thêm một luồng chi tiền | Không |

## 5. Luồng người dùng (app)

Mock: `docs/design/ui-mock.html`, khung S29.07-live, S29.07-nav, S29.07-nav-far, S29.07-arrived, S29.07-bare, S29.07-consent, S29.07-prompt, S29.02-directions, S29.02-walk, S29.15, S29.16, S22.03-map, S13.09-collect, S04.03-reward. Mã màn: S29.07 (thêm biến thể), **S29.15** Xác nhận đường đi, **S29.16** Đóng góp của tôi. **S29.14 đã bỏ 2026-12-27, không dùng lại mã.** Lối vào: S29.07, thẻ S29.02-walk, Hồ sơ → "Đóng góp của tôi".

### 5.1 S29.07 · Vị trí trực tiếp và dẫn đường
1. **Mở được với mọi điểm**, kể cả điểm chưa có ranh giới, đường đi và chỗ đứng: khi đó hiện vòng bán kính quanh tâm điểm.
2. **Vị trí trực tiếp:** nút "Vị trí của tôi" bật chấm vị trí có mũi tên hướng; bản đồ đi theo cho tới khi người dùng kéo.
3. **Dẫn đường** tới điểm chụp hoặc một chỗ đứng: tên đích, khoảng cách còn lại, hướng. Có đường đi bộ tới chỗ đứng thì dẫn theo đường đó; không có thì nối thẳng và ghi rõ "theo đường chim bay".
4. **Còn xa:** nói thẳng và đưa nút Google Maps. Nút này luôn có trong lúc dẫn đường.
5. **Đến nơi:** báo đã đến; vị trí trực tiếp vẫn chạy để người dùng đi quanh.
6. **Dừng:** bấm "Dừng dẫn đường", đóng màn, hoặc app xuống nền. Bản sau có thể dẫn đường khi khoá màn hình, có thông báo thường trực, và phải hỏi lại sự đồng ý.
7. S29.02 "Chỉ đường" mở hai lựa chọn: "Dẫn đường trong app" và "Mở Google Maps".

### 5.2 Ghi đường đi trong lúc dùng bản đồ
- **Điều kiện:** đã đăng nhập, tính năng bật, đã đồng ý, và S29.07, S13.09 hoặc S14.03 đang nhận vị trí. Có chip "Đang góp đường đi" trên bản đồ; chạm vào tới công tắc.
- **Nguồn:** đúng các vị trí màn đó đang dùng. S13.09 ghi độc lập với việc chia sẻ vị trí cho người hẹn. Vị trí nhận lúc khoá máy để nhận việc Chụp ngay không được dùng.
- **Khi đóng bản đồ:** app tách đoạn đi bộ ngay trên máy, bỏ đoạn đi xe.
  - Nơi đã có trên bản đồ mà còn thiếu dữ liệu: chỉ giữ phần nằm trong khu của điểm.
  - Nơi chưa có: chỉ giữ đoạn đi vòng quanh một chỗ, bỏ đoạn đầu và cuối của cả phiên.
  - Còn lại xoá ngay. Mỗi phiên giữ nhiều nhất một đoạn; chưa gửi thì tự xoá sau 7 ngày [ĐX].
- **Giới hạn một phiên:** 3 giờ hoặc 5.000 điểm; chạm giới hạn thì thôi ghi, bản đồ chạy tiếp.
- **App bị tắt:** lần mở sau xử lý đoạn đã có như khi đóng bản đồ, không ghi tiếp, không hỏi "ghi dở".

### 5.3 S29.15 · Xác nhận đường đi
- **Lời mời** sau khi đóng S29.07, tối đa một lần mỗi ngày: "Bạn vừa đi 640 m quanh {tên}. Góp lối đi này cho bản đồ?" Sau S13.09 và S14.03 không hiện lời mời.
- **Bổ sung điểm đã có:** một chạm "Gửi". Câu ngay trên nút: "Khi gửi, bạn xác nhận đây là nơi công cộng, ai cũng vào được." Chỉ hỏi ảnh khi điểm chưa có ảnh bìa.
- **Điểm mới:** tên (3–60 ký tự), đúng 1 ảnh, ô bắt buộc "Đây là nơi công cộng, ai cũng vào được" (ban đầu trống, vì điểm hẹn có thể là nhà riêng). Khu vực tự chọn theo vị trí, sửa được. Mô tả tuỳ chọn, ≤ 600.
- **Sửa đoạn gửi** (thu gọn): cắt thêm hai đầu. Phần đã cắt không bao giờ được gửi.
- "Bỏ" xoá đoạn đó và không hỏi lại về điểm này trong 30 ngày.

### 5.4 S29.16 · Đóng góp của tôi
- Mỗi bản một dòng, trạng thái: Chưa gửi (bản chờ xác nhận, còn trên máy, kèm số ngày còn lại) · Chờ mạng · Đang xử lý · Đã lên bản đồ · Đang kiểm tra · Không đạt (kèm lý do) · Đã gỡ.
- Đầu màn: "Bạn có {n} lần giảm giá". Khi thu phí đang tắt, thêm: "Dùng được khi ứng dụng bắt đầu thu phí."
- Vuốt hoặc menu để xoá bản chưa lên bản đồ.
- Không có nút ghi điểm mới hay ghi lại; màn trống giải thích cách góp bằng bản đồ.
- Thông báo (S17) khi: đã lên bản đồ, không đạt, đã gỡ.

### 5.5 Gửi
Dùng cách làm của hàng đợi #362 (`lib/data/viewpoints/queue/`): tải ảnh → tạo bản ghi, có `clientId`, lùi dần khi lỗi, chạy khi app mở. Tách phần chung ra để hai tính năng cùng dùng, không chép lại. Chỉ gửi bản người dùng đã bấm "Gửi", và chỉ sau khi server đã lưu sự đồng ý.

## 6. Dữ liệu (PostgreSQL, booking-be)

### 6.1 `spot_walks`

| Cột | Ghi chú |
|---|---|
| `id` | ULID |
| `user_id` | người ghi, cho phép null; bước xoá tài khoản đặt về null (§10) |
| `client_id` | UNIQUE cùng `user_id` |
| `kind` | `new_spot` \| `fill_gap` |
| `target_spot_id` | điểm cần bổ sung; bắt buộc khi `fill_gap` |
| `filled` | phần đã điền (`outline`, `path` kèm id, `cover`), để gỡ đúng phần đó |
| `name`, `description`, `area_code` | như người dùng nhập; null khi `fill_gap` |
| `cover_file_id` | tệp purpose mới `spot_photo` |
| `points` jsonb null | đường đi thô; về `null` khi hết hạn giữ (§10) |
| `started_at`, `ended_at` | null cùng lúc với `points` |
| `status` | `submitted` → `processing` → `published` \| `needs_review` \| `rejected`; `needs_review` → `published` \| `rejected`; `published` → `removed` |
| `reason_code` | mã lý do cho người dùng (§7.3) |
| `check_result` jsonb | kết quả từng bước kiểm tra, chỉ staff xem |
| `algo_version` | phiên bản thuật toán đã dùng |
| `spot_id` | điểm đã tạo hoặc đã bổ sung; bắt buộc khi `published` hoặc `removed` |
| `reviewed_by`, `reviewed_at`, `review_note` | khi `admin` xử lý |
| `processed_at`, `created_at`, `updated_at` | UTC |

### 6.2 Thêm vào `spots`
- `outline geography(Polygon, 4326) null`: ranh giới, lấy từ bản ghi. Điểm hiện có đều bắt đầu là null, tức là còn thiếu.
- **Còn thiếu dữ liệu** (`walkNeeded`) = điểm `active`, không ẩn, và `outline` null hoặc chưa có dòng `spot_paths` nào.
- `origin text not null default 'staff'`: `staff` | `walk`. Công khai chỉ hiện nhãn "Do cộng đồng thêm".
- Tâm, bán kính, geohash dùng cột có sẵn. `updated_by` = mã hệ thống, **không** phải uid người ghi.
- Đường đi lưu một dòng `spot_paths`, tên "Đường đi bộ"; mặt cắt do job `viewpoints.fillElevation` (`kind: 'path'`) có sẵn tính.

### 6.3 `fee_rewards`

| Cột | Ghi chú |
|---|---|
| `id`, `user_id` | |
| `source`, `source_id` | `spot_walk` + id bản ghi; **UNIQUE** (mỗi bản ghi một phần thưởng) |
| `status` | `available` → `reserved` → `used`; `reserved` → `available`; `available` → `revoked`; `reserved` → `revoked` khi điểm đã bị gỡ (§8.4) |
| `payment_id` | bắt buộc khi `reserved` hoặc `used`; mỗi khoản thanh toán tối đa một phần thưởng |
| `granted_at`, `used_at`, `revoked_at` | UTC |

### 6.4 Thêm vào `payments`
`discount_amount bigint not null default 0` (≥ 0) và `discount_bp int null` (mức phí đã dùng để tính). `amount` vẫn là **số khách phải trả**.

### 6.5 Cấu hình
`app_config` khoá `spotWalks`: `{ enabled, autoPublish, monthlyRewardCap }`, giá trị an toàn khi thiếu là `false, false, 0`. Tắt `enabled` thì ẩn lối vào và API từ chối bản mới; tắt `autoPublish` thì mọi bản đạt đều vào hàng chờ `admin`. Đây là công tắc khẩn cấp cho W2.

## 7. Xử lý trên server

### 7.1 Job `spots.processWalk`
Xếp hàng ngay khi nhận bản ghi; chạy lại an toàn (đọc trạng thái dưới khoá, chỉ một lần chuyển sang `published`).

1. **Làm sạch:** bỏ điểm quá kém chính xác và các bước nhảy phi lý; làm mượt; đơn giản hoá.
2. **Ranh giới:** nếu điểm cuối gần điểm đầu thì nối thành vòng, lấy đường bao ngoài; không thì dùng bao lõm (`ST_ConcaveHull`). Nới ra 10 m, sửa cho hợp lệ, tối đa 100 đỉnh.
3. **Tâm và bán kính:** tâm là điểm nằm trong ranh giới (`ST_PointOnSurface`); bán kính là khoảng cách xa nhất tới ranh giới, kẹp dưới ở 100 m (`SPOT_RADIUS_MIN`). Lớn hơn 3.000 m thì không đạt (`too_large`).
4. **Đường đi:** bản đã làm sạch và đơn giản hoá, không kèm thời điểm.
5. **Khu vực:** khu người dùng chọn phải hợp lý với khu gần nhất trong bảng `areas`; lệch thì vào hàng chờ.
6. **Kiểm tra** (§7.2) rồi đăng, đưa vào hàng chờ hoặc từ chối.

Luật thuần (làm sạch, chuyển trạng thái, quyết định đạt) nằm ở `packages/domain/src/spot_walks.ts`; phép hình học dùng PostGIS ở module `content`.

### 7.2 Kiểm tra

| Nhóm | Không đạt | Nghi ngờ → `admin` |
|---|---|---|
| Chất lượng | quá ít điểm tốt, quá ngắn, quá lớn, ngoài Việt Nam (`assertInVietnam`) | đường đi đứt đoạn nhiều |
| Chuyển động | không phải đi bộ | dấu hiệu vị trí giả lập |
| Trùng (`new_spot`) | tâm nằm trong một điểm `active` đã đủ dữ liệu, hoặc hai vùng chồng nhau phần lớn | tên trùng (`spotNameKey`) với điểm gần đó; chồng một phần; trùng điểm đã `archived` hay `hidden` |
| Bổ sung (`fill_gap`) | điểm đã đủ dữ liệu; đường đi nằm ngoài vùng của điểm | đường đi lệch nhiều so với tâm và bán kính; điểm có chủ quản lý (`managed_by`) |
| Nội dung | tên hay mô tả có liên hệ (`contact_leak`, báo ngay lúc gửi) | ảnh bị bộ quét ảnh (be#84) giữ lại |
| Tài khoản | đang bị khoá | có điểm bị gỡ trước đó; gửi quá nhiều |

**Ngưỡng cụ thể và luật chống gian lận ghi trong issue ở booking-be (repo riêng tư), không ghi ở đây**, vì repo này công khai. Người viết plan đề xuất giá trị ban đầu trong issue đó để chủ dự án duyệt; ngưỡng nằm ở cấu hình server để chỉnh trong thời gian chạy thử (§12) mà không phải phát hành lại.

### 7.3 Lý do người dùng thấy
`too_short`, `poor_gps`, `not_walking`, `too_large`, `outside_area`, `already_exists` (kèm điểm đã có), `content_not_allowed`, `not_public_place`, `other`. Không nói rõ dấu hiệu gian lận nào đã bị phát hiện.

### 7.4 Đăng (một transaction)
Tạo `spots` (`active`, `origin = 'walk'`), ranh giới, `spot_paths`; chuyển bản ghi sang `published`; cấp phần thưởng (§8.1); gửi thông báo và realtime. Khoá theo ô geohash để hai bản ghi cùng nơi không cùng lên: bản sau nhận `already_exists`.

Với `fill_gap`: khoá dòng `spots`, kiểm lại phần nào còn trống rồi chỉ điền phần đó (ranh giới, đường đi, ảnh bìa); tên, mô tả, tâm, bán kính, `origin` giữ nguyên. Nếu trong lúc chờ điểm đã đủ dữ liệu thì bản ghi nhận `already_exists`, không thưởng. Bản `new_spot` mà nằm trong một điểm còn thiếu dữ liệu thì vào hàng chờ để `admin` chọn tạo mới hay bổ sung.

Ảnh bìa xuất bản sau transaction theo cách của `viewpoints.publishPhotos`; trong lúc chờ, điểm hiện ảnh mặc định.

Lưu ý: `validateSpotInput` hiện chỉ nhận 8 mã trong `SPOT_AREAS`. Phải đổi sang kiểm theo bảng `areas` (be#66), nếu không điểm ở tỉnh khác không tạo được.

### 7.5 `admin`
- **Hàng chờ:** tab "Người dùng gửi" ở dashboard S23.29 `/staff/spots`, cạnh tab ứng viên có sẵn: bản đồ đường đi và ranh giới, ảnh, kết quả kiểm tra; "Đăng" (sửa được tên, mô tả, khu vực, bán kính) hoặc "Từ chối" kèm lý do.
- **Gỡ:** điểm mới thì lưu trữ (`archive` có sẵn); bản bổ sung thì chỉ xoá phần trong `filled`, điểm ở lại và lại thành còn thiếu dữ liệu. Bản ghi sang `removed`, thu hồi phần thưởng nếu còn `available`. Phần thưởng `used` thì giữ; đang `reserved` thì đơn đó vẫn được giảm, nhưng không trả lại nếu đơn không thành (§8.4).
- **Người dùng báo sai:** thêm `spot` vào `REPORT_TARGETS` (S20). Đủ **3 người khác nhau** báo một điểm `origin = 'walk'` thì điểm tự ẩn (`hidden`) tới khi `admin` xem **[ĐX]**. Điểm do staff tạo có phần bổ sung bị báo sai thì vào hàng chờ, không tự ẩn. `hidden` hiện đã bỏ điểm khỏi danh sách hot, ô bản đồ, tìm địa điểm và bản đồ mật độ, nhưng **chưa** bỏ khỏi danh bạ (`spotDirectory`) và chỉ mục vị trí (`geo_index.ts`). Hai chỗ này phải bỏ thêm điểm `origin = 'walk'` đang ẩn; điểm do staff tạo và ẩn giữ cách hiện nay.
- Mọi hành động có dòng `audit_log`.

## 8. Phần thưởng và tiền

### 8.1 Cấp
Một phần thưởng khi bản ghi chuyển sang `published` (tự động hay do `admin`). Người dùng đã đạt `monthlyRewardCap` trong tháng (giờ Việt Nam) thì điểm vẫn lên bản đồ nhưng không có thưởng, và màn gửi nói trước điều này. Không hết hạn **[ĐX]**. Trần đề xuất: **3 mỗi tháng** **[ĐX]**.

### 8.2 Khi nào dùng
Tự động ở khoản thanh toán đầu tiên đủ điều kiện, phần thưởng cũ nhất trước:
- người trả là chủ phần thưởng; loại `booking` hoặc `instant_request`; không phải khoản trả thêm (`topup`);
- mức phí của đơn > 0: `monetization.enabled` bật, mức phí riêng của khoản thanh toán (`Payment.feeBp`; Chụp ngay chụp lại từ cấu hình Chụp ngay) hoặc nếu không có thì `platformFeeBp` lớn hơn 0, và đơn **không** thuộc các đơn miễn phí đầu (be#67). Đơn của studio xét theo bộ đếm của studio; Chụp ngay chưa biết thợ lúc trả tiền nên xét theo bộ đếm của khách;
- **không** áp cho đơn có dịch vụ của đối tác riêng (be#61) ở bản này **[ĐX]**, vì tiền đơn đó chia cho nhiều bên. Phần thưởng được giữ cho đơn sau. Đơn đã giảm mà sau đó thêm dịch vụ đối tác (`topup`): khoản trả thêm tính đủ giá, phần giảm ở khoản đầu giữ nguyên và chỉ thuộc phần của thợ chính.

Đơn có vé vào cửa (thanh toán nhóm, S30): chỉ giảm trên dòng `booking`, vé giữ nguyên giá.

Phần thưởng không bỏ qua cổng chuẩn hoá dữ liệu (S22.06).

### 8.3 Tính
- `giảm = feeVndOf(giá, mức phí)`; `amount = giá − giảm`. Chốt lúc tạo khoản thanh toán và lưu `discount_amount`, `discount_bp`; đổi mức phí sau đó không ảnh hưởng.
- **Chi trả thợ:** phí = 0; **thuế vẫn tính trên giá gốc**. `payoutLineOf` nhận thêm phần giảm ứng với khoản đang trả, chia theo tỷ lệ số tiền của mốc, làm tròn từng mốc. Thợ nhận bằng đơn thường, sai số tối đa 1₫ mỗi mốc.
- **Ước tính thu nhập** (`earnings.ts`) không đi qua `PgFeePolicy` mà đọc `payment.feeBp`: khoản có giảm phải lưu `fee_bp = 0` và dùng cùng cách tính thuế ở trên, để số ước tính bằng số thật nhận.
- **Báo cáo thuế** (`tax_report.ts`) cộng `gross` từ số tiền chi trả, nên sẽ thấy 900.000₫. Mỗi mục chi trả lưu thêm phần giảm tương ứng, để báo cáo tính được theo giá gốc hoặc số thật trả tuỳ kết luận của kế toán (§13).

Ví dụ: gói 1.000.000₫, phí 10%, thợ cá nhân (thuế 7%).

| | Đơn thường | Có phần thưởng |
|---|---|---|
| Khách trả | 1.000.000₫ | 900.000₫ |
| Phí nền tảng thu | 100.000₫ | 0₫ |
| Thuế khấu trừ | 70.000₫ | 70.000₫ |
| Thợ nhận | 830.000₫ | 830.000₫ |

- **Sổ cái:** khi tính chi trả lần đầu, `PgFeePolicy` thấy khoản có `discount_amount` thì trả phí 0, ghi `free_order_marks` với `free = false`, `waived_bp = discount_bp`, và ghi `platform_subsidy` ghi chú `spot_reward:<id phần thưởng>`. Quyết định này không đổi về sau, như R3 của be#67.

### 8.4 Vòng đời
- Tạo khoản thanh toán: `available` → `reserved`, cùng transaction, khoá dòng để hai đơn song song không dùng chung.
- Trả đủ: → `used`. Hết hạn hoặc tạo QR mới: → `available`, khoản mới tính lại.
- Huỷ và **hoàn đủ** số đã trả: → `available`. Hoàn một phần: vẫn `used`.
- Hai trường hợp trả lại ở trên, nếu điểm của phần thưởng đã bị gỡ: → `revoked`.
- Hoàn theo phần trăm phải tính trên `payments.amount` (số đã trả), và số báo cho khách trước khi huỷ phải bằng số thật hoàn. Tiền hoàn đã tính như vậy, nhưng báo giá huỷ Chụp ngay (`instant_cancel.ts`) đang dùng `r.amountVnd` là giá gốc, phải đổi sang số đã trả, kể cả `feeVnd`.
- `bookings.deposit` vẫn là **giá đơn**. Những chỗ đang coi nó là số đã trả phải đọc từ khoản thanh toán. Đã thấy: `create_payment.ts` (đơn thường và nhóm), `dispute_subjects.ts` (`amount: b.deposit`), `instant_cancel.ts` (báo giá huỷ), `instant_requests.ts` (dùng lại khoản đang mở khi `open.amount === r.amountVnd`). Plan phải rà hết, không chỉ các chỗ này.

### 8.5 Hiển thị
- S04.03, S04.04 và bước trả tiền của S13: hàng "Giảm giá đóng góp điểm chụp −{số tiền}" và tổng phải trả, **số do server trả về** khi xem trước đơn. Số xem trước có thể đổi lúc bấm thanh toán (ví dụ vừa dùng ở đơn khác); khi đó app hiện lại tổng mới để khách xác nhận.
- S05.02 và S22.01: giá, số giảm, số đã trả.
- Thu nhập của thợ (S06.05): giá gốc, phí 0, thuế, thực nhận. Không nói khách có phần thưởng gì.

## 9. API (OpenAPI của booking-be)

| Operation | Ghi chú |
|---|---|
| `POST /v1/spot-walks` | `Idempotency-Key` = `clientId`; gửi lại trả 200 với bản cũ. Cần `bodyLimit` riêng (mặc định của API là 16 KB; 5.000 điểm cần khoảng 512 KB) |
| `GET /v1/me/spot-walks`, `GET /v1/me/spot-walks/{id}` | trạng thái, lý do, `spotId`; không trả đường đi thô |
| `DELETE /v1/me/spot-walks/{id}` | mọi trạng thái trừ `published`, `removed`; xoá cả ảnh |
| `GET /v1/me/fee-rewards` | số còn dùng được và lịch sử |
| `GET /v1/staff/spot-walks?status=`, `GET /v1/staff/spot-walks/{id}` | quyền `spot.manage` |
| `POST /v1/staff/spot-walks/{id}/review` | `{ decision: publish \| reject, reason?, edits? }` |
| `POST /v1/staff/spot-walks/{id}/remove` | gỡ điểm mới hoặc phần bổ sung (§7.5) và thu hồi thưởng |
| `PUT /v1/me/consents/spot-walks` | lưu lựa chọn đồng ý hoặc rút lại, kèm phiên bản chữ và thời điểm; mỗi lần đổi là một dòng mới. Rút lại thì xoá ngay đường đi thô của các bản đã có kết quả |
| Có sẵn, thêm trường | điểm chụp: `outline`, `origin`, `walkNeeded`; đơn và khoản thanh toán: `discountVnd`; `GET /v1/config`: `spotWalks.enabled` |

`GET /v1/config` `spotWalks.enabled` tắt thì ẩn màn đồng ý, công tắc và thẻ S29.02-walk; dẫn đường không phụ thuộc cờ này.

Realtime `user:<uid>:spot-walks` khi trạng thái đổi. Ảnh: purpose `spot_photo`, JPEG ≤ 12 MB, xoá metadata, qua bộ quét ảnh như các ảnh khác, chỉ công khai khi điểm được đăng.

## 10. Quyền riêng tư

- **Đồng ý:** một màn riêng trong app, ngay trước lần đầu ghi, trước hộp thoại quyền của hệ điều hành. Hai nút ngang nhau, không chọn sẵn; bấm Back hay chạm ra ngoài không phải là đồng ý. Đổi nghĩa của màn thì hỏi lại.
- **Tắt:** Cài đặt → Quyền riêng tư (S22.03), "Góp đường đi khi dùng bản đồ". Tắt thì ngừng ngay, xoá bản chưa gửi trên máy, server xoá đường đi thô của các bản đã có kết quả. Bản đang chờ duyệt: người dùng xoá ở S29.16.
- **Ít dữ liệu nhất:** đường đi cả phiên không rời máy; chỉ đoạn được giữ lại mới gửi. Để biết nơi đó đã có trên bản đồ chưa, app gửi một toạ độ ở giữa đoạn, trong thân yêu cầu, không lưu.
- **Đăng xuất hoặc xoá tài khoản:** ngừng ghi và xoá mọi bản trên máy.
- Đường đi thô là dữ liệu cá nhân: chỉ job và `admin` có `spot.manage` đọc được; không vào log, thông báo hay dữ liệu phân tích.
- Giữ **30 ngày** sau khi có kết quả cuối, rồi job hằng ngày xoá `points`, `started_at`, `ended_at` **[ĐX]**. Bản `needs_review` chưa tính hạn.
- Công khai chỉ có ranh giới, đường đi đã xử lý và nhãn "Do cộng đồng thêm".
- Xoá tài khoản (S22.02): xoá bản ghi chưa đăng, đường đi thô và phần thưởng; điểm đã đăng ở lại, không còn liên kết tới người ghi. Xoá tài khoản chỉ ẩn danh dòng `users` chứ không xoá dòng, nên khoá ngoại không tự làm việc này: cần một bước trong `createPurgeSteps` xoá các bản ghi trên và đặt `spot_walks.user_id` về null, chạy trước bước xoá tệp. Ảnh bìa của điểm đã đăng chuyển sang tệp do hệ thống sở hữu ngay lúc đăng, để không bị xoá theo và không còn chỉ tới người ghi. Bản sao dữ liệu (S22.03) có bản ghi và phần thưởng của họ.

## 11. Test

- **Domain:** làm sạch (nhảy, đứng yên, kém chính xác); chuyển trạng thái; tính giảm và làm tròn; điều kiện dùng (thu phí tắt, phí 0, còn đơn miễn phí, studio, Chụp ngay, đối tác, trả thêm); chi trả thợ bằng đơn thường với cá nhân và studio, đủ hai mốc.
- **API (Vitest + PostgreSQL):** vòng kín, đường mở, tự cắt, một đường thẳng; gửi lại cùng `clientId`; job chạy hai lần chỉ tạo một điểm và một thưởng; hai bản ghi cùng nơi song song; hai đơn song song với một thưởng; hết hạn, huỷ hoàn đủ, hoàn một phần, tranh chấp; đơn có vé vào cửa; điểm thiếu chỉ ranh giới, chỉ đường đi, thiếu cả hai, đã đủ; hai bản bổ sung song song; gỡ bản bổ sung không đụng dữ liệu của staff; đường đi thô không có trong mọi phản hồi công khai; hết hạn giữ; xoá tài khoản.
- **Flutter:** tách đoạn đi bộ (đi xe rồi đi bộ, đi thẳng, đi vòng); không ghi khi thiếu một điều kiện ở §5.2; tắt công tắc và đăng xuất giữa phiên; khôi phục sau khi app bị tắt; một chạm gửi; số lần lấy vị trí không đổi khi có ghi; điểm chưa có gì vẫn mở được S29.07; 320 dp, chữ 1,3×, tối và sáng.
- **Máy thật:** đi bộ 20 phút với S29.07 và S13.09, so lượt có ghi và không ghi: pin và số yêu cầu vị trí.

## 12. Thứ tự làm

| Đơn vị | Repo | Nội dung | Chờ |
|---|---|---|---|
| 1 | booking | Mock mới, spec màn hình, chính sách | duyệt bản sửa này |
| 2 | booking-be | Bản ghi, job, kiểm tra, đăng, hàng chờ và gỡ, dashboard | duyệt spec này |
| 3 | booking-be | Phần thưởng và giảm giá (§8) | 2 |
| 4 | booking | Dẫn đường S29.07, màn đồng ý, bộ ghi, S29.15, S29.16, hiện giảm giá | 1, 2, 3, 5 |
| 5 | booking-be | Lưu sự đồng ý | duyệt bản sửa này |

Đơn vị 2 và 3 cần issue mới ở booking-be, tạo sau khi duyệt. Ra mắt với `autoPublish = false` khoảng hai tuần để `admin` so kết quả kiểm tra với thực tế, rồi bật **[ĐX]**; W2 vẫn là trạng thái đích.

## 13. Câu hỏi còn mở (đã có mặc định)

| Câu hỏi | Mặc định |
|---|---|
| Trần thưởng mỗi tháng | 3 mỗi tài khoản |
| Giữ đường đi thô | 30 ngày |
| Chạy thử có `admin` duyệt trước khi bật đăng tự động | có, khoảng 2 tuần |
| Tự ẩn điểm khi bị báo sai | 3 người khác nhau |
| Thuế của thợ khi nền tảng giảm giá cho khách tính trên giá gốc hay số khách trả? | Khấu trừ trên giá gốc, lưu đủ cả hai số; **cần kế toán xác nhận** trước khi bật thu phí |
| Chữ của màn đồng ý và chính sách đã đúng Luật 91/2025/QH15 chưa? Có phải lập hồ sơ đánh giá tác động? | **luật sư xác nhận** trước khi bật |
| Giữ bản chưa gửi trên máy bao lâu | 7 ngày |
| Dẫn đường khi khoá màn hình | làm sau khi ra mắt, có hỏi lại đồng ý |
