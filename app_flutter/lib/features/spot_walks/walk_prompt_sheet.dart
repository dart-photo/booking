// lib/features/spot_walks/walk_prompt_sheet.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/spot_walks/track/walk_track.dart';
import 'package:photobooking/features/spot_walks/walk_copy.dart';
import 'package:photobooking/features/spot_walks/walk_map.dart';
import 'package:photobooking/features/spot_walks/walk_prompt_gate.dart';
import 'package:photobooking/features/spot_walks/walk_send.dart';

/// S29.15 of the walk [clientId].
String walkReviewLink(String clientId) =>
    '/spots/walk/review?id=${Uri.encodeQueryComponent(clientId)}';

enum _Answer { send, review, drop }

/// S29.07-prompt: asks about the walk the map just left, and does what the
/// user answers. Closed without an answer, the walk waits in S29.16.
Future<void> showWalkPrompt(
  BuildContext context,
  WidgetRef ref, {
  required WalkItem item,
  required WalkTrack track,
}) async {
  final answer = await showAppSheet<_Answer>(
    context,
    builder: (_) => ScreenCode(
      ScreenCodes.viewpointMap,
      label: 'prompt',
      child: WalkPromptSheet(item: item, track: track),
    ),
  );
  if (!context.mounted) return;
  switch (answer) {
    case _Answer.send:
      await sendWithPhone(context, ref, item);
    case _Answer.review:
      unawaited(context.push(walkReviewLink(item.clientId)));
    case _Answer.drop:
      final gate = ref.read(walkPromptGateProvider);
      await ref.read(walkStoreProvider).remove(item.clientId);
      await gate.skip(item);
    case null:
      return;
  }
}

class WalkPromptSheet extends ConsumerStatefulWidget {
  const WalkPromptSheet({super.key, required this.item, required this.track});

  final WalkItem item;
  final WalkTrack track;

  static const double mapHeight = 190;

  @override
  ConsumerState<WalkPromptSheet> createState() => _WalkPromptSheetState();
}

class _WalkPromptSheetState extends ConsumerState<WalkPromptSheet> {
  bool _answered = false;

  /// Once: a second tap while the sheet closes would close the page under it.
  void _answer(_Answer answer) {
    if (_answered) return;
    _answered = true;
    Navigator.of(context).pop(answer);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final item = widget.item;
    final fill = item.kind != SpotWalkKind.newSpot;
    final length = walkLength(item.lengthM);
    final reward = walkRewardText(
      l,
      ref.watch(myFeeRewardsProvider(item.ownerUid)).value,
    );
    final question = fill ? l.s2907_promptBodyFill : l.s2907_promptBodyNew;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s4,
        0,
        AppSpace.s4,
        AppSpace.s4,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: WalkPromptSheet.mapHeight,
            child: WalkMap(track: widget.track),
          ),
          const SizedBox(height: AppSpace.s3),
          Semantics(
            header: true,
            child: Text(
              fill
                  ? l.s2907_promptTitleFill(length, item.targetSpotName ?? '')
                  : l.s2907_promptTitleNew(length),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s2),
          Text(
            reward == null ? question : '$question $reward',
            style: theme.textTheme.bodyMedium,
          ),
          if (fill) ...[
            const SizedBox(height: AppSpace.s2),
            Text(l.s2915_publicBySending, style: theme.textTheme.bodySmall),
          ],
          const SizedBox(height: AppSpace.s4),
          Row(
            children: [
              Expanded(
                child: fill
                    ? AppButton.outline(
                        l.s2907_promptReview,
                        key: const Key('walk-prompt-review'),
                        onPressed: () => _answer(_Answer.review),
                      )
                    : AppButton.outline(
                        l.s2915_drop,
                        key: const Key('walk-prompt-drop'),
                        onPressed: () => _answer(_Answer.drop),
                      ),
              ),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                child: AppButton.primary(
                  fill ? l.s2915_send : l.s2907_promptOpen,
                  key: const Key('walk-prompt-go'),
                  onPressed: () =>
                      _answer(fill ? _Answer.send : _Answer.review),
                ),
              ),
            ],
          ),
          if (fill)
            AppButton.text(
              l.s2915_drop,
              key: const Key('walk-prompt-drop'),
              onPressed: () => _answer(_Answer.drop),
            ),
        ],
      ),
    );
  }
}
