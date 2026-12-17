# Điểm đứng chụp trên bản đồ, thu thập trong app và MCP chung

Ngày: 2026-12-01 · Trạng thái: chủ dự án duyệt hướng qua POC (2026-12-01); sửa cùng ngày: thu thập là công cụ nội bộ trong app, vai trò `creator`, chỉ `admin` duyệt; chờ duyệt tài liệu · Mock: `docs/design/ui-mock.html` S29.02-viewpoints, S29.07–S29.11 · POC: `Booking-app/poc/viewpoint-map/index.html` (ngoài repo) · Dựa trên:
- `2026-10-08-trending-spots-design.md` (S29);
- `2026-10-12-spot-organizer-entry-tickets-design.md` (S30, chủ quản lý điểm);
- `2026-11-20-phase2-backend-api-design.md` (API Node.js + PostgreSQL, mục 6);
- `2026-12-01-cloudflare-edge-r2-design.md` (ảnh công khai trên R2, ảnh gốc ở trong nước);
- be#52 Task 7 (bảng `spots` trên PostGIS, API staff của điểm chụp).

## 1. Vì sao

Khách chọn một điểm chụp (S29) nhưng không biết **đứng ở đâu** để có tấm ảnh như trong portfolio. Có ba trường hợp hay gặp:
- **Núi, đồi:** một điểm có nhiều chỗ đứng ở **độ cao** khác nhau (đỉnh, lưng chừng, chân đồi).
- **Khu vui chơi:** nhiều **khu**, mỗi khu một vài chỗ đứng, có giờ đẹp và điều kiện vào riêng.
- **Trung tâm thương mại:** chỗ đứng gắn với **tầng**.

Chủ dự án (2026-12-01):
- Nhân sự của team đi thực địa, chụp ảnh và mô tả chỗ đứng.
- Sửa cùng ngày: phần thu thập là **tính năng nội bộ ngay trong app**, chỉ cho tài khoản vai trò `creator` hoặc `admin`; chỉ `admin` duyệt. Không làm web tool riêng.
- Phần thu thập, hệ thống chính và agent AI phải dùng **cùng một nguồn**: một hợp đồng API và một MCP đồng nhất.
- Hiển thị phải là **bản đồ thật**. Cách hiển thị đã duyệt qua POC: địa hình 3D, ghim ghi độ cao, vùng khu, chọn tầng, mặt cắt độ cao.

## 2. Mục tiêu, không làm, phản mục tiêu

**Mục tiêu**
1. Mỗi điểm chụp có nhiều **điểm đứng chụp** (viewpoint). Mỗi điểm đứng có:
   - toạ độ, ảnh minh hoạ, mô tả, giờ đẹp;
   - **độ cao** (tra từ dữ liệu độ cao DEM), **khu** hoặc **tầng**.
2. Nhân sự thu thập tại chỗ bằng điện thoại, **kể cả khi mất sóng** (trên núi): bản ghi được lưu trên máy và gửi khi có mạng.
3. Bản thu thập là **bản nháp**. `admin` duyệt xong mới hiện cho khách.
4. **Một nguồn:** OpenAPI của booking-be là hợp đồng duy nhất. MCP server gọi đúng các operation đó, không có logic riêng. Một test bắt buộc hai bên luôn khớp nhau.
5. Khách xem điểm đứng trên bản đồ thật ở trang điểm chụp (S29.02) và các màn mới S29.07, S29.08.

**Không làm**
- Không đóng góp ngược hay nhập hàng loạt từ OpenStreetMap. OSM chỉ là lớp gợi ý khi thu thập (§8).
- Không làm sơ đồ trong nhà chi tiết (indoor map) cho trung tâm thương mại: chỉ có tầng, tên và thứ tự tầng.
- Không đo độ cao bằng GPS hay áp kế của điện thoại để lưu (sai số lớn). Thiết bị chỉ cung cấp toạ độ và hướng camera.
- Không cho khách hay thợ đóng góp ở bản này. Chủ quản lý điểm (S30) đóng góp là việc của sau này (§12).

