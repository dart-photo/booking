# Ký bản release Android (Upload Key)

## 1. Tại sao

File `app_flutter/android/app/debug.keystore` được commit trong git (mật khẩu chuẩn `android`) để cả team ký bản **debug** giống nhau. Vì file này nằm công khai trong repository, nó **không phải bí mật** và chỉ dùng cho bản debug (và profile).

Bản release không bao giờ được ký bằng `debug.keystore`: bất kỳ bản phát hành nào ký bằng khoá công khai đều coi như bị lộ (xem `be#16`), vì ai có repo đều có thể ký đè APK giả mạo. Nếu thiếu khoá upload riêng, lệnh build release (`flutter build apk --release`, `flutter build appbundle --release`) sẽ **dừng với lỗi** thay vì rơi về khoá debug.

## 2. Máy cá nhân

Khai báo 4 biến trong `~/.zshenv` (không commit, `chmod 600 ~/.zshenv`), rồi mở terminal mới:

```bash
export DARTNOW_ANDROID_UPLOAD_STORE_FILE='/absolute/path/to/upload-keystore.jks'
export DARTNOW_ANDROID_UPLOAD_STORE_PASSWORD='…'
export DARTNOW_ANDROID_UPLOAD_KEY_ALIAS='upload'
export DARTNOW_ANDROID_UPLOAD_KEY_PASSWORD='…'
```

`android/key.properties` không còn được đọc: file nằm trong một checkout nên worktree và clone khác không có.

Sau đó build bản release:

```bash
cd app_flutter
../scripts/bin/flutter build appbundle --release --obfuscate --split-debug-info=build/app/outputs/symbols
```

*(R8/shrinkResources được bật sẵn trong `android/app/build.gradle.kts`; giữ lại thư mục `build/app/outputs/symbols` để symbolicate crash report nếu cần.)*

Nếu thiếu một trong 4 biến, Gradle sẽ dừng tại task `packageRelease` / `signReleaseBundle` với thông báo `"Release signing key missing"`.

## 3. CI (GitHub Actions)

`app_flutter/android/app/build.gradle.kts` đọc cùng 4 biến đó:

- `DARTNOW_ANDROID_UPLOAD_STORE_FILE`
- `DARTNOW_ANDROID_UPLOAD_STORE_PASSWORD`
- `DARTNOW_ANDROID_UPLOAD_KEY_ALIAS`
- `DARTNOW_ANDROID_UPLOAD_KEY_PASSWORD`

Trong GitHub Actions cho workflow phát hành, lưu file keystore dưới dạng base64 trong secret `DARTNOW_ANDROID_UPLOAD_KEYSTORE_B64`, giải mã ra `$RUNNER_TEMP/upload.jks` ở một step trước khi build, rồi truyền đường dẫn qua `DARTNOW_ANDROID_UPLOAD_STORE_FILE`:

```bash
echo "$DARTNOW_ANDROID_UPLOAD_KEYSTORE_B64" | base64 --decode > "$RUNNER_TEMP/upload.jks"
```

Lưu ý: job `release-guard` trong `.github/workflows/release.yml` (bấm tay, xem [RELEASE.md](RELEASE.md)) chỉ dùng một keystore tạm sinh tại chỗ (`$RUNNER_TEMP/ci-release-guard.jks`) để kiểm tra artifact release không chứa UI thanh toán giả (`be#25`), không dùng khoá phát hành thật.

## 4. Play App Signing

Khi phát hành qua Google Play, bật **Play App Signing** (mặc định cho app mới):

- Google giữ **app signing key** dùng để ký bản phân phối tới người dùng cuối.
- Team chỉ giữ **upload key** để ký AAB khi tải lên Play Console (nếu mất có thể xin reset qua Play Console).
- Thêm SHA-1 và SHA-256 của **cả hai** khoá (upload key và Play app-signing key) vào Firebase (`docs/FIREBASE-SETUP.md` bước 3) và thêm key hash của cả hai vào Facebook app.

## 5. Việc owner làm một lần

- [ ] Tạo upload key trên máy tin cậy và lưu trong password manager (không lưu trong git hay Drive chưa mã hoá):
  `keytool -genkeypair -v -keystore upload-keystore.jks -storetype JKS -alias upload -keyalg RSA -keysize 2048 -validity 10000`
- [ ] Khi tạo app trên Play Console, bật **Play App Signing** (mặc định cho app mới) và upload bằng upload key này.
- [ ] **Coi `debug.keystore` trong git là đã lộ**: không bao giờ upload bản ký bằng khoá này lên Play hay bất kỳ store nào. Nếu từng gửi APK ký bằng khoá này ra ngoài nhóm như bản "release", yêu cầu người test gỡ cài đặt vì APK dùng khoá công khai có thể cài đè lên nó.
- [ ] Thêm SHA-1/SHA-256 của upload key và Play app-signing key vào Firebase Android app (`com.thanhbk.photobooking`) và key hash của chúng vào Facebook app. Giới hạn Android API keys theo package name và các SHA-1 này (xem thêm `be#26`).
- [ ] Khi thêm workflow phát hành: tạo các GitHub Actions secrets `DARTNOW_ANDROID_UPLOAD_KEYSTORE_B64`, `DARTNOW_ANDROID_UPLOAD_STORE_PASSWORD`, `DARTNOW_ANDROID_UPLOAD_KEY_ALIAS` và `DARTNOW_ANDROID_UPLOAD_KEY_PASSWORD` trong environment chạy workflow đó, kèm required reviewers.
