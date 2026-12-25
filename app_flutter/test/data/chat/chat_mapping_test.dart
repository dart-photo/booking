import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/booking/booking_status.dart';
import 'package:photobooking/data/chat/chat.dart';

void main() {

  group('ChatThread.fromFirestore', () {

    test('equality and hashCode match for identical values', () {
      const t1 = ChatThread(
        id: 't1',
        kind: ChatKind.inquiry,
        customerId: 'c1',
        photographerId: 'p1',
      );
      const t2 = ChatThread(
        id: 't1',
        kind: ChatKind.inquiry,
        customerId: 'c1',
        photographerId: 'p1',
      );
      expect(t1, equals(t2));
      expect(t1.hashCode, equals(t2.hashCode));
    });
  });

  group('booking status and closed inquiries', () {

    test('bookingStatusValue parses known codes and is null otherwise', () {
      ChatThread t(String? s) => ChatThread(
        id: 'c',
        kind: ChatKind.booking,
        customerId: 'c1',
        photographerId: 'p1',
        bookingStatus: s,
      );
      expect(t('accepted').bookingStatusValue, BookingStatus.accepted);
      expect(t('reviewed').bookingStatusValue, BookingStatus.reviewed);
      expect(t('someday').bookingStatusValue, isNull);
      expect(t(null).bookingStatusValue, isNull);
    });

    test('isClosedInquiryAt matches the domain rule', () {
      final now = DateTime.utc(2026, 10, 20, 12);
      ChatThread chat(
        ChatKind kind, {
        DateTime? lastMessageAt,
        DateTime? createdAt,
      }) => ChatThread(
        id: 'c',
        kind: kind,
        customerId: 'c1',
        photographerId: 'p1',
        lastMessageAt: lastMessageAt,
        createdAt: createdAt,
      );
      final cases = [
        (
          'inquiry 13 d 23 h → open',
          chat(
            ChatKind.inquiry,
            lastMessageAt: now.subtract(const Duration(days: 13, hours: 23)),
          ),
          false,
        ),
        (
          'inquiry 14 d → closed',
          chat(
            ChatKind.inquiry,
            lastMessageAt: now.subtract(const Duration(days: 14)),
          ),
          true,
        ),
        (
          'inquiry one ms before 14 d → open',
          chat(
            ChatKind.inquiry,
            lastMessageAt: now.subtract(
              const Duration(days: 14) - const Duration(milliseconds: 1),
            ),
          ),
          false,
        ),
        (
          'no message + createdAt 15 d → closed',
          chat(
            ChatKind.inquiry,
            createdAt: now.subtract(const Duration(days: 15)),
          ),
          true,
        ),
        (
          'booking chat → never',
          chat(
            ChatKind.booking,
            lastMessageAt: now.subtract(const Duration(days: 60)),
          ),
          false,
        ),
      ];
      for (final (name, thread, closed) in cases) {
        expect(thread.isClosedInquiryAt(now), closed, reason: name);
      }
      expect(inquiryCloseDays, 14);
    });
  });

  group('ChatMessage.fromFirestore', () {

    test('equality and hashCode match for identical messages', () {
      final now = DateTime(2026, 10, 3, 10, 0, 0);
      final m1 = ChatMessage(
        id: 'm1',
        type: MessageType.text,
        body: 'test',
        createdAt: now,
      );
      final m2 = ChatMessage(
        id: 'm1',
        type: MessageType.text,
        body: 'test',
        createdAt: now,
      );
      expect(m1, equals(m2));
      expect(m1.hashCode, equals(m2.hashCode));
    });
  });

  group('RescheduleProposal & SystemPayload mapping', () {
    test('RescheduleProposal toMap and fromMap round trip', () {
      const prop = RescheduleProposal(
        day: '2026-10-25',
        start: '09:00',
        end: '11:00',
        byRole: 'photographer',
      );
      final map = prop.toMap();
      final restored = RescheduleProposal.fromMap(map);
      expect(restored, equals(prop));
      expect(restored.hashCode, equals(prop.hashCode));
    });

    test('SystemPayload toMap and fromMap round trip', () {
      final now = DateTime(2026, 10, 3, 12, 0, 0);
      final payload = SystemPayload(
        kind: 'reschedule_proposal',
        status: 'pending',
        proposal: const RescheduleProposal(
          day: '2026-10-25',
          start: '09:00',
          end: '11:00',
          byRole: 'customer',
        ),
        answer: 'accepted',
        answeredBy: 'p1',
        answeredAt: now,
      );

      final map = payload.toMap();
      final restored = SystemPayload.fromMap(map);
      expect(restored.kind, payload.kind);
      expect(restored.status, payload.status);
      expect(restored.proposal, equals(payload.proposal));
      expect(restored.answer, payload.answer);
      expect(restored.answeredBy, payload.answeredBy);
      expect(restored.answeredAt?.toIso8601String(), now.toIso8601String());
      expect(restored, equals(payload));
      expect(restored.hashCode, equals(payload.hashCode));
    });
  });
}
