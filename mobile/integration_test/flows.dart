import 'dart:math';

import 'package:aaib_mobile/core/api/api_client.dart';
import 'package:aaib_mobile/core/auth/token_store.dart';
import 'package:aaib_mobile/core/config/app_config.dart';
import 'package:aaib_mobile/core/utils/json.dart';
import 'package:aaib_mobile/main.dart';
import 'package:aaib_mobile/providers/providers.dart';
import 'package:aaib_mobile/site/form.dart';
import 'package:aaib_mobile/site/site.dart';
import 'package:aaib_mobile/site/menu.dart';
import 'package:aaib_mobile/site/page.dart';
import 'package:aaib_mobile/site/routes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Complete ways through the application against a real server with the accounts of DemoSeeder.
/// Never run this against the system of AAIB: it creates records. See docs/MOBILE-SETUP.md.
const _password = String.fromEnvironment('TEST_PASSWORD');

Future<ApiClient> _as(String user) async {
  final api = ApiClient(AppConfig.apiBaseUrl);
  final data = await api.postForData('auth/mobile/login', {'email': '$user@aaib.test', 'password': _password, 'device_name': 'Test data', 'platform': 'android'});
  api.token = data.text('accessToken');
  return api;
}

int _idOf(List<Json> rows, bool Function(Json) test) => rows.firstWhere(test).integer('id');

