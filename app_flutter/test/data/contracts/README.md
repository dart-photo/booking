# Contract snapshot of the self-hosted backend

`openapi.yaml` is a copy of `api/openapi.bundled.yaml` (the merged file of `api/paths/` and `api/schemas/` since be#48) and `contract-world.json` is a copy of `test/fixtures/contract-world.json` in the backend repository
https://github.com/dart-photo/booking-be (the former `services/api/` of this repo).

- `test/data/http/openapi_drift_test.dart` checks the hand-written HTTP client against `openapi.yaml`.
- `contract_world.dart` reads `contract-world.json`, the fixture world the backend seeds with
  `npm run seed:contract`; `selfhosted_contracts_test.dart` runs against that stack.

When the backend contract changes, copy both files again and make the app follow.

`day_pricing_cases.json` is a copy of `packages/domain/test/fixtures/day_pricing_cases.json` in the same
repository; `test/data/pricing/price_rules_test.dart` runs every section of it against the Dart port
(`lib/core/lunar.dart`, `lib/data/pricing/price_rules.dart`). Copy it again when it changes.

`../../fixtures/contact_filter_cases.json` is a copy of `packages/domain/test/fixtures/contact_filter_cases.json` in the same
repository (be#84); `test/core/contact_filter_test.dart` runs every row against `lib/core/contact_filter.dart`. Copy it again
when it changes.

`config.json` is a copy of `test/fixtures/config-snapshot.json` in the backend repository, the exact
`GET /v1/config` response on the seeded test database (be#65). `test/flutter_test_config.dart` loads it as
`AppConfig.current` before every test file, so tests see the server's banks, limits, areas, taxonomy, upload
limits and money policy without a network; `openapi_drift_test.dart` checks it against the `AppConfig` schema.
Copy it again when it changes.

`upload-policy.json` is a copy of `test/fixtures/upload-policy.json` in the backend repository;
`test/data/media/image_purpose_sync_test.dart` verifies `ImagePurpose` stays in sync with it. Copy it again
when it changes.

`chat_contract.dart` and `notification_contract.dart` (#58) read the `chats` block of `contract-world.json` and run
against the Fake and, with `--tags selfhosted`, the HTTP adapters. Their last cases change the world (a message sent,
the booking chat marked read, the inbox marked read): seed it again before another run.

`booking_contract.dart`, `addon_contract.dart`, `price_rule_contract.dart`, `availability_contract.dart` and `pass_contract.dart`
(#54) read the `booking` block of `contract-world.json` (`booking_contract_world.dart`) and run against the Fake
(`fake_booking_cluster_harness.dart` seeds the fakes and models what the server decides by caller) and, with
`--tags selfhosted`, the HTTP adapters. The booking cases move `ctr_b_requested` along and add paid studio bookings on
future days (the world's own booking days pass), the pass case scans the entry pass: seed again before another run
(`docker compose run --rm api node dist/tools/seed-contract.js`). The world's customer gets a phone from the HTTP harness,
because booking needs one. Run only these: `--name "(Booking|Addon|PriceRule|Availability|Pass)Repository contract"`.

`studio_contract.dart`, `collab_contract.dart`, `recruit_contract.dart`, `organizer_contract.dart` and `spot_schedule_contract.dart` (#54 Task 20) read the same
`booking` block (studio `ctr_studio`, member, collaborator, applicant, the recruit post, the organizer and its spot) and run against the Fake
(`fake_studio_cluster_harness.dart`) and, with `--tags selfhosted`, the HTTP adapters. Run only these:
`--name "(Studio|Collab|Recruit|Organizer)Repository contract|SpotRepository schedule contract"`. The studio case makes `ctr_applicant` join the studio and leave
again, which starts the 3-day cooldown the seed does not clear: before another run delete that row
(`docker compose exec db psql -U nag -d nag -c "delete from studio_members where member_id='ctr_applicant'; update photographers set studio_cooldown_until=null where user_id='ctr_applicant'"`). The collab offer case books a paid studio
booking and hands it to `ctr_collab`; the recruit case opens, applies to, withdraws from and closes a post (daily post actions are 5 and the seed does not reset them: set `post_actions=0, post_actions_day=null` of `ctr_studio` in `recruit_counters` after a few runs);
the schedule case opens and cancels a schedule on a free future day. Uploads (avatar, claim proofs) are covered by the adapter tests over mock_api.


`delivery_contract.dart`, `review_contract.dart`, `dispute_contract.dart` and `support_contract.dart` (#55) read the `delivery` block of
`contract-world.json` (`DeliveryWorld` in `contract_world.dart`) and run against the Fake (`fake_delivery_cluster_harness.dart`: for delivery a viewer
model of what the server decides by caller, over `FakeDeliveryRepository` and `FakeBookingRepository`) and, with `--tags selfhosted`, the HTTP adapters.
Run only these:
`--name "(Delivery|Review|Dispute|Support)Repository contract"`. The delivery case uploads three real samples as the photographer (the stack's object store
and its watermark job; the server takes at least three per round) and submits the shot-late booking; the next case approves the delivered booking; the
review case reviews the booking with the open dispute; the dispute case opens a dispute on the approved booking. The seed inserts those rows once and does not
undo what a run did: seed again (fresh volumes: `docker compose down -v` then `up`) before another run. The support case sends as a new user each time and
needs no re-seed.

`event_contract.dart`, `event_chat_contract.dart` and `event_timeline_contract.dart` (#56) read the `events` block of
`contract-world.json` (`EventWorld` in `contract_world.dart`) and run against the Fake (`fake_event_cluster_harness.dart`: a viewer model of
what the server decides by caller, over `FakeEventRepository` and the chat and timeline fakes) and, with `--tags selfhosted`, the HTTP adapters.
Run only these:
`--name "(Event|EventChat|EventTimeline)Repository contract"`. They need no new seed before another run: each case publishes its own event as
`ctr_photographer` (a day of its own, chosen from the clock, with the sample photo as cover), buys and cancels a ticket of the seeded priced event, adds
a message and an announcement to the seeded free event's chat and shares to the seeded completed event. The world's customer has a contact, so a paid
registration works; the case settles the payment through the stack's fake gateway (`confirmFake`). The HTTP suites need the stack's object store (cover
and share photos) and the worker.

`instant_contract.dart` (#57) reads the `instant` block of `contract-world.json` (price list, the customer's cancelled request
`ctr_instant_cancelled`) and runs against the HTTP adapter only (`--tags selfhosted`; the fake has no server to agree with). Its cases read the world and create then cancel one request of their own (nothing stays active), so they can run again without seeding. Run only these: `--name "InstantRepository contract"`. The fake's own unit cases (`fake_instant_repository_test.dart`) stay on the fake: they test the fake, not a server.

`job_contract.dart` (#57) reads the two seeded jobs of the same block (`ctr_job_hn`, open to all with An's quote of 1 800 000; `ctr_job_hue`, artists only, Dũng is the artist) and runs against the HTTP adapter only (`--tags selfhosted`). Its cases read who sees what (An, Dũng, Cúc, the customer) and run one round trip that leaves the world as it was: Dũng (`ctr_collab`, a Hà Nội artist) submits a quote on the Hà Nội job and withdraws it; a withdrawn quote can be submitted again, so it runs any number of times. Cúc cannot take the round trip: her service area is TP.HCM, so a quote on the Hà Nội job is `not_eligible` for her. Run only these: `--name "JobRepository contract"`.

`checkin_contract.dart` (be#64) reads the `content` block (posts at spots are the photographer's check-ins, one at the hidden spot; `checkinSettings`) and runs against the Fake (`fakeCheckinRepos`, seeded the way the server seeds) and, with `--tags selfhosted`, the HTTP adapter. It only reads (density cells and spots, both timelines, the settings), so it runs again without a new seed. Run only these: `--name "CheckinRepository contract"`.

`viewpoints_contract.dart` (#362) reads the `viewpoints` block of `contract-world.json` (`ViewpointWorld`) and runs with
`--tags selfhosted` against a stack with `MFA_DEV_BYPASS=1`. Its create and update cases add rows: seed again to re-run.
