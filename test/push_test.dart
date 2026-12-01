import 'package:flutter_test/flutter_test.dart';
import 'package:joules/churches.dart';
import 'package:joules/data/push.dart';

void main() {
  test('topic names match the Cloud Function', () {
    expect(Push.topicFor('all'), 'posts-all');
    expect(Push.topicFor('church-3'), 'posts-church-3');
  });

  test('a member gets posts for everyone and for their own church', () {
    expect(Push.topicsForMember('church-2'), ['posts-all', 'posts-church-2']);
    expect(Push.topicsForMember(''), ['posts-all']);
  });

  test('every topic is a valid FCM topic name', () {
    expect(Push.allTopics, hasLength(churches.length + 1));
    for (final t in Push.allTopics) {
      expect(RegExp(r'^[a-zA-Z0-9\-_.~%]+$').hasMatch(t), isTrue, reason: t);
    }
  });
}
