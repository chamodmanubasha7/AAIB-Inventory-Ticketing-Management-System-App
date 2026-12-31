import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../chart.dart';
import '../filters.dart';
import '../form.dart';
import '../ui.dart';
import 'dashboard.dart' show jobFeed;
import 'shared.dart';

const _requestsBack = ('/maintenance/requests', 'Maintenance requests');
const _back = ('/maintenance', 'Maintenance');

String _clock(Object? v) => blank(v) || '$v'.length < 5 ? '' : '$v'.substring(0, 5);
String _low(Object? v) => label(v).toLowerCase();
Widget _assetSub(Json m) => sub(m['asset_name'], '${m.text('asset_code')}, ${m.text('branch_name')}');
Object? _assetLink(Site p, Json m) => link(p.can('assets.view') ? 'assets/${m.text('asset_id')}' : null, '${m.text('asset_code')} – ${m.text('asset_name')}');
SiteField _pictures({String? hint}) => files(hint: hint);
Widget _title(Object? text) => Text('$text', style: const TextStyle(fontWeight: FontWeight.w600));

Widget maintenanceRows(List<Json> rows) => SiteTable(const ['', '', '', ''], [
      for (final m in rows) [Strong('maintenance/${m.text('id')}', m['asset_name'], '${m.text('maintenance_no')}, ${_low(m['maintenance_type'])}'), m['technician_name'] ?? 'Not assigned', blank(m['scheduled_date']) ? 'Not planned' : date(m['scheduled_date']), status(m.flag('is_late') ? 'overdue' : m['status'])],
    ]);

SitePage maintenancePage(Site p) {
  final d = p.d;
  final titles = p.names('maintenanceTitles');
  final view = titles.containsKey(p.f['view']) ? p.f.text('view') : '';
  final oversee = p.can('maintenance.view', 'maintenance.manage');
  final costs = p.can('maintenance.costs');
  final report = view == 'reports';
  return SitePage(
    titles[view] ?? 'Maintenance',
    actions: [
      go('maintenance/history', 'Asset history', icon: 'clock-history'),
      if (p.can('maintenance.request')) go('maintenance/requests/create', 'New request', icon: 'plus-lg'),
      if (p.can('maintenance.manage')) go('maintenance/create', 'New maintenance', icon: 'plus-lg', look: ButtonLook.primary),
    ],
    content: [
      ViewTabs(view, {'': 'All records', if (oversee && p.can('maintenance.work')) 'mine': 'Mine', 'upcoming': 'Upcoming', 'overdue': 'Overdue', 'reports': 'Completion reports'}),
      listPanel(
        p,
        FilterBar(p, {
          'status': Filter('All statuses', report ? const {'awaiting_approval': 'Awaiting approval', 'completed': 'Approved'} : {'open': 'All open', ...p.labels('maintenanceStatuses')}),
          'type': Filter('All types', p.labels('maintenanceTypes')),
          'priority': Filter('All priorities', p.labels('ticketPriorities')),
          if (oversee) ...{'technician_id': Filter('All technicians', d['technicians']), 'branch_id': Filter('All branches', d['branches'])},
        }, placeholder: 'Number, work order, asset, ticket', more: {
          'category_id': Filter('All asset categories', d['categories']),
          if (oversee) 'department_id': Filter('All departments', d['departments']),
          if (view != 'overdue') 'overdue': const Filter('Overdue or not', {'1': 'Only overdue'}),
          'from': const Filter('Opened', null), 'to': const Filter('to', null),
        }),
        [const H('Maintenance', sort: 'no'), const H('Asset', sort: 'asset'), const H('Type', sort: 'type'), const H('Priority', sort: 'priority'), 'Technician', if (report) ...['Sent', 'Result'] else const H('Scheduled', sort: 'date'), const H('Status', sort: 'status'), if (costs) num_('Cost')],
        (rows) => [
          for (final m in rows)
            [
              Strong('maintenance/${m.text('id')}', m['maintenance_no'], blank(m['work_order_no']) ? m['branch_name'] : '${m.text('work_order_no')}, ${m.text('branch_name')}'), sub(m['asset_name'], m['asset_code']), label(m['maintenance_type']), status(m['priority']), m['technician_name'],
              if (report) ...[dateTime(m['submitted_at']), label(m['result'])] else sub(date(m['scheduled_date']), _clock(m['start_time'])),
              inline([status(m['status']), if (m.flag('is_late')) status('overdue')]),
              if (costs) p.money(m['total_cost']),
            ],
        ],
        empty(const {'upcoming': 'Nothing is planned', 'overdue': 'Nothing is overdue', 'reports': 'No completion reports'}[view] ?? 'No maintenance found', 'Change the filters to see more.', 'tools'),
      ),
    ],
  );
}

SitePage maintenanceDashboardPage(Site p) {
  final d = p.d;
  final f = p.f;
  final n = d.object('n');
  final lists = d.object('lists');
  final q = '${f.text('branch_id').isEmpty ? '' : '&branch_id=${f.text('branch_id')}'}&from=${f.text('from')}&to=${f.text('to')}';
  final recent = d.list('recent');
  StatCard s(String text, Object? v, String icon, String? path, [String tone = '']) => StatCard(text, v, icon, path: path, tone: tone);
  return SitePage(
    'Maintenance dashboard',
    intro: '${d.flag('oversee') ? 'Figures cover ${f.text('scope_name')}' : 'Figures cover the jobs assigned to you'}, ${date(f['from'])} to ${date(f['to'])}.',
    actions: [
      go('maintenance/calendar', 'Calendar', icon: 'calendar3'),
      if (p.can('maintenance.request')) go('maintenance/requests/create', 'New request', icon: 'plus-lg'),
      if (p.can('maintenance.manage')) go('maintenance/create', 'New maintenance', icon: 'plus-lg', look: ButtonLook.primary),
    ],
    content: [
      dashboardTabs(p),
      dashboardFilters(p, d['branches'] ?? const <Object>[]),
      statsTitle('Jobs opened in this period'),
      stats([
        s('Total maintenance', n['total'], 'tools', 'maintenance?${q.substring(1)}'),
        s('To be planned', n['requested'], 'hourglass-split', 'maintenance?status=requested$q', 'warn'),
        s('Scheduled', n['scheduled'], 'calendar-check', 'maintenance?status=scheduled$q'),
        s('In progress', n['in_progress'], 'play-circle', 'maintenance?status=in_progress$q'),
        s('Pending or on hold', n.integer('pending') + n.integer('on_hold'), 'pause-circle', 'maintenance?status=open$q', 'warn'),
        s('Reports to verify', n['awaiting_approval'], 'clipboard-check', 'maintenance?view=reports&status=awaiting_approval$q', n.integer('awaiting_approval') > 0 ? 'warn' : ''),
        s('Completed', n['completed'], 'check2-circle', 'maintenance?status=completed$q', 'good'),
        s('Cancelled', n['cancelled'], 'x-circle', 'maintenance?status=cancelled$q'),
      ]),
      statsTitle('Attention'),
      stats([
        s('New requests', n['new_requests'], 'inbox', 'maintenance/requests?status=submitted', n.integer('new_requests') > 0 ? 'warn' : ''),
        s('Requests under review', n['reviewing'], 'search', 'maintenance/requests?status=under_review'),
        s('Overdue', n['overdue'], 'alarm', 'maintenance?view=overdue$q', n.integer('overdue') > 0 ? 'bad' : 'good'),
        s('Upcoming', n['upcoming'], 'calendar-event', 'maintenance?view=upcoming$q'),
        s('Assets under maintenance', n['assets_out'], 'pc-display', p.can('assets.view') ? 'assets?status=under_maintenance' : null, 'warn'),
        s('Equipment to inspect', n['to_inspect'], 'clipboard-data', 'maintenance?type=inspection&status=open'),
        if (d['cost'] != null) s('Maintenance expenses', p.money(d['cost']), 'cash-stack', 'maintenance/expenses?${q.substring(1)}', 'wide'),
      ]),
      for (final c in d.list('charts')) chart(c),
      for (final (key, heading, more, none) in const [
        ('mine', 'My tasks', 'maintenance?view=mine&status=open', 'Nothing is assigned to you'),
        ('critical', 'Critical repairs', 'maintenance?priority=critical&status=open', 'No open emergencies or critical jobs'),
        ('overdue', 'Overdue', 'maintenance?view=overdue', 'Nothing is overdue'),
        ('upcoming', 'Upcoming', 'maintenance?view=upcoming', 'Nothing is planned'),
        ('assigned', 'Technicians at work', 'maintenance?status=in_progress', 'No work is in progress'),
      ])
        if (lists[key] != null) jobFeed(heading, more, lists.list(key), none),
      if (d['attention'] != null)
        panel('Assets that need attention', more: p.can('reports.maintenance') ? const ('reports/assets-to-maintain', 'Show all') : null, [
          if (d.list('attention').isEmpty)
            empty('No asset is waiting for maintenance', '', 'check2-circle')
          else
            SiteTable(const ['', '', ''], [for (final a in d.list('attention')) [Strong('assets/${a.text('id')}', a['name'], a['asset_code']), status(a['asset_condition']), blank(a['next_service_date']) ? const Text('') : 'Service due ${date(a['next_service_date'])}']]),
        ]),
      panel('Recent activity', [
        body(recent.isEmpty
            ? muted('Nothing recorded yet.')
            : timeline([
                for (final h in recent)
                  (inline([SiteLink('maintenance/${h.text('maintenance_id')}', h.text('maintenance_no')), boldText(label(h['event'] == 'status' ? h['to_status'] : h['event']), blank(h['note']) ? '' : ': ${cut(h['note'], 110)}')]), '${h['full_name'] ?? 'System'}, ${dateTime(h['created_at'])}'),
              ])),
      ]),
    ],
  );
}

