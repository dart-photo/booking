# DartPhoto / DartNow (Cộng đồng nhiếp ảnh gia)

Ứng dụng marketplace kết nối khách hàng với nhiếp ảnh gia và studio: tìm theo vị trí và khoảng giá, đặt lịch (booking), chụp ngay (instant dispatch), đăng dự án mở, sự kiện, chat 1‑1 và nhóm studio, giao ảnh và đánh giá hai chiều.

- **App chính hiện tại (`app_flutter/`, nhánh `develop`)**: Flutter (package `photobooking`, `com.thanhbk.photobooking`), Riverpod + `go_router` + `freezed`.
- **Backend Phase 2 (`../booking-be`)**: self-hosted API trên Fastify 5 + PostgreSQL 16 + PostGIS + MinIO / Cloudflare R2 + dashboard web Next.js (`https://github.com/dart-photo/booking-be`).
- **Firebase**: chỉ dùng cho **Auth** (đăng nhập, ID token), **FCM** (thông báo đẩy) và **App Check** (`be#27`) — Firestore, Cloud Functions và Firebase Storage đã được gỡ bỏ (`be#60`).
- **App Android Java cũ (`app/`, 2017)**: chỉ giữ làm tài liệu tham chiếu (xem `app/AGENTS.md`).

| Thành phần | Thông số hiện tại |
|---|---|
| `applicationId` | `com.thanhbk.photobooking` (Flutter) · `com.thanhbk.timnhay` (app Java cũ) |
| Kiến trúc app | Flutter 3.50.1 (`scripts/install-flutter.sh`), Riverpod, `go_router`, `freezed` |
| Android build | Gradle 9.5.0, AGP 9.3.1, Kotlin 2.4.20, JDK 21 |
| Backend API | `booking-be` (Fastify 5, PostgreSQL 16 + PostGIS, pg-boss, SSE `/v1/events`) |
| Ngôn ngữ UI | Tiếng Việt (`app_flutter/lib/l10n/app_vi.arb`) |

## Setup trên máy mới (không cần quyền admin)

**Hướng dẫn từng bước cho máy mới (app Flutter, VS Code, emulator, lỗi thường gặp): [docs/SETUP.md](docs/SETUP.md).**

Mọi công cụ nằm **trong thư mục repo**, không cài vào hệ thống. Chỉ cần sẵn `git`, `curl`, `unzip`, `python3` (macOS có sẵn) và một JDK 21.

```bash
git clone https://github.com/dart-photo/booking.git && cd booking
git checkout develop
scripts/setup.sh                      # tải Android SDK, Flutter SDK, font; kiểm tra flutter doctor
source scripts/env.sh                 # chạy lại trong MỖI shell mới
cd app_flutter && flutter pub get && flutter run
```

`scripts/setup.sh` làm tuần tự:

| Bước | Script | Kết quả |
|---|---|---|
| Android SDK | `scripts/install-sdk.sh` | `.android-sdk/` với platform 34 + 36, build-tools 34.0.0 + 36.0.0, platform-tools. Tải zip thẳng từ `dl.google.com` nên không cần `sdkmanager`. |
| Flutter SDK | `scripts/install-flutter.sh` | `.flutter/` đúng bản `3.50.1` cho CPU của máy. |
| Font | `scripts/fetch-fonts.sh` | Be Vietnam Pro + Fraunces vào `app_flutter/assets/fonts/`. |
| Môi trường | `scripts/env.sh` | `JAVA_HOME`, `ANDROID_HOME`, `PATH` (ưu tiên `scripts/bin`), `local.properties`, truststore TLS. |

**JDK 21**: `env.sh` tìm theo thứ tự `.jdk/` trong repo → Homebrew `openjdk@21` → bản 23 rồi 17 nếu đã cài sẵn.

**`scripts/bin/flutter` và `scripts/bin/dart`** đặt `HOME=.home/` trong repo trước khi gọi Flutter thật, giúp Dart, Gradle, debug keystore và pub cache ghi gọn trong repo (`.home/`, `.pub-cache/`). Debug keystore nằm ở `.home/.android/debug.keystore` (dùng chung qua `scripts/check-device.sh`; SHA‑1 cần đăng ký trong Firebase cho Google Sign‑In).

**Mạng công ty (Cloudflare Zero Trust)**: `env.sh` tự ghép `cacerts` của JDK với chứng chỉ trong macOS keychain thành `.certs/truststore.jks` cho Gradle để tránh lỗi `PKIX path building failed`.

Thư mục sinh ra và đã gitignore: `.android-sdk/ .flutter/ .jdk/ .home/ .pub-cache/ .certs/ local.properties`.

## Chạy local với backend `booking-be`

Backend duy nhất là API tự host trong repo `../booking-be`:

```bash
git clone https://github.com/dart-photo/booking-be.git ../booking-be   # nếu chưa có
(cd ../booking-be && docker compose up --build -d)                    # API :8787, Auth emulator :9099, MinIO :9000, Dashboard :3443
```

Chạy app Flutter trỏ vào stack local (từ `app_flutter/`):

```bash
source ../scripts/env.sh && export HOME="$PWD/../.home" && export PATH="$PWD/../.flutter/bin:$PATH"
flutter run --dart-define=BASE_URL=http://10.0.2.2:8787 --dart-define=USE_EMULATORS=true
```

