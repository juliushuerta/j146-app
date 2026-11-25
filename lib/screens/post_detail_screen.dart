import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/announcement.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/post_cards.dart';

/// The full text of an announcement, event or verse.
class PostDetailScreen extends StatelessWidget {
  const PostDetailScreen({super.key, required this.post});

  final Announcement post;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isVerse = post.kind == PostKind.verse;
    final at = post.eventAt;

    return Scaffold(
      appBar: AppBar(title: Text(post.kind.label)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          if (isVerse)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: AppColors.heroGradient(theme.brightness),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(
                    post.body,
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'serif',
                      fontSize: 26,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(post.title,
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18)),
                ],
              ),
            )
          else ...[
            Row(
              children: [
                Icon(post.kind.icon, size: 18, color: scheme.primary),
                const SizedBox(width: 6),
                Text(post.kind.label.toUpperCase(),
                    style: theme.textTheme.labelMedium
                        ?.copyWith(color: scheme.primary, letterSpacing: 1)),
                if (post.pinned) ...[
                  const SizedBox(width: 12),
                  Icon(Icons.push_pin, size: 16, color: scheme.primary),
                  Text(' Pinned',
                      style: theme.textTheme.labelMedium
                          ?.copyWith(color: scheme.primary)),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Text(post.title,
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold)),
          ],
          const SizedBox(height: 12),
          Text(
            [
              postAudience(post),
              'Posted ${dateFormat.format(post.createdAt)}',
              if (post.author.isNotEmpty) 'by ${post.author}',
            ].join(' · '),
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.outline),
          ),
          if (post.kind == PostKind.event &&
              (at != null || post.location.isNotEmpty)) ...[
            const SizedBox(height: 20),
            Card(
              margin: EdgeInsets.zero,
              color: scheme.secondaryContainer,
              child: Column(
                children: [
                  if (at != null)
                    ListTile(
                      leading: const Icon(Icons.calendar_today),
                      title: Text(DateFormat('EEEE, MMMM d, y').format(at)),
                      subtitle: Text(timeFormat.format(at)),
                    ),
                  if (post.location.isNotEmpty)
                    ListTile(
                      leading: const Icon(Icons.place_outlined),
                      title: Text(post.location),
                    ),
                ],
              ),
            ),
          ],
          if (!isVerse && post.body.isNotEmpty) ...[
            const SizedBox(height: 20),
            SelectableText(
              post.body,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
            ),
          ],
        ],
      ),
    );
  }
}