SitePage maintenanceFormPage(Site p) {
  final d = p.d;
  final plan = p.can('maintenance.manage');
  final t = d['ticket'] == null ? null : d.object('ticket');
  return SitePage('New maintenance', back: const [_back], intro: t == null ? null : 'For ticket ${t.text('ticket_no')}: ${t.text('subject')}', content: [
    formPanel('POST /maintenance', hidden: t == null ? const {} : {'ticket_id': t['id'], 'asset_id': t['asset_id']}, [
      if (t == null) SiteField(FieldType.select, 'asset_id', 'Asset', d['asset'], required: true, options: d['assets']) else info(sub('Asset', '${t.text('asset_code')} – ${t.text('asset_name')}', bold: true)),
      SiteField(FieldType.select, 'maintenance_type', 'Type', 'corrective', required: true, empty: '', options: p.labels('maintenanceTypes')),
      SiteField(FieldType.select, 'priority', 'Priority', t?['priority'] ?? 'medium', required: true, empty: '', options: p.labels('ticketPriorities'), hint: 'Emergencies are announced to all administrators.'),
      SiteField(FieldType.textarea, 'problem_description', 'Problem or task', t?['description'], required: true, rows: 4, maxLength: 5000),
      part('Plan'),
      if (plan) SiteField(FieldType.select, 'technician_id', 'Technician', t?['technician_id'], options: d['technicians'], empty: 'Assign later'),
      SiteField(FieldType.date, 'scheduled_date', 'Scheduled date', d['date'], min: today(), hint: 'Without a date the job waits to be planned.'),
      const SiteField(FieldType.time, 'start_time', 'Start time', null),
      const SiteField(FieldType.time, 'end_time', 'End time', null),
      SiteField(FieldType.date, 'expected_completion', 'Expected completion', null, min: today()),
      if (plan) const SiteField(FieldType.textarea, 'instructions', 'Instructions for the technician', null, rows: 2, maxLength: 1000),
      part('Checklist'),
      SiteField(FieldType.select, 'template_id', 'Checklist template', null, options: d['templates'], empty: 'None'),
      const SiteField(FieldType.textarea, 'checklist', 'Own questions', null, hint: 'One per line. Every checklist must be finished before the report can be sent.'),
      const SiteField(FieldType.checkbox, 'distinct', 'This is a different problem than the job that is already open for this asset', false),
    ], 'Create maintenance'),
  ]);
}

/// The server keeps earlier values as JSON text.
Json _details(Object? text) {
  try {
    final v = jsonDecode('$text');
    return v is Map ? v.cast<String, dynamic>() : {};
  } on FormatException {
    return {};
  }
}

String _shown(String key, Object? v) => key.endsWith('_at')
    ? dateTime(v)
    : key.endsWith('_date') || key == 'expected_completion'
        ? date(v)
        : const {'result', 'condition_after', 'priority', 'maintenance_type', 'recurrence'}.contains(key)
            ? label(v)
            : '$v';

Widget maintenanceTimeline(List<Json> history) => timeline([
      for (final h in history)
        () {
          final what = h['event'] == 'status' ? label(h['to_status']) : const {'work_order': 'Work order'}[h['event']] ?? label(h['event']);
          final before = {for (final e in _details(h['details']).entries) if (!blank(e.value) && !e.key.endsWith('_id')) label(e.key): _shown(e.key, e.value)};
          final text = boldText(what, blank(h['note']) ? '' : ': ${h.text('note')}');
          return (before.isEmpty ? text : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text, Fold('Earlier version', facts(before))]) as Object, '${h['full_name'] ?? 'System'}, ${dateTime(h['created_at'])}');
        }(),
    ]);

List<SiteField> _reportFields(Json m) => [
      SiteField(FieldType.textarea, 'diagnosis', 'Diagnosis', m['diagnosis'], rows: 2, maxLength: 5000),
      SiteField(FieldType.textarea, 'work_performed', 'Work performed', m['work_performed'], required: true, maxLength: 5000),
      SiteField(FieldType.textarea, 'labour_details', 'Labour details', m['labour_details'], rows: 2, maxLength: 1000, hint: 'Who worked how long.'),
      SiteField(FieldType.textarea, 'inspection_details', 'Inspection results and notes', m['inspection_details'], rows: 2, maxLength: 5000),
      SiteField(FieldType.textarea, 'recommendations', 'Recommendations', m['recommendations'], rows: 2, maxLength: 5000),
    ];

List<SiteField> _expenseFields(Site p, Json? e) => [
      SiteField(FieldType.select, 'category', 'Category', e?['category'], required: true, options: p.names('expenseCategories')),
      SiteField(FieldType.text, 'description', 'Description', e?['description'], required: true, maxLength: 255),
      SiteField(FieldType.number, 'quantity', 'Quantity', e == null ? '1' : plainNumber(toNumber(e['quantity'])), decimals: true, min: 0.01),
      SiteField(FieldType.number, 'unit_cost', 'Unit cost (${p.setting('currency')})', e?['unit_cost'], required: true, decimals: true, min: 0),
      SiteField(FieldType.date, 'expense_date', 'Date', e?['expense_date'] ?? today(), required: true, max: today()),
      files(text: 'Invoice', multiple: false, hint: 'Only people who may see costs can open it.'),
    ];

