import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../screens/profile_form_screen.dart';
import 'user_avatar.dart';

/// App bar menu with the user's name, edit profile and sign out.
class ProfileMenu extends StatelessWidget {
  const ProfileMenu({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Account',
      iconSize: 36,
      icon: UserAvatar(name: user.name, photo: user.photo, size: 34),
      onSelected: (v) async {
        if (v == 'edit') {
          Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => ProfileFormScreen.edit(existing: user)));
        } else if (v == 'signout') {
          await FirebaseAuth.instance.signOut();
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          child: Text('${user.name}\n${user.email}'),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(value: 'edit', child: Text('Edit profile')),
        const PopupMenuItem(value: 'signout', child: Text('Sign out')),
      ],
    );
  }
}
