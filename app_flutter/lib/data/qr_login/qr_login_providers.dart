// lib/data/qr_login/qr_login_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/qr_login/http_qr_login_repository.dart';
import 'package:photobooking/data/qr_login/qr_login_repository.dart';

final qrLoginRepositoryProvider = Provider<QrLoginRepository>(
  (ref) => HttpQrLoginRepository(ref.watch(apiClientProvider)),
);
