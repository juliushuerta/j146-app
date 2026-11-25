import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../data/db.dart';
import '../models/app_user.dart';
import '../widgets/common.dart';
import 'admin/admin_home.dart';
import 'login_screen.dart';
import 'member/member_home.dart';
import 'profile_form_screen.dart';

/// Shows login when signed out, profile setup if the profile is missing,
/// otherwise the member or admin home depending on the user's role.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingView());
        }
        final user = snap.data;
        if (user == null) return const LoginScreen();
        return _ProfileGate(key: ValueKey(user.uid), user: user);
      },
    );
  }
}

class _ProfileGate extends StatefulWidget {
  const _ProfileGate({super.key, required this.user});

  final User user;

  @override
  State<_ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<_ProfileGate> {
  late final Stream<AppUser?> _profile = Db.watchUser(widget.user.uid);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: _profile,
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(
            body: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ErrorView(error: snap.error),
                TextButton(
                  onPressed: FirebaseAuth.instance.signOut,
                  child: const Text('Sign out'),
                ),
              ],
            ),
          );
        }
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingView());
        }
        final profile = snap.data;
        if (profile == null) {
          return ProfileFormScreen.complete(
            uid: widget.user.uid,
            email: widget.user.email ?? '',
          );
        }
        return profile.isAdmin
            ? AdminHome(user: profile)
            : MemberHome(user: profile);
      },
    );
  }
}
