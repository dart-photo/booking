# app_flutter

Flutter client (Android first) for DartNow ("Đặt nhanh, chụp ngay, trả ảnh cấp tốc"; formerly "Cộng đồng nhiếp ảnh gia").
Spec: `../docs/superpowers/specs/2026-09-30-photography-marketplace-design.md` ·
Plan: `../docs/superpowers/plans/2026-09-30-flutter-foundation.md`.

## Setup (no admin rights)

Step-by-step guide for a new machine (Vietnamese): `../docs/SETUP.md`.

From the repo root, once per machine:

```bash
scripts/setup.sh            # Android SDK, Flutter SDK, fonts into the repo
source scripts/env.sh       # every new shell
# Firebase: add Android app com.thanhbk.photobooking in the console and put its
# google-services.json in app_flutter/android/app/ (gitignored). See ../docs/FIREBASE-SETUP.md
```

Then:

```bash
cd app_flutter
flutter pub get
dart run tool/gen_tokens.dart                            # theme from ../design-system/tokens.json
dart run build_runner build --delete-conflicting-outputs # freezed / json
flutter gen-l10n
flutter run                                              # or: flutter build apk --debug
```

Firebase setup (project, SHA‑1, sign-in providers; Auth, FCM and App Check): `../docs/FIREBASE-SETUP.md`.

`lib/firebase_options.dart` is gitignored. Recreate it from `android/app/google-services.json`
(fields `api_key`, `mobilesdk_app_id`, `project_number`, `project_id`, `storage_bucket`) or run
`flutterfire configure --project=time-96441 --platforms=android --android-package-name=com.thanhbk.photobooking`.

**Facebook login** needs `FACEBOOK_CLIENT_TOKEN` in the repo-root `.env` (copy `.env.example`;
Meta developer console → Settings → Advanced → Client token). Gradle injects it as
`@string/facebook_client_token`. Until it is set, the Facebook button shows the generic sign-in error.

## Tests

```bash
flutter analyze && flutter test
dart run tool/affected_test.dart origin/develop --run   # only the tests this branch can affect
```

On pull requests CI runs only the affected tests and falls back to all of them when unsure: [docs/testing/affected-tests.md](../docs/testing/affected-tests.md).

## Local backend (booking-be `docker compose`)

The only backend is the self-hosted API of booking-be; Firebase is Auth, FCM and App Check only (booking-be#60, be#27). Start the
stack in the booking-be checkout (the sibling `../booking-be`:
`git clone https://github.com/dart-photo/booking-be.git ../booking-be`):

```bash
(cd ../../booking-be && docker compose up --build -d)   # from app_flutter/; docker compose run --rm seed re-seeds
```

| Service | Port | Notes |
|---|---|---|
| API | 8787 | `BASE_URL` of the app |
| Auth emulator | 9099 | project `demo-nag`; accounts `<uid>@nag.test` / `nag_local_only` and the staff seed (`seed-password-1`), see booking-be `src/tools/auth-emulator-accounts.ts` |
| MinIO | 9000 | uploads (presigned URLs) |

Run the debug app against it (from `app_flutter/`). `BASE_URL` is required (the app stops at start-up without
it, and `BACKEND=firebase` is refused); `USE_EMULATORS=true` signs in through the Auth emulator:

| Target | Command |
|---|---|
| Android emulator | `flutter run --dart-define=BASE_URL=http://10.0.2.2:8787 --dart-define=USE_EMULATORS=true` |
| iOS Simulator | `flutter run --dart-define=BASE_URL=http://127.0.0.1:8787 --dart-define=USE_EMULATORS=true`; needs the iOS enablement plan first |
| Any Android device (AVD, Genymotion, USB/Wi-Fi phone) | `../scripts/adb-reverse.sh`, then `flutter run --dart-define=BASE_URL=http://127.0.0.1:8787 --dart-define=USE_EMULATORS=true --dart-define=EMULATOR_HOST=127.0.0.1` |

Only debug builds honour `USE_EMULATORS`; the app logs `Firebase: using the Auth emulator at <host>`.
`REAL_PAYMENTS=true` turns off the fake transfer UI in debug/profile builds; release builds always use real payments and never contain the fake UI (be#25, CI job `release-guard`).
When switching an installed app between the real Auth project and the emulator, clear its data first
(`adb shell pm clear com.thanhbk.photobooking`) so a cloud sign-in is not reused.

Backend tests run in the booking-be checkout (its `AGENTS.md`), e.g. `(cd ../../booking-be/packages/domain && npm test)`.

## Layout

| Folder | Holds |
|--------|-------|
| `lib/app` | `MyApp`, go_router config with auth/role redirects, tab specs |
| `lib/core` | theme generated from design tokens, shared widgets (EmptyState, StatusBadge, AppButton) |
| `lib/data` | models (freezed) and repositories: `Http*` adapters on the API + Fake for tests |
| `lib/features` | one folder per screen or flow: auth, onboarding, shell |
| `lib/l10n` | `app_vi.arb`, every user-visible string |
| `tool` | code generators (`gen_tokens.dart`) |

## Rules

- Riverpod controllers only; widgets never call repositories directly.
- Strings live in `lib/l10n/app_vi.arb`. Colors, spacing, radius and type sizes come from
  `lib/core/theme/tokens.g.dart`; regenerate after editing `design-system/tokens.json`.
- Every screen ships with an empty state and a widget test using the Fake repositories,
  checked at 320 and 430 logical px wide with text scale 1.3.
- Sibling boxes in one row share a height and grow with their content; long text wraps.