Cho điện thoại Android thật / Genymotion qua USB:

```bash
../scripts/adb-reverse.sh
flutter run --dart-define=BASE_URL=http://127.0.0.1:8787 --dart-define=USE_EMULATORS=true --dart-define=EMULATOR_HOST=127.0.0.1
```

Xem thêm `app_flutter/README.md` về các cờ `--dart-define` (`REAL_PAYMENTS=true`, `APP_CHECK_DEBUG_TOKEN`), tài khoản seed và cách xoá dữ liệu khi đổi Auth project.

## Kiểm tra & Build (`app_flutter/`)

```bash
source ../scripts/env.sh && export HOME="$PWD/../.home" && export PATH="$PWD/../.flutter/bin:$PATH"
cd app_flutter
flutter pub get
dart run tool/gen_tokens.dart                            # sinh lib/core/theme/tokens.g.dart từ design-system/tokens.json
dart run build_runner build --delete-conflicting-outputs # freezed / json
flutter gen-l10n                                         # sinh chuỗi từ lib/l10n/app_vi.arb
flutter analyze && flutter test
dart run tool/affected_test.dart origin/develop --run    # chạy các test bị ảnh hưởng bởi nhánh hiện tại
flutter build apk --debug
```

## Cấu hình & bảo mật

Không có key hay bí mật nào trong source code. Các file cấu hình đều gitignored:

- `.env` (tạo từ `cp .env.example .env`): `FACEBOOK_CLIENT_TOKEN`, `FLUTTER_GOOGLE_SERVICES_JSON_B64` (tuỳ chọn), v.v.
- `app_flutter/android/app/google-services.json` và `app_flutter/lib/firebase_options.dart`: xem `docs/FIREBASE-SETUP.md` (Auth, FCM và App Check).
- `app_flutter/android/key.properties`: cấu hình keystore ký bản release trên máy (xem `docs/RELEASE-SIGNING.md`).

Lịch sử git của các commit cũ (2017) vẫn còn các key đã lộ; hãy thu hồi hoặc giới hạn chúng trong Google Cloud Console.

## Tên app và danh hiệu cộng đồng

**DartNow** — "bắt, chụp ngay". Slogan: *Đặt nhanh, chụp ngay, trả ảnh cấp tốc.* (chủ dự án, 2026-12-01; chi tiết ở `docs/superpowers/specs/2026-12-01-dartnow-naming.md`).

Bốn danh hiệu dưới đây để dành cho **cộng đồng DartNow** về sau (tên gọi thành viên đã xác thực; giao diện hiện vẫn dùng "khách", "thợ ảnh", "nhiếp ảnh gia", "studio"):

| Danh hiệu | Thành viên | Tương ứng trong app |
|---|---|---|
| **Dartor** | Khách đi chụp ảnh | role `customer` |
| **Darter** | Thợ chụp ảnh | `providerType = photographer` |
| **DartKing** | Nhiếp ảnh gia chuyên nghiệp (hạng đã duyệt giải thưởng) | `providerType = artist` |
| **DartHub** | Studio chụp ảnh | `providerType = studio` |

## Quy trình phát triển

- **Nhánh & PR**: `develop` là nhánh tích hợp; mọi thay đổi đi qua PR vào `develop` (CI `.github/workflows/flutter.yml`).
- **Quản lý việc**: [GitHub Project 4](https://github.com/users/thanhngochoang/projects/4). Kế hoạch triển khai nằm trong GitHub issue (`.agents/skills/plan-in-issue`), không tạo file plan mới trong repo.
- **Coding agents**: đọc [AGENTS.md](AGENTS.md) trước khi bắt đầu; ghi nhật ký bàn giao qua `.agents/skills/agent-handoff`; cập nhật knowledge graph (`graphify update .`) sau khi sửa code.

## Tài liệu

- [AGENTS.md](AGENTS.md) — quy ước kiến trúc, thiết kế, quy tắc code và lệnh cho mọi coding agent.
- [app_flutter/README.md](app_flutter/README.md) — cấu trúc code Flutter, chạy local với `booking-be` và quy tắc widget/test.
- [docs/SETUP.md](docs/SETUP.md) — setup máy mới từng bước (công cụ nền, SDK, emulator, VS Code, lỗi thường gặp).
- [docs/FIREBASE-SETUP.md](docs/FIREBASE-SETUP.md) — cấu hình Firebase (Auth, FCM, SHA‑1, Google/Facebook login, App Check).
- [docs/RELEASE-SIGNING.md](docs/RELEASE-SIGNING.md) — ký bản release Android local và CI.
- [docs/DEVICE-TESTING.md](docs/DEVICE-TESTING.md) — test/debug trên điện thoại Android thật.
- [docs/design/ui-mock.html](docs/design/ui-mock.html) — mock UI chuẩn (thêm `#S05.05` vào URL để nhảy tới màn hình).
- [docs/superpowers/specs/2026-10-01-remaining-screens.md](docs/superpowers/specs/2026-10-01-remaining-screens.md) — spec tổng hợp màn hình, luồng đặt lịch, escrow, lọc liên hệ (`§3b.1a`) và bảng mã `Sxx.yy`.
- [design-system/README.md](design-system/README.md) — design tokens (màu, chữ, spacing, component).
