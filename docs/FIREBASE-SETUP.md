# Setup Firebase cho app Flutter (Android)

Tài liệu này hướng dẫn nối app `app_flutter/` với một Firebase project để chạy được đăng nhập bằng email, Google và Facebook (Firebase Auth), nhận push (FCM) và gửi token App Check cho API. Bạn làm các bước 1–7 và 9 một lần cho mỗi project. Bước 8 làm lại trên mỗi máy dev.

Từ booking-be#60, Firebase chỉ còn Auth và FCM (và từ be#27 thêm App Check, chỉ để app lấy token cho API): dữ liệu, file và logic nghiệp vụ nằm ở API tự host trong repo riêng (private) https://github.com/dart-photo/booking-be (Fastify + PostgreSQL, `docker compose up`). Không còn Firestore, Cloud Functions, Firebase Storage, rules hay gói Blaze. Các mục cũ (6 Firestore và rules, 9 Storage rules, 10 deploy qua GitHub Actions, 11 Cloud Functions, 12 khoá mã hoá tài khoản nhận tiền, test rules) đã bỏ; khoá `PAYOUT_ACCOUNT_KEY` giờ là biến môi trường của API (`src/platform/money-config.ts` của booking-be).

## Thông số của repo

| Mục | Giá trị |
|-----|---------|
| Android package (applicationId) | `com.thanhbk.photobooking` |
| Firebase project dev | `booking-c1922` |
| Firebase project production | Chưa tạo |
| Facebook App ID | `546233675712070` |
| SHA‑1 debug (máy này, `.home/.android/debug.keystore`) | `D2:BC:10:FD:7C:AF:07:A5:29:9B:03:FF:F8:F2:B6:7E:AF:DB:0D:14` |
| SHA‑256 debug | `59:A1:19:16:D9:3B:DC:50:66:8C:BC:93:DA:CF:80:D2:54:3F:1F:46:CE:05:AC:0E:F3:38:8B:53:8B:CA:87:D7` |
| Facebook key hash debug | `0rwQ/XyvB6UpmwP/+PK2fq/bDRQ=` |

Bản debug của app Flutter ký bằng khoá dùng chung `app_flutter/android/app/debug.keystore` (có trong git), nên cả team chỉ cần thêm một SHA‑1/SHA‑256 debug (xem bằng `scripts/check-device.sh`). Bản release không bao giờ ký bằng khoá debug; xem `docs/RELEASE-SIGNING.md`. App Java cũ vẫn theo từng máy: mỗi máy và mỗi keystore có SHA‑1 riêng. App Flutter dùng package `com.thanhbk.photobooking`, khác app Java cũ, nên phải thêm nó như một app Android mới trong Firebase (bước 2) và tải `google-services.json` mới (bước 7). File cũ `app/google-services.json` không dùng được cho app Flutter: Gradle sẽ báo `No matching client found for package name 'com.thanhbk.photobooking'`.

Lấy lại các giá trị này trên máy khác:

```bash
source scripts/env.sh
keytool -list -v -keystore .home/.android/debug.keystore -alias androiddebugkey -storepass android | grep -E 'SHA1|SHA256'
keytool -exportcert -alias androiddebugkey -keystore .home/.android/debug.keystore -storepass android | openssl sha1 -binary | openssl base64   # Facebook key hash
```

File keystore chỉ có sau lần build Android đầu tiên (`flutter build apk --debug`).

## 1. Chọn project

Mở https://console.firebase.google.com.

- **Đã có project `booking-c1922`**: chọn nó. Đây là project mà `google-services.json` của app Flutter đang trỏ tới.
- **Tạo project mới**: bấm nút tạo project, nhập tên, chấp nhận điều khoản, **Continue**, tắt Google Analytics nếu chưa cần, rồi **Create project**. Ở các bước sau, thay `booking-c1922` bằng id mới. Project production cũng tạo theo cách này: làm lại các bước 1–7 cho nó.

Project cũ `time-96441` của app Java không dùng cho app Flutter.

