// test/features/notifications/spot_notice_test.dart
//
// be#63: the two saved-spot notices. The copy mirrors booking-be
// `renderNotification` (packages/domain/src/notification_render.ts) word for
// word; the target `/spots/<spotId>` is allowlisted and each type has its own
// visual.
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/features/notifications/notification_targets.dart';
import 'package:photobooking/features/notifications/notification_visuals.dart';
import 'package:photobooking/features/notifications/spot_notice_copy.dart';
import 'package:photobooking/l10n/app_localizations_vi.dart';

void main() {
  final l = AppLocalizationsVi();

  test('spot_in_season names the spot, and how many more there are', () {
    final one = spotNoticeCopy(l, {
      'type': 'spot_in_season',
      'spotId': 's1',
      'name': 'Đồi chè Cầu Đất',
      'more': 0,
    });
    expect(one?.title, 'Đồi chè Cầu Đất vào mùa chụp đẹp');
    expect(
      one?.body,
      'Điểm bạn đã lưu hoặc theo dõi vừa vào mùa. Xem điểm để lên kế hoạch.',
    );
    final many = spotNoticeCopy(l, {
      'type': 'spot_in_season',
      'spotId': 's1',
      'name': 'Đồi chè Cầu Đất',
      'more': 2,
    });
    expect(many?.title, 'Đồi chè Cầu Đất và 2 điểm khác vào mùa chụp đẹp');
  });

  test('spot_weekend_providers counts the photographers', () {
    final one = spotNoticeCopy(l, {
      'type': 'spot_weekend_providers',
      'spotId': 's1',
      'name': 'Hồ Tây',
      'providers': 3,
      'more': 0,
    });
    expect(one?.title, '3 thợ nhận chụp tại Hồ Tây cuối tuần này');
    expect(one?.body, 'Xem lịch rảnh và đặt sớm để giữ chỗ.');
    final many = spotNoticeCopy(l, {
      'type': 'spot_weekend_providers',
      'spotId': 's1',
      'name': 'Hồ Tây',
      'providers': 5,
      'more': 1,
    });
    expect(
      many?.title,
      '5 thợ nhận chụp tại Hồ Tây và 1 điểm khác cuối tuần này',
    );
  });

  test('other types, or content without a name, have no spot copy', () {
    expect(spotNoticeCopy(l, {'type': 'pass_ready'}), isNull);
    expect(spotNoticeCopy(l, {'type': 'spot_in_season', 'more': 0}), isNull);
  });

  test('both notices open the spot and have their own visual', () {
    expect(safeTarget('/spots/ctr_spot_nha_tho'), '/spots/ctr_spot_nha_tho');
    final fallback = notificationVisualOf('something_new');
    for (final type in ['spot_in_season', 'spot_weekend_providers']) {
      final v = notificationVisualOf(type);
      expect(
        v.icon == fallback.icon && v.tone == fallback.tone,
        isFalse,
        reason: type,
      );
    }
  });
}