**Phản mục tiêu (dù chạy được vẫn coi là hỏng)**
- MCP server có luật hay truy vấn riêng, khác với API.
- Phần thu thập ghi thẳng vào database, hoặc gọi một API không nằm trong OpenAPI.
- Khách thường thấy công cụ thu thập, hoặc app gọi API staff cho tài khoản không có vai trò.
- Ảnh gốc (có GPS trong EXIF) rời khỏi kho trong nước (spec Cloudflare + R2).
- Khách thấy điểm chưa duyệt.

## 3. Các cách đã cân nhắc

| | Cách | Được | Mất | Chọn |
|---|---|---|---|---|
| A | **OpenAPI là nguồn, MCP là lớp mỏng chạy trong API** (`/v1/mcp`, mỗi tool gọi đúng operation bằng `app.inject` với token của người gọi) | Một chỗ phân quyền, một chỗ kiểm tra dữ liệu; test đối chiếu tự động | MCP dính vào tiến trình API | **Có** |
| B | MCP server là service riêng, gọi API qua HTTP | Tách tiến trình | Thêm một service phải vận hành; vẫn phải giữ hai bên khớp | Không |
| C | MCP là nguồn, API sinh từ MCP | — | Đảo ngược kiến trúc contract-first đã chốt (spec Phase 2 §6.4) | Không |

**Tool thu thập**

| | Cách | Chọn |
|---|---|---|
| 1 | Web app chạy trên điện thoại (PWA) trong booking-be `apps/collector` | Không (chủ dự án, 2026-12-01): thêm một app phải build, deploy và đăng nhập riêng |
| 2 | **Chế độ nội bộ trong app Flutter**, chỉ hiện cho vai trò `creator` và `admin` (mock S29.07-internal → S29.11) | **Có** (chủ dự án, 2026-12-01): cùng bản đồ khách thấy, cùng đăng nhập; app đã có camera, vị trí và `maplibre_gl`. Đổi lại: thay đổi đi theo bản phát hành app |
| 3 | App native riêng | Không: tốn công nhất cho vài người dùng nội bộ |

## 4. Dữ liệu (PostgreSQL, booking-be)

Bảng mới. Quy ước theo `data-model/README.md`: id ULID, thời điểm UTC, enum dạng chuỗi.

### 4.1 `spot_viewpoints`

| Cột | Kiểu | Ghi chú |
|---|---|---|
| `id` | text PK | ULID |
| `spot_id` | text FK `spots` | bảng của be#52 |
| `name` | text | 2–80 ký tự; không chứa số điện thoại hay link (dùng luật `contact_leak` có sẵn) |
| `description` | text null | ≤ 500 ký tự, cùng luật |
| `geog` | geography(Point, 4326) | toạ độ chỗ đứng |
| `accuracy_m` | smallint null | độ chính xác GPS lúc thu (chỉ để staff xem) |
| `elevation_m` | integer null | độ cao so với mực nước biển, **server tra từ DEM**; rỗng nếu là điểm theo tầng |
| `ground_elevation_m` | integer null | độ cao mặt đất tại toạ độ, luôn tra (dùng cho điểm theo tầng) |
| `floor_code` | text null | FK (`spot_id`, `code`) của `spot_floors`; chỉ dùng khi điểm có tầng |
| `zone_id` | text null | FK `spot_zones` |
| `heading_deg` | smallint null | 0–359, hướng camera lúc chụp ảnh minh hoạ |
| `best_times` | text[] | mã cố định: `sunrise`, `morning`, `noon`, `afternoon`, `sunset`, `night` |
| `best_months` | smallint[] | 1–12; rỗng = quanh năm |
| `needs_ticket` | boolean | mặc định false |
| `access_note` | text null | ≤ 200 ký tự ("đi bộ 15 phút từ ga cáp treo") |
| `status` | text | `draft` → `submitted` → `approved` \| `rejected`; `approved` → `archived` |
| `source` | text | `app` (thu thập trong app) \| `staff_web` \| `mcp` |
| `client_id` | text null | khoá chống trùng từ app (UNIQUE cùng `created_by`) |
| `created_by`, `reviewed_by` | text | uid |
| `reviewed_at` | timestamptz null | |
| `reject_reason` | text null | ≤ 300 ký tự |
| `captured_at` | timestamptz | lúc nhân sự đứng thu |
| `version` | integer | khoá lạc quan cho sửa |
| `created_at`, `updated_at` | timestamptz | |

