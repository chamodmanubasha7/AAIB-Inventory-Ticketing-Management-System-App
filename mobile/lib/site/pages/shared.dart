import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/files.dart';
import '../../providers/providers.dart';
import '../filters.dart';
import '../form.dart';
import '../ui.dart';

const usedFor = {'asset': 'Tracked assets', 'consumable': 'Consumable stock', 'both': 'Both'};

/// Small cards below each other, as in the list of available equipment
Widget tiles(List<Widget> children) => Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 14, children: children));

Widget tile(String title, List<String> lines, [List<Widget> below = const [], String? path]) => Builder(
      builder: (context) => Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Palette.line)),
        child: InkWell(
          onTap: path == null ? null : () => openPath(context, path),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6, children: [
              Text(title, style: const TextStyle(fontSize: .95 * rem, fontWeight: FontWeight.w600)),
              for (final l in lines) if (l.isNotEmpty) Text(l, style: const TextStyle(color: Palette.ink2, fontSize: .83 * rem)),
              ...below,
            ]),
          ),
        ),
      ),
    );

/// Files of a record. [area] is the last part of /api/v1/files/...: asset, ticket or maintenance.
class FileList extends ConsumerWidget {
  const FileList(this.area, this.files, {this.deleteAsset, super.key});
  final String area;
  final List<Json> files;

  /// Id of the asset whose files may be removed here
  final String? deleteAsset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final api = ref.watch(apiProvider);
    Widget picture(Json f, BoxFit fit) => Image.network(
          api.url('files/$area/${f.text('id')}'), headers: api.authHeaders, fit: fit, semanticLabel: f.text('original_name'),
          errorBuilder: (_, _, _) => Center(child: bi_('image', color: Palette.ink2)),
        );
    return Wrap(spacing: 10, runSpacing: 10, children: [
      for (final f in files)
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => f['kind'] == 'image'
                ? Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
                    builder: (_) => Scaffold(appBar: AppBar(title: Text(f.text('original_name'))), body: InteractiveViewer(maxScale: 5, child: Center(child: picture(f, BoxFit.contain)))),
                  ))
                : saveFromServer(ScaffoldMessenger.of(context), api, 'files/$area/${f.text('id')}?download=1'),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 260),
              padding: const EdgeInsets.fromLTRB(7, 7, 11, 7),
              decoration: BoxDecoration(border: Border.all(color: Palette.line), borderRadius: BorderRadius.circular(8)),
              child: Row(mainAxisSize: MainAxisSize.min, spacing: 9, children: [
                if (f['kind'] == 'image') ClipRRect(borderRadius: BorderRadius.circular(6), child: SizedBox.square(dimension: 42, child: picture(f, BoxFit.cover))) else bi_('file-earmark-text', size: 22, color: Palette.ink2),
                Flexible(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(f.text('original_name'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: .82 * rem)),
                    Text(fileSize(f['size_bytes']), style: const TextStyle(fontSize: .75 * rem, color: Palette.ink2)),
                  ]),
                ),
              ]),
            ),
          ),
          if (deleteAsset != null) Post('DELETE /assets/$deleteAsset/files/${f.text('id')}', 'Remove', asLink: true, confirm: 'Remove “${f.text('original_name')}”? This cannot be undone.'),
        ]),
    ]);
  }
}

/// Panel with the files of a record; nothing when there are none
Widget? filesPanel(List<Json> files, String area) => files.isEmpty ? null : panel('Pictures and documents', [body(FileList(area, files))]);

FieldType _type(String t) => switch (t) { 'textarea' => FieldType.textarea, 'select' => FieldType.select, 'number' => FieldType.number, 'email' => FieldType.email, 'tel' => FieldType.phone, 'date' => FieldType.date, 'checkbox' => FieldType.checkbox, _ => FieldType.text };

/// Branches, departments and other reference data share one list and one form.
SitePage masterListPage(Site p) {
  final d = p.d;
  final route = d.text('route');
  final singular = d.text('singular').toLowerCase();
  final columns = d.object('columns');
  (String, String?) head(Object? c) => switch (c) { [final Object name, final Object? sort, ...] => ('$name', sort as String?), [final Object name] => ('$name', null), _ => ('$c', null) };
  Object? cell(String c, Json r) => switch (c) {
        'name' => const ['categories', 'suppliers'].contains(route) ? SiteLink('$route/${r.text('id')}', r.text('name'), strong: true) : boldText(r.text('name'), ''),
        'asset_count' => link('assets?category_id=${r.text('id')}', number(r[c])),
        'created_at' => date(r[c]),
        'kind' => usedFor[r[c]],
        _ => r[c],
      };
  return SitePage(
    d.text('title'),
    intro: d['intro'],
    actions: [go('$route/create', 'Add $singular', icon: 'plus-lg', look: ButtonLook.primary)],
    content: [
      listPanel(
        p,
        FilterBar(p, {
          for (final e in d.object('extraFilters').entries)
            if (e.value case [final Object text, final Object? options, ...]) e.key: Filter('$text', options),
          'active': const Filter('All states', {'1': 'Active', '0': 'Inactive'}),
        }),
        [for (final c in columns.values) H(head(c).$1, sort: head(c).$2), 'State', ''],
        (rows) => [
          for (final r in rows)
            [
              for (final c in columns.keys) cell(c, r),
              status(r.flag('is_active') ? 'active' : 'inactive'),
              Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
                go('$route/edit/${r.text('id')}', 'Edit'),
                activeButton('/$route/${r.text('id')}/status', r.flag('is_active'), confirm: 'Deactivate “${r.text('name')}”? It can no longer be chosen for new records.'),
                Post('DELETE /$route/${r.text('id')}', 'Delete', look: ButtonLook.danger, confirm: 'Delete “${r.text('name')}” permanently? This only works while nothing uses it.'),
              ]),
            ],
        ],
        empty('Nothing found', 'Change the search or add a new record.'),
      ),
    ],
  );
}

SitePage masterFormPage(Site p) {
  final d = p.d;
  final route = d.text('route');
  final row = d['row'] == null ? null : d.object('row');
  return SitePage('${row == null ? 'Add' : 'Edit'} ${d.text('singular').toLowerCase()}', back: [('/$route', d.text('title'))], content: [
    formPanel(row == null ? 'POST /$route' : 'PUT /$route/${row.text('id')}', [
      for (final x in d.list('fields'))
        () {
          final o = x.object('options');
          return SiteField(_type(x.text('type')), x.text('name'), x.text('label'), row?[x.text('name')],
              required: o.flag('required'), options: o['options'], empty: o['empty'] == false ? '' : o.textOrNull('empty'), hint: o.textOrNull('hint'), placeholder: o.textOrNull('placeholder'), min: o['min'], max: o['max'], maxLength: o['maxlength'] == null ? null : o.integer('maxlength'), rows: o['rows'] == null ? 3 : o.integer('rows'));
        }(),
    ], 'Save'),
  ]);
}

/// Form in a panel that opens with a tap, such as "Put on hold"
Widget foldForm(String text, SiteForm form, {bool line = true}) => Container(
      decoration: line ? const BoxDecoration(border: Border(top: BorderSide(color: Palette.line2))) : null,
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Fold(text, form, inset: 18),
    );
