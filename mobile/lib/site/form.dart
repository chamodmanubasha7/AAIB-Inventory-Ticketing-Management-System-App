import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:material_ui/material_ui.dart';

import '../core/api/api_exception.dart';
import '../core/utils/files.dart';
import '../providers/providers.dart';
import '../widgets/files.dart';
import 'ui.dart';

/*
 * Forms, described the same way as with field() on the website.
 * The server checks every value again; its messages appear next to the fields.
 */

enum FieldType { text, email, phone, password, number, date, time, dateTime, textarea, select, checkbox, radio, checks, file, lines, heading, info }

class SiteField {
  const SiteField(this.type, this.name, this.text, this.value,
      {this.required = false, this.options, this.empty, this.hint, this.placeholder, this.min, this.max, this.decimals = false, this.rows = 3, this.maxLength, this.when, this.disabled = false, this.multiple = true, this.child});

  final FieldType type;

  /// As the website sends it, e.g. "quantity" or "outcome[7]"
  final String name;
  final String text;
  final Object? value;
  final bool required;
  final Object? options;

  /// Text of the choice "nothing"; '' when there must always be a choice
  final String? empty;
  final String? hint;
  final String? placeholder;

  /// Limits of a number, or of a date as "2026-12-31"
  final Object? min;
  final Object? max;
  final bool decimals;
  final int rows;
  final int? maxLength;

  /// "kind=stock": only shown and sent while the field "kind" has the value "stock"
  final String? when;
  final bool disabled;
  final bool multiple;
  final Widget? child;

  bool get isText => const {FieldType.text, FieldType.email, FieldType.phone, FieldType.password, FieldType.number, FieldType.textarea}.contains(type);
}

/// Heading inside a form
SiteField part(String text, {String? when}) => SiteField(FieldType.heading, '', text, null, when: when);
SiteField info(Widget child, {String? when}) => SiteField(FieldType.info, '', '', null, child: child, when: when);
SiteField note(String text) => info(Text(text, style: const TextStyle(color: Palette.ink2, fontSize: .82 * rem)));
SiteField files({String name = 'files[]', String text = 'Pictures or documents', String? hint, bool multiple = true, bool required = false}) => SiteField(FieldType.file, name, text, null, hint: hint, multiple: multiple, required: required);

enum ButtonLook { primary, plain, danger }

/// Button that sends a form. [target], [name] and [value] say how it differs from the others.
class Submit {
  const Submit(this.text, {this.look = ButtonLook.primary, this.name, this.value, this.target, this.confirm, this.icon});
  final String text;
  final ButtonLook look;
  final String? name;
  final String? value;
  final String? target;
  final String? confirm;
  final String? icon;
}

class SiteForm extends StatefulWidget {
  const SiteForm(this.target, this.fields, this.buttons, {this.hidden = const {}, this.confirm, this.cancel = false, this.foot = false, this.onDone, this.onceKey, super.key});

  /// "POST /tickets"
  final String target;
  final List<SiteField?> fields;
  final List<Submit> buttons;
  final Map<String, Object?> hidden;
  final String? confirm;

  /// Shows a button that leaves the page
  final bool cancel;

  /// Buttons in a line of their own, for forms that fill a page
  final bool foot;
  final VoidCallback? onDone;

  /// Makes a value that is sent as "request_key" and stays the same until the server accepted the form
  final String Function()? onceKey;

  @override
  State<SiteForm> createState() => _SiteFormState();
}

class _SiteFormState extends State<SiteForm> {
  late final List<SiteField> _fields = widget.fields.nonNulls.toList();
  final _texts = <String, TextEditingController>{};
  final _values = <String, Object?>{};
  final _files = <String, List<XFile>>{};
  Map<String, String> _errors = {};
  String? _problem;
  Submit? _busy;
  late final String? _key = widget.onceKey?.call();

  /// Lines of a purchase
  final _lines = <_Line>[];

  @override
  void initState() {
    super.initState();
    for (final f in _fields) {
      if (f.isText) {
        _texts[f.name] = TextEditingController(text: '${f.value ?? ''}');
      } else if (f.type == FieldType.checks) {
        // Several groups may belong to the same field, such as the permissions of a role
        _values[f.name] = {...?_values[f.name] as Set<String>?, for (final v in f.value as Iterable<Object?>? ?? const []) '$v'};
      } else if (f.type == FieldType.lines) {
        _lines.add(_Line());
      } else if (f.type == FieldType.checkbox) {
        _values[f.name] = f.value == true || f.value == 1 || f.value == '1';
      } else if (f.name.isNotEmpty) {
        final v = '${f.value ?? ''}';
        // A choice that no longer exists is not sent back
        final list = f.type == FieldType.select ? choices(f.options) : null;
        _values[f.name] = list == null || list.any((o) => o.$1 == v) ? v : (f.empty == '' && list.isNotEmpty ? list.first.$1 : '');
      }
    }
  }

