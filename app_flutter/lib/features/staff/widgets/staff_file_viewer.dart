// lib/features/staff/widgets/staff_file_viewer.dart
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/staff/staff_file_repository.dart';
import 'package:photobooking/features/staff/widgets/ephemeral_image.dart';

/// A private image that is not loaded: the server logs every link, so only a
/// tap asks for one, and opens the image full screen.
class StaffFileTile extends StatelessWidget {
  const StaffFileTile({
    super.key,
    required this.kind,
    required this.entityId,
    required this.fileId,
    required this.name,
    this.onOpened,
  });

  final StaffFileKind kind;
  final String entityId;
  final String fileId;

  /// Names the image for screen readers and in the viewer.
  final String name;
  final VoidCallback? onOpened;

  void _open(BuildContext context) {
    onOpened?.call();
    unawaited(
      // Not a page: `StaffGate` removes it when the back office locks.
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => _Viewer(
            kind: kind,
            entityId: entityId,
            fileId: fileId,
            name: name,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: context.l10n.s23_openFile(name),
      excludeSemantics: true,
      child: Material(
        color: scheme.secondary,
        borderRadius: BorderRadius.circular(AppRadius.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _open(context),
          child: SizedBox.square(
            dimension: AppSpace.s16,
            child: Center(
              child: AppIcon(AppIcons.image, color: scheme.onSurfaceVariant),
            ),
          ),
        ),
      ),
    );
  }
}

/// One image, pinch to zoom. The image leaves the memory with the page.
class _Viewer extends StatelessWidget {
  const _Viewer({
    required this.kind,
    required this.entityId,
    required this.fileId,
    required this.name,
  });

  final StaffFileKind kind;
  final String entityId;
  final String fileId;
  final String name;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.heroCanvas,
    appBar: AppBar(
      backgroundColor: AppColors.heroCanvas,
      foregroundColor: AppColors.onScrim,
      leading: IconButton(
        key: const Key('staff-file-close'),
        tooltip: context.l10n.disputeSheetClose,
        onPressed: () => Navigator.of(context).pop(),
        icon: const AppIcon(AppIcons.close),
      ),
      title: Text(name),
    ),
    body: InteractiveViewer(
      maxScale: 4,
      child: EphemeralImage(
        kind: kind,
        entityId: entityId,
        fileId: fileId,
        semanticLabel: name,
        fit: BoxFit.contain,
      ),
    ),
  );
}
