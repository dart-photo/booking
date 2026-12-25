// lib/features/partner/partner_format.dart
import 'package:flutter/widgets.dart' show IconData;
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/partner/partner.dart';
import 'package:photobooking/l10n/app_localizations.dart';

String partnerKindLabel(AppLocalizations l, PartnerKind kind) => switch (kind) {
  PartnerKind.makeup => l.addonKindMakeup,
  PartnerKind.transport => l.addonKindTransport,
  PartnerKind.outfit => l.addonKindOutfit,
  PartnerKind.other => l.addonKindOther,
};

IconData partnerKindIcon(PartnerKind kind) => switch (kind) {
  PartnerKind.makeup => AppIcons.face,
  PartnerKind.transport => AppIcons.car,
  PartnerKind.outfit => AppIcons.checkroom,
  PartnerKind.other => AppIcons.addCircle,
};