Gói Spark (miễn phí) là đủ: app chỉ dùng Auth, FCM và App Check.

## 2. Thêm (hoặc kiểm tra) app Android

1. Bấm bánh răng cạnh **Project Overview** → **Project settings** → tab **General** → thẻ **Your apps**.
2. Thêm app Android `com.thanhbk.photobooking` (app Java cũ `com.thanhbk.timnhay` là app khác, giữ nguyên): bấm **Add app** → biểu tượng Android:
   - Package name: `com.thanhbk.photobooking`
   - App nickname: `Nhiếp ảnh gia (Flutter)`
   - Debug signing certificate SHA‑1: dán SHA‑1 ở bảng trên
   - Bấm **Register app**.
3. Bỏ qua các bước "Add Firebase SDK". Flutter và Gradle plugin đã được cấu hình sẵn.

## 3. Thêm SHA‑1 và SHA‑256

Vẫn trong **Project settings → General → Your apps**, chọn app Android, mục **SHA certificate fingerprints**: bấm **Add fingerprint**, thêm cả SHA‑1 lẫn SHA‑256 của từng máy dev. Sau này khi phát hành, thêm cả SHA của keystore release (upload key) và của Play App Signing (xem `docs/RELEASE-SIGNING.md`).

Mỗi lần thêm fingerprint, phải tải lại `google-services.json` (bước 7) vì OAuth client mới chỉ có trong file mới.

## 4. Bật đăng nhập

Menu trái: **Security → Authentication**. Nếu là lần đầu, bấm **Get started**. Sau đó mở tab **Sign‑in method**.

Bỏ qua bước này thì mọi kiểu đăng nhập đều hỏng. API của Firebase Auth trả về `CONFIGURATION_NOT_FOUND`, và app chỉ báo lỗi chung.

| Provider | Cách bật |
|----------|----------|
| Email/Password | Enable. Không bật "Email link". |
| Google | Enable, chọn support email, Save. Firebase tự tạo "Web client". App lấy client này qua `default_web_client_id` trong `google-services.json` để nhận `idToken`. |
| Facebook | Enable, điền **App ID** `546233675712070` và **App secret** (lấy ở bước 5). Copy **OAuth redirect URI** mà Firebase hiển thị (dạng `https://<project-id>.firebaseapp.com/__/auth/handler`) để dùng ở bước 5. |

Nên bật thêm ở **Security → Authentication → Settings → User actions**: "Email enumeration protection" (mặc định bật ở project mới). Khi bật, sai email và sai mật khẩu đều báo "Email hoặc mật khẩu không đúng.". App đã xử lý trường hợp này.

## 5. Cấu hình Facebook (Meta for Developers)

Mở https://developers.facebook.com/apps, chọn app `546233675712070`. Nếu không có quyền vào app này, tạo app mới loại **Consumer**, rồi thay App ID trong `app_flutter/android/app/src/main/res/values/strings.xml` (`facebook_app_id` và `fb_login_protocol_scheme` = `fb<APP_ID>`).

1. **Settings → Basic**: copy **App secret** sang Firebase (bước 4). Ở **Add platform → Android**:
   - Package name: `com.thanhbk.photobooking`
   - Default activity class name: `com.thanhbk.photobooking.MainActivity`
   - Key hashes: dán key hash ở bảng trên (thêm một dòng cho mỗi máy, và cho keystore release)
2. **Settings → Advanced → Security → Client token**: điền vào `FACEBOOK_CLIENT_TOKEN` trong file `.env` ở thư mục gốc (tạo từ `.env.example`). Facebook SDK 13+ bắt buộc có giá trị này. Gradle tự đưa nó vào app.
3. **Use cases → Authentication and account creation → Facebook Login → Settings**: dán redirect URI của Firebase vào **Valid OAuth Redirect URIs**.
4. Khi app còn ở chế độ Development, chỉ tài khoản có vai trò trong app (Admin, Developer, Tester) mới đăng nhập được. Thêm tài khoản test ở **App roles**.

Không ghi token vào `strings.xml` hay bất kỳ file nào được commit. `.env` đã nằm trong gitignore.

