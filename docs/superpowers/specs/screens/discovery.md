# Khám phá và hồ sơ nhiếp ảnh gia

Màn: S02.01, S02.02, S03.01, S02.06, S02.03, S02.04, S02.05. Quy ước chung ở [README.md](README.md). Widget ở [../components/shared-components.md](../components/shared-components.md).

---

## S02.01 · Trang chủ

- **Thông tin**: `/home` · cả hai vai trò · sub‑project 3 · Chưa có (hiện là `EmptyState` trong `HomeTab`).
- **Mục đích**: cho thấy ảnh đẹp theo gu và vị trí, dẫn tới nhiếp ảnh gia còn lịch.
- **Điểm vào → ra**: tab Trang chủ. Chạm ảnh → S02.02; chạm tên/avatar → S03.01; "Xem tất cả" ở "Rảnh tuần này" → S02.06; biểu tượng chuông → danh sách thông báo; biểu tượng chat → danh sách hội thoại (qua S05.02 → S07.01).
- **Bố cục**: tiêu đề "Chào {tên}" + "Hôm nay chụp gì?" (Fraunces), chuông và chat (có chấm khi có chưa đọc); hàng chip danh mục (`FilterChip` kiểu ngữ cảnh: Dành cho bạn, Chân dung, Cưới, Gia đình, Kỷ yếu); một `PhotoCard` lớn 4:5; section "Rảnh tuần này" (hàng ngang `PhotoCard` 3:4 rộng 120); section "Buổi chụp thật" (lưới 2 cột ảnh khách chia sẻ). Chip lý do `ReasonChips` tối đa 2 trên thẻ lớn.
- **Dữ liệu**: `homeFeedProvider(category)` gọi `RecommendationRepository.recommendPosts` cho thứ tự "Dành cho bạn" (đến khi có, dùng `posts` theo `createdAt` và `nextFreeDate`); "Rảnh tuần này" từ `photographers` có `stats.nextFreeDate` trong 7 ngày (tính hướng sự kiện + rollover 00:10 hằng ngày, #132); "Buổi chụp thật" từ `posts (kind=real_shoot)`. Phân trang 20/lần, làm mới bằng kéo xuống.
- **Trạng thái**: loading skeleton thẻ lớn + hàng ngang; empty "Chưa có ảnh nào quanh bạn" + nút "Khám phá nhiếp ảnh gia" (→ S02.03); lỗi `ErrorState`; offline đọc cache; chưa có vị trí vẫn hiển thị theo thành phố trong hồ sơ.
- **Tương tác**: đổi chip lọc nạp lại feed, giữ vị trí cuộn của từng chip; lưu ảnh (biểu tượng dấu trang) lạc quan, hoàn tác khi lỗi; cuộn cuối tải trang kế.
- **Chuỗi**: `s01_greeting` "Chào {name}", `s01_title` "Hôm nay chụp gì?", `s01_freeThisWeek` "Rảnh tuần này", `s01_realShoots` "Buổi chụp thật", `s01_fromCustomers` "Từ khách hàng", `s01_pillFree` "Rảnh {day} này".
- **Phân tích**: `home_chip_select{category}`, `post_open{postId, rank, source:"home"}`, `photographer_open{source:"home"}`, `post_save{postId}`.
- **Chấp nhận**: pill "Rảnh T7 này" chỉ hiện khi `nextFreeDate` đúng; 2 cột ≥ 600dp; kéo xuống làm mới; chip lọc không mất vị trí cuộn của chip khác.

---

## S02.02 · Chi tiết ảnh

- **Thông tin**: `/p/:postId` · cả hai · sub‑project 3 · Chưa có.
- **Mục đích**: từ một tấm ảnh tới đúng gói dịch vụ và quyết định đặt.
- **Điểm vào → ra**: S02.01, S03.01, S02.03, S02.04, link `/p/{postId}`. "Xem hồ sơ" → S03.01; "Đặt gói này" → S04.01 (đã chọn gói; qua S04.05 nếu thiếu số điện thoại); chia sẻ → trình chia sẻ hệ thống với link; nút `…` → báo cáo bài.
- **Bố cục**: ảnh toàn chiều rộng 3:4 (vuốt khi có nhiều ảnh, chấm trang, chạm đôi để thích); hàng tác giả (avatar, tên + `VerifiedMark`, thể loại · quận · % cà chua, "Theo dõi"); mô tả; hàng thích/lưu/địa điểm/chia sẻ kèm số; thẻ gói (tên, mô tả ngắn, giá); "Thêm của {tên}" lưới 3 ảnh; thanh dưới cố định "Xem hồ sơ" + "Đặt gói này".
- **Dữ liệu**: `postDetailProvider(postId)`, `serviceProvider(serviceId)`; số thích/lưu từ `posts`; trạng thái thích/lưu của người xem từ `likes`, `saves`. Bài `real_shoot` đọc thêm `bookingId` để hiện "Chụp bởi {tên} · gói {gói}".
- **Trạng thái**: loading ảnh dùng blurhash; bài bị gỡ → màn "Bài đăng không còn" + nút về S02.01; gói đã ngừng (`active:false`) → thẻ gói mờ, nút đặt thành "Xem các gói khác" (→ S03.01 tab Gói); lỗi/offline theo quy ước.
- **Tương tác**: thích/lưu lạc quan; theo dõi đổi nhãn "Đang theo dõi"; "Đặt gói này" chuyển vào luồng đặt có `serviceId`, bỏ bước chọn gói.
- **Chuỗi**: `s02_book` "Đặt gói này", `s02_viewProfile` "Xem hồ sơ", `s02_follow` "Theo dõi", `s02_following` "Đang theo dõi", `s02_realShootBy` "Chụp bởi {name} · gói {service}", `s02_removed` "Bài đăng không còn".
- **Phân tích**: `post_like`, `post_save`, `post_share`, `book_start{source:"post", serviceId}`.
- **Chấp nhận**: link `/p/{id}` mở được sau đăng nhập, giữ `from`; thích/lưu hoàn tác khi lỗi; nút đặt luôn tới đúng gói của bài.

---

## S03.01 · Hồ sơ nhiếp ảnh gia

> **Đổi 2026-10-05**: biến thể NAG (hàng giải thưởng, ô "giải thưởng"), dấu và nhãn loại nhà cung cấp, tab Portfolio có nút gạt Album / Dòng thời gian, "Mời báo giá" trong menu "…". Xem [portfolio-awards.md](portfolio-awards.md#s0301--hồ-sơ-biến-thể-nag-và-tab-portfolio) và [jobs.md](jobs.md). Phần mâu thuẫn bên dưới theo bản mới.

- **Thông tin**: `/u/:uid` · cả hai · sub‑project 2 · Chưa có.
- **Mục đích**: trả lời "người này chụp kiểu gì, đáng tin không, bao nhiêu, đặt thế nào".
- **Điểm vào → ra**: S02.01, S02.02, S02.06, S02.03, tìm kiếm, link `/u/{uid}`. "Đặt lịch" → S04.01 (qua S04.05 nếu thiếu số); nút "Nhắn tin hỏi trước" → S07.01 (chat `inquiry`); huy hiệu "Tất cả" → S03.02; "Chỉnh sửa" (chủ hồ sơ) → S08.01/S08.02/S09.03.
- **Bố cục**: ảnh bìa 4:3 với nút Back/chia sẻ phủ; hàng avatar lớn đè lên bìa, tên (Fraunces) + `VerifiedMark`, thể loại · quận, "Theo dõi"; hàng thống kê 4 ô (% cà chua, buổi chụp, phản hồi, kinh nghiệm) dùng `StatTile`; ô đầu luôn có: từ 5 đánh giá hiện "97%" kèm biểu tượng cà chua và "{count} đánh giá", dưới 5 hiện "Mới" và "{count} đánh giá" (mock `#S03.01-new`); bio; **hàng huy hiệu** (`BadgeChip` tối đa 3 + "Tất cả"); `SegmentedTabs` Portfolio / Gói / Lịch / Đánh giá; thanh dưới nút chat "Nhắn tin hỏi trước" + "Đặt lịch · từ {giá}" (chưa có gọi/Zalo/WhatsApp, các kênh đó chỉ mở sau khi đã đặt).
- **Dữ liệu**: `photographerProfileProvider(uid)` gộp `photographers/{uid}`, `services`, `stats`, huy hiệu; tab Portfolio từ `posts (photographerId)` masonry 2 cột; tab Gói từ `services (active)`; tab Lịch dùng `AvailabilityCalendar` chỉ đọc trên `availability/{uid}/days`; tab Đánh giá từ `reviews (photographerId, createdAt giảm dần)` phân trang (cả bản `photographer` lẫn bản `studio` sau này, vì `photographerId = subjectId`): đầu tab là "% cà chua" lớn với `TomatoRatioBar` và dòng "{tomato} cà chua · {brick} gạch · {count} đánh giá" (dưới 5 đánh giá: "Mới · {count} đánh giá"), mỗi review có `VerdictBadge`, chip lý do nếu là gạch, dòng "{ngày} · {tên gói}" từ `bookingDay`/`serviceName`, nội dung và ảnh. Mục "Thợ ảnh tương tự" ở cuối tab Portfolio lấy từ `RecommendationRepository.similar`.
- **Trạng thái**: chưa có portfolio → empty "Chưa có ảnh nào"; chưa có đánh giá → `profileNoReviewsTitle` "Chưa có đánh giá"; chưa có gói → nút Đặt lịch vô hiệu kèm "Nhiếp ảnh gia chưa đăng gói"; hồ sơ chưa hoàn tất không hiển thị công khai; chủ hồ sơ xem thấy nút chỉnh sửa và độ khớp hồ sơ.
- **Tương tác**: chạm ảnh → S02.02; tab giữ trạng thái khi cuộn; chia sẻ link `/u/{uid}`; ngày "Chờ" xem được không chọn được.
- **Chuỗi**: `s03_book` "Đặt lịch · từ {price}", `s03_tabPortfolio` "Portfolio", `s03_tabServices` "Gói", `s03_tabCalendar` "Lịch", `s03_tabReviews` "Đánh giá", `s03_similar` "Thợ ảnh tương tự", `s03_noServices` "Nhiếp ảnh gia chưa đăng gói".
- **Chuỗi (đánh giá cà chua/gạch, #130; khoá thật trong `app_vi.arb`)**: `profileTabReviews` "Đánh giá", `profileStatReviews` "{count} đánh giá", `profileStatNew` "Mới", `photographerReviewsNew` "Mới · {count} đánh giá", `reviewsRatioCounts` "{tomato} cà chua · {brick} gạch · {count} đánh giá", `reviewsRatioSemantics` "{tomato} cà chua, {brick} gạch", `verdictBadgeTomato` "Cà chua, {n} trên 10", `verdictBadgeBrick` "Gạch, {n} trên 10", `profileNoReviewsTitle` "Chưa có đánh giá", `profileNoReviewsBody` "Đánh giá hiện ở đây sau những buổi chụp đầu tiên.", `reviewsMore` "Xem thêm". Tên khoá `profileStatNew`/`photographerReviewsNew` khác `tomatoNew`/`tomatoNewReviews` của hợp đồng plan #130 (làm theo thói quen đặt tên của màn hồ sơ).
- **Phân tích**: `photographer_open{source}`, `inquiry_open{source:"S03.01"}`, `book_start{source:"profile"}`, `profile_tab{tab}`.
- **Thợ chưa nhận đơn (S03.01-new, #133)**: khi `acceptingOrders` là false (thợ chưa xác minh hoặc hồ sơ chưa hoàn tất; app dùng `verified && onboardingComplete` nếu thiếu trường), khách thấy `OrdersClosedTag` (viên thuốc viền nét đứt, biểu tượng khoá) "Chưa nhận đơn" dưới tên, không có tích xanh; giữa hàng thống kê và các tab có ghi chú (biểu tượng thông tin, chữ phụ nhạt) "{name} chưa mở nhận đơn nên chưa đặt lịch hay xin báo giá được. Bạn vẫn nhắn hỏi được."; thanh dưới giữ nút "Nhắn tin hỏi trước" và đổi nút Đặt lịch thành nút viền vô hiệu "Chưa nhận đặt lịch" (không có nút gradient); tab Gói không chạm để đặt được. Cùng nút vô hiệu đó thay nút đặt ở S02.02 và S24.01; S02.06 không liệt kê thợ này (bài đăng vẫn hiện trên feed). Chủ hồ sơ không thấy nhãn, ghi chú hay khoá. Server vẫn chặn: `createBookingDraft` trả `not_accepting_orders` (hiện "Nhiếp ảnh gia này chưa nhận đặt lịch."). Mời báo giá, Chụp ngay và `assignBooking` dùng cùng cổng `ProviderOrderGate` khi được làm (#139, #140, #136).
- **Chuỗi (chưa nhận đơn)**: `profileOrdersClosedTag` "Chưa nhận đơn", `profileOrdersClosedNote` "{name} chưa mở nhận đơn nên chưa đặt lịch hay xin báo giá được. Bạn vẫn nhắn hỏi được.", `profileOrdersClosedButton` "Chưa nhận đặt lịch", `bookNotAcceptingOrders` "Nhiếp ảnh gia này chưa nhận đặt lịch."
- **Chấp nhận**: không lộ số điện thoại; tích xanh chỉ khi `verified`; thanh dưới không che nội dung cuối; thống kê thiếu dữ liệu hiện "—".

---

## S02.06 · Tìm thợ ảnh

> **Đổi 2026-10-05**: `PhotographerCard` có dấu và nhãn loại nhà cung cấp ([portfolio-awards.md](portfolio-awards.md)); không có kết quả thì hiện "Không tìm thấy? Đăng việc để thợ ảnh báo giá" → S15.01 ([jobs.md](jobs.md)).

- **Thông tin**: `/action` (khách) · khách · sub‑project 3 · Chưa có (hiện là empty trong `ActionTab`).
- **Mục đích**: so sánh nhiếp ảnh gia theo khu vực, ngày, dịch vụ, giá, % cà chua.
- **Điểm vào → ra**: tab giữa (khách), S02.03. Thẻ → S03.01; "Đặt T7" → S04.02 (ngày và dịch vụ sẵn; qua S04.05 nếu thiếu số); biểu tượng ghim → S02.05.
- **Bố cục**: tiêu đề + biểu tượng ghim; hàng chip lọc đã điền (`FilterChip` kiểu bộ lọc: khu vực·bán kính, ngày, dịch vụ, giá, 🍅 %); dòng đếm "12 nhiếp ảnh gia rảnh thứ 7"; sắp xếp mặc định **Phù hợp nhất** (chip đổi: Gần tôi, Giá, Đánh giá); danh sách `PhotographerCard` (ảnh hero 16:9, pill rảnh, hàng avatar/tên/meta/giá từ, nút Hồ sơ + Đặt) kèm `ReasonChips`.
- **Dữ liệu**: `searchPhotographersProvider(filters)` gọi `RecommendationRepository.recommendPhotographers` với `specialty`, `date`, `geohash6`, `budgetMax` từ pool thợ ảnh nhận đơn (`acceptingOrders == true`, cached 10 phút, #132); sắp xếp khác "Phù hợp nhất" xử lý ở dịch vụ truy vấn thường. Phân trang bằng `cursor`. Khu vực mặc định từ vị trí đã cho phép hoặc khu vực đã chọn ở S02.05.
- **Xếp hạng "Phù hợp nhất" trên máy (`LocalRecommender`, #430)**: điểm = 0,45 × chất lượng (`smoothedScore` + số buổi) + 0,25 × gần + 0,15 × rảnh + 0,15 × tốc độ phản hồi. Tốc độ phản hồi `responsiveness(p)` là trung bình các số máy chủ có: `acceptanceRatePct / 100` và `1 − min(responseMinutes, 240) / 240`; không có số nào thì 0,5 (trung tính). Chip lý do "Phản hồi nhanh" cần `responseMinutes ≤ 60` và, khi biết, `acceptanceRatePct ≥ 70`. Thẻ có `responseMinutes` thì dòng meta thêm "Phản hồi ~{minutes} phút" (`photographerResponds`) sau số buổi.
- **Trạng thái**: loading skeleton thẻ; không kết quả → "Chưa có ai khớp bộ lọc" + "Xoá bộ lọc" + gợi ý nới bán kính; dịch vụ gợi ý lỗi → tự dùng `LocalRecommender` và hiện dải nhỏ `findFallbackNote` "Đang xếp theo điểm cà chua và khoảng cách"; offline đọc kết quả cuối.
- **Tương tác**: chạm chip mở sheet chọn giá trị (khu vực, ngày dùng `AvailabilityCalendar`, dịch vụ, khoảng giá, % cà chua 80/90/95); chip 🍅 là biểu tượng cà chua + `findTomatoMin` "{pct}%+", sheet tiêu đề `findTomatoTitle` "Tỷ lệ hài lòng", thợ dưới 5 đánh giá không qua bộ lọc đã đặt (`FindFilters.minTomatoPct`); sắp xếp "Đánh giá" dùng `smoothedScore`; thay đổi lọc nạp lại và giữ lựa chọn khi quay về; thẻ có ngày kín bị loại khi đã chọn ngày.
- **Chuỗi**: `s04_title` "Tìm thợ ảnh", `s04_count` "{n} nhiếp ảnh gia rảnh {day}", `s04_sortBest` "Phù hợp nhất", `s04_sortNear` "Gần tôi", `s04_noResult` "Chưa có ai khớp bộ lọc", `s04_clear` "Xoá bộ lọc", `s04_bookDay` "Đặt {day}", `s04_fallbackNote` → khoá thật `findFallbackNote` "Đang xếp theo điểm cà chua và khoảng cách"; `reasonTopRated` "{pct}% cà chua từ {count} đánh giá" (chip lý do, chỉ chữ).
- **Mở khóa theo lô (#431; mock `#S02.06`)**: khi `ads.unlock` bật (`GET /v1/config`, tắt mặc định), danh sách chỉ hiện `freeCount` (5) thợ đầu; sau đó một `UnlockMoreTile` chiếm cả hàng (cả hai cột khi ≥ 600dp): "Xem thêm {n} thợ", "Xem một quảng cáo ngắn để mở khóa", nút viền "Mở khóa" (không phải nút chính). Bấm → `showUnlockAd`: nhà tài trợ nội bộ trong sheet tĩnh ("Tiếp tục" bấm được ngay, ghi `completion`), không có thì quảng cáo có thưởng AdMob nếu cho phép, không có gì (no-fill, lỗi, mất mạng) thì mở miễn phí; mỗi lần mở thêm `batchSize` (5). Số đã hiện = `min(số đã tải, freeCount + unlocks × batchSize)`; ô hiện khi còn thợ đã tải bị ẩn hoặc còn `cursor`. Đổi bộ lọc, sắp xếp, khu vực hay tải lại thì `unlocks` về 0. Khi danh sách đang bị khóa (`hiện < đã tải`), cuộn tới cuối không gọi `loadMore()`; mở khóa vượt số đã tải thì tải trang tiếp (vẫn 20 một lần). Cổng chỉ là UX trên máy (cả pool ứng viên đã ở máy), không kiểm tra ở máy chủ.
- **Phân tích**: `search_filter_change{key}`, `search_sort{value}`, `reco_impression{requestId, rank}` (qua `recommendFeedback`), `photographer_open{source:"find", rank}`.
- **Chấp nhận**: nhiều chip lọc áp dụng đồng thời; số đếm khớp số thẻ; mỗi thẻ có lý do ≤ 2 chip; 2 cột ≥ 600dp; dự phòng hoạt động khi dịch vụ lỗi.

---

## S02.03 · Khám phá (chưa hỏi vị trí)

- **Thông tin**: `/explore` · cả hai · sub‑project 3 · Chưa có.
- **Mục đích**: bốn lối vào bằng hình (dịch vụ, địa điểm, phong cách, nhiếp ảnh gia) và sự kiện.
- **Điểm vào → ra**: tab Khám phá (có chấm số sự kiện mới, xoá khi mở). Ô tìm kiếm → màn kết quả; ô ảnh → danh sách đã lọc (S02.06 với bộ lọc); "Xem tất cả" sự kiện → S11.01; "Cho phép" → hộp thoại quyền vị trí.
- **Bố cục**: tiêu đề + chuông; ô tìm kiếm; `SegmentedTabs` Dịch vụ / Địa điểm / Phong cách / Thợ ảnh; lưới ô ảnh (21:9) có tên và số gói; `LocationPromptCard` "Sự kiện gần bạn" (Cho phép / Để sau); section "Sự kiện chụp ảnh" (hàng ngang `EventCard` nhỏ).
- **Dữ liệu**: `exploreCategoriesProvider(tab)` từ `taxonomy` kèm số gói; `upcomingEventsProvider`; trạng thái quyền từ `locationControllerProvider`; số chấm tab từ `tabBadgesProvider` (sự kiện mới từ lần mở gần nhất, `exploreSeenAt`).
- **Trạng thái**: trạng thái vị trí: `chưa hỏi` (thẻ) → `đã cho phép` (chuyển sang bố cục S02.04) → `từ chối/để sau` (thu thẻ thành chip "Chọn khu vực" → S02.05); không có sự kiện sắp tới → ẩn section; tìm kiếm không kết quả → empty có gợi ý; lỗi/offline theo quy ước.
- **Tương tác**: **chỉ** nút "Cho phép" gọi hộp thoại quyền, không hỏi lúc mở app; "Để sau" ghi nhớ 7 ngày rồi mới hiện lại thẻ; mở tab xoá chấm số và ghi `exploreSeenAt`.
- **Chuỗi**: `s13_title` "Khám phá", `s13_search` "Tìm dịch vụ, địa điểm, tên thợ ảnh" (`exploreSearchHint`), `s13_nearTitle` "Sự kiện gần bạn", `s13_nearBody` "Cho phép dùng vị trí để gợi ý sự kiện trong bán kính 25 km. Vị trí chỉ xử lý trên máy.", `s13_allow` "Cho phép", `s13_later` "Để sau", `s13_events` "Sự kiện chụp ảnh", `exploreCategoryPackages` "{count} gói".
- **Phân tích**: `explore_tab{tab}`, `location_prompt{action:"allow"|"later"}`, `location_result{status}`, `event_open{source:"explore"}`.
- **Chấp nhận**: không có hộp thoại quyền khi chưa bấm "Cho phép"; chấm số tab xoá khi mở; thẻ vị trí không hiện lại ngay sau "Để sau".

---

## S02.04 · Khám phá, đã bật vị trí

- **Thông tin**: `/explore` (cùng route S02.03) · cả hai · sub‑project 3 · Chưa có.
- **Mục đích**: gợi ý sự kiện quanh người dùng, sắp theo khoảng cách.
- **Điểm vào → ra**: S02.03 sau khi cho phép vị trí; hoặc khi đã có khu vực lưu. "Đổi" → S02.05; "Xem tất cả" → S11.01; thẻ → S11.02.
- **Bố cục**: dòng "Quanh {khu vực} · vị trí gần đúng" + "Đổi"; chip bán kính 10/25/50 km (mặc định 25), "Tuần này", "Cuối tuần", "Không thu phí"; section "Sự kiện gần bạn" với `EventCard` nổi bật rồi danh sách; các khối Khám phá còn lại cuộn bên dưới.
- **Dữ liệu**: `nearbyEventsProvider(area, radius, filters)`; lấy geohash 5 và 8 ô lân cận từ vị trí gần đúng, lọc và sắp theo khoảng cách ở client; khoảng cách làm tròn 0,1 km; làm mới vị trí nếu cũ hơn 30 phút (dùng bản cũ trong lúc chờ); quá 8 giây không có vị trí → khu vực đã lưu hoặc S02.05.
- **Trạng thái**: không có sự kiện trong bán kính → "Chưa có sự kiện gần bạn" + "Tăng bán kính" (+ NAG: "Tạo sự kiện"); dịch vụ vị trí tắt giữa chừng → chuyển trạng thái từ chối; offline đọc cache.
- **Tương tác**: đổi chip lọc nạp lại; "Đổi" mở S02.05; kéo xuống làm mới vị trí.
- **Chuỗi**: `s35_around` "Quanh {area} · vị trí gần đúng", `s35_change` "Đổi", `s35_radius` "{km} km", `s35_none` "Chưa có sự kiện gần bạn", `s35_widen` "Tăng bán kính".
- **Phân tích**: `events_nearby_load{radius, count}`, `event_open{source:"nearby", rank}`.
- **Chấp nhận**: toạ độ chính xác không rời máy (kiểm tra bằng test không gọi mạng với toạ độ); thứ tự đúng theo khoảng cách; khoảng cách khớp tính tay ±0,1 km.

---

## S02.05 · Chọn khu vực thủ công

- **Thông tin**: `/explore/area` (sheet) · cả hai · sub‑project 3 · Chưa có.
- **Mục đích**: dùng được "gần bạn" khi không bật vị trí.
- **Điểm vào → ra**: từ S02.03 ("Để sau"/chip "Chọn khu vực"), S02.04 ("Đổi"), S02.06 (biểu tượng ghim). Xong → trở lại màn gọi.
- **Bố cục**: `AppBottomSheet`: tiêu đề "Chọn khu vực của bạn", giải thích, danh sách radio quận/thành (từ `taxonomy/areas`), ô tìm kiếm khi > 8 mục, nút phụ "Mở Cài đặt để bật vị trí" (chỉ khi từ chối vĩnh viễn), nút chính "Dùng khu vực này".
- **Dữ liệu**: `areasProvider`; lưu `SharedPreferences` `area` (tên + geohash 5), không gửi server.
- **Trạng thái**: chưa chọn → nút chính vô hiệu; đã có khu vực → chọn sẵn; lỗi tải danh sách → dùng danh sách tích hợp sẵn.
- **Tương tác**: chọn xong đóng sheet và nạp lại màn gọi; "Mở Cài đặt" gọi `Geolocator.openAppSettings`; vuốt xuống đóng không đổi gì.
- **Chuỗi**: `s36_title` "Chọn khu vực của bạn", `s36_body` "Vị trí đang tắt. Chọn khu vực để xem sự kiện quanh đó, hoặc bật vị trí trong Cài đặt.", `s36_openSettings` "Mở Cài đặt để bật vị trí", `s36_use` "Dùng khu vực này".
- **Phân tích**: `area_select{areaId}`, `location_settings_open`.
- **Chấp nhận**: khu vực nhớ giữa các lần mở app; S02.06 và S11.01 dùng cùng khu vực; không yêu cầu quyền nào.

---

## S02.07 · Tìm kiếm

- **Thông tin**: `/explore/search` · cả hai · sub‑project 3 · Chưa có.
- **Mục đích**: Một ô tìm duy nhất cho dịch vụ, phong cách, địa điểm và thợ ảnh, mở từ S02.03.
- **Điểm vào → ra**: S02.03 (chạm ô tìm kiếm). Hàng dịch vụ/phong cách/địa điểm → `/action?specialty|style|area=…` (S02.06 có bộ lọc); hàng thợ ảnh → `/u/:uid` (S03.01); "Xem tất cả thợ ảnh" (ở trạng thái không kết quả) → `/action` (S02.06 không lọc); nút Quay lại (`arrow_back`) → đóng màn hình, trở về S02.03.
- **Bố cục**: Thanh trên cùng với nút `arrow_back` và ô `TextField` tìm kiếm (có nút `close` để xoá văn bản); nội dung cuộn gồm các nhóm: Dịch vụ (`Crow` với icon máy ảnh, tên, số gói, `chevron_right`), Phong cách, Địa điểm, Thợ ảnh (avatar, tên, dấu xác minh, quận, % cà chua hoặc "Mới"); không có thanh tab dưới (màn hình được push toàn màn hình).
- **Dữ liệu**: Lấy danh mục từ taxonomy / explore catalog, danh sách khu vực `AreaOption`, và pool bookable photographers từ `CachedPhotographerRepository`. Tìm kiếm cục bộ trong bộ nhớ bằng accent-folding (Decision 10).
- **Trạng thái**:
  - Chưa gõ: gợi ý "Gõ tên dịch vụ, khu vực hoặc tên thợ ảnh."
  - Có kết quả: danh sách phân nhóm (giới hạn 5 dịch vụ, 5 phong cách, 5 địa điểm, 10 thợ ảnh; thợ ảnh chỉ tìm khi truy vấn ≥ 2 ký tự sau khi gấp âm).
  - Không kết quả: màn hình rỗng ở giữa: tiêu đề "Không tìm thấy “{query}”", phụ đề "Thử từ ngắn hơn, hoặc gõ không dấu.", nút viền "Xem tất cả thợ ảnh".
  - Đang tải pool: `DotRingLoader` inline.
  - Mở khóa (#431): khi `ads.unlock` bật, nhóm Thợ ảnh (tối đa 10) chỉ hiện `freeCount` (5) hàng đầu, dưới đó một `UnlockMoreTile` "Xem thêm {n} thợ" (nút viền "Mở khóa"); một quảng cáo (`showUnlockAd`: nhà tài trợ nội bộ, rồi AdMob có thưởng, không có gì thì mở miễn phí) mở thêm `batchSize` (5) hàng; hết hàng ẩn thì ô biến mất. Số lần mở là trạng thái cục bộ của màn, về 0 khi truy vấn đổi. Tắt (mặc định) thì hiện đủ 10 như cũ.
- **Chuỗi**:
  - `exploreSearchHint`: "Tìm dịch vụ, địa điểm, tên thợ ảnh"
  - `exploreSearchClear`: "Xoá"
  - `exploreSearchServices`: "Dịch vụ"
  - `exploreSearchStyles`: "Phong cách"
  - `exploreSearchPlaces`: "Địa điểm"
  - `exploreSearchPhotographers`: "Thợ ảnh"
  - `exploreSearchPackagesCount`: "{count} gói"
  - `exploreSearchEmptyTitle`: "Không tìm thấy “{query}”"
  - `exploreSearchEmptyBody`: "Thử từ ngắn hơn, hoặc gõ không dấu."
  - `exploreSearchAllPhotographers`: "Xem tất cả thợ ảnh"
  - `exploreSearchPrompt`: "Gõ tên dịch vụ, khu vực hoặc tên thợ ảnh."
- **Chấp nhận**: Gõ không dấu ra có dấu (ví dụ "chan dung" ra "Chân dung"); không gọi mạng khi pool thợ đã có trong bộ nhớ đệm; "Xem tất cả thợ ảnh" mở S02.06 không lọc.

