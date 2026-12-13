# Check-in tại điểm chụp: bản đồ mật độ và dòng thời gian (be#64)

Ngày: 2026-12-12 · Trạng thái: **chờ chủ dự án duyệt trước khi viết code app (Task 7–8)** · Nguồn gốc: spec 10-08 [`2026-10-08-trending-spots-design.md`](2026-10-08-trending-spots-design.md) §11 (#213, chủ dự án 2026-10-09) · Backend: issue be#64 trong `thanhngochoang/booking-be` (Task 1–5, đã xây riêng; mục 4 là hợp đồng đúng như đã xây) · Mock: `docs/design/ui-mock.html`, khung `S29.12`, `S29.12-on`, `S29.12-map`, `S29.12-empty`, `S29.13`, `S29.13-pins`.

## 1. Mục tiêu

- **Bản đồ mật độ**: ai cũng thấy điểm nào đang được chụp nhiều, đậm hơn là nhiều check-in hơn, trong 30 ngày, 90 ngày hoặc một năm gần nhất, tuỳ chọn chỉ lấy lần chụp **đúng mùa** của điểm.
- **Dòng thời gian**: mỗi người xem lại các lần mình chụp ở các điểm chụp, nhóm theo năm rồi tháng, dạng danh sách hoặc dạng bản đồ nối các điểm theo thời gian.
- Không thêm hành động mới cho người dùng: không có nút "Check-in". Người dùng chỉ đăng bài gắn điểm như đã có ở S10.01 và nhận bàn giao như đã có ở S05 (giao ảnh).

## 2. Quyết định (R1–R7)

| Mã | Quyết định |
|----|-----------|
| **R1** | Check-in có hai nguồn. `post`: bất kỳ bài nào có `spot_id`, loại `work`, `real_shoot` hoặc `event_share`. `handover`: booking có `spot_id` mà đợt giao ảnh đã được duyệt. Không có nút "Check-in" riêng; bài bị ẩn, đang chờ duyệt, bị gỡ do báo cáo (S20) hoặc bị xoá thì không còn là check-in (như quy tắc "được tính" của S10.01-spot). Bàn giao chỉ tính khi booking ở trạng thái `approved`, `completed` hoặc `reviewed` và có đủ `delivered_at`, `shot_at`, `spot_id` (chưa giao hoặc đang `revision_requested` thì chưa có check-in). |
| **R2** | `taken_at` = `created_at` của bài, hoặc `shot_at` của booking với bàn giao. Ảnh trong bài **không** mang EXIF (đã bị gỡ khi tải lên) nên không bao giờ đọc giờ chụp từ ảnh. |
| **R3** | Bảng đếm sẵn `checkin_spot_days(spot_id, day, n)`, cập nhật **trong cùng giao dịch** ghi check-in, cộng thêm job đêm đếm lại (`content.reconcileCheckins`). Ô bản đồ là nhóm `left(spots.geohash, p)` tính lúc đọc, không lưu ô. |
| **R4** | Endpoint mật độ trả ô ở độ chính xác 5 khi zoom ≤ 9, 6 khi zoom 10–12, 7 khi zoom 13–14, và **từng điểm kèm ảnh bìa** khi zoom ≥ 15. |
| **R5** | Quyền xem dòng thời gian ở `checkin_settings(user_id, timeline_public)`, mặc định `false`. Không có quyền xem riêng từng check-in. Check-in của người để riêng tư **vẫn được đếm** vào bản đồ mật độ, ẩn danh. |
| **R6** | Nhãn mùa: `inSeason = true` khi `season_months` của điểm chứa tháng của check-in. Không có tên bốn mùa (xuân, hạ, thu, đông); chỉ có nhãn "Đúng mùa". Điểm không có `season_months` (đẹp quanh năm) thì check-in không có nhãn. |
| **R7** | Mã màn mới: **S29.12** = dòng thời gian của tôi (dạng danh sách và dạng bản đồ), **S29.13** = chế độ bản đồ mật độ trên S29.01. Mã S29.07 và S29.08 trong kế hoạch ban đầu đã thuộc về màn chỗ đứng chụp (be#77, spec 12-01), nên dùng S29.12 và S29.13 ở mọi nơi (spec, mock, `screen_codes.dart`, bảng mã). |

## 3. Quyền riêng tư

- Vị trí một check-in là vị trí **của điểm chụp** (một địa danh công khai), không bao giờ là toạ độ của người dùng. Server không lưu toạ độ thô của người dùng cho tính năng này.
- Ảnh nằm ngoài mọi điểm chụp thì không thành check-in. Người dùng cũng không thể "gắn" một điểm bằng tay chỗ nào ngoài bán kính của điểm (quy tắc S10.01-spot giữ nguyên).
- Dòng thời gian **riêng tư theo mặc định**. Công khai là một công tắc duy nhất cho cả dòng thời gian, bật và tắt được bất kỳ lúc nào.
- Người khác chỉ thấy dòng thời gian công khai; điểm đã bị ẩn (`spots.hidden`) không hiện cho người xem khác, vẫn hiện cho chủ dòng thời gian.
- Điểm đã lưu trữ (archived) vẫn hiện trong dòng thời gian nhưng không có trong bản đồ mật độ; điểm bị ẩn bị bỏ khỏi dòng thời gian của người khác và khỏi bản đồ mật độ, chủ dòng thời gian vẫn thấy hết.
- Bản đồ mật độ chỉ chứa số đếm theo điểm và theo ô: không có danh tính, không có thời điểm chi tiết. Một ô hoặc điểm chỉ có một check-in vẫn hiện như số 1; không suy ra được ai.
- Xoá tài khoản (hoặc đang chờ xoá): bước purge xoá check-in của người đó; job backfill và reconcile **không bao giờ tạo lại** check-in cho tài khoản đã xoá hay đang chờ xoá. `checkins.user_id ... on delete cascade`, và bộ đếm được dựng lại nên số đếm giảm theo.

## 4. Dữ liệu và API

### 4.1 Bảng (khớp migration của backend; DDL ở `data-model/relational-schema.md` §2.3)

- `checkins(id, user_id → users on delete cascade, spot_id → spots, source in ('post','handover'), source_id, taken_at, created_at, unique(source, source_id))`.
- `checkin_spot_days(spot_id, day date, n int ≥ 0, pk (spot_id, day))`: số check-in của một điểm trong một ngày (ngày theo `Asia/Ho_Chi_Minh`).
- `checkin_settings(user_id pk → users on delete cascade, timeline_public bool default false, updated_at)`.
- Chỉ mục: `ix_checkins_user (user_id, taken_at desc, id desc)` cho phân trang dòng thời gian, `ix_checkins_spot (spot_id, taken_at desc)`.
- Job: `content.backfillHandoverCheckins` (`10 4 * * *`) tạo check-in cho bàn giao đã duyệt mà chưa có dòng; `content.reconcileCheckins` (`30 4 * * *`) đếm lại `checkin_spot_days` từ `checkins`.
- `content.reconcileCheckins` còn **tạo** check-in cho bài được gắn điểm sau khi đăng (ví dụ staff duyệt ứng viên điểm rồi nối bài cũ) và cho bài có điểm có trước khi tính năng ra đời; **xoá hoặc chuyển** check-in của bài đã xoá hoặc đổi điểm; rồi dựng lại bộ đếm cho 400 ngày gần nhất.

### 4.2 Điểm cuối (hợp đồng đã xây)

| Điểm cuối | Ý nghĩa |
|-----------|---------|
| `GET /v1/checkins/density?bbox=w,s,e,n&zoom=0..22&days=1..365&inSeason=bool` | Mật độ trong khung nhìn. `days` mặc định 90. Cần đăng nhập (không có token → 401 `unauthenticated`). `zoom` nhận số thập phân 0..22, server làm tròn xuống. |
| `GET /v1/me/checkins?after&limit&group=month` | Dòng thời gian của tôi, mới nhất trước, phân trang bằng con trỏ `after`. |
| `GET /v1/users/{uid}/checkins` | Dòng thời gian của người khác. `not_found` nếu họ chưa công khai; điểm bị ẩn bị bỏ khỏi kết quả. |
| `GET /v1/me/checkin-settings`, `PUT /v1/me/checkin-settings` | `{ timelinePublic }`. |

Trả lời mật độ:

```json
{
  "precision": 5,
  "items": [{ "cell": "w7uz4", "lat": 11.94, "lng": 108.44, "count": 37 }],
  "spots": [{ "spotId": "…", "name": "Đồi chè Cầu Đất", "lat": 11.86, "lng": 108.57, "count": 12, "coverUrl": "https://…" }]
}
```

- `precision` là 5, 6 hoặc 7, hoặc `null` khi zoom ≥ 15. `items`: tối đa 500 ô, nhiều nhất trước; ở zoom ≥ 15 thì rỗng và `spots` có mặt (tối đa 100 điểm).
- Mục dòng thời gian: `{ id, spotId, spotName, city, takenAt, inSeason, source, post?: { id, imageUrl }, month: 'yyyy-MM' }`. `post` vắng với check-in từ bàn giao. `month` tính theo `Asia/Ho_Chi_Minh`, app dùng nó để nhóm tháng và không tự đổi múi giờ.
- Mọi điểm cuối check-in (cả mật độ) cần người dùng đã đăng nhập. Lỗi: `invalid_argument` (400: bbox hỏng, `zoom`, `days` hay `limit` ngoài khoảng), `unauthenticated` (401), `not_found` (404: dòng thời gian riêng tư hoặc người dùng không có).
- Dòng thời gian: `limit` mặc định 20, tối đa 100 (quá thì `invalid_argument`); con trỏ `after`; trả `{ items, next }`.

### 4.3 Phía app

- Trọng số nhiệt `log(1 + n)` tính ở máy, chuẩn hoá theo số lớn nhất trong lần trả hiện tại; không cần server tính màu.
- Gọi lại API khi bản đồ dừng di chuyển (debounce 400 ms), huỷ lần gọi cũ; đổi chip khoảng thời gian hoặc "Đúng mùa" thì gọi lại. Một khung nhìn một lần gọi.
- Chia sẻ `MapEngine` (`maplibre_gl`) với S29.07; lớp nhiệt là `HeatmapLayer` có sẵn của `maplibre_gl` (dự phòng: `Heatmap` của `google_maps_flutter` ≥ 2.8, như spec 10-08 §11).

## 5. Màn hình

Mock là nguồn cho bố cục và chữ; mục này là nguồn cho hành vi. Chuỗi dùng khoá `s2912_*` và `s2913_*`.

### S29.12 · Dòng thời gian của tôi

- **Thông tin**: `/me/checkins` (xem người khác: `/users/:uid/checkins`) · khách · thợ ảnh · studio · spec 12-12 check-in · Chưa có.
- **Mục đích**: nhìn lại những nơi mình đã chụp theo thời gian.
- **Điểm vào → ra**: hồ sơ cá nhân S09.01 (dòng "Dòng thời gian chụp") và hồ sơ người khác S03.01 (chỉ hiện khi họ công khai) → màn này; **hai lối vào này làm ở Task 8 (be#64)**; chạm một mục → S29.02 (trang điểm); chạm ảnh → S02.02 (chi tiết bài).
- **Bố cục** (khung `S29.12`): thanh trên Back · "Dòng thời gian"; dải chọn "Danh sách | Bản đồ"; thẻ công tắc quyền xem (chỉ ở bản của tôi); tiêu đề năm, tiêu đề tháng kèm đếm; mỗi mục: ảnh thu nhỏ vuông, tên điểm, "{ngày} · {thành phố}", nhãn "Đúng mùa" (biểu tượng `eco`) khi `inSeason`.
- **Nhóm**: theo `month` (`yyyy-MM`) của server; năm là phần đầu của `month`. Mới nhất trước, trong tháng cũng mới nhất trước. Phân trang 20 mục bằng `after` (trả `{ items, next }`), tải thêm khi cuộn gần cuối.
- **Mục từ bàn giao** (không có `post`, và không có ảnh): ô thu nhỏ là biểu tượng `photo_camera` trên nền `field`, dòng phụ "Buổi chụp có thợ" (khung `S29.12` có một hàng như vậy).
- **Công tắc quyền xem** (R5): nhãn "Cho người khác xem dòng thời gian"; chú thích khi tắt "Chỉ mình bạn xem. Các điểm bạn chụp vẫn được tính ẩn danh vào bản đồ mật độ."; khi bật "Người khác xem được các điểm và ngày bạn đã chụp." Khung `S29.12-on` cho trạng thái bật. Đổi là gọi `PUT /v1/me/checkin-settings` ngay (lạc quan), lỗi thì đưa công tắc về và SnackBar "Chưa lưu được. Thử lại sau."
- **Dạng bản đồ** (khung `S29.12-map`): mỗi điểm đã ghé là một ghim đánh số theo lần ghé đầu, nối bằng đường nét đứt theo thứ tự thời gian (cũ → mới); điểm ghé nhiều lần là một ghim có số lần. Sheet thu gọn liệt kê theo thứ tự thời gian như danh sách. Bản đồ lấy tối đa 200 mục gần nhất (2 trang 100); nếu còn nữa thì dòng "Hiện 200 lần chụp gần nhất".
- **Trạng thái**: đang tải → skeleton hàng; **trống** (khung `S29.12-empty`) → `EmptyState` "Bạn chưa có điểm chụp nào. Đăng bài gắn điểm để bắt đầu." với nút "Đăng bài" → S10.01 (thợ ảnh và studio); **khách hàng** (check-in chỉ đến từ bàn giao) thấy "Mỗi buổi chụp đã nhận ảnh sẽ hiện ở đây." với nút "Tìm thợ ảnh" → tab Hành động (S11); lỗi mạng → thẻ lỗi có "Thử lại"; xem người khác mà `not_found` → "Dòng thời gian này không công khai." (không nói là họ không tồn tại hay đã tắt).
- **Chuỗi**: `s2912_title` "Dòng thời gian", `s2912_list` "Danh sách", `s2912_map` "Bản đồ", `s2912_visibility` "Cho người khác xem dòng thời gian", `s2912_visibilityOff` "Chỉ mình bạn xem. Các điểm bạn chụp vẫn được tính ẩn danh vào bản đồ mật độ.", `s2912_visibilityOn` "Người khác xem được các điểm và ngày bạn đã chụp.", `s2912_inSeason` "Đúng mùa", `s2912_handover` "Buổi chụp có thợ", `s2912_monthCount` "{n} lần", `s2912_empty` "Bạn chưa có điểm chụp nào. Đăng bài gắn điểm để bắt đầu.", `s2912_emptyCta` "Đăng bài", `s2912_private` "Dòng thời gian này không công khai.", `s2912_mapCap` "Hiện {n} lần chụp gần nhất", `s2912_saveFailed` "Chưa lưu được. Thử lại sau.", `s2912_emptyCustomer` "Mỗi buổi chụp đã nhận ảnh sẽ hiện ở đây.", `s2912_findPhotographer` "Tìm thợ ảnh", `s2912_entry` "Dòng thời gian chụp" (dòng ở S09.01, tiêu đề mục ở S03.01), `s2912_entryLatest` "Gần nhất: {spot} · {date}" (dòng phụ của mục ở S03.01), `s2912_emptyOther` "Chưa có điểm chụp nào." (dòng thời gian công khai nhưng trống của người khác), `s2912_error` "Không tải được dòng thời gian" (thẻ lỗi), `s2912_dateCity` "{date} · {city}", `s2912_mapSummary` "{n} lần chụp · {spots} điểm", `s2912_visits` "{n} lần · gần nhất {date}", `s2912_pinCount` "×{n}", `s2912_mapLabel` "Bản đồ các điểm đã chụp, nối theo thứ tự thời gian" (nhãn trình đọc màn hình), `s2912_pinLabel` "{order}. {spot}, {n} lần" (nhãn trình đọc màn hình của ghim). Tiêu đề tháng dùng lại "Tháng {m}"; khi còn trang sau, tháng cũ nhất chưa tải hết nên không hiện số lần.
- **Phân tích**: `checkin_timeline_view{view: list|map, own}`, `checkin_visibility_set{public}`.
- **Chấp nhận**: chuỗi trống đúng từng ký tự; mục `inSeason = false` không có nhãn và không có tên bốn mùa; bật công tắc rồi thoát màn, mở lại vẫn bật; người khác mở dòng thời gian riêng tư chỉ thấy thông báo không công khai; nhãn và công tắc đọc được bằng trình đọc màn hình ("Cho người khác xem dòng thời gian, đang tắt"); danh sách không dựa chỉ vào màu để báo "Đúng mùa" (có chữ).

### S29.13 · Bản đồ mật độ trên S29.01

- **Thông tin**: `/spots?view=map` (cùng màn S29.01) · khách · thợ ảnh · studio · spec 12-12 check-in · Chưa có.
- **Mục đích**: thấy ngay nơi nào đang được chụp nhiều.
- **Bố cục** (khung `S29.13`): thanh trên S29.01 có thêm dải "Danh sách | Bản đồ" (mặc định Danh sách, giữ chip lọc cũ ở dạng danh sách). Dạng bản đồ: toàn màn hình bản đồ; hàng chip "30 ngày | 90 ngày | 1 năm" (mặc định 90 ngày) và "Đúng mùa" (bật tắt); chú giải màu "Ít → Nhiều"; nút "Vị trí của tôi" như S29.07.
- **Màu nhiệt** (60-30-10): bản đồ và bề mặt là 60 (nền), chip và thẻ là 30, **màu nhấn là 10 và chỉ dùng cho nhiệt**: dải màu đi từ trong suốt (không có check-in) đến token `accent` là màu **đậm nhất** (ô nhiều nhất trong lần trả hiện tại). Các nấc giữa là chính token `accent` với độ trong suốt tăng dần (0, 0.25, 0.55, 1.0) theo `log(1 + n)` chuẩn hoá. Không dùng thêm màu nào khác cho nhiệt, nên cùng chạy được ở chủ đề sáng (xanh rêu đậm) và tối (xanh ngọc).
- **Zoom**: ≤ 14 chỉ có lớp nhiệt (R4: ô độ chính xác 5, 6 hoặc 7 theo zoom, tối đa 500 ô). Từ **zoom ≥ 15** lớp nhiệt mờ dần và hiện **ghim điểm có ảnh** (khung `S29.13-pins`): vòng tròn ảnh bìa 36 dp viền trắng, góc dưới phải có số check-in; tối đa 100 ghim; chạm ghim → sheet nhỏ (tên điểm, "{n} lần chụp trong {khoảng}", nút "Xem điểm") → S29.02. Ghim chồng nhau thì phóng to dần, không gom cụm.
- **Trạng thái**: đang tải → giữ lớp nhiệt cũ mờ đi, thanh tiến trình mỏng ở trên; không có check-in nào trong khung nhìn → thẻ nhỏ "Chưa có ai chụp ở khu vực này trong khoảng thời gian đã chọn"; lỗi → thẻ "Không tải được bản đồ mật độ" có "Thử lại", bản đồ nền vẫn dùng được; mất tile (OpenFreeMap lỗi hoặc không truy cập được) → chỉ có số đếm và danh sách, không vỡ màn.
- **Tương tác**: kéo hoặc zoom → gọi lại sau khi dừng 400 ms; đổi chip → gọi lại; chuyển sang "Danh sách" giữ nguyên bộ lọc.
- **Chuỗi**: `s2913_list` "Danh sách", `s2913_map` "Bản đồ", `s2913_days30` "30 ngày", `s2913_days90` "90 ngày", `s2913_days365` "1 năm", `s2913_inSeason` "Đúng mùa", `s2913_legendLow` "Ít", `s2913_legendHigh` "Nhiều", `s2913_spotCount` "{n} lần chụp trong {range}", `s2913_openSpot` "Xem điểm", `s2913_none` "Chưa có ai chụp ở khu vực này trong khoảng thời gian đã chọn", `s2913_error` "Không tải được bản đồ mật độ", `s2913_attr` "© OpenFreeMap © OpenMapTiles © OpenStreetMap".
- **Phân tích**: `checkin_density_view{zoomBucket, days, inSeason}`, `checkin_density_spot_open{spotId}`.
- **Chấp nhận**: không hiện tên hay ảnh người dùng ở bất kỳ mức zoom nào (ảnh ở ghim là ảnh bìa của điểm); màu đậm nhất đúng bằng token `accent` ở cả hai chủ đề; chú giải có chữ "Ít" và "Nhiều", không chỉ dựa vào màu; ở zoom 14 → 15 không gọi hai lần; mỗi lần gọi có `bbox` bằng khung nhìn hiện tại.

### Mã màn hình

Thêm vào bảng mã của spec chính (`2026-10-01-remaining-screens.md`, §2), `app_flutter/lib/core/screen_codes.dart` (`ScreenCodes.checkinTimeline = 'S29.12'`, `ScreenCodes.checkinDensity = 'S29.13'`) và mock; mô tả tóm tắt ở `screens/spots.md`.

## 6. Chi phí bản đồ

Đơn giá có sẵn trong repo: [`2026-10-07-google-cloud-costs.md`](2026-10-07-google-cloud-costs.md) §9 (Google Maps: 10.000 lượt miễn phí mỗi tháng mỗi SKU, sau đó Dynamic Maps $7.00 mỗi 1.000 lượt). Chi tiết ước lượng và so sánh ở mục "Bản đồ mật độ check-in (be#64)" của tài liệu đó. Tóm tắt:

- Nhà cung cấp tile: spec Chụp ngay chọn Goong với `maplibre_gl` cho S13.05 (`2026-10-01-instant-booking-design.md`, bảng công nghệ); S29.07 (spec 12-01) vẽ trên OpenFreeMap. **Chủ dự án chốt ngày 2026-12-12: S29.12–S29.13 dùng `maplibre_gl` với tile vector OpenFreeMap như S29.07** (không khoá API, $0, không thêm hợp đồng tile), thay cho Goong trong brief be#64. Không có cam kết dịch vụ, nên app bật cache tile của `maplibre_gl` và vẫn dùng được (số đếm, danh sách) khi tile lỗi. Ghi nguồn bắt buộc theo chuỗi `s2913_attr`.
- Ước lượng: khoảng 4 lượt tải bản đồ mỗi người dùng đang hoạt động mỗi tháng cho tính năng này (3 cho bản đồ mật độ, 1 cho dòng thời gian dạng bản đồ), mỗi lượt khoảng 15–25 yêu cầu tile khi chưa có cache.
- **Giá Goong không có trong repo**; không đoán giá. Với Google Maps theo đơn giá của tài liệu chi phí: 1.000 MAU (4.000 lượt) nằm trong 10.000 lượt miễn phí, 10.000 MAU (40.000 lượt) khoảng $210 mỗi tháng. Khi biết giá Goong thì so với ngưỡng $7 mỗi 1.000 lượt.

## 7. Ngoài phạm vi và câu hỏi mở

- Chưa làm: thông báo "điểm bạn từng chụp đang vào mùa", huy hiệu theo số điểm đã ghé, chia sẻ dòng thời gian ra ngoài app, xuất dữ liệu.
- Câu hỏi đã chốt: (1) nguồn tile cho S29.12–S29.13 là OpenFreeMap (chủ dự án, 2026-12-12).