void flows({TokenStore store = const TokenStore()}) {
  // Different for every run, so that the test can be repeated
  final run = List.generate(6, (_) => Random().nextInt(10)).join();
  late int issued, broken, job, ticket;
  final records = <String>[];

  setUpAll(() async {
    expect(_password, isNotEmpty, reason: 'Start with --dart-define=TEST_PASSWORD=...');
    await store.clear();
    final officer = await _as('inventory');
    final admin = await _as('admin');
    final form = await officer.get('assets/form');
    final branch = _idOf(form.list('branches'), (b) => b.text('name') == 'Test Branch');
    final category = _idOf(form.list('categories'), (c) => c.text('name') == 'Computer Equipment');
    Future<int> asset(String name) async => (await officer.postForData('assets', {'name': 'E2E $name $run', 'category_id': category, 'branch_id': branch, 'asset_condition': 'good', 'serial_number': 'E2E-$name-$run'})).integer('id');
    await officer.post('suppliers', {'name': 'E2E supplier $run'});
    issued = await asset('laptop');
    await asset('projector');
    broken = await asset('printer');
    final users = (await admin.get('users', {'q': 'aaib.test'})).list('rows');
    final staff = _idOf(users, (u) => u.text('email') == 'staff@aaib.test');
    final technician = _idOf(users, (u) => u.text('email') == 'technician@aaib.test');
    await officer.post('allocations', {'asset_id': issued, 'user_id': staff, 'expected_return': '2030-06-30'});
    final items = await officer.get('stock/items/form');
    await officer.post('stock/items', {'name': 'E2E roller $run', 'category_id': items.list('categories').first['id'], 'unit': 'pcs'});
    final item = (await officer.get('stock', {'q': 'E2E roller $run'})).list('rows').first;
    await officer.post('stock/in', {'stock_item_id': item['stock_item_id'] ?? item['id'], 'branch_id': branch, 'quantity': 5, 'reason': 'E2E', 'unit_cost': '10'});
    final templates = (await admin.get('maintenance/form')).list('templates');
    job = (await admin.postForData('maintenance', {
      'asset_id': broken, 'maintenance_type': 'corrective', 'priority': 'high', 'problem_description': 'E2E paper feed $run',
      'technician_id': technician, 'scheduled_date': DateTime.now().toIso8601String().substring(0, 10), 'template_id': templates.first['id'],
    })).integer('id');
    final person = await _as('staff');
    final categories = (await person.get('tickets/form')).list('categories');
    ticket = (await person.postForData('tickets', {'subject': 'E2E assigned $run', 'description': 'Does not print.', 'category_id': categories.first['id'], 'asset_id': '', 'priority': 'medium'})).integer('id');
    await admin.post('tickets/$ticket/assign', {'technician_id': technician, 'note': 'E2E'});
  });

  setUp(store.clear);

  for (final part in [1, 2, 3]) {
  testWidgets('every page opens for the administrator, part $part', (tester) async {
    final api = await _as('superadmin');
    // One record of every kind
    Future<void> first(String source, String page, [List<String> more = const []]) async {
      final rows = (await api.get(source)).list('rows');
      if (rows.isEmpty) return;
      final id = rows.first.text('id');
      records.addAll([for (final x in [page, ...more]) x.replaceAll('#', id)]);
    }
    await first('users?q=staff', 'users/#', ['users/edit/#']);
    await first('assets', 'assets/#', ['assets/edit/#', 'assets/#/history', 'maintenance/history?asset_id=#']);
    await first('categories', 'categories/#', ['categories/edit/#']);
    await first('suppliers', 'suppliers/#', ['suppliers/edit/#']);
    await first('stock', 'stock/items/#', ['stock/items/edit/#']);
    await first('stock/history', 'stock/transactions/#');
    await first('purchases', 'purchases/#');
    await first('equipment-requests', 'requests/#');
    await first('allocations', 'allocations/#');
    await first('returns', 'returns/#');
    await first('transfers', 'transfers/#');
    await first('tickets', 'tickets/#', ['tickets/#/edit']);
    await first('maintenance', 'maintenance/#');
    await first('maintenance/requests', 'maintenance/requests/#');
    await first('maintenance/schedules', 'maintenance/schedules/#', ['maintenance/schedules/edit/#']);
    await first('maintenance/work-orders', 'maintenance/work-orders/#');
    await first('maintenance/inspections', 'maintenance/inspections/#');
    await first('maintenance/checklists', 'maintenance/checklists/edit/#');
    await first('maintenance/expenses?status=draft', 'maintenance/expenses/edit/#');
    final roles = (await api.get('roles')).list('roles');
    final template = (await api.get('auth/me')).object('lists').object('emailTemplates').keys.first;
    final reports = [for (final g in (await api.get('reports')).list('groups')) for (final r in g.list('reports')) 'reports/${r.text('key')}'];
    expect(reports, isNotEmpty);

    final app = _Robot(tester, store);
    await app.open('superadmin');
    await app.see(find.textContaining('Welcome,'));
    final pages = [
      for (final e in menuEntries) if (e is (String, String, String, String)) e.$1,
      for (final name in ['branches', 'locations', 'departments', 'categories', 'suppliers', 'ticket-categories', 'users', 'roles', 'assets', 'stock/items', 'purchases', 'requests', 'allocations', 'transfers', 'tickets', 'maintenance', 'maintenance/requests', 'maintenance/schedules', 'maintenance/checklists']) '$name/create',
      'roles/edit/${roles.first.text('id')}', 'roles/edit/${roles.last.text('id')}',
      'stock/in', 'stock/out', 'stock/adjust', 'stock/transactions', 'profile', 'profile/password', 'profile/devices', 'notifications/preferences', 'notifications?view=archived', 'search?q=E2E',
      'notification-settings?view=templates', 'notification-settings/templates/$template', 'notification-settings?view=log', 'notification-settings?view=jobs', 'ticket-policies?view=workflow', 'analytics?view=tickets', 'analytics?view=maintenance',
      'maintenance?view=reports', 'maintenance?view=overdue', 'tickets?view=overdue', 'maintenance/create?date=2030-01-01',
      ...records, ...reports,
    ];
    expect(pages.length, greaterThan(100));
    final problems = <String>[];
    for (final (i, page) in pages.indexed) {
      if (i % 3 != part - 1) continue;
      await app.go(page);
      if (!await app.loaded()) problems.add('$page: ${app.texts()}');
      final error = tester.takeException();
      if (error != null) problems.add('$page: ${'$error'.split('\n').first}');
    }
    expect(problems.join('\n'), isEmpty);
    await app.signOut();
  }, timeout: const Timeout(Duration(minutes: 6)));
  }

  for (final role in ['admin', 'inventory', 'manager', 'staff', 'technician', 'auditor']) {
    testWidgets('every entry of the menu opens for: $role', (tester) async {
      final app = _Robot(tester, store);
      await app.open(role);
      await app.see(find.textContaining('Welcome,'));
      final session = await (await _as(role)).get('auth/me');
      final own = session.strings('permissions').toSet();
      final problems = <String>[];
      for (final e in menuEntries) {
        if (e is! (String, String, String, String)) continue;
        if (e.$4.isNotEmpty && !e.$4.split(',').any(own.contains)) continue;
        await app.go(e.$1);
        if (!await app.loaded()) problems.add('${e.$1}: ${app.texts()}');
        final error = tester.takeException();
        if (error != null) problems.add('${e.$1}: ${'$error'.split('\n').first}');
      }
      expect(problems.join('\n'), isEmpty);
      await app.signOut();
    });
  }

  testWidgets('employee: ticket, scan, request, maintenance request, return', (tester) async {
    final app = _Robot(tester, store);
    await app.open('staff');
    await app.see(find.textContaining('Welcome,'));

    await app.tapText('New ticket');
    await app.enter('subject', 'E2E ticket $run');
    await app.enter('description', 'The screen stays dark.');
    await app.chooseFirst('Category');
    await app.choose('Related equipment', 'E2E laptop $run');
    await app.tapText('Submit ticket');
    await app.see(find.text('Response and resolution'));
    await app.enter('body', 'E2E comment $run');
    await app.tapText('Add comment');
    await app.see(find.textContaining('E2E comment $run'));

    await app.tap(find.byTooltip('Scan equipment'));
    await app.enterInto(find.byKey(const Key('code')), 'NO-SUCH-$run');
    await app.tap(find.byTooltip('Find'));
    await app.see(find.textContaining('was not found'));
    await app.enterInto(find.byKey(const Key('code')), 'E2E-projector-$run');
    await app.tap(find.byTooltip('Find'));
    await app.see(find.text('E2E projector $run'));
    await app.tapText('Request');
    await app.enter('purpose', 'E2E field work');
    await app.tapText('Submit request');
    await app.see(find.text('Cancel request'));
    await app.see(find.textContaining('E2E projector $run'));
    await app.tapText('Cancel request');
    await app.confirm('Cancel request');
    await app.see(find.text('Cancelled'));

    await app.menu('Maintenance Requests');
    await app.tapText('New request');
    await app.choose('Equipment', 'E2E laptop $run');
    await app.enter('problem_description', 'E2E fan is loud $run');
    await app.tapText('Submit request');
    await app.see(find.text('E2E fan is loud $run'));

    await app.menu('Asset Allocation');
    await app.tap(find.text('E2E laptop $run'));
    await app.enter('reason', 'E2E no longer needed');
    await app.tapText('Submit return');
    await app.see(find.text('Inspected by'));
    // The page before slides away first
    await app.settle(500);
    await app.settle(500);
    expect(find.text('Submit return'), findsNothing);

    await app.tap(find.byTooltip(RegExp('^Notifications')));
    await app.see(find.textContaining('E2E laptop $run was issued to you'));
    await app.signOut();
  });

  testWidgets('technician: job with checklist, part and report; ticket', (tester) async {
    final app = _Robot(tester, store);
    await app.open('technician');
    await app.see(find.text('My work'));

    await app.go('maintenance/$job');
    await app.tapText('Accept assignment');
    await app.tapText('Start work');
    await app.see(find.text('Record progress'));
    // The note of "Next step" comes first
    await app.enterInto(find.byKey(const ValueKey('field note')).last, 'E2E opened the device');
    await app.tapText('Save progress');
    await app.see(find.textContaining('E2E opened the device'));

    await app.tapText('Fill in');
    await app.see(find.text('Finish inspection'));
    final open = find.byWidgetPredicate((w) => w is Wrap && w.children.isNotEmpty && w.children.every((c) => c is ChoiceChip && !c.selected));
    while (open.evaluate().isNotEmpty) {
      await app.tap(find.descendant(of: open, matching: find.text('Pass')));
    }
    await app.tapText('Finish inspection');
    await app.confirm('Finish inspection');
    await app.see(find.text('Recorded by'));

    await app.go('maintenance/$job');
    await app.see(find.text('8 of 8'));
    await app.tapText('Take a part from stock');
    await app.choose('Part from the stock of Test Branch', 'E2E roller $run');
    await app.tapText('Take from stock');
    await app.see(find.text('E2E roller $run'));

    await app.enter('work_performed', 'E2E roller replaced');
    await app.choose('Result', 'Repaired');
    await app.choose('Asset condition after the work', 'Good');
    await app.tapText('Send report');
    await app.confirm('Send report');
    await app.see(find.textContaining('waits for verification'));
    await app.see(find.text('E2E roller replaced'));

    await app.go('tickets/$ticket');
    await app.tapText('Accept assignment');
    await app.tapText('Start work');
    await app.see(find.text('Mark resolved'));
    await app.signOut();
  });

  testWidgets('officer: new asset, purchase with delivery, approval of a request', (tester) async {
    final app = _Robot(tester, store);
    await app.open('inventory');
    await app.see(find.textContaining('Welcome,'));
    await app.go('assets/create');
    await app.enter('name', 'E2E scanner $run');
    await app.choose('Category', 'Computer Equipment');
    await app.tapText('Save asset');
    await app.see(find.text('Allocation history'));
    await app.see(find.text('E2E scanner $run'));

    await app.go('purchases/create');
    await app.choose('Supplier', 'E2E supplier $run');
    await app.choose('Item', 'E2E roller $run');
    await app.enterInto(find.widgetWithText(TextField, 'Quantity'), '4');
    await app.enterInto(find.widgetWithText(TextField, 'Unit cost (LKR)'), '12.50');
    await app.tapText('Save purchase');
    await app.see(find.text('LKR 50.00'));
    await app.tap(find.widgetWithText(FilledButton, 'Record delivery'));
    await app.see(find.text('Received'));
    expect(find.text('Record delivery'), findsNothing);

    final staff = await _as('staff');
    final items = await staff.get('equipment-requests/form');
    final item = choices(items['items']).firstWhere((c) => c.$2.contains('E2E roller $run')).$1;
    final request = (await staff.postForData('equipment-requests', {'kind': 'stock', 'stock_item_id': item, 'quantity': 2, 'needed_from': DateTime.now().toIso8601String().substring(0, 10), 'purpose': 'E2E'})).integer('id');
    final manager = await _as('admin');
    await manager.post('equipment-requests/$request/approve', {'note': ''});
    await app.go('requests/$request');
    await app.tapText('Issue items');
    await app.see(find.text('Completed'), or: find.text('Issued'));
    await app.signOut();
  });

  testWidgets('a role sees only its own functions', (tester) async {
    final app = _Robot(tester, store);
    await app.open('staff');
    await app.see(find.textContaining('Welcome,'));
    await app.tap(find.byTooltip('Menu'));
    expect(find.text('Asset Management'), findsNothing);
    expect(find.text('Settings'), findsNothing);
    // Another person's job and the list of employees, opened by address: the server refuses both
    for (final page in ['maintenance/$job', 'users']) {
      await app.go(page);
      await app.see(find.text('Try again'));
      expect(find.textContaining('E2E printer'), findsNothing);
    }
    await app.signOut();
  });
}

