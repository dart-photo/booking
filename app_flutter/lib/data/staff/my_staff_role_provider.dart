// lib/data/staff/my_staff_role_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';

/// `GET /v1/me/staff-role` of the signed-in user [uid] (not a staff route, so
/// anyone may call it). One request per uid, shared by the S29 collector
/// (`staffAccessProvider`) and the back office (`backOfficeAccessProvider`);
/// dropped with the last reader, so nothing of an earlier user survives.
/// Never stored on the device. A failure is not retried behind the reader's
/// back.
final myStaffRoleProvider = FutureProvider.autoDispose
    .family<MyStaffRole, String>(
      (ref, uid) => ref.watch(staffViewpointsRepositoryProvider).myStaffRole(),
      retry: (_, _) => null,
    );