## 7. Tải cấu hình về máy

1. **Project settings → General → Your apps**, chọn app Android → **google-services.json**: tải file, đặt vào `app_flutter/android/app/google-services.json`. File này đã nằm trong gitignore.
2. Tạo `app_flutter/lib/firebase_options.dart` (cũng gitignored). Dùng một trong hai cách:

   **Cách A, FlutterFire CLI** (cần Firebase CLI đã login):
   ```bash
   source scripts/env.sh && cd app_flutter
   dart pub global activate flutterfire_cli
   dart pub global run flutterfire_cli:flutterfire configure --project=<project-id> --platforms=android --android-package-name=com.thanhbk.photobooking --yes
   ```

   **Cách B, sinh từ `google-services.json`** (không cần login):
   ```bash
   cd app_flutter && python3 - <<'EOF'
   import json
   d = json.load(open('android/app/google-services.json')); p = d['project_info']
   c = next(x for x in d['client'] if x['client_info']['android_client_info']['package_name'] == 'com.thanhbk.photobooking')
   open('lib/firebase_options.dart', 'w').write(f"""import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
   import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;

   class DefaultFirebaseOptions {{
     static FirebaseOptions get currentPlatform => switch (defaultTargetPlatform) {{
           TargetPlatform.android => android,
           _ => throw UnsupportedError('Platform not configured'),
         }};

     static const FirebaseOptions android = FirebaseOptions(
       apiKey: '{c['api_key'][0]['current_key']}',
       appId: '{c['client_info']['mobilesdk_app_id']}',
       messagingSenderId: '{p['project_number']}',
       projectId: '{p['project_id']}',
       storageBucket: '{p.get('storage_bucket', '')}',
     );
   }}
   """)
   print('wrote lib/firebase_options.dart')
   EOF
   ```

## 8. Chạy và kiểm tra

```bash
source scripts/env.sh && cd app_flutter
flutter pub get && flutter gen-l10n
flutter run --dart-define=BASE_URL=http://10.0.2.2:8787   # API của booking-be (`docker compose up`); điện thoại USB hoặc Android emulator
```

API chỉ nhận ID token của `FIREBASE_PROJECT_ID` của nó (mặc định `demo-nag`, Auth emulator trong `docker compose`). Muốn đăng nhập bằng project thật, chạy stack với project id của app.

Kiểm tra lần lượt:

| Bước | Kỳ vọng |
|------|---------|
| Đăng ký bằng email | Vào màn "Bạn muốn làm gì?". API có dòng `users` với `display_name` đúng tên vừa nhập. |
| Chọn "Nhận chụp" | Tab giữa thành "Đăng bài", tab 4 thành "Công việc". API có thêm dòng `photographers` của user. |
| Đăng xuất → đăng nhập Google | Không có lỗi. Nếu báo lỗi chung, xem phần sự cố bên dưới. |
| Huỷ giữa chừng Google hoặc Facebook | Không hiện thông báo lỗi, nút bấm được lại. |
| Đăng nhập Facebook | Thành công nếu đã điền client token và tài khoản có vai trò trong app Meta. |
| Tắt app rồi mở lại | Hiện màn splash ngắn, rồi vào thẳng tab, không thấy form đăng nhập. |

## 9. App Check (be#27)

API chỉ nhận lời gọi từ bản build thật của app: mọi request không công khai mang token Firebase App Check trong header `X-Firebase-AppCheck`, API kiểm tra bằng Firebase Admin SDK. Firebase ở đây chỉ phát token; việc chặn là của API (biến `APP_CHECK_ENABLED` / `APP_CHECK_ENFORCE`, xem mục "9. App Check" trong `deploy/README.md` của booking-be).

Trong app: `lib/data/app_check/` (kích hoạt và `AppCheckTokenSource`), gọi từ `lib/main.dart`; `ApiClient` và kênh realtime (`/v1/events`) tự thêm header. Không lấy được token (máy không có Play Services, bị giới hạn, mất mạng) thì app vẫn gửi request, chỉ thiếu header; API quyết định.

