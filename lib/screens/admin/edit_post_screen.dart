import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../churches.dart';
import '../../data/db.dart';
import '../../models/announcement.dart';
import '../../widgets/common.dart';
import '../post_detail_screen.dart';

/// Create or edit an announcement, event or verse.
class EditPostScreen extends StatefulWidget {
  const EditPostScreen({super.key, this.existing, required this.author});

  final Announcement? existing;
  final String author;

  @override
  State<EditPostScreen> createState() => _EditPostScreenState();
}

class _EditPostScreenState extends State<EditPostScreen> {
  final _formKey = GlobalKey<FormState>();
  late PostKind _kind = widget.existing?.kind ?? PostKind.announcement;
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _body = TextEditingController(text: widget.existing?.body);
  late final _location = TextEditingController(text: widget.existing?.location);
  late String _churchId =
      widget.existing?.churchId ?? Announcement.allChurches;
  late bool _pinned = widget.existing?.pinned ?? false;
  late DateTime? _eventAt = widget.existing?.eventAt;
  bool _notify = true;
  bool _busy = false;

  bool get _isNew => widget.existing == null;

  /// Only new announcements and events can send a push.
  bool get _canNotify => _isNew && _kind != PostKind.verse;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _location.dispose();
    super.dispose();
  }

  Announcement _draft() => Announcement(
        id: widget.existing?.id ?? '',
        kind: _kind,
        title: _title.text.trim(),
        body: _body.text.trim(),
        churchId: _churchId,
        pinned: _pinned,
        createdAt: widget.existing?.createdAt ?? DateTime.now(),
        eventAt: _kind == PostKind.event ? _eventAt : null,
        location: _kind == PostKind.event ? _location.text.trim() : '',
        author: widget.existing?.author ?? widget.author,
      );

  Future<void> _pickEventDate() async {
    final now = DateTime.now();
    final base = _eventAt ?? DateTime(now.year, now.month, now.day, 9);
    final date = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(base));
    if (time == null) return;
    setState(() => _eventAt =
        DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final notify = _canNotify && _notify;
      await Db.saveAnnouncement(widget.existing?.id, _draft(), notify: notify);
      if (!mounted) return;
      showSnack(context,
          _isNew ? (notify ? 'Posted and members notified' : 'Posted') : 'Saved');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Could not save: $e');
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete this post?'),
        content: const Text('Members will no longer see it.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Db.deleteAnnouncement(widget.existing!.id);
      if (!mounted) return;
      showSnack(context, 'Deleted');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showSnack(context, 'Could not delete: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isVerse = _kind == PostKind.verse;
    final isEvent = _kind == PostKind.event;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'New post' : 'Edit post'),
        actions: [
          IconButton(
            tooltip: 'Preview',
            icon: const Icon(Icons.visibility_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => PostDetailScreen(post: _draft()))),
          ),
          if (!_isNew)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: _busy ? null : _delete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<PostKind>(
              segments: const [
                ButtonSegment(
                    value: PostKind.announcement,
                    icon: Icon(Icons.campaign),
                    label: Text('News')),
                ButtonSegment(
                    value: PostKind.event,
                    icon: Icon(Icons.event),
                    label: Text('Event')),
                ButtonSegment(
                    value: PostKind.verse,
                    icon: Icon(Icons.menu_book),
                    label: Text('Verse')),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() => _kind = s.first),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: isVerse ? 'Bible reference' : 'Title',
                hintText: isVerse ? 'e.g. John 3:16' : null,
                border: const OutlineInputBorder(),
              ),
              validator: (v) => (v ?? '').trim().isEmpty
                  ? (isVerse ? 'Enter the reference' : 'Enter a title')
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _body,
              minLines: 5,
              maxLines: 15,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: isVerse ? 'Verse text' : 'Details',
                alignLabelWithHint: true,
                border: const OutlineInputBorder(),
              ),
              validator: (v) => isVerse && (v ?? '').trim().isEmpty
                  ? 'Enter the verse'
                  : null,
            ),
            if (isEvent) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _pickEventDate,
                icon: const Icon(Icons.calendar_today),
                label: Text(_eventAt == null
                    ? 'Pick date and time'
                    : DateFormat('EEE, MMM d, y · h:mm a').format(_eventAt!)),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _location,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Location (optional)',
                  prefixIcon: Icon(Icons.place_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _churchId,
              decoration: const InputDecoration(
                labelText: 'Show to',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(
                    value: Announcement.allChurches,
                    child: Text('All churches')),
                for (final c in churches)
                  DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              onChanged: (v) =>
                  setState(() => _churchId = v ?? Announcement.allChurches),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Pin to top'),
              value: _pinned,
              onChanged: (v) => setState(() => _pinned = v),
            ),
            if (_canNotify)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Notify members'),
                subtitle: Text(_churchId == Announcement.allChurches
                    ? 'Send a push notification to all churches'
                    : 'Send a push notification to ${churchName(_churchId)}'),
                value: _notify,
                onChanged: (v) => setState(() => _notify = v),
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _busy ? null : _save,
              icon: const Icon(Icons.send),
              label: Text(_isNew ? 'Post' : 'Save changes'),
            ),
            if (isVerse) ...[
              const SizedBox(height: 12),
              const Text(
                'Members see the newest verse as the Verse of the Day.',
                textAlign: TextAlign.center,
              ),
            ],
            if (isEvent && _eventAt == null) ...[
              const SizedBox(height: 12),
              const Text(
                'Add a date to show this under Upcoming events.',
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