  @override
  void dispose() {
    for (final c in [..._texts.values, for (final l in _lines) ...[l.quantity, l.cost]]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _shown(SiteField f) {
    if (f.when == null) return true;
    final [name, value] = f.when!.split('=');
    return _values[name] == value;
  }

  Map<String, String> _check(List<SiteField> fields) {
    final errors = <String, String>{};
    for (final f in fields) {
      final text = _texts[f.name]?.text.trim() ?? '';
      final missing = f.isText ? text.isEmpty : f.type == FieldType.file ? (_files[f.name] ?? const []).isEmpty : _values[f.name] == '';
      if (f.required && f.name.isNotEmpty && missing) {
        errors[f.name] = f.isText ? 'Please fill this in.' : 'Please choose.';
      } else if (f.type == FieldType.number && text.isNotEmpty) {
        final n = double.tryParse(text);
        final (min, max) = (f.min == null ? null : toNumber(f.min), f.max == null ? null : toNumber(f.max));
        if (n == null) {
          errors[f.name] = 'Please enter a number.';
        } else if (min != null && n < min) {
          errors[f.name] = 'At least ${plainNumber(min)}.';
        } else if (max != null && n > max) {
          errors[f.name] = 'At most ${plainNumber(max)}.';
        }
      }
    }
    return errors;
  }

  Future<void> _send(Submit button) async {
    if (_busy != null) return;
    FocusScope.of(context).unfocus();
    final fields = [for (final f in _fields) if (_shown(f) && !f.disabled) f];
    final errors = _check(fields);
    setState(() {
      _errors = errors;
      _problem = null;
    });
    if (errors.isNotEmpty) {
      setState(() => _problem = 'Please check the marked fields.');
      return;
    }
    final question = button.confirm ?? (button.target == null ? widget.confirm : null);
    if (question != null && !await confirm(context, question, button.text)) return;
    if (!mounted) return;

    final values = <(String, String)>[
      for (final e in widget.hidden.entries) if (e.value != null) (e.key, '${e.value}'),
      for (final f in fields)
        if (f.isText)
          (f.name, f.type == FieldType.password ? _texts[f.name]!.text : _texts[f.name]!.text.trim())
        else if (f.type == FieldType.checkbox) ...[if (_values[f.name] == true) (f.name, '1')]
        else if (f.type == FieldType.checks) ...[for (final (v, _) in choices(f.options)) if ((_values[f.name]! as Set<String>).contains(v)) (f.name, v)]
        else if (f.type == FieldType.lines) ...[for (final l in _lines) ...[('item[]', l.item), ('qty[]', l.quantity.text.trim()), ('cost[]', l.cost.text.trim())]]
        else if (f.type == FieldType.radio) ...[if (_values[f.name] != '') (f.name, '${_values[f.name]}')]
        else if (f.name.isNotEmpty && f.type != FieldType.file)
          (f.name, '${_values[f.name]}'),
      if (_key != null) ('request_key', _key),
      if (button.name != null) (button.name!, button.value ?? ''),
    ];
    final uploads = [for (final f in fields) if (f.type == FieldType.file) for (final x in _files[f.name] ?? const <XFile>[]) (f.name, x)];
    final controller = SiteScope.read(context);
    final target = button.target ?? widget.target;
    setState(() => _busy = button);
    try {
      final answer = await controller.ref.read(apiProvider).change(target, values, uploads);
      widget.onDone?.call();
      await controller.finish(target, answer);
    } on ApiException catch (e) {
      if (!mounted) return;
      // "received.5" is the field "received[5]"
      final byName = {for (final x in e.errors.entries) x.key.split('.').indexed.map((k) => k.$1 == 0 ? k.$2 : '[${k.$2}]').join(): x.value};
      final known = {for (final f in fields) for (final n in [f.name, f.name.replaceAll('[]', '')]) if (byName[n] != null) f.name: byName[n]!};
      final rest = [for (final x in byName.entries) if (!known.containsKey(x.key) && !known.containsKey('${x.key}[]')) x.value];
      setState(() {
        _errors = known;
        _problem = [e.message, ...rest].join(' ');
      });
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final buttons = Wrap(spacing: 8, runSpacing: 8, children: [
      for (final b in widget.buttons) LookButton(b.text, b.look, _busy != null ? null : () => _send(b), icon: b.icon, busy: _busy == b),
      if (widget.cancel) LookButton('Cancel', ButtonLook.plain, _busy != null ? null : () => Navigator.of(context).maybePop()),
    ]);
    final shown = [for (final (n, f) in _fields.indexed) if (_shown(f)) (n, f)];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: EdgeInsets.fromLTRB(18, 18, 18, widget.foot ? 18 : 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16, children: [
          if (_problem != null) Semantics(liveRegion: true, child: Transform.translate(offset: const Offset(0, 6), child: alert('bad', _problem!, icon: 'exclamation-circle'))),
          for (final (i, (n, f)) in shown.indexed) KeyedSubtree(key: ValueKey(n), child: _field(f, first: i == 0)),
        ]),
      ),
      if (widget.foot) body(buttons, line: true) else Padding(padding: const EdgeInsets.all(18), child: buttons),
    ]);
  }

