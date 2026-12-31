import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_exception.dart';
import '../core/utils/json.dart';
import '../models/session.dart';
import '../services/push_service.dart';
import 'providers.dart';

enum AuthStatus { starting, unreachable, signedOut, passwordChange, signedIn }

class AuthState {
  const AuthState(this.status, {this.session, this.message});

  final AuthStatus status;
  final Session? session;

  /// Shown on the sign-in page, for example why the user was signed out
  final String? message;
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    final api = ref.watch(apiProvider);
    api.onSignedOut = () => unawaited(_end('Your sign-in has expired. Please sign in again.'));
    api.onPasswordChangeRequired = () {
      if (state.status == AuthStatus.signedIn) state = AuthState(AuthStatus.passwordChange, session: state.session);
    };
    Future.microtask(start);
    return const AuthState(AuthStatus.starting);
  }

  /// Uses the stored token. Without a connection the token is kept, and the user can try again.
  Future<void> start() async {
    state = const AuthState(AuthStatus.starting);
    final token = await ref.read(tokenStoreProvider).read();
    if (token == null) {
      state = const AuthState(AuthStatus.signedOut);
      return;
    }
    ref.read(apiProvider).token = token;
    try {
      _signedIn(await ref.read(authRepositoryProvider).me());
    } on ApiException catch (e) {
      if (!e.isSignedOut) state = AuthState(AuthStatus.unreachable, message: e.message);
    }
  }

  Future<void> login(String email, String password) async {
    final data = await ref.read(authRepositoryProvider).login(email, password, device: Platform.isIOS ? 'iPhone' : 'Android phone', platform: Platform.isIOS ? 'ios' : 'android');
    final token = data.text('accessToken');
    await ref.read(tokenStoreProvider).write(token);
    ref.read(apiProvider).token = token;
    _signedIn(data);
  }

  void _signedIn(Json data) {
    final session = Session(data);
    state = AuthState(session.mustChangePassword ? AuthStatus.passwordChange : AuthStatus.signedIn, session: session);
    if (state.status == AuthStatus.signedIn) unawaited(ref.read(pushServiceProvider).register());
  }

  /// Reads the user again, after the password or profile changed
  Future<void> reload() async => _signedIn(await ref.read(authRepositoryProvider).me());

  Future<void> logout() async {
    unawaited(ref.read(pushServiceProvider).forget());
    try {
      // Withdraws the token on the server, and with it the push messages to this phone
      await ref.read(authRepositoryProvider).logout();
    } on ApiException {
      // Without a connection the phone still forgets the token
    }
    await _end(null);
  }

  Future<void> _end(String? message) async {
    ref.read(apiProvider).token = null;
    state = AuthState(AuthStatus.signedOut, message: message);
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    await ref.read(tokenStoreProvider).clear();
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);

/// Only for screens behind the sign-in
final sessionProvider = Provider<Session>((ref) => ref.watch(authProvider).session ?? const Session({}));
