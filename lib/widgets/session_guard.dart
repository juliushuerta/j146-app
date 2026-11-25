import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// Signs the user out after [timeout] with no touches, or when the app comes
/// back after being in the background for [timeout] or longer. On any
/// sign-out it closes open pages so the login screen is what's showing.
class SessionGuard extends StatefulWidget {
  const SessionGuard({
    super.key,
    required this.navigatorKey,
    required this.messengerKey,
    required this.child,
    this.timeout = const Duration(minutes: 10),
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final GlobalKey<ScaffoldMessengerState> messengerKey;
  final Widget child;
  final Duration timeout;

  @override
  State<SessionGuard> createState() => _SessionGuardState();
}

class _SessionGuardState extends State<SessionGuard>
    with WidgetsBindingObserver {
  StreamSubscription<User?>? _auth;
  Timer? _idle;
  DateTime? _backgroundedAt;
  bool _signedIn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _auth = FirebaseAuth.instance.authStateChanges().listen(_onAuthChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _auth?.cancel();
    _idle?.cancel();
    super.dispose();
  }

  void _onAuthChanged(User? user) {
    final wasSignedIn = _signedIn;
    _signedIn = user != null;
    if (_signedIn) {
      _resetIdle();
    } else {
      _idle?.cancel();
      // Close any pages opened on top of the home screen (scanner, details…)
      // so the login screen underneath is visible.
      if (wasSignedIn) {
        widget.navigatorKey.currentState?.popUntil((r) => r.isFirst);
      }
    }
  }

  void _resetIdle() {
    _idle?.cancel();
    if (_signedIn) {
      _idle = Timer(widget.timeout, () => _expire());
    }
  }

  Future<void> _expire() async {
    if (!_signedIn) return;
    await FirebaseAuth.instance.signOut();
    final minutes = widget.timeout.inMinutes;
    widget.messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('For your security you were signed out after '
            '$minutes minutes of inactivity. Please log in again.'),
        duration: const Duration(seconds: 6),
      ));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        _backgroundedAt ??= DateTime.now();
      case AppLifecycleState.resumed:
        final since = _backgroundedAt;
        _backgroundedAt = null;
        if (since != null &&
            DateTime.now().difference(since) >= widget.timeout) {
          _expire();
        } else {
          _resetIdle();
        }
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Any touch anywhere counts as activity.
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _resetIdle(),
      child: widget.child,
    );
  }
}
