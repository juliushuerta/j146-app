import 'package:flutter/material.dart';

import '../../churches.dart';
import '../../data/db.dart';
import '../../models/app_user.dart';
import '../../widgets/common.dart';
import '../../widgets/pressable.dart';
import '../../widgets/user_avatar.dart';
import 'church_filter.dart';
import 'member_detail_screen.dart';

class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  final _users = Db.watchAllUsers();
  final _search = TextEditingController();
  String? _churchId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(AppUser u) {
    if (_churchId != null && u.churchId != _churchId) return false;
    final q = _search.text.trim().toLowerCase();
    return q.isEmpty ||
        u.name.toLowerCase().contains(q) ||
        u.email.toLowerCase().contains(q) ||
        (q.replaceAll(RegExp(r'\D'), '').length >= 3 &&
            u.phone.contains(q.replaceAll(RegExp(r'\D'), '')));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: TextField(
            controller: _search,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Search name, email or phone',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(99),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(99),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(99),
                borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.primary, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        ChurchFilter(
          value: _churchId,
          onChanged: (v) => setState(() => _churchId = v),
        ),
        Expanded(
          child: StreamBuilder<List<AppUser>>(
            stream: _users,
            builder: (context, snap) {
              if (snap.hasError) return ErrorView(error: snap.error);
              if (!snap.hasData) return const LoadingView();
              final list = snap.data!.where(_matches).toList();
              if (list.isEmpty) {
                return const EmptyState(
                    icon: Icons.people_outline, message: 'No members found.');
              }
              final scheme = Theme.of(context).colorScheme;
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                itemCount: list.length + 1,
                itemBuilder: (context, i) {
                  if (i == 0) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
                      child: Text(
                        '${list.length} member${list.length == 1 ? '' : 's'}',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurfaceVariant),
                      ),
                    );
                  }
                  final u = list[i - 1];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppTile(
                      leading: UserAvatar(name: u.name, photo: u.photo),
                      title: u.name,
                      subtitle: [
                        churchName(u.churchId),
                        if (u.age != null) 'Age ${u.age}',
                      ].join(' · '),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (u.isAdmin) const StatusPill('Admin', strong: true),
                          Icon(Icons.chevron_right, color: scheme.outline),
                        ],
                      ),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => MemberDetailScreen(member: u))),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
