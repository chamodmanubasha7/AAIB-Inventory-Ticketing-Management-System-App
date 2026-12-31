import 'dart:io';

import 'package:aaib_mobile/core/auth/token_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../integration_test/flows.dart';

/// The same ways without a phone, on this computer. The Keystore does not exist here, so the token stays in memory.
void main() {
  final messenger = LiveTestWidgetsFlutterBinding().defaultBinaryMessenger;
  // No camera either: the number is typed in
  for (final kind in ['method', 'event', 'deviceOrientation']) {
    messenger.setMockMethodCallHandler(MethodChannel('dev.steenbakker.mobile_scanner/scanner/$kind'), (_) async => null);
  }
  HttpOverrides.global = null;
  // The size of a phone, so that anything too wide is noticed
  final view = LiveTestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
  view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(390, 844);
  flows(store: _Memory());
}

class _Memory implements TokenStore {
  String? _value;
  @override
  Future<String?> read() async => _value;
  @override
  Future<void> write(String token) async => _value = token;
  @override
  Future<void> clear() async => _value = null;
}
