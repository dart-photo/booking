import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/photographer/http_photographer_intro_repository.dart';
import 'package:photobooking/data/photographer/http_service_package_repository.dart';
import 'package:photobooking/data/photographer/photographer_intro.dart';
import 'package:photobooking/data/photographer/service_package.dart';

final photographerIntroRepositoryProvider =
    Provider<PhotographerIntroRepository>(
      (ref) => HttpPhotographerIntroRepository(ref.watch(apiClientProvider)),
    );

final servicePackageRepositoryProvider = Provider<ServicePackageRepository>(
  (ref) => HttpServicePackageRepository(ref.watch(apiClientProvider)),
);

/// The signed-in photographer's own intro (S09.01 setup card). Own-profile
/// data, the one kind of listener allowed to live as long as the tab shell.
final myIntroProvider = StreamProvider.autoDispose<PhotographerIntro?>((ref) {
  final uid = ref.watch(authRepositoryProvider).currentUser?.uid;
  if (uid == null) {
    return Stream.value(null);
  }
  return ref.watch(photographerIntroRepositoryProvider).watch(uid);
});

/// The signed-in photographer's packages, while S08.01 step 2 is open.
final myPackagesProvider = StreamProvider.autoDispose<List<ServicePackage>>((
  ref,
) {
  final uid = ref.watch(authRepositoryProvider).currentUser?.uid;
  if (uid == null) {
    return Stream.value(const []);
  }
  return ref.watch(servicePackageRepositoryProvider).watchMine(uid);
});
