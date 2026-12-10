import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

typedef MessageCallback = void Function(
  RemoteMessage message,
  String handler,
);

class FCMService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<String>? _tokenSubscription;

  bool _disposed = false;
  bool _initialized = false;

  Future<void> initialize({
    required MessageCallback onMessage,
    required void Function(String) onStatus,
    required void Function(String) onToken,
  }) async {
    if (_disposed || _initialized) return;
    _initialized = true;

    _foregroundSubscription =
        FirebaseMessaging.onMessage.listen((message) {
      if (_disposed) return;

      debugPrint('Foreground message: ${message.messageId}');
      onMessage(message, 'onMessage');
    });

    _openedSubscription =
        FirebaseMessaging.onMessageOpenedApp.listen((message) {
      if (_disposed) return;

      debugPrint('Background notification opened');
      onMessage(message, 'onMessageOpenedApp');
    });

    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (_disposed) return;

      onStatus(
        'Permission: ${settings.authorizationStatus.name}',
      );

      final initialMessage =
          await _messaging.getInitialMessage();

      if (_disposed) return;

      if (initialMessage != null) {
        debugPrint('Cold-start notification opened');
        onMessage(initialMessage, 'getInitialMessage');
      }

      _tokenSubscription =
          _messaging.onTokenRefresh.listen((token) {
        if (_disposed) return;
        onToken(token);
      });

      final token = await _messaging.getToken();

      if (_disposed) return;

      if (token != null) {
        onToken(token);
      } else {
        onStatus('FCM token unavailable');
      }
    } catch (error) {
      if (_disposed) return;
      onStatus('FCM initialization error: $error');
    }
  }

  void dispose() {
    _disposed = true;

    _foregroundSubscription?.cancel();
    _openedSubscription?.cancel();
    _tokenSubscription?.cancel();
  }
}