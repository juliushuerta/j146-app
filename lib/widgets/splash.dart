import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The splash background; matches the logo's own background exactly.
const splashColor = Color(0xFF070711);

/// On-screen width of the logo on the native splash (Android 12+ shows the
/// splash icon at 288dp, and the logo fills 55% of it). Keeping the Flutter
/// logo the same size makes the hand-off from the native splash seamless.
const splashLogoWidth = 288 * 0.55;

/// Covers [child] with the logo, then zooms through the logo and fades out
/// to reveal the app.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.child, this.ready});

  final Widget child;

  /// Optional work to finish (up to a few seconds) before the logo leaves.
  final Future<void>? ready;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    await Future.wait<void>([
      // A short beat on the logo before it moves.
      Future<void>.delayed(const Duration(milliseconds: 650)),
      if (widget.ready != null)
        widget.ready!
            .timeout(const Duration(seconds: 4), onTimeout: () {})
            .catchError((_) {}),
    ]);
    if (!mounted) return;
    await _c.forward();
    if (mounted) setState(() => _done = true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (!_done)
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = _c.value;
              // Pull back slightly, then rush forward through the logo.
              final double scale = t < 0.28
                  ? lerpDouble(1, 0.88, Curves.easeOut.transform(t / 0.28))!
                  : lerpDouble(0.88, 16,
                      Curves.easeInCubic.transform((t - 0.28) / 0.72))!;
              final double opacity = t < 0.55
                  ? 1
                  : 1 - Curves.easeOut.transform((t - 0.55) / 0.45);
              return IgnorePointer(
                ignoring: t > 0.5,
                child: AnnotatedRegion<SystemUiOverlayStyle>(
                  value: SystemUiOverlayStyle.light,
                  child: Opacity(
                    opacity: opacity.clamp(0, 1),
                    child: ColoredBox(
                      color: splashColor,
                      child: Center(
                        child: Transform.scale(
                          scale: scale,
                          child: Image.asset(
                            'assets/logo/j146.png',
                            width: splashLogoWidth,
                            filterQuality: FilterQuality.medium,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