/// Made once per form, so that a repeated tap or a lost answer takes a part from stock only once
String _newKey() {
  final random = Random.secure();
  return [for (var i = 0; i < 16; i++) random.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
}

SitePage maintenanceJobPage(Site p) {
  final d = p.d;
  final m = d.object('m');
  final id = m.text('id');
  final allow = d.object('allow');
  final work = allow.flag('work');
  final inspections = d.list('inspections');
  final openChecks = inspections.where((i) => blank(i['completed_at'])).length;
  final parts = d.list('parts');
  final expenses = d.list('expenses');
  final costs = d.flag('costs');
  final prices = costs || p.can('stock.manage');
  final canUseParts = d.flag('canUseParts');
  final order = d['order'] == null ? null : d.object('order');
  final next = d.strings('next');
  final assignments = d.list('assignments');
  final categories = p.names('expenseCategories');
  double cost(Json x) => blank(x['voided_at']) ? toNumber(x['quantity']) * toNumber(x['unit_cost']) : 0;
  final byKind = <String, double>{};
  for (final e in expenses) {
    if (e['status'] != 'void') byKind[e.text('category')] = (byKind[e.text('category')] ?? 0) + toNumber(e['total']);
  }
  final time = blank(m['start_time']) ? '' : ', ${_clock(m['start_time'])}${blank(m['end_time']) ? '' : ' to ${_clock(m['end_time'])}'}';
  final oversee = p.can('maintenance.view', 'maintenance.manage');
  final texts = {for (final f in _reportFields(m)) if (!blank(f.value)) f.text: prose(f.value)};
  return SitePage(
    m.text('maintenance_no'),
    back: const [_back],
    intro: inline([status(m['status']), status(m['priority']), if (m.flag('is_late')) status('overdue'), '${label(m['maintenance_type'])} maintenance of ${m.text('asset_name')}']),
    actions: [
      if (allow.flag('accept')) Post('POST /maintenance/$id/accept', 'Accept assignment', look: ButtonLook.primary, icon: 'check2'),
      if (order != null) go('maintenance/work-orders/${order.text('id')}', 'Work order', icon: 'file-earmark-text'),
    ],
    content: [
      if (m['status'] == 'in_progress' && !blank(m['verification_note'])) alert('warn', 'The report was returned: ${m.text('verification_note')}', icon: 'arrow-return-left'),
      panel('Task', [
        body(prose(m['problem_description'])),
        body(facts({
          'Asset': _assetLink(p, m), 'Asset status': status(m['asset_status']), 'Category': m['category_name'], 'Branch': m['branch_name'], 'Technician': m['technician_name'], 'Scheduled': '${date(m['scheduled_date'])}$time', 'Expected completion': date(m['expected_completion']), 'Started': dateTime(m['started_at']), 'Completed': dateTime(m['completed_at']),
          'Request': link(allow.flag('request') ? 'maintenance/requests/${m.text('request_id')}' : null, blank(m['request_no']) ? null : '${m.text('request_no')}, ${m.text('request_by')}'),
          'Ticket': link(allow.flag('ticket') ? 'tickets/${m.text('ticket_id')}' : null, m['ticket_no']),
          'Schedule': link(!blank(m['schedule_id']) && oversee ? 'maintenance/schedules/${m.text('schedule_id')}' : null, m['schedule_title']),
          'Opened by': m['requester_name'],
        }), line: true),
      ]),
      if (allow.flag('review'))
        panel('Verify the report', [
          SiteForm('POST /maintenance/$id/complete', const [SiteField(FieldType.textarea, 'note', 'Note', null, maxLength: 500, hint: 'Required when you return the report.')], [
            const Submit('Approve', confirm: 'Approve the report? The job is completed and the asset gets the status and condition of the report.'),
            Submit('Return for correction', look: ButtonLook.danger, target: 'POST /maintenance/$id/return-report'),
          ]),
        ])
      else if (m['status'] == 'awaiting_approval')
        alert('info', 'The report waits for verification${m.integer('submitted_by') == p.session.userId ? ' by somebody else' : ''}.', icon: 'hourglass-split'),
      if (next.isNotEmpty)
        panel('Next step', [
          SiteForm('POST /maintenance/$id/status', [
            if (order != null && blank(order['approved_at']) && blank(m['started_at'])) note('The work order must be approved before the work starts.'),
            const SiteField(FieldType.textarea, 'note', 'Note or reason', null, rows: 2, maxLength: 500, hint: 'Required to pause, hold or cancel.'),
          ], [
            for (final s in next)
              Submit(
                {'in_progress': blank(m['started_at']) ? 'Start work' : 'Resume work', 'pending': 'Mark pending', 'on_hold': 'Put on hold', 'cancelled': 'Cancel job'}[s] ?? label(s),
                look: const {'in_progress': ButtonLook.primary, 'cancelled': ButtonLook.danger}[s] ?? ButtonLook.plain, name: 'status', value: s,
                confirm: s == 'cancelled' ? 'Cancel this job? It cannot be reopened.' : null,
              ),
          ]),
        ]),
      if (const ['awaiting_approval', 'completed'].contains(m['status']))
        panel('Completion report', trailing: status(m['status'] == 'completed' ? 'approved' : 'awaiting_approval'), [
          body(facts({
            'Result': label(m['result']), 'Condition': '${blank(m['condition_before']) ? '' : '${label(m['condition_before'])} → '}${label(m['condition_after'])}', 'Next maintenance': date(m['next_service_date']),
            'Sent': blank(m['submitter_name']) ? null : '${m.text('submitter_name')}, ${dateTime(m['submitted_at'])}', 'Verified': blank(m['verifier_name']) ? null : '${m.text('verifier_name')}, ${dateTime(m['verified_at'])}', 'Note of the verifier': m['status'] == 'completed' ? m['verification_note'] : null, ...texts,
          })),
          if (allow.flag('correct'))
            foldForm('Correct this report', SiteForm('POST /maintenance/$id/correct', [..._reportFields(m), const SiteField(FieldType.text, 'reason', 'Reason for the correction', null, required: true, maxLength: 500, hint: 'The earlier version stays in the history.')], const [Submit('Save correction', look: ButtonLook.plain)])),
        ]),
      if (inspections.isNotEmpty || d['templates'] != null)
        panel('Inspections and checklists', [
          if (inspections.isEmpty)
            body(muted('No checklist yet.'))
          else
            SiteTable(const ['Inspection', 'Checklist', 'Answered', 'Result', ''], [
              for (final i in inspections)
                () {
                  final open = blank(i['completed_at']) && work;
                  final path = 'maintenance/inspections/${i.text('id')}';
                  return [Strong(path, i['inspection_no']), i['title'], '${i.text('answered')} of ${i.text('questions')}', status(i['outcome'] ?? 'open'), go(path, open ? 'Fill in' : 'View', look: open ? ButtonLook.primary : ButtonLook.plain)];
                }(),
            ]),
          if (d['templates'] != null)
            foldForm('Add a checklist', SiteForm('POST /maintenance/$id/inspections', [
              SiteField(FieldType.select, 'template_id', 'Template', null, options: d['templates'], empty: 'None'),
              const SiteField(FieldType.textarea, 'checklist', 'Own questions', null, rows: 2, hint: 'One per line.'),
            ], const [Submit('Add checklist', look: ButtonLook.plain)])),
        ]),
      panel('Spare parts', [
        if (parts.isEmpty)
          empty('No parts used', '', 'nut')
        else
          SiteTable(['Part', 'Used', num_('Quantity'), if (prices) ...[num_('Unit cost'), num_('Cost')], ''], [
            for (final x in parts)
              () {
                final gone = !blank(x['voided_at']);
                final cells = [
                  sub(x['part_name'], [x['item_code'], x['description'], x['full_name'], if (gone) 'Returned: ${x.text('void_reason')} (${x.text('return_no')})'].where((v) => !blank(v)).join(', '), bold: true),
                  sub(date(x['used_on']), blank(x['transaction_no']) ? 'Bought directly' : x['transaction_no']), x['quantity'],
                  if (prices) ...[p.money(x['unit_cost']), p.money(cost(x))],
                  if (canUseParts && !gone && !blank(x['transaction_no']))
                    formButton('Return', 'Return ${x.text('part_name')}', (close) => SiteForm('POST /maintenance/parts/${x.text('id')}/return', const [SiteField(FieldType.text, 'reason', 'Reason for the return', null, required: true, maxLength: 200)], const [Submit('Return to stock')], confirm: 'Put this part back into stock?', onDone: close))
                  else
                    const Text(''),
                ];
                return gone ? Struck(cells) : cells;
              }(),
          ]),
        if (canUseParts && choices(d['stock']).isNotEmpty)
          foldForm('Take a part from stock', SiteForm('POST /maintenance/$id/parts', [
            SiteField(FieldType.select, 'stock_item_id', 'Part from the stock of ${m.text('branch_name')}', null, required: true, options: d['stock']),
            const SiteField(FieldType.text, 'description', 'Purpose', null, maxLength: 255),
            const SiteField(FieldType.number, 'quantity', 'Quantity', '1', required: true, min: 1),
            SiteField(FieldType.number, 'unit_cost', 'Unit cost (${p.setting('currency')})', null, min: 0, decimals: true, hint: 'Empty: last purchase price.'),
            SiteField(FieldType.date, 'used_on', 'Used on', today(), required: true, max: today()),
          ], const [Submit('Take from stock', look: ButtonLook.plain)], onceKey: _newKey))
        else if (canUseParts)
          body(muted('There is no stock at ${m.text('branch_name')}. Record parts bought directly as an expense.'), line: true),
      ]),
      if (costs)
        panel('Cost', [
          if (expenses.isNotEmpty)
            SiteTable(['Expense', 'Date', 'Status', num_('Quantity'), num_('Unit cost'), num_('Total'), ''], [
              for (final e in expenses)
                () {
                  final gone = e['status'] == 'void';
                  final cells = [
                    sub(e['description'], '${categories[e['category']] ?? label(e['category'])}, ${e.text('full_name')}${blank(e['void_reason']) ? '' : '. Cancelled: ${e.text('void_reason')}'}', bold: true), date(e['expense_date']), status(e['status']), plainNumber(toNumber(e['quantity'])), p.money(e['unit_cost']), p.money(gone ? 0 : e['total']),
                    inline([if (!blank(e['file_id'])) Download('files/maintenance/${e.text('file_id')}?download=1', 'Invoice'), if (e.flag('editable')) go('maintenance/expenses/edit/${e.text('id')}', 'Edit')]),
                  ];
                  return gone ? Struck(cells) : cells;
                }(),
            ]),
          body(facts({'Parts from stock': p.money(parts.fold<double>(0, (a, x) => a + cost(x))), for (final e in byKind.entries) categories[e.key] ?? label(e.key): p.money(e.value), 'Total': p.money(m['total_cost'])}), line: expenses.isNotEmpty),
          if (allow.flag('expense')) foldForm('Record an expense', SiteForm('POST /maintenance/$id/expenses', _expenseFields(p, null), const [Submit('Save expense', look: ButtonLook.plain)])),
        ]),
      filesPanel(d.list('files'), 'maintenance'),
      if (work)
        panel('Record progress', [
          SiteForm('POST /maintenance/$id/notes', [const SiteField(FieldType.textarea, 'note', 'Progress note', null, rows: 2, maxLength: 1000), _pictures()], const [Submit('Save progress', look: ButtonLook.plain)]),
        ]),
      if (work && m['status'] == 'in_progress')
        panel('Completion report', [
          if (openChecks > 0) Padding(padding: const EdgeInsets.fromLTRB(18, 18, 18, 0), child: alert('warn', 'Finish the checklist first: $openChecks inspection(s) are open.', icon: 'exclamation-triangle')),
          SiteForm('POST /maintenance/$id/report', [
            ..._reportFields(m),
            SiteField(FieldType.select, 'result', 'Result', m['result'], required: true, options: p.labels('maintenanceResults')),
            SiteField(FieldType.select, 'condition_after', 'Asset condition after the work', m['condition_after'], required: true, options: p.labels('assetConditions'), hint: 'The asset changes only after the report was verified.'),
            if (blank(m['schedule_id'])) SiteField(FieldType.date, 'next_service_date', 'Next maintenance date', m['next_service_date'], min: isoDate(DateTime.parse(today()).add(const Duration(days: 1)))),
            _pictures(),
          ], const [Submit('Send report')], confirm: 'Send this report? You cannot change it while it is being verified.', foot: true),
        ]),
      if (allow.flag('plan'))
        panel('Plan and assign', more: const ('maintenance/assignments', 'Workload'), [
          SiteForm('PUT /maintenance/$id', [
            SiteField(FieldType.select, 'technician_id', 'Technician', m['technician_id'], options: {for (final w in d.list('workload')) w.text('id'): '${w.text('full_name')} (${w.text('branch_name')}), ${w.text('open')} open, ${_low(w['availability'])}'}, empty: 'Assign later'),
            SiteField(FieldType.date, 'scheduled_date', 'Scheduled date', m['scheduled_date'], required: true),
            SiteField(FieldType.time, 'start_time', 'From', _clock(m['start_time'])),
            SiteField(FieldType.time, 'end_time', 'To', _clock(m['end_time'])),
            SiteField(FieldType.date, 'expected_completion', 'Expected completion', m['expected_completion']),
            SiteField(FieldType.select, 'priority', 'Priority', m['priority'], empty: '', options: p.labels('ticketPriorities')),
            SiteField(FieldType.textarea, 'instructions', 'Instructions', assignments.isNotEmpty && blank(assignments.first['ended_at']) ? assignments.first['instructions'] : null, rows: 2, maxLength: 1000),
            if (!blank(m['scheduled_date']) || !blank(m['technician_id'])) const SiteField(FieldType.text, 'note', 'Reason for the change', null, maxLength: 500, hint: 'Required for a new date or technician.'),
          ], const [Submit('Save plan', look: ButtonLook.plain)]),
        ]),
      if (allow.flag('order'))
        panel(null, [
          foldForm('Write a work order', line: false, SiteForm('POST /maintenance/$id/work-order', const [
            SiteField(FieldType.textarea, 'instructions', 'Instructions', null, required: true, maxLength: 5000),
            SiteField(FieldType.textarea, 'required_parts', 'Required parts', null, rows: 2, maxLength: 2000),
          ], const [Submit('Create work order', look: ButtonLook.plain)])),
        ]),
      if (order != null) panel('Work order', trailing: status(order['status']), [body(sub(SiteLink('maintenance/work-orders/${order.text('id')}', order.text('work_order_no'), strong: true), cut(order['instructions'], 220)))]),
      if (assignments.isNotEmpty)
        panel('Assignments', [
          body(timeline([
            for (final x in assignments)
              (
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [inline([_title(x['technician_name']), status(x['status'])]), if (!blank(x['instructions'])) prose(x['instructions'])]),
                'Assigned ${dateTime(x['assigned_at'])} by ${x['assigner_name'] ?? 'the schedule'}${blank(x['accepted_at']) ? '' : ', accepted ${dateTime(x['accepted_at'])}'}${blank(x['ended_at']) ? '' : ', ended ${dateTime(x['ended_at'])}'}',
              ),
          ])),
        ]),
      panel('History', [body(maintenanceTimeline(d.list('history')))]),
    ],
  );
}

