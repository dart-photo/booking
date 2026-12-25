import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/l10n_ext.dart';
import 'package:photobooking/core/theme/app_icons.dart';
import 'package:photobooking/core/theme/tokens.g.dart';
import 'package:photobooking/core/widgets/app_option_tile.dart';

/// One pause in typing before a request goes out (be#66).
const kSuggestDebounce = Duration(milliseconds: 300);

/// A text field that only accepts what its suggestions offer: the value is a
/// `T` or null. While text is typed but nothing is picked the field is invalid
/// ("Chọn một địa điểm trong danh sách") and [onPendingChanged] says so, so the
/// screen can disable its submit button. One request goes out per pause of
/// [kSuggestDebounce]; an answer to an older query is dropped.
///
/// With [allowFreeText] the typed text is itself a valid value (reported
/// through [onText]); the suggestions then only help.
class SuggestField<T extends Object> extends StatefulWidget {
  const SuggestField({
    super.key,
    required this.fetch,
    required this.labelOf,
    required this.onSelected,
    required this.label,
    this.fieldKey,
    this.initial,
    this.initialText,
    this.hint,
    this.prefixIcon,
    this.enabled = true,
    this.minChars = 2,
    this.scope,
    this.subtitleOf,
    this.badgeOf,
    this.allowFreeText = false,
    this.onText,
    this.onPendingChanged,
    this.forceError = false,
    this.errorText,
    this.maxLength,
    this.textInputAction,
    this.autofocus = false,
    this.autofillHints,
    this.tileKeyOf,
  });

  /// Suggestions for the query (already folded server-side).
  final Future<List<T>> Function(String query) fetch;
  final String Function(T) labelOf;
  final String? Function(T)? subtitleOf;

  /// Small tag on a row (for example "Đã chọn gần đây").
  final String? Function(T)? badgeOf;
  final Key Function(T)? tileKeyOf;

  /// The picked value, or null when text is empty or not yet picked.
  final ValueChanged<T?> onSelected;
  final String label;
  final Key? fieldKey;
  final T? initial;

  /// Text shown when there is no [initial] (an old value to be confirmed).
  final String? initialText;
  final String? hint;
  final IconData? prefixIcon;
  final bool enabled;

  /// Fewer characters than this query nothing (0: also on focus, empty).
  final int minChars;

  /// Changes when the suggestions' context changes (for example the area of a
  /// place field); the list is fetched again.
  final Object? scope;
  final bool allowFreeText;
  final ValueChanged<String>? onText;

  /// True while text is typed and nothing is picked ([allowFreeText] off).
  final ValueChanged<bool>? onPendingChanged;

  /// Shows the invalid message even if the user has not typed (submit tried).
  final bool forceError;
  final String? errorText;
  final int? maxLength;
  final TextInputAction? textInputAction;
  final bool autofocus;
  final Iterable<String>? autofillHints;

  @override
  State<SuggestField<T>> createState() => _SuggestFieldState<T>();
}

class _SuggestFieldState<T extends Object> extends State<SuggestField<T>> {
  late final TextEditingController _controller;
  final _focus = FocusNode();
  Timer? _timer;
  int _seq = 0;
  T? _selected;
  List<T> _items = const [];
  bool _loaded = false;
  bool _failed = false;
  bool _pending = false;

