import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'form.dart';
import 'ui.dart';

const _notFilters = {'branches', 'scope_name', 'sort', 'dir', 'date_column', 'view', 'month', 'page'};

/// Search and filters above a list. [more] are shown behind "More filters".
class FilterBar extends StatefulWidget {
  const FilterBar(this.p, this.selects, {this.dates = false, this.placeholder = 'Search', this.search = true, this.more = const {}, super.key});
  final Site p;
  final Map<String, Filter> selects;
  final Map<String, Filter> more;
  final bool dates;
  final String placeholder;
  final bool search;

  @override
  State<FilterBar> createState() => _FilterBarState();
}

class _FilterBarState extends State<FilterBar> {
  late final _search = TextEditingController(text: widget.p.f.text('q'));
  Timer? _timer;

  Json get _f => widget.p.f;

  @override
  void dispose() {
    _timer?.cancel();
    _search.dispose();
    super.dispose();
  }

  Iterable<String> get _names => [...widget.selects.keys, if (widget.dates) ...['from', 'to'], ...widget.more.keys];

  void _apply([String? name, String? value]) {
    _timer?.cancel();
    final values = {
      ...widget.p.query,
      for (final n in _names) n: _f.text(n),
      if (widget.search) 'q': _search.text.trim(),
      ?name: ?value,
    }..remove('page');
    SiteScope.read(context).show(values..removeWhere((_, v) => v.isEmpty));
  }

  Widget _select(String name, Filter f) => PickBox(f.text, f.options, value: _f.text(name), empty: f.text, onChanged: (v) => _apply(name, v));

  Widget _date(String name, String text) => Row(children: [
        SizedBox(width: 48, child: Text(text, style: const TextStyle(color: Palette.ink2, fontSize: .82 * rem))),
        Expanded(child: WhenBox(FieldType.date, text, value: _f.text(name), onChanged: (v) => _apply(name, v))),
      ]);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Palette.line2))),
        child: LayoutBuilder(builder: (context, box) {
          final columns = (box.maxWidth / 150).floor().clamp(1, 5);
          final half = (box.maxWidth - 8 * (columns - 1)) / columns;
          Widget grid(List<(Widget, bool)> items) => Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [for (final (w, wide) in items) SizedBox(width: wide && columns < 4 ? box.maxWidth : half, child: w)]);
          final selects = [for (final e in widget.selects.entries) if (choices(e.value.options).isNotEmpty) (_select(e.key, e.value), false)];
          final active = widget.p.query.keys.any((k) => !_notFilters.contains(k)) || _f.entries.any((e) => _names.contains(e.key) && !widget.dates && !blank(e.value));
          final moreUsed = widget.more.keys.any((k) => _f.text(k).isNotEmpty);
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [
            grid([
              if (widget.search)
                (TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  style: const TextStyle(fontSize: .89 * rem),
                  decoration: InputDecoration(hintText: widget.placeholder, prefixIcon: Padding(padding: const EdgeInsets.only(left: 11, right: 7), child: bi_('search', size: 14, color: Palette.ink2)), prefixIconConstraints: const BoxConstraints()),
                  onChanged: (_) {
                    _timer?.cancel();
                    _timer = Timer(const Duration(milliseconds: 350), _apply);
                  },
                  onSubmitted: (_) => _apply(),
                ), selects.length.isEven),
              ...selects,
              if (widget.dates) ...[(_date('from', 'From'), true), (_date('to', 'To'), true)],
            ]),
            if (widget.more.isNotEmpty)
              Fold('More filters', open: moreUsed, grid([
                for (final e in widget.more.entries)
                  if (e.value.options == null) (_date(e.key, e.value.text), true) else if (choices(e.value.options).isNotEmpty) (_select(e.key, e.value), false),
              ])),
            if (active)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () {
                    _timer?.cancel();
                    _search.clear();
                    final view = widget.p.query['view'];
                    SiteScope.read(context).show({'view': ?view});
                  },
                  child: const Text('Clear filters'),
                ),
              ),
          ]);
        }),
      );
}

/// Filters of a dashboard: branch and period
Widget dashboardFilters(Site p, [Object? branches]) => panel(null, [FilterBar(p, {'branch_id': Filter('All branches', branches ?? p.f['branches'])}, dates: true, search: false)]);
