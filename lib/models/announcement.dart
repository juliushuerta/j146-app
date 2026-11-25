import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// The kinds of posts admins can make.
enum PostKind {
  announcement('Announcement', Icons.campaign),
  event('Event', Icons.event),
  verse('Verse of the Day', Icons.menu_book);

  const PostKind(this.label, this.icon);

  final String label;
  final IconData icon;

  static PostKind parse(String? s) =>
      values.firstWhere((k) => k.name == s, orElse: () => announcement);
}

/// A post on the home feed, stored at `announcements/{id}`.
class Announcement {
  const Announcement({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.churchId,
    required this.pinned,
    required this.createdAt,
    this.eventAt,
    this.location = '',
    this.author = '',
  });

  /// Use as [churchId] for posts shown to every church.
  static const allChurches = 'all';

  final String id;
  final PostKind kind;

  /// For a verse, this is the reference, such as "John 3:16".
  final String title;
  final String body;
  final String churchId;
  final bool pinned;
  final DateTime createdAt;

  /// Events only.
  final DateTime? eventAt;
  final String location;
  final String author;

  /// An event whose day is over (it stays visible for the whole event day).
  bool get isPastEvent {
    if (kind != PostKind.event || eventAt == null) return false;
    final now = DateTime.now();
    return eventAt!.isBefore(DateTime(now.year, now.month, now.day));
  }

  bool isFor(String memberChurchId) =>
      churchId == allChurches || churchId == memberChurchId;

  Map<String, dynamic> toData() => {
        'kind': kind.name,
        'title': title.trim(),
        'body': body.trim(),
        'churchId': churchId,
        'pinned': pinned,
        'eventAt': eventAt == null ? null : Timestamp.fromDate(eventAt!),
        'location': location.trim(),
        'author': author,
      };

  factory Announcement.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return Announcement(
      id: doc.id,
      kind: PostKind.parse(d['kind'] as String?),
      title: d['title'] as String? ?? '',
      body: d['body'] as String? ?? '',
      churchId: d['churchId'] as String? ?? allChurches,
      pinned: d['pinned'] as bool? ?? false,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      eventAt: (d['eventAt'] as Timestamp?)?.toDate(),
      location: d['location'] as String? ?? '',
      author: d['author'] as String? ?? '',
    );
  }
}
