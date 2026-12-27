// lib/features/staff/disputes/evidence_viewer.dart
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/staff/staff_file_repository.dart';
import 'package:photobooking/features/staff/widgets/staff_file_viewer.dart';

/// The evidence of a dispute as closed tiles. Each tap asks for one signed
/// link, which the server logs, and shows that image alone: swiping between
/// them would load images nobody asked for.
class StaffEvidence extends StatelessWidget {
  const StaffEvidence({
    super.key,
    required this.disputeId,
    required this.fileIds,
  });

  final String disputeId;
  final List<String> fileIds;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpace.s2,
    runSpacing: AppSpace.s2,
    children: [
      for (final (i, id) in fileIds.indexed)
        StaffFileTile(
          key: Key('staff-evidence-$i'),
          kind: StaffFileKind.disputeEvidence,
          entityId: disputeId,
          fileId: id,
          name: context.l10n.s2301_evidenceName(i + 1),
        ),
    ],
  );
}