  /// Item, quantity and cost, as often as needed. The hint of the field is the currency.
  Widget _lineFields(SiteField f) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
        Text(f.text, style: const TextStyle(fontSize: .95 * rem, fontWeight: FontWeight.w600)),
        for (final l in _lines)
          Container(
            key: ObjectKey(l),
            decoration: BoxDecoration(border: Border.all(color: Palette.line), borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [
              PickBox('Item', f.options, value: l.item, empty: 'Choose…', onChanged: (v) => setState(() => l.item = v)),
              Row(spacing: 8, children: [
                Expanded(child: TextField(controller: l.quantity, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'Quantity'))),
                Expanded(child: TextField(controller: l.cost, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(hintText: 'Unit cost (${f.hint})'))),
              ]),
              if (_lines.length > 1)
                Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => setState(() => _lines.remove(l)), child: const Text('Remove'))),
            ]),
          ),
        if (_lines.length < (f.max as int? ?? 100)) Align(alignment: Alignment.centerLeft, child: LookButton('Add line', ButtonLook.plain, () => setState(() => _lines.add(_Line())), icon: 'plus-lg')),
      ]);

  void _set(String name, Object? v) => setState(() {
        _values[name] = v;
        _errors.remove(name);
      });

  Widget _field(SiteField f, {required bool first}) {
    final error = _errors[f.name];
    switch (f.type) {
      case FieldType.heading:
        return Container(
          padding: EdgeInsets.only(top: first ? 0 : 16),
          decoration: first ? null : const BoxDecoration(border: Border(top: BorderSide(color: Palette.line2))),
          child: Semantics(header: true, child: Text(f.text, style: const TextStyle(fontSize: .95 * rem, fontWeight: FontWeight.w600))),
        );
      case FieldType.info:
        return f.child!;
      case FieldType.checkbox:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          MergeSemantics(
            child: InkWell(
              onTap: f.disabled ? null : () => _set(f.name, _values[f.name] != true),
              child: Row(children: [
                Switch(value: _values[f.name] == true, onChanged: f.disabled ? null : (v) => _set(f.name, v), materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
                const SizedBox(width: 8),
                Expanded(child: Text(f.text)),
              ]),
            ),
          ),
          if (f.hint != null) _Hint(f.hint!),
          if (error != null) _Error(error),
        ]);
      case FieldType.checks:
        final chosen = _values[f.name]! as Set<String>;
        final all = [for (final o in choices(f.options)) o.$1];
        return Container(
          decoration: BoxDecoration(border: Border.all(color: Palette.line), borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(f.text, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: .87 * rem)),
            for (final (id, name) in choices(f.options))
              CheckboxListTile(
                value: chosen.contains(id), dense: true, contentPadding: EdgeInsets.zero, visualDensity: VisualDensity.compact, controlAffinity: ListTileControlAffinity.leading,
                title: Text(name, style: const TextStyle(fontSize: .88 * rem)),
                onChanged: f.disabled ? null : (v) => _set(f.name, v! ? {...chosen, id} : ({...chosen}..remove(id))),
              ),
            if (!f.disabled) TextButton(onPressed: () => _set(f.name, chosen.containsAll(all) ? chosen.difference({...all}) : {...chosen, ...all}), child: const Text('Select or clear all')),
          ]),
        );
      case FieldType.lines:
        return _lineFields(f);
      case FieldType.radio:
        return _Labelled(f, error, Wrap(spacing: 8, runSpacing: 4, children: [
          for (final (id, name) in choices(f.options)) ChoiceChip(label: Text(name), selected: _values[f.name] == id, onSelected: (_) => _set(f.name, id)),
        ]));
      case FieldType.file:
        return _Labelled(f, error, FileInput(files: _files[f.name] ?? const [], onChanged: (v) => setState(() {
              _files[f.name] = f.multiple || v.isEmpty ? v : [v.last];
              _errors.remove(f.name);
            })));
      case FieldType.select:
        return _Labelled(f, error, PickBox(f.text, f.options, value: _values[f.name]! as String, empty: f.empty ?? 'Choose…', canBeEmpty: f.empty != '' && !(f.required && f.empty == null), error: error != null, onChanged: (v) => _set(f.name, v)));
      case FieldType.date || FieldType.time || FieldType.dateTime:
        return _Labelled(f, error, WhenBox(f.type, f.text, value: _values[f.name]! as String, min: f.min as String?, max: f.max as String?, error: error != null, canBeEmpty: !f.required, onChanged: (v) => _set(f.name, v)));
      default:
        return _Labelled(f, error, TextField(
          key: ValueKey('field ${f.name}'),
          controller: _texts[f.name],
          enabled: !f.disabled,
          obscureText: f.type == FieldType.password,
          minLines: f.type == FieldType.textarea ? f.rows : 1,
          maxLines: f.type == FieldType.textarea ? f.rows + 6 : 1,
          inputFormatters: [if (f.maxLength != null) LengthLimitingTextInputFormatter(f.maxLength)],
          autocorrect: f.type == FieldType.text || f.type == FieldType.textarea,
          textCapitalization: f.type == FieldType.textarea ? TextCapitalization.sentences : TextCapitalization.none,
          keyboardType: switch (f.type) {
            FieldType.number => TextInputType.numberWithOptions(decimal: f.decimals),
            FieldType.email => TextInputType.emailAddress,
            FieldType.phone => TextInputType.phone,
            FieldType.textarea => TextInputType.multiline,
            _ => null,
          },
          decoration: InputDecoration(hintText: f.placeholder, error: error == null ? null : const SizedBox.shrink()),
          onChanged: (_) {
            if (_errors.containsKey(f.name)) setState(() => _errors.remove(f.name));
          },
        ));
    }
  }
}

