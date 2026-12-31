import 'package:material_ui/material_ui.dart';

import '../chart.dart';
import '../filters.dart';
import '../form.dart';
import '../ui.dart';
import 'dashboard.dart' show ticketFeed;
import 'shared.dart';

/// Due date of a ticket; without one its age, never a claim that it is late.
Object _due(Site p, Json t) {
  final open = p.isOne('ticketOpen', t['status']);
  if (blank(t['due_at'])) return muted(open ? 'Open for ${age(t['created_at'])}' : '–');
  return open && t.text('due_at').compareTo(nowText()) < 0 ? sub(status('overdue'), dateTime(t['due_at'])) : dateTime(t['due_at']);
}

Widget ticketRows(Site p, List<Json> rows) => SiteTable(['', '', '', num_('')], [for (final t in rows) [Strong('tickets/${t.text('id')}', t['subject'], '${t.text('ticket_no')}, ${t.text('branch_name')}'), status(t['priority']), status(t['status']), _due(p, t)]]);

SitePage ticketsPage(Site p) {
  final d = p.d;
  final oversee = d.flag('oversee');
  final wide = oversee || p.can('tickets.inventory');
  final work = p.can('tickets.work');
  final tabs = {'': wide || work ? 'All tickets' : 'My tickets', if (wide || work) 'mine': 'My tickets', if (work) 'assigned': 'Assigned to me', if (oversee) 'unassigned': 'Unassigned', 'new': 'New', 'overdue': 'Overdue'};
  final view = tabs.containsKey(p.f['view']) ? p.f.text('view') : '';
  return SitePage(
    const {'new': 'New tickets', 'overdue': 'Overdue tickets', 'unassigned': 'Unassigned tickets', 'assigned': 'Tickets assigned to me'}[view] ?? tabs[view]!,
    actions: [if (p.can('tickets.create')) go('tickets/create', 'New ticket', icon: 'plus-lg', look: ButtonLook.primary)],
    content: [
      ViewTabs(view, tabs),
      listPanel(
        p,
        FilterBar(p, {
          'status': Filter('All statuses', {'open': 'All open', ...p.labels('ticketStatuses')}),
          'priority': Filter('All priorities', p.labels('ticketPriorities')),
          'category_id': Filter('All categories', d['categories']),
          'technician_id': Filter('All technicians', d['technicians']),
          'branch_id': Filter('All branches', d['branches']),
        }, placeholder: 'Ticket, subject, person, asset ID', more: {
          if (wide) 'department_id': Filter('All departments', d['departments']),
          'from': const Filter('Created', null), 'to': const Filter('to', null), 'due_from': const Filter('Due', null), 'due_to': const Filter('to', null),
        }),
        const [H('Ticket', sort: 'no'), 'Category', H('Priority', sort: 'priority'), H('Status', sort: 'status'), 'Requester', 'Equipment', 'Technician', H('Created', sort: 'created'), H('Due or age', sort: 'due')],
        (rows) => [
          for (final t in rows)
            [Strong('tickets/${t.text('id')}', t['subject'], t['ticket_no']), t['category_name'], status(t['priority']), status(t['status']), sub(t['requester_name'], t['branch_name']), t['asset_code'], t['technician_name'], date(t['created_at']), _due(p, t)],
        ],
        empty('No tickets found', 'Change the filters or create a ticket.', 'ticket-detailed'),
      ),
    ],
  );
}

