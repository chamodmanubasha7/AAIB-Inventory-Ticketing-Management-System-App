import 'package:aaib_mobile/main.dart';
import 'package:aaib_mobile/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_server.dart';

void main() {
  late FakeServer server;
  late MemoryTokenStore store;

  setUp(() {
    store = MemoryTokenStore();
    server = FakeServer()
      ..on('GET auth/me', sessionData())
      ..on('GET notifications/latest', {'unread': 3, 'rows': <dynamic>[]})
      ..on('GET tickets', {'f': {'view': '', 'q': '', 'status': ''}, 'rows': <dynamic>[], 'total': 0, 'pager': {'page': 1, 'pages': 1}})
      ..on('GET dashboard/summary', {
        'f': <String, dynamic>{},
        'oversight': false,
        'mine': {'allocated': 1},
        'myAssets': [{'id': 1, 'asset_name': 'Demo laptop', 'asset_code': 'A-1'}],
        'myTickets': [{'id': 9, 'subject': 'Printer is broken', 'ticket_no': 'T-9', 'status': 'open', 'priority': 'high'}],
      });
  });

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(ProviderScope(
      retry: (_, _) => null,
      overrides: [apiProvider.overrideWithValue(server.client()), tokenStoreProvider.overrideWithValue(store)],
      child: const AaibApp(),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('sign in, dashboard, sign out', (tester) async {
    server
      ..fail('POST auth/mobile/login', 401, 'The e-mail or password is not correct.', code: 'unauthenticated')
      ..on('POST auth/logout', {});
    await open(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your password.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('email')), 'person@example.test');
    await tester.enterText(find.byKey(const Key('password')), 'x');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('The e-mail or password is not correct.'), findsOneWidget);
    expect(store.value, isNull);

    server.on('POST auth/mobile/login', {...sessionData(), 'accessToken': 'token-1'});
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(store.value, 'token-1');
    expect(find.text('Welcome, Test Person.'), findsOneWidget);
    expect(find.text('Demo laptop'), findsOneWidget);
    expect(find.byTooltip('Notifications, 3 unread'), findsOneWidget);

    await tester.tap(find.byTooltip('Account menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(store.value, isNull);
    expect(find.byKey(const Key('email')), findsOneWidget);
    expect(server.requests.where((r) => r.path == 'auth/logout').single.headers['Authorization'], 'Bearer token-1');
  });

  testWidgets('a token that was withdrawn leads back to the sign-in', (tester) async {
    store.value = 'old';
    server.fail('GET auth/me', 401, 'Sign in.', code: 'signed_out');
    await open(tester);
    expect(find.textContaining('has expired'), findsOneWidget);
    expect(store.value, isNull);
  });

  testWidgets('without a connection the sign-in is kept', (tester) async {
    store.value = 'token';
    server.answers.remove('GET auth/me');
    await open(tester);
    expect(find.text('Try again'), findsOneWidget);
    expect(store.value, 'token');
    server.on('GET auth/me', sessionData());
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome, Test Person.'), findsOneWidget);
  });

  testWidgets('a temporary password must be changed first', (tester) async {
    store.value = 'token';
    server.on('GET auth/me', sessionData(mustChange: true));
    await open(tester);
    expect(find.textContaining('temporary password'), findsOneWidget);
    expect(find.byTooltip('Menu'), findsNothing);
  });

  testWidgets('menu, empty list, filter, and an error with a way out', (tester) async {
    store.value = 'token';
    await open(tester);
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    // Only what this person may use, and no empty groups
    expect(find.text('User Management'), findsNothing);
    expect(find.text('Organisation'), findsNothing);
    await tester.ensureVisible(find.text('Ticket Management'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ticket Management'));
    await tester.pumpAndSettle();
    expect(find.text('No tickets found'), findsOneWidget);
    expect(find.text('Unassigned'), findsNothing);

    await tester.enterText(find.byType(TextField), 'printer');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(server.requests.last.uri.queryParameters, containsPair('q', 'printer'));

    server.fail('GET tickets/form', 500, 'Something broke.');
    await tester.tap(find.text('New ticket'));
    await tester.pumpAndSettle();
    expect(find.text('Something broke.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('No tickets found'), findsOneWidget);
  });

  testWidgets('a form shows what is missing, the messages of the server, and then the new record', (tester) async {
    tester.view.physicalSize = const Size(1200, 6000);
    addTearDown(tester.view.reset);
    store.value = 'token';
    server
      ..on('GET tickets/form', {'t': null, 'categories': [{'id': 4, 'name': 'Printer'}], 'assets': <dynamic>[], 'asset': 0, 'policies': <dynamic>[], 'ownPriority': true})
      ..fail('POST tickets', 422, 'Check the form.', errors: {'subject': 'Too short.', 'other': 'Something else.'})
      ..on('GET tickets/12', {'t': {'id': 12, 'ticket_no': 'T-12', 'subject': 'No paper', 'status': 'submitted', 'priority': 'medium'}, 'allow': <dynamic>[], 'next': <dynamic>[], 'history': <dynamic>[], 'comments': <dynamic>[]});
    await open(tester);
    await tester.tap(find.text('New ticket'));
    await tester.pumpAndSettle();
    final sent = server.requests.length;
    await tester.tap(find.text('Submit ticket'));
    await tester.pumpAndSettle();
    expect(find.text('Please fill this in.'), findsNWidgets(2));
    expect(server.requests.length, sent, reason: 'an incomplete form is not sent');

    await tester.enterText(find.byKey(const ValueKey('field subject')), 'No');
    await tester.enterText(find.byKey(const ValueKey('field description')), 'It is empty.');
    // Pulling down does not reload a form, and the buttons for files can be reached one by one
    final loaded = server.requests.length;
    await tester.fling(find.text('Requester'), const Offset(0, 900), 2000);
    await tester.pumpAndSettle();
    expect(server.requests.length, loaded);
    expect(find.text('It is empty.'), findsOneWidget);
    expect(find.bySemanticsLabel('Photo'), findsOneWidget);
    await tester.tap(find.text('Choose…'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Printer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit ticket'));
    await tester.pumpAndSettle();
    expect(find.text('Too short.'), findsOneWidget);
    expect(find.text('Check the form. Something else.'), findsOneWidget);
    expect(server.requests.last.data, {'subject': 'No', 'category_id': '4', 'priority': 'medium', 'asset_id': '', 'description': 'It is empty.'});

    server.on('POST tickets', {'id': 12, 'redirect': '/tickets/12'}, message: 'Ticket T-12 created.');
    await tester.tap(find.text('Submit ticket'));
    await tester.pumpAndSettle();
    expect(find.text('Ticket T-12 created.'), findsOneWidget);
    expect(find.text('T-12'), findsOneWidget);
    // Back leads to the dashboard, not to the form that was sent
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome, Test Person.'), findsOneWidget);
  });

  testWidgets('a technician sees the own work, also with a large font', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    store.value = 'token';
    server
      ..on('GET auth/me', sessionData(permissions: ['tickets.work', 'maintenance.work', 'tickets.create']))
      ..on('GET dashboard/summary', {'f': <dynamic>[], 'mine': null, 'tech': {'assigned': 2}, 'techJobs': <dynamic>[], 'techTickets': <dynamic>[]});
    await open(tester);
    expect(find.text('My work'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
