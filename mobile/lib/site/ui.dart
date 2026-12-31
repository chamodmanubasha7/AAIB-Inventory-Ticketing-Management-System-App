import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/format.dart';
import '../core/utils/json.dart';
import '../providers/providers.dart';
import 'icons.dart';
import 'routes.dart' show openMenu;
import 'site.dart';

export '../core/theme/app_theme.dart' show Palette, rem;
export '../core/utils/format.dart';
export '../core/utils/json.dart';
export 'icons.dart';
export 'site.dart';

/*
 * Building blocks of all pages, with the names and the look of frontend/assets/js/ui.js.
 * Where a block takes an Object, it may be a text, a number or a widget. Nothing becomes "–".
 */

const _sub = TextStyle(fontSize: .79 * rem, color: Palette.ink2, height: 1.4);
const _strong = TextStyle(fontWeight: FontWeight.w600);

bool blank(Object? v) => v == null || v == '';
Widget txt(Object? v, [TextStyle? style]) => v is Widget ? v : Text(blank(v) ? '–' : '$v', style: style);
Widget bi_(String name, {double size = 16, Color? color}) => Icon(bi(name), size: size, color: color);

// ---- Small parts

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {this.text, this.tone, super.key});
  final String status;
  final String? text;
  final String? tone;

  @override
  Widget build(BuildContext context) {
    final (color, soft) = toneColors(tone ?? toneOf(status));
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 2, 9, 2),
      decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Flexible(child: Text(text ?? label(status), style: TextStyle(fontSize: .77 * rem, fontWeight: FontWeight.w600, color: color, height: 1.4))),
      ]),
    );
  }
}

Widget status(Object? value) => blank(value) ? const Text('–') : StatusBadge('$value');

/// Text that opens another page; plain text when the user may not open it
class SiteLink extends StatelessWidget {
  const SiteLink(this.path, this.text, {this.strong = false, super.key});
  final String path;
  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) => Semantics(
        link: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: () => openPath(context, path),
          child: Text(text, style: TextStyle(color: Palette.accent, fontWeight: strong ? FontWeight.w600 : null)),
        ),
      );
}

Widget link(String? path, Object? text) => blank(path) || blank(text) ? txt(text) : SiteLink(path!, '$text');

/// Something with a smaller line below
Widget sub(Object? main, Object? below, {bool bold = false}) => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      if (!blank(main)) txt(main, bold ? _strong : null),
      if (!blank(below)) txt(below, _sub),
    ]);

/// The main entry of a table row. A tap anywhere in the row opens it.
class Strong extends StatelessWidget {
  const Strong(this.path, this.text, [this.below]) : super(key: null);
  final String? path;
  final Object? text;
  final Object? below;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        path == null ? txt(text, _strong) : SiteLink(path!, blank(text) ? '–' : '$text', strong: true),
        if (!blank(below)) txt(below, _sub),
      ]);
}

/// Texts and marks next to each other
Widget inline(List<Object?> parts) => Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [for (final x in parts) if (!blank(x)) txt(x)]);

Widget prose(Object? v) => SelectableText(blank(v) ? '–' : '$v');
Widget muted(String text) => Text(text, style: const TextStyle(color: Palette.ink2));

Widget empty(String title, [String text = '', String icon = 'inbox']) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      child: Column(children: [
        bi_(icon, size: 27, color: Palette.ink2.withValues(alpha: .55)),
        const SizedBox(height: 8),
        Text(title, style: _strong, textAlign: TextAlign.center),
        if (text.isNotEmpty) Text(text, style: const TextStyle(color: Palette.ink2), textAlign: TextAlign.center),
      ]),
    );

/// Coloured box with a message. tone: good, warn, bad or info
Widget alert(String tone, Object text, {String? icon}) {
  final (color, soft) = toneColors(tone);
  return Container(
    margin: const EdgeInsets.only(bottom: 18),
    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
    decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(8), border: Border.all(color: color.withValues(alpha: .28))),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(top: 3), child: bi_(icon ?? const {'good': 'check2-circle', 'info': 'info-circle'}[tone] ?? 'exclamation-triangle', color: color)),
      const SizedBox(width: 10),
      Expanded(child: DefaultTextStyle.merge(style: TextStyle(color: color, fontSize: .88 * rem), child: txt(text))),
    ]),
  );
}