Chỉ mục: `(spot_id, status)`, GIST(`geog`), UNIQUE(`created_by`, `client_id`) where `client_id is not null`.

### 4.2 Bảng phụ

- `spot_viewpoint_photos (viewpoint_id, file_id, position, heading_deg null, captured_at)`: 1–6 ảnh mỗi điểm. Tệp dùng purpose mới **`viewpointPhoto`** (§6.3).
- `spot_zones (id, spot_id, name 2–40, color #RRGGBB, area geography(Polygon), position)`: tối đa 20 khu mỗi điểm.
- `spot_floors (spot_id, code ≤ 12, name ≤ 40, position, height_m numeric(5,1))`: PK (`spot_id`, `code`), tối đa 30 tầng. `height_m` là độ cao so với tầng trệt, dùng để vẽ ô nổi 3D đúng chiều cao.
- `spot_paths (id, spot_id, name ≤ 60, line geography(LineString), profile jsonb, profile_at)`: tối đa 10 đường mỗi điểm, ví dụ "Ga cáp treo → Cầu Vàng". `profile` lưu sẵn mặt cắt (§5) khi staff lưu đường, nên app không phải tự tra DEM.

### 4.3 Luật (ở `packages/domain`, file mới `viewpoints.ts`)

- `validateViewpointDraft(input, spot)`:
  - toạ độ phải nằm trong bán kính của điểm chụp cộng 300 m (lỗi `outside_spot`);
  - nếu điểm có tầng thì `floor_code` phải thuộc điểm đó, còn nếu không có tầng thì không được gửi `floor_code`;
  - `zone_id` phải thuộc điểm;
  - số lượng ảnh từ 1 đến 6;
  - độ dài tên và mô tả, luật `contact_leak`.
- `viewpointTransition(from, action, actor)`:
  - `submit`: chỉ người tạo, từ `draft`;
  - `approve`/`reject`: chỉ người duyệt, từ `submitted`;
  - `archive`: người duyệt, từ `approved`;
  - sửa bản `submitted` thì đưa về `draft`.
- `profileStats(samples)`: độ dài, tổng leo lên, tổng xuống, thấp nhất, cao nhất.
- `decodeTerrarium(r, g, b)` = `r * 256 + g + b / 256 − 32768`. Đây là cùng công thức POC dùng.
- Vai trò staff mới **`creator`** (thu thập).

  | Vai trò | Quyền |
  |---|---|
  | `creator` | `viewpoint.draft`, `viewpoint.submit`, `spot.read_layout` |
  | `admin` | các quyền trên, cộng `viewpoint.review`, `spot.layout_write` (chỉ `admin` duyệt và sửa bố cục) |
  | `finance`, `support`, `sales` | không có quyền nào ở đây |

  Dòng nào cũng có nhật ký kiểm toán (`audit_log`) như các hành động staff khác.

## 5. Độ cao

- Port `ElevationSource { at(points: LatLng[]): Promise<(number|null)[]> }`.
- Adapter đầu tiên đọc ô Terrarium zoom 14 (mỗi ô khoảng 10 m ở Việt Nam; dữ liệu gốc Copernicus/SRTM 30 m) từ `ELEVATION_TILE_URL`:
  - mặc định là AWS Terrain Tiles;
  - sau có thể tự chép sang kho của mình;
  - ô đã tải được cache trên đĩa của worker hoặc API (LRU 500 MB).
- Server tra độ cao khi tạo hoặc sửa toạ độ viewpoint, và khi lưu `spot_paths` (lấy 60 mẫu dọc đường). Client **không bao giờ** gửi độ cao.
- Lỗi tra (mất mạng tới nguồn ô): lưu `elevation_m = null` và xếp job `viewpoints.fillElevation` thử lại. Không chặn việc lưu bản nháp.
- Ghi nguồn trên bản đồ: "Độ cao: Copernicus DEM / SRTM qua AWS Terrain Tiles".

## 6. API (OpenAPI cụm `viewpoints`, theo spec Phase 2 §6.4)

### 6.1 Staff (`/v1/staff/…`, cổng staff)

