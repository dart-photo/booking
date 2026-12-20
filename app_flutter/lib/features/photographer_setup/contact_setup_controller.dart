import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/location/area.dart';
import 'package:photobooking/data/location/area_catalog_repository.dart';
import 'package:photobooking/features/explore/location_controller.dart';
import 'package:photobooking/data/photographer/photographer_contact.dart';
import 'package:photobooking/data/content/provider_type.dart';
import 'package:photobooking/data/photographer/photographer_contact_providers.dart';
import 'package:photobooking/data/photographer/provider_providers.dart';
import 'package:photobooking/data/photographer/provider_repository.dart';
import 'package:photobooking/data/photographer/public_profile_providers.dart';

/// Saves S08.05. Its value turns true once the save went through.
class SetupContactController extends AsyncNotifier<bool> {
  @override
  bool build() => false;

  Future<void> save({
    required ServiceArea area,
    required ContactChannels channels,
    required ContactNumbers numbers,
    StudioAddressInput? studioAddress,
  }) async {
    final uid = ref.read(authRepositoryProvider).currentUser?.uid;
    if (uid == null) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      // A studio's address goes first: finishing is refused without it.
      if (studioAddress != null) {
        await ref
            .read(providerRepositoryProvider)
            .setStudioAddress(studioAddress);
        // The profile now has an address (and the studio type): drop the
        // cached read so the next screen sees it.
        ref.invalidate(photographerProfileProvider(uid));
      }
      await ref
          .read(photographerContactRepositoryProvider)
          .completeContactSetup(
            uid,
            area: area,
            channels: channels,
            numbers: numbers,
          );
      return true;
    });
  }
}

final setupContactControllerProvider =
    AsyncNotifierProvider.autoDispose<SetupContactController, bool>(
      SetupContactController.new,
    );

/// What the photographer saved before, to prefill the form when editing.
class ContactSetupDraft {
  const ContactSetupDraft({
    this.area,
    this.channels,
    this.numbers,
    this.providerType = ProviderType.individual,
    this.studioAddress,
    this.studioDistrict,
    this.areaOption,
    this.studioAreaOption,
  });
  final ServiceArea? area;
  final ContactChannels? channels;
  final ContactNumbers? numbers;

  /// Studio shows the address block; unknown (offline) reads as individual.
  final ProviderType providerType;
  final StudioAddressInput? studioAddress;

  /// The public district on the profile, when the private address is unread.
  final String? studioDistrict;

  /// The catalogue areas behind [area] and [studioAddress] (be#66); null when
  /// the saved city matches none (an old free-text city the user confirms).
  final AreaOption? areaOption;
  final AreaOption? studioAreaOption;
}

/// The catalogue area of a saved city: by code, else by the one it names.
Future<AreaOption?> _areaOf(
  AreaCatalogRepository repo,
  String? code,
  String? city,
) async {
  try {
    if (code != null && code.isNotEmpty) {
      final byCode = await repo.byCode(code);
      if (byCode != null) return byCode;
    }
    if (city != null && city.trim().isNotEmpty) return await repo.resolve(city);
  } on Object {
    // Offline: the field starts with the old text, to be picked again.
  }
  return null;
}

final contactSetupPrefillProvider =
    FutureProvider.autoDispose<ContactSetupDraft>((ref) async {
      final uid = ref.read(authRepositoryProvider).currentUser?.uid;
      if (uid == null) return const ContactSetupDraft();
      final repo = ref.read(photographerContactRepositoryProvider);
      final catalog = ref.read(areaCatalogRepositoryProvider);
      final area = await repo.watchServiceArea(uid).first;
      final channels = await repo.watchChannels(uid).first;
      final numbers = await repo.watchNumbers(uid).first;
      // The type must be known: a studio without its address block could
      // not finish, and a guess would hide it. A failed read is an error.
      final p = await ref.read(publicProfileRepositoryProvider).load(uid);
      final type = p?.summary.providerType ?? ProviderType.individual;
      final district = p?.summary.studioDistrict;
      StudioAddressInput? address;
      if (type == ProviderType.studio) {
        try {
          address = await ref
              .read(providerRepositoryProvider)
              .myStudioAddress(uid);
        } catch (_) {
          // Nothing saved readable: the fields start empty.
        }
      }
      return ContactSetupDraft(
        area: area,
        channels: channels,
        numbers: numbers,
        providerType: type,
        studioAddress: address,
        studioDistrict: district,
        areaOption: await _areaOf(catalog, area?.areaCode, area?.city),
        studioAreaOption: address == null
            ? null
            : await _areaOf(catalog, address.areaCode, address.city),
      );
    });
