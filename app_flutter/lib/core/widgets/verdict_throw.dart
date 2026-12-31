// lib/core/widgets/verdict_throw.dart
import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/theme/tokens.g.dart';
import 'package:photobooking/core/widgets/verdict_icon.dart';

/// Throws running at once; the oldest is dropped when one more starts.
const int kVerdictThrowsMax = 10;

/// The splat or crack: how long it stays, fade included.
const Duration _impact = Duration(milliseconds: 900);

Duration _flight(VerdictKind kind) => switch (kind) {
  VerdictKind.tomato => const Duration(milliseconds: 380),
  VerdictKind.brick => const Duration(milliseconds: 520),
};

/// The part of a review form where throws are drawn: over [child], from the
/// tapped `VerdictPad` button to the [VerdictThrowTarget] below this area.
///
/// The layer takes no taps, adds nothing to the layout or to the semantics
/// tree, and schedules no frames when nothing is flying. When the system
/// reduces motion nothing flies: the mark fades in and out on the target.
class VerdictThrowArea extends StatefulWidget {
  const VerdictThrowArea({super.key, required this.child});

  final Widget child;

  static VerdictThrowAreaState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<VerdictThrowAreaState>();

  @override
  State<VerdictThrowArea> createState() => VerdictThrowAreaState();
}

class _Throw {
  const _Throw(this.id, this.kind, this.from, this.to, this.reduced);

  final int id;
  final VerdictKind kind;
  final Offset from;
  final Offset to;
  final bool reduced;
}

class VerdictThrowAreaState extends State<VerdictThrowArea> {
  final List<_Throw> _throws = [];
  _VerdictThrowTargetState? _target;
  int _nextId = 0;

  @override
  void initState() {
    super.initState();
    // The flight is short: have the pictures decoded before the first tap.
    for (final asset in const [
      'assets/icons/tomato_full.svg',
      'assets/icons/brick.svg',
      _splatAsset,
      _crackAsset,
    ]) {
      final loader = SvgAssetLoader(asset);
      svg.cache.putIfAbsent(
        loader.cacheKey(null),
        () => loader.loadBytes(null),
      );
    }
  }

  /// Throws [kind] from [origin] (global) at the target. Does nothing when
  /// the area has no target.
  void throwAt(VerdictKind kind, Offset origin) {
    final area = context.findRenderObject();
    final target = _target?.context.findRenderObject();
    if (area is! RenderBox || target is! RenderBox) return;
    if (!area.hasSize || !target.hasSize) return;
    final id = _nextId++;
    // Spread the marks so that repeated throws do not hide each other.
    final spread = Offset(
      target.size.width * 0.13 * ((id * 2) % 5 - 2),
      (id % 3 - 1) * 7.0,
    );
    final to = area.globalToLocal(
      target.localToGlobal(target.size.center(Offset.zero) + spread),
    );
    setState(() {
      if (_throws.length >= kVerdictThrowsMax) _throws.removeAt(0);
      _throws.add(
        _Throw(
          id,
          kind,
          area.globalToLocal(origin),
          to,
          MediaQuery.disableAnimationsOf(context),
        ),
      );
    });
  }

  void _landed(_Throw t) {
    if (t.kind == VerdictKind.brick && !t.reduced) _target?.shake();
  }

  void _done(_Throw t) {
    if (mounted) setState(() => _throws.remove(t));
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.passthrough,
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (final t in _throws)
                      _ThrowView(
                        key: ValueKey(t.id),
                        data: t,
                        onLanded: () => _landed(t),
                        onDone: () => _done(t),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// What throws inside a [VerdictThrowArea] hit (the booking card, a block's
/// header). A brick shakes it for a moment; its layout never changes.
class VerdictThrowTarget extends StatefulWidget {
  const VerdictThrowTarget({super.key, required this.child});

  final Widget child;

  @override
  State<VerdictThrowTarget> createState() => _VerdictThrowTargetState();
}

class _VerdictThrowTargetState extends State<VerdictThrowTarget>
    with SingleTickerProviderStateMixin {
  VerdictThrowAreaState? _area;
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );

  void shake() => _shake.forward(from: 0);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _area = VerdictThrowArea.maybeOf(context);
    _area?._target = this;
  }

  @override
  void dispose() {
    if (_area?._target == this) _area?._target = null;
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shake,
      builder: (context, child) {
        // Up, down and back, dying out; exactly still at 0 and 1.
        final t = _shake.value;
        final wave = t == 1 ? 0.0 : math.sin(t * 2 * math.pi) * (1 - t);
        return Transform.translate(
          offset: Offset(0, -6 * wave),
          child: Transform.rotate(angle: -0.012 * wave, child: child),
        );
      },
      child: widget.child,
    );
  }
}

const _splatAsset = 'assets/icons/tomato_splat.svg';
const _crackAsset = 'assets/icons/brick_crack.svg';

/// One throw: the flight, then the mark it leaves.
class _ThrowView extends StatefulWidget {
  const _ThrowView({
    super.key,
    required this.data,
    required this.onLanded,
    required this.onDone,
  });

  final _Throw data;
  final VoidCallback onLanded;
  final VoidCallback onDone;