SitePage assignmentsPage(Site p) {
  final rows = p.d.list('rows');
  final open = p.d.list('unassigned');
  return SitePage(
    'Technician assignment',
    intro: 'Technicians and their open maintenance, the least busy first. From ${p.setting('maintenance_job_limit')} open jobs on, a technician counts as fully booked.',
    content: [
      panel(null, [
        FilterBar(p, {'availability': const Filter('Any availability', {'available': 'Available', 'working': 'Working', 'fully_booked': 'Fully booked'}), 'branch_id': Filter('All branches', p.d['branches'])}, placeholder: 'Name or employee ID'),
        if (rows.isEmpty)
          empty('No technicians found', 'Give an employee a role with the permission “Carry out assigned maintenance”.', 'person-gear')
        else
          SiteTable(['Technician', 'Branch and department', 'Contact', 'Availability', num_('Open'), num_('Not started'), num_('In progress'), num_('On hold'), num_('Overdue'), num_('Done in 30 days'), 'Next date'], [
            for (final w in rows)
              [Strong('maintenance?technician_id=${w.text('id')}&status=open', w['full_name'], '${w.text('employee_no')}${blank(w['job_position']) ? '' : ', ${w.text('job_position')}'}'), sub(w['branch_name'], w['department_name']), w.textOrNull('phone') ?? w['email'], status(w['availability']), boldText(w.text('open'), ''), w['waiting'], w['in_progress'], w['paused'], w['overdue'], w['completed'], date(w['next_date'])],
          ]),
      ]),
      panel('Jobs without a technician', [if (open.isEmpty) empty('Every open job has a technician', '', 'check2-circle') else maintenanceRows(open)]),
    ],
  );
}

SitePage maintenanceHistoryPage(Site p) {
  final d = p.d;
  final a = d['asset'] == null ? null : d.object('asset');
  final oversee = p.can('maintenance.view', 'maintenance.manage');
  final costs = p.can('maintenance.costs');
  final rows = d.list('rows');
  return SitePage(
    a == null ? 'Asset maintenance history' : 'Maintenance of ${a.text('asset_code')}',
    back: [_back, if (a != null) const ('/maintenance/history', 'History')],
    intro: a == null ? 'Completed and verified work, newest first. It stays here when an asset is deactivated or disposed.' : inline([a['name'], status(a['status']), 'Next service: ${date(a['next_service_date'])}']),
    content: [
      panel(null, [
        FilterBar(p, {'type': Filter('All types', p.labels('maintenanceTypes')), if (a == null) 'category_id': Filter('All asset categories', d['categories']), if (oversee) ...{'technician_id': Filter('All technicians', d['technicians']), if (a == null) 'branch_id': Filter('All branches', d['branches'])}}, dates: true, placeholder: 'Number, asset, ticket, technician'),
        if (rows.isEmpty)
          empty('No completed maintenance', '', 'clock-history')
        else ...[
          body(timeline([
            for (final m in rows)
              (
                Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 3, children: [
                  inline([_title(date(m['completed_at'])), if (a == null) link(oversee ? 'maintenance/history?asset_id=${m.text('asset_id')}' : null, '${m.text('asset_code')} ${m.text('asset_name')}'), status(m['result'])]),
                  prose(cut(m['work_performed'], 400)),
                  SiteLink('maintenance/${m.text('id')}', m.text('maintenance_no')),
                ]),
                '${label(m['maintenance_type'])}. ${m['technician_name'] ?? 'No technician'}. Condition: ${_low(m['condition_before'] ?? 'unknown')} → ${_low(m['condition_after'])}${blank(m['ticket_no']) ? '' : '. Ticket ${m.text('ticket_no')}'}${costs ? '. Cost: ${p.money(m['total_cost'])}' : ''}${blank(m['next_service_date']) ? '' : '. Next maintenance: ${date(m['next_service_date'])}'}',
              ),
          ])),
          PagerBar(d),
        ],
      ]),
    ],
  );
}

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// On a phone the website shows the days with something planned below each other; so does this page.
SitePage calendarPage(Site p) {
  final d = p.d;
  final first = DateTime.parse(d.text('first'));
  final days = d.object('days');
  final now = today();
  final manage = p.can('maintenance.manage');
  final count = DateTime(first.year, first.month + 1, 0).day;
  String month(int by) => isoDate(DateTime(first.year, first.month + by)).substring(0, 7);
  Widget nav(int by, String icon, String name) => Builder(
        builder: (context) => IconButton.outlined(tooltip: name, icon: bi_(icon, size: 14), onPressed: () => SiteScope.read(context).show({...p.query, 'month': month(by)})),
      );
  return SitePage(
    'Maintenance calendar',
    actions: [
      if (p.can('maintenance.view', 'maintenance.manage')) go('maintenance/schedules', 'Schedules', icon: 'calendar-week'),
      if (manage) go('maintenance/create', 'New maintenance', icon: 'plus-lg', look: ButtonLook.primary),
    ],
    content: [
      panel(null, [
        FilterBar(p, {'month': Filter('This month', d['months']), 'type': Filter('All types', p.labels('maintenanceTypes')), 'asset_id': Filter('All assets', d['assets']), 'technician_id': Filter('All technicians', d['technicians']), 'branch_id': Filter('All branches', d['branches'])}, placeholder: 'Number, asset, technician'),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Row(children: [
            nav(-1, 'chevron-left', 'Previous month'),
            Expanded(child: Semantics(liveRegion: true, header: true, child: Text(monthName(first), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: rem)))),
            nav(1, 'chevron-right', 'Next month'),
          ]),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(18, 4, 18, 12),
          child: Wrap(spacing: 14, runSpacing: 4, alignment: WrapAlignment.center, children: [_Key('Job', Palette.info), _Key('Overdue', Palette.bad), _Key('Completed', Palette.good), _Key('From a schedule, no job yet', Palette.mute)]),
        ),
        if (days.isEmpty) empty('Nothing is planned in this month.', '', 'calendar3'),
        for (var i = 1; i <= count; i++)
          () {
            final day = isoDate(DateTime(first.year, first.month, i));
            final list = days.list(day);
            if (list.isEmpty && !(day == now)) return null;
            return _Day(p, day, list, isToday: day == now, canAdd: manage && day.compareTo(now) >= 0);
          }(),
      ]),
    ],
  );
}

