import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:photobooking/app/tabs.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/content/provider_type.dart';
import 'package:photobooking/data/location/area.dart';
import 'package:photobooking/features/explore/location_controller.dart';
import 'package:photobooking/features/photographer_setup/contact_setup_controller.dart';
import 'package:photobooking/features/photographer_setup/contact_setup_logic.dart';
import 'package:photobooking/features/photographer_setup/studio_address_logic.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// S08.05: setup step 4/4. Service area, main number, and which outside
/// channels customers may use after they have booked.
class ContactSetupScreen extends ConsumerWidget {
  /// [popOnDone]: opened from Settings (after a switch to Studio), so a
  /// finished save goes back there instead of into the onboarding flow.
  const ContactSetupScreen({super.key, this.popOnDone = false});

  final bool popOnDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final prefill = ref.watch(contactSetupPrefillProvider);
    return ScreenCode(
      ScreenCodes.setupContact,
      child: AuroraBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: Text(l.setupFlowTitle),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: AppSpace.s4),
                child: Center(
                  child: ExcludeSemantics(
                    child: Text(
                      l.stepProgressCount(4, 4),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          // The bottom inset belongs to the sticky AppFooterBar.
          body: SafeArea(
            top: false,
            bottom: false,
            child: AsyncView<ContactSetupDraft>(
              value: prefill,
              loadingLabel: l.loadingLabel,
              onRetry: () => ref.invalidate(contactSetupPrefillProvider),
              data: (context, draft) =>
                  _ContactSetupForm(draft: draft, popOnDone: popOnDone),
            ),
          ),
        ),
      ),
    );
  }
}

class _ContactSetupForm extends ConsumerStatefulWidget {
  const _ContactSetupForm({required this.draft, required this.popOnDone});
  final ContactSetupDraft draft;
  final bool popOnDone;

  @override
  ConsumerState<_ContactSetupForm> createState() => _ContactSetupFormState();
}

class _ContactSetupFormState extends ConsumerState<_ContactSetupForm> {
  // The service city and the studio city are picked from the catalogue (be#66).
  late AreaOption? _area = widget.draft.areaOption;
  bool _cityPending = false;
  bool _studioCityPending = false;
  late final _phone = TextEditingController(
    text: widget.draft.numbers == null
        ? ''
        : nationalFromE164(widget.draft.numbers!.phone),
  );
  late final _zaloOwn = TextEditingController(
    text: widget.draft.numbers?.zaloPhone == null
        ? ''
        : nationalFromE164(widget.draft.numbers!.zaloPhone!),
  );
  late final _studioLine = TextEditingController(
    text: widget.draft.studioAddress?.line ?? '',
  );
  late final _studioWard = TextEditingController(
    text: widget.draft.studioAddress?.ward ?? '',
  );
  late final _studioDistrict = TextEditingController(
    text:
        widget.draft.studioAddress?.district ??
        widget.draft.studioDistrict ??
        '',
  );
  // City starts from the service area city when nothing is saved.
  late AreaOption? _studioArea = widget.draft.studioAddress == null
      ? widget.draft.areaOption
      : widget.draft.studioAreaOption;
  late final _whatsappOwn = TextEditingController(
    text: widget.draft.numbers?.whatsappPhone ?? '',
  );
  late int _radius = radiusOptionsKm.contains(widget.draft.area?.radiusKm)
      ? widget.draft.area!.radiusKm
      : defaultRadiusKm;
  late bool _call = widget.draft.channels?.call ?? false;
  late bool _zalo = widget.draft.channels?.zalo ?? false;
  late bool _whatsapp = widget.draft.channels?.whatsapp ?? false;
  // A saved profile with a number but no outside channel means "only in-app".
  late bool _inAppOnly =
      widget.draft.numbers != null &&
      !(widget.draft.channels?.hasExternal ?? false);
  bool _submitted = false;

  @override
  void dispose() {
    _phone.dispose();
    _zaloOwn.dispose();
    _whatsappOwn.dispose();
    _studioLine.dispose();
    _studioWard.dispose();
    _studioDistrict.dispose();
    super.dispose();
  }

  bool get _isStudio => widget.draft.providerType == ProviderType.studio;

  StudioAddressForm get _studioForm => StudioAddressForm(
    line: _studioLine.text,
    ward: _studioWard.text,
    district: _studioDistrict.text,
    city: _studioArea?.name ?? '',
    areaCode: _studioArea?.id,
  );

  ContactSetupInput get _input => ContactSetupInput(
    city: _area?.name ?? '',
    areaCode: _area?.id,
    radiusKm: _radius,
    phone: _phone.text,
    call: _call,
    zalo: _zalo,
    zaloOwn: _zaloOwn.text,
    whatsapp: _whatsapp,
    whatsappOwn: _whatsappOwn.text,
    inAppOnly: _inAppOnly,
    acceptInquiries: widget.draft.channels?.acceptInquiries ?? true,
  );

