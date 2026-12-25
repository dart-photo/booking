// test/features/partner/partner_screens_test.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/addons/service_addon.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_providers.dart';
import 'package:photobooking/data/booking/booking_repository.dart';
import 'package:photobooking/data/booking/booking_status.dart';
import 'package:photobooking/data/partner/fake_partner_repository.dart';
import 'package:photobooking/data/partner/partner.dart';
import 'package:photobooking/data/partner/partner_providers.dart';
import 'package:photobooking/features/booking/booking_day_price.dart';
import 'package:photobooking/features/booking/booking_flow_state.dart';
import 'package:photobooking/features/booking/widgets/addon_pick_block.dart';
import 'package:photobooking/features/booking/widgets/booking_party_shares_block.dart';
import 'package:photobooking/features/partner/partner_links_screen.dart';
import 'package:photobooking/features/partner/partner_profile_screen.dart';
import 'package:photobooking/l10n/app_localizations.dart';

import '../../support/booking_fixtures.dart';

Widget _host({
  required Widget child,
  required Brightness brightness,
  double width = 390,
  double textScale = 1.0,
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: Size(width, 844),
      textScaler: TextScaler.linear(textScale),
    ),
    child: MaterialApp(
      locale: const Locale('vi'),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: brightness == Brightness.dark
          ? buildDarkTheme()
          : buildLightTheme(),
      home: child,
    ),
  );
}

