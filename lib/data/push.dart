import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../churches.dart';
import '../models/announcement.dart';

class Push {
  static FirebaseMessaging get _fcm => FirebaseMessaging.instance;

  static StreamSubscription<RemoteMessage>? _foreground;

  static String topicFor(String churchId) => 'posts-$churchId';

  static List<String> get allTopics => [
        topicFor(Announcement.allChurches),
        for (final c in churches) topicFor(c.id),
      ];

  static List<String> topicsForMember(String churchId) => [
        topicFor(Announcement.allChurches),
        if (churchId.isNotEmpty) topicFor(churchId),
      ];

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

  static Future<void> subscribeMember(String churchId) async {
    try {
      final settings = await _fcm.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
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
      debugPrint('Push subscribe failed: $e');
    }
  }

  static Future<void> unsubscribeAll() async {
    try {
      await Future.wait([for (final t in allTopics) _fcm.unsubscribeFromTopic(t)]);
    } catch (e) {
      debugPrint('Push unsubscribe failed: $e');
    }
  }
}