class _Key extends StatelessWidget {
  const _Key(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, spacing: 5, children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        Text(text, style: const TextStyle(fontSize: 12, color: Palette.ink2)),
      ]);
}

class _Day extends StatelessWidget {
  const _Day(this.p, this.day, this.events, {required this.isToday, required this.canAdd});
  final Site p;
  final String day;
  final List<Json> events;
  final bool isToday;
  final bool canAdd;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: isToday ? const Color(0xFFF7FAFF) : null, border: const Border(top: BorderSide(color: Palette.line2))),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 6, children: [
          Row(children: [
            Expanded(child: Text('${int.parse(day.substring(8))} ${_weekdays[DateTime.parse(day).weekday - 1]}${isToday ? ', today' : ''}', style: TextStyle(fontWeight: FontWeight.w600, color: isToday ? Palette.accent : Palette.ink))),
            if (canAdd) SiteLink('maintenance/create?date=$day', 'Add'),
          ]),
          for (final e in events)
            if (e['schedule'] != null)
              _event(context, 'maintenance/schedules/${e.object('schedule').text('id')}', Palette.mute, '${e.object('schedule').text('asset_code')} ${e.object('schedule').text('asset_name')}', e.object('schedule').text('title'))
            else
              () {
                final m = e.object('job');
                final late = m.flag('is_late');
                return _event(context, 'maintenance/${m.text('id')}', late ? Palette.bad : m['status'] == 'completed' ? Palette.good : Palette.info, '${blank(m['start_time']) ? '' : '${_clock(m['start_time'])} '}${m.text('asset_code')} ${m.text('asset_name')}', '${label(m['maintenance_type'])}, ${_low(late ? 'overdue' : m['status'])}${blank(m['technician_name']) ? '' : ', ${m.text('technician_name')}'}');
              }(),
        ]),
      );

  Widget _event(BuildContext context, String path, Color color, String title, String text) => InkWell(
        onTap: () => openPath(context, path),
        child: Container(
          decoration: BoxDecoration(color: color.withValues(alpha: .08), border: Border(left: BorderSide(color: color, width: 3))),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: .84 * rem, color: color)), Text(text, style: const TextStyle(fontSize: .79 * rem, color: Palette.ink2))]),
        ),
      );
}

SitePage maintenanceRequestPage(Site p) {
  final d = p.d;
  final r = d.object('r');
  final id = r.text('id');
  final allow = d.object('allow');
  final may = p.can('maintenance.view', 'maintenance.manage') && p.inScope(r['branch_id']);
  return SitePage(
    r.text('request_no'),
    back: const [_requestsBack],
    intro: inline([status(r['status']), status(r['priority']), '${label(r['maintenance_type'])} maintenance of ${r.text('asset_name')}']),
    actions: [
      if (allow.flag('edit')) go('maintenance/requests/edit/$id', 'Edit', icon: 'pencil'),
      if (allow.flag('cancel')) Post('POST /maintenance/requests/$id/cancel', 'Cancel request', look: ButtonLook.danger, confirm: 'Cancel this request?'),
    ],
    content: [
      panel('Problem', [body(prose(r['problem_description']))]),
      if (allow.flag('review')) ...[
        decision('/maintenance/requests/$id', 'Decide about the request', 'Approving opens a maintenance job.'),
        if (r['status'] == 'submitted') Padding(padding: const EdgeInsets.only(bottom: 16), child: Post('POST /maintenance/requests/$id/start-review', 'Mark as under review')),
      ],
      if (!blank(r['maintenance_id']))
        panel('Progress', trailing: status(r['maintenance_status']), [
          body(facts({'Maintenance': link(may ? 'maintenance/${r.text('maintenance_id')}' : null, r['maintenance_no']), 'Technician': r['technician_name'], 'Scheduled': date(r['scheduled_date']), 'Started': dateTime(r['started_at']), 'Completed': dateTime(r['completed_at'])})),
        ]),
      filesPanel(d.list('files'), 'maintenance'),
      panel('Details', [
        body(facts({
          'Equipment': _assetLink(p, r), 'Asset status': status(r['asset_status']), 'Branch': r['branch_name'], 'Department': r['department_name'], 'Requester': '${r.text('requester_name')} (${r.text('requester_no')})', 'Reported': dateTime(r['created_at']), 'Requested for': date(r['requested_date']),
          'Ticket': link(blank(r['ticket_id']) ? null : 'tickets/${r.text('ticket_id')}', r['ticket_no']), 'Inspection': link(!blank(r['inspection_id']) && p.can('maintenance.view') ? 'maintenance/inspections/${r.text('inspection_id')}' : null, r['inspection_no']), 'Reviewed by': r['reviewer_name'], 'Review note': r['review_note'],
        })),
      ]),
      panel('History and comments', [
        body(maintenanceTimeline(d.list('history'))),
        if (allow.flag('comment')) ...[
          const Divider(),
          SiteForm('POST /maintenance/requests/$id/comments', [const SiteField(FieldType.textarea, 'comment', 'Add a comment', null, rows: 2, maxLength: 1000), _pictures()], const [Submit('Add comment', look: ButtonLook.plain)]),
        ],
      ]),
    ],
  );
}

SitePage maintenanceRequestsPage(Site p) {
  final oversee = p.d.flag('oversee');
  final create = p.can('maintenance.request');
  return SitePage(
    oversee ? 'Maintenance requests' : 'My maintenance requests',
    actions: [if (create) go('maintenance/requests/create', 'New request', icon: 'plus-lg', look: ButtonLook.primary)],
    content: [
      if (oversee) ViewTabs(const ['pending', 'mine'].contains(p.f['view']) ? p.f.text('view') : '', const {'': 'All requests', 'pending': 'To be decided', 'mine': 'My requests'}),
      listPanel(
        p,
        FilterBar(p, {'status': Filter('All statuses', {'open': 'All open', ...p.labels('maintenanceRequestStatuses')}), 'type': Filter('All types', p.labels('maintenanceTypes')), 'priority': Filter('All priorities', p.labels('ticketPriorities')), 'branch_id': Filter('All branches', p.d['branches'])}, dates: true, placeholder: 'Request, asset, ticket, person'),
        const [H('Request', sort: 'no'), H('Equipment', sort: 'asset'), 'Type', H('Priority', sort: 'priority'), 'Requester', 'Reported', H('Requested for', sort: 'date'), H('Status', sort: 'status')],
        (rows) => [
          for (final r in rows) [Strong('maintenance/requests/${r.text('id')}', r['request_no'], cut(r['problem_description'], 60)), sub(r['asset_name'], r['asset_code']), label(r['maintenance_type']), status(r['priority']), sub(r['requester_name'], r['branch_name']), date(r['created_at']), date(r['requested_date']), status(r['status'])],
        ],
        empty('No requests found', create ? 'Report equipment that needs maintenance with “New request”.' : '', 'inbox'),
      ),
    ],
  );
}

