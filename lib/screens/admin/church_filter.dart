import 'package:flutter/material.dart';

import '../../churches.dart';

/// A horizontal row of chips: All, then each church. Null means All.
class ChurchFilter extends StatelessWidget {
  const ChurchFilter({super.key, required this.value, required this.onChanged});

  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: [
          _chip('All', null),
          for (final c in churches) _chip(c.name, c.id),
        ],
      ),
    );
  }

  Widget _chip(String label, String? id) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: ChoiceChip(
          label: Text(label),
          selected: value == id,
          onSelected: (_) => onChanged(id),
        ),
      );
}