  @override
  State<_ThrowView> createState() => _ThrowViewState();
}

class _ThrowViewState extends State<_ThrowView>
    with SingleTickerProviderStateMixin {
  static const double _markSize = 64;

  late final Duration _fly = widget.data.reduced
      ? Duration.zero
      : _flight(widget.data.kind);
  late final AnimationController _c;
  bool _landed = false;

  @override
  void initState() {
    super.initState();
    _c =
        AnimationController(
            vsync: this,
            duration: _fly + _impact,
            // With "remove animations" on, a normal controller runs 20 times
            // faster and the still mark would only flash.
            animationBehavior: AnimationBehavior.preserve,
          )
          ..addListener(_onTick)
          ..addStatusListener((s) {
            if (s == AnimationStatus.completed) widget.onDone();
          })
          ..forward();
  }

  double get _ms => _c.value * _c.duration!.inMilliseconds;

  void _onTick() {
    if (_landed || _ms < _fly.inMilliseconds) return;
    _landed = true;
    widget.onLanded();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final fly = _fly.inMilliseconds;
        final ms = _ms;
        final children = ms < fly
            ? [_flying(ms / fly)]
            : _marks(((ms - fly) / _impact.inMilliseconds).clamp(0.0, 1.0));
        return Stack(clipBehavior: Clip.none, children: children);
      },
    );
  }

  Widget _at(
    Offset center,
    double size,
    Widget child, {
    double angle = 0,
    double scaleX = 1,
    double scaleY = 1,
    double opacity = 1,
  }) => Positioned(
    left: center.dx - size / 2,
    top: center.dy - size / 2,
    width: size,
    height: size,
    child: Opacity(
      opacity: opacity.clamp(0.0, 1.0),
      child: Transform.rotate(
        angle: angle,
        child: Transform.scale(scaleX: scaleX, scaleY: scaleY, child: child),
      ),
    ),
  );

  double get _objectSize => widget.data.kind == VerdictKind.tomato ? 30 : 36;

  Widget _object() =>
      VerdictIcon(widget.data.kind, size: _objectSize, art: VerdictArt.object);

  /// The tomato is lobbed high and slows down; the brick stays low, gains
  /// speed and turns more than once.
  Widget _flying(double t) {
    final d = widget.data;
    final tomato = d.kind == VerdictKind.tomato;
    final u = tomato
        ? Curves.easeOut.transform(t)
        : const Cubic(0.5, 0, 0.9, 0.6).transform(t);
    final lift = (tomato ? 70 : 26) * 4 * u * (1 - u);
    return _at(
      Offset.lerp(d.from, d.to, u)! - Offset(0, lift),
      _objectSize,
      KeyedSubtree(key: const Key('verdict-throw-flying'), child: _object()),
      angle: u * (tomato ? 150 : 380) * math.pi / 180,
    );
  }

  List<Widget> _marks(double t) {
    final d = widget.data;
    // Full until 0.65, then out; the reduced mark fades in too.
    final out = t < 0.65 ? 1.0 : (1 - t) / 0.35;
    final opacity = d.reduced && t < 0.2 ? t / 0.2 : out;
    if (d.kind == VerdictKind.tomato) {
      // Flattens on impact, settles, then runs down a little.
      final squash = d.reduced || t > 0.2
          ? 0.0
          : math.sin(t / 0.2 * math.pi) * 0.25;
      final grow = d.reduced ? 1.0 : (0.3 + t / 0.08 * 0.7).clamp(0.3, 1.0);
      final drip = d.reduced ? 0.0 : 8 * t * t;
      return [
        _at(
          d.to + Offset(0, drip),
          _markSize,
          SvgPicture.asset(_splatAsset, key: const Key('verdict-throw-splat')),
          scaleX: grow * (1 + squash),
          scaleY: grow * (1 - squash),
          opacity: opacity,
        ),
      ];
    }
    final crack = _at(
      d.to,
      _markSize,
      SvgPicture.asset(
        _crackAsset,
        key: const Key('verdict-throw-crack'),
        colorFilter: ColorFilter.mode(
          verdictColor(context, VerdictKind.brick),
          BlendMode.srcIn,
        ),
      ),
      opacity: opacity,
    );
    // The brick bounces off and falls with three chips; gone by 0.55.
    final f = t / 0.55;
    if (d.reduced || f >= 1) return [crack];
    final fade = f < 0.5 ? 1.0 : (1 - f) * 2;
    Offset fall(double dx, double up, double down) =>
        d.to + Offset(dx * f, -up * 4 * f * (1 - f) + down * f * f);
    return [
      crack,
      for (final (i, dx) in const [(0, -50.0), (1, -8.0), (2, 36.0)])
        _at(
          fall(dx, 28, 30),
          7,
          const DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.brick,
              borderRadius: BorderRadius.all(Radius.circular(1.5)),
            ),
          ),
          angle: f * (3 + i),
          opacity: fade,
        ),
      _at(
        fall(30, 16, 48),
        _objectSize,
        _object(),
        angle: (380 + 120 * f) * math.pi / 180,
        opacity: fade,
      ),
    ];
  }
}
