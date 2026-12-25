// lib/data/partner/fake_partner_repository.dart
import 'dart:async';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_checkout.dart';
import 'package:photobooking/data/partner/partner_repository.dart';

/// Shared in-memory store for [FakePartnerRepository] so multiple users
/// (photographer and partner) can interact in tests.
class FakePartnerStore {
  final Map<String, PartnerProfile> profiles = {};
  final Map<String, PartnerLink> links = {};
  final Map<String, PartnerEarningsSummary> earnings = {};
  final Map<String, List<BookingPartyShare>> bookingShares = {};
  final Map<String, int> addonPrices = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();
  int _seq = 0;

  String nextId(String prefix) => '${prefix}_${++_seq}';

  void notify() {
    if (!_changes.isClosed) _changes.add(null);
  }

  void dispose() {
    _changes.close();
  }
}

/// In-memory [PartnerRepository] for tests and fake mode.
class FakePartnerRepository implements PartnerRepository {
  FakePartnerRepository({
    this.uid = 'u1',
    FakePartnerStore? store,
    DateTime Function()? clock,
  }) : store = store ?? FakePartnerStore(),
       _clock = clock ?? (() => DateTime.now().toUtc());

  final String uid;
  final FakePartnerStore store;
  final DateTime Function() _clock;
  PartnerException? failWith;

  void _checkError() {
    if (failWith != null) throw failWith!;
  }

  @override
  Future<PartnerProfile?> getMyProfile() async {
    _checkError();
    return store.profiles[uid];
  }