SitePage ticketDashboardPage(Site p) {
  final d = p.d;
  final n = d.object('n');
  final charts = d.list('charts');
  final oversee = d.flag('oversee');
  return SitePage(
    'Ticket dashboard',
    intro: charts.isNotEmpty ? 'Figures cover ${p.f.text('scope_name')}${oversee ? '' : ', tickets linked to equipment and your own'}.' : 'Figures cover the tickets you reported${p.can('tickets.work') ? ' or are assigned to' : ''}.',
    actions: [go('tickets', 'All tickets', icon: 'list-ul'), if (p.can('tickets.create')) go('tickets/create', 'New ticket', icon: 'plus-lg', look: ButtonLook.primary)],
    content: [
      dashboardTabs(p),
      if (charts.isNotEmpty) dashboardFilters(p),
      statsTitle('Attention'),
      stats([
        StatCard('Total tickets', n['total'], 'ticket-detailed', path: 'tickets'),
        StatCard('New in the last ${p.cfg.text('newTicketDays')} days', n['new'], 'stars', path: 'tickets?view=new'),
        StatCard('Critical and open', n['critical'], 'exclamation-octagon', path: 'tickets?priority=critical&status=open', tone: n.integer('critical') > 0 ? 'bad' : 'good'),
        StatCard('Overdue', n['overdue'], 'alarm', path: 'tickets?view=overdue', tone: n.integer('overdue') > 0 ? 'bad' : 'good'),
      ]),
      statsTitle('Status'),
      stats([
        for (final (s, icon, tone) in const [('submitted', 'inbox', ''), ('under_review', 'search', ''), ('assigned', 'person-check', ''), ('in_progress', 'play-circle', ''), ('pending', 'pause-circle', 'warn'), ('resolved', 'check2-circle', 'good'), ('closed', 'lock', 'good'), ('reopened', 'arrow-counterclockwise', 'warn')])
          StatCard(label(s), n[s], icon, path: 'tickets?status=$s', tone: tone),
      ]),
      if (charts.isNotEmpty) ...[for (final c in charts) chart(c), chart(d.object('workload')), statsTitle('By month'), for (final c in d.list('monthly')) chart(c)],
      for (final (key, heading, more, none) in const [
        ('assigned', 'My assigned tickets', 'tickets?view=assigned&status=open', 'Nothing is assigned to you'),
        ('critical', 'Critical tickets', 'tickets?priority=critical&status=open', 'No open critical tickets'),
        ('unassigned', 'Unassigned tickets', 'tickets?view=unassigned', 'Every open ticket has a technician'),
        ('overdue', 'Overdue tickets', 'tickets?view=overdue', 'No overdue tickets'),
        ('recent', 'Recently created', 'tickets', 'No tickets yet'),
        ('updated', 'Recently updated', 'tickets?sort=updated&dir=desc', 'No tickets yet'),
      ])
        if (d[key] is List) ticketFeed(p, heading, more, d.list(key), none),
    ],
  );
}

SitePage workloadPage(Site p) {
  final rows = p.d.list('rows');
  final open = p.d.list('unassigned');
  return SitePage(
    'Technician workload',
    back: const [('/tickets', 'Tickets')],
    intro: 'Active technicians and their work${p.session.branchScope == null ? '' : ' for ${p.session.user.text('branch_name')}'}, the busiest first.',
    content: [
      panel(null, [
        if (rows.isEmpty)
          empty('No active technicians', 'Give an employee a role with the permission “Work on assigned tickets”.', 'person-gear')
        else
          SiteTable(['Technician', num_('Open tickets'), num_('Not started'), num_('In progress'), num_('On hold'), num_('Critical'), num_('Overdue'), num_('Resolved in 30 days'), num_('Open maintenance')], [
            for (final w in rows)
              [Strong('tickets?technician_id=${w.text('id')}&status=open', w['full_name'], '${w.text('employee_no')}, ${w.textOrNull('job_position') ?? w.text('branch_name')}'), boldText(w.text('open'), ''), w['waiting'], w['in_progress'], w['pending'], w['critical'], w['overdue'], w['resolved'], w['jobs']],
          ]),
      ]),
      chart(p.d.object('chart')),
      panel('Unassigned tickets', more: const ('tickets?view=unassigned', 'Show all'), [if (open.isEmpty) empty('Every open ticket has a technician', '', 'check2-circle') else ticketRows(p, open)]),
    ],
  );
}