class Avatar extends StatelessWidget {
  const Avatar(this.user, {this.size = 34, super.key});
  final Json user;
  final double size;

  @override
  Widget build(BuildContext context) {
    final words = user.text('full_name').trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final initials = words.isEmpty ? '?' : (words.first.characters.first + (words.length > 1 ? words.last.characters.first : '')).toUpperCase();
    final text = Container(
      width: size, height: size, alignment: Alignment.center,
      decoration: const BoxDecoration(color: Palette.avatar, shape: BoxShape.circle),
      child: Text(initials, textScaler: TextScaler.noScaling, style: TextStyle(color: Palette.accentDark, fontWeight: FontWeight.w600, fontSize: size * .36)),
    );
    if (user.textOrNull('profile_image') == null) return text;
    return Consumer(builder: (_, ref, _) {
      final api = ref.watch(apiProvider);
      return ClipOval(child: Image.network(api.url('files/avatar/${user.text('id')}?v=${user.text('profile_image')}'), headers: api.authHeaders, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, _, _) => text));
    });
  }
}

/// Text that shows more when it is tapped, such as "Reply" or "More filters"
class Fold extends StatefulWidget {
  const Fold(this.text, this.child, {this.open = false, this.inset = 0, super.key});
  final String text;

  /// Space beside the line that opens it
  final double inset;
  final Widget child;
  final bool open;

  @override
  State<Fold> createState() => _FoldState();
}

class _FoldState extends State<Fold> {
  late bool _open = widget.open;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Semantics(
            expanded: _open,
            child: InkWell(
              onTap: () => setState(() => _open = !_open),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 7, horizontal: widget.inset),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  bi_(_open ? 'chevron-down' : 'chevron-right', size: 12, color: Palette.accent),
                  const SizedBox(width: 6),
                  Flexible(child: Text(widget.text, style: const TextStyle(color: Palette.accent, fontWeight: FontWeight.w500, fontSize: .85 * rem))),
                ]),
              ),
            ),
          ),
        ),
        // Kept alive while closed, so that nothing typed is lost
        Visibility(visible: _open, maintainState: true, child: Padding(padding: const EdgeInsets.only(top: 4), child: widget.child)),
      ]);
}

// ---- Panels

/// Padding of the content of a panel
Widget body(Object child, {bool line = false}) => Container(
      width: double.infinity,
      decoration: line ? const BoxDecoration(border: Border(top: BorderSide(color: Palette.line2))) : null,
      padding: const EdgeInsets.all(18),
      child: txt(child),
    );

/// White box with an optional heading. more: (address, text) of a link on the right
Widget panel(String? title, List<Widget?> children, {(String, String)? more, Widget? trailing}) => Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Palette.line),
        boxShadow: const [BoxShadow(color: Color(0x0D14233D), offset: Offset(0, 1), blurRadius: 2)],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (title != null)
            Container(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Palette.line2))),
              child: Row(children: [
                Expanded(child: Semantics(header: true, child: Text(title, style: const TextStyle(fontSize: .95 * rem, fontWeight: FontWeight.w600)))),
                ?trailing,
                if (more != null) SiteLink(more.$1, more.$2),
              ]),
            ),
          ...children.nonNulls,
        ]),
      ),
    );

Widget statsTitle(String text) => Padding(padding: const EdgeInsets.only(top: 6, bottom: 10), child: Semantics(header: true, child: Text(text, style: const TextStyle(fontSize: .95 * rem, fontWeight: FontWeight.w600))));

/// Names and values. An entry without a value shows "–".
Widget facts(Map<String, Object?> rows) => LayoutBuilder(builder: (_, box) {
      final columns = (box.maxWidth / 260).floor().clamp(1, 4);
      final width = (box.maxWidth - (columns - 1) * 20) / columns;
      return Wrap(spacing: 20, runSpacing: 15, children: [
        for (final e in rows.entries)
          SizedBox(
            width: width,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.key, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: .79 * rem, color: Palette.ink2)),
              const SizedBox(height: 1),
              DefaultTextStyle.merge(style: const TextStyle(fontWeight: FontWeight.w500), child: e.value is Widget ? e.value! as Widget : SelectableText(blank(e.value) ? '–' : '${e.value}', style: const TextStyle(fontWeight: FontWeight.w500))),
            ]),
          ),
      ]);
    });

