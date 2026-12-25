// test/data/contracts/booking_contract_world.dart
import 'dart:convert';
import 'dart:io';

import 'package:photobooking/data/addons/service_addon.dart';

import 'contract_world.dart';

typedef WorldService = ({String id, int price, int durationMinutes});

/// The booking cluster of the contract world (`booking` block of
/// contract-world.json, #54), seeded in booking-be by `seedContractWorld`.
class BookingContractWorld {
  BookingContractWorld._(this._j);

  factory BookingContractWorld.load() => BookingContractWorld._(
    jsonDecode(File(contractWorldPath).readAsStringSync())
        as Map<String, dynamic>,
  );

  final Map<String, dynamic> _j;

  Map<String, dynamic> get _b => _j['booking'] as Map<String, dynamic>;

  String get customer => _j['customer'] as String;
  String get otherCustomer => _j['otherCustomer'] as String;
  String get photographer => 'ctr_photographer';
  String get studio => _b['studio'] as String;
  String get member => _b['member'] as String;
  String get collaborator => _b['collaborator'] as String;
  String get applicant => _b['applicant'] as String;
  String get organizer =>
      (_b['organizer'] as Map<String, dynamic>)['id'] as String;

  /// The spot the organizer manages.
  String get spotId =>
      ((_b['organizer'] as Map<String, dynamic>)['spot']
              as Map<String, dynamic>)['id']
          as String;

  /// The studio's open collaborator post (with one application of [applicant]).
  Map<String, dynamic> get recruitPost =>
      _b['recruitPost'] as Map<String, dynamic>;
  int get collaborationFee => _b['collaborationFee'] as int;

  /// `ctr_b_requested`: the customer's paid, not yet answered booking.
  String get requestedBooking => 'ctr_b_requested';
  String get draftBooking => 'ctr_b_draft';
  String get addonsBooking =>
      (_b['addonsBooking'] as Map<String, dynamic>)['id'] as String;
  String get studioBooking =>
      (_b['studioBooking'] as Map<String, dynamic>)['id'] as String;
  String get studioBookingDay =>
      (_b['studioBooking'] as Map<String, dynamic>)['day'] as String;
  Map<String, dynamic> get contact => _b['contact'] as Map<String, dynamic>;

  List<WorldService> get services => [
    for (final s
        in ((_j['photographers'] as Map<String, dynamic>)[photographer]
                as Map<String, dynamic>)['services']
            as List)
      (
        id: (s as Map<String, dynamic>)['id'] as String,
        price: s['price'] as int,
        durationMinutes: s['durationMinutes'] as int,
      ),
  ];

  /// The first package (1 000 000 ₫, 120 minutes).
  WorldService get service => services.first;

  List<Map<String, dynamic>> get addons => [
    for (final a in (_b['addons'] as List).cast<Map<String, dynamic>>()) a,
  ];

  List<Map<String, dynamic>> addonsOf(String providerId) => [
    for (final a in addons)
      if (a['providerId'] == providerId) a,
  ];

  Map<String, dynamic> addon(String id) =>
      addons.firstWhere((a) => a['id'] == id);

  AddonKind kindOf(String id) =>
      AddonKind.fromCode(addon(id)['kind'] as String)!;

  Map<String, dynamic> get priceRule => _b['priceRule'] as Map<String, dynamic>;
  Map<String, dynamic> get offDay => _b['offDay'] as Map<String, dynamic>;
  Map<String, dynamic> get entry => _b['entry'] as Map<String, dynamic>;
}