SitePage maintenanceRequestFormPage(Site p) {
  final d = p.d;
  final r = d['r'] == null ? null : d.object('r');
  final t = d['ticket'] == null ? null : d.object('ticket');
  final known = r ?? t;
  return SitePage(r == null ? 'New maintenance request' : 'Edit ${r.text('request_no')}', back: const [_requestsBack], intro: t == null ? null : 'For ticket ${t.text('ticket_no')}: ${t.text('subject')}', content: [
    formPanel(r == null ? 'POST /maintenance/requests' : 'PUT /maintenance/requests/${r.text('id')}', hidden: t == null ? const {} : {'ticket_id': t['id'], 'asset_id': t['asset_id']}, [
      if (known != null)
        info(sub('Equipment', '${known.text('asset_code')} – ${known.text('asset_name')}', bold: true))
      else
        SiteField(FieldType.select, 'asset_id', 'Equipment', d['asset'], required: true, options: d['assets'], hint: p.can('assets.view') ? 'Assets of the branches you may see.' : 'Equipment that was issued to you. For anything else create a ticket.'),
      SiteField(FieldType.select, 'maintenance_type', 'Type', r?['maintenance_type'] ?? 'corrective', required: true, empty: '', options: const {'corrective': 'Repair of a fault', 'preventive': 'Servicing', 'inspection': 'Inspection', 'emergency': 'Emergency'}),
      SiteField(FieldType.select, 'priority', 'Priority', r?['priority'] ?? t?['priority'] ?? 'medium', required: true, empty: '', options: p.labels('ticketPriorities')),
      SiteField(FieldType.date, 'requested_date', 'Requested date', r?['requested_date'], min: today(), hint: 'Optional. When it should be done.'),
      SiteField(FieldType.textarea, 'problem_description', 'Problem', r?['problem_description'] ?? t?['description'], required: true, rows: 5, maxLength: 5000),
      if (r == null) _pictures(hint: 'Optional. Pictures up to 5 MB; documents up to 10 MB.'),
      const SiteField(FieldType.checkbox, 'distinct', 'This is a different problem than the request that is already open for this equipment', false),
    ], r == null ? 'Submit request' : 'Save request'),
  ]);
}

SitePage partsPage(Site p) {
  final prices = p.can('maintenance.costs', 'stock.manage');
  return SitePage('Spare parts usage', intro: 'Parts taken from stock for maintenance. Record them on the page of the job.', content: [
    listPanel(
      p,
      FilterBar(p, {'state': const Filter('Used and returned', {'used': 'Used', 'returned': 'Returned to stock'}), 'branch_id': Filter('All branches', p.d['branches'])}, dates: true, placeholder: 'Part, maintenance, asset, person'),
      [const H('Part', sort: 'part'), const H('Used', sort: 'date'), num_('Quantity', 'quantity'), if (prices) ...[num_('Unit cost'), num_('Cost')], 'Maintenance', 'Recorded by', 'Stock transaction'],
      (rows) => [
        for (final x in rows)
          () {
            final gone = !blank(x['voided_at']);
            final cells = [
              sub(x['part_name'], [x['item_code'], x['description']].where((v) => !blank(v)).join(', '), bold: true), date(x['used_on']), x['quantity'],
              if (prices) ...[p.money(x['unit_cost']), p.money(gone ? 0 : toNumber(x['quantity']) * toNumber(x['unit_cost']))],
              sub(link('maintenance/${x.text('maintenance_id')}', x['maintenance_no']), '${x.text('asset_code')}, ${x.text('branch_name')}'), x['full_name'],
              sub(blank(x['transaction_no']) ? 'Bought directly' : link(p.can('stock.view') ? 'stock/transactions/${x.text('stock_transaction_id')}' : null, x['transaction_no']), blank(x['return_no']) ? null : 'Returned: ${x.text('return_no')}'),
            ];
            return gone ? Struck(cells) : cells;
          }(),
      ],
      empty('No parts found', '', 'nut'),
    ),
  ]);
}

SitePage expenseFormPage(Site p) {
  final e = p.d.object('e');
  final m = p.d.object('m');
  final id = e.text('id');
  return SitePage('Edit expense', back: [_back, ('/maintenance/${m.text('id')}', m.text('maintenance_no'))], content: [
    formPanel('PUT /maintenance/expenses/$id', _expenseFields(p, e), 'Save expense'),
    panel('Cancel the expense', [
      SiteForm('POST /maintenance/expenses/$id/void', const [SiteField(FieldType.text, 'reason', 'Reason', null, required: true, maxLength: 255)], const [Submit('Cancel expense', look: ButtonLook.danger)], confirm: 'Cancel this expense? It stays visible but no longer counts.'),
    ]),
  ]);
}

SitePage expensesPage(Site p) {
  final kinds = {...p.names('expenseCategories'), 'spare_parts': 'Spare parts'};
  final totals = p.d.object('totals');
  return SitePage(
    'Maintenance expenses',
    intro: 'Labour, services, transport and parts bought directly. The totals also contain the parts taken from stock.',
    actions: [if (p.can('reports.maintenance')) ...[go('reports/maintenance-cost-asset', 'By asset'), go('reports/branch-maintenance', 'By branch'), go('reports/maintenance-cost-month', 'By month')]],
    content: [
      listPanel(
        p,
        FilterBar(p, {'category': Filter('All categories', p.names('expenseCategories')), 'status': const Filter('All statuses', {'draft': 'Draft', 'approved': 'Approved', 'void': 'Cancelled'}), 'branch_id': Filter('All branches', p.d['branches'])}, dates: true, placeholder: 'Description, maintenance, asset'),
        before: [body(facts({'Total for the chosen branch and dates': p.money(totals.values.fold<double>(0, (a, v) => a + toNumber(v))), for (final e in totals.entries) kinds[e.key] ?? label(e.key): p.money(e.value)})), const Divider()],
        ['Expense', 'Maintenance', const H('Date', sort: 'date'), 'Recorded by', 'Status', num_('Quantity'), num_('Unit cost'), num_('Total', 'total')],
        (rows) => [
          for (final e in rows)
            () {
              final cells = [sub(e['description'], kinds[e['category']], bold: true), sub(link('maintenance/${e.text('maintenance_id')}', e['maintenance_no']), '${e.text('asset_code')}, ${e.text('branch_name')}'), date(e['expense_date']), e['full_name'], status(e['status']), plainNumber(toNumber(e['quantity'])), p.money(e['unit_cost']), p.money(e['total'])];
              return e['status'] == 'void' ? Struck(cells) : cells;
            }(),
        ],
        empty('No expenses found', 'Record them on the page of the maintenance job.', 'cash-stack'),
      ),
    ],
  );
}

SitePage checklistFormPage(Site p) {
  final t = p.d['t'] == null ? null : p.d.object('t');
  return SitePage(t == null ? 'Add checklist' : 'Edit checklist', back: const [('/maintenance/checklists', 'Checklist templates')], content: [
    formPanel(t == null ? 'POST /maintenance/checklists' : 'PUT /maintenance/checklists/${t.text('id')}', [
      SiteField(FieldType.text, 'name', 'Name', t?['name'], required: true, maxLength: 150),
      SiteField(FieldType.select, 'category_id', 'Asset category', t?['category_id'], options: p.d['categories'], empty: 'All categories'),
      SiteField(FieldType.textarea, 'instructions', 'Instructions', t?['instructions'], rows: 2, maxLength: 1000),
      SiteField(FieldType.textarea, 'questions', 'Questions', p.d.list('items').map((i) => '${i.text('question')}${blank(i['instructions']) ? '' : ' | ${i.text('instructions')}'}').join('\n'), required: true, rows: 12, hint: 'One per line, up to 50. Add a hint after a vertical bar: “Battery condition | Measure the voltage”. Inspections that already exist keep their questions.'),
    ], 'Save checklist'),
  ]);
}

