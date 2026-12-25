// lib/data/photographer/http_photographer_contact_repository.dart
import 'dart:async';

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/photographer/photographer_contact.dart';
import 'package:photobooking/data/photographer/photographer_contact_repository.dart';

/// PhotographerContactRepository over the self-hosted API.
class HttpPhotographerContactRepository
    implements PhotographerContactRepository {
  HttpPhotographerContactRepository({required this.api, this.channel});
  final ApiClient api;
  final RealtimeChannel? channel;

  Future<T?> _orNull<T>(String path, T Function(Object?) read) async {
    try {
      return read(await api.get(path));
    } on ApiException catch (e) {
      if (e.code == 'not_found') return null;
      rethrow;
    }
  }

  Future<ContactChannels?> getContactChannels(String photographerId) =>
      _orNull(ApiPaths.contactChannels(photographerId), channelsFromJson);

  Future<ContactNumbers?> getContactNumbers(String photographerId) =>
      _orNull(ApiPaths.contactNumbers(photographerId), numbersFromJson);

  Future<ServiceArea?> getServiceArea(String photographerId) =>
      _orNull(ApiPaths.serviceArea(photographerId), areaFromJson);

  @override
  Stream<ContactChannels?> watchChannels(String photographerId) =>
      watchQuery<ContactChannels?>(
        topics: ['photographer:$photographerId'],
        fetch: () => getContactChannels(photographerId),
        channel: channel,
      );

  /// Owner only: anyone else gets an ApiException('permission_denied') event.
  @override
  Stream<ContactNumbers?> watchNumbers(String photographerId) =>
      watchQuery<ContactNumbers?>(
        topics: ['photographer:$photographerId:private'],
        fetch: () => getContactNumbers(photographerId),
        channel: channel,
      );

  @override
  Stream<ServiceArea?> watchServiceArea(String photographerId) =>
      watchQuery<ServiceArea?>(
        topics: ['photographer:$photographerId'],
        fetch: () => getServiceArea(photographerId),
        channel: channel,
      );

  /// One PUT; the server writes area, flags, numbers and onboardingComplete
  /// in one transaction.
  @override
  Future<void> completeContactSetup(
    String uid, {
    required ServiceArea area,
    required ContactChannels channels,
    required ContactNumbers numbers,
  }) async {
    await api.put(
      ApiPaths.contactSetup(uid),
      contactSetupBody(area: area, channels: channels, numbers: numbers),
    );
  }

  void dispose() {}
}