/// What happened, newest first: (text or widget, small line below)
Widget timeline(List<(Object, String)> entries) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final (i, (what, small)) in entries.indexed)
        Stack(children: [
          if (i < entries.length - 1) Positioned(left: 5, top: 8, bottom: -8, width: 2, child: Container(color: Palette.line)),
          Padding(
            padding: const EdgeInsets.only(left: 24, bottom: 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [txt(what), Text(small, style: _sub)]),
          ),
          Positioned(left: 1, top: 6, child: Container(width: 10, height: 10, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: Palette.accent, width: 2)))),
        ]),
    ]);

Widget boldText(String bold, String rest) => Text.rich(TextSpan(children: [TextSpan(text: bold, style: _strong), TextSpan(text: rest)]));

/// Views of one list: {view: text}
class ViewTabs extends StatelessWidget {
  const ViewTabs(this.current, this.tabs, {this.keep = const [], this.name = 'view', super.key});
  final String current;
  final Map<String, String> tabs;
  final String name;

  /// Filters that stay when the view changes
  final List<String> keep;

  @override
  Widget build(BuildContext context) => TabStrip([
        for (final t in tabs.entries)
          (t.value, t.key == current, () {
            final c = SiteScope.read(context);
            c.show({for (final k in keep) if (c.site.query[k] != null) k: c.site.query[k]!, if (t.key.isNotEmpty) name: t.key});
          }),
      ]);
}

/// Underlined tabs: (text, active, tap)
class TabStrip extends StatelessWidget {
  const TabStrip(this.tabs, {super.key});
  final List<(String, bool, VoidCallback)> tabs;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Palette.line))),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final (text, active, tap) in tabs)
              Semantics(
                selected: active, button: true,
                child: InkWell(
                  onTap: tap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: active ? Palette.accent : Colors.transparent, width: 2))),
                    child: Text(text, style: TextStyle(fontSize: .88 * rem, fontWeight: FontWeight.w500, color: active ? Palette.accentDark : Palette.ink2)),
                  ),
                ),
              ),
          ]),
        ),
      );
}

const _dashboards = [
  ('/dashboard', 'Overview', <String>[]),
  ('/inventory', 'Inventory', ['assets.view', 'stock.view']),
  ('/tickets/dashboard', 'Tickets', ['tickets.create', 'tickets.view', 'tickets.work', 'tickets.assign', 'tickets.inventory']),
  ('/maintenance/dashboard', 'Maintenance', ['maintenance.view', 'maintenance.manage', 'maintenance.work']),
  ('/analytics', 'Analytics', ['reports.inventory', 'reports.tickets', 'reports.maintenance']),
];

/// Links between the central dashboard and its detailed parts
Widget dashboardTabs(Site p) => Builder(
      builder: (context) => TabStrip([
        for (final (path, text, needs) in _dashboards)
          if (needs.isEmpty || p.session.canAny(needs)) (text, p.path == path, () => p.path == path ? null : openMenu(context, path)),
      ]),
    );

// ---- Tables

/// Heading of a column. With [sort] a tap sorts by it.
class H {
  const H(this.text, {this.sort, this.right = false});
  final String text;
  final String? sort;
  final bool right;
}

H num_(String text, [String? sort]) => H(text, sort: sort, right: true);

/// Entry of a table row that is crossed out, such as a cancelled expense
class Struck {
  const Struck(this.cells);
  final List<Object?> cells;
}

/// Table that scrolls sideways when it is wider than the screen. Headings: texts or [H]. Rows: lists of cells or [Struck].
class SiteTable extends StatelessWidget {
  const SiteTable(this.heads, this.rows, {this.foot, super.key});
  final List<Object> heads;
  final List<Object> rows;
  final List<Object?>? foot;