SitePage checklistsPage(Site p) => SitePage(
      'Checklist templates',
      intro: 'Questions for inspections. The two examples are a starting point, not an official AAIB standard; change or deactivate them.',
      actions: [go('maintenance/checklists/create', 'Add checklist', icon: 'plus-lg', look: ButtonLook.primary)],
      content: [
        listPanel(
          p,
          FilterBar(p, {'category_id': Filter('All asset categories', p.d['categories']), 'active': const Filter('All states', {'1': 'Active', '0': 'Inactive'})}, placeholder: 'Name'),
          [const H('Checklist', sort: 'name'), 'Asset category', num_('Questions'), num_('Inspections'), 'State', ''],
          (rows) => [
            for (final t in rows)
              [_title(t['name']), t['category_name'] ?? 'All', t['questions'], t['used'], status(t.flag('is_active') ? 'active' : 'inactive'), inline([go('maintenance/checklists/edit/${t.text('id')}', 'Edit'), activeButton('/maintenance/checklists/${t.text('id')}/status', t.flag('is_active'))])],
          ],
          empty('No checklists found', '', 'ui-checks'),
        ),
      ],
    );

SitePage inspectionPage(Site p) {
  final d = p.d;
  final i = d.object('i');
  final id = i.text('id');
  final lines = d.list('lines');
  return SitePage(
    i.text('title'),
    back: [const ('/maintenance/inspections', 'Inspections'), ('/maintenance/${i.text('maintenance_id')}', i.text('maintenance_no'))],
    intro: inline([i['inspection_no'], status(i['outcome'] ?? 'open'), '${i.text('asset_code')} – ${i.text('asset_name')}']),
    content: [
      if (!blank(i['instructions'])) alert('info', i.text('instructions'), icon: 'info-circle'),
      if (d.flag('edit'))
        panel(null, [
          SiteForm('PUT /maintenance/inspections/$id', [
            for (final l in lines) ...[
              part('${l.text('position')}. ${l.text('question')}'),
              if (!blank(l['instructions'])) note(l.text('instructions')),
              SiteField(FieldType.radio, 'outcome[${l.text('id')}]', 'Result', l['outcome'], options: p.labels('inspectionOutcomes')),
              SiteField(FieldType.text, 'notes[${l.text('id')}]', 'Finding', l['note'], maxLength: 500, placeholder: 'Required for Fail and Requires Attention'),
            ],
            part('General'),
            SiteField(FieldType.textarea, 'general', 'General notes', i['notes'], rows: 2, maxLength: 5000),
          ], const [Submit('Save for later', look: ButtonLook.plain), Submit('Finish inspection', name: 'finish', value: '1', confirm: 'Finish this inspection? The answers can no longer be changed.')], foot: true),
        ])
      else ...[
        panel(null, [
          SiteTable(const ['Check', 'Result', 'Finding', 'Recorded by'], [for (final l in lines) [sub('${l.text('position')}. ${l.text('question')}', l['instructions']), status(l['outcome']), l['note'], sub(l['full_name'], blank(l['recorded_at']) ? null : dateTime(l['recorded_at']))]]),
          if (!blank(i['notes'])) body(sub('General notes', prose(i['notes']), bold: true), line: true),
        ]),
        if (blank(i['completed_at']) && const ['requested', 'scheduled'].contains(d.object('m')['status'])) Padding(padding: const EdgeInsets.only(bottom: 16), child: muted('The checklist can be filled in once the work has started.')),
      ],
      if (d.flag('follow'))
        panel('Follow-up', [
          SiteForm('POST /maintenance/inspections/$id/follow-up', [
            info(const Text('The problems found are copied. One follow-up per inspection is possible.')),
            SiteField(FieldType.select, 'kind', 'Create', 'request', empty: '', options: {'request': 'Maintenance request', if (p.can('tickets.create')) 'ticket': 'Ticket'}),
            SiteField(FieldType.select, 'category_id', 'Ticket category', null, required: true, options: d['categories'], when: 'kind=ticket'),
          ], const [Submit('Create')]),
        ]),
      panel('Details', [
        body(facts({
          'Maintenance': link('maintenance/${i.text('maintenance_id')}', i['maintenance_no']), 'Asset': _assetLink(p, i), 'Branch': i['branch_name'], 'Inspector': i['inspector_name'] ?? i['technician_name'], 'Planned': date(i['scheduled_date']), 'Inspected': dateTime(i['completed_at']),
          'Follow-up': blank(i['request_no']) ? link(blank(i['follow_up_ticket_id']) ? null : 'tickets/${i.text('follow_up_ticket_id')}', i['ticket_no']) : link('maintenance/requests/${i.text('follow_up_request_id')}', i['request_no']),
        })),
      ]),
    ],
  );
}

SitePage inspectionsPage(Site p) => SitePage(
      'Inspections',
      actions: [if (p.can('maintenance.settings')) go('maintenance/checklists', 'Checklist templates', icon: 'ui-checks')],
      content: [
        listPanel(
          p,
          FilterBar(p, {'outcome': const Filter('All results', {'open': 'Not finished', 'pass': 'Pass', 'requires_attention': 'Requires attention', 'fail': 'Fail'}), 'branch_id': Filter('All branches', p.d['branches'])}, dates: true, placeholder: 'Inspection, checklist, asset, inspector'),
          const [H('Inspection', sort: 'no'), H('Asset', sort: 'asset'), 'Checklist', 'Inspector', H('Inspected', sort: 'date'), 'Result', 'Follow-up'],
          (rows) => [
            for (final i in rows) [Strong('maintenance/inspections/${i.text('id')}', i['inspection_no'], i['maintenance_no']), _assetSub(i), sub(i['title'], '${i.text('answered')} of ${i.text('questions')} answered'), i['inspector_name'] ?? i['technician_name'], dateTime(i['completed_at']), status(i['outcome'] ?? 'open'), i['request_no'] ?? i['ticket_no']],
          ],
          empty('No inspections found', 'Add a checklist to a maintenance job or to a schedule.', 'clipboard-data'),
        ),
      ],
    );

SitePage scheduleFormPage(Site p) {
  final d = p.d;
  final s = d['s'] == null ? null : d.object('s');
  return SitePage(s == null ? 'Add schedule' : 'Edit schedule', back: const [('/maintenance/schedules', 'Maintenance schedules')], content: [
    formPanel(s == null ? 'POST /maintenance/schedules' : 'PUT /maintenance/schedules/${s.text('id')}', [
      SiteField(FieldType.text, 'title', 'Title', s?['title'], required: true, maxLength: 150, placeholder: 'e.g. Quarterly generator service'),
      SiteField(FieldType.select, 'asset_id', 'Asset', s?['asset_id'] ?? d['asset'], required: true, options: d['assets']),
      SiteField(FieldType.select, 'maintenance_type', 'Type', s?['maintenance_type'] ?? 'preventive', required: true, empty: '', options: const {'preventive': 'Preventive maintenance', 'inspection': 'Routine inspection'}),
      SiteField(FieldType.select, 'priority', 'Priority', s?['priority'] ?? 'medium', required: true, empty: '', options: p.labels('ticketPriorities')),
      SiteField(FieldType.textarea, 'description', 'Description', s?['description'], rows: 2, maxLength: 5000),
      part('Dates'),
      SiteField(FieldType.select, 'recurrence', 'Repeats', s?['recurrence'] ?? 'monthly', required: true, empty: '', options: p.names('recurrences')),
      SiteField(FieldType.number, 'interval_days', 'Number of days between two dates', s?['interval_days'], required: true, min: 1, max: 3650, when: 'recurrence=custom'),
      SiteField(FieldType.date, 'start_date', 'First date', s?['start_date'], required: true, hint: 'All later dates are counted from it.'),
      SiteField(FieldType.date, 'end_date', 'Last date', s?['end_date'], hint: 'Empty: no end.'),
      SiteField(FieldType.time, 'start_time', 'Start time', _clock(s?['start_time'])),
      SiteField(FieldType.time, 'end_time', 'End time', _clock(s?['end_time'])),
      part('Work'),
      SiteField(FieldType.select, 'technician_id', 'Technician or inspector', s?['technician_id'], options: d['technicians'], empty: 'Assign per job'),
      SiteField(FieldType.select, 'template_id', 'Checklist', s?['template_id'], options: d['templates'], empty: 'None', hint: 'Copied to every new job.'),
      SiteField(FieldType.textarea, 'instructions', 'Instructions for the technician', s?['instructions'], rows: 2, maxLength: 1000),
    ], 'Save schedule'),
  ]);
}

String _repeats(Site p, Json s) => s['recurrence'] == 'custom' ? 'Every ${s.text('interval_days')} days' : p.names('recurrences')[s['recurrence']] ?? label(s['recurrence']);

