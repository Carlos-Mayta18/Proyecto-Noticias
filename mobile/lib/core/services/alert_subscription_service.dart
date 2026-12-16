import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/alert_topic.dart';

/// Administra las suscripciones a notificaciones push por sectores específicos (FCM Topics).
class AlertSubscriptionService {
  static const String _prefsKey = 'subscribed_alert_topics';

  bool get isNativePushSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<Set<AlertTopic>> loadSubscribedTopics() async {
    final prefs = await SharedPreferences.getInstance();
    final savedSlugs = prefs.getStringList(_prefsKey) ?? const <String>[];
    return AlertTopic.values
        .where((topic) => savedSlugs.contains(topic.slug))
        .toSet();
  }

  Future<bool> toggleTopic(AlertTopic topic, {required bool enable}) async {
    if (enable && isNativePushSupported) {
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return false;
      }
    }

    if (isNativePushSupported) {
      if (enable) {
        await FirebaseMessaging.instance.subscribeToTopic(topic.fcmTopicName);
      } else {
        await FirebaseMessaging.instance.unsubscribeFromTopic(
          topic.fcmTopicName,
        );
      }
    }

    final current = await loadSubscribedTopics();
    if (enable) {
      current.add(topic);
    } else {
      current.remove(topic);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _prefsKey,
      current.map((item) => item.slug).toList(growable: false),
    );
    return true;
  }
}