SitePage ticketHistoryPage(Site p) => SitePage(
      'Ticket history',
      back: const [('/tickets', 'Tickets')],
      intro: 'Every change of the tickets you may see, newest first. Entries cannot be changed or deleted.',
      content: [
        listPanel(
          p,
          FilterBar(p, {'event': Filter('All changes', p.names('ticketEvents')), 'status': Filter('Any new status', p.labels('ticketStatuses')), if (p.can('tickets.view', 'tickets.assign')) 'branch_id': Filter('All branches', p.d['branches'])}, dates: true, placeholder: 'Ticket, note, person'),
          const ['Date and time', 'Ticket', 'Change', 'Previous', 'New', 'Note', 'By'],
          (rows) => [
            for (final h in rows)
              [dateTime(h['created_at']), Strong('tickets/${h.text('ticket_id')}', h['subject'], h['ticket_no']), p.names('ticketEvents')[h['event']] ?? label(h['event']), h['event'] == 'status' ? status(h['from_status']) : '–', h['event'] == 'status' ? status(h['to_status']) : '–', h['note'], h['full_name'] ?? 'System'],
          ],
          empty('No history found', 'Change the filters.', 'clock-history'),
        ),
      ],
    );

SitePage feedbackPage(Site p) {
  final old = p.f['state'] == 'withdrawn';
  final scale = toNumber(p.setting('ticket_feedback_scale')).toInt().clamp(5, 10);
  return SitePage(
    'Ticket feedback',
    back: const [('/tickets', 'Tickets')],
    intro: 'What requesters said after their ticket was resolved. Each ticket has one valid feedback.',
    content: [
      listPanel(
        p,
        FilterBar(p, {'technician_id': Filter('All technicians', p.d['technicians']), 'rating': Filter('Any rating', {for (var i = 1; i <= scale; i++) '$i': '$i'}), 'branch_id': Filter('All branches', p.d['branches']), 'state': const Filter('Valid feedback', {'withdrawn': 'Withdrawn feedback'})}, dates: true, placeholder: 'Ticket, person, comment'),
        ['Ticket', const H('Rating', sort: 'rating'), 'Comment', 'Requester', 'Technician', const H('Submitted', sort: 'date'), if (old) 'Withdrawn' else ''],
        (rows) => [
          for (final x in rows)
            [
              Strong('tickets/${x.text('ticket_id')}', x['subject'], x['ticket_no']), boldText(x.text('rating'), ' of ${x.text('scale')}'), x['comment'], x['requester_name'], x['technician_name'], dateTime(x['created_at']),
              if (!blank(x['withdrawn_at']))
                sub(x['withdraw_reason'], '${x['withdrawer_name'] ?? 'System'}, ${dateTime(x['withdrawn_at'])}')
              else if (x.flag('withdrawable'))
                formButton('Withdraw', 'Withdraw feedback', (close) => SiteForm('POST /ticket-feedback/${x.text('id')}/withdraw', const [SiteField(FieldType.text, 'reason', 'Reason', null, required: true, maxLength: 255)], const [Submit('Withdraw feedback', look: ButtonLook.danger)], onDone: close), look: ButtonLook.danger)
              else
                const Text(''),
            ],
        ],
        empty('No feedback found', 'Requesters can rate a ticket when it is resolved.', 'chat-square-heart'),
      ),
    ],
  );
}