SitePage schedulePage(Site p) {
  final d = p.d;
  final s = d.object('s');
  final id = s.text('id');
  final live = const ['active', 'paused'].contains(s['status']) && p.can('maintenance.manage');
  final jobs = d.list('jobs');
  final dates = d.strings('dates');
  return SitePage(
    s.text('title'),
    back: const [('/maintenance/schedules', 'Maintenance schedules')],
    intro: inline([s['schedule_no'], status(s['status'])]),
    actions: [if (live) go('maintenance/schedules/edit/$id', 'Edit or reschedule', icon: 'pencil')],
    content: [
      panel('Schedule', [
        if (!blank(s['description'])) ...[body(prose(s['description'])), const Divider()],
        body(facts({
          'Asset': _assetLink(p, s), 'Branch': s['branch_name'], 'Type': label(s['maintenance_type']), 'Priority': status(s['priority']), 'Repeats': _repeats(p, s), 'First date': date(s['start_date']), 'Last date': blank(s['end_date']) ? 'No end' : date(s['end_date']), 'Next date': date(s['next_due_date']),
          'Time': blank(s['start_time']) ? null : '${_clock(s['start_time'])}${blank(s['end_time']) ? '' : ' to ${_clock(s['end_time'])}'}', 'Technician': s['technician_name'] ?? 'Assigned per job', 'Checklist': s['template_name'], 'Created by': s['creator_name'],
        })),
        if (!blank(s['instructions'])) body(sub('Instructions', prose(s['instructions']), bold: true), line: true),
      ]),
      panel('Jobs of this schedule', [if (jobs.isEmpty) empty('No job yet', 'The first one is created ${p.setting('maintenance_reminder_days')} days before the next date.', 'tools') else maintenanceRows(jobs)]),
      if (live)
        panel('Change status', [
          SiteForm('POST /maintenance/schedules/$id/status', const [SiteField(FieldType.text, 'note', 'Reason', null, maxLength: 500, hint: 'Required to cancel. An open job stays open.')], [
            if (s['status'] == 'active') const Submit('Pause', look: ButtonLook.plain, name: 'status', value: 'paused') else const Submit('Resume', name: 'status', value: 'active'),
            const Submit('Cancel schedule', look: ButtonLook.danger, name: 'status', value: 'cancelled', confirm: 'Cancel this schedule for good?'),
          ]),
        ]),
      if (dates.isNotEmpty) panel('Coming dates', [body(timeline([for (final x in dates) ('${_weekdays[DateTime.parse(x).weekday - 1]}, ${date(x)}', '')]))]),
      panel('History', [body(maintenanceTimeline(d.list('history')))]),
    ],
  );
}

SitePage schedulesPage(Site p) => SitePage(
      'Maintenance schedules',
      intro: 'Recurring work. Jobs are created ${p.setting('maintenance_reminder_days')} days before they are due.',
      actions: [
        go('maintenance/calendar', 'Calendar', icon: 'calendar3'),
        if (p.can('maintenance.manage')) ...[const Post('POST /maintenance/schedules/generate', 'Create due jobs now', icon: 'arrow-repeat'), go('maintenance/schedules/create', 'Add schedule', icon: 'plus-lg', look: ButtonLook.primary)],
      ],
      content: [
        listPanel(
          p,
          FilterBar(p, {'status': Filter('All statuses', p.labels('scheduleStatuses')), 'type': const Filter('All types', {'preventive': 'Preventive', 'inspection': 'Inspection'}), 'technician_id': Filter('All technicians', p.d['technicians']), 'branch_id': Filter('All branches', p.d['branches'])}, placeholder: 'Number, title, asset, technician'),
          const [H('Schedule', sort: 'title'), H('Asset', sort: 'asset'), 'Repeats', H('Next date', sort: 'due'), 'Technician', 'Status'],
          (rows) => [
            for (final s in rows)
              [Strong('maintenance/schedules/${s.text('id')}', s['title'], '${s.text('schedule_no')}, ${_low(s['maintenance_type'])}'), _assetSub(s), _repeats(p, s), inline([date(s['next_due_date']), if (s['status'] == 'active' && !blank(s['next_due_date']) && s.text('next_due_date').compareTo(today()) < 0) status('overdue')]), s['technician_name'], status(s['status'])],
          ],
          empty('No schedules found', 'Add one to plan preventive maintenance.', 'calendar-week'),
        ),
      ],
    );

SitePage maintenanceSettingsPage(Site p) {
  final s = p.d.object('s');
  return SitePage('Maintenance settings', content: [
    formPanel('PUT /maintenance/settings', [
      SiteField(FieldType.number, 'maintenance_reminder_days', 'Create jobs and remind (days before)', s['maintenance_reminder_days'], required: true, min: 1, max: 90),
      SiteField(FieldType.number, 'maintenance_job_limit', 'Fully booked from (open jobs)', s['maintenance_job_limit'], required: true, min: 1, max: 100, hint: 'Only a hint when you assign technicians.'),
      SiteField(FieldType.text, 'currency', 'Currency', s['currency'], required: true, maxLength: 3, hint: 'Three letters, shown with all amounts. Amounts are not converted.'),
      SiteField(FieldType.select, 'maintenance_follow_up', 'When an inspection fails', s['maintenance_follow_up'], required: true, empty: '', options: const {'manual': 'People decide about the follow-up', 'request': 'Create a maintenance request', 'ticket': 'Create a ticket'}),
      SiteField(FieldType.select, 'maintenance_follow_up_category', 'Category of the ticket', s['maintenance_follow_up_category'], required: true, options: p.d['categories'], when: 'maintenance_follow_up=ticket'),
      info(linkLine(const [('maintenance/checklists', 'Manage checklist templates')])),
    ], 'Save settings', cancel: false),
  ]);
}

SitePage workOrderPage(Site p) {
  final d = p.d;
  final o = d.object('o');
  final id = o.text('id');
  final allow = d.object('allow');
  return SitePage(
    o.text('work_order_no'),
    back: [const ('/maintenance/work-orders', 'Work orders'), ('/maintenance/${o.text('maintenance_id')}', o.text('maintenance_no'))],
    intro: inline([status(o['status']), status(o['priority']), '${label(o['maintenance_type'])} maintenance of ${o.text('asset_name')}']),
    actions: [if (allow.flag('approve')) Post('POST /maintenance/work-orders/$id/approve', 'Approve', look: ButtonLook.primary, icon: 'check2')],
    content: [
      panel('Work to be done', [
        body(facts({'Problem': prose(o['problem_description']), 'Instructions': prose(o['instructions']), 'Required parts': prose(o['required_parts'])})),
        if (allow.flag('edit'))
          foldForm('Change the instructions', SiteForm('PUT /maintenance/work-orders/$id', [
            SiteField(FieldType.textarea, 'instructions', 'Instructions', o['instructions'], required: true, maxLength: 5000),
            SiteField(FieldType.textarea, 'required_parts', 'Required parts', o['required_parts'], rows: 2, maxLength: 2000),
          ], const [Submit('Save', look: ButtonLook.plain)])),
      ]),
      filesPanel(d.list('files'), 'maintenance'),
      panel('Details', [
        body(facts({
          'Maintenance': link('maintenance/${o.text('maintenance_id')}', o['maintenance_no']), 'Asset': _assetLink(p, o), 'Location': '${o.text('branch_name')}${blank(o['location_name']) ? '' : ', ${o.text('location_name')}'}', 'Technician': o['technician_name'], 'Scheduled': date(o['scheduled_date']), 'Expected completion': date(o['expected_completion']), 'Started': dateTime(o['started_at']), 'Completed': dateTime(o['completed_at']), 'Written by': o['creator_name'],
          'Approved by': blank(o['approver_name']) ? 'Not yet' : '${o.text('approver_name')}, ${dateTime(o['approved_at'])}',
        })),
      ]),
      panel('History', [body(maintenanceTimeline(d.list('history')))]),
    ],
  );
}

SitePage workOrdersPage(Site p) => SitePage('Work orders', intro: 'Write a work order on the page of a maintenance job. Work can start once it is approved.', content: [
      listPanel(
        p,
        FilterBar(p, {'status': Filter('All statuses', p.labels('workOrderStatuses')), 'type': Filter('All types', p.labels('maintenanceTypes')), 'technician_id': Filter('All technicians', p.d['technicians']), 'branch_id': Filter('All branches', p.d['branches'])}, dates: true, placeholder: 'Work order, asset, technician'),
        const [H('Work order', sort: 'no'), H('Asset', sort: 'asset'), 'Type', 'Technician', H('Scheduled', sort: 'date'), 'Approved by', H('Status', sort: 'status')],
        (rows) => [for (final o in rows) [Strong('maintenance/work-orders/${o.text('id')}', o['work_order_no'], o['maintenance_no']), _assetSub(o), label(o['maintenance_type']), o['technician_name'], date(o['scheduled_date']), o['approver_name'], status(o['status'])]],
        empty('No work orders found', '', 'file-earmark-text'),
      ),
    ]);
