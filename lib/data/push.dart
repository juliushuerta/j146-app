import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../churches.dart';
import '../models/announcement.dart';

/// Push notifications for new announcements and events.
///
/// Each device subscribes to FCM topics: one for posts shown to every church
/// and one for the member's own church. The Cloud Function in `functions/`
/// sends to the topic matching a new post's `churchId`.
///
/// Subscriptions belong to the device, not the session, so they are kept on
/// sign-out (the app signs out on every start and after 10 idle minutes;
/// dropping them would mean members almost never get notified). Instead,
/// every sign-in fixes the subscriptions for whoever signed in.
class Push {
  static FirebaseMessaging get _fcm => FirebaseMessaging.instance;

  static StreamSubscription<RemoteMessage>? _foreground;

  /// The FCM topic for posts with this [Announcement.churchId].
  /// Keep in sync with `topicFor` in functions/index.js.
  static String topicFor(String churchId) => 'posts-$churchId';

  /// Every topic this app uses.
  static List<String> get allTopics => [
        topicFor(Announcement.allChurches),
        for (final c in churches) topicFor(c.id),
      ];

  /// The topics a member of [churchId] should be subscribed to.
  static List<String> topicsForMember(String churchId) => [
        topicFor(Announcement.allChurches),
        if (churchId.isNotEmpty) topicFor(churchId),
      ];

  /// Call once at startup. Shows notifications that arrive while the app is
  /// open as a snack bar (Android doesn't show them on its own then; iOS
  /// shows its usual banner).
  static Future<void> init(GlobalKey<ScaffoldMessengerState> messenger) async {
    try {
      await _fcm.setForegroundNotificationPresentationOptions(
          alert: true, badge: true, sound: true);
    } catch (e) {
      debugPrint('Push setup failed: $e');
    }
    if (defaultTargetPlatform != TargetPlatform.android) return;
    _foreground ??= FirebaseMessaging.onMessage.listen((m) {
      final n = m.notification;
      if (n == null) return;
      messenger.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text([n.title, n.body]
              .whereType<String>()
              .where((s) => s.isNotEmpty)
              .join('\n')),
          duration: const Duration(seconds: 6),
        ));
    });
  }

  /// Subscribes this device to [churchId]'s posts and posts for everyone,
  /// and drops any other church's topic left from an earlier account.
  /// Asks for notification permission the first time.
  static Future<void> subscribeMember(String churchId) async {
    try {
      final settings = await _fcm.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      // On iOS, topics can't be joined until Apple has issued a token.
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        for (var i = 0; i < 10 && await _fcm.getAPNSToken() == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
      }
      final wanted = topicsForMember(churchId);
      await Future.wait([
        for (final t in allTopics)
          wanted.contains(t)
              ? _fcm.subscribeToTopic(t)
              : _fcm.unsubscribeFromTopic(t),
      ]);
    } catch (e) {
      // No network, Play Services missing, etc. Try again next sign-in.
      debugPrint('Push subscribe failed: $e');
    }
  }

  /// Admins write the posts, so their devices don't get them pushed back.
  static Future<void> unsubscribeAll() async {
    try {
      await Future.wait([for (final t in allTopics) _fcm.unsubscribeFromTopic(t)]);
    } catch (e) {
      debugPrint('Push unsubscribe failed: $e');
    }
  }
}
