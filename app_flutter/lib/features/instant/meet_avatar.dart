// S13.09: how the caller is drawn on the meeting map. Kept on this phone for
// the next meeting; the other person gets it with the caller's position.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/map/map_scene.dart';
import 'package:photobooking/data/map/meet.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';
import 'package:photobooking/l10n/app_localizations.dart';

const kMeetAvatarKey = 'instant.meetAvatar';

final meetAvatarProvider = NotifierProvider<MeetAvatarController, MeetAvatar>(
  MeetAvatarController.new,
);

class MeetAvatarController extends Notifier<MeetAvatar> {
  @override
  MeetAvatar build() => MeetAvatar.of(
    ref.read(sharedPreferencesProvider).getString(kMeetAvatarKey),
  );

  Future<void> choose(MeetAvatar avatar) async {
    state = avatar;
    await ref
        .read(sharedPreferencesProvider)
        .setString(kMeetAvatarKey, avatar.name);
  }
}

IconData meetAvatarIcon(MeetAvatar avatar) => switch (avatar) {
  MeetAvatar.photo => AppIcons.profile,
  MeetAvatar.walk => AppIcons.directionsWalk,
  MeetAvatar.motorbike => AppIcons.motorbike,
  MeetAvatar.car => AppIcons.car,
};

String _label(AppLocalizations l, MeetAvatar avatar) => switch (avatar) {
  MeetAvatar.photo => l.meetAvatarPhoto,
  MeetAvatar.walk => l.meetAvatarWalk,
  MeetAvatar.motorbike => l.meetAvatarMotorbike,
  MeetAvatar.car => l.meetAvatarCar,
};

/// The picture of a person on the map: the figure they chose, else their
/// photo, else the first letter of [name].
PinFace meetFace(MeetAvatar avatar, {required String name, String? photoUrl}) =>
    avatar == MeetAvatar.photo
    ? PinFace(photoUrl: photoUrl, initial: avatarInitial(name))
    : PinFace(icon: meetAvatarIcon(avatar));

/// "Hình của bạn trên bản đồ"; a tap chooses and closes.
Future<void> showMeetAvatarSheet(
  BuildContext context, {
  required String name,
}) => showAppSheet<void>(context, builder: (_) => _MeetAvatarSheet(name: name));

class _MeetAvatarSheet extends ConsumerWidget {
  const _MeetAvatarSheet({required this.name});

  /// The other person.
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final chosen = ref.watch(meetAvatarProvider);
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
          Semantics(
            header: true,
            child: Text(
              l.meetAvatarTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s1),
          Text(l.meetAvatarBody(name), style: theme.textTheme.bodySmall),
          for (final a in MeetAvatar.values) ...[
            const SizedBox(height: AppSpace.s2),
            AppOptionTile(
              key: Key('meet-avatar-${a.name}'),
              label: _label(l, a),
              icon: meetAvatarIcon(a),
              selected: a == chosen,
              onTap: () {
                ref.read(meetAvatarProvider.notifier).choose(a);
                Navigator.of(context).pop();
              },
            ),
          ],
        ],
      ),
    );
  }
}
