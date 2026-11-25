import 'dart:async';

import 'package:flutter/material.dart';

import '../../churches.dart';
import '../../data/db.dart';
import '../../models/app_user.dart';
import '../../models/attendance.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import '../../widgets/pressable.dart';
import '../../widgets/user_avatar.dart';

/// A member's details and every service they've attended.
class MemberDetailScreen extends StatefulWidget {
  const MemberDetailScreen({super.key, required this.member});

  final AppUser member;

  @override
  State<MemberDetailScreen> createState() => _MemberDetailScreenState();
}

class _MemberDetailScreenState extends State<MemberDetailScreen> {
  late final _records = Db.watchForMember(widget.member.uid);

  /// Kept live so changes (like a new church) show right away.
  late AppUser _member = widget.member;
  StreamSubscription<AppUser?>? _profile;

  @override
  void initState() {
    super.initState();
    _profile = Db.watchUser(widget.member.uid).listen((u) {
      if (u != null && mounted) setState(() => _member = u);
    });
  }

  @override
  void dispose() {
    _profile?.cancel();
    super.dispose();
  }

  Future<void> _changeChurch() async {
    final m = _member;
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final theme = Theme.of(context);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Change church',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text('for ${m.name}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant)),
                const SizedBox(height: 16),
                for (final c in churches) ...[
                  AppTile(
                    leading: IconBadge(Icons.church,
                        filled: c.id == m.churchId),
                    title: c.name,
                    subtitle: c.id == m.churchId ? 'Current church' : null,
                    trailing: c.id == m.churchId
                        ? Icon(Icons.check_circle,
                            color: theme.colorScheme.primary)
                        : null,
                    onTap: () => Navigator.pop(context, c.id),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        );
      },
    );
    if (picked == null || picked == m.churchId || !mounted) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const IconBadge(Icons.swap_horiz, size: 56),
        title: const Text('Change church?'),
        content: Text(
          'Move ${m.name} from ${churchName(m.churchId)} to '
          '${churchName(picked)}?\n\n'
          'Past attendance keeps the church they had at the time.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Change'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await Db.setUserChurch(m.uid, picked);
      if (mounted) {
        showSnack(context, '${m.name} is now in ${churchName(picked)}');
      }
    } catch (e) {
      if (mounted) showSnack(context, 'Could not change church: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = _member;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Member')),
      body: StreamBuilder<List<Attendance>>(
        stream: _records,
        builder: (context, snap) {
          final records = snap.data ?? const [];
          final now = DateTime.now();
          final thisMonth = records
              .where((r) =>
                  r.checkedInAt.year == now.year &&
                  r.checkedInAt.month == now.month)
              .length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              // Header
              Center(child: UserAvatar(name: m.name, photo: m.photo, size: 96)),
              const SizedBox(height: 12),
              Text(m.name,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(m.email,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant)),
              const SizedBox(height: 10),
              Center(
                child: StatusPill(m.isAdmin ? 'Admin' : 'Member',
                    strong: m.isAdmin,
                    icon: m.isAdmin ? Icons.verified_user : Icons.person),
              ),
              const SizedBox(height: 20),

              // Stats
              Container(
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    _stat(context, snap.hasData ? '$thisMonth' : '…',
                        'This month'),
                    Container(
                        width: 1, height: 40, color: scheme.outlineVariant),
                    _stat(context, snap.hasData ? '${records.length}' : '…',
                        'All time'),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Details
              Container(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    _info(context, Icons.church, 'Church originated',
                        churchName(m.churchId),
                        trailing: FilledButton.tonal(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 40),
                            padding:
                                const EdgeInsets.symmetric(horizontal: 16),
                          ),
                          onPressed: _changeChurch,
                          child: const Text('Change'),
                        )),
                    _info(
                        context,
                        Icons.cake_outlined,
                        'Date of birth',
                        m.dateOfBirth == null
                            ? '—'
                            : '${dateFormat.format(m.dateOfBirth!)}'
                                ' · age ${m.age}'),
                    _info(context, Icons.phone_outlined, 'Phone',
                        m.phone.isEmpty ? '—' : m.phone),
                    _info(context, Icons.mail_outline, 'Email', m.email),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Text('Attendance',
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              if (snap.hasError)
                Text('Could not load attendance: ${snap.error}'),
              if (snap.hasData && records.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text('No check-ins yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: scheme.onSurfaceVariant)),
                ),
              for (final r in records) ...[
                AppTile(
                  leading: IconBadge(
                      r.isVisit ? Icons.waving_hand_outlined : Icons.check),
                  title: r.serviceName,
                  subtitle: '${churchName(r.churchId)} · '
                      '${dateTimeFormat.format(r.checkedInAt)}',
                  trailing: r.isVisit
                      ? const StatusPill('Visitor', strong: true)
                      : null,
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _stat(BuildContext context, String value, String label) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: theme.textTheme.headlineLarge
                  ?.copyWith(color: theme.colorScheme.primary)),
          Text(label,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }

  Widget _info(BuildContext context, IconData icon, String label, String value,
      {Widget? trailing}) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          IconBadge(icon, size: 40),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant)),
                Text(value,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing],
        ],
      ),
    );
  }
}