  @override
  Widget build(BuildContext context) {
    final heading = [for (final h in heads) h is H ? h : H('$h')];
    final last = heading.length - 1;
    EdgeInsets pad(int i) => EdgeInsets.fromLTRB(i == 0 ? 18 : 12, 10, i == last ? 18 : 12, 10);

    TableRow row(Object r) {
      final struck = r is Struck;
      final cells = struck ? r.cells : r as List<Object?>;
      final path = cells.first is Strong ? (cells.first! as Strong).path : null;
      return TableRow(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: Palette.line2))),
        children: [
          for (final (i, cell) in cells.indexed)
            () {
              final content = Padding(
                padding: pad(i),
                child: Align(
                  alignment: heading[i].right ? Alignment.centerRight : Alignment.centerLeft,
                  widthFactor: 1, heightFactor: 1,
                  child: ConstrainedBox(constraints: BoxConstraints(maxWidth: cell is Row ? 420 : 230), child: txt(cell)),
                ),
              );
              return path == null ? content : TableRowInkWell(onTap: () => openPath(context, path), child: content);
            }(),
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: box.maxWidth),
          child: DefaultTextStyle.merge(
            style: const TextStyle(fontSize: .86 * rem),
            child: Table(
              defaultColumnWidth: const IntrinsicColumnWidth(flex: 1),
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                if (heading.any((h) => h.text.isNotEmpty))
                  TableRow(decoration: const BoxDecoration(color: Palette.head), children: [for (final (i, h) in heading.indexed) _Heading(h, pad(i))]),
                for (final r in rows)
                  if (r is Struck)
                    TableRow(decoration: row(r).decoration, children: [for (final c in row(r).children) DefaultTextStyle.merge(style: const TextStyle(color: Palette.ink2, decoration: TextDecoration.lineThrough), child: c)])
                  else
                    row(r),
                if (foot != null)
                  TableRow(
                    decoration: const BoxDecoration(border: Border(top: BorderSide(color: Palette.field, width: 1.5))),
                    children: [for (final (i, c) in foot!.indexed) Padding(padding: pad(i), child: Text(blank(c) ? '' : '$c', textAlign: heading[i].right ? TextAlign.right : null, style: _strong))],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.h, this.pad);
  final H h;
  final EdgeInsets pad;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontWeight: FontWeight.w600, fontSize: .79 * rem, color: Palette.ink2);
    final align = h.right ? MainAxisAlignment.end : MainAxisAlignment.start;
    if (h.sort == null) return Padding(padding: pad, child: Row(mainAxisAlignment: align, mainAxisSize: MainAxisSize.min, children: [Text(h.text, softWrap: false, style: style)]));
    final c = SiteScope.of(context);
    final current = c.site.query['sort'] == h.sort ? c.site.query['dir'] ?? 'asc' : '';
    return Semantics(
      button: true,
      child: TableRowInkWell(
        onTap: () => c.show({...c.site.query, 'sort': h.sort!, 'dir': current == 'asc' ? 'desc' : 'asc'}..remove('page')),
        child: Padding(
          padding: pad,
          child: Row(mainAxisAlignment: align, mainAxisSize: MainAxisSize.min, children: [
            Text(h.text, softWrap: false, style: style),
            const SizedBox(width: 5),
            bi_(const {'asc': 'chevron-up', 'desc': 'chevron-down'}[current] ?? 'chevron-expand', size: 10, color: Palette.ink2),
          ]),
        ),
      ),
    );
  }
}

class PagerBar extends StatelessWidget {
  const PagerBar(this.d, {this.one = 'record', this.many = 'records', super.key});
  final Json d;
  final String one;
  final String many;

