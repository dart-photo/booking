# Ledger · be#84 image contact scan and the violation ladder

Plan: in issue dart-photo/booking-be#84 (plan-in-issue). Spec: `docs/superpowers/specs/2026-12-01-image-contact-scan-design.md`.
Branch `plan/be84-phase-2-quet-thong-tin-lien-he-trong-anh` in booking and booking-be.

## What was already on develop

The combined booking-be PR #122 (be#82, be#75, be#83, be#81, be#84, be#67) landed most of Tasks 1–6: domain rules
(`contact_filter.ts`, `contact_violation.ts`, `IMAGE_PURPOSES[p].contactScan`), migration
`1797300000001_moderation_contact_scan.sql`, stores in `src/platform/moderation/`, the Vision/fake/off scanners and
the QR decoder, the scan step and `media.rescan`, the `imageScan` config and the four moderation routes. This unit
did only what was missing.

## Rulings

1. **Shared case table.** `packages/domain/test/fixtures/contact_filter_cases.json` (34 rows, `{text, lines?, expect,
   note}`) is the single table; the app copies it to `app_flutter/test/fixtures/` (documented in
   `test/data/contracts/README.md`). Spoken-digit words use letter-aware boundaries; `\btư\b` never matched before.
2. **`chatId` on `createFile`** (the be#137 comment). Required for purpose `chat`, refused for other purposes; an
   unknown chat or a non-member is `permission_denied`. Chat ids are `string 1..160`, not `Id` (they look like
   `<customer>_<photographer>`). The lock is read once at upload time and stored as the initial `scan_status`
   (`pending` = scan, `not_required` = skip): `booking` chats follow `bookingContactUnlocked`; `inquiry` and `group`
   are locked unless their customer has a contact-unlocked booking with the studio/photographer; `collab` is not
   locked (no customer); `event_group` is locked. The app's event chat sends `event_<id>`.
3. **`upload_suspended`** is 403 with `details.until` (ISO). The suspension check runs before the chat checks.
4. **Scanner wiring.** The worker builds the scanner from `IMAGE_SCAN`; `off` never scans (`not_required`) and
   `media.rescan` returns early. Flagged raw keys and blocked keys are deleted after commit (`media.delete`, be#121).
5. **Notices.** Platform code cannot import modules, so `recordViolation` calls a registered `ViolationNotifier`
   (`installViolationNotifier()` in the worker and the API); without one a violation is recorded silently. Dedupe
   per violation id. Types: `contact_violation` (level reminder | warning | upload_suspended | orders_paused |
   staff_review), `violation_voided`, `violation_upheld`; target `/settings/violations`. They are not "critical".
6. **Provider role** for level 4 = `users.role = photographer` or an approved organizer business (`penaltyRoleOf`).
7. **Level 5** does not use `staff_flags` (poaching-only: NOT NULL photographer/customer, FK to photographers). Those
   users appear in the S23.24 queue as kind `contact_repeat` (informational, no decision).
8. **Void re-upload.** Violations keep `image_sha256` (migration `1797420000004`); a void sets the cache row of that
   hash to `clean`, so the same image passes for the cache lifetime (30 days), not strictly once.
9. **`unchecked_final` decisions** go through `decideViolation` with the file id: uphold blocks the file and records a
   violation (200), void marks it clean (204).
10. **Orders paused** is read by `PgProviderOrderGate` from `user_penalties`; discovery (`DISCOVERABLE`) and instant
    candidates exclude paused providers. The gate compares with real time (the deps carry a clock, not `now`).
11. **Credentials file** is not mounted by `compose.prod.yml` (an unset path would be an invalid mount);
    `deploy/README.md` §8 documents a `compose.override.yml` mount.

## Deferred

- be#18: text violations (`recordViolation(source: 'text')`) when chat text filtering is decided.
- S23.24: no "Đã xử lý" tab, penalty level column, before/after preview or text bounding box (the API does not
  return them); no sidebar count badge. Dashboard e2e menu specs (`roles.spec.ts`, `team.spec.ts`) were already stale.
- App: the chat shows a snackbar and drops the failed bubble instead of the mock's in-bubble notice; avatar/cover use
  the snackbar; "Xem quy định" opens `/help`; S20.03 rows read "Ảnh · {kind}" (the API gives no place); the organizer
  apply avatar still maps a refusal to a generic error.
- Appeals have no image to show: a flagged image is deleted at once (spec §4.2), so `imageUrl` is null.
- Owner steps V1–V3 (Google Cloud project, data terms, lawyer) before `IMAGE_SCAN=vision`.
- Pre-existing booking-be test failures (same on develop): `system-media-url` (2), `booking-live` studio avatar (1),
  `delivery-account-hooks` purge count (1).
