import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../churches.dart';
import '../../data/db.dart';
import '../../data/push.dart';
import '../../models/announcement.dart';
import '../../models/app_user.dart';
import '../../models/attendance.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import '../../widgets/post_cards.dart';
import '../../widgets/pressable.dart';
import '../../widgets/profile_menu.dart';
import '../../widgets/user_avatar.dart';
import '../post_detail_screen.dart';
import '../profile_form_screen.dart';
import 'my_attendance_screen.dart';
import 'scan_screen.dart';

/// The member's home feed. Everything below the check-in card stays locked
/// until the member has checked in to a service today.
class MemberHome extends StatefulWidget {
  const MemberHome({super.key, required this.user});

  final AppUser user;

  @override
  State<MemberHome> createState() => _MemberHomeState();
}

class _MemberHomeState extends State<MemberHome> {
  late final Stream<List<Attendance>> _attendance =
      Db.watchForMember(widget.user.uid);
  final Stream<List<Announcement>> _posts = Db.watchAnnouncements();

  @override
  void initState() {
    super.initState();
    Push.subscribeMember(widget.user.churchId);
  }

  @override
  void didUpdateWidget(MemberHome old) {
    super.didUpdateWidget(old);
    // An admin moved this member to another church.
    if (old.user.churchId != widget.user.churchId) {
      Push.subscribeMember(widget.user.churchId);
    }
  }

  void _scan() => Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ScanScreen(user: widget.user)));

  void _open(Announcement post) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => PostDetailScreen(post: post)));

  void _history(bool unlocked) {
    if (!unlocked) {
      showSnack(context, 'Check in to a service first to see your history.');
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => MyAttendanceScreen(uid: widget.user.uid)));
  }

  void _editProfile() => Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ProfileFormScreen.edit(existing: widget.user)));

  Widget _quickActions(bool unlocked) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          QuickAction(
            icon: Icons.qr_code_scanner,
            label: 'Scan',
            primary: true,
            onTap: _scan,
          ),
          QuickAction(
            icon: Icons.history,
            label: 'History',
            locked: !unlocked,
            onTap: () => _history(unlocked),
          ),
          QuickAction(
            icon: Icons.person_outline,
            label: 'Profile',
            onTap: _editProfile,
          ),
          QuickAction(
            icon: Icons.logout,
            label: 'Sign out',
            onTap: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('J146'),
        actions: [
          ProfileMenu(user: widget.user),
          const SizedBox(width: 4),
        ],
      ),
      body: StreamBuilder<List<Attendance>>(
        stream: _attendance,
        builder: (context, attSnap) {
          if (attSnap.hasError) return ErrorView(error: attSnap.error);
          if (!attSnap.hasData) return const LoadingView();
          final records = attSnap.data!;
          final now = DateTime.now();
          final today =
              records.where((r) => isSameDay(r.checkedInAt, now)).toList();
          final unlocked = today.isNotEmpty;

          return StreamBuilder<List<Announcement>>(
            stream: _posts,
            builder: (context, postSnap) {
              // Every church's posts are visible to everyone, no scan needed.
              final posts = postSnap.data ?? const <Announcement>[];
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  Row(
                    children: [
                      Expanded(
                          child: _Greeting(name: widget.user.firstName)),
                      Pressable(
                        onTap: _editProfile,
                        child: UserAvatar(
                          name: widget.user.name,
                          photo: widget.user.photo,
                          size: 60,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _quickActions(unlocked),
                  const SizedBox(height: 24),
                  _CheckInCard(today: today, onScan: _scan),
                  const SizedBox(height: 24),
                  if (postSnap.hasError)
                    ErrorView(error: postSnap.error)
                  else if (!postSnap.hasData)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: LoadingView(),
                    )
                  else
                    ..._feed(context, posts),
                  const SizedBox(height: 16),
                  const _SectionTitle('Your attendance'),
                  if (unlocked)
                    _AttendanceSummary(
                      records: records,
                      onTap: () => _history(true),
                    )
                  else
                    _LockedCard(onScan: _scan),
                ],
              );
            },
          );
        },
      ),
    );
  }

  List<Widget> _feed(BuildContext context, List<Announcement> posts) {
    // Newest verse on top as the Verse of the Day.
    final verse = posts.where((p) => p.kind == PostKind.verse).firstOrNull;

    // One timeline of announcements and events from every church, newest
    // first. Pinned posts stay at the top. Events whose date has passed
    // are left out.
    final timeline = posts
        .where((p) =>
            p.kind == PostKind.announcement ||
            (p.kind == PostKind.event && !p.isPastEvent))
        .toList()
      ..sort((a, b) {
        if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
        return b.createdAt.compareTo(a.createdAt);
      });

    return [
      if (verse != null) ...[
        VerseCard(post: verse, onTap: () => _open(verse)),
        const SizedBox(height: 28),
      ],
      const _SectionTitle('Announcements & events'),
      if (timeline.isEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text('Nothing new right now.',
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
        )
      else
        for (final p in timeline) ...[
          PostCard(post: p, onTap: () => _open(p)),
          const SizedBox(height: 12),
        ],
    ];
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 18
            ? 'Good afternoon'
            : 'Good evening';
    final firstName = name.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(DateFormat('EEEE, MMMM d').format(DateTime.now()).toUpperCase(),
            style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.outline,
                fontWeight: FontWeight.w700,
                letterSpacing: 1)),
        const SizedBox(height: 4),
        Text('$greeting,\n$firstName',
            style: theme.textTheme.headlineMedium?.copyWith(height: 1.15)),
      ],
    );
  }
}