SitePage policiesPage(Site p) {
  final view = p.d.text('view');
  final rules = p.d.object('rules');
  final always = p.values('noteAlways');
  return SitePage(
    'SLA and workflow',
    intro: view.isEmpty ? 'Response and resolution targets, working hours and general ticket rules.' : 'Which status can follow which, and who may change it. A step that is switched off is kept in the list.',
    content: [
      ViewTabs(view, const {'': 'Targets and rules', 'workflow': 'Status workflow'}),
      if (view.isEmpty) ...[
        formPanel('PUT /ticket-policies/targets', title: 'Targets by priority', [
          note('In hours. Leave a field empty when AAIB has no rule: the ticket then only shows its age and is never marked as late. Changes apply to new tickets and to tickets whose priority changes or that are reopened.'),
          for (final e in p.d.object('policies').entries)
            if (e.value case final Map<dynamic, dynamic> x) ...[
              info(Align(alignment: Alignment.centerLeft, child: status(e.key))),
              SiteField(FieldType.text, 'description_${e.key}', 'Meaning', x['description'], required: true, maxLength: 255),
              SiteField(FieldType.number, 'response_${e.key}', 'First response', x['response_hours'], decimals: true, min: 0.1, max: 8760, placeholder: 'No target'),
              SiteField(FieldType.number, 'resolution_${e.key}', 'Resolution', x['resolution_hours'], decimals: true, min: 0.1, max: 8760, placeholder: 'No target'),
            ],
        ], 'Save targets', cancel: false),
        formPanel('PUT /ticket-policies/rules', title: 'Working time and rules', [
          SiteField(FieldType.select, 'sla_calendar', 'Time that counts', rules['sla_calendar'], required: true, empty: '', options: const {'always': 'Every hour, day and night', 'working': 'Only working hours'}),
          SiteField(FieldType.checks, 'sla_days[]', 'Working days', rules.text('sla_days').split(','), options: const {'1': 'Monday', '2': 'Tuesday', '3': 'Wednesday', '4': 'Thursday', '5': 'Friday', '6': 'Saturday', '7': 'Sunday'}, when: 'sla_calendar=working'),
          SiteField(FieldType.time, 'sla_start', 'Start of work', rules['sla_start'], when: 'sla_calendar=working'),
          SiteField(FieldType.time, 'sla_end', 'End of work', rules['sla_end'], when: 'sla_calendar=working'),
          SiteField(FieldType.textarea, 'sla_holidays', 'Holidays', rules['sla_holidays'], placeholder: '2027-01-14', hint: 'One date on each line, written as year-month-day.', when: 'sla_calendar=working'),
          SiteField(FieldType.number, 'ticket_reminder_hours', 'Remind before the due date (hours)', rules['ticket_reminder_hours'], required: true, min: 1, max: 720),
          SiteField(FieldType.number, 'ticket_reopen_days', 'Requesters may reopen for (days)', rules['ticket_reopen_days'], required: true, min: 0, max: 365, hint: '0 means without limit.'),
          SiteField(FieldType.select, 'ticket_feedback_scale', 'Rating scale', rules['ticket_feedback_scale'], required: true, empty: '', options: const {'3': '1 to 3', '5': '1 to 5', '10': '1 to 10'}),
        ], 'Save rules', cancel: false),
      ] else ...[
        formPanel('PUT /ticket-policies/workflow', [
          for (final s in p.d.list('steps')) ...[
            info(inline([status(s['from_status']), bi_('arrow-right', size: 13, color: Palette.ink2), status(s['to_status'])])),
            for (final (c, text) in const [('by_manager', 'Ticket manager'), ('by_technician', 'Technician'), ('by_requester', 'Requester'), ('note_required', 'Reason required'), ('is_active', 'In use')])
              SiteField(FieldType.checkbox, 'step[${s.text('id')}][$c]', text, s.flag(c), disabled: c == 'note_required' && always.contains(s['to_status'])),
          ],
          note('“Assigned” is always set by assigning a technician. A text is always needed to resolve, reject or reopen. A ticket manager is anyone who may assign tickets.'),
        ], 'Save workflow', confirm: 'Save the workflow? It applies to all tickets at once.', cancel: false),
        panel('Add a step', [
          SiteForm('POST /ticket-policies/steps', [
            SiteField(FieldType.select, 'from_status', 'From', null, required: true, options: p.labels('ticketStatuses')),
            SiteField(FieldType.select, 'to_status', 'To', null, required: true, options: {...p.labels('ticketStatuses')}..removeWhere((k, _) => k == 'submitted' || k == 'assigned')),
            const SiteField(FieldType.select, 'who', 'Allowed for', null, required: true, options: {'by_manager': 'Ticket manager', 'by_technician': 'Technician', 'by_requester': 'Requester'}),
          ], const [Submit('Add step', look: ButtonLook.plain)], foot: true),
        ]),
      ],
    ],
  );
}

