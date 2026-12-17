# Dịch vụ đi kèm từ đối tác độc lập (be#61 · S04, S05, S06, S08, S15–S16)

Ngày: 2026-12-07 · Issue: [be#61](https://github.com/dart-photo/booking-be/issues/61) · Trạng thái: chủ dự án đã xác nhận 8 phán quyết R1–R8 và 4 câu hỏi (a)–(d) ngày 2026-12-07 (`plan-ready`) · Dựa trên:
- `2026-10-08-booking-addons-design.md` (§10 Phase 2: đối tác riêng, thêm/bớt sau thanh toán, dịch vụ đi kèm trong báo giá);
- `2026-11-20-phase2-backend-api-design.md` (API Node.js + PostgreSQL, `unitOfWork`, SSE, `pg-boss`, OpenAPI);
- `2026-10-06-payments-payouts-design.md` (thanh toán 100%, hai mốc, `SubjectSettler`, `platformFeeBp`, thuế khấu trừ, hoàn tiền S22.04);
- `2026-10-06-identity-verification-design.md` (xác minh danh tính S21, `ProviderOrderGate` / `order_gate`);
- `2026-10-06-tomato-brick-reviews-design.md` (đánh giá cà chua / gạch S05.05);
- `data-model/relational-schema.md` (lược đồ chuẩn PostgreSQL).

---

## 1. Bối cảnh & Mục tiêu

Ở Phase 1 (`2026-10-08-booking-addons-design.md`), dịch vụ đi kèm (trang điểm, chỉnh thêm ảnh, xe đưa đón, trang phục, khác) do chính thợ chụp hoặc studio tự khai và tự chịu trách nhiệm toàn bộ; nếu thuê người ngoài thì hai bên tự thanh toán ngoài ứng dụng, và khách không thể thêm hay bớt dịch vụ sau khi đã thanh toán.

Spec này thiết kế trọn vẹn mô hình **đối tác dịch vụ độc lập** cho Phase 2 trên kiến trúc API tự vận hành (Fastify + PostgreSQL):

### Mục tiêu
1. **Tài khoản đối tác độc lập (`providerType = 'partner'`):** chuyên viên trang điểm (`makeup`), nhà xe đưa đón (`transport`), bên cho thuê trang phục (`outfit`) và dịch vụ phụ trợ khác (`other`) tự lập hồ sơ, xác minh danh tính S21, khai tối đa 10 dịch vụ đi kèm, nhận tiền về tài khoản ngân hàng riêng (S06.06) và tích luỹ điểm cà chua / gạch riêng.
2. **Bán kèm qua liên kết với thợ chụp / studio (`partner_links`):** đối tác không xuất hiện trên tìm kiếm/khám phá nhiếp ảnh gia và không nhận đặt lịch lẻ; dịch vụ của đối tác chỉ hiển thị cho khách thông qua thợ chụp hoặc studio đang có liên kết `active` với đối tác đó (ở cả luồng đặt gói S04 và báo giá việc đăng S15–S16).
3. **Một lần trả tiền, chia phần minh bạch (`booking_party_shares`):** khách thanh toán 100% một lần cho tổng booking; hệ thống chốt phần chia cho thợ chụp và từng đối tác, tính hoa hồng sàn và thuế khấu trừ độc lập trên từng phần chia, giải ngân tự động theo cùng 2 mốc của booking.
4. **Linh hoạt sau thanh toán:** hỗ trợ đối tác (hoặc khách) huỷ riêng một dòng dịch vụ đối tác với hoàn tiền một phần chính xác mà không ảnh hưởng phần tiền của thợ chụp và các đối tác khác; hỗ trợ khách thêm dòng dịch vụ đối tác sau khi đã thanh toán bằng khoản **thanh toán bù** (`payments.kind = 'topup'`).

### Không làm & Phản mục tiêu
- **Không đặt lịch đối tác đơn lẻ:** không đưa đối tác vào S02 (`discovery/*`, `freeThisWeek`, `candidates`), không tạo booking chỉ có đối tác mà không có gói chụp/báo giá của thợ hoặc studio.
- **Không áp cho Chụp ngay (S13–S14):** luồng Chụp ngay cần khớp tức thời nên giữ nguyên không có dịch vụ đi kèm.
- **Không viết trên Firebase Functions / Firestore:** Firebase backend đã đóng băng theo spec #170; toàn bộ miền, migration, adapter PostgreSQL, endpoint, job và SSE nằm trên `booking-be`, app gọi qua HTTP + SSE.
- **Phản mục tiêu:** lộ số điện thoại hoặc `pickup` giữa các đối tác trong cùng booking; trộn điểm cà chua/gạch của đối tác vào hồ sơ thợ chụp chính; làm lệch tổng sổ cái dù chỉ 1₫ do chia lẻ phần trăm; sửa trực tiếp `booking_addons` của booking đang chạy trước khi khoản `topup` được xác nhận `paid`.

---

## 2. Phán quyết & Câu trả lời của chủ dự án (đã chốt 2026-12-07)

### 2.1 Tám phán quyết thiết kế (`confirmed`)

| Mã | Trạng thái | Nội dung phán quyết |
|---|---|---|
| **R1** | `confirmed` | **Vai trò đối tác (`providerType = 'partner'`).** Đối tác dùng `provider_type = 'partner'` kèm `partner_kind` ∈ `('makeup', 'transport', 'outfit', 'other')` (các loại dịch vụ đi kèm ngoài `retouch` của riêng thợ chụp/studio). Đối tác vẫn có dòng trong `photographers` và bảng `partner_profiles(user_id, kind, suspended_at, ...)` để tận dụng nguyên cơ chế xác minh (S21), đánh giá cà chua/gạch và tài khoản nhận tiền (S06.06). Đối tác **không** xuất hiện trong tìm kiếm/khám phá nhiếp ảnh gia và **không** thể được đặt lịch đơn lẻ. Đối tác chỉ được tạo/sở hữu `service_addons` đúng `kind` của mình (tối đa 10 dịch vụ `active`, giá `10.000–50.000.000₫`, lọc `findContactLeak`). |
| **R2** | `confirmed` | **Xác minh & cổng nhận đơn (`order_gate`).** Áp dụng nguyên S21 (`ProviderOrderGate` / `order_gate`): đối tác chưa được duyệt xác minh danh tính (`!verified` / `!accepting_orders`) hoặc đang bị staff tạm ngưng nhận đơn (`partner_profiles.suspended_at is not null`) vẫn khai được dịch vụ, nhưng dịch vụ bị ẩn khỏi khách hàng và bị từ chối trên booking/báo giá/thanh toán bù mới (`addon_changed` / gate). |
| **R3** | `confirmed` | **Liên kết thợ chụp – đối tác (`partner_links`).** Dịch vụ của đối tác chỉ được chào cho khách thông qua một **liên kết đang hoạt động (`status = 'active'`)** với thợ chụp/studio của booking: thợ chụp gửi lời mời (`invitePartner`), đối tác chấp nhận hoặc từ chối (`respondPartnerInvite`), một trong hai bên có thể chấm dứt (`endPartnerLink`) — tối đa một quan hệ đang mở (`status in ('invited', 'active')`) cho mỗi cặp `(photographer_id, partner_id)`, tương tự `studio_collaborations`. Một booking chỉ được chọn dịch vụ của chính thợ chụp đó hoặc của các đối tác đang liên kết `active` với thợ chụp đó (`addon_not_applicable` nếu không liên kết). |
| **R4** | `confirmed` | **Một booking, một khoản thanh toán, nhiều phần chia (`booking_party_shares`).** Khách vẫn thanh toán 100% một lần cho tổng booking (`service_price + Σ addons.amount_vnd`). Bảng `booking_party_shares(booking_id, party_id, role, amount_vnd, ...)` chốt phần chia ngay lúc tạo booking: (1) phần thợ chụp (`role = 'photographer'`, `party_id = photographer_id`) = giá gói + tổng các dòng dịch vụ của chính thợ chụp (phần dư làm tròn nếu có thuộc về thợ chụp; bất biến `Σ amount_vnd = tổng hiệu lực của booking`); (2) phần mỗi đối tác (`role = 'partner'`, `party_id = partner_id`) = tổng các dòng `booking_addons` hiệu lực của đối tác đó. Phí nền tảng (`platformFeeBp`) và thuế khấu trừ (`taxWithheld`) tính độc lập trên từng phần chia bằng hàm hiện có. Hai mốc giải ngân giữ nguyên; mỗi lần nhả mốc ghi bút toán `escrow_released` riêng cho từng phần chia theo tỉ lệ. |
| **R5** | `confirmed` | **Huỷ booking và huỷ dòng đối tác.** (1) Khách huỷ cả booking trước buổi chụp: áp dụng bảng hoàn tiền S05.03 hiện hành trên toàn bộ tổng hiệu lực, giảm tương ứng theo tỉ lệ từng phần chia. (2) Thợ chụp huỷ / từ chối / hết hạn / lỗi studio: hoàn 100% tổng cho khách, không nhả phần chia nào cho thợ chụp hay đối tác. (3) **Đối tác huỷ dòng của mình sau khi khách đã thanh toán** (`cancelPartnerLine` do đối tác gọi, hoặc khách gỡ dòng trước `T - 48h`): hoàn một phần đúng **100%** giá trị dòng của đối tác đó cho khách + gửi thông báo cho khách và thợ chụp; phần chia của thợ chụp và các đối tác khác **giữ nguyên không đổi**. Nếu khách tự gỡ một dòng đối tác sau `T - 48h` trước giờ chụp, áp dụng tỉ lệ bảng hoàn S05.03 (24–48h: 50%, < 24h: 0%) trên riêng dòng đó. |
| **R6** | `confirmed` | **Mở khoá liên hệ.** Liên hệ ngoài của đối tác (điện thoại, Zalo, WhatsApp) chỉ mở cho khách và thợ chụp sau khi booking đã thanh toán (`paid`), và liên hệ của khách (cùng `pickup` nếu đối tác cung cấp `transport`) mở cho đối tác sau khi thanh toán, dùng chung cơ chế mở khoá với thợ chụp. Các đối tác trong cùng một booking **không bao giờ** thấy thông tin liên hệ của nhau. |
| **R7** | `confirmed` | **Đánh giá cà chua / gạch cho đối tác.** Khách đánh giá từng đối tác có dòng dịch vụ trong booking bằng cà chua hoặc gạch (`reviews.subject_type = 'partner'`, `partner_id`, khoá duy nhất theo `(booking_id, subject_type, coalesce(partner_id, ''))` cho phép 1 đánh giá thợ + 1 đánh giá studio + 1 đánh giá mỗi đối tác trên cùng booking). Điểm của đối tác cập nhật vào dòng `photographers` của đối tác đó, **không** cộng vào điểm cà chua/gạch của thợ chụp chính. |
| **R8** | `confirmed` | **Thay đổi sau thanh toán & các luồng đặt khác.** (1) Thêm dòng đối tác sau khi đã thanh toán (`addPartnerLine`): tạo một khoản **thanh toán bù** (`payments.kind = 'topup'`, mặc định `'initial'` cho khoản gốc) gắn cùng `subject_type = 'booking', subject_id = booking_id`, chỉ thu đúng số tiền dòng thêm, đi qua cùng `SubjectSettler` để cộng thêm vào `booking_addons` và `booking_party_shares` khi `paid`. (2) Báo giá việc đăng (S15–S16): thợ có thể đính kèm dòng đối tác đã liên kết khi báo giá. (3) Chụp ngay (S13–S14): vẫn không có dịch vụ đi kèm. |

### 2.2 Bốn câu hỏi mở đã được chủ dự án xác nhận (2026-12-07)

| # | Câu hỏi | Quyết định của chủ dự án (`confirmed` 2026-12-07) |
|---|---|---|
| **Q1 (a)** | Đối tác có tự đăng ký tài khoản độc lập trước khi có lời mời liên kết không? | **Có.** Đối tác tự đăng ký / chuyển vai trò qua `PUT /v1/partners/me`, lập hồ sơ, hoàn tất xác minh danh tính S21 và khai sẵn dịch vụ mà chưa cần liên kết nào; tuy nhiên khách chỉ thấy và đặt được dịch vụ của đối tác thông qua thợ chụp/studio có liên kết `active`. |
| **Q2 (b)** | Biểu phí nền tảng và thuế trên phần chia đối tác tính thế nào? | **Dùng chung `platformFeeBp` hiện hành** (mặc định `0%`) và hàm tính thuế khấu trừ hiện hành độc lập trên từng phần chia (`per-share`), không tách biểu phí riêng. |
| **Q3 (c)** | Khi đối tác bỏ show hoặc không thực hiện dịch vụ thì trách nhiệm tiền và điểm đánh giá thuộc về ai? | **Đối tác tự chịu trách nhiệm trên phần dòng của mình.** Khách được hoàn 100% giá trị dòng đó (qua `cancelPartnerLine` hoặc kết quả khiếu nại S18 trên phần chia đối tác); đánh giá gạch/cà chua gắn riêng vào `subject_type = 'partner'` của đối tác; phần tiền và điểm đánh giá của thợ chụp chính **giữ nguyên**. |
| **Q4 (d)** | Lịch giải ngân cho đối tác đi theo mốc riêng hay cùng 2 mốc của booking? | **Cùng 2 mốc với booking** (mốc 1 `shoot`: sau buổi chụp + 24h; mốc 2 `delivery`: sau khi khách duyệt ảnh + 48h). Mỗi mốc nhả bút toán `escrow_released` riêng cho từng bên theo tỉ lệ phần chia; khi một mốc đang mở khiếu nại (`payment_milestones.status = 'disputed'`), **mọi phần chia của mốc đó đều tạm đóng băng** cho tới khi giải quyết (khi staff giải quyết khiếu nại gắn riêng `disputes.partner_id = p`, chỉ phần chia của đối tác $p$ bị hoàn/chia, còn 100% phần chia của thợ chụp và các đối tác không liên quan được nhả nguyên vẹn). |

---

## 3. Mô hình miền & Lược đồ quan hệ (PostgreSQL — Tasks 2–5)

Tuân thủ quy ước `data-model/relational-schema.md` §1: khoá văn bản (ULID, trừ `users.id` là UID Firebase), thời điểm `timestamptz` UTC, tiền nguyên `bigint` VND, enum là `text` + `CHECK`, mọi khoá ngoại khai báo `deferrable initially deferred`, trigger cơ sở dữ liệu duy nhất là `set_updated_at()`.

### 3.1 Mở rộng `photographers.provider_type` & bảng `partner_profiles`

Trong `relational-schema.md` §2.9, cột `photographers.provider_type` hiện có `check (provider_type in ('individual','artist','studio'))`. Migration mới mở rộng ràng buộc này thêm `'partner'` và tạo bảng `partner_profiles`:

```sql
alter table photographers
  drop constraint if exists photographers_provider_type_check,
  drop constraint if exists ck_photographers_provider_type,
  add constraint ck_photographers_provider_type
    check (provider_type in ('individual','artist','studio','partner'));

create table partner_profiles (
  user_id          text not null,
  kind             text not null,
  headline         text not null default '',
  suspended_at     timestamptz,
  suspended_reason text,
  suspended_by     text,                           -- uid staff (không FK tới users theo quy tắc be#48)
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  constraint pk_partner_profiles primary key (user_id),
  constraint fk_partner_profiles_photographer foreign key (user_id)
    references photographers(user_id) on delete cascade deferrable initially deferred,
  constraint ck_partner_profiles_kind
    check (kind in ('makeup','transport','outfit','other')),
  constraint ck_partner_profiles_headline
    check (char_length(headline) <= 120),
  constraint ck_partner_profiles_suspended
    check ((suspended_at is null) = (suspended_reason is null))
);
create index ix_partner_profiles_kind on partner_profiles (kind) where suspended_at is null;
create trigger trg_partner_profiles_updated_at
  before update on partner_profiles for each row execute function set_updated_at();
```

**Bất biến miền cho `providerType = 'partner'` (Task 2):**
- Khi tạo/cập nhật qua `becomePartner`, dòng `photographers` của đối tác luôn được đặt `provider_type = 'partner'`, `hidden_from_discovery = true`, `onboarding_complete = true` khi đã có `kind` và thành phố hoạt động (`service_city`), để cổng `ProviderOrderGate` tính `accepting_orders = verified && onboarding_complete && suspended_at == null`.
- Mọi truy vấn khám phá/gợi ý (`listCandidates`, `getExploreCatalog`, `listFreeThisWeek`, tìm kiếm thợ S02.07) lọc `provider_type <> 'partner'`.
- Tài khoản `provider_type = 'partner'` bị từ chối (`not_eligible`) nếu gọi các thao tác chỉ dành cho thợ chụp/studio: tạo gói chụp (`services`), chuỗi giá ngày (`price_rules`), album (`albums`), giải thưởng (`awards`), lịch điểm chụp (`spot_schedules`), gửi báo giá (`quotes`), nhận Chụp ngay (`instant_offers`), hoặc làm `photographer_id` chính của `createBooking`.
- Trong `saveAddon`: nếu người gọi có `provider_type = 'partner'`, bắt buộc `input.kind === partnerProfile.kind` (nếu khác trả `invalid_argument`; vì `partner_profiles.kind` không chứa `'retouch'`, đối tác không bao giờ tạo được dịch vụ `'retouch'`) và `input.serviceIds` phải rỗng `[]` (dịch vụ của đối tác áp dụng theo liên kết, không gắn cứng vào id gói của riêng một thợ). Các luật sẵn có (tối đa 10 dịch vụ `active`, tên 2–60 ký tự, mô tả ≤ 200 ký tự, giá `10.000–50.000.000₫`, `findContactLeak`) giữ nguyên.

### 3.2 Bảng liên kết `partner_links`

```sql
create table partner_links (
  id              text not null,                   -- ULID
  photographer_id text not null,
  partner_id      text not null,
  status          text not null default 'invited',
  invited_at      timestamptz not null default now(),
  responded_at    timestamptz,
  ended_at        timestamptz,
  ended_by        text,
  updated_at      timestamptz not null default now(),
  constraint pk_partner_links primary key (id),
  constraint fk_partner_links_photographer foreign key (photographer_id)
    references photographers(user_id) on delete cascade deferrable initially deferred,
  constraint fk_partner_links_partner foreign key (partner_id)
    references photographers(user_id) on delete cascade deferrable initially deferred,
  constraint ck_partner_links_distinct
    check (photographer_id <> partner_id),
  constraint ck_partner_links_status
    check (status in ('invited','active','declined','ended')),
  constraint ck_partner_links_ended_by
    check (ended_by is null or ended_by in ('photographer','partner','staff','system'))
);

-- Mỗi cặp (thợ/studio, đối tác) tối đa 1 quan hệ đang mở tại một thời điểm
create unique index ux_partner_links_open_pair
  on partner_links (photographer_id, partner_id)
  where status in ('invited','active');

create index ix_partner_links_photographer
  on partner_links (photographer_id, status, updated_at desc);
create index ix_partner_links_partner
  on partner_links (partner_id, status, updated_at desc);
```

**Máy trạng thái `partner_links`:**
- `invitePartner`: `photographer` (`provider_type in ('individual','artist','studio')`) mời `partner` (`provider_type = 'partner'`) → tạo dòng mới `status = 'invited'`. Nếu người gọi tự mời chính mình → `invalid_argument` (hoặc `same_person`). Nếu đã có dòng `invited` hoặc `active` của cặp này → `conflict`. Nếu một bên đã chặn bên kia (`blocks`) → `blocked`. Giới hạn tối đa 30 liên kết đang mở (`invited` + `active`) mỗi thợ/studio (`limit_exceeded`).
- `respondPartnerInvite`: chỉ `partner_id` gọi trên dòng `invited`:
  - `accept` → `status = 'active'`, `responded_at = now()`, `updated_at = now()`;
  - `decline` → `status = 'declined'`, `responded_at = now()`, `updated_at = now()`.
- `endPartnerLink`: `photographer_id` hoặc `partner_id` gọi trên dòng `invited` hoặc `active` → `status = 'ended'`, `ended_at = now()`, `ended_by = 'photographer' | 'partner'`, `updated_at = now()`. Sau khi một dòng đã `declined` hoặc `ended`, thợ chụp có thể gửi lời mời mới (tạo dòng ULID mới, không ghi đè lịch sử).

### 3.3 Bảng `booking_party_shares`, mở rộng `booking_addons` & bảng `quote_addons`

#### `booking_party_shares`

```sql
create table booking_party_shares (
  booking_id   text not null,
  party_id     text not null,
  role         text not null,
  amount_vnd   bigint not null,                    -- phần chia hiệu lực còn được hưởng (>= 0; = gross_vnd - refunded_vnd)
  gross_vnd    bigint not null,                    -- tổng gốc đã chốt cho bên này trước hoàn (>= amount_vnd)
  refunded_vnd bigint not null default 0,          -- tổng tiền đã hoàn cho khách từ riêng phần chia này
  released_vnd bigint not null default 0,          -- tổng tiền đã nhả ký quỹ (escrow_released) cho bên này
  status       text not null default 'active',
  cancelled_at timestamptz,
  cancelled_by text,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  constraint pk_booking_party_shares primary key (booking_id, party_id),
  constraint fk_booking_party_shares_booking foreign key (booking_id)
    references bookings(id) on delete cascade deferrable initially deferred,
  constraint fk_booking_party_shares_party foreign key (party_id)
    references photographers(user_id) deferrable initially deferred,
  constraint ck_booking_party_shares_role
    check (role in ('photographer','partner')),
  constraint ck_booking_party_shares_amounts
    check (
      amount_vnd >= 0
      and refunded_vnd >= 0
      and released_vnd >= 0
      and released_vnd <= gross_vnd
      and gross_vnd = amount_vnd + refunded_vnd
    ),
  constraint ck_booking_party_shares_status
    check (status in ('active','cancelled')),
  constraint ck_booking_party_shares_cancelled_by
    check (cancelled_by is null or cancelled_by in ('partner','customer','photographer','staff','system'))
);

create index ix_booking_party_shares_party
  on booking_party_shares (party_id, status, updated_at desc);
create trigger trg_booking_party_shares_updated_at
  before update on booking_party_shares for each row execute function set_updated_at();
```

- **Tách biệt trạng thái huỷ dịch vụ và số dư tiền đang giữ:** `status = 'cancelled'` đánh dấu bên đối tác không còn thực hiện dịch vụ (và khoá quyền liên hệ ngoài theo §6.1). Tuy nhiên nếu khách tự gỡ dòng đối tác sát ngày (`< 48h`: hoàn 50% hoặc 0%), đối tác vẫn giữ phần phí huỷ muộn (`amount_vnd = gross_vnd - refunded_vnd > 0`). Do đó mọi phép tính giải ngân mốc và hoàn tiền huỷ cả booking sau đó đều chạy trên **tất cả các dòng `booking_party_shares` có số dư chưa giải ngân `amount_vnd - released_vnd > 0`**, không lọc bỏ theo `status = 'active'`.

#### `booking_addons`
Mở rộng bảng `booking_addons` (của be#54) để ghi nhận chủ sở hữu dòng đối tác, khoản thanh toán tạo ra dòng (`initial` hay `topup`), trạng thái huỷ dòng và khoá ngoại ghép kiểm tra tính toàn vẹn với `booking_party_shares` lúc `COMMIT`:

```sql
alter table booking_addons
  add column partner_id     text,
  add column partner_name   text,
  add column payment_id     text,
  add column status         text not null default 'active',
  add column cancelled_at   timestamptz,
  add column cancelled_by   text,
  add column refund_percent smallint,
  add constraint fk_booking_addons_partner foreign key (partner_id)
    references photographers(user_id) deferrable initially deferred,
  add constraint fk_booking_addons_share foreign key (booking_id, partner_id)
    references booking_party_shares(booking_id, party_id) deferrable initially deferred,
  add constraint fk_booking_addons_payment foreign key (payment_id)
    references payments(id) deferrable initially deferred,
  add constraint ck_booking_addons_status
    check (status in ('active','cancelled')),
  add constraint ck_booking_addons_cancelled_by
    check (cancelled_by is null or cancelled_by in ('partner','customer','system')),
  add constraint ck_booking_addons_refund_pct
    check (refund_percent is null or refund_percent between 0 and 100);

create index ix_booking_addons_partner
  on booking_addons (partner_id, booking_id)
  where partner_id is not null;
```

- `partner_id is null`: dịch vụ đi kèm của chính thợ chụp hoặc studio (`provider_id = booking.photographer_id`). Với `MATCH SIMPLE` mặc định của PostgreSQL, `fk_booking_addons_share` tự bỏ qua dòng có `partner_id is null`, còn mọi dòng có `partner_id is not null` bắt buộc phải có dòng phần chia `(booking_id, partner_id)` tương ứng trong `booking_party_shares` tại thời điểm `COMMIT` (`deferrable initially deferred`).
- `partner_id is not null`: dịch vụ đi kèm của đối tác độc lập (`provider_id = partner_id`), `partner_name` chụp lại tên hiển thị của đối tác tại thời điểm chốt dòng.
- Khoá chính `(booking_id, addon_id)` của be#54 giữ nguyên: mỗi `addon_id` xuất hiện tối đa một lần trên một booking (`addPartnerLine` từ chối `addon_id` đã tồn tại trên booking với `conflict`, tổng số dòng `status = 'active'` trên một booking ≤ 10).

#### `quote_addons` (cho báo giá việc đăng S15–S16 theo R8)

```sql
create table quote_addons (
  quote_id       text not null,                    -- không FK trực tiếp tới quotes(id) khi be#57 chưa gộp trên develop (giống bookings.quote_id của be#54)
  position       smallint not null,
  addon_id       text not null,
  partner_id     text,
  partner_name   text,
  kind           text not null,
  name           text not null,
  unit           text not null,
  unit_price_vnd bigint not null,
  qty            int not null,
  amount_vnd     bigint not null,
  constraint pk_quote_addons primary key (quote_id, addon_id),
  constraint ux_quote_addons_position unique (quote_id, position),
  constraint fk_quote_addons_partner foreign key (partner_id)
    references photographers(user_id) deferrable initially deferred,
  constraint ck_quote_addons_kind check (kind in ('makeup','retouch','transport','outfit','other')),
  constraint ck_quote_addons_unit check (unit in ('per_booking','per_person','per_item')),
  constraint ck_quote_addons_price check (unit_price_vnd > 0),
  constraint ck_quote_addons_qty check (qty between 1 and 10),
  constraint ck_quote_addons_amount check (amount_vnd = unit_price_vnd * qty)
);

-- Nếu bảng quotes đã tồn tại (sau khi be#57 gộp), gắn khoá ngoại có điều kiện; ngược lại be#57 thêm khoá muộn này như be#55 đã làm với disputes:
do $$
begin
  if to_regclass('public.quotes') is not null then
    alter table quote_addons
      add constraint fk_quote_addons_quote foreign key (quote_id)
        references quotes(id) on delete cascade deferrable initially deferred;
  end if;
end $$;
```

Khi khách chọn báo giá và tạo booking (`acceptQuote` / checkout báo giá), các dòng `quote_addons` được kiểm lại `order_gate` của đối tác (nếu đối tác vừa bị thu hồi/tạm ngưng thì trả `addon_changed` để thợ cập nhật báo giá hoặc khách chọn báo giá khác) và chép sang `booking_addons` + `booking_party_shares`.

### 3.4 Mở rộng `payments` cho khoản thanh toán bù (`topup`)

```sql
alter table payments
  add column kind          text not null default 'initial',
  add column topup_payload jsonb,
  add constraint ck_payments_kind check (kind in ('initial','topup'));
```

- `kind = 'initial'`: khoản thanh toán gốc lúc đặt lịch (hoặc mọi chủ thể không phải booking). `topup_payload` là `null`.
- `kind = 'topup'`: khoản thanh toán bù khi khách thêm dòng đối tác trên booking đã thanh toán (`subject_type = 'booking'`, `subject_id = booking_id`). Trong lúc `status = 'created'`, danh sách dòng đối tác dự kiến gắn và `pickup` (nếu thêm mới xe đưa đón) nằm trong `topup_payload` (`{ lines: AddonLine[], pickup?: PickupPoint }`), **chưa ghi vào `booking_addons` hay `booking_party_shares`**. Chỉ khi `BookingSettler` nhận chuyển khoản `paid`, dữ liệu trong `topup_payload` mới được áp vào booking trong cùng một giao dịch `SERIALIZABLE`.
- Khi một booking có cả khoản `initial` và một hoặc nhiều khoản `topup` đã `paid`, truy vấn mốc của booking (`listBookingMilestones`) cộng gộp số tiền của từng loại mốc (`shoot`, `delivery`) trên mọi khoản `paid` thuộc booking đó để client vẫn luôn thấy đúng 2 mốc chuẩn (`shoot` và `delivery`).

### 3.5 Mở rộng `reviews` & `disputes` cho từng đối tác

#### `reviews`
Trong be#55 (`relational-schema.md` §2.4), `reviews` có `primary key (booking_id, subject_type)` với `subject_type in ('photographer','studio')`. Để một booking có thể có nhiều đánh giá `subject_type = 'partner'` (mỗi đối tác 1 đánh giá) mà vẫn tương thích ngược với các đánh giá không có `partner_id`:

```sql
alter table reviews
  add column partner_id  text,
  add column subject_key text not null default '',
  drop constraint if exists pk_reviews,
  drop constraint if exists reviews_pkey,
  drop constraint if exists ck_reviews_subject_type,
  drop constraint if exists reviews_subject_type_check,
  add constraint pk_reviews primary key (booking_id, subject_type, subject_key),
  add constraint fk_reviews_partner foreign key (partner_id)
    references photographers(user_id) deferrable initially deferred,
  add constraint ck_reviews_subject_type
    check (subject_type in ('photographer','studio','partner')),
  add constraint ck_reviews_partner
    check (
      (subject_type = 'partner' and partner_id is not null and subject_key = partner_id
        and subject_id = partner_id and photographer_id = partner_id)
      or
      (subject_type in ('photographer','studio') and partner_id is null and subject_key = '')
    );

-- Tương đương chính xác với khoá duy nhất (booking_id, subject_type, coalesce(partner_id, ''))
create unique index ux_reviews_booking_target
  on reviews (booking_id, subject_type, coalesce(partner_id, ''));
```

- Định danh tài liệu domain `reviewDocId(bookingId, subjectType, partnerId?)`:
  - `'photographer'` → `{bookingId}`;
  - `'studio'` → `{bookingId}_studio`;
  - `'partner'` → `{bookingId}_partner_{partnerId}`.
- Vì `photographer_id = partner_id` trên dòng đánh giá đối tác, chỉ mục sẵn có `ix_reviews_photographer (photographer_id, created_at desc)` phục vụ luôn truy vấn đọc đánh giá của đối tác mà không cần chỉ mục thừa.
- **Cột bản chụp dịch vụ trên dòng đánh giá đối tác:** khi `subject_type = 'partner'`, cột `reviews.service_id` là `null`, còn cột `reviews.service_name` (`not null`) lưu bản chụp tên (hoặc chuỗi ghép các tên ngăn cách bằng `", "` theo thứ tự `position`) của các dòng dịch vụ đi kèm thuộc đối tác `partner_id` trên booking đó (ví dụ `"Trang điểm cô dâu, Làm tóc"`).

#### `disputes` (hỗ trợ Q3 & Q4 — khiếu nại riêng phần đối tác)

```sql
alter table disputes
  add column partner_id text,
  add constraint fk_disputes_partner foreign key (partner_id)
    references photographers(user_id) deferrable initially deferred;

drop index if exists ux_disputes_open_booking;
create unique index ux_disputes_open_booking
  on disputes (booking_id, coalesce(partner_id, ''))
  where status = 'open';
```

- `partner_id is null`: khiếu nại buổi chụp / bàn giao ảnh của thợ chụp hoặc studio như hiện có.
- `partner_id is not null`: khiếu nại nhắm vào phần chia của đối tác `partner_id` (ví dụ đối tác bỏ show ở buổi chụp). Trong thời gian khiếu nại đang mở, mốc liên quan chuyển `payment_milestones.status = 'disputed'` (tạm đóng băng mọi phần chia của mốc đó); khi staff ra quyết định giải quyết khiếu nại này, chỉ phần chia của `partner_id` bị hoàn/chia, còn phần chia của thợ chụp chính và các đối tác khác được nhả nguyên vẹn 100%.

---

## 4. Hợp đồng API HTTP & Phân quyền (Tasks 6 & 8)

Tuân thủ `2026-11-20-phase2-backend-api-design.md` §6.4–6.5: tiền tố `/v1`, mỗi thao tác có `operationId` cố định trong OpenAPI, lỗi `{ error: { code, message, details? } }`, thao tác tạo bản ghi hoặc đụng tiền dùng header `Idempotency-Key`.

### 4.1 Các endpoint mới

| `operationId` | Phương thức & Đường dẫn | `Idempotency-Key` | Ai gọi | Đầu vào chính | Đầu ra / Hành vi & Lỗi đặc thù |
|---|---|---|---|---|---|
| `becomePartner` | `PUT /v1/partners/me` | Không (PUT idempotent) | Mọi user đã đăng nhập | `{ kind: 'makeup'\|'transport'\|'outfit'\|'other', headline?, bio?, serviceCity? }` | `200 PartnerProfile`. Tạo/cập nhật `users.role = 'photographer'`, `photographers(provider_type = 'partner', hidden_from_discovery = true)` và `partner_profiles`. Lỗi `conflict` nếu tài khoản đang là thợ/studio có gói chụp hoặc booking mở, hoặc đổi `kind` khi còn `service_addons` thuộc `kind` cũ. |
| `getMyPartner` | `GET /v1/partners/me` | Không | Đối tác (`partner`) | — | `200 PartnerProfile` (kèm `verified`, `acceptingOrders`, `suspendedAt`, `suspendedReason`, số dịch vụ `active`). `404 not_found` nếu chưa là đối tác. |
| `invitePartner` | `POST /v1/partner-links` | **Có** | Thợ chụp / Studio (`individual`, `artist`, `studio`) | `{ partnerId }` | `201 PartnerLink` (`status = 'invited'`). Kiểm `partnerId` có `provider_type = 'partner'`, không tự mời mình (`400 invalid_argument` / `same_person`), không bị chặn `blocks` (`403 blocked`), chưa có liên kết mở (`409 conflict`), tối đa 30 liên kết mở (`429 limit_exceeded`). |
| `respondPartnerInvite` | `POST /v1/partner-links/{linkId}/respond` | Không | Đúng đối tác `partner_id` của `linkId` | `{ decision: 'accept' \| 'decline' }` | `200 PartnerLink` (`status = 'active' \| 'declined'`). Lỗi `403 permission_denied` nếu không phải `partner_id`; `409 conflict` nếu `status <> 'invited'`. |
| `endPartnerLink` | `DELETE /v1/partner-links/{linkId}` | Không | `photographer_id` hoặc `partner_id` của `linkId` | — | `200 PartnerLink` (`status = 'ended'`). Idempotent nếu đã `ended`. Không huỷ các dòng đối tác trên booking đã đặt trước đó. |
| `listPartnerLinks` | `GET /v1/partner-links` | Không | Thợ chụp, Studio hoặc Đối tác | Query: `status?` (`invited`\|`active`\|`ended`), `after?`, `limit?` | `200 PartnerLinkPage` (`{ items, next }`). Với thợ/studio: trả thông tin đối tác + số dịch vụ `active` + cờ nhận đơn. Với đối tác: trả lời mời và thợ/studio đang liên kết. |
| `listPhotographerPartners` | `GET /v1/photographers/{photographerId}/partners` | Không | Mọi user đã đăng nhập | Query: `serviceId?` | `200 PhotographerPartnerList`. Chỉ trả các đối tác có liên kết `active` với `photographerId`, qua `order_gate` (`accepting_orders && suspended_at is null`), kèm danh sách `service_addons` đang `active` của từng đối tác. |
| `getPartnerEarnings` | `GET /v1/partners/me/earnings` | Không | Đối tác (`partner`) | Query: `after?`, `limit?` | `200 PartnerEarningsResponse` (gồm tổng `held`, `soon`, `received`, `lastPayout`, tài khoản nhận tiền đã che và trang các dòng phần chia `items`, `next`). |
| `cancelPartnerLine` | `POST /v1/bookings/{bookingId}/partner-lines/{partnerId}/cancel` | **Có** | Đối tác `partnerId` hoặc khách `customer_id` của `bookingId` | `{ reason?: string }` | `200 CancelPartnerLineResult` (`{ bookingId, partnerId, status: 'cancelled', refundAmount, refundPercent, refundAccountNeeded }`). **Huỷ toàn bộ các dòng dịch vụ đang `active` thuộc `partnerId` trên `bookingId` như một đơn vị đối tác duy nhất** (cập nhật đồng thời mọi dòng `booking_addons` của `partnerId`, dòng `booking_party_shares(bookingId, partnerId)` và các mốc chưa nhả `payment_milestones`). Idempotent: nếu phần chia của `partnerId` đã `cancelled`, trả nguyên kết quả đã ghi. Lỗi `409 conflict` nếu booking đã sang `shooting`/`shot` trở đi hoặc đang có khiếu nại mở. |
| `addPartnerLine` | `POST /v1/bookings/{bookingId}/partner-lines` | **Có** | Khách `customer_id` của `bookingId` | `{ addons: [{ addonId, qty }], pickup?, method }` | `201 PaymentInstructions` (khoản `payments` mới với `kind = 'topup'`). Chỉ mở khi booking ở `requested`, `accepted`, `upcoming` (trước giờ bắt đầu chụp). Kiểm liên kết `active` + `order_gate` + giới hạn 10 dòng + `pickup_required`. |
| `suspendPartner` | `POST /v1/staff/partners/{uid}/suspend` | Không | Staff (`admin`, `support` qua `staffGate`) | `{ reason: string }` (5–500 ký tự) | `200 PartnerProfile`. Đặt `suspended_at = now()`, `suspended_reason`, `suspended_by`, ghi `audit_log` (`action = 'partner.suspend'`). Ẩn ngay dịch vụ của đối tác khỏi khách. |
| `unsuspendPartner` | `POST /v1/staff/partners/{uid}/unsuspend` | Không | Staff (`admin`, `support` qua `staffGate`) | `{ reason: string }` (5–500 ký tự) | `200 PartnerProfile`. Xoá `suspended_at`, `suspended_reason`, `suspended_by`, ghi `audit_log` (`action = 'partner.unsuspend'`). |

### 4.2 Mở rộng các endpoint hiện có

1. **`saveAddon` (`POST /v1/addons`) & `listMyAddons` (`GET /v1/addons`):** cho phép `provider_type = 'partner'` gọi; với đối tác, kiểm `kind === partnerProfile.kind` và `serviceIds.length === 0`.
2. **`listProviderAddons` (`GET /v1/photographers/{photographerId}/addons`):** trả thêm trường `partnerId: string | null`, `partnerName: string | null`, `partnerTomatoPct: number | null`, `partnerReviewCount: number | null` trên mỗi `Addon` khi gộp dịch vụ của thợ và của các đối tác liên kết `active` đã qua `order_gate` (tham số query `includePartners=true`, mặc định `true` cho luồng đặt lịch mới).
3. **`createBooking` (`POST /v1/bookings`):** `addons: [{ addonId, qty }]` chấp nhận cả dịch vụ của `photographerId` lẫn dịch vụ của đối tác có liên kết `active` với `photographerId` và qua `order_gate`; tự động tạo các dòng `booking_party_shares` tương ứng.
4. **`submitQuote` (`POST /v1/jobs/{jobId}/quotes`):** hỗ trợ miền (`priceAddonLines` / nháp báo giá) và bảng/store (`quote_addons`) cho trường tuỳ chọn `addons?: [{ addonId, qty }]` được cài đặt ngay trong `be#61`; phần nối tham số `addons` lên HTTP route `POST /v1/jobs/{jobId}/quotes` (cùng việc trả `addons` trên `Quote` cho S15.03/S15.04) sẽ được gắn khi `be#57` đã gộp lên `develop`.
5. **`getMyEarnings` (`GET /v1/me/earnings`) & `listMyEarningItems` (`GET /v1/me/earnings/items`):** vì `payments.payee_id = photographer_id` trên các khoản thanh toán booking (`initial` và `topup`), hai endpoint thu nhập của thợ chụp / studio chính (S06.05) bắt buộc tính số tiền booking đang giữ (`held`) và chờ chi (`soon`) từ **phần chia riêng của thợ chụp / studio trong `booking_party_shares`** (`role = 'photographer'`, `party_id = photographer_id`), thay vì toàn bộ `payments.amount` (tránh báo dư phần tiền của các đối tác vào thu nhập của thợ chụp).
6. **`listBookingMilestones` (`GET /v1/bookings/{bookingId}/milestones`):** cộng gộp số tiền (và hợp nhất trạng thái) của hai mốc `shoot` và `delivery` trên tất cả các khoản thanh toán đã `paid` (`initial` + `topup`) của `bookingId`, để client luôn nhận đúng 2 mốc chuẩn (`shoot`, `delivery`).
7. **`listBookings` (`GET /v1/bookings`) & `getBooking` (`GET /v1/bookings/{bookingId}`):**
   - Đối tác có dòng trong `booking_party_shares` đọc được danh sách booking của mình (`role = 'partner'`) và chi tiết `getBooking`.
   - **Lọc quyền riêng tư theo vai trò người đọc trên `getBooking`:** khi người gọi là một đối tác `P` (`party_id = P`, `role = 'partner'`), phản hồi chỉ trả các dòng `addons` và `partyShare` của chính `P`, ẩn giá gói của thợ chụp và ẩn các dòng/phần chia của đối tác khác; trường `pickup` chỉ trả cho `P` nếu `P` có dòng `kind = 'transport'` đang `active` (ngược lại `pickup = null`). Khách và thợ chụp/studio chính thấy đầy đủ toàn bộ `addons` và `partyShares`.
8. **`getContactLink` (`POST /v1/contact-links`):** `ContactLinkRequest` thêm trường tuỳ chọn `targetUserId?: Id` (xem ma trận §6.1).
9. **`getBookingContact` (`GET /v1/bookings/{bookingId}/contact`):** cho phép đối tác có phần chia `status = 'active'` đọc liên hệ khách khi booking đang trong cửa sổ mở khoá liên hệ.
10. **`submitReview` (`POST /v1/bookings/{bookingId}/review`):** `SubmitReviewRequest` cho phép đánh giá thợ chụp/studio (như cũ) kèm mảng tuỳ chọn `partners?: PartnerVerdictInput[]` (`{ partnerId, verdict, hits, reasons, text }`), hoặc gọi bổ sung chỉ với `partners` cho những đối tác chưa được đánh giá trên booking đó.
11. **`reviewVerification` (`POST /v1/staff/verifications/{uid}/review`):** giữ nguyên đường dẫn và cơ chế S21/S23.04; khi `uid` là `provider_type = 'partner'`, mức phí xác minh áp theo `verifications.kind = 'individual'` (99.000₫) và duyệt/từ chối/thu hồi cập nhật `photographers.verified` + `accepting_orders` như cá nhân.

---

## 5. Tiền, Mốc giải ngân, Bảng hoàn tiền & Thanh toán bù (Tasks 2–4)

### 5.1 Số học chốt phần chia (`booking_party_shares`)

Khi tạo booking (từ gói S04 hoặc từ báo giá S15.04) với giá chụp `service_price` và danh sách dòng dịch vụ đi kèm `addons`:

- Phần chia của thợ chụp / studio (`role = 'photographer'`, `party_id = photographer_id`):
  $$S_{\text{photo}} = \text{service\_price} + \sum_{l \in \text{addons},\; l.\text{partnerId} = \text{null}} l.\text{amount}$$
- Phần chia của mỗi đối tác $p$ có mặt trong `addons` (`role = 'partner'`, `party_id = p`):
  $$S_p = \sum_{l \in \text{addons},\; l.\text{partnerId} = p} l.\text{amount}$$
- Tổng thanh toán ban đầu:
  $$T = S_{\text{photo}} + \sum_p S_p$$

**Tương thích tuyệt đối với Phase 1:** khi booking không có dòng đối tác nào, `booking_party_shares` có duy nhất một dòng `(booking_id, photographer_id, 'photographer', T, 'active')`; mọi phép tính mốc, hoàn tiền, phí nền tảng, thuế khấu trừ và bút toán `ledger_entries` cho ra kết quả trùng khớp 100% đến từng đồng với booking Phase 1.

### 5.2 Phân bổ 2 mốc giải ngân, làm tròn, phí sàn & thuế khấu trừ

Theo Q2 và Q4, đối tác dùng cùng lịch 2 mốc của booking (`shoot`: `shot + 24h` không khiếu nại; `delivery`: `approved + 48h` không báo vấn đề) và tính phí/thuế độc lập trên từng phần chia:

1. **Chia mốc trên từng khoản thanh toán $P$ (`initial` hoặc `topup`):**
   - Mỗi khoản thanh toán $P$ có 2 dòng `payment_milestones`: mốc 1 (`shoot`) với tổng tiền $M_1 = \lfloor P \cdot w_1 / 100 \rfloor$ (mặc định $w_1 = 50$) và mốc 2 (`delivery`) với $M_2 = P - M_1$.
   - Mỗi khi `cancelPartnerLine` hoàn một phần tiền (`refundAmount > 0`) trên một khoản thanh toán $P$, hai mốc chưa giải ngân (`status = 'held'`) của $P$ được tính lại từ số dư còn giữ $P_{\text{held}} = P - \text{refundedAmount}$ ($M_1 = \lfloor P_{\text{held}} \cdot w_1 / 100 \rfloor$, $M_2 = P_{\text{held}} - M_1$; nếu $P_{\text{held}} = 0$ thì cả 2 mốc chuyển `refunded`), bảo đảm $M_1 + M_2$ luôn khớp tuyệt đối với tổng số dư các phần chia còn đang giữ trên $P$.
2. **Phân bổ cho từng bên khi nhả mốc:**
   - Gọi $\{S_i\}$ là phần chia còn được hưởng (`amount_vnd > 0`, với số dư chưa nhả `amount_vnd - released_vnd > 0`) thuộc khoản thanh toán $P$ của mọi bên trong `booking_party_shares`, với $S = \sum_i S_i$ — **kể cả phần chia có `status = 'cancelled'` nhưng vẫn còn giữ `amount_vnd > 0` do khách huỷ dòng muộn `< 48h`** (hàng 7 và 8 của Bảng §5.3).
   - **Tại mốc 1 (`shoot`):** với tổng tiền nhả hiệu lực $R_1$:
     - Mỗi đối tác $p$ nhận:
       $$\text{release}_{1, p} = \left\lfloor \frac{R_1 \cdot S_p}{S} \right\rfloor$$
     - Nếu khoản thanh toán có phần của thợ chụp ($S_{\text{photo}} > 0$, như mọi khoản `initial`), thợ chụp nhận toàn bộ phần còn lại (hấp thụ mọi số dư làm tròn theo R4):
       $$\text{release}_{1, \text{photo}} = R_1 - \sum_p \text{release}_{1, p}$$
     - Nếu khoản thanh toán là `topup` chỉ gồm các đối tác ($S_{\text{photo}} = 0$ trên riêng khoản `topup`), đối tác đầu tiên theo thứ tự `position` giữ phần dư lẻ $\le (k - 1)$ đồng ở mốc 1, và mốc 2 bù lại chính xác.
   - **Tại mốc 2 (`delivery`):** để không bên nào bị lệch dù 1₫ sau 2 mốc, số tiền nhả ở mốc 2 cho mỗi bên $i$ luôn được tính bằng **phần chia được hưởng còn lại của bên đó trừ đi số đã nhả ở mốc 1**:
     $$\text{release}_{2, i} = S_i - \text{release}_{1, i}$$
     Khi đó $\sum_i \text{release}_{2, i} = S - R_1 = R_2$, và tổng cả 2 mốc của từng bên $\text{release}_{1, i} + \text{release}_{2, i} = S_i$ khớp tuyệt đối 100%.
3. **Bút toán sổ cái & Chi trả hằng ngày (`createPayouts`):**
   - Mỗi lần nhả mốc ghi một dòng `ledger_entries(type = 'escrow_released', payment_id, account_owner_id = party_id, amount = release_{m, i})` cho từng bên có `release_{m, i} > 0`, và cộng `released_vnd` trên `booking_party_shares`.
   - Job `createPayouts` (10:00 mỗi ngày giờ Việt Nam) gom các bút toán `escrow_released` chưa chi theo `account_owner_id` (thợ chụp, studio, đối tác đều là `account_owner_id` có `payout_accounts` riêng).
   - Trên từng khoản chi của mỗi bên `party_id`:
     - `platform_fee = round(amount * platformFeeBp / 10000)` (mặc định `0%`, dùng chung `platformFeeBp` theo Q2);
     - `tax_withheld`: áp dụng hàm thuế hiện hành theo loại hình của chính `party_id` (đối tác là cá nhân nên chịu mức khấu trừ cá nhân hiện hành 7% giống thợ cá nhân/NAG; studio đã xác minh doanh nghiệp là 0%);
     - `amount_net = amount - platform_fee - tax_withheld`.

### 5.3 Bảng hoàn tiền đầy đủ (huỷ cả booking, huỷ dòng đối tác, trễ bàn giao & khiếu nại)

Gọi $T_{\text{held}} = \sum_{i:\; \text{amount\_vnd}_i - \text{released\_vnd}_i > 0} (\text{amount\_vnd}_i - \text{released\_vnd}_i)$ là tổng số tiền thực tế còn đang giữ của toàn bộ các dòng `booking_party_shares` tại thời điểm phát sinh sự kiện (luôn bảo toàn bất biến `gross_vnd = amount_vnd + refunded_vnd` trên từng dòng, bao gồm cả phần tiền giữ lại 50% hoặc 100% của dòng đối tác bị khách gỡ muộn `< 48h`, và loại trừ phần tiền đã hoàn trước đó). Thao tác `cancelPartnerLine(bookingId, partnerId)` luôn áp dụng lên **toàn bộ các dòng dịch vụ đang `active` của `partnerId` trên booking đó như một đơn vị đối tác duy nhất**, đồng thời tính lại các `payment_milestones` chưa giải ngân:

| # | Tình huống | Ai khởi xướng & Thời điểm | Tiền hoàn cho khách | Phần chia của thợ chụp / studio | Phần chia của đối tác mục tiêu $p$ | Phần chia của các đối tác khác (còn `amount_vnd > 0`) |
|---|---|---|---|---|---|---|
| 1 | Khách huỷ cả booking sớm | Khách · `≥ 48h` trước giờ chụp | **100%** $T_{\text{held}}$ | `0₫` (`cancelled`, `refunded_vnd += amount_vnd`) | `0₫` (`cancelled`, `refunded_vnd += amount_vnd`) | `0₫` (`cancelled`, `refunded_vnd += amount_vnd`) |
| 2 | Khách huỷ cả booking cận ngày | Khách · `24h – < 48h` trước giờ chụp | **50%** $T_{\text{held}}$ | Giữ **50%** `amount_vnd` hiện giữ (+ dư làm tròn lẻ đồng) | Giữ **50%** `amount_vnd` hiện giữ ($\lfloor \text{amount\_vnd}_p / 2 \rfloor$) | Giữ **50%** `amount_vnd` hiện giữ mỗi bên |
| 3 | Khách huỷ cả booking sát giờ | Khách · `< 24h` trước giờ chụp | **0₫** (0%) | Giữ **100%** `amount_vnd` hiện giữ | Giữ **100%** `amount_vnd` hiện giữ | Giữ **100%** `amount_vnd` hiện giữ mỗi bên |
| 4 | Thợ chụp / studio huỷ, từ chối, quá hạn nhận đơn hoặc lỗi studio không giao thợ | Thợ / Studio / Hệ thống · trước buổi chụp | **100%** $T_{\text{held}}$ | `0₫` | `0₫` | `0₫` |
| 5 | **Đối tác tự huỷ phần dịch vụ của mình** (`cancelPartnerLine`) | Đối tác $p$ · trước khi `shooting`/`shot` (kể cả sát giờ) | **100%** $S_p$ | **Giữ nguyên 100%** $S_{\text{photo}}$ | `amount_vnd = 0`, `refunded_vnd = gross_vnd`, `status = 'cancelled'` | **Giữ nguyên 100%** |
| 6 | **Khách gỡ riêng đối tác $p$** trước 48h (`cancelPartnerLine`) | Khách · `≥ 48h` trước giờ chụp | **100%** $S_p$ | **Giữ nguyên 100%** $S_{\text{photo}}$ | `amount_vnd = 0`, `refunded_vnd = gross_vnd`, `status = 'cancelled'` | **Giữ nguyên 100%** |
| 7 | **Khách gỡ riêng đối tác $p$** trong 24–48h (`cancelPartnerLine`) | Khách · `24h – < 48h` trước giờ chụp | **50%** $S_p$ ($\lfloor S_p \cdot 50 / 100 \rfloor$) | **Giữ nguyên 100%** $S_{\text{photo}}$ | `status = 'cancelled'`, `refunded_vnd = refund`, **giữ `amount_vnd` = 50% còn lại** ($S_p - \text{refund}$, tiếp tục giải ngân theo mốc) | **Giữ nguyên 100%** |
| 8 | **Khách gỡ riêng đối tác $p$** sát giờ `< 24h` (`cancelPartnerLine`) | Khách · `< 24h` trước giờ chụp | **0₫** (0%) | **Giữ nguyên 100%** $S_{\text{photo}}$ | `status = 'cancelled'`, `refund_percent = 0`, `refunded_vnd = 0`, **giữ `amount_vnd` = 100% $S_p$** (tiếp tục giải ngân theo mốc) | **Giữ nguyên 100%** |
| 9 | Khách huỷ phần bàn giao ảnh vì thợ trễ hạn (S05.08 `cancelLateDelivery`) | Khách · trạng thái `shot`, quá `deliveryDays` | Hoàn phần mốc 2 thuộc $S_{\text{photo}}$ | Giữ mốc 1 của $S_{\text{photo}}$, mất mốc 2 | Giữ đủ **100%** `amount_vnd` (nhả nốt phần mốc 2 của $p$ vì lỗi trễ ảnh thuộc thợ chụp) | Giữ đủ **100%** `amount_vnd` mỗi bên |
| 10 | Đối tác bỏ show / không thực hiện dịch vụ (khiếu nại S18 trên `partner_id = p`, Q3 & Q4) | Khách mở S18 · Staff xử lý `refund` / `split` | Hoàn **100%** $S_p$ (hoặc theo tỉ lệ `split` trên $S_p$) | Khi đang khiếu nại, mốc `payment_milestones` chuyển `disputed` (tạm đóng băng mọi phần chia của mốc đó); khi giải quyết xong, **nhả nguyên vẹn 100%** phần mốc của $S_{\text{photo}}$ | Giảm theo số hoàn; nếu mốc 1 đã lỡ chi trước đó thì ghi `adjustment` âm trên đối tác $p$ | Tạm đóng băng cùng mốc khi đang mở; **nhả nguyên vẹn 100%** khi giải quyết xong |

**Nguồn khoản thanh toán khi hoàn một dòng đối tác:**
- Nếu dòng của đối tác $p$ được trả từ một khoản `topup` riêng (`booking_addons.payment_id`), lệnh hoàn (`refunds`) rút trực tiếp từ `payment_id` của khoản `topup` đó; nếu dòng thuộc khoản `initial` (hoặc trải trên `initial` + `topup`), hệ thống phân bổ hoàn trên đúng các `payment_id` đã thu tiền các dòng của đối tác $p$ (ưu tiên khoản `topup` trước, rồi tới `initial`), đi qua cùng quy trình hoàn VietQR / ví hiện có (kèm cửa sổ xác nhận tài khoản nhận hoàn S22.04 cho `bank_qr`).

### 5.4 Luồng thanh toán bù (`addPartnerLine` & `payments.kind = 'topup'`)

1. **Khởi tạo (`POST /v1/bookings/{bookingId}/partner-lines`):**
   - Kiểm booking thuộc `request.user.uid`, trạng thái ∈ `('requested', 'accepted', 'upcoming')`, giờ bắt đầu buổi chụp chưa qua, không có khiếu nại mở.
   - Đọc dịch vụ từ `service_addons`, kiểm thuộc đối tác đang có `partner_links.status = 'active'` với `booking.photographer_id` và đối tác đang qua `order_gate`.
   - Kiểm không trùng `addon_id` đã có trên booking và tổng dòng `active` sau khi cộng ≤ 10. Nếu dòng mới có `kind = 'transport'` và booking chưa có `pickup`, bắt buộc request gửi kèm `pickup` hợp lệ (`pickup_required`).
   - Nếu cùng booking đang có một khoản `topup` khác ở `status = 'created'` chưa hết hạn, đánh dấu khoản `created` cũ sang `expired` trước khi mở khoản `topup` mới (tối đa 3 lần tạo QR mỗi lần thêm, giống quy tắc `createPayment`).
   - Tạo dòng `payments` với `kind = 'topup'`, `subject_type = 'booking'`, `subject_id = bookingId`, `payer_id = customer_id`, `payee_id = photographer_id`, `amount = Σ newLines.amount`, `topup_payload = { lines, pickup? }`, trả `PaymentInstructions`.
2. **Xác nhận tiền (`BookingSettler` khi nhận webhook / đối soát):**
   - Nhánh `payment.kind === 'topup'`:
     - Nếu booking vẫn ở `('requested', 'accepted', 'upcoming')`: chèn các dòng trong `topup_payload.lines` vào `booking_addons` (ghi `payment_id = payment.id`), upsert cộng `amount_vnd` và `gross_vnd` vào `booking_party_shares` cho từng `partner_id`, cộng `bookings.deposit_amount += payment.amount`, cập nhật `pickup` (nếu có), khởi tạo 2 mốc `payment_milestones` (`shoot`, `delivery`) trên `payment.id`, ghi bút toán `payment_received`, phát SSE và đẩy job `booking.partnerNotices`.
     - Nếu trong lúc khách chuyển khoản mà booking đã chuyển sang `cancelled` / `declined` / `expired` / `shooting` / `shot`: không sửa booking, tự động hoàn 100% khoản `topup` qua `refundLatePayment` với lý do `booking_closed_before_topup`.
3. **Hết hạn QR:** nếu khoản `topup` hết 15 phút mà chưa thanh toán, job quét thanh toán chuyển `payments.status = 'expired'`; booking gốc hoàn toàn không bị thay đổi.

---

## 6. Mở khoá liên hệ, Đánh giá, Thông báo & Realtime (Task 7)

### 6.1 Ma trận mở khoá liên hệ & điểm đón (`pickup`)

Cửa sổ mở khoá của một booking đã thanh toán giữ nguyên theo spec chính §3b.1: trạng thái ∈ `('requested', 'accepted', 'upcoming', 'shooting', 'shot', 'delivered', 'revision_requested', 'approved')` hoặc `completed` trong vòng 30 ngày kể từ `completed_at`. Trước khi thanh toán (`draft`) hoặc khi đã `declined`/`expired`/`cancelled` (hoặc với riêng một đối tác khi phần chia của đối tác đó đã `cancelled` hoàn toàn), liên hệ bị khoá (`contact_locked`).

| Người gọi \ Đích | Liên hệ Khách (`getBookingContact`) | Liên hệ Thợ chụp / Studio (`getContactLink`) | Liên hệ Đối tác A (`getContactLink` với `targetUserId = A`) | Liên hệ Đối tác B (`getContactLink` với `targetUserId = B`) | Trường `pickup` trên `Booking` |
|---|---|---|---|---|---|
| **Khách** | Luôn đọc được của mình | Mở khi booking trong cửa sổ mở khoá | Mở khi booking trong cửa sổ mở khoá **và** phần chia A đang `active` | Mở khi booking trong cửa sổ mở khoá **và** phần chia B đang `active` | Luôn đọc được |
| **Thợ chụp / Studio** (và thành viên được giao) | Mở khi booking trong cửa sổ mở khoá | — | Mở khi booking trong cửa sổ mở khoá **và** phần chia A đang `active` | Mở khi booking trong cửa sổ mở khoá **và** phần chia B đang `active` | Đọc được |
| **Đối tác A** (phần chia A đang `active`) | Mở khi booking trong cửa sổ mở khoá | Mở khi booking trong cửa sổ mở khoá | — | **Bị từ chối vĩnh viễn (`403 permission_denied`)** | Chỉ đọc được nếu A có dòng `kind = 'transport'` đang `active`; ngược lại `null` |
| **Đối tác đã `cancelled` hoặc người lạ** | `403 contact_locked` / `permission_denied` | `403 contact_locked` / `permission_denied` | `403 permission_denied` | `403 permission_denied` | `null` / `403` |

Mọi lần gọi `getContactLink` và `getBookingContact` đều ghi `contact_access_log` (không ghi số điện thoại) theo đúng chuẩn hiện có.

### 6.2 Đánh giá cà chua / gạch cho đối tác (S05.05)

- **Điều kiện được đánh giá:** booking ở trạng thái mở đánh giá (`approved`, `completed`, hoặc `reviewed`), khách là `booking.customer_id`, và đối tác `partnerId` có dòng trong `booking_party_shares` của booking đó chưa bị huỷ trước buổi chụp (`status = 'active'`, hoặc khách huỷ sát giờ `< 24h` với `refund_percent = 0`).
- **Đầu vào cho mỗi đối tác (`PartnerVerdictInput`):**
  - `partnerId`: UID đối tác;
  - `verdict`: `'tomato' | 'brick'`;
  - `hits`: số nguyên `1..10` (server tự tính `intensity = intensityOf(hits)`);
  - `reasons`: rỗng khi `'tomato'`; từ 1 đến 6 mã lý do khi `'brick'` (dùng tập mã chuẩn `late`, `not_as_portfolio`, `slow_delivery`, `attitude`, `price_changed`, `other`);
  - `text`: 10–1000 grapheme (lọc `findContactLeak`).
- **Tách biệt thống kê (R7):** mỗi đánh giá `subject_type = 'partner'` chạy `addVerdict` trên đúng dòng `photographers` có `user_id = partner_id` (cập nhật `tomato_count`, `brick_count`, `signed_sum`, `tomato_pct`, `score`, `review_count`). Điểm của thợ chụp chính và của studio không bị cộng hay trừ bởi bất kỳ đánh giá đối tác nào.
- **Đánh giá từng phần:** khách có thể gửi đánh giá thợ chụp trước rồi quay lại S05.05 đánh giá đối tác sau (hoặc gửi tất cả trong một lần gọi `submitReview`); đối tác nào đã có dòng trong `reviews` trên booking đó thì gọi lặp lại cho đối tác đó bị từ chối `conflict`.

### 6.3 Thông báo, Job (`booking.partnerNotices`) & Realtime SSE

#### Job sau commit (`pg-boss`)
Đăng ký job **`booking.partnerNotices`** trong `src/modules/booking/jobs.ts` (theo spec #170 §6.7: đẩy bằng `enqueue('booking.partnerNotices', payload)` trong cùng `unitOfWork`, xử lý at-least-once, chống trùng bằng khoá sự kiện deterministic trên bảng `notifications`, sau đó đẩy `platform.push`):

| Sự kiện (`kind`) | Người nhận | Nhãn / Nội dung tóm tắt | Đích mở trong app (`target`) |
|---|---|---|---|
| `partner_link_invited` | `partner_id` | "{Tên thợ/studio} mời bạn liên kết dịch vụ đi kèm" | `/me/partner` (S08.11) |
| `partner_link_responded` | `photographer_id` | "{Tên đối tác} đã chấp nhận / từ chối lời mời liên kết" | `/me/partners` (S08.12) |
| `partner_link_ended` | Bên còn lại | "{Tên} đã ngừng liên kết dịch vụ đi kèm" | `/me/partner` hoặc `/me/partners` |
| `partner_booking_paid` | Mỗi `partner_id` (`active`) | "Bạn có lịch dịch vụ mới ngày {ngày} cùng {Tên thợ}" | `/b/{bookingId}` (S05.02) |
| `partner_line_added` | `partner_id` mới + `photographer_id` | "Khách đã thêm dịch vụ {Tên dịch vụ} vào buổi chụp ngày {ngày}" | `/b/{bookingId}` (S05.02) |
| `partner_line_cancelled` | Khách + `photographer_id` (nếu đối tác huỷ); hoặc `partner_id` + `photographer_id` (nếu khách gỡ) | "Dịch vụ {Tên dịch vụ} đã huỷ · hoàn {số tiền}" | `/b/{bookingId}` (S05.02) |
| `partner_booking_updated` | Mỗi `partner_id` (`active`) | Buổi chụp được nhận / đổi lịch / huỷ cả buổi | `/b/{bookingId}` (S05.02) |
| `partner_reviewed` | `partner_id` | "Khách đã đánh giá dịch vụ của bạn cho buổi chụp ngày {ngày}" | `/me/partner` |

#### Bảng `watch → topic → endpoint` (SSE)

| Luồng theo dõi trong App | Topic SSE phát qua `emit(...)` | Đối tượng nhận (`audience`) | Endpoint App gọi lại |
|---|---|---|---|
| Danh sách liên kết của thợ hoặc đối tác | `user:<uid>:partner-links` | `{ uids: [photographerId, partnerId] }` | `GET /v1/partner-links` |
| Chi tiết booking (khách, thợ, thành viên được giao, mọi đối tác có dòng trong booking) | `booking:<bookingId>` | `{ uids: [customerId, photographerId, ...assigneeIds, ...partnerPartyIds] }` | `GET /v1/bookings/{bookingId}` |
| Danh sách việc / đặt lịch của từng bên | `user:<uid>:bookings` | `{ uids: [...] }` (cùng tập bên liên quan) | `GET /v1/bookings` |
| Thu nhập của đối tác | `user:<partnerId>:earnings` | `{ uids: [partnerId] }` | `GET /v1/partners/me/earnings` |

---

## 7. Màn hình App, Mock & Mã màn hình (Task 11)

### 7.1 Bảng mã màn hình mới & biến thể

Trong `app_flutter/lib/core/screen_codes.dart`, nhóm `S08` hiện đã dùng từ `S08.01` đến `S08.10` (`dayPricing`). Theo quy tắc *"màn mới lấy số `.yy` kế tiếp trong use case, không bao giờ đánh số lại"*, bổ sung **hai mã màn mới** `S08.11` và `S08.12`, cùng các biến thể trên màn sẵn có:

| Mã | Hằng số `ScreenCodes` | Tên màn / Biến thể | Route | Vai trò | Loại |
|---|---|---|---|---|---|
| **S08.11** | `partnerProfile` | Hồ sơ đối tác & liên kết (loại dịch vụ, trạng thái xác minh S21, lối vào dịch vụ đi kèm, lời mời & thợ đang liên kết) | `/me/partner` | đối tác (hoặc người dùng đăng ký làm đối tác) | **Mới** |
| **S08.12** | `partnerLinks` | Đối tác liên kết của thợ / studio (danh sách đối tác theo loại, trạng thái liên kết, mời đối tác) | `/me/partners` | thợ ảnh · studio | **Mới** |
| S08.06-partner | *(dùng `S08.06` / `S08.07`)* | Dịch vụ đi kèm của đối tác (cố định `kind` theo hồ sơ đối tác, ẩn chọn gói áp dụng) | `/me/addons` | đối tác | Biến thể |
| S04.01-partner-addons | *(dùng `S04.01`, `S04.03`)* | Chọn gói + khối "Thêm dịch vụ" gồm cả dịch vụ của đối tác liên kết (`"Thực hiện bởi {Tên} · 🍅 {pct}%"`) | `/u/:uid/book` | khách | Biến thể |
| S16.03-partner-addons | *(dùng `S16.03`, `S15.04`)* | Đính kèm dòng đối tác liên kết khi gửi báo giá & hiển thị từng dòng ở chi tiết báo giá | `/jobs/:id/quote`, `/jobs/:id/applications/:quoteId` | thợ ảnh · studio · khách | Biến thể |
| S05.02-partner-shares | *(dùng `S05.02`)* | Chi tiết booking: tách tiền theo từng bên, liên hệ riêng từng đối tác, thêm dòng đối tác (thanh toán bù → S04.04), huỷ riêng dòng đối tác; chế độ xem thu gọn cho đối tác | `/b/:id` | khách · thợ ảnh · studio · đối tác | Biến thể |
| S05.05-partners | *(dùng `S05.05`)* | Đánh giá & chia sẻ: thêm khối cà chua / gạch cho từng đối tác tham gia booking | `/b/:id/review` | khách | Biến thể |
| S06.05-partner | *(dùng `S06.05`, `S06.06`)* | Thu nhập đối tác (Đang giữ · Chờ chi trả · Đã nhận theo phần chia 2 mốc, nối tài khoản nhận tiền S06.06) | `/work/earnings` | đối tác | Biến thể |

### 7.2 Thiết kế chi tiết các màn

1. **S08.11 · Hồ sơ đối tác & liên kết (`/me/partner`):**
   - **Điểm vào:** Cài đặt S09.02 (dòng `"Hồ sơ đối tác dịch vụ"` khi đã là đối tác, hoặc `"Trở thành đối tác dịch vụ"` khi chưa có vai trò thợ/studio), thông báo lời mời liên kết.
   - **Bố cục:**
     - Khối hồ sơ: chip loại dịch vụ (`Trang điểm`, `Xe đưa đón`, `Trang phục`, `Khác` — khoá đổi loại khi đang có dịch vụ đi kèm thuộc loại cũ), ô giới thiệu ngắn (`headline` ≤ 120 ký tự), thành phố hoạt động.
     - Thẻ trạng thái nhận đơn (S21): `"Đã xác minh · Đang nhận đơn"` (tích xanh), hoặc `"Chưa nhận đơn · Hoàn tất xác minh để dịch vụ hiện với khách"` dẫn sang S21.02, hoặc thẻ cảnh báo đỏ nếu đang bị staff tạm ngưng (`suspendedReason`).
     - Hàng điều hướng: `"Dịch vụ của tôi · {n}/10 đang bật"` → S08.06; `"Thu nhập & tài khoản nhận tiền"` → S06.05 (`S06.05-partner`).
     - Khối **"Lời mời liên kết"**: mỗi thẻ hiện avatar, tên thợ/studio, % cà chua, nút viền `"Từ chối"` và nút nhỏ `"Chấp nhận"`.
     - Khối **"Đang liên kết"**: danh sách thợ/studio `active`, menu `…` → `"Ngừng liên kết"` mở sheet xác nhận nút đỏ (`"Các buổi chụp đã đặt trước đó vẫn giữ nguyên phần dịch vụ của bạn."`).
   - **Nút chính duy nhất (`AppButton.primary`):** `"Lưu hồ sơ"` khi đang tạo/sửa hồ sơ (hoặc `"Thêm dịch vụ"` khi hồ sơ đã lưu nhưng chưa có dịch vụ nào).

2. **S08.12 · Đối tác liên kết của thợ / studio (`/me/partners`):**
   - **Điểm vào:** Cài đặt S09.02 (nhóm Nhận việc), liên kết `"Đối tác dịch vụ"` ở đầu màn S08.06.
   - **Bố cục:**
     - Dòng giải thích ngắn: `"Dịch vụ đang bật của đối tác đã xác minh sẽ hiện cho khách khi đặt gói hoặc nhận báo giá của bạn."`
     - Danh sách nhóm theo loại (`Trang điểm`, `Xe đưa đón`, `Trang phục`, `Khác`); mỗi thẻ hiện avatar, tên đối tác, tích xanh (hoặc nhãn `"Chưa nhận đơn"` / `"Tạm ngưng"` màu trầm nếu chưa qua gate), `% cà chua`, số dịch vụ đang bật, nhãn `"Đang liên kết"` hoặc `"Đã mời · chờ trả lời"`, menu `…` → `"Ngừng liên kết"` / `"Thu hồi lời mời"` (sheet xác nhận nút đỏ).
     - Trạng thái trống: `"Chưa liên kết đối tác nào"` / `"Mời chuyên viên trang điểm, nhà xe hoặc bên trang phục có tài khoản riêng để khách chọn kèm gói chụp."`
   - **Nút chính duy nhất:** `"Mời đối tác"` ở chân màn → mở sheet tìm/nhập ID đối tác và gửi `invitePartner`.

3. **S04.01 / S04.03 / S04.06 · Khách đặt lịch có dòng đối tác:**
   - **S04.01:** khối `"Thêm dịch vụ"` gom theo `kind`; dòng của thợ không có nhãn phụ chủ sở hữu, dòng của đối tác có dòng phụ `"Thực hiện bởi {Tên đối tác} · 🍅 {pct}%"` (hoặc `"Thực hiện bởi {Tên đối tác}"` khi chưa có đánh giá). Quy tắc tick `per_booking`, bộ đếm `per_person`/`per_item` và nút chính `"Tiếp tục · {tổng}"` giữ nguyên.
   - **S04.06:** nếu có bất kỳ dòng `kind = 'transport'` nào (của thợ hoặc của đối tác nhà xe), hiện ô `"Điểm đón"` bắt buộc và dòng phụ `"Chỉ thợ chụp và nhà xe của buổi chụp thấy điểm đón."`.
   - **S04.03:** bảng `MoneyBreakdown` liệt kê giá gói và từng dòng dịch vụ (ghi tên đối tác bên dưới dòng đối tác), dòng tổng `"Thanh toán 100%"`, dòng chữ phụ nêu tiền được giữ và giải ngân theo 2 mốc cho thợ và đối tác.

4. **S05.02 · Chi tiết booking (ba góc nhìn theo vai trò):**
   - **Khách:**
     - Khối `"Dịch vụ đi kèm"` nhóm các dòng theo bên thực hiện (dịch vụ của thợ chụp, rồi từng đối tác kèm tên, số tiền và nhãn `"Đã huỷ · hoàn {số tiền}"` / `"Đã huỷ muộn · không hoàn"` nếu đã huỷ).
     - Khi booking đã thanh toán và trong cửa sổ mở khoá: mỗi đối tác đang `active` có nút `ContactDial` nhỏ để gọi / Zalo / WhatsApp trực tiếp cho đối tác đó.
     - Khi booking ở `requested`/`accepted`/`upcoming` (trước giờ chụp): có nút viền `"Thêm dịch vụ"` (mở sheet chọn dịch vụ đối tác còn trống → chọn phương thức thanh toán → tạo khoản `topup` → mở S04.04) và trên mỗi nhóm đối tác đang `active` có mục chữ đỏ `"Huỷ dịch vụ của {Tên đối tác}"` → mở sheet xác nhận nút đỏ gọi `cancelPartnerLine(bookingId, partnerId)` (huỷ toàn bộ các dòng đang `active` của đối tác đó trên booking như một đơn vị và hiển thị rõ số tiền được hoàn theo mốc 48h/24h của R5).
   - **Thợ chụp / Studio:**
     - Khối tiền tách bạch: **`"Phần của bạn · {S_photo}"`** và **`"Phần đối tác · {Σ S_p}"`** (liệt kê từng đối tác và trạng thái `Đang hiệu lực` / `Đã huỷ`), giúp thợ thấy rõ số tiền thực tính vào thu nhập của mình. Có `ContactDial` liên hệ từng đối tác `active`.
   - **Đối tác (mở từ danh sách việc của đối tác S06.01):**
     - Chỉ hiện ngày giờ, địa điểm chụp, `pickup` (chỉ khi đối tác là `transport`), danh sách dòng dịch vụ của chính mình và **`"Phần của bạn · {S_p}"`**; ẩn giá gói của thợ và ẩn các đối tác khác.
     - Hàng liên hệ có `ContactDial` cho Khách và `ContactDial` cho Thợ chụp/Studio.
     - Khi chưa bắt đầu chụp: có chữ đỏ `"Huỷ phần dịch vụ của tôi"` → sheet xác nhận nút đỏ (`"Khách sẽ được hoàn 100% ({S_p}). Buổi chụp của thợ vẫn tiếp tục."`).

5. **Quy chuẩn giao diện bắt buộc:**
   - Dùng `AppColors` / `AppSpace` / `AppRadius` từ `tokens.g.dart` (theme tối mặc định và theme sáng), biểu tượng qua `AppIcons`, không dùng `package:flutter/material.dart`.
   - Đúng một `AppButton.primary` mỗi màn hình; mọi nút huỷ dòng / ngừng liên kết là nút đỏ bên trong sheet xác nhận.
   - Toàn bộ chuỗi giao diện khai báo trong `lib/l10n/app_vi.arb` (`flutter gen-l10n`), không hard-code tiếng Việt.
   - Bố cục không tràn ở chiều rộng `320dp` và hệ số chữ `1,3×`.
   - Khi cài đặt Task 11, cập nhật đồng bộ: `docs/design/ui-mock.html`, bảng mã màn ở `docs/superpowers/specs/2026-10-01-remaining-screens.md` §2, `app_flutter/lib/core/screen_codes.dart`, `docs/superpowers/specs/screens/booking.md`, `docs/superpowers/specs/screens/photographer.md`, `docs/superpowers/specs/data-model/domain-model.md` và `docs/superpowers/specs/data-model/relational-schema.md`.

---

## 8. Kế hoạch kiểm thử & Nghiệm thu (Tasks 2–12)

1. **Domain (`packages/domain` — Tasks 2–4):**
   - Vai trò `partner`: chỉ nhận `kind` ∈ `('makeup','transport','outfit','other')`; từ chối `saveAddon` khác `kind`, có `serviceIds` không rỗng, vượt 10 dịch vụ `active`, giá ngoài `10.000–50.000.000₫` hoặc vi phạm `findContactLeak`; từ chối đặt lịch trực tiếp vào `partner`.
   - Liên kết `partner_links`: mời, chấp nhận, từ chối, chấm dứt, mời lại sau khi đã `ended`/`declined`, chặn trùng cặp đang mở và tự mời chính mình.
   - Định giá & chốt nháp (`priceAddonLines`, `buildBookingDraft`, `submitQuote`): chấp nhận dịch vụ của đối tác liên kết `active` đã qua `order_gate`; ném `addon_not_applicable` khi chưa liên kết hoặc liên kết đã `ended`; ném `addon_changed` khi đối tác chưa xác minh hoặc đang `suspended_at != null`; ném `pickup_required` khi dòng đối tác là `transport` mà thiếu `pickup`.
   - Số học phần chia & mốc: $\sum S_i = T$; chia 2 mốc với số tiền lẻ đồng (phần dư thuộc thợ chụp ở mốc 1, mốc 2 nhả chính xác $S_i - \text{release}_{1,i}$ để tổng 2 mốc khớp 100% từng bên); booking không có đối tác sinh bút toán giống hệt Phase 1.
   - Hoàn tiền & thanh toán bù: đủ 10 tình huống ở Bảng §5.3; `addPartnerLine` chỉ gắn dòng khi khoản `topup` đã `paid`, hết hạn QR không sửa booking, chuyển tiền muộn khi booking đã đóng tự động hoàn 100%.
2. **Migration & PostgreSQL Stores (`booking-be` — Task 5):**
   - Bộ test hợp đồng port chạy xanh trên cả `Memory*Store` và `Pg*Store` (Testcontainers PostgreSQL 16), gồm kiểm tra ràng buộc CHECK/UNIQUE và chạy lại khi xung đột `SERIALIZABLE`.
3. **API, Phân quyền, Job & Realtime (`booking-be` — Tasks 6–9):**
   - Test mọi endpoint mới và mở rộng: thành công, sai đầu vào (`400`), chưa đăng nhập (`401`), sai vai trò / không phải bên của booking (`403`), xung đột trạng thái (`409`), và gọi lặp cùng `Idempotency-Key` cho `invitePartner`, `cancelPartnerLine`, `addPartnerLine`.
   - Test cách ly quyền riêng tư: đối tác A không xem được giá gói của thợ, không xem được phần chia của đối tác B, gọi `getContactLink` sang đối tác B bị `403 permission_denied`, đối tác `makeup` không thấy `pickup`.
   - Test đánh giá: một booking lưu được đồng thời đánh giá thợ chụp, studio và nhiều đối tác; điểm `photographers` của từng đối tác tăng độc lập, điểm thợ chụp chính không đổi.
   - Test job `booking.partnerNotices` chạy lặp 2 lần không tạo thông báo trùng; SSE phát đúng `user:<uid>:partner-links`, `booking:<id>`, `user:<uid>:bookings`, `user:<partnerId>:earnings`.
   - Test staff `suspendPartner` / `unsuspendPartner` ẩn/hiện dịch vụ tức thời và ghi `audit_log`; `reviewVerification` hoạt động đúng cho tài khoản `partner`.
4. **App Flutter (`app_flutter` — Tasks 10–12):**
   - Snapshot `test/data/contracts/openapi.yaml` và `contract-world.json` đồng bộ với `booking-be`; adapter HTTP vượt qua bộ test hợp đồng với fake repository.
   - Widget test cho `S08.11`, `S08.12`, `S04.01` (dòng đối tác), `S05.02` (3 góc nhìn khách / thợ / đối tác, thêm dòng `topup`, huỷ dòng đối tác), `S05.05` (đánh giá đối tác), `S06.05` (thu nhập đối tác) ở `320dp`, `textScaler 1.3`, theme tối & sáng; `flutter analyze` và `dart run tool/affected_test.dart origin/develop --run` xanh 100%.