  String? _errorText(AppLocalizations l, ContactSetupError? e) => switch (e) {
    null => null,
    ContactSetupError.cityRequired => l.setupCityRequired,
    ContactSetupError.phoneRequired => l.phoneRequired,
    ContactSetupError.phoneInvalid => l.phoneInvalid,
    ContactSetupError.zaloInvalid => l.phoneInvalid,
    ContactSetupError.whatsappInvalid => l.phoneInvalidInternational,
    ContactSetupError.whatsappNeedsNumber => l.setupWhatsAppNeedsNumber,
    ContactSetupError.noChannel => l.setupNoChannel,
  };

  void _finish() {
    if (_cityPending || _studioCityPending) {
      setState(() => _submitted = true);
      return;
    }
    final r = validateContactSetup(_input);
    final area = r.area;
    final channels = r.channels;
    final numbers = r.numbers;
    final studio = _isStudio ? validateStudioAddress(_studioForm) : null;
    if (!r.ok ||
        area == null ||
        channels == null ||
        numbers == null ||
        (studio != null && !studio.ok)) {
      setState(() => _submitted = true);
      return;
    }
    ref
        .read(setupContactControllerProvider.notifier)
        .save(
          area: area,
          channels: channels,
          numbers: numbers,
          studioAddress: studio?.address,
        );
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppTab.profile.path);
    }
  }

  Widget _channel({
    required Key key,
    required Widget icon,
    required String title,
    required String hint,
    required bool value,
    required ValueChanged<bool>? onChanged,
    Widget? extra,
  }) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Material(
      color: dark ? AppColorsDark.glass : AppColors.glass,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          SwitchListTile(
            key: key,
            secondary: icon,
            title: Text(title),
            subtitle: Text(hint),
            value: value,
            onChanged: onChanged,
          ),
          if (value && extra != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s4,
                0,
                AppSpace.s4,
                AppSpace.s4,
              ),
              child: extra,
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final saving = ref.watch(setupContactControllerProvider).isLoading;
    ref.listen(setupContactControllerProvider, (prev, next) {
      if (next.isLoading || !(prev?.isLoading ?? false)) return;
      if (next.hasError) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l.setupSaveError)));
      } else if (next.value ?? false) {
        if (widget.popOnDone && context.canPop()) {
          context.pop();
        } else {
          context.go(AppTab.bookings.path);
        }
      }
    });

    final errors = _submitted
        ? validateContactSetup(_input).errors
        : const <ContactSetupField, ContactSetupError>{};
    String? err(ContactSetupField f) => _errorText(l, errors[f]);
    final studioErrors = _submitted && _isStudio
        ? validateStudioAddress(_studioForm).errors
        : const <StudioAddressField, StudioAddressError>{};
    String? studioErr(StudioAddressField f) => studioErrors[f] == null
        ? null
        : studioAddressErrorText(studioErrors[f]!, l);
    final channelsError = err(ContactSetupField.channels);
    void changed() => setState(() {});
    Widget glyph(ContactChannel c) => Container(
      key: Key('channel-icon-${c.name}'),
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: theme.colorScheme.secondary,
        shape: BoxShape.circle,
      ),
      child: ChannelGlyph(c, size: 18, color: theme.colorScheme.onSurface),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpace.s5),
          child: StepProgress(current: 4, total: 4, showCount: false),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.s5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l.setupContactTitle,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: AppSpace.s4),
                if (_isStudio) ...[
                  Semantics(
                    header: true,
                    child: Text(
                      l.setupStudioAddress,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s2),
                  TextFormField(
                    key: const Key('studio-line'),
                    controller: _studioLine,
                    enabled: !saving,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.streetAddressLine1],
                    onChanged: (_) => changed(),
                    decoration: InputDecoration(
                      labelText: l.setupStudioLine,
                      errorText: studioErr(StudioAddressField.line),
                    ),
                  ),
                  const SizedBox(height: AppSpace.s3),
                  TextFormField(
                    key: const Key('studio-ward'),
                    controller: _studioWard,
                    enabled: !saving,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) => changed(),
                    decoration: InputDecoration(
                      labelText: l.setupStudioWard,
                      errorText: studioErr(StudioAddressField.ward),
                    ),
                  ),
                  const SizedBox(height: AppSpace.s3),
                  TextFormField(
                    key: const Key('studio-district'),
                    controller: _studioDistrict,
                    enabled: !saving,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) => changed(),
                    decoration: InputDecoration(
                      labelText: l.setupStudioDistrict,
                      errorText: studioErr(StudioAddressField.district),
                    ),
                  ),
                  const SizedBox(height: AppSpace.s3),
                  AreaSuggestField(
                    fieldKey: const Key('studio-city'),
                    repository: ref.watch(areaCatalogRepositoryProvider),
                    label: l.setupStudioCity,
                    initial: _studioArea,
                    initialText:
                        widget.draft.studioAddress?.city ??
                        widget.draft.area?.city,
                    enabled: !saving,
                    prefixIcon: null,
                    autofillHints: const [AutofillHints.addressCity],
                    forceError: _submitted,
                    onChanged: (a) => setState(() => _studioArea = a),
                    onPendingChanged: (p) =>
                        setState(() => _studioCityPending = p),
                  ),
                  if (!_studioCityPending &&
                      studioErr(StudioAddressField.city) != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.s1),
                      child: Text(
                        studioErr(StudioAddressField.city)!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    l.setupStudioAddressNote,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpace.s5),
                ],
                Text(l.setupContactArea, style: theme.textTheme.titleMedium),
                const SizedBox(height: AppSpace.s2),
                AreaSuggestField(
                  fieldKey: const Key('setup-city'),
                  repository: ref.watch(areaCatalogRepositoryProvider),
                  label: l.setupContactCity,
                  initial: _area,
                  initialText: widget.draft.area?.city,
                  enabled: !saving,
                  autofillHints: const [AutofillHints.addressCity],
                  forceError: _submitted,
                  onChanged: (a) => setState(() => _area = a),
                  onPendingChanged: (p) => setState(() => _cityPending = p),
                ),
                if (!_cityPending && err(ContactSetupField.city) != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s1),
                    child: Text(
                      err(ContactSetupField.city)!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpace.s3),
                Text(l.setupContactRadius, style: theme.textTheme.bodySmall),
                const SizedBox(height: AppSpace.s2),
                Wrap(
                  spacing: AppSpace.s2,
                  runSpacing: AppSpace.s2,
                  children: [
                    for (final km in radiusOptionsKm)
                      AppChip(
                        key: Key('radius-$km'),
                        kind: AppChipKind.context,
                        label: l.setupRadiusValue(km),
                        selected: _radius == km,
                        onChanged: (_) {
                          if (!saving) setState(() => _radius = km);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.s5),
                PhoneField(
                  key: const Key('setup-phone'),
                  controller: _phone,
                  label: l.setupContactPhone,
                  enabled: !saving,
                  errorText: err(ContactSetupField.phone),
                  onChanged: (_) => changed(),
                ),
                const SizedBox(height: AppSpace.s5),
                Text(l.setupContactChannels, style: theme.textTheme.bodyMedium),
                const SizedBox(height: AppSpace.s3),
                _channel(
                  key: const Key('channel-call'),
                  icon: glyph(ContactChannel.call),
                  title: l.setupChannelCall,
                  hint: l.setupChannelCallHint,
                  value: _call,
                  onChanged: saving
                      ? null
                      : (v) => setState(() {
                          _call = v;
                          if (v) _inAppOnly = false;
                        }),
                ),
                const SizedBox(height: AppSpace.s3),
                _channel(
                  key: const Key('channel-zalo'),
                  icon: glyph(ContactChannel.zalo),
                  title: l.setupChannelZalo,
                  hint: l.setupChannelZaloHint,
                  value: _zalo,
                  onChanged: saving
                      ? null
                      : (v) => setState(() {
                          _zalo = v;
                          if (v) _inAppOnly = false;
                        }),
                  extra: PhoneField(
                    key: const Key('zalo-own'),
                    controller: _zaloOwn,
                    label: l.setupZaloOwn,
                    enabled: !saving,
                    errorText: err(ContactSetupField.zalo),
                    validator: (_) => null,
                    onChanged: (_) => changed(),
                  ),
                ),
                const SizedBox(height: AppSpace.s3),
                _channel(
                  key: const Key('channel-whatsapp'),
                  icon: glyph(ContactChannel.whatsapp),
                  title: l.setupChannelWhatsApp,
                  hint: l.setupChannelWhatsAppHint,
                  value: _whatsapp,
                  onChanged: saving
                      ? null
                      : (v) => setState(() {
                          _whatsapp = v;
                          if (v) _inAppOnly = false;
                        }),
                  extra: PhoneField(
                    key: const Key('whatsapp-own'),
                    controller: _whatsappOwn,
                    label: l.setupWhatsAppOwn,
                    international: true,
                    enabled: !saving,
                    errorText: err(ContactSetupField.whatsapp),
                    validator: (_) => null,
                    onChanged: (_) => changed(),
                  ),
                ),
                const SizedBox(height: AppSpace.s3),
                _channel(
                  key: const Key('channel-inapp'),
                  icon: glyph(ContactChannel.inApp),
                  title: l.setupInAppOnly,
                  hint: l.setupInAppOnlyHint,
                  value: _inAppOnly,
                  onChanged: saving
                      ? null
                      : (v) => setState(() {
                          _inAppOnly = v;
                          if (v) _call = _zalo = _whatsapp = false;
                        }),
                ),
                if (channelsError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s2),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        channelsError,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpace.s4),
                Text(l.setupContactPrivacy, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
        AppFooterBar(
          child: LayoutBuilder(
            builder: (context, box) => Row(
              children: [
                SizedBox(
                  width: box.maxWidth * 0.36,
                  child: AppButton.outline(
                    l.setupContactBack,
                    key: const Key('setup-back'),
                    onPressed: saving ? null : _back,
                  ),
                ),
                const SizedBox(width: AppSpace.s2),
                Expanded(
                  child: AppButton.primary(
                    l.setupContactFinish,
                    key: const Key('setup-finish'),
                    loading: saving,
                    onPressed: (_cityPending || _studioCityPending)
                        ? null
                        : _finish,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
