import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_motion.dart';

/// Press feedback for anything tappable: the child shrinks to [pressedScale]
/// while it is pressed and goes back on release or cancel, and a light haptic
/// tick is given when a tap completes.
///
/// It does not do the tapping itself. [builder] receives a wrapped [onTap]
/// (null when [onTap] is null) that the child hands to its own InkWell, button
/// or GestureDetector, so ripples, the tap area and the accessibility labels
/// stay exactly as they were. With [onTap] null the child is disabled: no
/// scale and no haptic.
///
/// The press is followed with raw pointer events, which do not take part in
/// the gesture arena: the scale starts at once even for a quick tap, and it
/// goes back when the finger moves further than a tap may (a scroll). A
/// PressableScale inside another one (a button on a card) claims the press, so
/// only the inner one scales.
class PressableScale extends StatefulWidget {
  const PressableScale({super.key, required this.onTap, required this.builder});

  static const double pressedScale = 0.97;

  final VoidCallback? onTap;
  final Widget Function(BuildContext context, VoidCallback? onTap) builder;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;
  int? _pointer;
  Offset _downAt = Offset.zero;

  /// Pointers that a PressableScale further down has claimed.
  final Set<int> _claimed = {};

  bool get _enabled => widget.onTap != null;

  @override
  void didUpdateWidget(PressableScale oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled) {
      _pointer = null;
      _pressed = false;
    }
  }

  void _handleTap() {
    final onTap = widget.onTap;
    if (onTap == null) return;
    HapticFeedback.lightImpact().catchError((Object _) {});
    onTap();
  }

  void _down(PointerDownEvent event) {
    if (!_enabled || _pointer != null || _claimed.contains(event.pointer)) {
      return;
    }
    // Pointer events reach the innermost listener first, so the outer one
    // sees this claim before it looks at the same pointer.
    context
        .getInheritedWidgetOfExactType<_PressScope>()
        ?.claimed
        .add(event.pointer);
    _pointer = event.pointer;
    _downAt = event.position;
    setState(() => _pressed = true);
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    if ((event.position - _downAt).distance > kTouchSlop) _release();
  }

  void _end(PointerEvent event) {
    _claimed.remove(event.pointer);
    if (event.pointer == _pointer) _release();
  }

  void _release() {
    _pointer = null;
    if (_pressed && mounted) setState(() => _pressed = false);
  }

  @override
  Widget build(BuildContext context) {
    return _PressScope(
      claimed: _claimed,
      child: Listener(
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _end,
        onPointerCancel: _end,
        child: AnimatedScale(
          scale: _pressed ? PressableScale.pressedScale : 1,
          duration: AppMotion.of(context, AppMotion.short),
          curve: AppMotion.curve,
          child: widget.builder(context, _enabled ? _handleTap : null),
        ),
      ),
    );
  }
}

class _PressScope extends InheritedWidget {
  const _PressScope({required this.claimed, required super.child});

  final Set<int> claimed;

  @override
  bool updateShouldNotify(_PressScope oldWidget) => false;
}
