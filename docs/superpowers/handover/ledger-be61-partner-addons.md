# Handover Ledger: `be#61` · Partner add-on services

- **Issue:** [dart-photo/booking-be#61](https://github.com/dart-photo/booking-be/issues/61)
- **Branch:** `plan/be61-partner-addons` (in both `dart-photo/booking-be` and `dart-photo/booking`)
- **Spec:** [2026-12-07-partner-addons-design.md](../specs/2026-12-07-partner-addons-design.md)

## Confirmed Rulings & Owner Answers (2026-12-07)

1. **Q1(a) Independent partner registration:** Partners can register/update their profile (`PUT /v1/partners/me`), verify (S21), and configure add-ons matching their `partner_profiles.kind` before any photographer link; customers only book partner add-ons through an active `partner_links` row.
2. **Q2(b) Shared `platformFeeBp` & per-share tax:** Partner shares use `DEFAULT_PAYOUT_POLICY.feeBp.partner` (0 bp, shared policy) and individual withholding tax (7%) computed per share via `payoutLinesForShares`.
3. **Q3(c) Partner liability:** Partner line cancellation (`cancelPartnerLine`) refunds that partner's share (100% on partner/staff cancel; S05.03 table on customer cancel) while leaving the photographer's and other partners' shares intact; partner tomato/brick reviews (`subject_type = 'partner'`) are isolated to the partner's own `photographers` stats.
4. **Q4(d) Two-milestone payout schedule:** Partner shares follow the booking's `shoot` (+24h) and `delivery` (+48h) milestones via `releaseMilestoneShares`, with Milestone 1 rounding remainder assigned to the photographer share and Milestone 2 settling exact remainders. Single-share Phase 1 bookings produce byte-identical ledger entries.

## Deferred / Cross-unit Notes

- **`quotes` table / `be#57`:** `quote_addons` in `1796700000001_booking_partner_core.sql` guards `fk_quote_addons_quote` with `to_regclass('public.quotes') is not null` because `be#57` was still open on `develop`. Once `be#57` lands, `/v1/jobs/{jobId}/quotes` can wire `quote_addons` without another migration.
- **Staff partner dashboard screen:** `suspendPartner` / `unsuspendPartner` endpoints are live behind `staffGate('verification.review')`; dashboard UI for partner suspension can be wired in `apps/dashboard` once `be#59` lands.
- **Physical device E2E (`docker compose up` + `BACKEND=selfhosted`):** Deferred to manual device verification.