class _Line {
  String item = '';
  final quantity = TextEditingController();
  final cost = TextEditingController();
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(top: 4), child: Text(text, style: const TextStyle(fontSize: .79 * rem, color: Palette.ink2, height: 1.4)));
}

class _Error extends StatelessWidget {
  const _Error(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(top: 4), child: Semantics(liveRegion: true, child: Text(text, style: const TextStyle(fontSize: .8 * rem, color: Palette.bad))));
}

/// Name above, hint and error below the control
class _Labelled extends StatelessWidget {
  const _Labelled(this.f, this.error, this.child);
  final SiteField f;
  final String? error;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final field = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text.rich(
            TextSpan(children: [TextSpan(text: f.text), if (f.required) const TextSpan(text: ' *', style: TextStyle(color: Palette.bad))]),
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: .84 * rem),
          ),
          const SizedBox(height: 5),
          child,
          if (f.hint != null) _Hint(f.hint!),
          if (error != null) _Error(error!),
        ]);
    // Several buttons stay separate for a screen reader; one control is read together with its name
    return f.type == FieldType.file || f.type == FieldType.radio ? field : MergeSemantics(child: field);
  }
}

/// The look of a select box; a tap opens the choices from below, with a search when there are many.
class PickBox extends StatelessWidget {
  const PickBox(this.title, this.options, {required this.value, required this.empty, required this.onChanged, this.canBeEmpty = true, this.error = false, super.key});
  final String title;
  final Object? options;
  final String value;
  final String empty;
  final bool canBeEmpty;
  final bool error;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final list = choices(options);
    final chosen = list.where((o) => o.$1 == value).firstOrNull;
    return _Box(
      label: title,
      error: error,
      icon: 'chevron-down',
      onTap: () async {
        FocusScope.of(context).unfocus();
        // Otherwise the keyboard comes back after the choice
        FocusManager.instance.primaryFocus?.unfocus();
        final picked = await showModalBottomSheet<String>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => _Choices(title, [if (canBeEmpty) ('', empty), ...list], value));
        if (picked != null && picked != value) onChanged(picked);
      },
      child: Text(chosen?.$2 ?? empty, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: .89 * rem, color: chosen == null ? Palette.ink2 : Palette.ink)),
    );
  }
}