1. **Android (Play Integrity).** Firebase console → **Security → App Check** → tab **Apps** → app Android `com.thanhbk.photobooking` → **Play Integrity** → **Register**. Cần liên kết project Play Console với Firebase và đăng ký SHA‑256 của khoá Play App Signing ở bước 3 (xem `docs/RELEASE-SIGNING.md`). Play Integrity chỉ cho token với bản cài từ Google Play.
2. **iOS (App Attest, dự phòng DeviceCheck).** Cùng tab, app iOS → **App Attest** (và **DeviceCheck**): nhập Team ID và khoá `.p8` của Apple. Khoá `.p8` do chủ dự án giữ, không bao giờ đưa vào git. Entitlement `com.apple.developer.devicecheck.appattest-environment = production` đã có trong `ios/Runner/Runner.entitlements`.
3. **Debug provider.** Bản debug và mọi lần chạy với `--dart-define=USE_EMULATORS=true` dùng debug provider. Lần chạy đầu, máy in ra một debug secret: Android logcat có dòng `Enter this debug secret into the allow list in the Firebase Console for your project: <uuid>`, Xcode có `Firebase App Check Debug Token: <uuid>`. Thêm nó ở **App Check → Apps → ⋮ → Manage debug tokens**. Hoặc truyền một token đã đăng ký: `flutter run … --dart-define=APP_CHECK_DEBUG_TOKEN=<uuid>` (CI, emulator dùng chung). Debug token là bí mật: không commit, không dán vào issue.
4. **Không** bấm **Enforce** cho Firestore, Storage hay Cloud Functions trong console: app không còn dùng chúng (be#60). Bật chặn là việc của API (`APP_CHECK_ENFORCE=true`), chỉ sau khi bản app có App Check là phiên bản tối thiểu được hỗ trợ.

Chạy local (`docker compose up` của booking-be) App Check tắt: app vẫn gửi header nếu có token, API bỏ qua. API từ chối khởi động nếu bật App Check với Auth emulator.

## Sự cố thường gặp

| Triệu chứng | Nguyên nhân và cách sửa |
|-------------|-------------------------|
| Google Sign‑In báo lỗi ngay, logcat có `ApiException: 10` | SHA‑1 của máy chưa được đăng ký, hoặc `google-services.json` cũ. Làm lại bước 3 và 7. |
| Google trả về nhưng Firebase báo `invalid-credential` | Thiếu Web client (`client_type: 3`) trong `google-services.json`. Bật lại Google provider ở bước 4 rồi tải lại file. |
| Facebook báo lỗi chung | `FACEBOOK_CLIENT_TOKEN` trong `.env` còn trống, key hash chưa thêm, hoặc tài khoản không có vai trò trong app ở chế độ Development (bước 5). |
| Facebook: "Invalid key hash" | Dán đúng key hash mà thông báo lỗi hiển thị vào Meta → Settings → Basic → Android. |
| Đăng ký hoặc đăng nhập nào cũng báo lỗi chung | Chưa bấm **Get started** ở Security → Authentication, hoặc provider chưa bật (bước 4). |
| Kẹt ở màn "Không tải được tài khoản" | API chưa chạy, `BASE_URL` sai, hoặc project id của token khác `FIREBASE_PROJECT_ID` của API. Bấm "Thử lại" sau khi sửa. |
| Build lỗi `File google-services.json is missing` | Chưa làm bước 7. |
| Logcat có `App attestation failed` hoặc lỗi 403 từ App Check | SHA‑256 chưa đăng ký ở bước 3, Play Integrity chưa bật (bước 9), hoặc app không cài từ Google Play. Bản debug: debug secret chưa thêm vào **Manage debug tokens**. |
| API trả 401 ngay sau khi bật `APP_CHECK_ENFORCE=true` | Bản app cũ chưa gửi token App Check: đúng như thiết kế, cập nhật app. Tắt lại bằng `APP_CHECK_ENFORCE=false` rồi khởi động lại `api` nếu cần. |