  @override
  void initState() {
    super.initState();
    _selected = widget.initial;
    _controller = TextEditingController(
      text: widget.initial != null
          ? widget.labelOf(widget.initial as T)
          : widget.initialText ?? '',
    );
    _pending = _computePending();
    _focus.addListener(_onFocus);
    if (_pending) {
      // An old text to confirm: the screen learns after its first build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pending) widget.onPendingChanged?.call(true);
      });
    }
  }

  @override
  void didUpdateWidget(SuggestField<T> old) {
    super.didUpdateWidget(old);
    if (old.scope != widget.scope) {
      _items = const [];
      _loaded = false;
      final q = _controller.text.trim();
      if (q.length >= widget.minChars &&
          (_focus.hasFocus || q.isNotEmpty)) {
        _schedule(0);
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _focus
      ..removeListener(_onFocus)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  bool _computePending() =>
      !widget.allowFreeText &&
      _selected == null &&
      _controller.text.trim().isNotEmpty;

  void _syncPending() {
    final p = _computePending();
    if (p != _pending) {
      _pending = p;
      widget.onPendingChanged?.call(p);
    }
  }

  void _onFocus() {
    if (_focus.hasFocus && widget.minChars == 0 && _selected == null) {
      if (!_loaded) _schedule(0);
    }
    setState(() {});
  }

  void _onChanged(String text) {
    final selected = _selected;
    if (selected != null && widget.labelOf(selected) != text) {
      _selected = null;
      widget.onSelected(null);
    }
    widget.onText?.call(text);
    _syncPending();
    final q = text.trim();
    if (q.length < widget.minChars || (q.isEmpty && widget.minChars > 0)) {
      _timer?.cancel();
      _seq++;
      setState(() {
        _items = const [];
        _loaded = false;
        _failed = false;
      });
      return;
    }
    _schedule(kSuggestDebounce.inMilliseconds);
    setState(() {});
  }

  void _schedule(int ms) {
    _timer?.cancel();
    final seq = ++_seq;
    _timer = Timer(Duration(milliseconds: ms), () => _run(seq));
  }

  Future<void> _run(int seq) async {
    final q = _controller.text.trim();
    try {
      final items = await widget.fetch(q);
      if (!mounted || seq != _seq) return;
      setState(() {
        _items = items;
        _loaded = true;
        _failed = false;
      });
    } on Object {
      if (!mounted || seq != _seq) return;
      setState(() {
        _items = const [];
        _loaded = true;
        _failed = true;
      });
    }
  }

  void _pick(T item) {
    _timer?.cancel();
    _seq++;
    final label = widget.labelOf(item);
    _controller.value = TextEditingValue(
      text: label,
      selection: TextSelection.collapsed(offset: label.length),
    );
    setState(() {
      _selected = item;
      _items = const [];
      _loaded = false;
    });
    widget.onText?.call(label);
    widget.onSelected(item);
    _syncPending();
    _focus.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final typed = _controller.text.trim().isNotEmpty;
    final String? error =
        widget.errorText ??
        ((_pending || (widget.forceError && _selected == null && typed))
            ? l.suggestPickFromList
            : null);
    final showList =
        widget.enabled &&
        _selected == null &&
        (_focus.hasFocus || typed) &&
        (_items.isNotEmpty || _loaded);
    final query = _controller.text.trim();
    final mayShowEmpty =
        _loaded &&
        _items.isEmpty &&
        !_failed &&
        query.length >= widget.minChars &&
        query.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          key: widget.fieldKey,
          controller: _controller,
          focusNode: _focus,
          enabled: widget.enabled,
          autofocus: widget.autofocus,
          maxLength: widget.maxLength,
          textInputAction: widget.textInputAction ?? TextInputAction.next,
          textCapitalization: TextCapitalization.words,
          autofillHints: widget.autofillHints,
          onChanged: _onChanged,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
            counterText: widget.maxLength == null ? null : '',
            prefixIcon: widget.prefixIcon == null
                ? null
                : AppIcon(widget.prefixIcon!),
            errorText: error,
          ),
        ),
        if (showList) ...[
          const SizedBox(height: AppSpace.s2),
          if (_failed)
            Padding(
              padding: const EdgeInsets.all(AppSpace.s2),
              child: Text(l.suggestFailed, style: theme.textTheme.bodySmall),
            )
          else if (mayShowEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpace.s2),
              child: Text(
                widget.allowFreeText ? l.suggestNoMatch : l.areaPickerNoMatch,
                style: theme.textTheme.bodySmall,
              ),
            )
          else
            for (final item in _items)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s1),
                child: AppOptionTile(
                  key: widget.tileKeyOf?.call(item),
                  label: widget.labelOf(item),
                  description: _describe(item),
                  selected: false,
                  onTap: () => _pick(item),
                ),
              ),
        ],
      ],
    );
  }

  String? _describe(T item) {
    final sub = widget.subtitleOf?.call(item);
    final badge = widget.badgeOf?.call(item);
    if (sub == null && badge == null) return null;
    return [?badge, ?sub].join(' · ');
  }
}