class _Choices extends StatefulWidget {
  const _Choices(this.title, this.options, this.value);
  final String title;
  final List<(String, String)> options;
  final String value;

  @override
  State<_Choices> createState() => _ChoicesState();
}

class _ChoicesState extends State<_Choices> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final found = [for (final o in widget.options) if (o.$2.toLowerCase().contains(_search)) o];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 10), child: Text(widget.title, style: Theme.of(context).textTheme.titleMedium)),
        if (widget.options.length > 10)
          Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 10), child: TextField(decoration: InputDecoration(hintText: 'Search', prefixIcon: bi_('search')), onChanged: (v) => setState(() => _search = v.trim().toLowerCase()))),
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: found.length,
            itemBuilder: (context, i) => ListTile(
              title: Text(found[i].$2),
              selected: found[i].$1 == widget.value,
              trailing: found[i].$1 == widget.value ? bi_('check-lg', color: Palette.accent) : null,
              onTap: () => Navigator.pop(context, found[i].$1),
            ),
          ),
        ),
        const SizedBox(height: 8),
      ]),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.label, required this.icon, required this.onTap, required this.child, this.error = false, this.onClear});
  final String label;
  final String icon;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  final Widget child;
  final bool error;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true, label: label,
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: error ? Palette.bad : Palette.field)),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 42),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(children: [
                Expanded(child: child),
                const SizedBox(width: 6),
                if (onClear != null) InkWell(onTap: onClear, child: Padding(padding: const EdgeInsets.all(4), child: Icon(bi('x-lg'), size: 13, color: Palette.ink2, semanticLabel: 'Remove $label'))) else bi_(icon, size: 14, color: Palette.ink2),
              ]),
            ),
          ),
        ),
      );
}

/// Date, time or both, chosen with the pickers of the phone. Values as in HTML: 2026-12-31, 08:30, 2026-12-31T08:30.
class WhenBox extends StatelessWidget {
  const WhenBox(this.type, this.title, {required this.value, required this.onChanged, this.min, this.max, this.canBeEmpty = true, this.error = false, super.key});
  final FieldType type;
  final String title;
  final String value;
  final String? min;
  final String? max;
  final bool canBeEmpty;
  final bool error;
  final ValueChanged<String> onChanged;

  Future<void> _pick(BuildContext context) async {
    FocusScope.of(context).unfocus();
    var day = '';
    if (type != FieldType.time) {
      final now = serverNow();
      final first = DateTime.tryParse(min ?? '') ?? DateTime(now.year - 30);
      final last = DateTime.tryParse(max ?? '') ?? DateTime(now.year + 30);
      var start = DateTime.tryParse(value) ?? now;
      if (start.isBefore(first)) start = first;
      if (start.isAfter(last)) start = last;
      final picked = await showDatePicker(context: context, initialDate: start, firstDate: first, lastDate: last);
      if (picked == null) return;
      day = isoDate(picked);
      if (type == FieldType.date) return onChanged(day);
    }
    if (!context.mounted) return;
    final clock = value.split('T').last.split(':');
    final time = await showTimePicker(
      context: context,
      initialTime: clock.length > 1 ? TimeOfDay(hour: int.parse(clock[0]), minute: int.parse(clock[1])) : const TimeOfDay(hour: 8, minute: 30),
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (time == null) return;
    final hm = '${'${time.hour}'.padLeft(2, '0')}:${'${time.minute}'.padLeft(2, '0')}';
    onChanged(type == FieldType.time ? hm : '${day}T$hm');
  }

  @override
  Widget build(BuildContext context) => _Box(
        label: title,
        error: error,
        icon: type == FieldType.time ? 'clock' : 'calendar3',
        onTap: () => _pick(context),
        onClear: canBeEmpty && value.isNotEmpty ? () => onChanged('') : null,
        child: Text(
          value.isEmpty ? (type == FieldType.time ? '--:--' : 'Choose a date') : switch (type) { FieldType.date => date(value), FieldType.time => value, _ => dateTime(value) },
          style: TextStyle(fontSize: .89 * rem, color: value.isEmpty ? Palette.ink2 : Palette.ink),
        ),
      );
}

// ---- Buttons

class LookButton extends StatelessWidget {
  const LookButton(this.text, this.look, this.onPressed, {this.icon, this.busy = false, super.key});
  final String text;
  final ButtonLook look;
  final VoidCallback? onPressed;
  final String? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final child = Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
      if (busy) const SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2)) else if (icon != null) Icon(bi(icon!), size: 15),
      Flexible(child: Text(text)),
    ]);
    return switch (look) {
      ButtonLook.primary => FilledButton(onPressed: onPressed, child: child),
      ButtonLook.plain => OutlinedButton(onPressed: onPressed, child: child),
      ButtonLook.danger => OutlinedButton(onPressed: onPressed, style: OutlinedButton.styleFrom(foregroundColor: Palette.bad, side: const BorderSide(color: Color(0xFFECC4C0))), child: child),
    };
  }
}

