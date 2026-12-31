import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../providers/providers.dart';

/// Push messages through Firebase Cloud Messaging. Without the Firebase settings of the build everything here does
/// nothing, and the application works with its own list of notifications.
class PushService {
  PushService(this._ref);
  final Ref _ref;

  bool _ready = false;
  StreamSubscription<String>? _refresh;

  final _opened = StreamController<String?>.broadcast();
  final _received = StreamController<String>.broadcast();

  /// Link of a message the user tapped
  Stream<String?> get opened => _opened.stream;

  /// Title of a message that arrived while the application is open
  Stream<String> get received => _received.stream;

  Future<bool> _start() async {
    if (_ready || !AppConfig.hasFirebase) return _ready;
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: AppConfig.firebaseApiKey,
        appId: AppConfig.firebaseAppId,
        messagingSenderId: AppConfig.firebaseSenderId,
        projectId: AppConfig.firebaseProjectId,
      ),
    );
    FirebaseMessaging.onMessage.listen((m) => _received.add(m.notification?.title ?? 'New notification'));
    FirebaseMessaging.onMessageOpenedApp.listen((m) => _opened.add(m.data['link'] as String?));
    final first = await FirebaseMessaging.instance.getInitialMessage();
    if (first != null) _opened.add(first.data['link'] as String?);
    return _ready = true;
  }

  /// Asks for permission and tells the server the address of this phone.
  Future<void> register() async {
    try {
      if (!await _start()) return;
      final messaging = FirebaseMessaging.instance;
      final answer = await messaging.requestPermission();
      if (answer.authorizationStatus == AuthorizationStatus.denied) return;
      // The server addresses phones by token. The successor (installation ids) has to be switched on in app and server
      // together, and turns the token off.
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token != null) await _ref.read(authRepositoryProvider).savePushToken(token);
      // ignore: deprecated_member_use
      _refresh ??= messaging.onTokenRefresh.listen((t) async {
        if (_ref.read(apiProvider).token == null) return;
        try {
          await _ref.read(authRepositoryProvider).savePushToken(t);
        } on Exception catch (e) {
          debugPrint('Push token was not saved: $e');
        }
      });
    } on Exception catch (e) {
      // Push messages are an extra; the application must work without them
      debugPrint('Push messages are not available: $e');
    }
  }

  Future<void> forget() async {
    if (!_ready) return;
    try {
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken();
    } on Exception catch (e) {
      debugPrint('Push token was not deleted: $e');
    }
  }
}

final pushServiceProvider = Provider<PushService>(PushService.new);