  @override
  Future<PartnerProfile> becomePartner({
    required PartnerKind kind,
    String? headline,
  }) async {
    _checkError();
    final now = _clock();
    final existing = store.profiles[uid];
    final profile = PartnerProfile(
      userId: uid,
      kind: kind,
      headline: headline,
      verified: existing?.verified ?? false,
      suspended: existing?.suspended ?? false,
      suspendedReason: existing?.suspendedReason,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    store.profiles[uid] = profile;
    store.notify();
    return profile;
  }

  @override
  Future<PartnerLink> invite({required String partnerId}) async {
    _checkError();
    if (partnerId == uid) {
      throw const PartnerException('invalid_argument', field: 'partnerId');
    }
    final now = _clock();
    final id = store.nextId('link');
    final partnerProfile = store.profiles[partnerId];
    final link = PartnerLink(
      id: id,
      photographerId: uid,
      partnerId: partnerId,
      partnerKind: partnerProfile?.kind,
      status: PartnerLinkStatus.invited,
      invitedAt: now,
      updatedAt: now,
    );
    store.links[id] = link;
    store.notify();
    return link;
  }

  @override
  Future<PartnerLink> respond({
    required String linkId,
    required bool accept,
  }) async {
    _checkError();
    final existing = store.links[linkId];
    if (existing == null) throw const PartnerException('not_found');
    if (existing.partnerId != uid) {
      throw const PartnerException('permission_denied');
    }
    if (existing.status != PartnerLinkStatus.invited) {
      throw const PartnerException('conflict');
    }
    final now = _clock();
    final updated = PartnerLink(
      id: existing.id,
      photographerId: existing.photographerId,
      partnerId: existing.partnerId,
      photographerName: existing.photographerName,
      photographerAvatarUrl: existing.photographerAvatarUrl,
      partnerName: existing.partnerName,
      partnerAvatarUrl: existing.partnerAvatarUrl,
      partnerKind: existing.partnerKind,
      status: accept ? PartnerLinkStatus.active : PartnerLinkStatus.declined,
      invitedAt: existing.invitedAt,
      respondedAt: now,
      updatedAt: now,
    );
    store.links[linkId] = updated;
    store.notify();
    return updated;
  }

  @override
  Future<void> end({required String linkId}) async {
    _checkError();
    final existing = store.links[linkId];
    if (existing == null) throw const PartnerException('not_found');
    if (existing.photographerId != uid && existing.partnerId != uid) {
      throw const PartnerException('permission_denied');
    }
    final now = _clock();
    store.links[linkId] = PartnerLink(
      id: existing.id,
      photographerId: existing.photographerId,
      partnerId: existing.partnerId,
      photographerName: existing.photographerName,
      photographerAvatarUrl: existing.photographerAvatarUrl,
      partnerName: existing.partnerName,
      partnerAvatarUrl: existing.partnerAvatarUrl,
      partnerKind: existing.partnerKind,
      status: PartnerLinkStatus.ended,
      invitedAt: existing.invitedAt,
      respondedAt: existing.respondedAt,
      endedAt: now,
      endedBy: uid,
      updatedAt: now,
    );
    store.notify();
  }

  @override
  Stream<List<PartnerLink>> watchLinks() {
    List<PartnerLink> snapshot() => [
      for (final l in store.links.values)
        if (l.photographerId == uid || l.partnerId == uid) l,
    ];
    return _watch(snapshot);
  }

  @override
  Future<List<PhotographerPartnerSummary>> listPhotographerPartners(
    String photographerId,
  ) async {
    _checkError();
    final out = <PhotographerPartnerSummary>[];
    for (final l in store.links.values) {
      if (l.photographerId != photographerId ||
          l.status != PartnerLinkStatus.active) {
        continue;
      }
      final profile = store.profiles[l.partnerId];
      if (profile == null || !profile.verified || profile.suspended) continue;
      out.add(
        PhotographerPartnerSummary(
          partnerId: l.partnerId,
          name: l.partnerName ?? l.partnerId,
          avatarUrl: l.partnerAvatarUrl,
          kind: profile.kind,
          headline: profile.headline,
          verified: profile.verified,
          tomatoPct: 100,
          reviewCount: 0,
        ),
      );
    }
    return out;
  }

  @override
  Stream<PartnerEarningsSummary> watchEarnings() {
    return _watch(() => store.earnings[uid] ?? PartnerEarningsSummary.empty);
  }

  @override
  Future<CancelPartnerLineResult> cancelPartnerLine({
    required String bookingId,
    required String partnerId,
    String? idempotencyKey,
  }) async {
    _checkError();
    final shares = store.bookingShares[bookingId];
    if (shares == null) throw const PartnerException('not_found');
    var refundAmount = 0;
    final nextShares = <BookingPartyShare>[];
    var found = false;
    for (final sh in shares) {
      if (sh.role == 'partner' && sh.partyId == partnerId) {
        found = true;
        refundAmount += sh.amountVnd;
        nextShares.add(
          BookingPartyShare(
            partyId: sh.partyId,
            role: sh.role,
            amountVnd: 0,
            status: 'cancelled',
          ),
        );
      } else {
        nextShares.add(sh);
      }
    }
    if (!found) throw const PartnerException('not_found');
    store.bookingShares[bookingId] = nextShares;
    store.notify();
    return CancelPartnerLineResult(
      refundAmount: refundAmount,
      shares: nextShares,
    );
  }

  @override
  Future<AddPartnerLineResult> addPartnerLine({
    required String bookingId,
    required String addonId,
    required int qty,
    required String method,
    String? idempotencyKey,
  }) async {
    _checkError();
    final unitPrice = store.addonPrices[addonId] ?? 100000;
    final amount = unitPrice * qty;
    final paymentId = store.nextId('pay');
    final now = _clock();
    return AddPartnerLineResult(
      paymentId: paymentId,
      amount: amount,
      checkout: BookingCheckout(
        paymentId: paymentId,
        method: PayMethod.fromCode(method) ?? PayMethod.bankQr,
        amount: amount,
        expiresAt: now.add(const Duration(minutes: 15)),
        transferCode: 'PT$paymentId',
        attempt: 1,
      ),
    );
  }

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    await for (final _ in store._changes.stream) {
      yield read();
    }
  }
}
