import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api/api_client.dart';
import '../core/utils/format.dart';
import '../core/utils/json.dart';
import '../models/session.dart';
import 'routes.dart';

/// What a page of the website consists of: heading, buttons and content
class SitePage {
  const SitePage(this.title, {this.intro, this.back = const [], this.actions = const [], this.content = const [], this.redirect, this.onOpen});

  final String title;

  /// Text or widget below the heading
  final Object? intro;

  /// Entries of the breadcrumb between the dashboard and this page: (address, text)
  final List<(String, String)> back;
  final List<Widget?> actions;
  final List<Widget?> content;

  /// Another page to show instead
  final String? redirect;
  final Future<void> Function(ApiClient api)? onOpen;
}

typedef PageBuilder = SitePage Function(Site p);

/// Everything a page needs to build itself: the data of the server, the user and the address.
class Site {
  const Site(this.session, this.path, this.query, this.d);

  final Session session;
  final String path;
  final Map<String, String> query;
  final Json d;

  Json get f => d.object('f');
  bool can(String a, [String? b, String? c, String? e, String? f]) => session.can(a, b, c, e, f);
  bool inScope(Object? branch) => session.branchScope == null || '$branch' == session.branchScope;

  /// Fixed lists of the server such as "ticketStatuses"
  Json get cfg => session.lists;
  List<String> values(String list) => cfg.strings(list);
  bool isOne(String list, Object? value) => values(list).contains('$value');
  Map<String, String> labels(String list) => labelsOf(values(list));
  Map<String, String> names(String list) => cfg.object(list).map((k, v) => MapEntry(k, '$v'));

  String setting(String name) => session.settings.text(name);
  String money(Object? v) => v == null || v == '' ? '–' : '${setting('currency')} ${number(v, 2)}';

  /// The filter for branches, for people who may see more than one
  Map<String, Filter> get branchFilter => session.branchScope == null ? {'branch_id': Filter('All branches', d['branches'])} : const {};
}

/// A choice in a filter bar. Options NULL = a date.
class Filter {
  const Filter(this.text, this.options);
  final String text;
  final Object? options;
}

Map<String, String> labelsOf(Iterable<String> values) => {for (final v in values) v: label(v)};

/// Choices come as [{id, name}], [[value, text]] or {value: text}.
List<(String, String)> choices(Object? list) => switch (list) {
      final Map<dynamic, dynamic> m => [for (final e in m.entries) ('${e.key}', '${e.value}')],
      final List<dynamic> l => [for (final x in l) if (x is Map) ('${x['id']}', '${x['name']}') else if (x is List) ('${x[0]}', '${x[1]}') else ('$x', label(x))],
      _ => const [],
    };

/// The page around a widget: buttons, filters and forms use it to change the address or to load again.
abstract interface class SiteController {
  Site get site;
  WidgetRef get ref;
  void show(Map<String, String> query);
  Future<void> reload();

  /// After a change on the server: message, then the page the server names, or this one again
  Future<void> finish(String target, Json answer);
}

class SiteScope extends InheritedWidget {
  const SiteScope({required this.controller, required super.child, super.key});
  final SiteController controller;

  static SiteController of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SiteScope>()!.controller;
  static SiteController read(BuildContext context) => context.getInheritedWidgetOfExactType<SiteScope>()!.controller;

  @override
  bool updateShouldNotify(SiteScope old) => true;
}

/// Opens a page by the address it has on the website, e.g. "tickets/7" or "/assets?status=available".
/// Anything that is not such an address is ignored.
void openPath(BuildContext context, String path) {
  final location = locationOf(path);
  if (location != null) context.push(location);
}