SitePage ticketFormPage(Site p) {
  final d = p.d;
  final t = d['t'] == null ? null : d.object('t');
  final me = p.session.user;
  final own = d.flag('ownPriority');
  return SitePage(t == null ? 'New ticket' : 'Edit ${t.text('ticket_no')}', back: const [('/tickets', 'Tickets')], content: [
    formPanel(t == null ? 'POST /tickets' : 'PUT /tickets/${t.text('id')}', [
      SiteField(FieldType.text, 'subject', 'Subject', t?['subject'], required: true, maxLength: 200, placeholder: 'Short summary of the problem'),
      SiteField(FieldType.select, 'category_id', 'Category', t?['category_id'], required: true, options: d['categories']),
      if (own) SiteField(FieldType.select, 'priority', 'Priority', t?['priority'] ?? 'medium', required: true, empty: '', options: p.labels('ticketPriorities')),
      SiteField(FieldType.select, 'asset_id', 'Related equipment', t == null ? d['asset'] : t['asset_id'], options: d['assets'], empty: 'None', hint: p.can('assets.view') ? 'Assets of the branches you may see.' : 'Equipment that was issued to you.'),
      SiteField(FieldType.textarea, 'description', 'Problem description', t?['description'], required: true, rows: 6, maxLength: 5000, placeholder: 'What happened, since when, and what did you try?'),
      if (t == null) files(text: 'Attachments', hint: 'Optional. Pictures up to 5 MB; documents up to 10 MB.'),
    ], t == null ? 'Submit ticket' : 'Save ticket'),
    panel('Requester', [
      body(facts(t == null
          ? {'Name': me['full_name'], 'Employee ID': me['employee_no'], 'Branch': me['branch_name'], 'Department': me['department_name'], 'Reference number': 'Given when you submit'}
          : {'Name': t['requester_name'], 'Employee ID': t['requester_no'], 'Branch': t['branch_name'], 'Department': t['department_name'], 'Status': label(t['status'])})),
    ]),
    if (own)
      panel('Which priority?', [
        body(Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [for (final e in d.object('policies').entries) if (e.value case final Map<dynamic, dynamic> x) Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 3, children: [status(e.key), Text('${x['description'] ?? ''}')])])),
      ]),
  ]);
}

Widget _comment(Json c, List<Json> files) {
  final internal = c.flag('is_internal');
  return Container(
    color: internal ? const Color(0xFFFFFAF0) : null,
    padding: EdgeInsets.fromLTRB(blank(c['parent_id']) ? 18 : 46, 14, 18, 14),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
      Avatar({'full_name': c['full_name']}),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4, children: [
          Wrap(spacing: 9, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text(c.text('full_name'), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: .87 * rem)),
            for (final s in [c.text('role_name'), dateTime(c['created_at'])]) Text(s, style: const TextStyle(fontSize: .82 * rem, color: Palette.ink2)),
            if (internal) const StatusBadge('', text: 'Internal note', tone: 'warn'),
          ]),
          prose(c['body']),
          if (files.isNotEmpty) FileList('ticket', files),
        ]),
      ),
    ]),
  );
}

