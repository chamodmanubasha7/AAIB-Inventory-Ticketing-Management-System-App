import 'dart:io';

import 'package:aaib_mobile/core/api/api_client.dart';
import 'package:aaib_mobile/core/api/api_exception.dart';
import 'package:aaib_mobile/core/config/app_config.dart';
import 'package:aaib_mobile/core/utils/format.dart';
import 'package:aaib_mobile/core/utils/json.dart';
import 'package:aaib_mobile/site/menu.dart';
import 'package:aaib_mobile/site/routes.dart';
import 'package:aaib_mobile/providers/auth_provider.dart';
import 'package:aaib_mobile/router.dart';
import 'package:aaib_mobile/widgets/files.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_server.dart';

Matcher apiError(int status) => throwsA(isA<ApiException>().having((e) => e.status, 'status', status));

void main() {
  test('a release only talks to an encrypted address', () {
    expect(AppConfig.problem(url: 'http://10.0.2.2:8080/api/v1/', release: true), isNotNull);
    expect(AppConfig.problem(url: 'http://10.0.2.2:8080/api/v1/', release: false), isNull);
    expect(AppConfig.problem(url: 'https://example.test/api/v1/', release: true), isNull);
    expect(AppConfig.problem(url: 'https://example.test/api/v1', release: true), isNotNull);
    expect(AppConfig.problem(url: '', release: false), isNotNull);
  });

  test('values of the API are read whatever type PHP sends', () {
    final Json j = {'a': '7', 'b': 1, 'c': null, 'd': <dynamic>[], 'e': '1', 'f': [{'id': 1}, 'x']};
    expect(j.integer('a'), 7);
    expect(j.flag('b'), isTrue);
    expect(j.flag('e'), isTrue);
    expect(j.textOrNull('c'), isNull);
    expect(j.object('d'), isEmpty);
    expect(j.list('f'), [{'id': 1}]);
    expect(j.list('missing'), isEmpty);
  });

  test('texts for people', () {
    expect(label('in_progress'), 'In Progress');
    expect(date('2026-12-31'), '31 Dec 2026');
    expect(dateTime('2026-12-31 14:05:00'), '31 Dec 2026, 14:05');
    expect(date('rubbish'), '–');
    expect(isoDate(DateTime(2027, 1, 5)), '2027-01-05');
  });

  test('addresses of the website open the same page here, and nothing else opens', () {
    expect(locationOf('tickets/7'), '/dashboard/tickets/7');
    expect(locationOf('/assets?status=available'), '/dashboard/assets?status=available');
    expect(locationOf('dashboard'), '/dashboard');
    expect(pathOf('/dashboard/tickets/7'), '/tickets/7');
    expect(findRoute('/assets/edit/5')!.source, 'assets/5/form');
    expect(findRoute('/reports/total-inventory')!.source, 'reports/total-inventory');
    expect(findRoute('/branches/edit/3')!.source, 'branches/3/form');
    for (final bad in ['', 'https://evil.test/tickets/1', '//evil.test/tickets/1', 'tickets/1/../../x', 'tickets/abc', 'nowhere']) {
      expect(locationOf(bad), isNull, reason: bad);
    }
  });

  test('every page of the website exists here', () {
    final source = File('../frontend/assets/js/routes.js').readAsStringSync();
    final table = source.substring(source.indexOf('const ROUTES = {'), source.indexOf('};'));
    final pages = [for (final m in RegExp(r"'([a-z#*/_-]+)': \['([a-z-]+/[a-z-]+)'(?:, (null|'([^']+)'))?\]").allMatches(table)) (m[1]!, m[3] == null ? m[1] : m[4])];
    expect(pages.length, greaterThan(80));
    for (final (page, data) in pages) {
      // Pages for the printer: the application saves a PDF instead
      if (page.endsWith('/print')) continue;
      String filled(String s) => s.replaceAll('#', '7').replaceAll('*', 'some-name');
      final route = findRoute('/${filled(page)}');
      expect(route, isNotNull, reason: page);
      expect(route!.source, data == null ? null : filled(data), reason: page);
    }
  });

  test('the menu is the menu of the website', () {
    final html = File('../frontend/components/sidebar.html').readAsStringSync();
    final nav = html.substring(html.indexOf('<nav'));
    final wanted = [
      for (final m in RegExp(r'<div class="nav-title">([^<]+)</div>|<a href="/([^"]+)"(?: data-needs="([^"]+)")?><i class="bi bi-([a-z0-9-]+)" aria-hidden="true"></i>([^<]+)</a>').allMatches(nav))
        m[1] != null ? m[1]! : (m[2]!, m[5]!.replaceAll('&amp;', '&'), m[4]!, m[3] ?? ''),
    ];
    expect(menuEntries, wanted);
    expect(activeEntry('/maintenance/requests/4'), 'maintenance/requests');
    expect(activeEntry('/tickets/7'), 'tickets');
  });

  test('values of a form are sent as PHP reads them', () {
    expect(nested([('name', 'a'), ('received[5]', '2'), ('permissions[]', '3'), ('permissions[]', '9'), ('step[1][by_manager]', '1')]), {
      'name': 'a', 'received': {'5': '2'}, 'permissions': {'0': '3', '1': '9'}, 'step': {'1': {'by_manager': '1'}},
    });
  });

  test('screens behind the sign-in are closed to everybody else', () {
    expect(redirectFor(AuthStatus.signedOut, '/tickets/1'), '/login');
    expect(redirectFor(AuthStatus.signedOut, '/forgot-password'), isNull);
    expect(redirectFor(AuthStatus.starting, '/dashboard'), '/start');
    expect(redirectFor(AuthStatus.unreachable, '/dashboard'), '/start');
    expect(redirectFor(AuthStatus.passwordChange, '/dashboard'), '/new-password');
    expect(redirectFor(AuthStatus.signedIn, '/login'), '/dashboard');
    expect(redirectFor(AuthStatus.signedIn, '/tickets/1'), isNull);
  });

  test('files the server would refuse are not uploaded', () {
    expect(fileProblem('photo.JPG', 4 * 1024 * 1024), isNull);
    expect(fileProblem('photo.jpg', 6 * 1024 * 1024), contains('5 MB'));
    expect(fileProblem('manual.pdf', 6 * 1024 * 1024), isNull);
    expect(fileProblem('manual.pdf', 11 * 1024 * 1024), contains('10 MB'));
    expect(fileProblem('tool.exe', 10), isNotNull);
    expect(fileProblem('noending', 10), isNotNull);
  });

  group('ApiClient', () {
    test('sends the token in the header and never in the address', () async {
      final server = FakeServer()..on('GET tickets', {'rows': <dynamic>[]});
      final api = server.client()..token = 'secret';
      await api.get('tickets', {'q': '', 'page': 1, 'view': null});
      expect(server.requests.single.headers['Authorization'], 'Bearer secret');
      expect(server.requests.single.uri.toString(), 'http://test/api/v1/tickets?page=1');
    });

    test('keeps the messages of the fields', () async {
      final server = FakeServer()..fail('POST tickets', 422, 'Check the form.', errors: {'subject': 'Too short.'});
      await expectLater(server.client().post('tickets'), throwsA(isA<ApiException>().having((e) => e.details, 'details', 'Too short.').having((e) => e.errors, 'errors', {'subject': 'Too short.'})));
    });

    test('an expired token signs out, but not a user who has signed in since', () async {
      final server = FakeServer()..fail('GET tickets', 401, 'Sign in.', code: 'signed_out');
      final api = server.client()..token = 'old';
      var count = 0;
      api.onSignedOut = () => count++;
      await expectLater(api.get('tickets'), apiError(401));
      expect(count, 1);
      server.before = (_) => api.token = 'new';
      await expectLater(api.get('tickets'), apiError(401));
      expect(count, 1);
    });

    test('a wrong password does not count as an expired token', () async {
      final server = FakeServer()..fail('POST auth/mobile/login', 401, 'Wrong.', code: 'unauthenticated');
      final api = server.client();
      var count = 0;
      api.onSignedOut = () => count++;
      await expectLater(api.post('auth/mobile/login'), apiError(401));
      expect(count, 0);
    });

    test('no connection and an error page give a message for people', () async {
      final server = FakeServer()..answers['GET tickets'] = (502, '<html>Bad gateway</html>');
      await expectLater(server.client().get('tickets'), throwsA(isA<ApiException>().having((e) => e.status, 'status', 502).having((e) => e.message, 'message', isNot(contains('html')))));
      await expectLater(server.client().get('other'), apiError(0));
    });
  });
}
