import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'providers/auth_provider.dart';
import 'screens/assets/scan_screen.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/password_screen.dart';
import 'screens/auth/start_screen.dart';
import 'services/push_service.dart';
import 'site/page.dart';
import 'site/routes.dart';

/// Where somebody has to be, given their sign-in. NULL means: stay.
String? redirectFor(AuthStatus status, String location) {
  const open = {'/login', '/forgot-password'};
  switch (status) {
    case AuthStatus.starting:
    case AuthStatus.unreachable:
      return location == '/start' ? null : '/start';
    case AuthStatus.signedOut:
      return open.contains(location) ? null : '/login';
    case AuthStatus.passwordChange:
      return location == '/new-password' ? null : '/new-password';
    case AuthStatus.signedIn:
      return open.contains(location) || location == '/start' || location == '/new-password' || location == '/' ? home : null;
  }
}

PageScreen _page(String path, GoRouterState s) {
  final uri = Uri(path: path, queryParameters: s.uri.queryParameters.isEmpty ? null : s.uri.queryParameters);
  // Another address is another page and starts afresh
  return PageScreen(uri, key: ValueKey('$uri'));
}

final routerProvider = Provider<GoRouter>((ref) {
  final changed = ValueNotifier(0);
  ref
    ..onDispose(changed.dispose)
    ..listen(authProvider.select((s) => s.status), (_, _) => changed.value++);

  final router = GoRouter(
    initialLocation: '/start',
    refreshListenable: changed,
    redirect: (_, state) => redirectFor(ref.read(authProvider).status, state.matchedLocation),
    onException: (_, _, router) => router.go(home),
    routes: [
      GoRoute(path: '/start', builder: (_, _) => const StartScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/forgot-password', builder: (_, _) => const ForgotPasswordScreen()),
      GoRoute(path: '/new-password', builder: (_, _) => const PasswordScreen()),
      GoRoute(path: '/scan', builder: (_, _) => const ScanScreen()),
      // Every page of the website, by its address (site/routes.dart)
      GoRoute(path: home, builder: (_, s) => PageScreen(Uri(path: home, queryParameters: s.uri.path == home && s.uri.hasQuery ? s.uri.queryParameters : null)), routes: [
        GoRoute(path: ':page(.+)', builder: (_, s) => _page(pathOf(s.matchedLocation), s)),
      ]),
    ],
  );
  final taps = ref.read(pushServiceProvider).opened.listen((link) => router.go(locationOf(link ?? '') ?? '$home/notifications'));
  ref
    ..onDispose(taps.cancel)
    ..onDispose(router.dispose);
  return router;
});