  @override
  Widget build(BuildContext context) {
    final page = d.object('pager').integer('page');
    final pages = d.object('pager').integer('pages');
    final total = d.integer('total');
    Widget go(int n, String text, String name) => Semantics(
          label: name, selected: n == page, button: true, excludeSemantics: true,
          child: InkWell(
            onTap: n == page ? null : () { final c = SiteScope.read(context); c.show({...c.site.query, 'page': '$n'}); },
            child: Container(
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: n == page ? Palette.accent : Colors.white, border: Border.all(color: n == page ? Palette.accent : Palette.line)),
              child: Text(text, style: TextStyle(color: n == page ? Colors.white : Palette.ink, fontSize: .82 * rem)),
            ),
          ),
        );
    return body(
      Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 10, runSpacing: 10, children: [
        Text('${number(total)} ${total == 1 ? one : many}', style: const TextStyle(color: Palette.ink2, fontSize: .82 * rem)),
        if (pages > 1)
          Row(mainAxisSize: MainAxisSize.min, children: [
            if (page > 1) go(page - 1, '‹', 'Previous page'),
            for (var n = (page - 1).clamp(1, pages); n <= (page + 1).clamp(1, pages); n++) go(n, '$n', 'Page $n'),
            if (page < pages) ...[go(page + 1, '›', 'Next page'), go(pages, '»', 'Last page')],
          ]),
      ]),
      line: true,
    );
  }
}

/// Panel with filters, table and pages, or the text for an empty list
Widget listPanel(Site p, Widget? filters, List<Object> heads, List<Object> Function(List<Json> rows) rows, Widget none, {List<Widget?> before = const []}) {
  final data = p.d.list('rows');
  return panel(null, [filters, ...before, if (data.isEmpty) none else ...[SiteTable(heads, rows(data)), if (p.d['pager'] != null) PagerBar(p.d)]]);
}

// ---- Dashboards

class StatCard extends StatelessWidget {
  const StatCard(this.text, this.value, this.icon, {this.path, this.tone = '', super.key});
  final String text;
  final Object? value;
  final String icon;
  final String? path;
  final String tone;

  bool get wide => tone == 'wide';

  @override
  Widget build(BuildContext context) {
    final (color, soft) = tone.isEmpty || wide ? (Palette.accent, Palette.accentSoft) : toneColors(tone);
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12)), side: BorderSide(color: Palette.line)),
      child: InkWell(
        onTap: path == null ? null : () => openPath(context, path!),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(value is num ? number(value) : '${value ?? '–'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 1.55 * rem, fontWeight: FontWeight.w600, letterSpacing: -.4, height: 1.2))),
              ExcludeSemantics(child: Container(width: 34, height: 34, decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(9)), child: bi_(icon, color: color))),
            ]),
            const SizedBox(height: 4),
            Text(text, style: const TextStyle(color: Palette.ink2, fontSize: .81 * rem, height: 1.4)),
          ]),
        ),
      ),
    );
  }
}

/// Cards next to each other, two on a phone
Widget stats(List<StatCard?> cards) => Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: LayoutBuilder(builder: (_, box) {
        final columns = (box.maxWidth / 200).floor().clamp(2, 6);
        final rows = <List<StatCard>>[[]];
        var used = 0;
        for (final c in cards.nonNulls) {
          final span = c.wide ? 2 : 1;
          if (used + span > columns) {
            rows.add([]);
            used = 0;
          }
          rows.last.add(c);
          used += span;
        }
        return Column(spacing: 10, children: [
          for (final r in rows)
            if (r.isNotEmpty)
              IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 10, children: [
                  for (final c in r) Expanded(flex: c.wide ? 2 : 1, child: c),
                  for (var i = r.fold(0, (n, c) => n + (c.wide ? 2 : 1)); i < columns; i++) const Spacer(),
                ]),
              ),
        ]);
      }),
    );

/// Tells measured figures from calculated ones and from estimates.
Widget basis(String kind) {
  final (color, soft) = switch (kind) { 'calculated' => (Palette.info, Palette.infoSoft), 'estimate' => (Palette.warn, Palette.warnSoft), _ => (Palette.ink2, Colors.white) };
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
    decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(6), border: Border.all(color: kind == 'measured' ? Palette.field : color.withValues(alpha: .4))),
    child: Text(label(kind), style: TextStyle(fontSize: .72 * rem, fontWeight: FontWeight.w600, color: color)),
  );
}

/// Text with links inside, for lines such as "Manage branches"
Widget linkLine(List<(String, String)> links) => Wrap(spacing: 16, runSpacing: 8, children: [for (final (path, text) in links) SiteLink(path, text)]);