class _Robot {
  _Robot(this.tester, this.store);
  final WidgetTester tester;
  final TokenStore store;

  Future<void> open(String user) async {
    await tester.pumpWidget(ProviderScope(key: UniqueKey(), retry: (_, _) => null, overrides: [tokenStoreProvider.overrideWithValue(store)], child: const AaibApp()));
    await enterInto(find.byKey(const Key('email')), '$user@aaib.test');
    await enterInto(find.byKey(const Key('password')), _password);
    await tap(find.widgetWithText(FilledButton, 'Sign in'));
  }

  Future<void> signOut() async {
    await tap(find.byTooltip('Account menu'));
    await tapText('Log out');
    await see(find.byKey(const Key('email')));
    expect(await store.read(), isNull);
  }

  Future<void> settle([int ms = 400]) => tester.pump(Duration(milliseconds: ms));

  Finder get _page => find.byType(PageScreen);
  String texts() => tester.widgetList<Text>(find.descendant(of: _page.last, matching: find.byType(Text))).map((t) => t.data).nonNulls.take(25).join(' | ');

  /// Whether the page in front shows its content
  Future<bool> loaded() async {
    final waiting = find.descendant(of: _page, matching: find.byWidgetPredicate((w) => w is ProgressIndicator));
    for (var i = 0; i < 80; i++) {
      await settle(100);
      if (waiting.evaluate().isEmpty) return find.text('Try again').evaluate().isEmpty && find.byType(SingleChildScrollView).evaluate().isNotEmpty;
    }
    return false;
  }

