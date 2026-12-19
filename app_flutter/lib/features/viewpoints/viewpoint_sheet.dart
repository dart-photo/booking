// lib/features/viewpoints/viewpoint_sheet.dart
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/viewpoints/viewpoint_format.dart';

/// S29.08 sheet of one viewpoint. Placeholder until Task 5 builds the real
/// sheet (photos, facts, route and "Tìm thợ chụp ở đây"); the signature is the
/// one the map screen and the S29.02 cards call.
Future<void> showViewpointSheet(
  BuildContext context,
  Spot? spot,
  SpotViewpoints data,
  PublicViewpoint viewpoint,
) => showAppSheet<void>(
  context,
  builder: (_) => Padding(
    key: const Key('vp-sheet'),
    padding: const EdgeInsets.all(AppSpace.s4),
    child: Text(vpLabel(viewpoint)),
  ),
);
