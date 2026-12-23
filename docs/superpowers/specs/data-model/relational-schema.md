# Lược đồ quan hệ (chuẩn đích) và ánh xạ từ Firestore

Chuẩn đích là PostgreSQL 15+ (với PostGIS tuỳ chọn). Đây là **mô hình chuẩn** để mọi cài đặt (Firestore hiện tại, SQL sau này) cùng tham chiếu. Quy chuẩn kiểu ở [README.md](README.md) mục 2; thực thể và enum ở [domain-model.md](domain-model.md).

## 1. Quy ước DDL

- Bảng và cột `snake_case`; khoá chính `id text` (hoặc khoá ghép); thời điểm `timestamptz`; ngày `date`; giờ `time`; tiền `bigint` + `currency char(3) not null default 'VND'`.
- Enum lưu `text` kèm `CHECK (… IN (…))` (không dùng kiểu `ENUM` của PostgreSQL để thêm giá trị không cần khoá bảng; hoặc dùng bảng tra khi danh mục lớn).
- Mọi bảng có `created_at timestamptz not null default now()`; bảng có cập nhật có `updated_at`; bảng nội dung người dùng có `deleted_at`.
- Khoá ngoại `ON DELETE RESTRICT` mặc định; liên kết con thuần (ảnh của bài, thành viên chat) `ON DELETE CASCADE`.
- Tên ràng buộc: `pk_<bảng>`, `fk_<bảng>_<cột>`, `ck_<bảng>_<ý>`, `ux_<bảng>_<cột>`, `ix_<bảng>_<cột>`.

```sql
-- Dùng trong mọi bảng cần cập nhật
create or replace function set_updated_at() returns trigger as $$
begin new.updated_at = now(); return new; end $$ language plpgsql;
```

## 2. Bảng

### 2.1 Tài khoản, tệp

```sql
create table files (
  id               text primary key,
  owner_user_id    text,                          -- fk users (thêm sau để tránh vòng)
  storage_provider text not null,                 -- 's3' | 'external' | ('firebase' cho tệp cũ)
  storage_key      text not null,                 -- khoá trong kho, KHÔNG phải URL
  mime_type        text not null,
  size_bytes       bigint not null check (size_bytes >= 0),
  width            int, height int,
  blurhash         text,
  purpose          text check (purpose is null or purpose in ('avatar','chat','share','delivery_sample','portfolio','document','claim_proof')),  -- be#77 thêm 'viewpoint_photo', xem §2.23
  status           text not null default 'ready' check (status in ('pending','processing','ready','failed')),
  failure          text check (failure is null or failure in ('unsupported','too_large','unreadable','processing_error')),
  thumb_key        text,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  unique (storage_provider, storage_key)
);
create index ix_files_owner on files (owner_user_id);
create index ix_files_sweep on files (status, created_at) where status <> 'ready';

create table users (
  id           text primary key,                  -- = uid Firebase hiện tại
  display_name text not null default '',
  avatar_file_id text references files(id),
  role         text check (role in ('customer','photographer')),   -- null tới khi chọn
  city         text,
  locale       text not null default 'vi',
  account_status text check (account_status in ('active','deletion_pending')), -- #205
  restore_until timestamptz,                     -- #205: hạn khôi phục 30 ngày khi deletion_pending
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  deleted_at   timestamptz
);
alter table files add constraint fk_files_owner foreign key (owner_user_id) references users(id);

create table user_contacts (                      -- 🔒 riêng tư
  user_id        text primary key references users(id) on delete cascade,
  phone_e164     text not null check (phone_e164 ~ '^\+[0-9]{8,15}$'),
  phone_verified boolean not null default false,
  allow_zalo     boolean not null default true,
  allow_whatsapp boolean not null default false,
  updated_at     timestamptz not null default now()
);

create table auth_identities (                    -- 🔒
  id         text primary key,
  user_id    text not null references users(id) on delete cascade,
  provider   text not null check (provider in ('password','google','facebook','apple','oidc')),
  subject    text not null,                       -- uid/sub ở nhà cung cấp
  email      text,
  created_at timestamptz not null default now(),
  unique (provider, subject)
);

create table push_tokens (                         -- 🔒 thay users.fcmTokens (spec §6.9, be#49)
  user_id         text not null references users(id) on delete cascade,
  installation_id text not null check (installation_id ~ '^[A-Za-z0-9]{8,40}$'),
  provider        text not null check (provider in ('fcm','apns')),
  token           text not null unique,
  platform        text not null check (platform in ('android','ios')),
  last_seen_at    timestamptz not null default now(),
  created_at      timestamptz not null default now(),
  primary key (user_id, installation_id)
);

create table account_deletions (                  -- 🔒 #205 chỉ server đọc/ghi; Firestore: account_deletions/{uid}
  uid          text primary key references users(id) on delete cascade,
  status       text not null check (status in ('pending','restored','purging','done','blocked')),
  requested_at timestamptz not null default now(),
  restore_until timestamptz not null,             -- requested_at + 30 days
  done         text[] not null default '{}',      -- các bước purge đã chạy xong (idempotent)
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);
create index ix_account_deletions_due on account_deletions (status, restore_until);
```

### 2.2 Danh mục (taxonomy) và nhiếp ảnh gia

```sql
create table taxonomy_items (
  id         text primary key,                    -- mã ổn định: 'portrait', 'natural_light', 'vi'
  grp        text not null check (grp in ('specialty','style','extra','language','audience','area')),
  label_vi   text not null,
  parent_id  text references taxonomy_items(id),  -- khu vực lồng nhau
  sort_order int not null default 0,
  active     boolean not null default true
);
create index ix_taxonomy_items_grp on taxonomy_items (grp, sort_order);

create table photographers (
  user_id              text primary key references users(id) on delete cascade,
  bio                  text not null default '',
  years_experience     smallint check (years_experience between 0 and 50),
  service_city         text,
  service_area_code    text references areas(code) deferrable initially deferred,   -- be#66: khu vực chọn từ danh mục; service_city giữ tên hiển thị
  needs_area_confirmation boolean not null default false,   -- be#66: chỉ chủ hồ sơ đọc; bật khi chữ thành phố cũ không khớp khu nào, tắt khi lưu mã
  service_lat          double precision, service_lng double precision,
  service_radius_km    smallint,
  cover_file_id        text references files(id),
  verified             boolean not null default false,
  verified_at          timestamptz,
  onboarding_complete  boolean not null default false,
  accepts_inquiries    boolean not null default true,
  hidden_from_discovery boolean not null default false, -- #205 (S22.03) ẩn khỏi gợi ý và tìm kiếm
  deletion_pending     boolean not null default false, -- #205 khoá khi tài khoản chờ xoá
  -- dẫn xuất (use case ghi)
  -- 2026-10-06: rating_avg thay bằng các cột cà chua/gạch (migration 1791676800001_tomato_brick.sql, #130)
  tomato_count         int not null default 0,
  brick_count          int not null default 0,
  signed_sum           numeric(8,2) not null default 0,
  tomato_pct           smallint not null default 0 check (tomato_pct between 0 and 100),
  score                numeric(4,3) not null default 0 check (score between -1 and 1),
  review_count         int not null default 0,
  completed_count      int not null default 0,
  response_minutes_median int,
  starting_price       bigint,
  next_free_date       date,
  has_day_pricing      boolean not null default false,  -- #52: refreshPriceSummary (giá theo ngày)
  skills_completeness  smallint not null default 0 check (skills_completeness between 0 and 100),
  skills_completeness_next text check (skills_completeness_next in ('specialties', 'levels', 'evidence', 'styles', 'languages', 'audiences', 'extras')),
  skills_completeness_next_after smallint check (skills_completeness_next_after between 0 and 100),
  skills_evidence_removed_at timestamptz,
  follower_count       int not null default 0, -- dẫn xuất (trigger đếm lại, #143)
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now()
);

create table photographer_contact_channels (      -- công khai: chỉ cờ
  photographer_id text primary key references photographers(user_id) on delete cascade,
  call_enabled     boolean not null default false,
  zalo_enabled     boolean not null default false,
  whatsapp_enabled boolean not null default false
);

create table photographer_contact_numbers (       -- 🔒 không bao giờ ra ngoài use case
  photographer_id text primary key references photographers(user_id) on delete cascade,
  phone_e164      text not null check (phone_e164 ~ '^\+[0-9]{8,15}$'),
  zalo_phone_e164 text, whatsapp_phone_e164 text
);

create table services (
  id               text primary key,
  photographer_id  text not null references photographers(user_id) on delete cascade,
  name             text not null,
  specialty_id     text references taxonomy_items(id),
  duration_minutes int not null check (duration_minutes > 0),
  price            bigint not null check (price > 0),
  currency         char(3) not null default 'VND',
  photo_count      int, edited_count int, delivery_days int,
  cover_file_id    text references files(id),
  active           boolean not null default true,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);
create index ix_services_photographer on services (photographer_id) where active;

-- Dịch vụ đi kèm (2026-10-08): chỉ server ghi; tối đa 10 dòng active mỗi nhà cung cấp (bất biến 25).
create table service_addons (
  id           text primary key,
  provider_id  text not null references photographers(user_id) on delete cascade,
  kind         text not null check (kind in ('makeup','retouch','transport','outfit','other')),
  name         text not null check (char_length(name) between 2 and 60),
  description  text check (char_length(description) <= 200),
  price_vnd    bigint not null check (price_vnd between 10000 and 50000000),
  unit         text not null check (unit in ('per_booking','per_person','per_item')),
  max_qty      smallint not null check (max_qty between 1 and 10),
  active       boolean not null default true,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);
create index ix_service_addons_provider on service_addons (provider_id) where active;
-- Gói mà dịch vụ áp dụng; không có dòng nào = mọi gói (Firestore: serviceIds = []).
create table service_addon_services (
  addon_id   text not null references service_addons(id) on delete cascade,
  service_id text not null references services(id) on delete cascade,
  primary key (addon_id, service_id)
);

create table photographer_specialties (
  photographer_id text not null references photographers(user_id) on delete cascade,
  specialty_id    text not null references taxonomy_items(id),
  level           smallint not null check (level between 1 and 3),
  years           smallint,
  primary key (photographer_id, specialty_id)
);
create table photographer_specialty_evidence (
  photographer_id text not null,
  specialty_id    text not null,
  post_id         text not null,                  -- fk posts (thêm sau)
  primary key (photographer_id, specialty_id, post_id),
  foreign key (photographer_id, specialty_id) references photographer_specialties on delete cascade
);
create table photographer_skill_tags (
  photographer_id text not null references photographers(user_id) on delete cascade,
  grp  text not null check (grp in ('style','extra','language','audience')),
  item_id text not null references taxonomy_items(id),
  primary key (photographer_id, grp, item_id)
);

create table availability_days (
  photographer_id text not null references photographers(user_id) on delete cascade,
  day     date not null,
  state   text not null check (state in ('off','booked','pending')),
  booking_id text,                                -- fk bookings (thêm sau)
  event_id   text,                                -- fk events (thêm sau)
  primary key (photographer_id, day)
);
```

#### Danh mục khu vực và địa điểm nổi bật (be#66)

Migration `1797420000001_content_areas.sql` (cụm `content`): danh mục khu vực 2 cấp (34 tỉnh/thành sau sáp nhập 2025 và các khu con) thay cho danh sách thành phố gõ tay. Mã khu vực là slug ổn định, không đánh số lại (`hcm-q1`, `hue`, `can-tho`…); seed upsert theo mã, không xoá dữ liệu người dùng. Đọc qua `GET /v1/areas*`, `GET /v1/places/suggest` và `GET /v1/config` (`areas`).

```sql
create extension if not exists pg_trgm;

create table areas (
  code         text primary key check (code ~ '^[a-z0-9][a-z0-9-]{0,63}$'),
  parent_code  text references areas(code) deferrable initially deferred,
  level        text not null check (level in ('province','area')),   -- tỉnh/thành hoặc khu (quận, thành phố thuộc tỉnh, điểm du lịch)
  name         text not null,
  name_key     text not null,                                         -- tên bỏ dấu, hạ chữ (foldVietnamese), bỏ tiền tố "tp.", "thanh pho", "tinh"
  lat          double precision not null check (lat between -90 and 90),
  lng          double precision not null check (lng between -180 and 180),
  geog         geography(Point, 4326) generated always as (ST_SetSRID(ST_MakePoint(lng, lat), 4326)::geography) stored,
  sort_order   int not null default 0,
  active       boolean not null default true,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),   -- trigger trg_areas_updated_at
  check ((level = 'province') = (parent_code is null))
);
create index ix_areas_name_key_trgm on areas using gin (name_key gin_trgm_ops);
create index ix_areas_parent on areas (parent_code, sort_order);
create index ix_areas_geog on areas using gist (geog);

create table area_aliases (                          -- tên viết tắt, không dấu, tên cũ trước 2025
  alias_key  text not null check (alias_key <> ''),
  area_code  text not null references areas(code) on delete cascade deferrable initially deferred,
  kind       text not null check (kind in ('abbr','unaccented','former','other')),
  primary key (alias_key, area_code)
);
create index ix_area_aliases_area on area_aliases (area_code);
create index ix_area_aliases_trgm on area_aliases using gin (alias_key gin_trgm_ops);

create table hot_places (                            -- địa điểm nổi bật gợi ý khi gõ; có thể trỏ tới một điểm chụp (`spots`)
  id          text primary key,
  area_code   text not null references areas(code) deferrable initially deferred,
  name        text not null,
  name_key    text not null,
  kind        text not null check (kind in ('old_quarter','park','beach','cafe','studio','landmark','mountain','other')),
  lat         double precision not null check (lat between -90 and 90),
  lng         double precision not null check (lng between -180 and 180),
  geog        geography(Point, 4326) generated always as (ST_SetSRID(ST_MakePoint(lng, lat), 4326)::geography) stored,
  cover_url   text,
  priority    int not null default 100 check (priority >= 0),
  spot_id     text references spots(id) on delete set null deferrable initially deferred,
  active      boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()   -- trigger trg_hot_places_updated_at
);
create unique index ux_hot_places_area_name on hot_places (area_code, name_key);
create index ix_hot_places_area on hot_places (area_code, priority) where active;
create index ix_hot_places_geog on hot_places using gist (geog);
create index ix_hot_places_name_key_trgm on hot_places using gin (name_key gin_trgm_ops);

create table user_recent_places (                    -- nơi người dùng chọn gần đây (đưa lên đầu gợi ý)
  user_id   text not null references users(id) on delete cascade deferrable initially deferred,
  kind      text not null check (kind in ('hot_place','spot')),
  place_id  text not null,
  used_at   timestamptz not null default now(),
  primary key (user_id, kind, place_id)
);
create index ix_user_recent_places_used on user_recent_places (user_id, used_at desc);
```

Cột mã khu vực của các bảng khác (migration `1797420000003_content_area_codes.sql`): `photographers.service_area_code`, `photographers.studio_area_code` và `studio_addresses.area_code` (xem §2.9), mỗi cột khoá ngoại tới `areas(code)`. `photographers.needs_area_confirmation` bật khi job điền lại không khớp được chữ `service_city` cũ với khu nào; ứng dụng hiện một dải "Chọn lại khu vực hoạt động của bạn" ở S09.02 cho chủ hồ sơ, và lưu một mã (S08.05 `PUT …/contact-setup` với `area.areaCode`) tắt cờ.

### 2.3 Nội dung

```sql
create table posts (
  id              text primary key,
  author_id       text not null references users(id),
  kind            text not null check (kind in ('work','real_shoot','event_share')),
  photographer_id text references photographers(user_id),
  service_id      text references services(id),
  booking_id      text,                           -- fk bookings (thêm sau), với real_shoot
  caption         text not null default '',
  location_name   text, lat double precision, lng double precision, geohash text,
  specialty_id    text,                           -- #52 R11: chip chuyên môn của Home; khoá hai cột (grp, id) như dưới
  specialty_grp   text generated always as (case when specialty_id is null then null else 'specialty' end) stored,
  style_id        text,
  style_grp       text generated always as (case when style_id is null then null else 'style' end) stored,
  spot_id         text,                           -- #52 R11: điểm chụp được gắn; fk_posts_spot thêm cùng bảng spots
  in_portfolio    boolean not null default false,
  like_count      int not null default 0,
  save_count      int not null default 0,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  deleted_at      timestamptz,
  check (kind <> 'work' or (photographer_id is not null and service_id is not null)),
  foreign key (specialty_grp, specialty_id) references taxonomy_items(grp, id),
  foreign key (style_grp, style_id) references taxonomy_items(grp, id)
);
-- #52: lat/lng của bài lấy từ điểm chụp, không bao giờ từ toạ độ người dùng.
create index ix_posts_feed on posts (kind, created_at desc) where deleted_at is null;
create index ix_posts_photographer on posts (photographer_id, created_at desc) where deleted_at is null;
create index ix_posts_geohash on posts (geohash) where deleted_at is null;
alter table photographer_specialty_evidence add constraint fk_evidence_post foreign key (post_id) references posts(id) on delete cascade; -- thêm ở #52 (sau khi có posts)

create table post_images (
  post_id  text not null references posts(id) on delete cascade,
  position smallint not null,
  file_id  text not null references files(id),
  primary key (post_id, position)
);
create table post_hashtags (
  post_id text not null references posts(id) on delete cascade,
  tag     text not null check (tag = lower(tag)),
  primary key (post_id, tag)
);
create index ix_post_hashtags_tag on post_hashtags (tag);

create table likes               (user_id text not null references users(id) on delete cascade, post_id text not null references posts(id) on delete cascade, created_at timestamptz not null default now(), primary key (user_id, post_id));
create table saves               (user_id text not null references users(id) on delete cascade, post_id text not null references posts(id) on delete cascade, created_at timestamptz not null default now(), primary key (user_id, post_id));
create table saved_photographers (user_id text not null references users(id) on delete cascade, photographer_id text not null references photographers(user_id) on delete cascade, created_at timestamptz not null default now(), primary key (user_id, photographer_id));
create table follows             (follower_id text not null references users(id) on delete cascade, photographer_id text not null references photographers(user_id) on delete cascade, created_at timestamptz not null default now(), primary key (follower_id, photographer_id));

-- be#63: điểm chụp người dùng đã lưu (S19, tối đa 200 mỗi người); bỏ lưu là xoá dòng.
-- spot_id không cascade: điểm chỉ lưu trữ (`archived`), không xoá; điểm lưu trữ vẫn được liệt kê nhưng không mở được.
create table saved_spots (
  user_id    text not null references users(id) on delete cascade,
  spot_id    text not null references spots(id),   -- spots ở §2.11
  created_at timestamptz not null default now(),
  primary key (user_id, spot_id)
);
create index ix_saved_spots_user on saved_spots (user_id, created_at desc, spot_id desc); -- trang "Đã lưu", mới lưu trước
create index ix_saved_spots_spot on saved_spots (spot_id);                               -- người đã lưu một điểm (thông báo)

-- be#63: dấu "đã gửi tin của điểm" để job hằng ngày không báo lại người đã lưu. Khoá:
-- spot_season_<spotId>_<yyyymm> (điểm vào mùa, một lần mỗi tháng) và
-- spot_weekend_<spotId>_<yyyymmdd của thứ Bảy sắp tới> (thợ nhận chụp cuối tuần). Không khoá ngoại.
create table spot_notice_marks (
  key        text primary key,
  created_at timestamptz not null default now()
);
```