/// Button that opens a page
Widget go(String path, String text, {String? icon, ButtonLook look = ButtonLook.plain}) => Builder(builder: (context) => LookButton(text, look, () => openPath(context, path), icon: icon));

/// Button that sends one request, e.g. post('DELETE /roles/5', 'Delete', confirm: 'Delete the role?')
class Post extends StatefulWidget {
  const Post(this.target, this.text, {this.look = ButtonLook.plain, this.confirm, this.icon, this.values = const {}, this.asLink = false, super.key});
  final String target;
  final String text;
  final ButtonLook look;
  final String? confirm;
  final String? icon;
  final Map<String, String> values;
  final bool asLink;

  @override
  State<Post> createState() => _PostState();
}

class _PostState extends State<Post> {
  bool _busy = false;

  Future<void> _run() async {
    if (widget.confirm != null && !await confirm(context, widget.confirm!, widget.text)) return;
    if (!mounted) return;
    final controller = SiteScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final answer = await controller.ref.read(apiProvider).change(widget.target, [for (final e in widget.values.entries) (e.key, e.value)]);
      await controller.finish(widget.target, answer);
    } on ApiException catch (e) {
      tell(messenger, e.details, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => widget.asLink ? TextButton(onPressed: _busy ? null : _run, child: Text(widget.text)) : LookButton(widget.text, widget.look, _busy ? null : _run, icon: widget.icon, busy: _busy);
}

/// Switches a record on or off
Widget activeButton(String path, bool active, {String on = 'Activate', String off = 'Deactivate', String? confirm, ButtonLook look = ButtonLook.plain}) =>
    Post('PATCH $path', active ? off : on, look: look, confirm: active ? confirm : null, values: {'status': active ? 'inactive' : 'active'});

/// Button that opens a small form from below
Widget formButton(String text, String title, SiteForm Function(VoidCallback close) form, {ButtonLook look = ButtonLook.plain}) => Builder(
      builder: (context) => LookButton(text, look, () {
        final controller = SiteScope.read(context);
        showModalBottomSheet<void>(
          context: context, isScrollControlled: true, useSafeArea: true,
          builder: (sheet) => SiteScope(
            controller: controller,
            child: SingleChildScrollView(
              padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: Text(title, style: Theme.of(sheet).textTheme.titleMedium)),
                form(() => Navigator.pop(sheet)),
              ]),
            ),
          ),
        );
      }),
    );

/// Gets a file from the server and lets the user choose where to keep it
class Download extends StatefulWidget {
  const Download(this.path, this.text, {this.icon = 'download', super.key});
  final String path;
  final String text;
  final String icon;

  @override
  State<Download> createState() => _DownloadState();
}

class _DownloadState extends State<Download> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) => LookButton(widget.text, ButtonLook.plain, _busy ? null : () async {
        setState(() => _busy = true);
        await saveFromServer(ScaffoldMessenger.of(context), SiteScope.read(context).ref.read(apiProvider), widget.path);
        if (mounted) setState(() => _busy = false);
      }, icon: widget.icon, busy: _busy);
}

/// Approve or reject: two buttons that send the same note to different addresses
Widget decision(String path, String heading, String help) => panel(heading, [
      SiteForm('POST $path/approve', [
        SiteField(FieldType.textarea, 'note', 'Note', null, rows: 2, hint: '$help A note is required when you reject.'),
      ], [
        const Submit('Approve'),
        Submit('Reject', look: ButtonLook.danger, target: 'POST $path/reject'),
      ]),
    ]);

/// A whole page with one form
Widget formPanel(String target, List<SiteField?> fields, String button, {Map<String, Object?> hidden = const {}, String? confirm, bool cancel = true, String? title, String? icon}) =>
    panel(title, [SiteForm(target, fields, [Submit(button, icon: icon)], hidden: hidden, confirm: confirm, cancel: cancel, foot: true)]);