  /// Waits for the server
  Future<void> see(Finder what, {Finder? or}) async {
    for (var i = 0; i < 60; i++) {
      await settle(150);
      if (what.evaluate().isNotEmpty || (or != null && or.evaluate().isNotEmpty)) return;
    }
    fail('Not found: $what\nOn the screen: ${_page.evaluate().isEmpty ? tester.allWidgets.whereType<Text>().map((t) => t.data).nonNulls.join(' | ') : texts()}');
  }

  Future<void> _show(Finder what) async {
    await see(what);
    await Scrollable.ensureVisible(tester.element(what.first), alignment: .4);
    await settle(150);
  }

  Future<void> tap(Finder what) async {
    await _show(what);
    await see(what.hitTestable());
    await tester.tap(what.hitTestable().first);
    await settle(600);
  }

  Future<void> tapText(String text) => tap(find.text(text));
  Future<void> confirm(String button) => tap(find.descendant(of: find.byType(AlertDialog), matching: find.text(button)));

  Future<void> menu(String entry) async {
    await tap(find.byTooltip('Menu'));
    await tap(find.descendant(of: find.byType(Drawer), matching: find.text(entry)));
    await loaded();
  }

  Future<void> enterInto(Finder field, String text) async {
    await _show(field);
    await tester.enterText(field.first, text);
    await settle(200);
  }

  /// [name] is the name of the field on the website
  Future<void> enter(String name, String text) => enterInto(find.byKey(ValueKey('field $name')), text);

  Finder _box(String title) => find.byWidgetPredicate((w) => w is PickBox && w.title == title);
  Finder get _choices => find.descendant(of: find.byType(BottomSheet), matching: find.byType(ListTile));

  Future<void> choose(String title, String option) async {
    await tap(_box(title));
    final search = find.descendant(of: find.byType(BottomSheet), matching: find.byType(TextField));
    if (search.evaluate().isNotEmpty) {
      await tester.enterText(search, option);
      await settle(200);
    }
    await tap(find.descendant(of: _choices, matching: find.textContaining(option)));
  }

  Future<void> chooseFirst(String title) async {
    await tap(_box(title));
    await see(_choices);
    await tap(_choices.last);
  }

  Future<void> go(String page) async {
    final location = locationOf(page);
    expect(location, isNotNull, reason: page);
    GoRouter.of(tester.element(_page.last)).go(location!);
    await settle(150);
  }
}