| Operation | Ai | Ghi chú |
|---|---|---|
| `GET /v1/staff/spots/search?q=&near=lat,lng` | `creator`, `admin` | tối đa 20, gần nhất trước |
| `GET /v1/staff/spots/{spotId}/layout` | `creator`, `admin` | khu, tầng, đường cùng mặt cắt |
| `PUT /v1/staff/spots/{spotId}/layout` | `admin` | thay toàn bộ khu, tầng, đường; tính lại mặt cắt |
| `GET /v1/staff/spots/{spotId}/viewpoints?status=` | `creator`, `admin` | `creator` chỉ thấy bản của mình và bản đã duyệt |
| `GET /v1/staff/viewpoints?status=&mine=&after=` | `creator`, `admin` | mọi điểm chụp, cho S29.10 "Của tôi" và "Chờ duyệt" (be#77 R21) |
| `POST /v1/staff/spots/{spotId}/viewpoints` | `creator`, `admin` | tạo `draft`; `Idempotency-Key` = `client_id` |
| `PATCH /v1/staff/viewpoints/{id}` | người tạo (khi `draft`, `submitted` hoặc `rejected`; về `draft`), `admin` | `version` bắt buộc |
| `POST /v1/staff/viewpoints/{id}/submit` | người tạo | |
| `POST /v1/staff/viewpoints/{id}/review` | `admin` | `{decision: approve\|reject, reason?}` |
| `POST /v1/staff/viewpoints/{id}/archive` | `admin` | |
| `GET /v1/staff/elevation?points=lat,lng;…` | `creator`, `admin` | tối đa 100 điểm; để app xem trước, không lưu |

Ảnh đi qua API tệp có sẵn (`POST /v1/files`, purpose `viewpointPhoto`, presigned POST vào kho trong nước, rồi `complete`).

### 6.2 Công khai

- `GET /v1/spots/{spotId}/viewpoints`: chỉ trả các điểm `approved`, kèm khu, tầng, đường (cả mặt cắt) và URL ảnh đã xử lý. Có `cache-control: public, max-age=300` vì không chứa dữ liệu cá nhân.
- Topic realtime `spot:<spotId>:viewpoints` (spec Phase 2 §6.6) phát khi có điểm được duyệt hoặc lưu trữ.

### 6.3 Ảnh

- Purpose mới `viewpointPhoto` trong `IMAGE_PURPOSES` (domain): ≤ 12 MB, JPEG/HEIC → JPEG, xoá metadata, có ảnh nhỏ, **không** đóng dấu.
- Visibility `public`, nhưng chỉ **xuất bản** (đẩy bản đã xử lý lên kho công khai R2) khi viewpoint được duyệt. Job `viewpoints.publishPhotos` chạy sau khi duyệt. Khi lưu trữ hoặc từ chối, bản công khai bị gỡ.
- Ảnh gốc ở lại kho trong nước, đúng spec Cloudflare + R2.

## 7. MCP (lớp mỏng trong API)

- **Vận chuyển:** Streamable HTTP ở `POST /v1/mcp` (SDK `@modelcontextprotocol/sdk`). Xác thực bằng chính bearer token của người gọi, dùng cùng cổng staff.
- **Đánh dấu:** mỗi operation trong OpenAPI muốn có tool thì thêm `x-mcp-tool: <tên>`. Tool lấy:
  - mô tả và lược đồ đầu vào từ chính operation đó (gộp tham số path, query và body thành một object);
  - kết quả là đúng body JSON mà API trả về.
- **Chạy:** tool gọi `app.inject(...)` với operation và token. Kiểm tra lược đồ, phân quyền, idempotency và nhật ký kiểm toán đều chạy y như khi gọi API trực tiếp.
- **Bộ tool đầu tiên:**

  | Tool | Operation |
  |---|---|
  | `spots_search` | `GET /v1/staff/spots/search` |
  | `spot_layout_get` | `GET /v1/staff/spots/{spotId}/layout` |
  | `viewpoints_list` | `GET /v1/staff/spots/{spotId}/viewpoints` |
  | `viewpoint_create_draft` | `POST /v1/staff/spots/{spotId}/viewpoints` |
  | `viewpoint_update` | `PATCH /v1/staff/viewpoints/{id}` |
  | `viewpoint_submit` | `POST /v1/staff/viewpoints/{id}/submit` |
  | `viewpoint_review` | `POST /v1/staff/viewpoints/{id}/review` |
  | `elevation_at` | `GET /v1/staff/elevation` |
  | `file_upload_create` | `POST /v1/files` (trả URL tải lên; agent tự tải ảnh lên rồi gọi `file_upload_complete`) |
  | `file_upload_complete` | `POST /v1/files/{id}/complete` |

- **Test đối chiếu** (bắt buộc):
  - mỗi operation có `x-mcp-tool` thì có đúng một tool, và ngược lại;
  - lược đồ đầu vào của tool bằng lược đồ gộp của operation;
  - mỗi tool chạy một ca thành công và một ca bị từ chối quyền, và ra đúng mã lỗi như API.
- **Không** có tool cho tiền, tài khoản hay dữ liệu cá nhân của khách trong bản này.

## 8. OpenStreetMap và giấy phép

- Chế độ thu thập hiển thị các điểm OSM (lớp `poi` của OpenFreeMap) **chỉ làm gợi ý**: "Ở đây có Chùa Linh Ứng".
- Nhân sự đứng tại chỗ và tự lấy toạ độ của mình. Bản ghi không chép toạ độ từ OSM, nên là dữ liệu gốc của team, không phải cơ sở dữ liệu phái sinh theo ODbL.
- Nút "Dùng vị trí OSM" **không có**. Toạ độ chỉ đến từ GPS của máy hoặc staff kéo ghim trên bản đồ.
- Mọi bản đồ ghi "© OpenStreetMap contributors" (nền OpenFreeMap) và nguồn độ cao (§5).
- Phần này là cách hiểu giấy phép ODbL, chưa phải ý kiến luật sư.

## 9. Thu thập trong app (công cụ nội bộ)

Mock: S29.07-internal, S29.09, S29.09-more, S29.10, S29.11, S29.11-reject.

- **Ai thấy:** tài khoản có vai trò staff `creator` hoặc `admin` (`GET /v1/staff/me` khi mở app, cache theo phiên). Khách thường không thấy gì và app không gọi API staff cho họ. Cổng staff đòi TOTP: khi API trả `mfa_required`, app hỏi mã 6 số (đăng ký TOTP vẫn làm ở dashboard).
- **Lối vào:** nút "Thêm chỗ đứng" trên bản đồ S29.07 ở chế độ nội bộ, "+ Thêm" ở khối chỗ đứng của S29.02, và Hồ sơ → "Công cụ nội bộ · Chỗ đứng chụp" (S29.10).
- **Luồng (S29.09):**
  1. Ở trong một điểm chụp, hoặc chọn điểm gần vị trí hiện tại.
  2. Vị trí lấy từ GPS, hiện vòng sai số; độ chính xác ≤ 15 m là đạt, kém hơn vẫn lưu được kèm cảnh báo. Kéo bản đồ để dời ghim (khi đó `accuracy_m` trống). Hướng chụp lấy từ la bàn.
  3. App gợi ý khu theo vùng gần nhất, hoặc ô chọn tầng; xem trước độ cao (server mới là bên tra và lưu); cảnh báo khi cách chỗ đứng đã duyệt ≤ 30 m.
  4. Chụp hoặc chọn 1–6 ảnh, đổi sang JPEG ≤ 12 MB trên máy.
  5. Nhập tên, mô tả, giờ đẹp, tháng đẹp, cần vé, lối đi; "Lưu nháp" hoặc "Gửi duyệt".
- **Mất mạng:** bản ghi vào hàng đợi trên máy kèm `client_id`; có mạng thì lần lượt tải ảnh → tạo → gửi, lùi dần khi lỗi, chạy khi app mở. Ô bản đồ của điểm đã mở được giữ để dùng ngoại tuyến (giới hạn 200 MB).
- **Xem lại (S29.10):** "Của tôi" ở mọi điểm, trạng thái Chờ mạng / Nháp / Chờ duyệt / Bị từ chối (kèm lý do, sửa và gửi lại) / Đã duyệt / Đã gỡ.
- **Duyệt (S29.11, chỉ `admin`):** tab "Chờ duyệt", cũ nhất trước; ảnh, người gửi, bản đồ nhỏ có sai số GPS, chip kiểm tra; "Duyệt", "Từ chối" (lý do 5–300 ký tự, sheet nút đỏ), "Sửa trước khi duyệt". Người gửi nhận thông báo kết quả.
- **Quyền riêng tư:** màn nhắc "Tránh chụp rõ mặt người khác"; `admin` từ chối ảnh lộ mặt người lạ (làm mờ để sau). Ảnh gốc không bao giờ được công khai (§6.3).

## 10. Hiển thị cho khách (app Flutter)

Mock: S29.02-viewpoints, S29.07, S29.07-floors, S29.08, S29.08-route.
- **S29.02** thêm khối "Chỗ đứng chụp đẹp": bản đồ thật nhỏ và thẻ cuộn ngang; điểm chưa có chỗ đứng đã duyệt thì giữ như cũ.
- **S29.07 "Bản đồ chỗ đứng"**: bản đồ thật, đổ bóng và nghiêng 3D; ghim ghi độ cao (ngoài trời) hoặc tầng (trong nhà), gom cụm khi gần nhau; vùng khu và chip lọc theo khu; cột chọn tầng với ô nổi đúng chiều cao tầng; sheet danh sách sắp theo độ cao, khoảng cách hoặc giờ đẹp.
- **S29.08 "Chỗ đứng"** (sheet): ảnh, độ cao hoặc tầng, hướng chụp, giờ và tháng đẹp, cần vé, lối đi; "Đường đi" mở mặt cắt độ cao của đường đi bộ (S29.08-route); nút chính "Tìm thợ chụp ở đây".
- Engine bản đồ là `maplibre_gl` sau port `MapEngine` (như S13). Ô nền và ô độ cao lấy theo cấu hình. Luôn ghi nguồn bản đồ.

## 11. Chi phí

- **Ô độ cao:** AWS Terrain Tiles miễn phí. Server cache ô trên đĩa; khách không tải ô độ cao (dùng mặt cắt đã tính sẵn), trừ khi mở bản đồ 3D.
- **Ô bản đồ nền:** OpenFreeMap miễn phí, không có SLA; spec Cloudflare + R2 có thể chuyển sang tự host ô PMTiles trên R2 nếu cần.
- **Ảnh:** khoảng 6 ảnh × 2 MB × số điểm đứng. Với 1.000 điểm đứng là khoảng 12 GB ở kho trong nước, và bản công khai đã nén khoảng 3 GB trên R2. Không đáng kể so với ảnh portfolio.

## 12. Để sau

- Chủ quản lý điểm (S30) tự đóng góp điểm đứng (thêm `source = organizer`, duyệt như nhân sự).
- Thợ ảnh gợi ý điểm đứng từ bài đăng.
- Sơ đồ trong nhà chi tiết của trung tâm thương mại.
- Ô bản đồ tự host trên R2.
- Gom cụm ghim và tránh chồng nhãn (POC còn chồng nhãn ở khu Debay của Bà Nà) là việc của issue phía app, không để sau.

## 13. Câu hỏi còn mở (đã có mặc định)

| Câu hỏi | Mặc định |
|---|---|
| Ai duyệt? | Chỉ `admin` (chủ dự án, 2026-12-01) |
| Bán kính cho phép quanh điểm chụp | bán kính của điểm + 300 m |
| Số ảnh mỗi điểm đứng | 1–6 |
| Độ chính xác GPS tối thiểu khi thu | ≤ 15 m (cho phép lưu nếu kém hơn, kèm cảnh báo, và staff thấy `accuracy_m`) |
| Tool có trợ lý AI tự viết mô tả từ ảnh không? | Không ở bản đầu; MCP đã sẵn để thêm sau |

## 14. Đơn vị việc

| Issue | Repo | Nội dung | Chờ |
|---|---|---|---|
| [be#77](https://github.com/dart-photo/booking-be/issues/77) | booking-be | Dữ liệu, luật domain, API staff và công khai, độ cao, ảnh `viewpointPhoto`, MCP | be#52 |
| [#362](https://github.com/dart-photo/booking/issues/362) | booking | App: phần khách (S29.02-viewpoints, S29.07, S29.08) và công cụ nội bộ (S29.07-internal, S29.09–S29.11) | be#77 |
| ~~[be#78](https://github.com/dart-photo/booking-be/issues/78)~~ | booking-be | ~~Tool thu thập `apps/collector` (PWA)~~: bỏ, gộp vào #362 (chủ dự án, 2026-12-01) | |