SitePage ticketPage(Site p) {
  final d = p.d;
  final t = d.object('t');
  final id = t.text('id');
  final allow = d.object('allow');
  final next = d.strings('next');
  final open = p.isOne('ticketOpen', t['status']);
  final waiting = p.names('ticketWaiting');
  final comments = d.list('comments');
  final filesOf = <String, List<Json>>{};
  for (final f in d.list('attachments')) {
    (filesOf[blank(f['comment_id']) ? '0' : f.text('comment_id')] ??= []).add(f);
  }
  final repliesTo = <String, List<Json>>{};
  for (final c in comments) {
    (repliesTo[blank(c['parent_id']) ? '0' : c.text('parent_id')] ??= []).add(c);
  }
  final canComment = allow.flag('comment');
  final internal = d.flag('internal');
  final canAssign = d.flag('canAssign');
  final technicians = d.list('technicians');
  final assigned = !blank(t['technician_id']);
  final history = d.list('history');
  final asset = !blank(t['asset_id']);
  final free = asset && open && !d.flag('busy');
  final sla = d.object('sla');
  Object target(Object? due, Object? state) => blank(due) ? muted('No target set') : inline([dateTime(due), if (!blank(state)) status(state)]);
  final activity = [
    for (final h in history) (h.text('created_at'), h['full_name'] ?? 'System', h['event'] == 'status' ? label(h['to_status']) : '', h.text('note')),
    for (final c in comments) (c.text('created_at'), c['full_name'], c.flag('is_internal') ? 'Internal note' : 'Comment', cut(c['body'], 120)),
    for (final f in filesOf['0'] ?? const <Json>[]) (f.text('created_at'), f['full_name'] ?? 'System', 'File', f.text('original_name')),
  ]..sort((a, b) => b.$1.compareTo(a.$1));
  final due = '${t['due_at'] ?? ''}'.replaceFirst(' ', 'T');
  final dueValue = due.length >= 16 ? due.substring(0, 16) : '';
  final scale = toNumber(p.setting('ticket_feedback_scale')).toInt();
  final jobs = d.list('maintenance');
  final requests = d.list('requests');
  final buttons = [for (final s in next) if (s != 'pending') s];
  return SitePage(
    t.text('subject'),
    back: const [('/tickets', 'Tickets')],
    intro: inline([
      t['ticket_no'], status(t['status']), status(t['priority']),
      if (open && !blank(t['due_at']) && t.text('due_at').compareTo(nowText()) < 0) status('overdue'),
      if (!blank(t['waiting_for'])) 'Waiting for: ${(waiting[t['waiting_for']] ?? '').toLowerCase()}',
    ]),
    actions: [
      if (allow.flag('accept')) Post('POST /tickets/$id/accept', 'Accept assignment', look: ButtonLook.primary, icon: 'check2'),
      if (allow.flag('edit')) go('tickets/$id/edit', 'Edit', icon: 'pencil'),
      if (free && ((allow.flag('isAssignee') && p.can('maintenance.work')) || (allow.flag('isManager') && p.can('maintenance.manage')))) go('maintenance/create?ticket=$id', 'Open maintenance', icon: 'tools') else if (free && p.can('maintenance.request')) go('maintenance/requests/create?ticket=$id', 'Request maintenance', icon: 'tools'),
    ],
    content: [
      panel('Problem', [body(prose(t['description']))]),
      if (next.isNotEmpty)
        panel('Next step', [
          if (buttons.isNotEmpty)
            SiteForm('POST /tickets/$id/status', [
              SiteField(FieldType.textarea, 'note', next.contains('resolved') ? 'Solution or reason' : 'Note or reason', null, hint: 'Required to resolve, reject or reopen.'),
            ], [
              for (final s in buttons)
                Submit(
                  switch (s) { 'under_review' => 'Start review', 'in_progress' => t['status'] == 'assigned' ? 'Start work' : 'Resume work', 'resolved' => 'Mark resolved', 'closed' => 'Close ticket', 'rejected' => 'Reject', 'reopened' => 'Reopen', _ => label(s) },
                  look: s == 'rejected' ? ButtonLook.danger : const ['resolved', 'closed', 'in_progress'].contains(s) ? ButtonLook.primary : ButtonLook.plain,
                  name: 'status', value: s,
                  confirm: const {'closed': 'Close this ticket? Nobody can comment on it afterwards, unless it is reopened.', 'rejected': 'Reject this ticket? The requester receives your reason.'}[s],
                ),
            ]),
          if (next.contains('pending'))
            foldForm('Put on hold', SiteForm('POST /tickets/$id/status', [
              SiteField(FieldType.select, 'waiting_for', 'Waiting for', null, required: true, options: waiting),
              const SiteField(FieldType.textarea, 'note', 'Reason or question', null, required: true, rows: 2),
            ], const [Submit('Put on hold', look: ButtonLook.plain)], hidden: const {'status': 'pending'})),
        ]),
      if (canAssign && technicians.isNotEmpty)
        panel('${assigned ? 'Reassign' : 'Assign'} technician', more: const ('ticket-workload', 'Workload'), [
          SiteForm('POST /tickets/$id/assign', [
            SiteField(FieldType.select, 'technician_id', 'Technician', null, required: true, options: {for (final w in technicians) w.text('id'): '${w.text('full_name')} (${w.text('employee_no')}), ${w.text('open')} open${w.text('id') == t.text('technician_id') ? ', current' : ''}'}),
            SiteField(FieldType.dateTime, 'due_at', 'Due date', dueValue, hint: dueValue.isEmpty ? 'Optional.' : 'Keep or change it.'),
            const SiteField(FieldType.textarea, 'note', 'Instructions', null, rows: 2, maxLength: 500, hint: 'Not shown to the requester.'),
          ], [Submit(assigned ? 'Reassign' : 'Assign', look: ButtonLook.plain)]),
        ])
      else if (canAssign)
        alert('warn', 'There is no active technician to assign.'),
      if (canAssign)
        panel('Priority and due date', [
          SiteForm('POST /tickets/$id/plan', [
            SiteField(FieldType.select, 'priority', 'Priority', t['priority'], required: true, empty: '', options: p.labels('ticketPriorities')),
            SiteField(FieldType.dateTime, 'due_at', 'Due date', dueValue),
            const SiteField(FieldType.text, 'reason', 'Reason', null, required: true, maxLength: 400),
          ], const [Submit('Save', look: ButtonLook.plain)]),
        ]),
      if (allow.flag('giveFeedback'))
        panel('How was the support?', [
          SiteForm('POST /tickets/$id/feedback', [
            SiteField(FieldType.radio, 'rating', 'Rating (1 poor, $scale excellent)', null, required: true, options: {for (var i = 1; i <= scale; i++) '$i': '$i'}),
            const SiteField(FieldType.textarea, 'feedback', 'Comment', null, rows: 2, maxLength: 500),
          ], const [Submit('Send feedback', look: ButtonLook.plain)]),
        ]),
      if (!blank(t['resolution'])) panel(blank(t['resolved_at']) ? 'Earlier resolution, before the ticket was reopened' : 'Resolution', trailing: blank(t['resolved_at']) ? null : Text(dateTime(t['resolved_at']), style: const TextStyle(fontSize: .79 * rem, color: Palette.ink2)), [body(prose(t['resolution']))]),
      panel('Attachments', [
        body(filesOf['0'] == null ? muted('No files on the ticket itself. Files of comments are shown with the comment.') : FileList('ticket', filesOf['0']!)),
        if (canComment) foldForm('Add files', SiteForm('POST /tickets/$id/files', [files(text: 'Files to add', required: true)], const [Submit('Add files', look: ButtonLook.plain)])),
      ]),
      panel('Comments', [
        if (comments.isEmpty) body(muted('No comments yet.')),
        for (final c in repliesTo['0'] ?? const <Json>[]) ...[
          _comment(c, filesOf[c.text('id')] ?? const []),
          for (final r in repliesTo[c.text('id')] ?? const <Json>[]) _comment(r, filesOf[r.text('id')] ?? const []),
          if (canComment)
            Padding(
              padding: const EdgeInsets.only(left: 46),
              child: foldForm('Reply', line: false, SiteForm('POST /tickets/$id/comments', [
                SiteField(FieldType.textarea, 'body', 'Reply to ${c.text('full_name')}', null, required: true, rows: 2, maxLength: 5000, hint: c.flag('is_internal') ? 'This reply is internal, too.' : null),
                if (internal && !c.flag('is_internal')) const SiteField(FieldType.checkbox, 'is_internal', 'Internal note, hidden from the requester', false),
              ], const [Submit('Send reply', look: ButtonLook.plain)], hidden: {'parent_id': c['id']})),
            ),
          const Divider(),
        ],
        if (canComment)
          SiteForm('POST /tickets/$id/comments', [
            const SiteField(FieldType.textarea, 'body', 'Add a comment', null, required: true, maxLength: 5000),
            files(text: 'Attachments'),
            if (internal) const SiteField(FieldType.checkbox, 'is_internal', 'Internal note', false, hint: 'Hidden from the requester.'),
          ], const [Submit('Add comment')]),
      ]),
      panel('Details', [
        body(facts({
          'Ticket ID': id, 'Category': t['category_name'], 'Requester': '${t.text('requester_name')} (${t.text('requester_no')})', 'Contact': t.textOrNull('requester_phone') ?? t['requester_email'], 'Branch': t['branch_name'], 'Department': t['department_name'], 'Technician': t['technician_name'], 'Created': dateTime(t['created_at']), 'Updated': dateTime(t['updated_at']), 'Due': dateTime(t['due_at']), 'Closed': dateTime(t['closed_at']),
          if (!blank(t['rating'])) 'Feedback': '${t.text('rating')} of ${t.text('scale')}${blank(t['feedback']) ? '' : ': ${t.text('feedback')}'}',
        })),
      ]),
      panel('Response and resolution', [
        body(facts({
          'First response target': target(t['response_due_at'], sla['response']), 'First response': blank(t['first_response_at']) ? 'Not yet' : dateTime(t['first_response_at']), 'Resolution target': t['status'] == 'rejected' ? null : target(t['resolution_due_at'], sla['resolution']),
          open ? 'Age' : 'Time to finish': age(t['created_at'], open ? null : t['resolved_at'] ?? t['updated_at']),
        })),
      ]),
      if (asset)
        panel('Equipment', [
          body(facts({'Asset': link(p.can('assets.view') ? 'assets/${t.text('asset_id')}' : null, '${t.text('asset_code')} – ${t.text('asset_name')}'), 'Model': t['asset_model'], 'Serial number': t['asset_serial'], 'Status': status(t['asset_status']), 'Condition': label(t['asset_condition']), 'Warranty until': date(t['warranty_expiry'])})),
        ]),
      if (jobs.isNotEmpty || requests.any((q) => blank(q['maintenance_id'])))
        panel('Maintenance', [
          SiteTable(const ['Number', 'Type', 'Technician', 'Planned', 'Completed', 'Status'], [
            for (final q in requests) if (blank(q['maintenance_id'])) [link(q.flag('readable') ? 'maintenance/requests/${q.text('id')}' : null, q['request_no']), label(q['maintenance_type']), '–', date(q['requested_date']), '–', status(q['status'])],
            for (final m in jobs) [link(m.flag('readable') ? 'maintenance/${m.text('id')}' : null, m['maintenance_no']), label(m['maintenance_type']), m['technician_name'], date(m['scheduled_date']), sub(date(m['completed_at']), blank(m['completed_at']) || blank(m['result']) ? null : label(m['result'])), status(m['status'])],
          ]),
        ]),
      if (d.list('earlier').isNotEmpty) panel('Other tickets about this equipment', [ticketRows(p, d.list('earlier'))]),
      if (d.list('assignments').isNotEmpty)
        panel('Assignment history', [
          SiteTable(const ['No.', 'Technician', 'Assigned', 'Due', 'Accepted', 'Ended', 'Status'], [
            for (final x in d.list('assignments')) [x['id'], sub(x['technician_name'], blank(x['note']) ? null : 'Instructions: ${x.text('note')}', bold: true), sub(dateTime(x['assigned_at']), 'by ${x.text('assigner_name')}'), dateTime(x['due_at']), dateTime(x['accepted_at']), dateTime(x['ended_at']), status(x['status'])],
          ]),
        ]),
      panel('Status history', [
        SiteTable(const ['Date and time', 'Previous', 'New', 'Reason or note', 'By'], [for (final h in history) if (h['event'] == 'status') [dateTime(h['created_at']), status(h['from_status']), status(h['to_status']), h['note'], h['full_name'] ?? 'System']]),
      ]),
      panel('Activity', [body(timeline([for (final (at, who, what, text) in activity) (what.isEmpty ? text : boldText(what, text.isEmpty ? '' : ': $text'), '$who, ${dateTime(at)}')]))]),
    ],
  );
}