**Check-in tại điểm chụp (be#64, spec `../2026-12-12-checkin-heatmap-design.md`).** Ba bảng dưới đây khớp migration của backend. Check-in là bài có `spot_id` (nguồn `post`) hoặc bàn giao đã duyệt của booking có `spot_id` (nguồn `handover`); vị trí là của điểm, không có toạ độ người dùng.

```sql
create table checkins (
  id         text primary key,
  user_id    text not null references users(id) on delete cascade,
  spot_id    text not null references spots(id),
  source     text not null check (source in ('post','handover')),
  source_id  text not null,                       -- posts.id hoặc bookings.id
  taken_at   timestamptz not null,                -- created_at của bài, hoặc shot_at của booking
  created_at timestamptz not null default now(),
  unique (source, source_id)
);
create index ix_checkins_user on checkins (user_id, taken_at desc, id desc);
create index ix_checkins_spot on checkins (spot_id, taken_at desc);

-- đếm sẵn cho bản đồ mật độ; cập nhật cùng giao dịch ghi check-in, job content.reconcileCheckins đếm lại
create table checkin_spot_days (
  spot_id text not null references spots(id),
  day     date not null,                          -- theo Asia/Ho_Chi_Minh
  n       int  not null check (n >= 0),
  primary key (spot_id, day)
);

create table checkin_settings (
  user_id         text primary key references users(id) on delete cascade,
  timeline_public boolean not null default false,
  updated_at      timestamptz not null default now()
);
```

Job (be#64): `content.backfillHandoverCheckins` (`10 4 * * *`) tạo check-in cho bàn giao đã duyệt chưa có dòng; `content.reconcileCheckins` (`30 4 * * *`) đếm lại `checkin_spot_days` từ `checkins`. Ô bản đồ không lưu: nhóm `left(spots.geohash, p)` lúc đọc.

### 2.4 Đặt lịch, thanh toán, tiền treo

> **Chỉnh theo be#53 (API tự host, migration `1795500000001_money_payments` / `…002_money_payouts_verification`).** DDL bên dưới giữ bản gốc; khi lệch, migration là nguồn đúng:
> - `payments.subject_type` thêm `verification_fee`, `payment_group`; `status` thêm `awaiting_group`; `provider` thêm `fake` (chỉ khi `FAKE_PAYMENTS=1` ngoài production). Cột mới: `paid_at`, `payout_id` (FK `payouts`), `payable_amount`, `fee_bp`, `line_kind`, `group_id` (FK `payments`), `payee_kind`. `payee_id` null = nền tảng (hoặc Chụp ngay chưa có thợ).
> - `ux_payments_transfer_code` chỉ duy nhất trong các khoản đang mở (`status = 'created'`); khoản đã đóng được dùng lại mã.
> - Mốc tiền là bảng `payment_milestones` (khoá `payment_id, kind`); `booking_milestones` thành **view** trên bảng đó (thêm cột `payment_id`).
> - `ledger_entries` thêm `platform_account` (`platform_escrow` / `platform_revenue`), `subject_type`/`subject_id`, loại `tax_withheld`, `deposit_received` (tên cũ).
> - `refunds`: đúng một trong `payment_id` / `transfer_record_id` (`ck_refunds_target`).
> - Bỏ view `payer_payment_rows`: lịch sử S22.01 là truy vấn (quy tắc trạng thái của domain `payerRowOf`, không lặp trong SQL).
> - `payout_accounts.account_number_enc` là `text` (chuỗi AccountCipher `v1:<iv>:<tag>:<data>`); `payouts` thêm `updated_at`; `payout_items` khoá `(payout_id, position)` để một đợt trả cả hai mốc của một khoản.

> **Chỉnh theo be#54 (API tự host, migration `1795700000001_booking_core` … `…004_booking_entry`).** DDL bên dưới giữ bản gốc; khi lệch, migration là nguồn đúng:
> - `bookings` và `booking_events` đã có từ giai đoạn 1 (`1790812800003`) và `chats.fk_chats_booking` trỏ vào chúng, nên `booking_core` **sửa tại chỗ**, không tạo lại (một migration đã gộp không bao giờ sửa, tạo lại thì mọi cơ sở dữ liệu lỗi): ràng buộc trạng thái theo `BOOKING_STATUSES` của domain (thêm `shooting`, `shot`, `delivered`, `revision_requested`, `approved`, kẻo chuyển trạng thái giao hàng hỏng lúc COMMIT), `ck_bookings_amounts` như DDL dưới, `deposit_provider` thêm `fake`, `cancelled_by` thêm `studio_fault`; khoá ngoại khách và thợ thành `deferrable initially deferred` vì một đơn vị công việc ghi cả hàng cha lẫn hàng con.
> - Bỏ khoá ngoại `bookings.service_id` → `services`: booking báo giá có `service_id ''` và booking giờ lẻ mang id ưu đãi giờ, còn `service_*` chỉ là bản chụp. Bỏ khoá ngoại `booking_events.actor_id` → `users`: sự kiện hệ thống có actor `system`, không có hàng `users`.
> - Cột `bookings` ngoài DDL, để tài liệu `Booking` của domain vào-ra nguyên vẹn (**be#55 không thêm lại các cột giao hàng**): `service_price_kind`, `service_rule_name` (giá chốt theo ngày, #316); `escrow_status`, `deposit_refunded`, `refund_account_needed`; `completed_at`; `dispute_id` (không khoá ngoại: `disputes` chưa có bảng trên API, be#55); `source`, `job_id`, `quote_id` (không khoá ngoại: be#57), `terms`; giao hàng `revisions_included`, `revisions_used`, `revisions_granted`, `delivery_round`, `delivery_days` (nullable, không default vì vắng ≠ 7 trong tài liệu), `delivery_cancelled_at`, `delivery_cancel_due_at`, `delivery_cancel_refunded`, `shot_at`, `delivered_at`, `approved_at`, `check_until`, `auto_approve_at`, `auto_approve_notice_at`, `extra_round`, `samples_purge_after`, `samples_purged`; điểm chụp `spot_id`, `spot_schedule_id`, `slot_offer_id`; vé vào cửa `entry_event_id`, `entry_visit_day`, `entry_items`, `entry_provider_ticket`, `entry_waived_provider`, `entry_waived_guests`, `entry_waived_guest_count`, `entry_amount`, `entry_registration_id`, `group_id`; vé và hỏi chụp `pass_code4`, `checked_in_at`, `shoot_question_at`, `shoot_question_until`, `shoot_denied_at`; studio `is_studio`, `assignee_*`, `assign_*`, `assigned_at`, `assign_reminders_sent`, `studio_fault`, `assignment_returned`.
> - Yêu cầu đổi thợ của khách là sáu cột `change_at`, `change_note`, `change_respond_by`, `change_status`, `change_decline_reason`, `change_answered_at`, không phải `change_request jsonb`: job quét lọc theo trạng thái và hạn trả lời (`ix_bookings_change_due`). Chỉ `studio_fault`, `assignment_returned`, `terms`, `extra_round`, `entry_items`, `checkout`, `pickup_point` còn là `jsonb`.
> - `ux_bookings_active_day` thu hẹp thành chỉ mục một phần cho booking cá nhân không thuộc điểm chụp: `where not is_studio and spot_schedule_id is null and status in ('requested','accepted','upcoming','shooting')`. Lý do: domain đặt nhiều booking một ngày cho một studio (sức chứa giữ ở `studio_day_load_bookings`) và nhiều khung giờ một ngày cho một điểm chụp (giữ ở `spot_day_intervals`); khoá chính `availability_days` vẫn chặn trùng ngày của thợ cá nhân.

> **Chỉnh theo be#55 (API tự host, migration `1796400000001_delivery_tables`: giao hàng S05, đánh giá, khiếu nại và luồng hỗ trợ S18).** DDL bên dưới giữ bản gốc; khi lệch, migration là nguồn đúng:
> - **Không thêm lại** cột giao hàng của `bookings` và `bookings.dispute_id` / `event_registrations.dispute_id`: be#54 đã tạo (không khoá). be#55 chỉ thêm hai khoá muộn `fk_bookings_dispute` (`bookings.dispute_id` → `disputes`) và `fk_event_registrations_dispute` (`event_registrations.dispute_id` → `disputes`), cùng `fk_payments_dispute`, `fk_support_threads_dispute`, `fk_disputes_thread`, `fk_disputes_registration`, `fk_disputes_event` (mọi khoá `deferrable initially deferred`).
> - Chỉ mục cho job đồng hồ: `ix_bookings_auto_approve (auto_approve_at) where status = 'delivered'`, `ix_bookings_check_until (check_until) where status = 'approved'`, `ix_bookings_samples_purge (samples_purge_after) where samples_purged is not true and samples_purge_after is not null and status in ('completed','reviewed')` (`samples_purged` để NULL khi hoàn tất nên vị ngữ là "is not true"; phủ cả booking đã đánh giá: lời hứa 90 ngày vẫn đúng sau khi đánh giá).
> - Bảng mới: `booking_delivery_staged` (mẫu đã tải lên, chưa thuộc vòng nào; §2.9), `reviews` (§2.4, kèm cột studio), `support_threads`, `support_thread_participants`, `support_messages`, `disputes`, `dispute_evidence` (§2.5). Cột mới `photographers.punctual_mentions` (§4).
> - `disputes.opened_by` nhận `'customer'` và `'system'` ngay từ migration này (`ck_disputes_opened_by`; `'system'` do mục 2.14: câu trả lời "Không diễn ra" bị bỏ 48 giờ); `disputes.payment_id` có khoá `fk_disputes_payment`, `provider_id` null = sự kiện nền tảng.
> - `booking_milestones` không tạo ở be#54: là view của be#53 trên `payment_milestones`.
> - `booking_addons` thêm `position` (giữ thứ tự dịch vụ khách chọn, `ux_booking_addons_position`). `availability_days` thêm `schedule_id`, `spot_id` (bản ghi ngày của domain, điểm chụp #194) và trạng thái `spot`, `full`.
> - `service_addon_services` thêm `position` (thứ tự gói nhà cung cấp đã chọn) và `ix_service_addons_provider` là `(provider_id, id)` không có điều kiện `active`, vì chủ đọc cả dịch vụ đã tắt; giới hạn 10 dịch vụ đang bật do use case kiểm dưới khoá hàng của nhà cung cấp.
> - `fk_availability_days_booking` là `on delete cascade` (DDL dưới không có): ngày giữ chỗ không còn nghĩa khi booking đã bị xoá (draft bị dọn), nên hàng ngày đi theo. `MemoryBookingStore.deleteBooking` cố ý **không** xoá ngày, vì use case tự gọi `deleteAvailabilityDay` trong cùng đơn vị công việc; cascade chỉ là lưới an toàn của PostgreSQL, không phải hành vi mà domain dựa vào.
> - `posts.booking_id` có khoá ngoại `fk_posts_booking` (`on delete set null`) từ `booking_core`, vì be#52 để cột này chưa có khoá cho tới khi booking có đơn vị sở hữu. Các khoá `fk_bookings_spot_schedule`, `fk_bookings_slot_offer`, `fk_bookings_entry_event`, `fk_bookings_entry_registration`, `fk_bookings_group` thêm ở `booking_entry` khi bảng cha đã có.


> **Chỉnh theo be#162 (API tự host, migration `1797984000001_money_fee_rewards`: phần thưởng góp điểm giảm phí, spec [`../2026-12-22-user-spot-walks-design.md`](../2026-12-22-user-spot-walks-design.md) §6.3, §6.4, §8).** DDL bên dưới giữ bản gốc; khi lệch, migration là nguồn đúng:
> - Bảng mới `fee_rewards` (DDL ngay sau `ledger_entries`): mỗi lượt đi bộ người dùng được đăng (be#161) cho đúng một phần thưởng (`ux_fee_rewards_source (source, source_id)`); một khoản thanh toán dùng tối đa một phần thưởng (`ux_fee_rewards_payment` một phần trên `payment_id`). Chỉ module `money` ghi bảng này; `content` gọi `grantFeeReward` / `revokeFeeRewardsOfSource` trong đơn vị công việc của đăng / gỡ lượt đi.
> - `payments` thêm `discount_amount bigint not null default 0` và `discount_bp int` (1–10 000): giảm giá đóng băng trên khoản lúc tạo (`ck_payments_discount_pair`: `discount_amount = 0` ⇔ `discount_bp` null). `amount` luôn là số khách trả (đã trừ giảm giá); giá vẫn ở `bookings.deposit` / `dispatch.instant_requests.amount_vnd`.
> - `payout_items` thêm `discount bigint not null default 0`: phần giảm giá dòng chi mang theo, `round(discount × gross / payments.amount)` (gross = mốc hoặc phần chưa hoàn); `fee` = 0, thuế tính trên `amount + discount` (giá gốc, chờ kế toán trả lời §13), `net = amount − tax`, nên thợ nhận như đơn thường (lệch ≤ 1 ₫ mỗi dòng). Báo cáo thuế S23.13 và CSV có cả `gross` (đã trả) và `grossBeforeDiscount`.
> - `bookings.discount_vnd` và `dispatch.instant_requests.discount_vnd` (`bigint not null default 0`): bản sao giảm giá của khoản để trả về wire (`discountVnd`) và tính báo giá huỷ trên số tiền đã trả.
> - Sổ cái: lần tính chi trả đầu tiên ghi `free_order_marks { free: false, fee_bp: 0, waived_bp: discount_bp }` và một bút toán `platform_subsidy` `round(discount × (amount − refunded) / amount)`, ghi chú `spot_reward:<rewardId>` (như be#67, giữ mãi).
> - Xoá tài khoản: bước purge `delete_fee_rewards` (thứ tự 85) xoá phần thưởng `available` / `revoked`; phần thưởng `reserved` / `used` ở lại cùng khoản (hồ sơ thuế). Xuất dữ liệu có mục `feeRewards`.

```sql
create table bookings (
  id               text primary key,
  customer_id      text not null references users(id),
  photographer_id  text not null references photographers(user_id),
  service_id       text not null references services(id),
  service_name     text not null,                 -- snapshot gói
  service_price    bigint not null check (service_price > 0),
  service_duration_minutes int not null,
  day              date not null,
  start_time       time not null,
  end_time         time not null check (end_time > start_time),
  place_name       text, place_lat double precision, place_lng double precision,
  note             text,
  pickup_name      text,                          -- chỉ khi có dịch vụ transport (#190); không bao giờ ở bảng công khai
  pickup_point     jsonb,                         -- {lat, lng}
  status           text not null check (status in ('draft','requested','accepted','declined','expired','cancelled','upcoming','completed','reviewed')),
  deposit_amount   bigint not null check (deposit_amount >= 0),
  remaining_amount bigint not null check (remaining_amount >= 0),
  currency         char(3) not null default 'VND',
  deposit_provider text check (deposit_provider in ('momo','vnpay')),
  checkout         jsonb,                         -- chỉ draft: BookingCheckout do create_payment ghi (QR, hạn, mã chuyển khoản)
  payable_until    timestamptz,                   -- chỉ draft: job dọn xoá draft từ lúc này
  deposit_paid_at  timestamptz, deposit_refunded_at timestamptz,
  accept_deadline  timestamptz,
  cancelled_by     text check (cancelled_by in ('customer','photographer','system')),
  cancel_reason    text, cancelled_at timestamptz, cancel_refund_percent smallint,
  chat_id          text,                          -- fk chats (thêm sau)
  reviewed_at      timestamptz,                   -- submit_review ghi; status không đổi ('reviewed' chỉ còn là trạng thái cũ đọc được)
  version          int not null default 1,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  -- từ #129: deposit_amount = tổng, remaining_amount = 0; tổng = service_price + Σ booking_addons.amount_vnd (#190, kiểm trong use case, không còn check một bảng)
  check (remaining_amount = 0 or deposit_amount + remaining_amount >= service_price)
);

create table booking_addons (                     -- bản chụp dịch vụ đi kèm lúc đặt (#190)
  booking_id     text not null references bookings(id) on delete cascade,
  addon_id       text not null,
  kind           text not null check (kind in ('makeup','retouch','transport','outfit','other')),
  name           text not null,
  unit           text not null check (unit in ('per_booking','per_person','per_item')),
  unit_price_vnd bigint not null check (unit_price_vnd > 0),
  qty            int not null check (qty between 1 and 10),
  amount_vnd     bigint not null check (amount_vnd = unit_price_vnd * qty),
  primary key (booking_id, addon_id)
);
create index ix_bookings_customer on bookings (customer_id, status, day);
create index ix_bookings_photographer on bookings (photographer_id, status, day);
create unique index ux_bookings_active_day on bookings (photographer_id, day) where status in ('requested','accepted','upcoming');

create table booking_events (
  id         text primary key,
  booking_id text not null references bookings(id) on delete cascade,
  status     text not null,
  actor_id   text references users(id),
  at         timestamptz not null default now()
);
create index ix_booking_events_booking on booking_events (booking_id, at);

create table booking_contacts (                   -- 🔒
  booking_id     text primary key references bookings(id) on delete cascade,
  name           text not null,
  phone_e164     text,
  allow_zalo     boolean not null default true,
  allow_whatsapp boolean not null default false,
  redacted_at    timestamptz
);

alter table availability_days add constraint fk_avail_booking foreign key (booking_id) references bookings(id);
alter table posts add constraint fk_posts_booking foreign key (booking_id) references bookings(id);

create table payments (
  id              text primary key,
  subject_type    text not null check (subject_type in ('booking','event_registration','instant_request','verification_fee')),
  subject_id      text not null,
  payer_id        text not null references users(id),  -- khách trả (Firestore `payerId`); S22.01 và chặn xoá tài khoản (#205, #141)
  payee_id        text references users(id),      -- nhiếp ảnh gia / chủ sự kiện nhận tiền; null = nền tảng
  provider        text not null check (provider in ('momo','vnpay')),
  method          text check (method in ('bank_qr','momo','zalopay','domestic_card','intl_card')),  -- cách khách trả; null với vé cũ
  amount          bigint not null check (amount >= 0),
  currency        char(3) not null default 'VND',
  status          text not null check (status in ('created','paid','expired','needs_review','refunded','partially_refunded')),
  transfer_code   text,                           -- 'PB XXXXXX', duy nhất trên mọi khoản có mã (ux_payments_transfer_code)
  expires_at      timestamptz,                    -- created_at + 15 phút; chuyển từ lúc này là chuyển muộn
  received_amount bigint check (received_amount >= 0),  -- tổng đã tính vào amount (thiếu thì cộng dồn)
  instructions    jsonb,                          -- PaymentInstructions cho client (QR, tài khoản, hạn)
  payer_bank_code text,                           -- #201: ngân hàng của người chuyển
  payer_bank_name text,                           -- #201: tên ngân hàng hiển thị
  payer_account_enc text,                         -- #201: số tài khoản người chuyển đã mã hoá AES-256-GCM
  payer_account_last4 text,                       -- #201: 4 số cuối tài khoản người chuyển
  payer_holder_name text,                         -- #201: tên chủ tài khoản người chuyển (in hoa, bỏ dấu)
  refunded_amount bigint check (refunded_amount >= 0),  -- #201: tổng VND đã hoàn trên payment
  escrow_status   text not null default 'held' check (escrow_status in ('held','released','paid_out','partially_refunded','refunded','disputed')),
  release_after   timestamptz,                    -- hết cửa sổ khiếu nại
  released_at     timestamptz,
  dispute_reason  text,                           -- do open_dispute ghi (mã DisputeReason; bản ghi trước S18 là chữ tự do); không hiện cho người nhận
  disputed_at     timestamptz,
  dispute_id      text,                           -- #142: khiếu nại đang/đã giữ khoản này (FK disputes, thêm ở 2.5a)
  dispute_milestone text check (dispute_milestone in ('shoot','delivery')),  -- #142: mốc bị giữ; null = giữ cả khoản (không có mốc)
  dispute_prev_escrow_status text check (dispute_prev_escrow_status in ('held','partially_refunded')),  -- #142: chỉ khi giữ cả khoản
  provider_ref    text,
  raw             jsonb,                          -- phản hồi thô của cổng
  idempotency_key text not null unique,
  event_id        text,                           -- vé: sự kiện của đăng ký (FK thêm ở 2.6)
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);
create index ix_payments_subject on payments (subject_type, subject_id);
create index ix_payments_payer on payments (payer_id, created_at desc);  -- #205 chặn xoá, #141 lịch sử của khách
create unique index ux_payments_transfer_code on payments (transfer_code) where transfer_code is not null;
create index ix_payments_reconcile on payments (status, created_at) where status = 'created' and method is not null;  -- job đối soát và hết hạn
create index ix_payments_event on payments (event_id, status, escrow_status) where event_id is not null;
create index ix_payments_release on payments (escrow_status, release_after) where escrow_status = 'held';

create table refunds (
  id              text primary key,                    -- khoá chống trùng gửi sang cổng
  payment_id      text references payments(id),        -- null cho khoản hoàn của chuyển khoản chưa khớp (#342 D7); trong Firestore là '' và ánh xạ sang NULL khi nạp vào SQL
  transfer_record_id text,                             -- #342: FK payment_notifications(id) (thêm sau khi tạo bảng đó); bản ghi chuyển khoản mà khoản hoàn gửi trả (reason = 'unmatched_transfer')
  subject_type    text check (subject_type in ('booking','event_registration','instant_request','verification_fee')),  -- null cho khoản hoàn của chuyển khoản chưa khớp (không có chủ thể)
  amount          bigint not null check (amount > 0),
  percent         smallint check (percent between 0 and 100),
  status          text not null check (status in ('awaiting_account','pending','done','failed')),  -- #201: awaiting_account
  method          text not null default 'gateway' check (method in ('gateway','bank_transfer')),   -- #201: bank_transfer cho bank_qr
  destination_bank_code text,                          -- #201: ngân hàng nhận hoàn
  destination_bank_name text,                          -- #201: tên ngân hàng nhận hoàn
  destination_account_enc text,                        -- #201: số tài khoản nhận hoàn mã hoá
  destination_account_last4 text,                      -- #201: 4 số cuối tài khoản nhận hoàn
  destination_holder_name text,                        -- #201: tên chủ tài khoản nhận hoàn
  destination_source text check (destination_source in ('payer','customer')), -- #201: nguồn gốc tài khoản
  confirm_by      timestamptz,                         -- #201/#141: hạn xác nhận tài khoản (created_at + 24 giờ khi có tài khoản người chuyển; null: chờ khách)
  candidate_bank_code text,                            -- #141: tài khoản khác khách đã tra tên ở S22.04 (xoá khi rời awaiting_account)
  candidate_bank_name text,
  candidate_account_enc text,                          -- #141: mã hoá AES-256-GCM như destination_account_enc
  candidate_account_last4 text,
  candidate_holder_name text,                          -- #141: tên ngân hàng trả về (in hoa, bỏ dấu)
  account_lookups_day date,                            -- #141: ngày VN của các lần tra tên
  account_lookups_count smallint not null default 0 check (account_lookups_count between 0 and 20),  -- #141: tối đa 20 lần mỗi ngày mỗi lệnh hoàn
  attempts        integer not null default 0,          -- #201: số lần đã gửi lệnh hoàn sang cổng/ngân hàng
  last_attempt_at timestamptz,                         -- #201: lần gửi gần nhất, dùng cho retry
  failure_reason  text,                                -- #201: mã hoặc lý do lỗi từ cổng/ngân hàng
  manual          boolean not null default false,
  from_escrow     boolean not null default true,       -- false: tiền trả lại ngay khi nhận (thừa, chuyển lần hai, trễ), chưa từng vào ký quỹ
  reason          text,                                -- vd overpaid_excess, underpaid_expired, late_transfer, extra_transfer, unmatched_transfer, duplicate_verification_fee, stale_verification_fee
  provider_ref    text,                                -- giao dịch của cổng mà tiền được hoàn từ đó; với hoàn thủ công là mã giao dịch ngân hàng
  manual_by       text,                                -- #342 D9: uid staff ghi nhận hoàn thủ công
  manual_paid_at  date,                                -- #342 D9: ngày chuyển tay (giờ Việt Nam)
  manual_note     text,                                -- #342 D9: lý do staff nhập
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  -- #342: đúng một trong hai: khoản hoàn của một payment, hoặc của một chuyển khoản chưa khớp
  check ((payment_id is not null and transfer_record_id is null) or (payment_id is null and transfer_record_id is not null))
);
create index ix_refunds_pending on refunds (status, last_attempt_at) where status = 'pending';
create index ix_refunds_awaiting on refunds (status, confirm_by) where status = 'awaiting_account';
-- #342 (S23.03). Firestore: `(status, createdAt)` cho tab Thất bại và Chờ khách chọn tài khoản; `(status, lastAttemptAt)` đã có cho Chờ quá lâu và thẻ "Hoàn tiền thất bại"; `(status, manual, updatedAt DESC)` cho Đã hoàn thủ công.
create index ix_refunds_status_created on refunds (status, created_at);
create index ix_refunds_manual_done on refunds (status, manual, updated_at desc);

-- #141 S22.01 lịch sử thanh toán của khách. Firestore giữ hình chiếu do trigger ghi (`users/{uid}/payments/{paymentId}`,
-- `users/{uid}/private/paymentTotals`); máy chủ riêng đọc view này. Mã trạng thái theo `payerRowOf` (Decision 3 kế hoạch S22),
-- phần tiêu đề (tên thợ, gói, tên sự kiện, số vé, khu Chụp ngay) join từ chủ thể khi đọc.
create view payer_payment_rows as
select
  p.id as payment_id, p.payer_id, p.subject_type, p.subject_id, p.event_id, p.method, p.created_at,
  p.payee_id is null as to_platform,
  r.refunding_amount, r.refunded_amount, r.excess_amount,
  case
    when r.awaiting_choosable then 'refund_account_needed'
    when r.unsettled > 0 then 'refunding'
    when p.escrow_status = 'disputed' then 'disputed'
    when p.status = 'refunded' or p.escrow_status = 'refunded' then 'refunded'
    when p.escrow_status in ('released','paid_out') then case when r.policy_count > 0 then 'partially_refunded' else 'released' end
    else 'held'
  end as status
from payments p
left join lateral (
  select
    coalesce(sum(amount) filter (where status <> 'done'), 0) as refunding_amount,
    coalesce(sum(amount) filter (where status = 'done'), 0) as refunded_amount,
    coalesce(sum(amount) filter (where not from_escrow), 0) as excess_amount,
    count(*) filter (where from_escrow) as policy_count,
    count(*) filter (where status in ('pending','failed','awaiting_account')) as unsettled,
    bool_or(status = 'awaiting_account' and subject_type in ('booking','event_registration')) as awaiting_choosable
  from refunds where payment_id = p.id
) r on true
where p.status in ('paid','partially_refunded','refunded') or coalesce(p.received_amount, 0) > 0
   or exists (select 1 from refunds x where x.payment_id = p.id);
-- amount (số khách đã chuyển), held_amount (theo mốc booking_milestones khi có) và chữ chi tiết từng lệnh hoàn
-- ("Vietcombank •••• 6789") tính trong use case đọc như `payerRowOf`; tổng "Đang giữ / Đang hoàn" = sum trên các dòng
-- status in ('held','disputed','refund_account_needed','refunding').

create table payment_notifications (              -- 🔒 chỉ máy chủ; khoá chống trùng của webhook
  id          text primary key,                   -- '{provider}_{txn_id}'
  provider    text not null,
  txn_id      text not null,                      -- mã giao dịch của tổ chức trung gian
  raw         text,                               -- nội dung gốc của webhook
  received_at timestamptz not null,               -- giờ nhận tiền (UTC) do bên cổng báo
  outcome     text not null check (outcome in ('paid','paid_with_refund','partial','refunded','needs_review')),
  payment_id  text references payments(id),       -- null khi needs_review (không khớp khoản nào)
  amount      bigint check (amount is null or amount > 0),   -- #342: số tiền nhận (null ở bản ghi cũ)
  content     text,                               -- #342: nội dung chuyển khoản nguyên văn
  payer_bank_name text,                           -- #342: người chuyển (không bao giờ số tài khoản đầy đủ)
  payer_account_last4 char(4),
  payer_name  text,
  review_status text check (review_status in ('open','resolved')),   -- #342: quyết định của staff với needs_review
  review_resolution text check (review_resolution in ('assigned','refunded','dismissed')),
  review_refund_id text references refunds(id),
  review_decided_by text, review_decided_at timestamptz, review_note text,
  unique (provider, txn_id)
);
-- #342 (S23.12). Firestore: `payment_notifications (review.status, receivedAt)` và `(review.status, review.decidedAt DESC)`; `payments (amount, createdAt)` cho gợi ý khoản thanh toán.
alter table refunds add constraint fk_refunds_transfer_record foreign key (transfer_record_id) references payment_notifications(id);
create index ix_payment_notifications_review_received on payment_notifications (review_status, received_at);
create index ix_payment_notifications_review_decided on payment_notifications (review_status, review_decided_at desc);
create index ix_payments_amount_created on payments (amount, created_at);

create table payout_accounts (                    -- 🔒
  id                 text primary key,
  user_id            text not null references users(id) on delete cascade,
  bank_code          text not null,
  account_number_enc bytea not null,              -- mã hoá ở tầng ứng dụng/KMS
  account_last4      char(4) not null,
  holder_name        text not null,
  name_status        text not null default 'matched' check (name_status in ('matched','pending_review','staff_confirmed')),
  active_from        timestamptz not null default now(),   -- đổi tài khoản: now() + 72 giờ; không chi trước thời điểm này
  active             boolean not null default true,
  created_at         timestamptz not null default now(),
  deactivated_at     timestamptz
);
create unique index ux_payout_accounts_active on payout_accounts (user_id) where active;

create table payouts (
  id             text primary key,
  payee_id       text not null references users(id),
  account_id     text not null references payout_accounts(id),
  amount         bigint not null check (amount > 0),     -- tổng gộp của các khoản
  platform_fee   bigint not null default 0 check (platform_fee >= 0),   -- hoa hồng (mặc định 0)
  tax_withheld   bigint not null default 0 check (tax_withheld >= 0),   -- thuế khấu trừ (thợ cá nhân)
  amount_net     bigint not null check (amount_net >= 0 and amount_net = amount - platform_fee - tax_withheld),   -- số chuyển thật
  fee_rate_bp    int not null default 0,           -- tỉ lệ đã dùng (basis point), ghi lại để lịch sử không đổi
  tax_rate_bp    int not null default 0,
  first_payout   boolean not null default false,   -- chưa có lô nào của tài khoản đã chi hoặc đã duyệt
  currency       char(3) not null default 'VND',
  status         text not null check (status in ('pending','needs_approval','on_hold','processing','paid','failed')),
  reference      text,                             -- mã giao dịch ngân hàng
  idempotency_key text,                            -- = id lô
  provider       text,                             -- 'fake' tới khi có tổ chức trung gian
  approved_by    text,                             -- be#59 R5: nhân viên (có thể không có hàng trong users)
  approved_at    timestamptz,
  failure_reason text,
  hold_reason    text,
  held_from      text,                             -- #163: trạng thái trước khi staff tạm giữ (pending|needs_approval); Firestore: heldFrom
  created_by     text,                             -- nhân viên tạo lô (có thể không có hàng trong users); job tự động ghi null (Firestore: 'system:createPayouts')
  created_at     timestamptz not null default now(),
  scheduled_at   timestamptz, paid_at timestamptz,
  processing_at  timestamptz,                      -- lúc chuyển sang processing (S23.02 "Đang xử lý lâu")
  rerun_at       timestamptz,                      -- #163: staff đã bấm "Chạy lại" lô failed; Firestore: rerunAt
  rerun_by       text                              -- uid, hoặc 'cli:<user>'; Firestore: rerunBy
);
create index ix_payouts_status_processing on payouts (status, processing_at);   -- #163: tab "Đang xử lý lâu"; Firestore: `(status, processingAt)`
create index ix_payouts_status_paid on payouts (status, paid_at desc);          -- #163: tab "Đã chi"; Firestore: `(status, paidAt DESC)`
create index ix_payouts_account_created on payouts (account_id, created_at desc);   -- #163: lịch sử chi của tài khoản; Firestore: `(accountId, createdAt DESC)`
create index ix_payouts_account_history on payouts (account_id, status, created_at desc);   -- 'đã có lô đã chi/đã duyệt tới tài khoản này' và '3 lô xong gần nhất' (limit 1 và 3); Firestore: hai chỉ mục ghép của `payouts`
create table payout_items (
  payout_id  text not null references payouts(id) on delete cascade,
  payment_id text not null references payments(id),
  amount     bigint not null check (amount > 0),
  fee        bigint not null default 0,            -- phí và thuế tính trên từng khoản: round(amount × bp / 10000)
  tax        bigint not null default 0,
  net        bigint not null,                      -- amount − fee − tax
  discount   bigint not null default 0,            -- be#162: phần giảm giá nền tảng chịu của dòng (báo cáo thuế)
  primary key (payout_id, payment_id)
);

create table ledger_entries (                     -- bất biến, chỉ thêm
  id              text primary key,
  type            text not null check (type in ('payment_received','deposit_received','ticket_received','refund_issued','escrow_released','payout_paid','tax_withheld','platform_fee','fee_charged','adjustment')),
  payment_id      text references payments(id),
  refund_id       text references refunds(id),
  payout_id       text references payouts(id),
  account_owner_id text references users(id),      -- người được ghi có (nhiếp ảnh gia) hoặc null = nền tảng
  amount          bigint not null,                 -- có dấu: fee_charged dương (doanh thu nền tảng), platform_fee âm (hoa hồng trừ khỏi tiền chi cho thợ)
  currency        char(3) not null default 'VND',
  note            text,
  at              timestamptz not null default now()
);
create index ix_ledger_payment on ledger_entries (payment_id, at);
create index ix_ledger_owner on ledger_entries (account_owner_id, at);

create table fee_rewards (                         -- be#162: phần thưởng góp điểm, giảm phí nền tảng cho đơn kế tiếp của chủ
  id                text primary key,
  user_id           text not null references users(id) deferrable initially deferred,
  source            text not null check (source in ('spot_walk')),
  source_id         text not null,                -- id lượt đi bộ (spot_walks); money không đọc bảng của content
  status            text not null default 'available' check (status in ('available','reserved','used','revoked')),
  payment_id        text references payments(id) deferrable initially deferred,
  granted_at        timestamptz not null,
  used_at           timestamptz,
  revoked_at        timestamptz,
  source_removed_at timestamptz,                  -- lượt đi bị gỡ: reserved/used quay về thì thành revoked, không thành available
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  constraint ux_fee_rewards_source unique (source, source_id),
  constraint ck_fee_rewards_payment check ((status in ('reserved','used')) = (payment_id is not null)),
  constraint ck_fee_rewards_revoked check ((status = 'revoked') = (revoked_at is not null))
);
create unique index ux_fee_rewards_payment on fee_rewards (payment_id) where payment_id is not null;
create index ix_fee_rewards_user_available on fee_rewards (user_id, granted_at, id) where status = 'available';  -- cũ nhất trước
create index ix_fee_rewards_user_granted on fee_rewards (user_id, granted_at);  -- trần theo tháng giờ Việt Nam

create table otp_challenges (                      -- 🔒 chỉ máy chủ; mã xác nhận khi đổi tài khoản nhận tiền
  user_id      text not null references users(id) on delete cascade,
  purpose      text not null check (purpose in ('payout_account')),
  code_hash    text not null,                      -- băm có muối; không lưu mã, không lưu số tài khoản
  salt         text not null,
  target_hash  text not null,                      -- băm có muối của 'salt:bankCode:số' của tài khoản mới sắp lưu; mã chỉ dùng cho tài khoản đó
  expires_at   timestamptz not null,               -- gửi + 5 phút
  attempts     int not null default 0,             -- sai 5 lần thì phải gửi lại
  sent_at      timestamptz not null,               -- gửi lại sau 60 giây
  send_day     date not null,                      -- ngày giờ Việt Nam
  sends_today  int not null default 0,             -- tối đa 5 mỗi ngày
  consumed_at  timestamptz,                        -- dùng một lần
  primary key (user_id, purpose)
);
create table payout_lookups (                      -- 🔒 hạn mức tra tên chủ tài khoản: 20 lần mỗi ngày giờ Việt Nam
  user_id text primary key references users(id) on delete cascade,
  day     date not null,
  count   int not null default 0
);

create table reviews (
  booking_id      text not null references bookings(id),
  subject_type    text not null default 'photographer' check (subject_type in ('photographer','studio')),
  subject_id      text not null references users(id),
  customer_id     text not null references users(id),
  photographer_id text not null references photographers(user_id), -- = subject_id; khoá truy vấn tab Đánh giá
  service_id      text references services(id),
  service_name    text not null,          -- ảnh chụp của gói
  booking_day     date not null,          -- ảnh chụp của booking
  verdict         text not null check (verdict in ('tomato','brick')),
  hits            smallint not null check (hits between 1 and 10),
  intensity       numeric(3,2) not null,
  reasons         text[] not null default '{}'
                  check ((verdict = 'brick') = (cardinality(reasons) > 0)),
  text            text not null,
  photo_post_id   text references posts(id),
  created_at      timestamptz not null default now(),
  counted_at      timestamptz,
  deleted_at      timestamptz,
  via_studio_id   text references photographers(user_id),  -- be#55: studio của booking studio (§2.12)
  via_studio_name text,
  assignee_id     text references photographers(user_id),  -- be#55: thợ được giao của booking studio
  assignee_name   text,
  primary key (booking_id, subject_type)
);
-- Bảng reviews do be#55 tạo (migration 1796400000001_delivery_tables) cùng bốn cột studio ở trên (§2.12 không thêm lại).
-- Khoá (booking_id, subject_type) khớp reviewDocId; ràng buộc đặt tên ck_reviews_subject_type, ck_reviews_verdict, ck_reviews_hits,
-- ck_reviews_brick_reasons và các khoá fk_reviews_{booking,subject,customer,photographer,service,photo_post,via_studio,assignee},
-- tất cả deferrable initially deferred.
create index ix_reviews_photographer on reviews (photographer_id, created_at desc) where deleted_at is null;
```

#### Bảng giá theo ngày (`price_rules`, `price_rule_exceptions`; be#54)

Trước be#54 hai bảng này không có DDL: `domain-model.md` mục 2.3 gọi chúng là đích của Phase 2 (spec day-pricing §4.6.5), nên DDL đặt ở đây và migration là `1795700000002_booking_pricing`. Firestore: `photographers/{uid}/price_rules/{id}`, ngoại lệ nằm trong tài liệu của chuỗi.

```sql
-- Chuỗi giá của một gói (#316). Giá một ngày không lưu mà tính lúc đọc (priceForDay của domain).
create table price_rules (
  id           text primary key,
  provider_id  text not null references photographers(user_id) on delete cascade,
  service_id   text not null references services(id) on delete cascade,
  price        bigint not null check (price between 1 and 1000000000),
  name         text check (char_length(name) <= 160),
  repeat       text not null check (repeat in ('none','weekly','yearly')),
  lunar        boolean,
  from_value   text,                      -- 'yyyy-MM-dd' (một lần) hoặc 'MM-dd' (hằng năm, dương hoặc âm lịch)
  to_value     text,
  weekdays     smallint[] check (weekdays is null or (cardinality(weekdays) between 1 and 7 and weekdays <@ array[1,2,3,4,5,6,7]::smallint[])),  -- 1 (thứ hai) … 7 (chủ nhật)
  start_day    date,
  until_day    date,
  template     text,
  ends_on      date,                      -- ngày cuối chuỗi còn áp dụng; chỉ job hết hạn hằng ngày đọc
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()   -- trigger set_updated_at
);
create index ix_price_rules_provider on price_rules (provider_id, service_id, id);
create index ix_price_rules_ends_on on price_rules (ends_on) where ends_on is not null;

-- Ngoại lệ từng ngày của một chuỗi: một giá, hoặc null để bỏ ngày đó khỏi chuỗi.
create table price_rule_exceptions (
  rule_id text not null references price_rules(id) on delete cascade,
  day     date not null,
  price   bigint check (price is null or price between 1 and 1000000000),
  primary key (rule_id, day)
);
```

- `from_value`, `to_value` giữ `text` vì hai dạng ngày (`yyyy-MM-dd` và `MM-dd`) cùng cột; `weekdays` không bao giờ lọc bằng SQL, nên là mảng và domain tự đọc.
- `ends_on` có chỉ mục một phần vì job hết hạn hằng ngày quét theo cột này; mọi cột khác của chuỗi chỉ đọc theo `(provider_id, service_id)`.

### 2.5 Trò chuyện, thông báo

```sql
-- Khớp migrations/1795600000001_chat_core.sql của booking-be (#58). Mọi FK `deferrable initially deferred`;
-- tên ràng buộc theo tiền tố pk_ fk_ ck_ ux_ ix_. notifications và notification_prefs thuộc #49.
create table chats (
  id                   text primary key,           -- '<customerId>_<photographerId>' hoặc 'event_<eventId>'
  kind                 text not null,              -- ck_chats_kind: inquiry | booking | collab | event_group | group (be#137)
  booking_id           text,                       -- ux_chats_booking (duy nhất); fk_chats_booking -> bookings(id) on delete set null
  event_id             text,                       -- duy nhất khi event_group (ux_chats_event_group); fk_chats_event thêm ở #56
  job_id               text,                       -- FK jobs thêm ở #57
  customer_id          text,                       -- fk_chats_customer -> users(id)
  photographer_id      text,                       -- fk_chats_photographer -> photographers(user_id)
  assignee_id          text,                       -- fk_chats_assignee -> users(id)
  started_by           text not null default 'customer',  -- ck_chats_started_by: customer | photographer
  photographer_replied_at timestamptz,
  customer_replied_at  timestamptz,
  customer_messages_before_reply     int not null default 0,
  photographer_messages_before_reply int not null default 0,
  moderators_only      boolean not null default false,
  last_message_at      timestamptz,
  last_message_preview text,
  last_sender_id       text,                       -- fk_chats_last_sender -> users(id) on delete set null
  read_only_at         timestamptz,
  blocked_at           timestamptz,                -- khi hai bên đã chặn nhau (#144)
  reschedule_used      boolean not null default false,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now(),  -- trigger trg_chats_updated_at (set_updated_at)
  constraint ck_chats_event_group check (kind <> 'event_group' or event_id is not null)
);
create unique index ux_chats_event_group on chats (event_id) where kind = 'event_group';
create index ix_chats_customer on chats (customer_id, last_message_at desc) where last_message_at is not null;
create index ix_chats_photographer on chats (photographer_id, last_message_at desc) where last_message_at is not null;
create index ix_chats_assignee on chats (assignee_id) where assignee_id is not null;
alter table bookings add constraint fk_bookings_chat foreign key (chat_id) references chats(id) on delete set null deferrable initially deferred;
-- Không có fk_reports_chat_id: bảng reports không có cột chat_id.

create table chat_members (
  chat_id      text not null,                      -- fk_chat_members_chat -> chats(id) on delete cascade
  user_id      text not null,                      -- fk_chat_members_user -> users(id) on delete cascade
  role         text not null default 'member',     -- ck_chat_members_role: member | moderator
  muted_until  timestamptz,
  unread_count int not null default 0,             -- ck_chat_members_unread: >= 0
  last_read_at timestamptz,
  joined_at    timestamptz not null default now(),
  removed_at   timestamptz,
  constraint pk_chat_members primary key (chat_id, user_id)
);
create index ix_chat_members_user on chat_members (user_id, chat_id);

-- Khoá (chat_id, id): id là clientId do máy khách tạo, chỉ duy nhất trong một cuộc trò chuyện.
create table messages (
  id          text not null,
  chat_id     text not null,                       -- fk_messages_chat -> chats(id) on delete cascade
  sender_id   text,                                -- null = tin hệ thống; fk_messages_sender -> users(id) on delete set null
  type        text not null,                       -- ck_messages_type: text | image | location | system
  body        text,
  file_id     text,                                -- fk_messages_file -> files(id)
  lat double precision,
  lng double precision,
  system_kind text,                                -- ck_messages_system_kind: booking_status | reschedule_proposal
  system_status text,
  system_proposal jsonb,
  system_answer text,                              -- ck_messages_system_answer: accepted | declined | expired
  system_answered_by text,
  system_answered_at timestamptz,
  created_at  timestamptz not null default now(),
  deleted_at  timestamptz,
  constraint pk_messages primary key (chat_id, id)
);
create index ix_messages_chat on messages (chat_id, created_at desc, id desc);
create index ix_messages_file on messages (file_id) where file_id is not null;
create index ix_messages_pending_proposal on messages (chat_id, created_at desc)
  where system_kind = 'reschedule_proposal' and system_answer is null;

create table chat_pins (
  chat_id    text not null,
  message_id text not null,
  pinned_by  text not null,                        -- fk_chat_pins_by -> users(id)
  pinned_at  timestamptz not null default now(),
  constraint pk_chat_pins primary key (chat_id, message_id),
  constraint fk_chat_pins_message foreign key (chat_id, message_id) references messages(chat_id, id) on delete cascade
);

-- be#55 (migration 1796400000001_delivery_tables): ba bảng luồng hỗ trợ và hai bảng khiếu nại dưới đây được tạo đúng như DDL, với ràng buộc đặt tên
-- (ck_support_threads_kind/status, ck_support_messages_sender_role, ck_disputes_*), khoá deferrable initially deferred và trigger set_updated_at trên
-- support_threads và disputes. Khác DDL: disputes.opened_by nhận 'customer' và 'system' (ck_disputes_opened_by); mọi khoá muộn xem §2.4.
create table support_threads (
  id              text primary key,                   -- 'help_{uid}' hoặc 'dispute_{id}'
  kind            text not null check (kind in ('help', 'dispute')),
  owner_id        text references users(id) on delete cascade,  -- luồng help: chủ; luồng dispute: null (#142)
  status          text not null default 'open' check (status in ('open', 'closed')),
  dispute_id      text,                               -- luồng dispute (FK disputes, thêm ở 2.5a)
  awaiting_staff  boolean not null default false,
  last_message    jsonb,
  assignee_id     text,                               -- be#42 (S23.06): staff đang xử lý, chỉ staff thấy; không FK vì staff có thể không có dòng users (R4)
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);
create index ix_support_threads_owner on support_threads (owner_id, updated_at desc);
-- be#42 (migration 1797100000001_staff_support_inbox): hàng đợi ("chờ staff" theo tuổi) và "của tôi".
create index ix_support_threads_queue on support_threads (status, awaiting_staff, updated_at);
create index ix_support_threads_assignee on support_threads (assignee_id, updated_at);

create table support_thread_participants (
  thread_id text not null references support_threads(id) on delete cascade,
  user_id   text not null references users(id) on delete cascade,
  primary key (thread_id, user_id)
);

create table support_messages (
  id          text primary key,
  thread_id   text not null references support_threads(id) on delete cascade,
  sender_id   text references users(id),             -- null với tin hệ thống (#142)
  sender_role text not null check (sender_role in ('customer', 'provider', 'user', 'staff', 'system')),
  sender_name text not null,
  body        text not null,
  opening     boolean not null default false,        -- #142: mô tả của khách lúc mở khiếu nại (không sinh thông báo dispute_message)
  created_at  timestamptz not null default now()
);
create index ix_support_messages_thread on support_messages (thread_id, created_at asc);

-- be#42 (S23.06): ghi chú nội bộ của staff trên một luồng; người dùng không bao giờ đọc được. id là ULID do client tạo
-- (gửi lại là insert không đổi gì). author_id không có FK vì staff có thể không có dòng users (R4).
create table support_staff_notes (
  id         text primary key,
  thread_id  text not null references support_threads(id) on delete cascade,   -- deferrable initially deferred
  author_id  text not null,
  body       text not null check (char_length(body) between 1 and 1000),       -- ck_support_staff_notes_body
  created_at timestamptz not null default now()
);
create index ix_support_staff_notes_thread on support_staff_notes (thread_id, created_at);
-- Tin của staff trong support_messages: sender_id null, sender_role 'staff', sender_name 'Hỗ trợ' (K4); ai gửi nằm ở audit_log.

-- 2.5a Khiếu nại (S18, #142). Chỉ máy chủ ghi; parties đọc; staff qua quyền admin.
create table disputes (
  id              text primary key,                   -- ULID do app sinh trước khi tải ảnh bằng chứng
  subject_type    text not null check (subject_type in ('booking','ticket')),
  booking_id      text references bookings(id),       -- subject_type = 'booking'
  registration_id text,                               -- subject_type = 'ticket' (FK thêm ở 2.6, sau event_registrations)
  event_id        text,                               -- vé: sự kiện của đăng ký (FK thêm ở 2.6)
  payment_id      text not null references payments(id),
  customer_id     text not null references users(id),
  provider_id     text references users(id),          -- null = sự kiện nền tảng (Firestore 'platform')
  opened_by       text not null default 'customer' check (opened_by in ('customer')),
  reason          text not null check (reason in ('no_show','not_as_agreed','photos_missing','not_as_sample','link_broken','event_not_held','not_as_described','other')),
  description     text not null,                      -- 10–1000 grapheme
  snapshot_title  text not null,
  snapshot_subtitle text not null,
  snapshot_provider_name text,
  snapshot_thumb_url text,
  amount_held     bigint not null check (amount_held > 0),
  status          text not null default 'open' check (status in ('open','resolved')),
  outcome_kind    text check (outcome_kind in ('release','refund','split')),
  outcome_refund_percent smallint check (outcome_refund_percent between 0 and 100),
  outcome_refund_amount  bigint check (outcome_refund_amount >= 0),
  outcome_release_amount bigint check (outcome_release_amount >= 0),
  outcome_note    text,                               -- 5–500 ký tự
  decided_by      text references users(id),
  decided_at      timestamptz,
  refund_id       text references refunds(id),
  thread_id       text not null,                      -- 'dispute_{id}' (FK support_threads)
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  resolved_at     timestamptz,
  version         int not null default 1,
  check ((subject_type = 'booking') = (booking_id is not null)),
  check ((subject_type = 'ticket') = (registration_id is not null)),
  check ((status = 'resolved') = (outcome_kind is not null and decided_at is not null and resolved_at is not null))
);
create unique index ux_disputes_open_booking on disputes (booking_id) where status = 'open';
create unique index ux_disputes_open_registration on disputes (registration_id) where status = 'open';
create index ix_disputes_status on disputes (status, created_at);        -- CLI / S23.01 hàng đợi
create index ix_disputes_customer on disputes (customer_id, created_at desc);
create index ix_disputes_provider on disputes (provider_id, created_at desc);

create table dispute_evidence (                     -- 🔒 chỉ parties và staff đọc
  dispute_id text not null references disputes(id) on delete cascade,
  position   smallint not null check (position between 1 and 5),
  file_id    text not null references files(id),    -- Storage disputeEvidence/{uid}/{disputeId}/{fileId}.jpg
  primary key (dispute_id, position)
);
alter table payments add constraint fk_payments_dispute foreign key (dispute_id) references disputes(id);
alter table support_threads add constraint fk_support_threads_dispute foreign key (dispute_id) references disputes(id);
alter table disputes add constraint fk_disputes_thread foreign key (thread_id) references support_threads(id);

create table notifications (
  id               text not null,
  user_id          text not null references users(id) on delete cascade,
  type             text not null,
  tab              text not null check (tab in ('activity','events','system')),
  category         text not null check (category in ('booking','jobs','instant','events','chat','badges','promo')),
  title            text not null,
  body             text not null,
  target           text not null,                      -- đường dẫn app, ví dụ '/b/01J…'
  group_key        text,
  actors           jsonb not null default '[]',        -- ≤ 3 {id, name, avatarUrl}
  count            int not null default 1,
  thumb_url        text,
  last_event_id    text,
  recent_event_ids text[] not null default '{}',
  read_at          timestamptz,
  created_at       timestamptz not null default now(),
  primary key (user_id, id)
);
create index ix_notifications_user_created on notifications (user_id, created_at desc);
create index ix_notifications_user_tab     on notifications (user_id, tab, created_at desc);
create index ix_notifications_unread       on notifications (user_id) where read_at is null;
create index ix_notifications_read_at      on notifications (read_at) where read_at is not null;

create table notification_prefs (                  -- 🔒 một dòng mỗi người dùng
  user_id       text primary key references users(id) on delete cascade,
  channels      jsonb not null,                         -- {booking:{push,inApp}, jobs:…, instant:…, events:…, chat:…, badges:…, promo:…}
  quiet_enabled boolean not null default true,
  quiet_from    text not null default '22:00',
  quiet_to      text not null default '07:00',
  reminder_24h  boolean not null default true,
  reminder_2h   boolean not null default true,
  updated_at    timestamptz not null default now()
);
-- Số chưa đọc là count(*) where read_at is null, không có cột riêng; Firestore giữ users/{uid}/private/inbox.
```

### 2.6 Sự kiện

> **Chỉnh theo be#54 (`1795700000004_booking_entry`).** Các bảng sự kiện của vé vào cửa do **be#54 sở hữu**: `events`, `event_ticket_types`, `entry_days`, `event_registrations`, `event_registration_items` (cộng `event_registration_contacts`, `scan_attempts`, mục 2.14). Lý do: vé vào cửa cần chúng, nhưng be#56 (sự kiện) được xây sau be#54 (xung đột với thứ tự §7 của spec, ruling 3 của kế hoạch). **be#56 không tạo lại các bảng này**: nó `alter` chúng (bài đăng, hashtag, chat nhóm, trường của sự kiện thợ) trong migration riêng và nhận tiếp tệp adapter `PgEntryEventStore`, hiện chỉ cài phần của `EventStore` mà đăng ký vé, đóng ngày, đồng ý của chủ điểm, quét vé và đường booking cần (các phương thức còn lại ném `not_implemented`). DDL bên dưới giữ bản gốc; khi lệch, migration là nguồn đúng:
> - `events` giữ ảnh chụp chủ sự kiện (`host_name`, `host_avatar_url`, `host_verified`), `cover_url`/`cover_path` (chưa phải `cover_file_id`), `hashtag` (như gõ) cộng `hashtag_key` (chữ thường), `area_id`, `spot_id`, `spot_decided`, `post_count`, `published_at`, `completed_at`, `cancelled_at`; lịch và nơi chụp nullable (bản nháp), `capacity`/`price` nullable (sự kiện vào cửa); lý do: vào-ra nguyên vẹn `EventRecord` của domain.
> - `ux_events_hashtag_key` duy nhất theo `hashtag_key` khi khác rỗng và `(status <> 'cancelled' or published_at is not null)`: bản nháp bị huỷ trả lại hashtag (Firestore xoá `event_hashtags` của nó), còn sự kiện đã đăng giữ hashtag cả khi huỷ vì bài đăng đã trỏ vào. `hashtagOwner` đọc cùng điều kiện.
> - `event_registrations` giữ `user_avatar_url`, ảnh chụp sự kiện `event_*` (như tài liệu đăng ký), `ticket_code` mặc định `''` với `ux_event_regs_ticket_code` một phần, `ticket_code_last4 text` (≤ 4 ký tự, `''` tới khi trả tiền; `char(4)` sẽ đệm khoảng trắng) và `dispute_id` không khoá ngoại (be#55). `ux_event_regs_active` là một vé đang hoạt động mỗi sự kiện và khách, với vé vào cửa là một vé lẻ mỗi ngày tham quan (vé mua kèm booking không tính); hai đơn vị tranh nhau thì bên thua chạy lại.
> - `event_registration_contacts` (liên hệ riêng của vé mở khoá liên hệ, E.164, chỉ chủ và dịch vụ đọc, xoá khi huỷ hoặc hoàn) và `event_registration_items.position`, `pass_registrations.position` (giữ thứ tự) không có trong DDL gốc.
> - Chưa có khoá: `fk_events_chat`/`fk_chats_event` (be#56 tạo chat nhóm), `fk_payments_event` (dữ liệu thử tiền dùng id sự kiện không có hàng), `event_registrations.dispute_id` (be#55).

> **Chỉnh theo be#56 (`1796500000001_events_columns`, `1796500000002_events_timeline`).** Hai migration này là nguồn đúng cho phần sự kiện; DDL bên dưới giữ bản gốc. be#56 không tạo lại bảng của be#54, chỉ `alter` và thêm một bảng:
> - `events`: thêm `cover_file_id text` (khoá `fk_events_cover_file` → `files`); `cover_url`/`cover_path` giữ cho hàng cũ, URL do `MediaUrlResolver` dựng. Thêm `geog geography(Point, 4326)` **sinh sẵn** từ `lng`/`lat` (`generated always as ... stored`, như `spots.geog`, adapter không bao giờ ghi) với `ix_events_geog` (gist) cho tìm sự kiện gần đây. Ba chỉ mục một phần cho job quét theo hạn: `ix_events_close_due (registration_deadline)` khi `status in ('open','full')`, `ix_events_complete_due (ends_at)` khi `status in ('open','full','closed')`, `ix_events_host_consent_due (host_consent_expires_at)` khi `host_consent = 'pending' and status = 'draft'`.
> - `availability_days`: thêm `event_id text` (khoá `fk_availability_days_event` → `events`, chỉ mục một phần `ix_availability_days_event`): ngày của thợ do sự kiện giữ.
> - Các khoá be#54 và be#58 để lại cho tới khi chat nhóm và sự kiện cùng một đơn vị: `fk_chats_event` (`chats.event_id` → `events`), `fk_events_chat` (`events.chat_id` → `chats`), `fk_payments_event` (`payments.event_id` → `events`); cả ba `deferrable initially deferred`.
> - Chat nhóm sự kiện (cột thêm vào bảng be#58): `chats.title text` (tên nhóm); `chat_members.removed_by text` (khoá `fk_chat_members_removed_by` → `users`: người điều hành đã mời ra, không tự thêm lại khi job chạy lại), `chat_members.sent_window_start timestamptz` và `sent_in_window int not null default 0` (cửa sổ giới hạn 20 tin mỗi phút); `messages.system_user_id`, `messages.system_name` (người của dòng hệ thống) và `ck_messages_system_kind` mở thêm `member_joined` (nay là `booking_status`, `reschedule_proposal`, `member_joined`).
> - Nhóm chat studio (be#137, migration `1797330000001_chat_groups`): `ck_chats_kind` thêm `group` (chủ nhóm là studio ở `photographer_id`, `customer_id` và `booking_id` null, `title` 1–60 ký tự: `ck_chats_group`); `chats.created_by text` (`fk_chats_created_by` → `users`, on delete set null); `chat_members.role` thêm `owner`; `chat_members.side text` (`studio` | `customer`), `added_by text` (`fk_chat_members_added_by` → `users`, on delete set null), `removed_reason text` (`left` | `removed`); `ck_messages_system_kind` thêm `group_created`, `member_left`, `member_removed`, `group_renamed`, `group_closed`; index `ix_chats_group_owner (photographer_id, last_message_at desc) where kind = 'group'` và `ix_chat_members_active (chat_id) where removed_at is null`. Spec: `screens/studio-web-business.md` §6.1.
> - `event_posts` (be#56, dòng thời gian): xem bảng mục 3. Khác DDL gốc, bảng giữ ảnh chụp của hàng domain `TimelineRow`: `author_id` (khoá `fk_event_posts_author`, `on delete set null`), `author_name`, `is_host boolean not null default false`, `image_file_id` (khoá `fk_event_posts_image_file` → `files`), `image_w`, `image_h`, `image_count int not null default 0` (`ck_event_posts_image_count` ≥ 0). `ck_event_posts_source` (`hashtag`, `explicit`) và `ck_event_posts_status` (`visible`, `pending`, `hidden`) có tên; khoá `fk_event_posts_event` và `fk_event_posts_post` `on delete cascade`, `fk_event_posts_moderated_by` → `users`; mọi khoá `deferrable initially deferred`. Chỉ mục `ix_event_posts_timeline (event_id, status, added_at desc)` và `ix_event_posts_post (post_id)`. `events.post_count` chỉ đếm hàng `visible`.

```sql
create table events (
  id            text primary key,
  hashtag       text not null unique check (hashtag ~ '^[a-z0-9]{3,40}$'),   -- lưu chữ thường
  host_type     text not null check (host_type in ('photographer','platform')),
  host_photographer_id text references photographers(user_id),
  created_by    text not null references users(id),
  created_by_role text not null check (created_by_role in ('photographer','admin','sales')),
  host_consent  text not null default 'not_required' check (host_consent in ('not_required','pending','accepted','declined','expired')),
  host_consent_expires_at timestamptz,            -- O1: lúc mời + 24 giờ
  soon_notice_at timestamptz null,                -- S17 event_soon: đặt khi đã nhắc mọi vé paid (48 giờ trước starts_at); null = chưa nhắc
  soon_notified_reg_ids text[] not null default '{}', -- S17: vé đã nhắc khi lượt nhắc còn dở (thử lại bỏ qua); xoá khi đặt soon_notice_at
  title         text not null, description text not null default '',
  cover_file_id text references files(id),
  type          text not null check (type in ('photo_walk','mini_session','workshop','cosplay','other')),
  starts_at     timestamptz not null, ends_at timestamptz not null check (ends_at > starts_at),
  location_name text not null, meeting_point text,
  lat double precision, lng double precision, geohash text,
  capacity      int not null check (capacity between 1 and 500),
  price         bigint not null default 0 check (price >= 0),   -- 0 = không thu phí
  currency      char(3) not null default 'VND',
  registration_deadline timestamptz not null,
  status        text not null check (status in ('draft','open','full','closed','cancelled','completed')),
  registered_count int not null default 0, held_count int not null default 0,
  chat_id       text,
  faq           jsonb not null default '[]',      -- O2: [{question, answer}], ≤ 10; chỉ sự kiện platform
  version       int not null default 1,
  created_at    timestamptz not null default now(), updated_at timestamptz not null default now(),
  check (host_type <> 'photographer' or host_photographer_id is not null),
  check (registered_count + held_count <= capacity)
);
create index ix_events_listing on events (status, starts_at);
create index ix_events_soon on events (starts_at) where soon_notice_at is null and status in ('open','full','closed');   -- job nhắc event_soon (Firestore: status, soonNoticeAt, startAt)
create index ix_events_geohash on events (geohash, starts_at);
alter table availability_days add constraint fk_avail_event foreign key (event_id) references events(id);
alter table chats add constraint fk_chats_event foreign key (event_id) references events(id);
alter table events add constraint fk_events_chat foreign key (chat_id) references chats(id);

create table event_registrations (
  id              text primary key,
  event_id        text not null references events(id),
  user_id         text not null references users(id),
  name            text not null,
  phone_e164      text,                            -- 🔒
  quantity        smallint not null check (quantity between 1 and 4),
  amount          bigint not null check (amount >= 0),
  currency        char(3) not null default 'VND',
  status          text not null check (status in ('held','paid','cancelled','refunded')),
  hold_expires_at timestamptz,
  ticket_code     text not null unique,
  payment_id      text references payments(id),
  checked_in_at   timestamptz, cancelled_at timestamptz,
  refund_percent  smallint,
  contact_eligible boolean not null default false, -- O3: true chỉ với vé trả tiền đã paid
  refund_due      boolean not null default false,  -- sự kiện huỷ khi tiền vé còn treo
  refund_id       text,                            -- FK refunds(id), thêm sau khi tạo bảng refunds
  refund_status   text check (refund_status in ('pending','done','failed')),
  version         int not null default 1,
  created_at      timestamptz not null default now(), updated_at timestamptz not null default now()
);
create index ix_event_regs_event on event_registrations (event_id, status);
create index ix_event_regs_user on event_registrations (user_id, status);
create unique index ux_event_regs_active on event_registrations (event_id, user_id) where status in ('held','paid');
create index ix_event_regs_refund_due on event_registrations (refund_due) where refund_due;
alter table event_registrations add constraint fk_event_regs_refund foreign key (refund_id) references refunds(id);
alter table disputes add constraint fk_disputes_registration foreign key (registration_id) references event_registrations(id);
alter table disputes add constraint fk_disputes_event foreign key (event_id) references events(id);
alter table payments add constraint fk_payments_event foreign key (event_id) references events(id);

create table event_posts (
  event_id text not null references events(id) on delete cascade,
  post_id  text not null references posts(id) on delete cascade,
  source   text not null check (source in ('hashtag','explicit')),
  status   text not null check (status in ('visible','pending','hidden')),
  moderated_by text references users(id),
  added_at timestamptz not null default now(),
  primary key (event_id, post_id)
);
create index ix_event_posts_timeline on event_posts (event_id, status, added_at desc);
```

### 2.7 Huy hiệu, gợi ý, vận hành

```sql
create table badge_definitions (
  id text primary key, name_vi text not null, description_vi text not null, icon_key text not null,
  source text not null check (source in ('review','system')),
  audience text not null check (audience in ('photographer','customer','both')),
  rule jsonb not null,
  short_name_vi text, progress text not null default 'none' check (progress in ('none','metric','minSample')),
  revocable boolean not null default false, hidden_when_locked boolean not null default false,  -- #52: đủ BadgeDefinition app hiển thị                              -- {metric, op, threshold, minSample?}
  sort_order int not null default 0, active boolean not null default true
);
create table user_badges (
  user_id text not null references users(id) on delete cascade,
  badge_id text not null references badge_definitions(id),
  awarded_at timestamptz not null default now(), snapshot jsonb,
  primary key (user_id, badge_id)
);
create table badge_progress (                      -- 🔒
  user_id text not null references users(id) on delete cascade,
  badge_id text not null references badge_definitions(id),
  current int not null, target int not null, updated_at timestamptz not null default now(),
  primary key (user_id, badge_id)
);

-- be#62: ghi cả tín hiệu của điểm chụp. Một hàng nói về một thợ HOẶC một điểm, không bao giờ cả hai.
-- `user_key` = sha256(uid + SIGNAL_SALT): bí danh, không phải uid. SIGNAL_SALT là bí mật của MÔI TRƯỜNG (biến môi trường của máy chủ),
-- không nằm trong app_config và không có trong cơ sở dữ liệu; đổi muối là đổi mọi `user_key` (mất liên kết lịch sử, không lộ uid).
create table recommendation_logs (
  id text primary key, request_id text not null, user_key text not null,
  signal_type text not null,                       -- impression, click, inquiry, booking, book_start (ck_recommendation_logs_signal)
  subject_type text not null default 'photographer',   -- 'photographer' | 'spot' (ck_recommendation_logs_subject_type)
  photographer_id text,                            -- null khi subject_type = 'spot'
  spot_id text,                                    -- null khi subject_type = 'photographer'; fk_recommendation_logs_spot (on delete cascade, deferrable)
  rank smallint, algorithm text not null, algorithm_version text not null,
  at timestamptz not null default now(),
  constraint ck_recommendation_logs_signal check (signal_type in ('impression','click','inquiry','booking','book_start')),
  constraint ck_recommendation_logs_subject_type check (subject_type in ('photographer','spot')),
  constraint ck_recommendation_logs_subject check ((subject_type = 'photographer') = (photographer_id is not null)),
  constraint ck_recommendation_logs_spot check ((subject_type = 'spot') = (spot_id is not null)),
  constraint fk_recommendation_logs_spot foreign key (spot_id) references spots(id) on delete cascade deferrable initially deferred
);
create index ix_reco_request on recommendation_logs (request_id);
create index ix_recommendation_logs_user_at on recommendation_logs (user_key, at);        -- trần mỗi ngày (500 tín hiệu mỗi người, ngày giờ Việt Nam) và xoá theo tài khoản
create index ix_recommendation_logs_subject_at on recommendation_logs (subject_type, at); -- dọn theo tuổi theo loại đối tượng
-- be#62: `POST /v1/spots/signals` ghi impression, click, book_start của điểm (tối đa 100 mỗi yêu cầu); id điểm không tồn tại bị bỏ qua. Ứng dụng là nguồn duy nhất của impression.

-- be#62: tên địa điểm xuất hiện lặp lại trong bài, đề xuất thành điểm (job hằng đêm), nhân viên quyết định. Mỗi tên đã gấp dấu/hoa thường một hàng;
-- hàng đã quyết định không bao giờ được đề xuất lại. `city` để null: bài viết không có thành phố, nhân viên nhập khi duyệt.
create table spot_candidates (
  id           text not null,
  name_key     text not null,
  display_name text not null,
  city         text,
  post_count   int not null,
  author_count int not null,
  first_seen_at timestamptz,
  last_seen_at  timestamptz,
  status       text not null default 'pending',
  spot_id      text,
  decided_by   text,
  decided_at   timestamptz,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),   -- trigger trg_spot_candidates_updated_at (set_updated_at)
  constraint pk_spot_candidates primary key (id),
  constraint ux_spot_candidates_name_key unique (name_key),
  constraint ck_spot_candidates_status check (status in ('pending','approved','rejected')),
  constraint ck_spot_candidates_counts check (post_count >= 0 and author_count >= 0),
  constraint ck_spot_candidates_spot check ((status = 'approved') = (spot_id is not null)),
  constraint fk_spot_candidates_spot foreign key (spot_id) references spots(id) deferrable initially deferred
);
create index ix_spot_candidates_status_created on spot_candidates (status, created_at, id);
create trigger trg_spot_candidates_updated_at before update on spot_candidates for each row execute function set_updated_at();

create table contact_access_log (
  id text primary key, requester_id text not null references users(id),
  subject_type text not null, subject_id text not null,
  channel text not null check (channel in ('in_app','call','zalo','whatsapp')),
  granted boolean not null, at timestamptz not null default now()
);
create table audit_log (
  id text primary key,
  actor_id text not null,                          -- uid, 'system' hoặc 'cli:<user>' (không còn khoá ngoại tới users)
  actor_role text not null check (actor_role in ('admin','finance','support','sales','studio','system')),  -- be#77 thêm 'creator', xem §2.23
  action text not null, entity_type text not null, entity_id text not null,
  reason text check (reason is null or char_length(reason) between 5 and 500),
  diff jsonb, at timestamptz not null default now()
);
create index ix_audit_log_at on audit_log (at desc, id desc);
create index ix_audit_log_actor on audit_log (actor_id, at desc, id desc);
create index ix_audit_log_entity on audit_log (entity_type, entity_id, at desc, id desc);
create index ix_audit_log_action on audit_log (action, at desc, id desc);

-- #162: vai trò staff và duyệt hai người (dashboard web). Chỉ server ghi.
create table staff_members (
  user_id text primary key,                        -- uid của Firebase Auth (có thể chưa có dòng trong users)
  role text not null check (role in ('admin','finance','support','sales')),  -- be#77 thêm 'creator', xem §2.23
  granted_by text not null,                        -- uid hoặc 'cli:<user>'
  granted_at timestamptz not null,
  updated_at timestamptz not null,
  sessions_valid_after timestamptz not null default to_timestamp(0)   -- #48: vô hiệu phiên token cũ trước mốc này
);
create index ix_staff_members_role on staff_members (role);

create table idempotency_keys (                    -- #48: khoá phát lại idempotent
  user_id         text not null,
  key             text not null,
  status          text not null check (status in ('pending', 'completed')),
  request_path    text not null,
  request_hash    text not null,
  response_status integer,
  response_body   text,
  response_headers jsonb,
  created_at      timestamptz not null default now(),
  completed_at    timestamptz,
  primary key (user_id, key)
);
create index ix_idempotency_keys_created_at on idempotency_keys (created_at);
-- #48: Lưu trữ phản hồi 48 giờ để phát lại idempotent, dọn dẹp định kỳ bởi purgeIdempotencyKeys.
create table staff_approvals (
  id text primary key,
  kind text not null,                              -- khoá của APPROVAL_KINDS (packages/domain/src/staff_approvals.ts)
  entity_type text not null, entity_id text not null,
  amount bigint check (amount is null or amount >= 0),  -- VND nguyên
  params jsonb not null default 'null',
  reason text not null check (char_length(reason) between 5 and 500),
  status text not null check (status in ('pending','approved','rejected','cancelled','expired')),
  requested_by text not null, requested_role text not null,
  requested_at timestamptz not null, expires_at timestamptz not null,   -- expires_at = requested_at + 24 giờ
  decided_by text,                                 -- uid, hoặc 'system' khi hết hạn
  decided_at timestamptz, decision_note text,
  claimed_by text, claimed_at timestamptz          -- #163 (D2): dấu nhận việc của kind chạy bằng execute; dưới 120 giây thì duyệt lần hai và huỷ trả conflict
);
-- Mỗi thực thể một yêu cầu đang chờ (thay cho tài liệu khoá staff_approval_locks của Firestore).
create unique index ux_staff_approvals_pending on staff_approvals (entity_type, entity_id) where status = 'pending';
create index ix_staff_approvals_status_requester on staff_approvals (status, requested_by);
create index ix_staff_approvals_status_kind on staff_approvals (status, kind);
create index ix_staff_approvals_status_kind_expires on staff_approvals (status, kind, expires_at);   -- #163: đếm chờ duyệt theo kind và quá hạn; Firestore: `(status, kind, expiresAt)`
create index ix_staff_approvals_status_kind_requester_expires on staff_approvals (status, kind, requested_by, expires_at);   -- #163: trừ yêu cầu của chính người xem khỏi số quá hạn; Firestore: `(status, kind, requestedBy, expiresAt)`
-- #163: `platform_config/money` (Firestore) là một dòng của app_config: key = 'money', value = {"twoPersonThreshold": 10000000}.
-- #342: năm kind mới của APPROVAL_KINDS là mã trong code, không có bảng: transfer_assign, transfer_refund, transfer_dismiss, refund_manual, instant_staff_cancel.
-- #163: 16 hành động tiền (`payout.*`, `transfer.*`, `refund.*`, `instant.staff_cancel`, `tax.*`, `money_approval.decide`) thay `payout.manage`; hành động là mã trong code, không có bảng.
-- be#62: bảng do migration 1795800000001 tạo (chưa cluster nào cần trước đó); trọng số nóng khoá `spot_hot_weights` (be#62) và `GET /v1/config` (be#65) dùng nó.
-- Muối của tín hiệu (SIGNAL_SALT) KHÔNG phải một dòng của bảng này: là biến môi trường bí mật.
create table app_config (
  key        text not null,
  value      jsonb not null,
  version    int not null default 1,
  updated_at timestamptz not null default now(),   -- trigger trg_app_config_updated_at (set_updated_at)
  constraint pk_app_config primary key (key)
);
create trigger trg_app_config_updated_at before update on app_config for each row execute function set_updated_at();

-- be#45 (S23.18–S23.23, migration 1797811200001_backoffice_staff_content): hành động staff và kind duyệt mới là mã trong code, không có bảng.
-- Hành động: event.view_all, event.manage_any, config.view, config.change, config.decide (admin); event.create, event.manage_own,
-- promo.view, promo.send (admin, sales); studio_stats.view (admin, support). APPROVAL_KINDS thêm event_cancel (duyệt: event.manage_any)
-- và config_change (duyệt: config.decide); người duyệt luôn là admin khác người đề xuất.

-- be#45 (S23.21): chiến dịch khuyến mãi do staff soạn. `created_by` / `sent_by` là uid staff như `audit_log.actor_id`: không khoá ngoại.
-- Domain (`validatePromoDraft`) giới hạn title ≤ 60, body ≤ 160 ký tự và `target` trong `PROMO_TARGETS`; ràng buộc CHECK của bảng rộng hơn
-- (200 / 500) để không phải migration khi đổi giới hạn. `next_cursor` = id người dùng mà lô kế tiếp (500 người, job `staff.sendPromoBatch`)
-- bắt đầu sau ('' = từ đầu) khi chiến dịch đang `sending`. Bốn cột đếm là `stats` {eligible, sent, skippedRecent, skippedOptOut}.
create table promo_campaigns (
  id text primary key,
  title text not null,
  body text not null,
  target text not null,                            -- route của app: /home, /explore, /events, /instant, /spots, /e/:id, /spots/:id, /u/:id
  audience text not null,
  status text not null default 'draft',
  created_by text not null,
  created_at timestamptz not null default now(),
  sent_by text,
  sent_at timestamptz,
  next_cursor text,
  eligible integer not null default 0,
  sent integer not null default 0,
  skipped_recent integer not null default 0,
  skipped_opt_out integer not null default 0,
  version integer not null default 1,
  updated_at timestamptz not null default now(),   -- trigger trg_promo_campaigns_updated_at (set_updated_at)
  constraint ck_promo_campaigns_audience check (audience in ('all', 'customers', 'providers')),
  constraint ck_promo_campaigns_status check (status in ('draft', 'sending', 'sent', 'cancelled')),
  constraint ck_promo_campaigns_title check (char_length(title) between 1 and 200),
  constraint ck_promo_campaigns_body check (char_length(body) between 1 and 500)
);
create index ix_promo_campaigns_status on promo_campaigns (status, created_at desc);
create trigger trg_promo_campaigns_updated_at before update on promo_campaigns for each row execute function set_updated_at();

-- be#45: hạn mức 1 promo mỗi người mỗi 7 ngày (C3). Thay `users/{uid}/private/promo_quota` của bản Firestore.
create table promo_quota (
  user_id text primary key,
  last_promo_at timestamptz not null,
  constraint fk_promo_quota_user foreign key (user_id) references users(id) on delete cascade deferrable initially deferred
);

-- be#45: mỗi chiến dịch tới mỗi người đúng một lần. Lô ghi dòng này trước khi gửi thông báo (loại nội dung `promo`, category `promo`),
-- nên chạy lại lô sau sự cố hay gửi lần hai không bao giờ gửi trùng.
create table promo_deliveries (
  campaign_id text not null,
  user_id text not null,
  delivered_at timestamptz not null default now(),
  constraint pk_promo_deliveries primary key (campaign_id, user_id),
  constraint fk_promo_deliveries_campaign foreign key (campaign_id) references promo_campaigns(id) on delete cascade deferrable initially deferred,
  constraint fk_promo_deliveries_user foreign key (user_id) references users(id) on delete cascade deferrable initially deferred
);

-- be#45 (S23.22): mỗi thay đổi cấu hình đã áp dụng (`app_config` khoá `instant` và `money`), trước và sau. `approved_by` là admin thứ hai
-- của một thay đổi có trường tiền (kind `config_change`), null khi một admin áp dụng ngay. Không bao giờ xoá. Mỗi lần ghi kèm một dòng
-- `audit_log` `config.change`; "Dùng lại bản này" là một đề xuất mới với giá trị cũ, theo đúng luật duyệt.
create table config_history (
  id text primary key,
  key text not null,
  before jsonb not null,
  after jsonb not null,
  proposed_by text not null,
  approved_by text,
  reason text not null,
  at timestamptz not null,
  constraint ck_config_history_key check (key in ('instant', 'money'))
);
create index ix_config_history_key_at on config_history (key, at desc, id desc);
```

### 2.8 Chụp ngay (schema `dispatch`)

Đặc tả ở [`../2026-10-01-instant-booking-design.md`](../2026-10-01-instant-booking-design.md) mục 7. Từ be#57 (migration `1796600000001_instant_dispatch`) các bảng dưới đây chạy trên PostgreSQL và **thay thế giả định Redis** (spec dart-photo/booking#170): vị trí "đang sẵn sàng" nằm ở `dispatch.instant_presence` với cửa sổ tươi 30 phút, không có Redis. Domain (`InstantRequest`, `InstantOffer`, `InstantPresence`, `InstantTrackDoc`) quyết định cột; DDL cũ (`cities`, `instant_packages`, `photographer_instant_settings`, `photographer_reliability`, `instant_candidates`) không được tạo: gói, thành phố, khu và phí nằm trong một dòng `app_config` khoá `instant` (be#57 Task 10 nạp), độ tin cậy là các cột `rel_*` của presence, ứng viên và lời mời của lượt hiện tại là jsonb trên yêu cầu (không lưu lịch sử các lượt).

Quy ước: chỉ các bảng `instant_*` ở schema `dispatch` (khoá Kysely có tiền tố `dispatch.`); `geography` lấy từ `public` (PostGIS tạo ở `content_postgis`); `geog` là cột sinh từ `lng`/`lat`, không ghi. Khoá ngoại `deferrable initially deferred`.


be#162 (`1797984000001_money_fee_rewards`): `dispatch.instant_requests.discount_vnd bigint not null default 0` là giảm giá của khoản đang mở hoặc đã trả (phần thưởng góp điểm, tỉ lệ là `platform_fee_bp` chụp trên yêu cầu); khách trả `amount_vnd − discount_vnd`, `earning_vnd` của thợ vẫn tính trên giá. Báo giá huỷ, vắng mặt, số giữ khi không có thợ và hoàn tiền giữ lâu đều đọc số đã trả.
```sql
create schema if not exists dispatch;

create table dispatch.instant_requests (
  id text primary key, customer_id text not null references users(id), customer_name text not null, customer_avatar_url text,
  status text not null,        -- 13 trạng thái của INSTANT_STATUSES (ck_instant_requests_status)
  active boolean not null,     -- luôn = isInstantActive(status)
  package_code text not null, duration_min int not null, photos int not null, genre text not null, note text not null default '',
  city_id text not null, meet_lat double precision not null, meet_lng double precision not null, meet_name text not null,
  geog geography(Point,4326) generated always as (...) stored, area_label text not null,
  amount_vnd bigint not null, earning_vnd bigint not null,
  price_list_version int not null, platform_fee_bp int not null, arrived_cancel_photographer_percent int not null,
  committed_at timestamptz,
  pay_method text, provider text, payment_id text, paid_at timestamptz, payment_deadline_at timestamptz,
  refund_id text, refund_status text,                 -- không FK: một yêu cầu có thể có nhiều khoản thanh toán
  round int not null default 0, invited_total int not null default 0, rounds_with_invites int not null default 0,
  candidates jsonb not null default '[]', offers jsonb not null default '[]',
  pending_invite_ids text[] not null default '{}', round_ended boolean not null default false,
  photographer_id text references photographers(user_id), photographer jsonb,   -- ảnh chụp tên/ảnh (InstantParty)
  chat_id text references chats(id) on delete set null,
  eta_minutes int, assigned_at timestamptz, free_cancel_until timestamptz, late_deadline_at timestamptz,
  started_route_at timestamptz, arrived_at timestamptz, forced_arrival_accuracy_m double precision,
  started_at timestamptz, shoot_ends_at timestamptz, finished_at timestamptz, completed_at timestamptz,
  cancelled_at timestamptz, cancelled_by text, cancel_rule text, refund_percent int, fee_vnd bigint,
  search_deadline_at timestamptz, last_activity_at timestamptz not null, next_deadline_at timestamptz,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now(), version int not null default 1
);
create unique index ux_instant_requests_customer_active on dispatch.instant_requests (customer_id) where active;
create unique index ux_instant_requests_photographer_open on dispatch.instant_requests (photographer_id)
  where status in ('assigned','en_route','arrived','in_progress');            -- một việc đang mở mỗi thợ
create index ix_instant_requests_due on dispatch.instant_requests (next_deadline_at) where active;
create index ix_instant_requests_long_hold on dispatch.instant_requests (search_deadline_at) where status = 'no_match';   -- S23.03 "Giữ lâu"
create index ix_instant_requests_photographer on dispatch.instant_requests (photographer_id, created_at desc);
create index ix_instant_requests_geog on dispatch.instant_requests using gist (geog);
create index ix_instant_requests_customer on dispatch.instant_requests (customer_id, created_at desc);

create table dispatch.instant_request_dispatch (          -- 🔒 excludedIds, không bao giờ trả cho thợ
  request_id text primary key references dispatch.instant_requests(id) on delete cascade, excluded_ids text[] not null default '{}'
);
create table dispatch.instant_request_contacts (          -- 🔒 bản sao liên hệ khách cho thợ đã nhận (như booking_contacts)
  request_id text primary key references dispatch.instant_requests(id) on delete cascade,
  name text not null, phone_e164 text, allow_zalo boolean not null default true, allow_whatsapp boolean not null default false, redacted_at timestamptz
);
create table dispatch.instant_offers (                    -- instant_offers/{uid}/offers/{offerId}; không có điểm hẹn, chỉ khu và khoảng cách
  photographer_id text not null references photographers(user_id), id text not null,
  request_id text not null references dispatch.instant_requests(id) on delete cascade, round int not null,
  offered_at timestamptz not null, expires_at timestamptz not null,
  outcome text not null,       -- pending | accepted | declined | expired | withdrawn
  decided_at timestamptz, package_code text not null, duration_min int not null, photos int not null, genre text not null,
  area_label text not null, distance_km double precision not null, eta_minutes int not null, earning_vnd bigint not null,
  note text not null default '', invited_count int not null,
  primary key (photographer_id, id)
);
create index ix_instant_offers_pending on dispatch.instant_offers (photographer_id, expires_at) where outcome = 'pending';
create index ix_instant_offers_request on dispatch.instant_offers (request_id);
create table dispatch.instant_presence (                  -- instant_presence/{uid}
  user_id text primary key references photographers(user_id) on delete cascade,
  online boolean not null default false, help_ready boolean not null default false, border_only boolean not null default false, price_list_version int, city_id text,
  lat double precision, lng double precision, accuracy_m double precision, geog geography(Point,4326) generated always as (...) stored,
  geohash5 text, geohash4 text, heartbeat_at timestamptz, active_request_id text,
  pending_offers jsonb not null default '[]', profile jsonb not null,
  rel_offers int not null default 0, rel_accepted int not null default 0, rel_declined int not null default 0, rel_expired int not null default 0,
  rel_cancelled int not null default 0, rel_late int not null default 0, rel_no_show int not null default 0,
  updated_at timestamptz not null default now()
);
create index ix_instant_presence_g5 on dispatch.instant_presence (geohash5) where online;
create index ix_instant_presence_g4 on dispatch.instant_presence (geohash4) where online;
create index ix_instant_presence_geog on dispatch.instant_presence using gist (geog) where online;
create table dispatch.instant_tracks (                    -- vị trí cuối của thợ khi đang đến; không lưu lịch sử
  request_id text primary key references dispatch.instant_requests(id) on delete cascade,
  customer_id text not null references users(id), photographer_id text not null references photographers(user_id),
  active boolean not null, lat double precision not null, lng double precision not null, accuracy_m double precision not null,
  heading double precision, at timestamptz not null
);
```

`set_updated_at` chỉ gắn vào `instant_requests` và `instant_presence`. Tiền của chụp ngay đi qua `payments` và sổ cái (mục 2.4) với `subject_type = 'instant_request'`; `payment_id`/`refund_id` trên yêu cầu là con trỏ tới khoản hiện hành (một yêu cầu có thể có nhiều khoản, adapter đọc `paymentsOfRequest` từ `payments`).

### 2.9 Loại nhà cung cấp, album, giải thưởng, hợp đồng và Đăng việc (2026-10-05)

Theo `domain-model.md` mục 2.8. Bảng của phần hợp đồng (`booking_milestones`, cột mới của `bookings`) là đề xuất, chỉ tạo khi chốt; `booking_deliveries`, `booking_delivery_samples`, `booking_delivery_links` và `booking_delivery_staged` do be#55 tạo (migration `1796400000001_delivery_tables`, xem ghi chú dưới DDL giao hàng). Từ be#53 `booking_milestones` là view trên `payment_milestones` (§2.4), không phải bảng.

```sql
alter table photographers
  add column provider_type text not null default 'individual' check (provider_type in ('individual','artist','studio')),
  add column artist_since  timestamptz,
  add column studio_district text,   -- công khai, sao từ studio_addresses.district (chỉ server ghi)
  add column studio_city     text,   -- công khai, sao từ studio_addresses.city (chỉ server ghi)
  add column studio_area_code text references areas(code) deferrable initially deferred,   -- be#66: sao từ studio_addresses.area_code
  add column approved_award_count int not null default 0,
  add column accepting_orders boolean not null default false;   -- dẫn xuất = verified and onboarding_complete (chỉ server ghi, #133)
create table studio_addresses (
  photographer_id text primary key references photographers(user_id) on delete cascade,
  line text not null, ward text, district text not null, city text not null, lat double precision, lng double precision,
  area_code text references areas(code) deferrable initially deferred,   -- be#66: khu vực chọn từ danh mục
  updated_at timestamptz not null default now()   -- trigger set_updated_at như các bảng khác
);

create table awards (
  id              text primary key,
  photographer_id text not null references photographers(user_id) on delete cascade,
  competition     text not null,
  year            smallint not null check (year between 1950 and 2100),
  category        text,
  result          text not null check (result in ('gold','silver','bronze','honorable','finalist','exhibited')),
  work_post_id    text references posts(id) on delete set null,
  status          text not null default 'pending' check (status in ('pending','needs_info','approved','rejected','revoked')),
  review_note     text,
  reviewed_by     text,   -- không khoá ngoại tới users: nhân viên duyệt có thể không có hàng users (R4, be#41)
  reviewed_at     timestamptz,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);
create index ix_awards_photographer on awards (photographer_id, status);
-- be#41 (`1797000000001_staff_awards_review`): hàng đợi S23.07 đọc theo trạng thái và thời điểm; `ix_awards_queue (status, created_at, id)` giữ nguyên.
create index ix_awards_status_updated on awards (status, updated_at);
create index ix_awards_status_reviewed on awards (status, reviewed_at);
create table award_proofs (
  award_id    text primary key references awards(id) on delete cascade,
  links       text[] not null default '{}',
  purge_after timestamptz
);
-- #52 (Task 5): nhật ký duyệt giải thưởng, mỗi lần staff duyệt một dòng; không khoá ngoại để nhật ký sống lâu hơn giải.
create table award_audit (
  id       text primary key,
  award_id text not null,
  actor_id text not null,
  action   text not null check (action in ('approve','needs_info','reject','revoke')),
  note     text,
  at       timestamptz not null
);
create index ix_award_audit_award on award_audit (award_id, at);
create table award_proof_files (
  award_id text not null references award_proofs(award_id) on delete cascade,
  position smallint not null,
  file_id  text not null references files(id),
  primary key (award_id, position)
);

create table albums (
  id              text primary key,
  photographer_id text not null references photographers(user_id) on delete cascade,
  title           text not null check (char_length(title) between 1 and 40),
  description     text check (char_length(description) <= 300),
  cover_post_id   text,                      -- fk posts, đặt sau khi tạo posts.album_id
  cover_position  smallint,
  position        int not null,
  post_count      int not null default 0,
  media_count     int not null default 0,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  unique (photographer_id, position) deferrable initially deferred
);
create unique index ux_albums_title on albums (photographer_id, lower(title));
alter table posts
  add column album_id       text references albums(id) on delete set null,
  add column album_position int,
  add constraint ck_posts_album check ((album_id is null) = (album_position is null));
-- #52: ràng buộc deferrable (không phải index một phần) để sắp lại bài đổi chỗ vị trí trong một giao dịch;
-- posts.album_id không `on delete set null` (sẽ phá ck_posts_album), deleteAlbum gỡ bài trước.
alter table posts add constraint ux_posts_album_position unique (album_id, album_position) deferrable initially deferred;
alter table albums add constraint fk_albums_cover foreign key (cover_post_id) references posts(id) on delete set null;
alter table services add column revisions smallint not null default 1 check (revisions between 0 and 5);
-- Khi bật video: post_images → post_media (kind text check (kind in ('image','video')), duration_ms int, poster_file_id text references files(id)).

-- be#57 (migration 1796600000002_instant_jobs): các bảng dưới đây theo JobRecord / QuoteRecord / JobInviteRecord / JobMatchRecord
-- của domain. Khác bản đề xuất cũ: jobs thêm customer_name, customer_avatar_url, customer_hire_count, customer_phone_verified
-- (ảnh chụp JobCustomer), area_id, area_name, geohash5 (JobArea; bỏ district, geohash); specialty_id không FK (taxonomy_items có khoá (grp, id)
-- và domain nhận 'other'); recent_quoters, awarded_to dẫn xuất bằng truy vấn, không là cột; quotes thêm photographer_snapshot,
-- album_snapshot (ảnh chụp, không bao giờ truy vấn), photo_count nullable (BookingTerms.photoCount).
create table jobs (
  id text primary key, customer_id text not null references users(id),
  customer_name text not null, customer_avatar_url text, customer_hire_count int not null default 0, customer_phone_verified boolean not null default false,
  specialty_id text not null,                -- không FK (R0.14)
  title text not null check (char_length(title) between 10 and 60), description text not null default '' check (char_length(description) <= 1000),
  schedule_kind text not null check (schedule_kind in ('fixed','flexible')),
  day date, start_time time, end_time time, from_day date, to_day date,
  day_from date not null, day_to date not null, duration_minutes int not null check (duration_minutes > 0),
  area_id text not null, area_name text not null, city text not null, city_key text not null, geohash5 text not null,
  lat double precision not null, lng double precision not null,
  budget_min bigint, budget_max bigint,      -- cả hai hoặc không có (ck_jobs_budget)
  wants_edited_count int, wants_delivery_days int,
  allowed_providers text not null default 'all' check (allowed_providers in ('all','artist','studio')),
  quote_deadline timestamptz not null, extended boolean not null default false,
  status text not null default 'draft' check (status in ('draft','open','awarded','expired','closed')),
  quote_count int not null default 0, new_quote_count int not null default 0, view_count int not null default 0,
  invite_count int not null default 0, match_count int not null default 0,
  awarded_quote_id text,                     -- id ULID của báo giá (quotes.id), không phải uid thợ
  booking_id text references bookings(id) on delete set null,
  checkout_quote_id text,                    -- id ULID của báo giá
  checkout_booking_id text,                  -- không FK: checkout {quoteId, bookingId, expiresAt} là một khối và bản nháp hết hạn bị xoá cứng
  checkout_expires_at timestamptz, expiring_notified_at timestamptz, closed_at timestamptz,
  references_purge_after timestamptz, quotes_seen_at timestamptz,
  version int not null default 1, created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  check ((schedule_kind = 'fixed' and day is not null) or (schedule_kind = 'flexible' and from_day is not null and to_day is not null))
);
create index ix_jobs_open on jobs (status, geohash5, quote_deadline) where status = 'open';
create index ix_jobs_deadline on jobs (quote_deadline) where status = 'open';
create index ix_jobs_customer on jobs (customer_id, created_at desc);
create index ix_jobs_purge on jobs (references_purge_after) where references_purge_after is not null;
create table job_references (                -- lưu file_id (be#56 F5); domain đọc ra {url, path = storage_key}
  job_id text not null references jobs(id) on delete cascade, position smallint not null, file_id text not null references files(id),
  primary key (job_id, position)
);
create table quotes (
  id text primary key, job_id text not null references jobs(id) on delete cascade,
  photographer_id text not null references photographers(user_id), customer_id text not null references users(id),
  job_title text not null, photographer_snapshot jsonb not null, album_snapshot jsonb,
  based_on_service_id text references services(id) on delete set null,
  price bigint not null check (price > 0), duration_minutes int not null, photo_count int, edited_count int not null,
  delivery_days int not null check (delivery_days between 1 and 60), revisions smallint not null check (revisions between 0 and 5),
  milestones jsonb not null, milestone_shoot bigint not null, milestone_delivery bigint not null,
  proposal_day date not null, proposal_start time not null, proposal_end time not null,
  message text not null check (char_length(message) between 20 and 500),
  album_id text references albums(id) on delete set null, invited boolean not null default false,
  fit int not null default 0 check (fit between 0 and 100),
  status text not null default 'submitted' check (status in ('submitted','withdrawn','accepted','not_selected','declined')),
  not_selected_reason text check (not_selected_reason in ('awarded','expired','closed')),
  auto_withdrawn boolean not null default false, decline_reason text,
  booking_id text references bookings(id) on delete set null,
  withdrawn_at timestamptz, version int not null default 1,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  constraint ux_quotes_job_photographer unique (job_id, photographer_id)      -- cũng là đích của fk_bookings_quote
);
alter table jobs add constraint fk_jobs_awarded_quote foreign key (awarded_quote_id) references quotes(id);
alter table jobs add constraint fk_jobs_checkout_quote foreign key (checkout_quote_id) references quotes(id);
create table job_invites (
  job_id text not null references jobs(id) on delete cascade, photographer_id text not null references photographers(user_id) on delete cascade,
  customer_id text not null references users(id), fit int not null default 0 check (fit between 0 and 100),
  job_status text not null default 'open' check (job_status in ('open','closed')),
  created_at timestamptz not null default now(), seen_at timestamptz, primary key (job_id, photographer_id)
);
create table job_matches (
  job_id text not null references jobs(id) on delete cascade, photographer_id text not null references photographers(user_id) on delete cascade,
  fit int not null default 0 check (fit between 0 and 100), job_status text not null default 'open' check (job_status in ('open','closed')),
  created_at timestamptz not null default now(), primary key (job_id, photographer_id)
);
create table job_views (                     -- ai đã xem việc (view_count dẫn xuất)
  job_id text not null references jobs(id) on delete cascade, user_id text not null references users(id) on delete cascade,
  at timestamptz not null, primary key (job_id, user_id)
);
alter table chats add constraint fk_chats_job foreign key (job_id) references jobs(id) on delete set null;
-- bookings.quote_id giữ id của domain (= uid thợ, createQuoteBookingDraft đặt quoteId = quote.id), nên KHÔNG khoá tới quotes(id)
-- (mọi booking báo giá sẽ bị từ chối lúc COMMIT). Khoá thay thế, đều deferrable (be#57, ruling R0.12):
alter table bookings add constraint fk_bookings_job foreign key (job_id) references jobs(id);
alter table bookings add constraint fk_bookings_quote foreign key (job_id, quote_id) references quotes(job_id, photographer_id);

-- Hợp đồng (đề xuất)
alter table bookings
  add column source          text not null default 'package' check (source in ('package','quote','instant','spot','spot_slot')),
  add column terms           jsonb,              -- BookingTerms; null với booking cũ (đọc service_snapshot)
  add column job_id          text,               -- be#57: fk_bookings_job
  add column quote_id        text,               -- be#57: giữ uid thợ; fk_bookings_quote (job_id, quote_id) → quotes(job_id, photographer_id), xem trên
  add column revisions_used  smallint not null default 0,
  add column delivery_days   smallint not null default 7 check (delivery_days between 1 and 90),   -- #207: snapshot lúc đặt; delivery_due_at dẫn xuất = shot_at + delivery_days * interval '1 day'
  add column delivery_cancelled_at timestamptz,                                                    -- #207: từ deliveryCancel.at; dueAt dẫn xuất từ shot_at + delivery_days, refundedAmount từ refunds (reason = 'late_delivery')
  add column shot_at timestamptz, add column delivered_at timestamptz, add column approved_at timestamptz, add column auto_approve_at timestamptz;
create table booking_milestones (
  booking_id    text not null references bookings(id) on delete cascade,
  kind          text not null check (kind in ('shoot','delivery')),
  amount        bigint not null check (amount >= 0),
  status        text not null default 'held' check (status in ('held','released','refunded','disputed')),
  payout_id     text references payouts(id),      -- gán khi giải ngân / vào lô chi trả (#152)
  release_after timestamptz,
  released_at   timestamptz,
  primary key (booking_id, kind)
);
-- Bàn giao hai lớp (#152): booking_deliveries công khai cho cả hai bên (chỉ chứa samples đã đóng watermark),
-- link bộ ảnh gốc bảo mật nằm riêng ở booking_delivery_links và chỉ mở khi approved.
create table booking_deliveries (
  id            text primary key,
  booking_id    text not null references bookings(id) on delete cascade,
  round         smallint not null,
  photo_count   int not null default 0,
  link_host     text not null,                    -- ví dụ 'drive.google.com' để app vẽ 'drive.google.com/••••••••'
  note          text,
  submitted_at  timestamptz not null default now(),
  submitted_by  text not null references users(id),
  decision      text check (decision in ('approve','request_revision')),
  decision_note text,
  decision_extra boolean default false,
  decision_auto boolean default false,
  decided_at    timestamptz,
  decision_photo_notes jsonb not null default '[]',  -- be#55: DeliveryDecision.photoNotes (tài liệu không có cột)
  unique (booking_id, round)
);
create table booking_delivery_samples (
  id            text primary key,
  delivery_id   text not null references booking_deliveries(id) on delete cascade,
  position      smallint not null,
  file_id       text references files(id),        -- be#55: tệp delivery_sample; thay hẳn path và thumb_path (không còn hai cột đó, URL suy từ files.storage_key / thumb_key khi đọc); nullable chỉ để job xoá sau 90 ngày bỏ tham chiếu trước khi xoá tệp; NO ACTION: tệp đang được tham chiếu không xoá được
  width         int not null,
  height        int not null,
  unique (delivery_id, position)
);
create table booking_delivery_links (             -- 🔒 bảo mật, mở khi booking approved
  booking_id    text primary key references bookings(id) on delete cascade,
  round         smallint not null,
  link          text not null check (link like 'https://%'),
  unlocked_at   timestamptz
);
-- be#55: mẫu đã tải lên cho một booking, chưa thuộc vòng nào đã nộp (Firestore bookings/{id}/deliverySamples/{fileId}).
create table booking_delivery_staged (
  booking_id  text not null references bookings(id) on delete cascade,
  file_id     text not null references files(id),
  uploader_id text not null references users(id),
  created_at  timestamptz not null default now(),
  primary key (booking_id, file_id)
);
create index ix_booking_delivery_staged_uploader on booking_delivery_staged (uploader_id);
create index ix_booking_delivery_staged_file on booking_delivery_staged (file_id);
create index ix_booking_delivery_samples_file on booking_delivery_samples (file_id) where file_id is not null;
```

> **Chỉnh theo be#55 (`1796400000001_delivery_tables`).** Tên ràng buộc: `pk_`, `ux_booking_deliveries_round`, `ux_booking_delivery_samples_position`, `ck_booking_deliveries_decision`, `ck_booking_delivery_links_https`, khoá `fk_booking_deliveries_{booking,submitted_by}`, `fk_booking_delivery_samples_{delivery,file}`, `fk_booking_delivery_links_booking`, `fk_booking_delivery_staged_{booking,file,uploader}`, tất cả `deferrable initially deferred`. `booking_delivery_previews` của đề xuất cũ không được tạo: mẫu đã đóng dấu nằm ở `booking_delivery_samples.file_id` (tệp `files` có `thumb_key`).

### 2.10 Xác minh nhận đơn (S21, #135, 2026-10-08)

Theo `domain-model.md` mục 2.9. Chỉ là chuẩn đích: `services/api` chưa có migration cho phần này (không có route đặt lịch ở đó, giống #133).

```sql
alter table photographers
  add column business_verified boolean not null default false;   -- công khai, chỉ server ghi (con dấu Studio)

create table verifications (
  user_id        text primary key references users(id) on delete cascade,
  kind           text not null check (kind in ('individual','studio')),
  status         text not null default 'not_started'
                 check (status in ('not_started','in_progress','submitted','approved','rejected','revoked')),
  phone_done_at  timestamptz,                       -- phản chiếu user_contacts.phone_verified (bước điện thoại là cờ đó)
  fee_payment_id text references payments(id),     -- #203; payments.subject_type = 'verification_fee'; rỗng tới khi phí được ghi (và ở bản ghi gửi trước #203)
  fee_amount     bigint check (fee_amount > 0),
  fee_paid_at    timestamptz,
  identity_method text check (identity_method in ('vneid','nfc')),
  identity_checked_at timestamptz,
  identity_result text check (identity_result in ('passed','failed')),
  identity_failure text check (identity_failure in ('underage','identity_in_use','provider_failed')),
  masked_name    text,                              -- "NGUYỄN M** T**"; tên đầy đủ chỉ ở identities
  session_id     text,                              -- phiên VNeID/chip đang chờ
  session_method text check (session_method in ('vneid','nfc')),
  session_started_at timestamptz,
  attempts_day   date,                              -- ngày giờ Việt Nam của số đếm
  attempts_count smallint not null default 0 check (attempts_count between 0 and 3),   -- số lần BẮT ĐẦU xác minh trong ngày VN (kể cả bỏ dở)
  fee_attempt    smallint not null default 1,
  rules_accepted_at timestamptz,
  rules_version  text,
  submitted_at   timestamptz,
  decided_at     timestamptz,
  decided_by     text references users(id),
  reject_code    text check (reject_code in ('fake_avatar','stolen_portfolio','identity_mismatch','duplicate_account','underage','other')),
  reject_text    text,
  free_resubmits_left smallint not null default 1 check (free_resubmits_left >= 0),
  nudged_at      timestamptz,
  version        int not null default 1,
  -- nhánh doanh nghiệp (Firestore: verifications/{uid}.business)
  business_subject text check (business_subject in ('studio','organizer')),   -- chủ hồ sơ doanh nghiệp (S30, #223); bản ghi cũ không có thì là 'studio'
  business_status text check (business_status in ('submitted','approved','rejected')),
  business_kind  text check (business_kind in ('company','household')),
  business_tax_code text,                           -- hộ kinh doanh: số định danh 12 số của chủ, hiện lưu dạng rõ (câu hỏi mở 9 của spec xác minh)
  business_name  text,
  business_address text,
  business_registry_status text check (business_registry_status in ('active','inactive')),
  business_doc_file_id text references files(id),   -- Storage businessDocs/{uid}/{ulid}.jpg
  business_representative_matched boolean,
  business_submitted_at timestamptz,
  business_decided_at timestamptz,
  business_decided_by text references users(id),
  business_reject_code text check (business_reject_code in ('inactive','representative_mismatch','doc_unreadable','other')),
  business_reject_text text,
  business_purge_after timestamptz,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);
create index ix_verifications_queue on verifications (status, submitted_at);                      -- hàng đợi staff; Firestore: (status, submittedAt)
create index ix_verifications_nudge on verifications (status, nudged_at, updated_at);             -- job nhắc; Firestore: (status, nudgedAt, updatedAt), nudgedAt lọc ở truy vấn để bản đã nhắc không chặn trang
create index ix_verifications_business_queue on verifications (business_status, business_submitted_at);   -- Firestore: (business.status, business.submittedAt)

create table identities (                           -- 🔒 chỉ server; Firestore: users/{uid}/private/identity
  user_id         text primary key references users(id) on delete cascade,
  legal_name      text not null,
  dob             date not null,
  gender          text check (gender in ('male','female')),
  id_number_enc   text not null,                    -- mã hoá (KMS); không bao giờ ở dạng rõ
  id_hash         text not null,                    -- HMAC có khoá bí mật
  id_last4        text check (id_last4 ~ '^[0-9]{4}$'),   -- #343: 4 số cuối, ghi lúc xác minh; null ở bản ghi cũ; dùng cho S23.13
  method          text not null check (method in ('vneid','nfc')),
  provider        text not null,
  provider_ref    text not null,
  verified_at     timestamptz not null,
  created_at      timestamptz not null default now()
);
create table identity_hashes (                      -- 🔒 một số định danh một tài khoản; Firestore: identity_hashes/{idHash}
  id_hash    text primary key,
  user_id    text not null references users(id) on delete restrict,   -- giữ sau khi xoá tài khoản theo luật thuế (spec xác minh §9, cần kế toán xác nhận)
  created_at timestamptz not null default now(),
  unique (user_id)
);
create table verification_audit (                   -- 🔒 Firestore: verificationAudit/{id}
  id         text primary key,
  user_id    text not null references users(id),
  target     text not null check (target in ('identity','business')),
  action     text not null,
  reason     text,
  note       text,
  actor_id   text references users(id),
  other_user_id text references users(id),          -- tài khoản kia khi trùng danh tính
  at         timestamptz not null default now()
);
create index ix_verification_audit_user on verification_audit (user_id, at desc);
create trigger trg_verifications_updated before update on verifications for each row execute function set_updated_at();

### 2.11 Báo cáo và chặn (S20, #144)

Theo `domain-model.md` mục 2.10.

```sql
create table blocks (
  blocker_id        text not null references users(id) on delete cascade,
  blocked_id        text not null references users(id) on delete cascade,
  blocked_name      text not null default '',
  blocked_avatar_url text,
  source            text not null check (source in ('menu','report')),
  created_at        timestamptz not null default now(),
  primary key (blocker_id, blocked_id)
);
create index ix_blocks_blocker_created on blocks (blocker_id, created_at desc);

create table reports (
  id              text primary key,
  reporter_id     text not null references users(id) on delete cascade,
  target_type     text not null check (target_type in ('user','post','message','event')),
  target_id       text not null,
  chat_id         text references chats(id),
  target_owner_id text references users(id),
  reason          text not null check (reason in ('spam','scam','harassment','inappropriate','stolen_photos','impersonation','other')),
  text            text,
  blocked         boolean not null default false,
  snapshot        jsonb not null default '{}'::jsonb,
  status          text not null default 'open' check (status in ('open','dismissed','actioned')),
  staff_note      text,
  decided_by      text references users(id),
  decided_at      timestamptz,
  created_at      timestamptz not null default now()
);
create index ix_reports_status_created on reports (status, created_at);

create table report_quotas (
  user_id         text not null references users(id) on delete cascade,
  day             date not null,
  count           smallint not null default 0 check (count between 0 and 20),
  primary key (user_id, day)
);

-- Điểm chụp và lịch tại điểm (2026-10-08, #194; `domain-model.md` mục 2.11)
create table spots (
  id             text primary key,
  name           text not null,
  city           text not null,
  area_code      text not null,
  lat            double precision not null,
  lng            double precision not null,
  geohash        text not null,
  radius_m       int not null check (radius_m between 100 and 3000), -- luôn chạm tới đỉnh xa nhất của ranh giới (be#175)
  outline        geography(Polygon,4326),       -- ranh giới chính
  extra_borders  geography(MultiPolygon,4326) check (extra_borders is null or ST_IsValid(extra_borders::geometry)), -- be#175: các khu khác
  cover_url      text,
  cover_card_url text,
  cover_path     text,
  description    text not null default '',
  tips           jsonb not null default '[]'::jsonb,
  season_months  jsonb not null default '[]'::jsonb,
  pinned         boolean not null default false,
  hidden         boolean not null default false,
  status         text not null default 'active' check (status in ('active','archived')),
  -- be#175: ix_spots_outline, ix_spots_extra_borders (GiST, where … is not null). API trả `borders`: outline trước, rồi extra_borders.
  -- #52: geog geography(Point,4326) generated always as (ST_SetSRID(ST_MakePoint(lng, lat), 4326)::geography) stored,
  --      ix_spots_geog (GiST), ix_spots_area (area_code) where status = 'active'. Vùng (region) không lưu: dẫn xuất từ area_code.
  hot_score      int not null default 0,
  stats          jsonb not null default '{"posts14d":0,"events":0,"bookings14d":0,"openSchedules":0,"providersWeek":0,"providersWeekend":0}'::jsonb,
  ranked_at      timestamptz,
  updated_by     text not null,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

create table spot_schedules (
  id             text primary key,
  provider_id    text not null references photographers(user_id) on delete cascade,
  assignee_id    text references photographers(user_id) on delete cascade,
  spot_id        text not null references spots(id) on delete restrict,
  window_start   time not null,
  window_end     time not null check (window_end > window_start),
  service_ids    jsonb not null default '[]'::jsonb,
  price_from     bigint,
  fixed_spot     boolean not null default true,  -- be#175: booking đầu của buổi khoá buổi đó vào điểm này
  status         text not null default 'open' check (status in ('open','cancelled')),
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

create table spot_schedule_days (
  schedule_id    text not null references spot_schedules(id) on delete cascade,
  day            date not null,
  primary key (schedule_id, day)
);

create table spot_slot_offers (
  id             text primary key,
  provider_id    text not null references photographers(user_id) on delete cascade,
  schedule_id    text not null references spot_schedules(id) on delete cascade,
  spot_id        text not null references spots(id) on delete restrict,
  name           text not null,
  price          bigint not null check (price >= 10000 and price <= 100000000),
  slot_minutes   smallint not null check (slot_minutes between 15 and 90),
  gap_minutes    smallint not null check (gap_minutes between 0 and 30),
  photo_count    smallint not null check (photo_count >= 1),
  edited_count   smallint not null check (edited_count >= 0 and edited_count <= photo_count),
  delivery_days  smallint not null check (delivery_days between 1 and 30),
  status         text not null default 'open' check (status in ('open','closed')),
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

-- spot_day_intervals: khoảng thời gian đã được giữ chỗ/đặt tại điểm.
-- Ghi chú: hình chiếu công khai trên Firestore (/spot_days/{id}) lược bỏ booking_id để bảo vệ quyền riêng tư.
create table spot_day_intervals (
  id             text primary key,
  schedule_id    text not null references spot_schedules(id) on delete cascade,
  day            date not null,
  start_time     time not null,
  end_time       time not null check (end_time > start_time),
  offer_id       text references spot_slot_offers(id) on delete set null,
  booking_id     text references bookings(id) on delete cascade,
  created_at     timestamptz not null default now()
);

-- Mở rộng bookings cho điểm chụp và chia suất (#194)
alter table bookings
  add column spot_id          text references spots(id),
  add column spot_schedule_id text references spot_schedules(id),
  add column slot_offer_id    text references spot_slot_offers(id),
  add column assignee_id      text references photographers(user_id),
  add column assignee_kind    text check (assignee_kind in ('solo','member')),
  add column assigned_at      timestamptz;
```

### 2.12 Studio và thành viên (S26, #136)

> **Chỉnh theo be#54 (`1795700000003_booking_studio`).** DDL dưới là chuẩn đích; khi lệch, migration là nguồn đúng:
> - `studio_members.application_post_id` (S27: bài tuyển dẫn tới việc gia nhập, từ `applicationId` của tài liệu thành viên) không có trong DDL.
> - `studio_day_load_bookings.updated_at` là **mốc do domain sở hữu**: domain vào-ra `updatedAt` của chính nó, nên ứng dụng ghi cột này, không có trigger `set_updated_at` (quy tắc trigger của `AGENTS.md` chỉ bao hàng bookkeeping của hàng). Cùng quy tắc cho `studio_collaborations.updated_at` và `collab_jobs.updated_at` (mục 2.13). Giá nếu sai: một lần đổi tên cột ở migration sau.
> - `ix_studio_day_load_bookings_booking` thêm vì xoá hoặc đổi booking tra theo `booking_id`; `studio_quotas` chỉ giữ ngày mới nhất mỗi người (tài liệu Firestore là một bản mỗi người).
> - `photographers` thêm `studio_joined_at`, `studio_cooldown_until`, `member_count` (`ck_photographers_member_count >= 0`), `assignable_members` và các bộ đếm `late_assign_count`, `change_declined_count`, `late_reassign_count`, `late_delivery_count` do use case ghi.
> - Cột studio của `reviews` (`via_studio_id`, `via_studio_name`, `assignee_id`, `assignee_name`) **be#55 thêm cùng bảng `reviews`** (migration `1796400000001_delivery_tables`, §2.4), không phải `alter` riêng.

Theo `domain-model.md` mục 2.12. Chỉ là chuẩn đích: `services/api` chưa có migration cho phần này (không có route đặt lịch ở đó).

```sql
create table studio_members (
  studio_id            text not null references photographers(user_id),
  member_id            text not null references photographers(user_id),
  created_at           timestamptz not null default now(),
  status               text not null check (status in ('invited','requested','active','declined','cancelled','expired','left','removed')),
  initiated_by         text not null check (initiated_by in ('studio','member')),
  expires_at           timestamptz not null,
  responded_at         timestamptz,
  joined_at            timestamptz,
  ended_at             timestamptz,
  ended_by             text check (ended_by in ('member','studio','system')),
  expiring_notified_at timestamptz,
  studio_name          text not null default '',
  studio_avatar_url    text,
  member_name          text not null default '',
  member_avatar_url    text,
  version              int not null default 0,
  primary key (studio_id, member_id, created_at),
  check (studio_id <> member_id)
);
-- một thợ chỉ `active` ở một studio; một cặp chỉ có một quan hệ mở
create unique index ux_studio_members_active_member on studio_members (member_id) where status = 'active';
create unique index ux_studio_members_open_pair on studio_members (studio_id, member_id) where status in ('invited','requested','active');
create index ix_studio_members_studio_status on studio_members (studio_id, status);
create index ix_studio_members_due on studio_members (status, expires_at) where status in ('invited','requested');

alter table photographers
  add column studio_id               text references photographers(user_id),  -- công khai, chỉ server ghi
  add column studio_joined_at        timestamptz,
  add column studio_cooldown_until   timestamptz,
  add column member_count            int not null default 0,
  add column assignable_members      int,
  add column name_key                text,                                    -- tên bỏ dấu, thường, cho tìm lời mời
  add column late_assign_count       int not null default 0,                  -- bộ đếm vi phạm: server ghi, staff xem
  add column change_declined_count   int not null default 0,
  add column late_reassign_count     int not null default 0,
  add column late_delivery_count     int not null default 0;
create index ix_photographers_studio on photographers (studio_id) where studio_id is not null;

alter table bookings
  add column is_studio          boolean not null default false,
  add column assignee_id        text references photographers(user_id),
  add column assignee_kind      text check (assignee_kind in ('member')),     -- chỉ 'member' tới khi S27 thêm 'collaborator' (khi đó migration đổi check)
  add column assign_status      text check (assign_status in ('unassigned','assigned')),
  add column assign_deadline    timestamptz,
  add column assign_overdue     boolean not null default false,
  add column assigned_at        timestamptz,
  add column assign_reminders_sent text[] not null default '{}',              -- 'h48' | 'h26'
  add column change_request     jsonb,                                        -- {at, note, respondBy, status, declineReason, answeredAt}
  add column studio_fault       jsonb,                                        -- {kind, at}
  add column assignment_returned jsonb;                                       -- {at, reason}
create index ix_bookings_assignee_status on bookings (assignee_id, status) where assignee_id is not null;
create index ix_bookings_assign_sweep on bookings (assign_status, assign_overdue, status, assign_deadline) where is_studio;
create index ix_bookings_unassigned_start on bookings (assign_status, status, day) where is_studio;   -- huỷ booking chưa giao thợ tới giờ chụp (studioStartCancels); Firestore: (assignStatus, status, day)

create table booking_assignments (
  booking_id    text not null references bookings(id) on delete cascade,
  seq           smallint not null,
  assignee_id   text not null references photographers(user_id),
  assignee_kind text not null check (assignee_kind in ('member')),
  at            timestamptz not null,
  by            text not null references users(id),
  reason        text,
  late          boolean not null default false,
  primary key (booking_id, seq)
);

create table studio_quotas (
  user_id         text not null references users(id) on delete cascade,
  day             date not null,
  studio_actions  smallint not null default 0,
  member_actions  smallint not null default 0,
  primary key (user_id, day)
);

create table studio_day_load_bookings (   -- tải theo ngày của studio: mỗi dòng một booking mở
  studio_id   text not null references photographers(user_id),
  day         date not null,
  booking_id  text not null references bookings(id) on delete cascade,
  assigned    boolean not null default false,   -- false = chưa giao thợ (unassignedIds), true = đã giao (assignedIds)
  primary key (studio_id, day, booking_id)
);
-- Số thợ rảnh của ngày không lưu: tính từ availability_days của các thành viên lúc tính lại.

alter table reviews
  add column via_studio_id   text references photographers(user_id),
  add column via_studio_name text,
  add column assignee_id     text references photographers(user_id),
  add column assignee_name   text;
-- khoá (booking_id, subject_type) đã có ở bảng reviews; booking studio có hai dòng: 'photographer' (thợ) và 'studio'
```

### 2.13 Studio tuyển thợ và cộng tác viên (S27, #151)

> **Chỉnh theo be#54 (`1795700000003_booking_studio`).** DDL dưới là chuẩn đích; khi lệch, migration là nguồn đúng:
> - `studio_collaborations.updated_at` và `collab_jobs.updated_at` là **mốc do domain sở hữu** (không trigger): domain vào-ra `updatedAt` của mình, và một bản đã lưu trữ giữ nguyên thời điểm nó kết thúc; `studio_collaborations.created_at` cũng được ghi, không chỉ lấy default.
> - `staff_flags` có khoá duy nhất `ux_staff_flags_poach (photographer_id, customer_id) where kind = 'collab_poaching'`: mỗi cặp thợ và khách chỉ một cờ tố cáo né phí, mãi mãi (Firestore bảo đảm điều này bằng id `poach_{photographerId}_{customerId}`; bảng thay id đó bằng chỉ mục duy nhất).
> - Chỉ mục thêm: `ix_recruit_applications_post_status` (đọc `appliedOf` của bài), `ix_recruit_post_specialties_specialty`, `ix_recruit_post_areas_area` (tra ngược từ chuyên môn và khu vực), `ix_collab_jobs_poaching`.

Theo `domain-model.md` mục 2.14. Chỉ là chuẩn đích: migration và route của máy chủ riêng cho S27 để Phase 2 (#90). Thù lao chỉ nằm ở `collab_jobs`, không có cột nào trên `bookings` hay `booking_assignments`.

```sql
create table recruit_posts (
  id                       text primary key,                                   -- ULID
  studio_id                text not null references photographers(user_id),
  studio_name              text not null default '',                           -- ảnh chụp lúc tạo, sửa, gia hạn
  studio_avatar_url        text,
  studio_business_verified boolean not null default false,
  kind                     text not null check (kind in ('collaborator','member')),
  title                    text not null check (char_length(title) between 8 and 80),
  frequency                text not null check (frequency in ('occasional','weekly','seasonal')),
  fee_type                 text not null check (fee_type in ('per_shoot','negotiable')),
  fee_amount               bigint check (fee_amount between 1000 and 100000000 and fee_amount % 1000 = 0),
  currency                 char(3) not null default 'VND',
  requirements             text not null default '' check (char_length(requirements) <= 600),
  status                   text not null check (status in ('open','closed','expired')),
  renewed                  boolean not null default false,
  application_count        int not null default 0,
  created_at               timestamptz not null default now(),
  updated_at               timestamptz not null default now(),
  expires_at               timestamptz not null,
  closed_at                timestamptz,
  check ((fee_type = 'per_shoot') = (fee_amount is not null))
);
create table recruit_post_specialties (   -- 1–4 mỗi tin
  post_id    text not null references recruit_posts(id) on delete cascade,
  specialty  text not null references taxonomy_items(id),
  position   smallint not null,
  primary key (post_id, specialty)
);
create table recruit_post_areas (         -- 1–5 mỗi tin, mã builtInAreas
  post_id  text not null references recruit_posts(id) on delete cascade,
  area_id  text not null,
  position smallint not null,
  primary key (post_id, area_id)
);
create index ix_recruit_posts_status_created on recruit_posts (status, created_at desc);
create index ix_recruit_posts_studio on recruit_posts (studio_id, status, created_at desc);
create index ix_recruit_posts_due on recruit_posts (status, expires_at) where status = 'open';
-- matchKeys/filterKeys của Firestore không thành cột: lọc bằng join recruit_post_specialties/areas

create table recruit_applications (
  post_id           text not null references recruit_posts(id),
  applicant_id      text not null references photographers(user_id),
  studio_id         text not null references photographers(user_id),
  kind              text not null check (kind in ('collaborator','member')),
  post_title        text not null,
  applicant_name    text not null default '',
  applicant_avatar_url text,
  status            text not null check (status in ('applied','accepted','declined','withdrawn','expired')),
  message           text not null default '',                                 -- ≤ 400 điểm mã, kiểm ở use case
  terms_accepted_at timestamptz,
  created_at        timestamptz not null default now(),
  expires_at        timestamptz not null,
  responded_at      timestamptz,
  primary key (post_id, applicant_id),                                          -- một ứng tuyển mỗi tin, mãi mãi
  check (kind = 'member' or terms_accepted_at is not null)
);
create table recruit_application_samples (  -- 0–3 bài của chính người ứng tuyển
  post_id      text not null,
  applicant_id text not null,
  sample_post_id text not null references posts(id),
  position     smallint not null,
  primary key (post_id, applicant_id, sample_post_id),
  foreign key (post_id, applicant_id) references recruit_applications(post_id, applicant_id) on delete cascade
);
create index ix_recruit_applications_studio on recruit_applications (studio_id, post_id, status, created_at desc);
create index ix_recruit_applications_applicant on recruit_applications (applicant_id, created_at desc);
create index ix_recruit_applications_due on recruit_applications (status, expires_at) where status = 'applied';

create table studio_collaborations (
  studio_id         text not null references photographers(user_id),
  collaborator_id   text not null references photographers(user_id),
  seq               int not null,                                               -- tăng dần theo cặp: seq lớn nhất = quan hệ mới nhất (doc Firestore chính); history/{ulid} = các seq nhỏ hơn
  status            text not null check (status in ('invited','requested','active','declined','cancelled','expired','ended')),
  initiated_by      text not null check (initiated_by in ('studio','collaborator','application')),
  application_post_id text,
  default_fee       bigint check (default_fee between 1000 and 100000000 and default_fee % 1000 = 0),
  terms_accepted_at timestamptz,
  studio_name       text not null default '',
  studio_avatar_url text,
  collaborator_name text not null default '',
  collaborator_avatar_url text,
  created_at        timestamptz not null default now(),
  expires_at        timestamptz not null,
  active_at         timestamptz,
  ended_at          timestamptz,
  ended_by          text check (ended_by in ('studio','collaborator','system')),
  updated_at        timestamptz not null default now(),
  primary key (studio_id, collaborator_id, seq),
  check (studio_id <> collaborator_id)
);
create unique index ux_studio_collaborations_open_pair on studio_collaborations (studio_id, collaborator_id) where status in ('invited','requested','active');
create index ix_studio_collaborations_studio on studio_collaborations (studio_id, status, updated_at desc);
create index ix_studio_collaborations_collaborator on studio_collaborations (collaborator_id, status, updated_at desc);
create index ix_studio_collaborations_due on studio_collaborations (status, expires_at) where status = 'invited';

create table collab_jobs (
  booking_id         text not null references bookings(id),
  collaborator_id    text not null references photographers(user_id),
  studio_id          text not null references photographers(user_id),
  customer_id        text not null references users(id),
  studio_name        text not null default '',
  collaborator_name  text not null default '',
  shoot_day          date not null,
  shoot_start        time not null,
  shoot_end          time not null,
  service_name       text not null default '',
  place_name         text not null default '',
  shoot_ends_at      timestamptz not null,
  agreed_fee         bigint not null check (agreed_fee between 1000 and 100000000 and agreed_fee % 1000 = 0),
  currency           char(3) not null default 'VND',
  offer_status       text not null check (offer_status in ('pending','accepted','declined','expired','replaced','returned','cancelled')),
  offer_at           timestamptz not null,
  offer_expires_at   timestamptz not null,
  accepted_at        timestamptz,
  declined_at        timestamptz,
  closed_at          timestamptz,                                               -- booking xong hoặc huỷ
  pay_status         text not null default 'none' check (pay_status in ('none','due','paid_reported','received','disputed')),
  pay_due_at         timestamptz,
  pay_paid_on        date,                                                      -- ngày studio báo đã trả (giờ VN)
  pay_method         text check (pay_method in ('bank','cash','other')),
  pay_reported_at    timestamptz,
  pay_received_at    timestamptz,
  pay_disputed_at    timestamptz,
  pay_overdue_flagged_at timestamptz,
  pay_dispute_flagged_at timestamptz,
  pay_check_after    timestamptz,                                               -- con trỏ của job: lần tới hỏi mốc chụp
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),
  primary key (booking_id, collaborator_id)
);
create index ix_collab_jobs_studio on collab_jobs (studio_id, updated_at desc);
create index ix_collab_jobs_collaborator on collab_jobs (collaborator_id, updated_at desc);
create index ix_collab_jobs_pair on collab_jobs (studio_id, collaborator_id, offer_status);
create index ix_collab_jobs_offer_due on collab_jobs (offer_status, offer_expires_at) where offer_status = 'pending';
create index ix_collab_jobs_pay_check on collab_jobs (offer_status, pay_status, pay_check_after) where pay_check_after is not null;
create index ix_collab_jobs_pay_due on collab_jobs (pay_status, pay_overdue_flagged_at, pay_due_at);
create index ix_collab_jobs_studio_month on collab_jobs (studio_id, pay_due_at);
create index ix_collab_jobs_poaching on collab_jobs (collaborator_id, customer_id, accepted_at desc);

create table recruit_counters (            -- photographers/{uid}/private/recruit, chỉ server
  user_id                 text primary key references users(id) on delete cascade,
  open_post_count         int not null default 0,
  post_actions_day        date,
  post_actions            smallint not null default 0,
  active_collab_count     int not null default 0,
  pending_invite_count    int not null default 0,
  collab_actions_day      date,
  collab_actions          smallint not null default 0,
  open_application_count  int not null default 0,
  apply_actions_day       date,
  apply_actions           smallint not null default 0,
  notices_day             date,
  notices                 smallint not null default 0,
  notice_post_ids         text[] not null default '{}',
  unpaid_flags            timestamptz[] not null default '{}',                  -- cờ trong 90 ngày gần nhất
  recruit_blocked_until   timestamptz
);

create table photographer_recruit_match_keys (   -- photographers/{uid}.recruitMatchKeys, chỉ server
  photographer_id text not null references photographers(user_id) on delete cascade,
  area_id         text not null,
  specialty       text not null,
  primary key (photographer_id, area_id, specialty)
);
create index ix_recruit_match_keys on photographer_recruit_match_keys (area_id, specialty);

create table staff_flags (
  id              text primary key,                                             -- 'poach_{photographerId}_{customerId}'
  kind            text not null check (kind in ('collab_poaching')),
  photographer_id text not null references photographers(user_id),
  customer_id     text not null references users(id),
  studio_id       text references photographers(user_id),
  job_ids         text[] not null default '{}',                                -- id của collab_jobs: '{bookingId}_{uid}'
  created_at      timestamptz not null default now()
);

-- Booking studio: thêm loại 'collaborator' và trạng thái nhận việc (S26 để chỗ ở mục 2.12)
alter table bookings
  drop constraint if exists bookings_assignee_kind_check,
  add constraint ck_bookings_assignee_kind check (assignee_kind in ('member','collaborator')),
  add column assignee_accepted boolean not null default true;                  -- false chỉ khi offer CTV đang chờ
alter table booking_assignments
  drop constraint if exists booking_assignments_assignee_kind_check,
  add constraint ck_booking_assignments_assignee_kind check (assignee_kind in ('member','collaborator')),
  add column offer_expires_at timestamptz,
  add column accepted_at      timestamptz,
  add column declined_at      timestamptz;
-- Chat studio–CTV: chats.kind thêm 'collab' (id 'collab_{studioId}_{collaboratorId}'; studio ở customer_id, CTV ở photographer_id)
```

### 2.14 Chủ sự kiện, nhận quản lý điểm, thợ tại điểm, nhân viên soát vé (S30, #223)

> **Chỉnh theo be#54 (`1795700000004_booking_entry`).** DDL dưới là chuẩn đích; khi lệch, migration là nguồn đúng:
> - Các bảng sự kiện của vé vào cửa (`events`, `event_ticket_types`, `entry_days`, `event_registrations`, `event_registration_items`, `event_registration_contacts`, `scan_attempts`) do be#54 tạo và sở hữu; be#56 chỉ `alter` (xem mục 2.6). `spot_access_fees` là của be#52 (`content_spots`), be#54 chỉ đọc.
> - `organizers.avatar_file_id` (khoá ngoại `files`, `on delete set null`) thay `avatar_url`, và `spot_claims.proof_file_ids text[]` (1 đến 3 id, `ck_spot_claims_proofs`) thay `proof_paths`: ruling be#54 (preflight mục 10) để ảnh luôn đi qua bảng `files` như `users.avatar_file_id`, URL phân giải lúc đọc; `claimSpot` nhận `proofFileIds` và route kiểm bằng `requireReadyFiles(..., { purpose: 'claim_proof' })`. Lời gọi Firebase đổi đường dẫn và URL ở rìa cho tới be#60.
> - `spot_claims.reviewed_by` không có khoá ngoại: nhân viên duyệt có thể không có hàng `users` (quy tắc be#48). `fk_spots_managed_by` (`spots.managed_by` → `organizers`, `deferrable`) thêm ở đây vì be#52 để `managed_by` chưa có khoá; `ux_spot_claims_pending` là một yêu cầu đang chờ mỗi điểm (hoặc mỗi đề xuất) và chủ sự kiện.
> - `scan_attempts` (`user_id`, `window_start`, `count`): ngân sách quét lỗi trong giờ hiện tại của một người quét (sửa D-I3 của S30), không có trong DDL gốc.
> - `spot_schedules.service_ids text[]` (không `jsonb`: không bao giờ lọc) và `last_day`; `spot_day_intervals` khoá `(schedule_id, day, start_time)`, có `updated_at`, không `id`, **không `booking_id`** (quyền riêng tư, xem mục 3): booking giữ khung giờ qua `spot_schedule_id`/`day`/`start_time` của chính nó. Giới hạn tên, tiểu sử, ghi chú ở migration tính theo mã ký tự và chỉ chặn hàng; quy tắc theo grapheme (3–60, tiểu sử ≤ 300) là của use case.
> - `passes` chỉ máy chủ, `ux_passes_booking`; bản của khách (`*/private/pass`) là chính hàng này đọc qua `bookings.booking_id` hoặc `pass_registrations`, nên `putPrivatePass` của store không ghi gì.

`domain-model.md` mục 2.16; bất biến 57–59.

```sql
-- Tài khoản chủ sự kiện: một dòng mỗi người dùng (là tài liệu, không phải vai trò).
create table organizers (
  user_id            text primary key references users(id) on delete cascade,
  name               text not null check (char_length(name) between 3 and 60),
  bio                text not null default '' check (char_length(bio) <= 300),
  avatar_file_id     text references files(id) on delete set null,   -- be#54: id tệp, URL phân giải lúc đọc
  status             text not null default 'active' check (status in ('active','suspended')),
  phone_verified     boolean not null default false,
  business_verified  boolean not null default false,
  payout_account_ok  boolean not null default false,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);
-- managedSpotIds của Firestore là dẫn xuất: select id from spots where managed_by = user_id.

-- Nhân viên soát vé (tối đa 10 giữ chỗ: active + invited chưa quá 72 giờ, kiểm trong use case).
create table organizer_gate_staff (
  organizer_id       text not null references organizers(user_id) on delete cascade,
  staff_user_id      text not null references users(id) on delete cascade,
  status             text not null default 'invited' check (status in ('invited','active','removed')),
  invited_at         timestamptz not null,
  responded_at       timestamptz,
  scans_day          date,                                                     -- scansToday.day (S30.07)
  scans_count        int not null default 0,
  primary key (organizer_id, staff_user_id),
  check (organizer_id <> staff_user_id)
);
create index ix_organizer_gate_staff_staff on organizer_gate_staff (staff_user_id, status);

-- Điểm (#194) thêm chủ quản lý, giá vào cửa tham khảo và giờ mở cửa.
alter table spots
  add column managed_by         text references organizers(user_id) on delete set null,  -- tối đa một chủ mỗi điểm
  add column access_type        text check (access_type in ('open','ticket')),           -- null = chưa có access
  add column access_note        text check (char_length(access_note) <= 120),
  add column access_source      text check (access_source in ('staff','organizer')),
  add column access_updated_at  timestamptz,
  add column open_time          time,
  add column close_time         time,
  add constraint ck_spots_open_hours check (open_time is null or close_time > open_time),
  add constraint ck_spots_access check ((access_type is null) = (access_source is null) and (access_type is null) = (access_updated_at is null));
create index ix_spots_managed_by on spots (managed_by) where managed_by is not null;

-- access.fees[] (≤ 6, kiểm trong use case).
create table spot_access_fees (
  spot_id            text not null references spots(id) on delete cascade,
  position           smallint not null check (position between 0 and 5),
  label              text not null check (char_length(label) between 1 and 40),
  amount_vnd         bigint not null check (amount_vnd > 0),
  primary key (spot_id, position)
);

-- Yêu cầu nhận quản lý điểm (staff duyệt). spot_id null = đề xuất điểm mới (proposal_*).
create table spot_claims (
  id                 text primary key,                                         -- ULID
  spot_id            text references spots(id) on delete cascade,
  proposal_name      text,
  proposal_address   text,
  organizer_id       text not null references organizers(user_id) on delete cascade,
  status             text not null default 'pending' check (status in ('pending','approved','rejected')),
  proof_file_ids     text[] not null check (cardinality(proof_file_ids) between 1 and 3), -- id `files` (purpose claim_proof), be#54
  note               text not null default '' check (char_length(note) <= 300),
  reason             text,                                                     -- lý do của staff, hoặc 'spot_managed'
  created_at         timestamptz not null default now(),
  reviewed_at        timestamptz,
  reviewed_by        text references users(id),
  check ((spot_id is null) = (proposal_name is not null and proposal_address is not null))
);
-- Mỗi điểm (hoặc mỗi chủ với đề xuất) tối đa một yêu cầu đang chờ.
create unique index ux_spot_claims_pending on spot_claims (coalesce(spot_id, ''), organizer_id) where status = 'pending';
create index ix_spot_claims_status_created on spot_claims (status, created_at);

-- Thợ tại điểm (≤ 50 mỗi điểm, kiểm trong use case); chỉ nhà cung cấp acceptsOrders.
create table spot_residents (
  spot_id            text not null references spots(id) on delete cascade,
  provider_id        text not null references photographers(user_id) on delete cascade,
  waives_provider    boolean not null default false,
  waives_guests      boolean not null default false,
  max_guests         smallint check (max_guests between 1 and 100),
  valid_until        date,                                                     -- tính cả ngày đó (giờ VN)
  added_at           timestamptz not null default now(),
  added_by           text not null references users(id),
  primary key (spot_id, provider_id)
);
create index ix_spot_residents_valid_until on spot_residents (valid_until) where valid_until is not null;

-- Sự kiện do chủ sự kiện tổ chức (EventHost.type = 'organizer'); cột vé vào cửa thêm ở S30 phần vé.
alter table events
  drop constraint if exists events_host_type_check,
  add constraint ck_events_host_type check (host_type in ('photographer','platform','organizer')),
  add column host_organizer_id text references organizers(user_id),
  add constraint ck_events_host_organizer check (host_type <> 'organizer' or host_organizer_id is not null);

-- Địa điểm của sự kiện (S30, Decision 16): bắt buộc để đăng sự kiện tạo từ VENUE_REQUIRED_FROM; chủ điểm
-- đồng ý trong 72 giờ khi host không phải chủ điểm; phí quản lý mỗi khách nằm trong giá vé (dòng venue_fee).
alter table events
  add column venue_kind          text check (venue_kind in ('managed_spot','paid_place','public')),
  add column venue_spot_id       text references spots(id),
  add column venue_fee_included  boolean,
  add column venue_fee_amount    bigint check (venue_fee_amount is null or venue_fee_amount > 0),  -- giá vào cửa tham khảo
  add column venue_commitment_at timestamptz,                                                     -- public: lúc tick cam kết
  add column venue_terms_version text,
  add column venue_consent       text not null default 'not_required'
    check (venue_consent in ('not_required','pending','accepted','declined','expired')),
  add column venue_consent_expires_at timestamptz,                                                -- lúc xin + 72 giờ
  add column venue_fee_per_guest bigint not null default 0 check (venue_fee_per_guest >= 0),
  add column venue_manager_id    text references organizers(user_id),                             -- chủ điểm đã đồng ý
  add constraint ck_events_venue_managed check (venue_kind is distinct from 'managed_spot' or venue_spot_id is not null),
  add constraint ck_events_venue_public check (venue_kind is distinct from 'public' or venue_commitment_at is not null),
  add constraint ck_events_venue_fee check (venue_fee_per_guest = 0 or (venue_manager_id is not null and venue_fee_per_guest < price));
create index ix_events_venue_consent on events (venue_spot_id, venue_consent);
create index ix_events_venue_consent_due on events (venue_consent_expires_at) where venue_consent = 'pending';

-- Vé vào cửa (S30, Decision 11): sự kiện type = 'entry' của chủ sự kiện ở điểm họ quản lý; khoảng bán
-- là starts_at/ends_at (≤ 180 ngày), sức chứa theo ngày ở entry_days; capacity/price/day_key rỗng.
alter table events
  drop constraint if exists events_type_check,
  add constraint ck_events_type check (type in ('photo_walk','mini_session','workshop','cosplay','other','entry')),
  add column closed_weekdays     smallint[] not null default '{}',   -- 0 = Chủ nhật … 6 = thứ Bảy
  add column closed_days         date[] not null default '{}',       -- ≤ 30
  add column open_time           time,                               -- openHours.start
  add column close_time          time,                               -- openHours.end
  add column daily_capacity      int check (daily_capacity is null or daily_capacity >= 1),  -- rỗng = không giới hạn
  add column refund_cutoff_hours smallint check (refund_cutoff_hours between 0 and 168),       -- mặc định 48
  add constraint ck_events_entry check (type <> 'entry' or (host_type = 'organizer' and spot_id is not null
    and open_time is not null and close_time > open_time and refund_cutoff_hours is not null));

create table event_ticket_types (
  event_id   text not null references events(id) on delete cascade,
  id         text not null,                                  -- giữ nguyên qua các lần sửa (vé đã bán trỏ vào)
  position   smallint not null,
  name       text not null check (char_length(name) between 3 and 40),
  price      bigint not null check (price > 0),
  hidden     boolean not null default false,                 -- loại đã bán chỉ được ẩn, không xoá
  primary key (event_id, id)
);

create table entry_days (
  event_id   text not null references events(id) on delete cascade,
  day        date not null,
  sold       int not null default 0 check (sold >= 0),
  held       int not null default 0 check (held >= 0),
  checked_in int not null default 0 check (checked_in >= 0),
  closed     boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (event_id, day)
);

alter table event_registrations
  drop constraint if exists event_registrations_quantity_check,
  add constraint ck_event_regs_quantity check (quantity between 1 and 10),   -- 1..4 vé sự kiện, 1..10 vé vào cửa (use case kiểm)
  add column visit_day          date,                                   -- vé vào cửa
  add column booking_id         text references bookings(id),           -- vé mua kèm buổi chụp (S04.03-entry)
  add column gate_checked_in_at timestamptz,
  add column ticket_code_last4  char(4);
create table event_registration_items (
  registration_id text not null references event_registrations(id) on delete cascade,
  ticket_type_id  text not null,
  name            text not null,                               -- tên và giá lúc mua
  price           bigint not null check (price > 0),
  qty             smallint not null check (qty >= 1),
  primary key (registration_id, ticket_type_id)
);
drop index if exists ux_event_regs_active;
create unique index ux_event_regs_active on event_registrations (event_id, user_id, coalesce(visit_day, '0001-01-01'))
  where status in ('held','paid') and booking_id is null;   -- một vé lẻ mỗi ngày tham quan
create index ix_event_regs_visit_day on event_registrations (visit_day, status) where visit_day is not null;

alter table payments
  add column line_kind  text check (line_kind in ('booking','entry_ticket','event_ticket','venue_fee')),
  add column payee_kind text check (payee_kind in ('organizer'));   -- rỗng = theo loại nhà cung cấp của người nhận

-- Thanh toán nhóm (S30, Decision 6): khách trả một khoản 'payment_group' (mã chuyển khoản riêng) tách thành
-- các khoản dòng 'awaiting_group' (không có mã) có group_id; trả đủ thì mọi dòng thành 'paid' cùng giao dịch.
alter table payments
  drop constraint if exists payments_subject_type_check,
  add constraint ck_payments_subject_type check (subject_type in ('booking','event_registration','instant_request','verification_fee','payment_group')),
  drop constraint if exists payments_status_check,
  add constraint ck_payments_status check (status in ('created','paid','expired','needs_review','refunded','partially_refunded','awaiting_group')),
  add column group_id text references payments(id);   -- khoản nhóm của dòng này
create index ix_payments_group on payments (group_id) where group_id is not null;
alter table refunds
  drop constraint if exists refunds_subject_type_check,
  add constraint ck_refunds_subject_type check (subject_type in ('booking','event_registration','instant_request','verification_fee','payment_group'));

-- Vé vào cửa mua kèm buổi chụp (S30, Decision 15).
alter table bookings
  add column entry_event_id        text references events(id),
  add column entry_visit_day       date,                                -- = day
  add column entry_items           jsonb,                               -- [{ticketTypeId, name, price, qty}] vé phải trả, giá lúc đặt
  add column entry_provider_ticket boolean,
  add column entry_waived_provider boolean,
  add column entry_waived_guests   boolean,
  add column entry_amount          bigint check (entry_amount >= 0),
  add column entry_registration_id text references event_registrations(id),  -- vé đang giữ/đã trả, có sau createPayment
  add column group_id              text references payments(id);        -- khoản nhóm gần nhất
alter table event_registrations
  add column booking_line_due_percent smallint check (booking_line_due_percent in (0, 100)),   -- vé booking để lại: hoàn 100 hoặc huỷ giữ tiền 0
  add column booking_line_due_reason  text check (booking_line_due_reason in ('provider_cancelled','customer_cancel'));

-- Mã gặp thợ / mã vào cửa (S30, Decisions 7–10): một mã 8 ký tự cho mỗi booking đã trả (trừ instant) hoặc vé vào
-- cửa đã trả; booking kèm vé dùng chung một mã. Chỉ máy chủ đọc; khách đọc bản sao của mình (Firestore
-- */private/pass), tài liệu công khai chỉ có 4 ký tự cuối. Vé vào cửa mới không còn ticket_code công khai.
create table passes (
  code        char(8) primary key check (code ~ '^[2-9A-HJ-NP-TV-Z]{8}$'),
  customer_id text not null references users(id),
  day         date not null,                                   -- ngày buổi chụp hoặc ngày tham quan
  booking_id  text unique references bookings(id),
  event_id    text references events(id),                      -- sự kiện của các vé (một mã không thuộc hai sự kiện)
  waived_checked_in_at timestamptz,                            -- cổng đã cho số người được miễn vé vào (một lần)
  created_at  timestamptz not null default now()
);
create table pass_registrations (
  code            char(8) not null references passes(code) on delete cascade,
  registration_id text not null unique references event_registrations(id),
  primary key (code, registration_id)
);
-- "Đang chụp" và câu hỏi "Buổi chụp có diễn ra không?" (S30, Decision 10); danh sách trạng thái đầy đủ
-- (gồm các trạng thái bàn giao #152 mà khối đầu chưa liệt kê).
alter table bookings
  drop constraint if exists bookings_status_check,
  add constraint ck_bookings_status check (status in ('draft','requested','accepted','declined','expired','cancelled','upcoming',
    'shooting','shot','delivered','revision_requested','approved','completed','reviewed')),
  add column pass_code4           char(4),                      -- 4 ký tự cuối của passes.code; rỗng: instant hoặc trả trước S30
  add column checked_in_at        timestamptz,                  -- thợ quét mã: upcoming → shooting
  add column shoot_question_at    timestamptz,
  add column shoot_question_until timestamptz,                  -- = shoot_question_at + 48 giờ; không trả lời → shot
  add column shoot_denied_at      timestamptz,                  -- "Không diễn ra": vẫn upcoming, tiền giữ chờ khiếu nại
  add column entry_waived_guest_count smallint check (entry_waived_guest_count >= 0);   -- số vé của khách được thợ tại điểm miễn
create index ix_bookings_shoot_question on bookings (status, shoot_question_until) where shoot_question_until is not null and shoot_denied_at is null;
create index ix_bookings_shoot_denied on bookings (status, shoot_denied_at) where shoot_denied_at is not null;   -- khiếu nại hệ thống sau 48 giờ
alter table disputes
  drop constraint if exists disputes_opened_by_check,
  add constraint ck_disputes_opened_by check (opened_by in ('customer','system'));   -- system: booking khách trả lời "Không diễn ra" 48 giờ chưa khiếu nại
drop index if exists ux_bookings_active_day;
create unique index ux_bookings_active_day on bookings (photographer_id, day) where status in ('requested','accepted','upcoming','shooting');
```

### 2.22 Ánh xạ đường dẫn Storage → `files`

| Đường dẫn Firebase Storage | Bảng / Cột liên kết | Mục đích `files.purpose` | Ghi chú |
|---|---|---|---|
| `avatars/{uid}/{ulid}.jpg` | `users.avatar_file_id` | `avatar` | Công khai, cạnh dài 512, tối đa 512 KiB |
| `chats/{chatId}/{uid}/{clientId}.jpg` | `messages.payload->>'fileId'` | `chat` | Riêng tư, cạnh dài 1280, tối đa 1.5 MiB |
| `posts/{uid}/{postId}/{key}.jpg` | `post_images.file_id` | `portfolio` | Công khai, cạnh dài 2048, tối đa 3 MiB |
| `posts/…` (ảnh thực tế) | `post_images.file_id` | `share` | Công khai, cạnh dài 1600, tối đa 2 MiB |
| `eventCovers/{uid}/{eventId}/{ulid}.jpg` | `events.cover_file_id` | `share` | Công khai, cạnh dài 1600, tối đa 2 MiB |
| `awardProofs/{uid}/{awardId}/{ulid}.jpg` | `award_proof_files.file_id` | `document` | Riêng tư, cạnh dài 2048, tối đa 3 MiB |
| `disputeEvidence/{uid}/{disputeId}/{fileId}.jpg` | `dispute_evidence.file_id` | `document` | Riêng tư, cạnh dài 2048, tối đa 3 MiB |
| `businessDocs/{uid}/{ulid}.jpg` | `verifications.business_doc_file_id` | `document` | Riêng tư, cạnh dài 2048, tối đa 3 MiB |
| `deliveries/{bookingId}/{round}/{ulid}.jpg`, `deliveryUploads/{bookingId}/{uploaderId}/{fileId}.jpg` | `booking_delivery_samples.file_id`, `booking_delivery_staged.file_id` | `delivery_sample` | Riêng tư, đóng dấu mờ .w.jpg và thumbnail .t.jpg, tối đa 2 MiB |
| `claimProofs/{uid}/{ulid}.(jpg\|png\|pdf)` | `spot_claims.proof_file_ids` | `claim_proof` | Riêng tư, tối đa 10 MiB, hỗ trợ PDF/PNG/JPEG |
| `serviceCovers/{uid}/{serviceId}/{ulid}.jpg` | `services.cover_file_id` | `portfolio` | Công khai, cạnh dài 2048, tối đa 3 MiB |
| `photographerCovers/{uid}/{ulid}.jpg` | `photographers.cover_file_id` | `portfolio` | Công khai, cạnh dài 2048, tối đa 3 MiB |
| `viewpoint_photo/{uid}/{ulid}.jpg` (bản công khai `pub/viewpoint_photo/{fileId}.jpg`, `.t.jpg`) | `spot_viewpoint_photos.file_id` | `viewpoint_photo` | Bản gốc riêng tư; bản công khai chỉ sau khi duyệt (be#77), cạnh dài 2048, tối đa 12 MiB, không đóng dấu |
| `exports/{uid}/{ulid}.zip` | Tệp xuất dữ liệu / thuế | null | Dùng putObject/presignGet trực tiếp của S3Store |

### 2.23 Điểm đứng chụp, khu, tầng, đường (be#77)

Nguồn: `../2026-12-01-viewpoints-field-collector-design.md` mục 4. Máy chủ riêng dùng PostGIS (`geography`); Firestore không có bản tương ứng (chỉ máy chủ riêng). Nhân sự thu thập (vai `creator`) ghi bản nháp; chỉ admin duyệt. Bốn migration: `1796083200001` (vai `creator`), `…002` (năm bảng), `…003` (mục đích tệp), `…004` (`set_updated_at`). Khoá ngoại tới `users` không có ở các cột `created_by`, `reviewed_by` (cột nhân sự, như `audit_log.actor_id`).

**Ba thay đổi ràng buộc đi cùng** (đổi hằng số của CHECK đã có, đều là `drop constraint` rồi `add constraint`):

```sql
-- 1796083200001: vai nhân sự `creator`
alter table staff_members drop constraint ck_staff_members_role;
alter table staff_members add constraint ck_staff_members_role check (role in ('admin','finance','support','sales','creator'));
alter table audit_log drop constraint ck_audit_log_actor_role;
alter table audit_log add constraint ck_audit_log_actor_role check (actor_role in ('admin','finance','support','sales','creator','studio','system'));

-- 1796083200003: mục đích tệp `viewpoint_photo`
alter table files drop constraint ck_files_purpose;
alter table files add constraint ck_files_purpose check (purpose is null or purpose in ('avatar','chat','share','delivery_sample','portfolio','document','claim_proof','viewpoint_photo'));
```

**Năm bảng** (1796083200002):

```sql
create table spot_zones (
  id         text not null,
  spot_id    text not null,
  name       text not null,
  color      text not null,
  area       geography(Polygon, 4326) not null,
  position   smallint not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint pk_spot_zones primary key (id),
  constraint ux_spot_zones_spot_id unique (spot_id, id),
  constraint fk_spot_zones_spot foreign key (spot_id) references spots(id) on delete cascade deferrable initially deferred,
  constraint ck_spot_zones_name check (char_length(name) between 2 and 40),
  constraint ck_spot_zones_color check (color ~ '^#[0-9A-Fa-f]{6}$'),
  constraint ck_spot_zones_area_valid check (ST_IsValid(area::geometry)),
  constraint ck_spot_zones_position check (position between 0 and 19)
);
create trigger trg_spot_zones_updated_at before update on spot_zones for each row execute function set_updated_at();

create table spot_floors (
  spot_id    text not null,
  code       text not null,
  name       text not null,
  position   smallint not null,
  height_m   numeric(5,1) not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint pk_spot_floors primary key (spot_id, code),
  constraint fk_spot_floors_spot foreign key (spot_id) references spots(id) on delete cascade deferrable initially deferred,
  constraint ck_spot_floors_code check (char_length(code) between 1 and 12),
  constraint ck_spot_floors_name check (char_length(name) between 1 and 40),
  constraint ck_spot_floors_height check (height_m between -100.0 and 1000.0),
  constraint ck_spot_floors_position check (position between 0 and 29)
);
create trigger trg_spot_floors_updated_at before update on spot_floors for each row execute function set_updated_at();

create table spot_paths (
  id         text not null,
  spot_id    text not null,
  name       text not null,
  line       geography(LineString, 4326) not null,
  profile    jsonb,
  profile_at timestamptz,
  position   smallint not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint pk_spot_paths primary key (id),
  constraint fk_spot_paths_spot foreign key (spot_id) references spots(id) on delete cascade deferrable initially deferred,
  constraint ck_spot_paths_name check (char_length(name) between 1 and 60),
  constraint ck_spot_paths_position check (position between 0 and 9)
);
create index ix_spot_paths_missing_profile on spot_paths (updated_at) where profile is null;
create trigger trg_spot_paths_updated_at before update on spot_paths for each row execute function set_updated_at();

create table spot_viewpoints (
  id                  text not null,
  spot_id             text not null,
  name                text not null,
  description         text,
  geog                geography(Point, 4326) not null,
  accuracy_m          smallint,
  elevation_m         integer,
  ground_elevation_m  integer,
  floor_code          text,
  zone_id             text,
  heading_deg         smallint,
  best_times          text[] not null default '{}',
  best_months         smallint[] not null default '{}',
  needs_ticket        boolean not null default false,
  access_note         text,
  status              text not null default 'draft',
  source              text not null,
  client_id           text,
  created_by          text not null,
  reviewed_by         text,
  reviewed_at         timestamptz,
  reject_reason       text,
  captured_at         timestamptz not null,
  version             integer not null default 1,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now(),
  elevation_checked_at timestamptz,  -- be#91 (1796342400001): nguồn độ cao đã trả lời cho toạ độ hiện tại
  constraint pk_spot_viewpoints primary key (id),
  constraint fk_spot_viewpoints_spot foreign key (spot_id) references spots(id) on delete restrict deferrable initially deferred,
  -- A removed zone or floor only reaches archived rows (replaceLayout refuses it while a live viewpoint uses it):
  -- the archived row keeps everything but the dangling reference.
  constraint fk_spot_viewpoints_floor foreign key (spot_id, floor_code) references spot_floors(spot_id, code) on delete set null (floor_code) deferrable initially deferred,
  constraint fk_spot_viewpoints_zone foreign key (spot_id, zone_id) references spot_zones(spot_id, id) on delete set null (zone_id) deferrable initially deferred,
  constraint ck_spot_viewpoints_name check (char_length(name) between 2 and 80),
  constraint ck_spot_viewpoints_description check (description is null or char_length(description) <= 500),
  constraint ck_spot_viewpoints_access_note check (access_note is null or char_length(access_note) <= 200),
  constraint ck_spot_viewpoints_reject_reason check (reject_reason is null or char_length(reject_reason) between 5 and 300),
  constraint ck_spot_viewpoints_heading check (heading_deg is null or heading_deg between 0 and 359),
  constraint ck_spot_viewpoints_accuracy check (accuracy_m is null or accuracy_m between 0 and 10000),
  constraint ck_spot_viewpoints_best_times check (best_times <@ array['sunrise','morning','noon','afternoon','sunset','night']::text[]),
  constraint ck_spot_viewpoints_best_months check (best_months <@ array[1,2,3,4,5,6,7,8,9,10,11,12]::smallint[]),
  constraint ck_spot_viewpoints_status check (status in ('draft','submitted','approved','rejected','archived')),
  constraint ck_spot_viewpoints_source check (source in ('app','staff_web','mcp')),
  constraint ck_spot_viewpoints_floor_elevation check (floor_code is null or elevation_m is null),
  constraint ck_spot_viewpoints_version check (version >= 1)
);
create index ix_spot_viewpoints_spot_status on spot_viewpoints (spot_id, status);
create index ix_spot_viewpoints_geog on spot_viewpoints using gist (geog);
create unique index ux_spot_viewpoints_client on spot_viewpoints (created_by, client_id) where client_id is not null;
create index ix_spot_viewpoints_list on spot_viewpoints (spot_id, updated_at desc, id desc);
create index ix_spot_viewpoints_all on spot_viewpoints (status, updated_at desc, id desc);
create index ix_spot_viewpoints_creator on spot_viewpoints (created_by, updated_at desc, id desc);
create index ix_spot_viewpoints_ground_missing on spot_viewpoints (updated_at, id)
  where ground_elevation_m is null and elevation_checked_at is null and status <> 'archived';  -- be#91
create trigger trg_spot_viewpoints_updated_at before update on spot_viewpoints for each row execute function set_updated_at();

create table spot_viewpoint_photos (
  viewpoint_id text not null,
  file_id      text not null,
  position     smallint not null,
  heading_deg  smallint,
  captured_at  timestamptz not null,
  published_at timestamptz,
  constraint pk_spot_viewpoint_photos primary key (viewpoint_id, file_id),
  constraint ux_spot_viewpoint_photos_file unique (file_id),
  constraint fk_spot_viewpoint_photos_viewpoint foreign key (viewpoint_id) references spot_viewpoints(id) on delete cascade deferrable initially deferred,
  constraint fk_spot_viewpoint_photos_file foreign key (file_id) references files(id) on delete restrict deferrable initially deferred,
  constraint ck_spot_viewpoint_photos_position check (position between 0 and 5),
  constraint ck_spot_viewpoint_photos_heading check (heading_deg is null or heading_deg between 0 and 359)
);
```

**`set_updated_at` (1796083200004)**: một lần ghi do máy (job điền độ cao) không được đẩy `updated_at`, vì cột này sắp xếp danh sách của người tạo và hàng chờ duyệt. Lần ghi đó bật `set_config('app.keep_updated_at', 'on', true)` trong giao dịch của nó; mọi nơi khác chạy như cũ:

```sql
create or replace function set_updated_at() returns trigger as $$
begin
  if current_setting('app.keep_updated_at', true) = 'on' then
    new.updated_at = old.updated_at;
  else
    new.updated_at = now();
  end if;
  return new;
end $$ language plpgsql;
```

Ghi chú:

- `heading_deg` và `accuracy_m` được máy chủ làm tròn về độ và mét nguyên trước khi lưu; `elevation_m`, `ground_elevation_m` là mét nguyên do máy chủ tra (máy khách không gửi). Có `floor_code` thì `elevation_m` rỗng (`ck_spot_viewpoints_floor_elevation`).
- `elevation_checked_at` (be#91) đặt mỗi khi nguồn độ cao trả lời cho toạ độ hiện tại, kể cả khi ô không có dữ liệu (độ cao vẫn rỗng, ví dụ điểm trên biển); tra lỗi khi tạo hoặc dời điểm thì về rỗng. Job `viewpoints.sweepElevation` chỉ xếp lại dòng còn rỗng cả độ cao lẫn cột này, nên điểm không có dữ liệu không bị quét mãi. Migration điền cột cho dòng đã có độ cao, giữ nguyên `updated_at`.
- Gỡ khu hoặc tầng mà bản không lưu trữ còn dùng bị `replaceLayout` từ chối (`conflict`); bản đã lưu trữ giữ nguyên mọi cột trừ tham chiếu treo, nhờ `on delete set null (zone_id)` / `(floor_code)` (PostgreSQL 16, dạng danh sách cột để không xoá `spot_id`).
- `spots` xoá bị chặn khi còn điểm đứng chụp (`on delete restrict`); khu, tầng, đường và ảnh đi theo cha (`cascade`). `ux_spot_viewpoint_photos_file` giữ mỗi tệp chỉ ở một điểm.
- Ảnh chỉ có bản công khai `pub/viewpoint_photo/{fileId}.jpg` (và `.t.jpg`) sau khi duyệt: `published_at` đặt khi job `viewpoints.publishPhotos` sao xong; lưu trữ thì job `viewpoints.unpublishPhotos` xoá bản sao và `published_at` về rỗng. Job `viewpoints.reconcilePublic` (be#91, hằng ngày `50 3 * * *`) dọn phần lệch: xoá bản sao quá một giờ của tệp không thuộc điểm đã duyệt nào (job publish chết giữa chừng rồi điểm bị lưu trữ; ảnh của điểm đã duyệt luôn được giữ vì lần publish sau ghi đè), đưa `published_at` về rỗng và xếp lại publish cho ảnh đã ghi nhận mà mất bản sao, xếp lại publish cho điểm đã duyệt còn ảnh sẵn sàng chưa công khai.
- Danh sách xuyên điểm `GET /v1/staff/viewpoints` (`listStaffViewpoints`, `order=newest|oldest`) dùng `ix_spot_viewpoints_all` và `ix_spot_viewpoints_creator`; danh sách theo điểm dùng `ix_spot_viewpoints_list`.

### 2.24 Đối tác dịch vụ đi kèm (be#61)

Mở rộng `photographers.provider_type` thêm `'partner'` (`check (provider_type in ('individual','artist','studio','partner'))`) và bổ sung các bảng / cột sau (khớp migration `1796700000001_booking_partner_core.sql`):

```sql
create table partner_profiles (
  user_id          text not null,
  kind             text not null,
  headline         text not null default '',
  suspended_at     timestamptz,
  suspended_reason text,
  suspended_by     text,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  constraint pk_partner_profiles primary key (user_id),
  constraint fk_partner_profiles_photographer foreign key (user_id)
    references photographers(user_id) on delete cascade deferrable initially deferred,
  constraint ck_partner_profiles_kind check (kind in ('makeup','transport','outfit','other')),
  constraint ck_partner_profiles_headline check (char_length(headline) <= 120),
  constraint ck_partner_profiles_suspended check ((suspended_at is null) = (suspended_reason is null))
);
create index ix_partner_profiles_kind on partner_profiles (kind) where suspended_at is null;

create table partner_links (
  id              text not null,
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
  constraint ck_partner_links_distinct check (photographer_id <> partner_id),
  constraint ck_partner_links_status check (status in ('invited','active','declined','ended')),
  constraint ck_partner_links_ended_by check (ended_by is null or ended_by in ('photographer','partner','staff','system'))
);
create unique index ux_partner_links_open_pair on partner_links (photographer_id, partner_id) where status in ('invited','active');

create table booking_party_shares (
  booking_id   text not null,
  party_id     text not null,
  role         text not null,
  amount_vnd   bigint not null,
  gross_vnd    bigint not null,
  refunded_vnd bigint not null default 0,
  released_vnd bigint not null default 0,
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
  constraint ck_booking_party_shares_role check (role in ('photographer','partner')),
  constraint ck_booking_party_shares_amounts check (
    amount_vnd >= 0 and refunded_vnd >= 0 and released_vnd >= 0
    and released_vnd <= gross_vnd and gross_vnd = amount_vnd + refunded_vnd
  ),
  constraint ck_booking_party_shares_status check (status in ('active','cancelled')),
  constraint ck_booking_party_shares_cancelled_by check (cancelled_by is null or cancelled_by in ('partner','customer','photographer','staff','system'))
);

create table quote_addons (
  quote_id       text not null,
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
```

Mở rộng các bảng hiện có:
- `booking_addons`: thêm `partner_id text`, `partner_name text`, `payment_id text`, `status text not null default 'active'`, `cancelled_at timestamptz`, `cancelled_by text`, `refund_percent smallint` cùng khoá ngoại `(booking_id, partner_id) -> booking_party_shares(booking_id, party_id)`.
- `payments`: thêm `kind text not null default 'initial'` (`'initial' | 'topup'`) và `topup_payload jsonb`.
- `reviews`: thêm `partner_id text`, `subject_key text not null default ''`, đổi PK sang `(booking_id, subject_type, subject_key)` và mở rộng `subject_type in ('photographer','studio','partner')`.
- `disputes`: thêm `partner_id text` và chỉ mục mở `ux_disputes_open_booking on disputes (booking_id, coalesce(partner_id, '')) where status = 'open'`.

## 3. Ánh xạ Firestore → bảng

Quy tắc chung: tên trường `camelCase` ↔ cột `snake_case`; `Timestamp` → `timestamptz`; `GeoPoint` → `lat`+`lng`; mảng → bảng liên kết; tài liệu con (`map`) → cột phẳng có tiền tố; số đếm ghi bởi Functions → cột dẫn xuất.

| Đường dẫn Firestore | Bảng | Ghi chú ánh xạ |
|---------------------|------|----------------|
| `users/{uid}` | `users` | `displayName`→`display_name`, `avatarUrl` + `avatarPath`→`avatar_file_id` (tạo `files`, `avatarPath` là khoá Storage `avatars/{uid}/{ulid}.jpg`); `fcmTokens[]`→`push_tokens`; `accountStatus`→`account_status`; `restoreUntil`→`restore_until` |
| `users/{uid}/private/contact` | `user_contacts` | Số điện thoại khách |
| `account_deletions/{uid}` | `account_deletions` | #205 bản ghi yêu cầu xoá tài khoản; `uid` PK, `restoreUntil`→`restore_until`, `done[]`→`done text[]` |
| `verifications/{uid}` | `verifications` | `steps.*`, `identitySession.*`, `identityAttempts.*`, `rejectReason.*` → cột phẳng có tiền tố; `business.*` → cột `business_*` (cùng bảng); `steps.phone` phản chiếu `user_contacts.phone_verified`; `steps.fee` → `fee_*` (#203; khoản thanh toán là dòng `payments` có `subject_type = 'verification_fee'`) |
| `users/{uid}/private/identity` | `identities` | Chỉ server đọc/ghi; `idNumberEnc` → `id_number_enc`, `idLast4` → `id_last4` (nullable, #343) |
| `identity_hashes/{idHash}` | `identity_hashes` | Id tài liệu = `id_hash`; `uid` → `user_id` |
| `verificationAudit/{id}` | `verification_audit` | `actorId` → `actor_id`, `otherUid` → `other_user_id` |
| `fake_identities/{uid}` | (không có bảng) | Chỉ emulator/dev, kết quả giả của `FakeIdentityVerifier` |
| `photographers/{uid}` | `photographers` + `photographer_contact_channels` | `stats.*`→cột dẫn xuất; `serviceArea.*`→`service_*`; `skills.completeness`→`skills_completeness`; `skills.completenessNext`→`skills_completeness_next`; `skills.completenessNextAfter`→`skills_completeness_next_after`; `skills.evidenceRemovedAt`→`skills_evidence_removed_at`; `hiddenFromDiscovery`→`hidden_from_discovery`; `deletionPending`→`deletion_pending` |
| `photographers/{uid}/private/contact` | `photographer_contact_numbers` | |
| `photographers/{uid}.skills.specialties[]` | `photographer_specialties`, `photographer_specialty_evidence` | `evidencePostIds[]` → bảng bằng chứng |
| `photographers/{uid}.skills.{styles,extras,languages,audiences}[]` | `photographer_skill_tags` | `grp` = nhóm |
| `photographers/{uid}/services/{id}` | `services` | `deliverables.*`→`photo_count`, `edited_count`, `delivery_days` |
| `photographers/{uid}/addons/{id}` | `service_addons` + `service_addon_services` | `providerId` lấy từ đường dẫn; `serviceIds[]`→`service_addon_services`; `price`→`price_vnd`; khoá `photographers/{uid}/private/addons` (`activeCount`) chỉ là khoá giao dịch của Firestore, bảng dùng `select … for update` trên nhà cung cấp |
| `photographers/{uid}/price_rules/{id}` | `price_rules` + `price_rule_exceptions` | be#54; `providerId` lấy từ đường dẫn; `exceptions` → `price_rule_exceptions` (giá null = bỏ ngày); `from`/`to` → `from_value`/`to_value` (text), `start`/`until` → `start_day`/`until_day`; `ends_on` do máy chủ tính cho job hết hạn |
| `availability/{uid}/days/{yyyy-mm-dd}` | `availability_days` | Id tài liệu = cột `day` |
| `posts/{id}` | `posts` + `post_images` + `post_hashtags` | `imageUrls[]`→`post_images`/`files`; hashtag trích từ `caption`; `specialty`→`specialty_id`, `spotId`→`spot_id` (#52) |
| `awards/{id}` (duyệt) | `award_audit` | #52: mỗi lần `reviewAward` một dòng; bằng chứng là file id (`award_proof_files`, R9) |
| `likes/{uid}_{postId}`, `saves/…`, `follows/{uid}_{photographerId}` | `likes`, `saves`, `follows` | Khoá ghép thay id ghép chuỗi |
| (không có tài liệu Firestore) | `saved_spots` | be#63: lưu điểm chụp chỉ có trên API; khoá ghép `(user_id, spot_id)`, `created_at` là lúc lưu (`savedAt` trên API) |
| (không có tài liệu Firestore) | `spot_notice_marks` | be#63: chỉ server, job thông báo điểm vào mùa và thợ nhận chụp cuối tuần ghi |
| `awards/{id}`, `awardProofs/{id}` | `awards`, `award_proofs` + `award_proof_files` | `proof.files[]`→`award_proof_files` |
| `albums/{id}`; `posts/{id}.albumId/albumPosition` | `albums`; `posts.album_id`, `album_position` | `cover.{postId,position}`→`cover_post_id`, `cover_position` |
| `jobs/{id}`, `jobs/{id}/quotes/{photographerId}`, `jobs/{id}/invites/{photographerId}`, `jobs/{id}/matches/{photographerId}` | `jobs` + `job_references`, `quotes`, `job_invites`, `job_matches`, `job_views` | `schedule.*`, `area.*`, `budget.*`, `wants.*`, `checkout.*`, `customer.*` → cột phẳng; `references[]` → `job_references.file_id`; `recentQuoters`, `awardedTo` dẫn xuất bằng truy vấn; id báo giá Firestore là uid, bảng dùng `id` ULID riêng + `unique (job_id, photographer_id)` (`jobs.awarded_quote_id`/`checkout_quote_id` giữ ULID, `bookings.quote_id` giữ uid); `photographer`, `album` của báo giá → `photographer_snapshot`, `album_snapshot` jsonb; `job_matches` lưu danh sách match tự động (tối đa 30 thợ) |
| `bookings/{id}/milestones/{kind}` | `booking_milestones` (view trên `payment_milestones`) | be#53 (§2.4) |
| `bookings/{id}/deliveries/{round}` | `booking_deliveries` + `booking_delivery_samples` | be#55. `samples[]` → `booking_delivery_samples` (một dòng mỗi mẫu, `position`); `path`/`thumbPath` bỏ, thay bằng `file_id` (URL ký suy từ `files` khi đọc); `decision.{kind,note,at,auto,extra}` → `decision`, `decision_note`, `decided_at`, `decision_auto`, `decision_extra`; `decision.photoNotes[]` → `decision_photo_notes jsonb`; `linkHost` → `link_host` |
| `bookings/{id}/private/delivery` | `booking_delivery_links` | be#55. `link`, `round`, `unlockedAt` → `link`, `round`, `unlocked_at`; khoá chính `booking_id` |
| `bookings/{id}/deliverySamples/{fileId}` | `booking_delivery_staged` | be#55. Mẫu của thợ chờ nộp: `(booking_id, file_id)`, `uploader_id`; trạng thái `processing`/`ready`/`failed` suy từ `files.status` |
| `bookings/{id}` + `bookings/{id}/private/contact` | `bookings` + `booking_events` + `booking_contacts` | `service.*`→`service_*`; `deposit.*`→`deposit_*`; `cancel.*`→`cancelled_*`; `timeline[]`→`booking_events`; `bookings/{id}/private/contact`→`booking_contacts` |
| `payments/{id}` | `payments`, `refunds`, `ledger_entries` | `raw`→`jsonb`; thêm cột escrow; bút toán sinh từ lịch sử; `deposit_received` cũ đổi thành `payment_received`; (đề xuất) tài khoản nền tảng của Firestore (`platform_escrow`, `platform_revenue` ở `accountOwnerId`) thành `account_owner_id` null, phân biệt bằng `type` (`fee_charged` là doanh thu) |
| `refunds/{id}` | `refunds` | #342: `transferRecordId` → `transfer_record_id`, `manualBy`/`manualPaidAt`/`manualNote` → `manual_by`/`manual_paid_at`/`manual_note`; `paymentId` `''` → cột `payment_id` giữ `''` (khoản hoàn chuyển khoản chưa khớp); `destination.*` → `destination_*`; `candidate.*` → `candidate_*` (#141); `accountLookups.{day,count}` → `account_lookups_day`, `account_lookups_count` (#141); `confirmBy` → `confirm_by` |
| `users/{uid}/payments/{paymentId}` | truy vấn (be#53: `GET /v1/me/payments`; view `payer_payment_rows` đã bỏ) | #141. Hình chiếu S22.01 do `onPaymentWritten`, `onRefundWritten` và `onBookingWrite` ghi; không nhập (dựng lại từ `payments`/`refunds`); `refunds[]` → các dòng `refunds` của khoản; phần tiêu đề join từ chủ thể |
| `users/{uid}/private/paymentTotals` | (không có bảng) | #141. `{held, refunding}` = tổng trên các dòng còn mở của người trả; be#53: truy vấn `GET /v1/me/payments/totals` |
| `bookings/{id}.refundAccountNeeded` | (không có cột) | #141. Bản sao cho app (thẻ S05.02): có lệnh hoàn `awaiting_account` của một khoản của booking (`refunds` join `payments` theo `subject_id`) |
| `payment_notifications/{provider}_{txnId}` | `payment_notifications` | Giữ nguyên id; `raw` là chuỗi gốc của webhook; #342: `payer.{bankName,accountLast4,name}` → `payer_*`, `review.{status,resolution,refundId,decidedBy,decidedAt,note}` → `review_*` (`review.paymentId` dùng cột `payment_id`); bản ghi cũ để null |
| `studio_members/{studioId}_{memberId}_{createdAtMs}` | `studio_members` | Id ghép không thành cột: khoá `(studio_id, member_id, created_at)`; `createdAt` là phần mili giây của id |
| `studio_quota/{uid}` | `studio_quotas` | `dayKey`→`day`; `studioActions`, `memberActions`→`studio_actions`, `member_actions` |
| `studio_day_load/{id}` | `studio_day_load_bookings` | Chỉ server; id = studio + ngày; `unassignedIds[]`/`assignedIds[]`→ một dòng mỗi booking, `assigned` phân biệt hai mảng |
| `bookings/{id}.assignments[]` | `booking_assignments` | `seq` = vị trí trong mảng; `changeRequest`, `studioFault`, `assignmentReturned`→`jsonb` |
| `recruitPosts/{postId}` | `recruit_posts` + `recruit_post_specialties` + `recruit_post_areas` | `studio.*`→`studio_*`; `feeHint.{type,amount}`→`fee_type`, `fee_amount`; `specialties[]`/`areas[]`→bảng con (giữ thứ tự ở `position`); `matchKeys[]`, `filterKeys[]` không thành cột (khoá truy vấn của Firestore, dựng lại từ hai bảng con) |
| `recruitApplications/{postId}_{uid}` | `recruit_applications` + `recruit_application_samples` | Id ghép thành khoá `(post_id, applicant_id)`; `applicant.*`→`applicant_*`; `samplePostIds[]`→`recruit_application_samples` |
| `studio_collaborations/{studioId}_{uid}` + `history/{ulid}` | `studio_collaborations` | Mỗi bản trong `history` → một dòng (theo `createdAt`, `seq` tăng dần); tài liệu chính → dòng có `seq` lớn nhất; `studio.*`, `collaborator.*`→cột phẳng; `applicationId` (`{postId}_{uid}`) → `application_post_id` |
| `collab_jobs/{bookingId}_{uid}` | `collab_jobs` | Id ghép thành khoá `(booking_id, collaborator_id)`; `shoot.*`→`shoot_day`, `shoot_start`, `shoot_end`, `service_name`, `place_name`; `pay.*`→`pay_*` (`pay.amount` = `agreed_fee`, không thành cột riêng); `pay.paidOn` (`yyyy-MM-dd`) → `pay_paid_on date` |
| `photographers/{uid}/private/recruit` | `recruit_counters` | `{day, count}` của `postActions`, `collabActions`, `applyActions`, `notices` → cặp `*_day`, `*`; `notices.postIds`→`notice_post_ids`; `unpaidFlags[]`→`timestamptz[]` |
| `photographers/{uid}.recruitMatchKeys[]` | `photographer_recruit_match_keys` | Mỗi khoá `a=<area>\|s=<specialty>` một dòng |
| `spot_paths.profile` (be#77) | `spot_paths.line` + dữ liệu độ cao | Lưu sẵn khi lưu đường (60 mẫu, tính lại mỗi lần `PUT …/layout`); job `viewpoints.fillElevation` điền khi thiếu (tra lỗi), job `viewpoints.sweepElevation` hằng giờ xếp lại hàng hết lượt thử; `spot_viewpoints.elevation_m`, `ground_elevation_m` cùng cách |
| `organizers/{uid}.managedSpotIds[]` | (dẫn xuất từ `spots.managed_by`) | S30; ghi cùng giao dịch duyệt `spot_claims`; bảng không lưu cột riêng |
| `staff_flags/{id}` | `staff_flags` | Chỉ server; `jobIds[]` (`{bookingId}_{uid}`) → `job_ids` |
| `staff_members/{uid}` | `staff_members` | Chỉ server (#162); `uid`→`user_id` |
| `staff_approvals/{id}` + `staff_approval_locks/{entityType}:{entityId}` | `staff_approvals` | Chỉ server; `claimedBy`/`claimedAt`→`claimed_by`/`claimed_at` (#163); `params`→`jsonb`; tài liệu khoá không thành bảng, chỉ mục duy nhất từng phần `ux_staff_approvals_pending` thay nó |
| `platform_config/money` | `app_config` (key `money`) | Chỉ server (#163); `twoPersonThreshold` mặc định 10.000.000₫ khi thiếu tài liệu |
| `promo_campaigns/{id}` | `promo_campaigns` | Chỉ server (be#45); `stats` {eligible, sent, skippedRecent, skippedOptOut} thành bốn cột `eligible`, `sent`, `skipped_recent`, `skipped_opt_out`; thêm `next_cursor` cho lô 500 |
| `users/{uid}/private/promo_quota` | `promo_quota` | Chỉ server (be#45); `lastPromoAt` → `last_promo_at` |
| — | `promo_deliveries` | Mới (be#45): một dòng mỗi (chiến dịch, người nhận), chặn gửi trùng |
| `config_history/{id}` | `config_history` | Chỉ server (be#45); thêm `reason` |
| `audit_log/{ulid}` | `audit_log` | Chỉ server; thêm `actorRole`→`actor_role`, `reason` (#162); `actorId` có thể là `system` hoặc `cli:<user>` |
| `bookings/{id}.assigneeKind`, `.assigneeAccepted`; `assignments[].offerExpiresAt/acceptedAt/declinedAt` | `bookings.assignee_kind`, `assignee_accepted`; cột cùng tên của `booking_assignments` | Booking không có `assigneeAccepted` đọc là `true` (thành viên S26) |
| `chats/collab_{studioId}_{uid}` | `chats` (kind `collab`), `chat_members` | Studio ở `customer_id`, CTV ở `photographer_id`; `readOnlyAt`→cột |
| `reviews/{reviewId}` (`reviewId = reviewDocId(bookingId, subjectType)`: `bookingId` hoặc `{bookingId}_studio`) | `reviews` | Khoá `(booking_id, subject_type)`; `reviewId` không thành cột. be#55: `viaStudioId`, `viaStudioName`, `assigneeId`, `assigneeName` → `via_studio_id`, `via_studio_name`, `assignee_id`, `assignee_name`; `reasons[]` → `reasons text[]`; đánh giá bị gỡ có `deleted_at` (bị bỏ khỏi mọi truy vấn đọc) |
| `chats/{id}` + `chats/{id}/messages/{id}` | `chats`, `chat_members`, `messages`, `chat_pins` | `members[]`→`chat_members`; `unread{}`→`chat_members.unread_count`; `lastMessage`→cột; `chats.bookingStatus`→không có cột, suy ra từ `bookings.status` qua `chats.booking_id` (join; trường Firestore chỉ là read model cho danh sách S07.02) |
| `support_threads/{id}` + `support_threads/{id}/messages/{id}` | `support_threads`, `support_thread_participants`, `support_messages` | `participants[]`→`support_thread_participants`; `lastMessageAt`, `lastMessagePreview`, `lastSenderRole`→jsonb cột `last_message`; `rate{}` (hạn mức gửi) không thành cột (tính lại từ `support_messages`); tin hệ thống `senderId` null; `opening` chỉ có khi true → `opening = true` |
| `disputes/{id}` | `disputes` + `dispute_evidence` | #142. `subjectId` → `booking_id` hoặc `registration_id` theo `subjectType`; `providerId = 'platform'` → `provider_id` null; `parties[]` không thành bảng (= `customer_id` + `provider_id`); `snapshot.*` → `snapshot_*`; `outcome.*` → `outcome_*`, `decided_by`, `decided_at`, `refund_id`; `evidencePaths[]` → `dispute_evidence` (tạo `files`, giữ thứ tự ở `position`) |
| `payments/{id}.dispute` | `payments.dispute_reason`, `disputed_at`, `dispute_id`, `dispute_milestone`, `dispute_prev_escrow_status` | #142. `openedAt` → `disputed_at`; bản ghi trước S18 chỉ có `reason`, `openedAt`; `milestone: null` → `dispute_milestone` null |
| `bookings/{id}.disputeId`, `events/{e}/registrations/{r}.disputeId` | `bookings.dispute_id`, `event_registrations.dispute_id` (be#55: có khoá `fk_bookings_dispute`, `fk_event_registrations_dispute`) | #142. Bản sao cho app (banner S05.02, ẩn nút "Báo vấn đề"): khiếu nại mới nhất của chủ thể, lấy bằng `disputes` theo `booking_id` / `registration_id` sắp `created_at desc` |
| Storage `disputeEvidence/{uid}/{disputeId}/{fileId}` | `files` (qua `dispute_evidence`) | #142. Mục đích `document` (JPEG ≤ 3 MiB), giữ sau khi có kết quả (xoá theo tài khoản, hoặc job sau) |
| `users/{uid}/notifications/{id}` | `notifications` | `actors[]`→`actors jsonb`; `users/{uid}/private/inbox.unreadCount` không có cột (đếm `read_at is null`) |
| `users/{uid}/private/notification_prefs` | `notification_prefs` | `quietHours.*`→`quiet_*`, `reminders.*`→`reminder_*` |
| `events/{id}` | `events` | `location.*`→cột phẳng; `host.*`, `createdBy*` |
| `events/{id}/registrations/{id}` | `event_registrations` | `phone` 🔒 |
| `events/{id}/timeline/{postId}` | `event_posts` | Liên kết timeline (be#56: thêm ảnh chụp tác giả và ảnh đầu `author_id`, `author_name`, `is_host`, `image_file_id`, `image_w`, `image_h`, `image_count`); tên `timeline`, không phải `posts`, để không trùng id bộ sưu tập `posts` (và index của nó); `status` visible/pending/hidden, `source` hashtag/explicit; `events.postCount` chỉ đếm hàng `visible`. Nhóm chat sự kiện `chats/event_{id}` (+ `members`, `messages`, `pins/{messageId}`) → `chats` kind `event_group`, `chat_members`, `messages`, `chat_pins` |
| `badges/{id}`, `users/{uid}/badges/{id}`, `users/{uid}/private/badgeProgress` | `badge_definitions`, `user_badges`, `badge_progress` | |
| `taxonomy/skills/items/{id}`, `taxonomy/areas/…` | `taxonomy_items` | |
| `payoutAccounts/{uid}` + `accounts/{id}`, `payouts/{id}` | `payout_accounts`, `payouts`, `payout_items` | Số tài khoản mã hoá; `payoutAccounts/{uid}` là bản che (`account_last4`, `name_status`, `active_from`), không có bảng riêng. `payouts` cũ đọc phí 0, thuế 0, `amount_net = amount`; `payout_accounts` cũ đọc `name_status = 'matched'`, `active_from = created_at` |
| `otp_challenges/{uid}_payout_account`, `payout_lookups/{uid}` | `otp_challenges`, `payout_lookups` | Chỉ máy chủ; id Firestore ghép `uid` và `purpose` thành khoá `(user_id, purpose)` |
| `earnings/{uid}` + `items` | (không có bảng) | Truy vấn: `earningsOf` trên `payments`/`refunds`/`payouts` (be#53: `GET /v1/me/earnings`, `/items`) |
| `recommendation_logs/{id}` | `recommendation_logs` | be#62: thêm `subject_type`, `spot_id`, `photographer_id` nullable và signal `book_start` cho tín hiệu của điểm; `user_key` là băm có muối (SIGNAL_SALT, biến môi trường), không phải uid |
| (không có tài liệu Firestore) | `spot_candidates` | be#62: đề xuất điểm từ bài viết, chỉ server và nhân viên |
| `contact_access_log/{id}` | `contact_access_log` | Ghi bởi `getContactLink` (Admin SDK), id ULID; client không đọc/ghi; không chứa số điện thoại |
| `spots/{id}` | `spots` (+ `spot_access_fees`) | Điểm chụp; S30: `managedBy` → `managed_by`, `access.{type,note,source,updatedAt}` → `access_*`, `access.fees[]` → `spot_access_fees` (thứ tự → `position`), `openHours.{start,end}` → `open_time`, `close_time` |
| `spots/{id}/residents/{providerId}` | `spot_residents` | S30 thợ tại điểm; khoá `(spot_id, provider_id)` lấy từ đường dẫn |
| `organizers/{uid}` | `organizers` | S30; `managedSpotIds[]` không thành cột (dẫn xuất từ `spots.managed_by`) |
| `organizers/{uid}/gate_staff/{staffUid}` | `organizer_gate_staff` | S30; `scansToday.{day,count}` → `scans_day`, `scans_count`; `staffUid`, `organizerId` trong tài liệu chỉ để truy vấn collection group (đã có ở khoá) |
| `events/{id}` (`type = entry`) | `events` + `event_ticket_types` | S30 vé vào cửa; `openHours.{start,end}` → `open_time`, `close_time`; `ticketTypes[]` → `event_ticket_types` (thứ tự → `position`); `closedWeekdays[]`, `closedDays[]` → mảng |
| `entry_days/{eventId}_{day}` | `entry_days` | S30; khoá `(event_id, day)` tách từ id |
| `events/{id}/registrations/{id}` (vé vào cửa) | `event_registrations` + `event_registration_items` | S30; `visitDay`, `bookingId`, `gateCheckedInAt`, `ticketCodeLast4` → cột; `items[]` → `event_registration_items` |
| `events/{e}/registrations/{r}/private/contact`, `scan_attempts/{uid}` | `event_registration_contacts`, `scan_attempts` | be#54; liên hệ riêng chỉ chủ và dịch vụ đọc (xoá khi huỷ hoặc hoàn); `scan_attempts` là ngân sách quét lỗi của một người trong giờ hiện tại, một hàng mỗi người |
| `payments/{id}` (khoản nhóm, dòng) | `payments` | S30; `groupId` → `group_id`; `subjectType = payment_group`, `status = awaiting_group` |
| `payment_groups/{id}` | (không có bảng) | S30; read model của người trả, dẫn xuất từ `payments` của khoản nhóm và các dòng (`group_id`) |
| `bookings/{id}.entry`, `groupId` | `bookings` | S30; `entry.{eventId,visitDay,items,providerTicket,amount,registrationId}` → `entry_*`, `entry.waived.{provider,guests}` → `entry_waived_*`; `groupId` → `group_id` |
| `passes/{code8}` | `passes` + `pass_registrations` | S30; id → `code`; `registrationIds[]` → `pass_registrations`; chỉ máy chủ |
| `bookings/{id}/private/pass`, `events/{e}/registrations/{r}/private/pass` | (không có bảng) | S30; bản sao `{code}` cho khách, dẫn xuất từ `passes.booking_id` / `pass_registrations` |
| `bookings/{id}` (S30 mã và câu hỏi) | `bookings` | `passCode4` → `pass_code4`, `checkedInAt` → `checked_in_at`, `shootQuestionAt`/`Until` → `shoot_question_*`, `shootDeniedAt` → `shoot_denied_at`, `entry.waivedGuests` → `entry_waived_guest_count` (`entry.waived.guests` vẫn là `entry_waived_guests`) |
| `spot_claims/{id}` | `spot_claims` | S30; `proposal.{name,address}` → `proposal_*`; `proofFileIds[]` → `proof_file_ids text[]` (1–3 id `files`, purpose `claim_proof`; không còn đường dẫn Storage, be#54) |
| `spot_rankings/{key}` | (không có bảng) | Bảng xếp hạng dẫn xuất từ `spots`: API tính khi có yêu cầu (`rankSpots`, #52 R7); job đêm chỉ cập nhật `spots.stats`, `hot_score` |
| `spot_directory/{key}` | (không có bảng) | Danh mục điểm chụp hoạt động, ghi định kỳ bởi job `rankSpots` |
| `spot_schedules/{id}` | `spot_schedules` + `spot_schedule_days` | `days[]` → `spot_schedule_days` |
| `spot_slot_offers/{id}` | `spot_slot_offers` | Gói chia suất tại điểm |
| `spot_days/{id}` | `spot_day_intervals` | Hình chiếu công khai của các khoảng giờ đã kín trong ngày; doc id `{scheduleId}_{day}`, không lưu `booking_id` |
| `instant_config/current` | `app_config` (khoá `instant`) | Cả tài liệu cấu hình là một dòng `app_config` (be#57 Task 10 nạp); không còn `dispatch.cities`, `dispatch.instant_packages`: `cities[]`, `packages[]`, `areas[]`, `platformFeeBp`, `instantArrivedCancelPhotographerPercent`, `enabled` nằm trong `value` jsonb, `priceListVersion` ở cùng đó |
| `instant_requests/{id}` | `dispatch.instant_requests` | Mọi trường vô hướng thành cột phẳng: `meetPoint.{lat,lng,name}` → `meet_lat`, `meet_lng`, `meet_name` (+ `geog` sinh), `packageCode` → `package_code`, tiền (`payMethod`, `provider`, `paymentId`, `paidAt`, `paymentDeadlineAt`, `refundId`, `refundStatus`) và `chatId` là cột; `candidates[]`, `offers[]`, `photographer` → jsonb; `pendingInviteIds` → `text[]`; `excludedIds` → `instant_request_dispatch`; `active`, `nextDeadlineAt`, `lastActivityAt`, `committedAt`, `searchDeadlineAt` → cột phục vụ quét hẹn giờ |
| `instant_requests/{id}/private/dispatch` | `dispatch.instant_request_dispatch` | 🔒 `excludedIds[]` → `excluded_ids text[]` |
| `instant_requests/{id}/private/contact` | `dispatch.instant_request_contacts` | 🔒 Bản sao liên hệ khách cho thợ đã nhận (như `booking_contacts`); `phone` → `phone_e164`, `redactedAt` → `redacted_at` |
| `instant_customers/{uid}` | (không có bảng) | 🔒 Khoá "một yêu cầu đang chạy mỗi khách" của Firestore; bảng dùng chỉ mục duy nhất một phần `ux_instant_requests_customer_active (customer_id) where active` |
| `instant_offers/{uid}/offers/{offerId}` | `dispatch.instant_offers` | `photographerId` lấy từ đường dẫn, khoá `(photographer_id, id)`; ảnh chụp gói, khu, khoảng cách, ETA, thu nhập, `note`, `invitedCount` là cột (offer không đọc lại yêu cầu) |
| `instant_presence/{uid}` | `dispatch.instant_presence` | 🔒 Một dòng mỗi thợ: `priceListVersion`, `helpReady`, `borderOnly` (be#175), `cityId`, `lat/lng` (+ `geog` sinh), `geohash5/4`, `heartbeatAt`, `activeRequestId`, `online` là cột; `pendingOffers`, `profile` jsonb; `reliability.*` → `rel_*` |
| `instant_tracks/{requestId}` | `dispatch.instant_tracks` | Chỉ tồn tại khi đang đến, chỉ điểm cuối; xoá khi hết đường đi, không lưu lịch sử |
| `config/{key}` | `app_config` | |
| (mới, be#66) danh mục khu vực | `areas`, `area_aliases`, `hot_places`, `user_recent_places` | Không có đường dẫn Firestore: nội dung danh mục do migration và seed `content` tạo; `serviceArea.areaCode` (và `studio.areaCode`) ↔ `photographers.service_area_code` (`studio_area_code`, `studio_addresses.area_code`); `needsAreaConfirmation` ↔ `needs_area_confirmation` |
| `blocks/{blockerId}_{blockedId}` | `blocks` | Id ghép `blockerId_blockedId`; `source`, `createdAt` |
| `users/{uid}/private/blocks` | (dẫn xuất từ `blocks`) | Chỉ mục hai chiều do server duy trì; không có bảng riêng (được tạo bởi query/trigger trên `blocks`) |
| `reports/{id}` | `reports` | Id báo cáo; client không đọc/ghi; staff quản lý |
| `users/{uid}/private/report_quota` | `report_quotas` | Hạn ngạch 20 báo cáo/ngày/tài khoản |
| Custom claims (`role`, `staffRole`) | `users.role` (claim `role`); `staff_members` (claim `staffRole` dropped; `staff_members` only, #48) | Bảng là nguồn sự thật; claim `staffRole` đã bỏ theo #48 |

**Ngoại lệ đặt tên** (không tự động): `fcmTokens`→bảng `push_tokens`; `imageUrls`→`post_images`; `members`→`chat_members`; `timeline`→`booking_events`; `unread`→`chat_members.unread_count`.

## 4. Dẫn xuất và đếm

| Giá trị | Nguồn sự thật | Cách giữ |
|---------|---------------|----------|
| `posts.like_count`, `save_count` | `likes`, `saves` | Use case/trigger cập nhật (`onLikeWrite`, `onSaveWrite`); có job đối soát |
| `photographers.tomato_count`, `brick_count`, `signed_sum`, `tomato_pct`, `score`, `review_count`, `completed_count` | `reviews`, `bookings` | `onReviewWrite`, `onBookingWrite` (#130, #132); be#55: use case gửi đánh giá cộng vào chỉ số trong cùng giao dịch, job `reconcileReviewStats` đếm lại |
| `photographers.punctual_mentions` (be#55, `int not null default 0`) | `reviews` (đánh giá nhắc đúng giờ) | job `reconcileReviewStats` đếm lại; chỉ số huy hiệu `punctualMentions` |
| `photographers.starting_price` | `min(services.price) where active` | `onServiceWrite` (#132) |
| `photographers.next_free_date` | `availability_days`, `bookings` | Hướng sự kiện (`onAvailabilityWrite`) + rollover hằng ngày 00:10 (#132) |
| `explore_specialty_stats` (view) | `services` active | View `(specialty, service_count, cover_url)` phản chiếu `catalog/explore` (#132) |
| `photographers.skills_completeness` | kỹ năng đã khai | `onPhotographerWrite` |
| `events.registered_count`, `held_count` | `event_registrations` | `register_event` trong giao dịch; đối soát khi `release_expired_holds` |
| `chats.last_message_*`, `chat_members.unread_count` | `messages` | Trigger tin mới |
| Số dư treo/chờ chi trả | `ledger_entries` | Truy vấn tổng; không lưu cột số dư riêng |
| `fee_rewards.status` (be#162) | `payments` của phần thưởng | Một điểm đồng bộ: mỗi lần ghi khoản (`writePayment`) áp `rewardStateAfter` của domain (`reserved` → `used` khi trả, về `available`/`revoked` khi hết hạn hoặc hoàn toàn bộ); chỉ đặt chỗ, trao và thu hồi ghi trạng thái riêng |
| `bookings.discount_vnd`, `dispatch.instant_requests.discount_vnd` (be#162) | `payments.discount_amount` | Ghi cùng giao dịch tạo khoản (đặt chỗ phần thưởng có khoá hàng); bản nháp chỉ xem trước, không giữ |
| Lịch sử thanh toán của khách và tổng "Đang giữ / Đang hoàn" (S22.01, #141) | `payments`, `refunds` | Truy vấn với `payerRowOf`/`payerTotals` của domain (be#53); Firestore giữ hình chiếu do trigger ghi |
| `recruit_posts.application_count`, `recruit_counters.*_count` | `recruit_applications`, `recruit_posts`, `studio_collaborations` | Use case S27 cập nhật trong cùng giao dịch với đổi trạng thái (kể cả job); đếm lại được bằng truy vấn |
| `organizers.managedSpotIds` (Firestore) | `spots.managed_by` | Ghi cùng giao dịch duyệt `spot_claims` (S30); bảng không lưu cột riêng |
| `entry_days.sold`, `held`, `checked_in` | `event_registrations` (`visit_day`, `status`) | S30; ghi trong cùng giao dịch với vé (giữ, trả, hết hạn, hoàn, soát); đối soát được bằng tổng `quantity` theo ngày |
| `photographer_recruit_match_keys` | `photographers.service_*`, `photographer_specialties`, `users.role` | `onPhotographerWrite`, `onUserWrite` (đổi vai trò); studio và tài khoản ở vai khách không có dòng |

## 5. Thứ tự xuất/nhập (phụ thuộc khoá ngoại)

`files` (không `owner_user_id`) → `users` → cập nhật `files.owner_user_id` → `taxonomy_items` → `organizers` → `organizer_gate_staff` → `spots` (+`spot_access_fees`) → `spot_claims` → `spot_zones`, `spot_floors`, `spot_paths` → `spot_viewpoints` → `spot_viewpoint_photos` (sau `files`) → `photographers` và bảng con → `spot_residents` → `services` → `spot_schedules` → `spot_schedule_days` → `spot_slot_offers` → `badge_definitions` → `posts`(+`post_images`, `post_hashtags`) → `recruit_posts`(+`recruit_post_specialties`, `recruit_post_areas`) → `recruit_applications`(+`recruit_application_samples`) → `studio_members`, `studio_collaborations`, `bookings`(+con, `booking_assignments`) → `collab_jobs` → `spot_day_intervals` → `chats` → cập nhật `bookings.chat_id` → `payments`, `refunds`, `payment_notifications`, `payout_accounts`, `payouts`, `payout_items`, `ledger_entries` → `reviews` → `studio_quotas`, `studio_day_load_bookings`, `recruit_counters`, `photographer_recruit_match_keys`, `staff_flags` → `events` (+`event_ticket_types`, `entry_days`) → `event_registrations` (+`event_registration_items`), `event_posts` → `support_threads` (chưa `dispute_id`), `support_thread_participants` → `disputes`, `dispute_evidence` → cập nhật `payments.dispute_id`, `support_threads.dispute_id` → `support_messages` → `availability_days` → `messages`, `chat_members`, `chat_pins` → `likes/saves/follows`, `saved_spots` (be#63, sau `spots`) → `notifications`, `user_badges`, `badge_progress` → `recommendation_logs`, `spot_candidates`, `audit_log`, `staff_members`, `staff_approvals`, `config_history` → `promo_campaigns` → `promo_quota`, `promo_deliveries` (be#45, sau `users`).

Công cụ `tools/export` xuất mỗi bảng thành NDJSON `<bảng>.ndjson` (một đối tượng/dòng, khoá `snake_case`, thời điểm ISO‑8601 UTC, tiền số nguyên) kèm `manifest.json` (số dòng, SHA‑256 từng tệp, phiên bản lược đồ). Nhập kiểm tra khoá ngoại theo thứ tự trên và so khớp số dòng/checksum.

## 6. Dữ liệu mồi (seed)

`taxonomy_items`: thể loại (portrait, wedding, couple, family, graduation, event, product, travel, fashion, food, real_estate, newborn, street, commercial), phong cách (natural_light, film, minimal, editorial, documentary), kỹ năng thêm (retouch, posing, video, drone, studio, kids, pets, low_light, outdoor), ngôn ngữ (vi, en, zh, ko, ja), đối tượng (couple, family_kids, business, foreigner, shy_subjects), khu vực (tỉnh/thành, quận/huyện). `badge_definitions` khởi đầu theo spec chính 3d.2. `app_config`: trọng số `rules-v1`, `dispute_window_hours = 24`, hạn giữ chỗ 10 phút, số tin hỏi trước 3, ngày đóng chat 14.
