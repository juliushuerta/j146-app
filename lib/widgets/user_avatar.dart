import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'pressable.dart';

/// The member's profile picture in a circle, or their initial if none.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.photo,
    this.size = 44,
  });

  final String name;
  final Uint8List? photo;
  final double size;

  @override
  Widget build(BuildContext context) {
    final bytes = photo;
    if (bytes == null) return InitialAvatar(name, size: size);
    return ClipOval(
      child: Image.memory(
        bytes,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => InitialAvatar(name, size: size),
      ),
    );
  }
}
