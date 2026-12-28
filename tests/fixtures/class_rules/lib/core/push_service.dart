import 'package:firebase_messaging/firebase_messaging.dart';

class PushService {
  PushService({required this.messaging});

  final FirebaseMessaging messaging;

  void start() {
    FirebaseMessaging.onBackgroundMessage(handleBackground); // FIRE-006: an instance method
  }

  @pragma('vm:entry-point')
  Future<void> handleBackground(RemoteMessage message) async {}
}
