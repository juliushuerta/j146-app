import 'package:flutter/material.dart';

import '../../data/db.dart';
import '../../models/announcement.dart';
import '../../widgets/common.dart';
import '../../widgets/post_cards.dart';
import '../../widgets/pressable.dart';
import 'edit_post_screen.dart';

/// Admin list of every post (announcements, events, verses). Events whose
/// day is over are moved to a collapsed "Past events" section; members no
/// longer see them.
class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key, required this.author});

  /// Saved on new posts as "by …".
  final String author;

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  final _posts = Db.watchAnnouncements();
  bool _showPast = false;

  void _edit([Announcement? post]) => Navigator.of(context).push(
      MaterialPageRoute(
          builder: (_) => EditPostScreen(existing: post, author: widget.author)));

  Future<void> _deleteAll(List<Announcement> past) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const IconBadge(Icons.delete_outline, size: 56),
        title: Text('Delete ${past.length} past '
            'event${past.length == 1 ? '' : 's'}?'),
        content: const Text(
          'Members already don\'t see these. This removes them for good.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete all')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      for (final p in past) {
        await Db.deleteAnnouncement(p.id);
      }
      if (mounted) showSnack(context, 'Deleted ${past.length} past events');
    } catch (e) {
      if (mounted) showSnack(context, 'Could not delete: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<Announcement>>(
        stream: _posts,
        builder: (context, snap) {
          if (snap.hasError) return ErrorView(error: snap.error);
          if (!snap.hasData) return const LoadingView();
          final all = snap.data!;
          final current = all.where((p) => !p.isPastEvent).toList();
          final past = all.where((p) => p.isPastEvent).toList()
            ..sort((a, b) => b.eventAt!.compareTo(a.eventAt!));

          if (all.isEmpty) {
            return const EmptyState(
              icon: Icons.campaign_outlined,
              message: 'No posts yet.\nTap "New post" to add an announcement, '
                  'event or verse of the day.',
            );
          }

          final theme = Theme.of(context);
          final scheme = theme.colorScheme;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              if (current.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text('No current posts.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: scheme.onSurfaceVariant)),
                ),
              for (final p in current) ...[
                PostCard(post: p, onTap: () => _edit(p)),
                const SizedBox(height: 12),
              ],
              if (past.isNotEmpty) ...[
                const SizedBox(height: 12),
                AppTile(
                  leading: const IconBadge(Icons.history),
                  title: 'Past events (${past.length})',
                  subtitle: 'Hidden from members',
                  trailing: Icon(
                      _showPast ? Icons.expand_less : Icons.expand_more,
                      color: scheme.primary),
                  onTap: () => setState(() => _showPast = !_showPast),
                ),
                if (_showPast) ...[
                  const SizedBox(height: 12),
                  for (final p in past) ...[
                    Opacity(
                      opacity: 0.6,
                      child: PostCard(post: p, onTap: () => _edit(p)),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Center(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: scheme.error,
                        side: BorderSide(color: scheme.error, width: 1.5),
                      ),
                      onPressed: () => _deleteAll(past),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Delete all past events'),
                    ),
                  ),
                ],
              ],
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _edit,
        icon: const Icon(Icons.add),
        label: const Text('New post'),
      ),
    );
  }
}
