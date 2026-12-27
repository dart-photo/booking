// lib/features/staff/widgets/staff_next_page.dart
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';

/// Loads the next page when it comes into view; a button after a failure.
class StaffNextPage extends StatefulWidget {
  const StaffNextPage({super.key, required this.failed, required this.onLoad});

  final bool failed;
  final VoidCallback onLoad;

  @override
  State<StaffNextPage> createState() => _StaffNextPageState();
}

class _StaffNextPageState extends State<StaffNextPage> {
  @override
  void initState() {
    super.initState();
    if (!widget.failed) _load();
  }

  @override
  void didUpdateWidget(StaffNextPage old) {
    super.didUpdateWidget(old);
    // A refresh went through since: the page can be asked for again.
    if (old.failed && !widget.failed) _load();
  }

  void _load() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onLoad();
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpace.s3),
    child: Center(
      child: widget.failed
          ? AppButton.text(
              context.l10n.s2306_loadMore,
              onPressed: widget.onLoad,
            )
          : const DotRingLoader(size: LoaderSize.inline),
    ),
  );
}