void main() {
  group('S04.01 partner add-on lines', () {
    testWidgets('shows partner attribution and includes amount in CTA total', (
      tester,
    ) async {
      final now = DateTime.utc(2026, 12, 11);
      final partnerAddon = ServiceAddon(
        id: 'addon-partner-1',
        providerId: 'partner-1',
        kind: AddonKind.makeup,
        name: 'Trang điểm cô dâu',
        price: 500000,
        unit: AddonUnit.perBooking,
        maxQty: 1,
        active: true,
        createdAt: now,
        updatedAt: now,
        partnerId: 'partner-1',
        partnerName: 'Lan Makeup',
        partnerTomatoPct: 96,
        partnerReviewCount: 12,
      );

      final picks = <String, int>{};
      late AppLocalizations l10n;

      await tester.pumpWidget(
        _host(
          brightness: Brightness.dark,
          child: StatefulBuilder(
            builder: (context, setState) {
              l10n = context.l10n;
              final flowState = BookingFlowState(
                step: BookingStep.service,
                serviceId: 'pkg-1',
                priceVnd: 1500000,
                addons: [partnerAddon],
                picks: Map.of(picks),
              );
              return Scaffold(
                body: Column(
                  children: [
                    AddonPickBlock(
                      addons: [partnerAddon],
                      picks: picks,
                      onQty: (id, qty) => setState(() {
                        if (qty == 0) {
                          picks.remove(id);
                        } else {
                          picks[id] = qty;
                        }
                      }),
                    ),
                    AppButton.primary(
                      continueLabel(l10n, flowState),
                      onPressed: () {},
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('addon-addon-partner-1-partner')), findsOneWidget);
      expect(find.textContaining('Lan Makeup'), findsOneWidget);
      expect(find.textContaining('96%'), findsOneWidget);
      expect(find.textContaining('1.500.000'), findsOneWidget);

      await tester.tap(find.byKey(const Key('addon-addon-partner-1-check')));
      await tester.pumpAndSettle();

      expect(find.textContaining('2.000.000'), findsOneWidget);
    });
  });

  group('S05.02 per-party shares and partner line cancel', () {
    testWidgets('lists shares and updates to cancelled after confirmation', (
      tester,
    ) async {
      final store = FakePartnerStore();
      final repo = FakePartnerRepository(store: store, uid: 'cust-1');
      final initialBooking = makeTestBooking(
        id: 'b-partner-1',
        customerId: 'cust-1',
        photographerId: 'photo-1',
        status: BookingStatus.upcoming,
      ).copyWith(
        addons: const [
          BookingAddonLine(
            addonId: 'a1',
            kind: AddonKind.makeup,
            name: 'Trang điểm cô dâu',
            unit: AddonUnit.perBooking,
            unitPrice: 500000,
            qty: 1,
            amount: 500000,
            partnerId: 'partner-1',
            partnerName: 'Lan Makeup',
          ),
        ],
        shares: const [
          BookingPartyShare(
            partyId: 'photo-1',
            role: 'photographer',
            amountVnd: 1500000,
          ),
          BookingPartyShare(
            partyId: 'partner-1',
            role: 'partner',
            amountVnd: 500000,
          ),
        ],
      );

      var currentBooking = initialBooking;
      store.bookingShares[currentBooking.id] = currentBooking.shares;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            partnerRepositoryProvider.overrideWithValue(repo),
            bookingProvider('b-partner-1').overrideWith(
              (ref) => Stream.value(currentBooking),
            ),
          ],
          child: _host(
            brightness: Brightness.dark,
            child: Consumer(
              builder: (context, ref, _) {
                final b =
                    ref.watch(bookingProvider('b-partner-1')).value ??
                    currentBooking;
                return Scaffold(
                  body: SingleChildScrollView(
                    child: BookingPartySharesBlock(
                      booking: b,
                      role: BookingRole.customer,
                      viewerUid: 'cust-1',
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('party-share-photo-1')), findsOneWidget);
      expect(find.byKey(const Key('party-share-partner-1')), findsOneWidget);
      expect(find.text('1.500.000₫'), findsOneWidget);
      expect(find.text('500.000₫'), findsOneWidget);

      await tester.tap(find.byKey(const Key('cancel-partner-share-partner-1')));
      await tester.pumpAndSettle();

      // Confirmation sheet appears; confirm cancellation.
      currentBooking = currentBooking.copyWith(
        shares: const [
          BookingPartyShare(
            partyId: 'photo-1',
            role: 'photographer',
            amountVnd: 1500000,
          ),
          BookingPartyShare(
            partyId: 'partner-1',
            role: 'partner',
            amountVnd: 0,
            status: 'cancelled',
          ),
        ],
      );
      await tester.tap(find.text('Xác nhận huỷ'));
      await tester.pumpAndSettle();

      expect(find.text('Đã huỷ · hoàn tiền'), findsOneWidget);
    });
  });

  group('S08.11 & S08.12 layout at 320dp and 1.3x text scale', () {
    for (final brightness in [Brightness.dark, Brightness.light]) {
      testWidgets('S08.11 fits 320dp and 1.3x (${brightness.name})', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        final store = FakePartnerStore();
        final partnerRepo = FakePartnerRepository(
          store: store,
          uid: 'partner-1',
        );
        await partnerRepo.becomePartner(
          kind: PartnerKind.makeup,
          headline: 'Trang điểm cô dâu',
        );
        final photoRepo = FakePartnerRepository(
          store: store,
          uid: 'photo-1',
        );
        await photoRepo.invite(partnerId: 'partner-1');

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              partnerRepositoryProvider.overrideWithValue(partnerRepo),
            ],
            child: _host(
              brightness: brightness,
              width: 320,
              textScale: 1.3,
              child: const PartnerProfileScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PartnerProfileScreen), findsOneWidget);
        expect(find.byKey(const Key('partner-save-profile')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('S08.12 fits 320dp and 1.3x (${brightness.name})', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        final store = FakePartnerStore();
        final partnerRepo = FakePartnerRepository(
          store: store,
          uid: 'partner-1',
        );
        await partnerRepo.becomePartner(kind: PartnerKind.transport);
        final photoRepo = FakePartnerRepository(
          store: store,
          uid: 'photo-1',
        );
        await photoRepo.invite(partnerId: 'partner-1');

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              partnerRepositoryProvider.overrideWithValue(photoRepo),
            ],
            child: _host(
              brightness: brightness,
              width: 320,
              textScale: 1.3,
              child: const PartnerLinksScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PartnerLinksScreen), findsOneWidget);
        expect(find.byKey(const Key('partner-links-invite')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