class _CheckInCard extends StatelessWidget {
  const _CheckInCard({required this.today, required this.onScan});

  final List<Attendance> today;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (today.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const IconBadge(Icons.qr_code_2, size: 44, filled: true),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("You haven't checked in today",
                          style: theme.textTheme.titleMedium?.copyWith(
                              color: scheme.onPrimaryContainer,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text('Scan the QR code at your service.',
                          style: TextStyle(color: scheme.onPrimaryContainer)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onScan,
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Scan to check in'),
              ),
            ),
          ],
        ),
      );
    }

    final latest = today.first;
    return Pressable(
      onTap: onScan,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            const IconBadge(Icons.check, size: 48, filled: true),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("You're checked in today",
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(
                    '${latest.serviceName} · ${churchName(latest.churchId)}'
                    ' · ${timeFormat.format(latest.checkedInAt)}',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  if (latest.isVisit) ...[
                    const SizedBox(height: 6),
                    StatusPill('Visiting ${churchName(latest.churchId)}',
                        strong: true, icon: Icons.waving_hand_outlined),
                  ],
                ],
              ),
            ),
            Icon(Icons.qr_code_scanner, color: scheme.primary),
          ],
        ),
      ),
    );
  }
}

class _LockedCard extends StatelessWidget {
  const _LockedCard({required this.onScan});

  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Pressable(
      onTap: onScan,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          children: [
            const IconBadge(Icons.lock_outline, size: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Check in to see your attendance',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text('Scan the QR code at a service to unlock it.',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
            Icon(Icons.qr_code_scanner, color: scheme.primary),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
      );
}

class _AttendanceSummary extends StatelessWidget {
  const _AttendanceSummary({required this.records, required this.onTap});

  final List<Attendance> records;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = DateTime.now();
    final thisMonth = records
        .where((r) =>
            r.checkedInAt.year == now.year && r.checkedInAt.month == now.month)
        .length;

    Widget stat(String value, String label) => Expanded(
          child: Column(
            children: [
              Text(value,
                  style: theme.textTheme.headlineLarge
                      ?.copyWith(color: scheme.primary)),
              Text(label,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant)),
            ],
          ),
        );

    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          children: [
            Row(
              children: [
                stat('$thisMonth', 'This month'),
                Container(width: 1, height: 40, color: scheme.outlineVariant),
                stat('${records.length}', 'All time'),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('See history',
                    style: theme.textTheme.labelLarge
                        ?.copyWith(color: scheme.primary)),
                Icon(Icons.chevron_right, size: 18, color: scheme.primary),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
