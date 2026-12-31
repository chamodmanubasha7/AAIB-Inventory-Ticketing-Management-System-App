import 'package:material_ui/material_ui.dart';

import '../chart.dart';
import '../filters.dart';
import '../form.dart';
import '../ui.dart';
import 'maintenance.dart' show maintenanceRows;
import 'notifications.dart' show notificationItems;
import 'tickets.dart' show ticketRows;

/// Short list on a dashboard: (address, title, line below, mark at the end)
Widget feed(String heading, String? more, Iterable<(String?, Object, String, Object?)> rows, String none, [String icon = 'inbox']) => panel(heading, more: more == null || rows.isEmpty ? null : (more, 'Show all'), [
      if (rows.isEmpty) empty(none, '', icon) else SiteTable(['', num_('')], [for (final (path, title, below, end) in rows) [Strong(path, title, below), end is String ? Text(end, textAlign: TextAlign.right) : end]]),
    ]);

Widget? _feedOf(Site p, String key, String heading, String? more, (String?, Object, String, Object?) Function(Json) row, String none, [String icon = 'inbox']) =>
    p.d[key] == null ? null : feed(heading, more, p.d.list(key).map(row), none, icon);

Widget _requests(List<Json> rows, String heading) => panel(heading, more: ('requests', 'Show all'), [
      if (rows.isEmpty)
        empty('No requests', '', 'hand-index-thumb')
      else
        SiteTable(const ['', '', ''], [
          for (final r in rows)
            [Strong('requests/${r.text('id')}', '${r['stock_item_id'] != null ? '${number(r['quantity'])} × ' : ''}${r.textOrNull('asset_name') ?? 'Any ${r.text('category_name')}'}', '${r.text('request_no')}, ${r.text('user_name')}'), 'From ${date(r['needed_from'])}', status(r['status'])],
        ]),
    ]);

(String, String, String, Object?) _asset(Json a, Object? end) => ('assets/${a.text('id')}', a.text('name'), a.text('asset_code'), end);

String _hours(Object? v) => v == null ? '–' : '$v';
String _tone(Object? n, String bad, [String good = 'good']) => toNumber(n) > 0 ? bad : good;

SitePage dashboardPage(Site p) {
  final d = p.d;
  final f = p.f;
  final branch = f.text('branch_id');
  final oversight = d.flag('oversight');
  String at(String path) => branch.isEmpty ? path : '$path${path.contains('?') ? '&' : '?'}branch_id=$branch';
  final tech = d['tech'] == null ? null : d.object('tech');
  final org = d['org'] == null ? null : d.object('org');
  final assets = d['assets'] == null ? null : d.object('assets');
  final stock = d['stock'] == null ? null : d.object('stock');
  final tickets = d['tickets'] == null ? null : d.object('tickets');
  final jobs = d['maintenance'] == null ? null : d.object('maintenance');
  final mine = d['mine'] == null ? null : d.object('mine');
  final requests = d['pendingRequests'];
  StatCard s(String text, Object? value, String icon, [String? path, String tone = '']) => StatCard(text, value, icon, path: path, tone: tone);
  return SitePage(
    'Dashboard',
    intro: 'Welcome, ${p.session.name}.${oversight ? ' Figures cover ${f.text('scope_name')}.' : ''}',
    actions: [
      if (p.can('requests.create')) go('requests/create', 'Request equipment', icon: 'hand-index-thumb'),
      if (p.can('tickets.create')) go('tickets/create', 'New ticket', icon: 'plus-lg', look: ButtonLook.primary),
    ],
    content: [
      if (oversight) ...[dashboardTabs(p), dashboardFilters(p)],
      if (tech != null) ...[
        statsTitle('My work'),
        stats([
          s('Assigned tickets', tech['assigned'], 'ticket-detailed', 'tickets?view=assigned&status=open'),
          s('Critical tickets', tech['critical'], 'exclamation-octagon', 'tickets?view=assigned&priority=critical&status=open', _tone(tech['critical'], 'bad')),
          s('Tickets in progress', tech['in_progress'], 'play-circle', 'tickets?view=assigned&status=in_progress'),
          s('Maintenance in progress', tech['m_progress'], 'tools', 'maintenance?view=mine&status=in_progress'),
          s('Pending maintenance', tech['m_pending'], 'pause-circle', 'maintenance?view=mine&status=open', 'warn'),
          s('Upcoming maintenance', tech['m_upcoming'], 'calendar-event', 'maintenance?view=mine&status=scheduled'),
          s('Overdue maintenance', tech['m_overdue'], 'alarm', 'maintenance?view=overdue', _tone(tech['m_overdue'], 'bad')),
        ]),
        statsTitle('My results'),
        stats([
          s('Tickets resolved, last 30 days', tech['resolved'], 'check2-circle', 'tickets?view=assigned', 'good'),
          s('Average hours to resolve, last 30 days', _hours(tech['hours']), 'stopwatch'),
          s('Completed maintenance', tech['m_completed'], 'check2-all', 'maintenance/history', 'good'),
        ]),
        panel('Tickets assigned to me', more: ('tickets?view=assigned', 'Show all'), [
          if (d.list('techTickets').isEmpty) empty('No tickets', '', 'ticket-detailed') else SiteTable(const ['', '', ''], [for (final t in d.list('techTickets')) [Strong('tickets/${t.text('id')}', t.text('subject'), '${t.text('ticket_no')}, ${date(t['created_at'])}'), status(t['priority']), status(t['status'])]]),
        ]),
        panel('My maintenance jobs', more: ('maintenance', 'Show all'), [
          if (d.list('techJobs').isEmpty)
            empty('No open maintenance', '', 'tools')
          else
            SiteTable(const ['', '', ''], [for (final m in d.list('techJobs')) [Strong('maintenance/${m.text('id')}', m.text('asset_name'), '${m.text('maintenance_no')}, ${label(m['maintenance_type'])}'), blank(m['scheduled_date']) ? 'Not planned' : date(m['scheduled_date']), status(m['status'])]]),
        ]),
      ],
      if (org != null) ...[
        statsTitle('Organisation'),
        stats([
          s('Registered employees', org['users'], 'people', at('users')),
          s('Active employees', org['active'], 'person-check', at('users?status=active')),
          s('Branches', org['branches'], 'building', p.can('branches.manage') ? 'branches' : null),
          s('Departments', org['departments'], 'diagram-3', p.can('departments.manage') ? 'departments' : null),
        ]),
      ],
      if (assets != null) ...[
        statsTitle('Assets'),
        stats([
          s('Total assets', assets['total'], 'pc-display', at('assets')),
          s('Available', assets['available'], 'check2-circle', at('assets?status=available'), 'good'),
          s('Allocated', assets['allocated'], 'person-badge', at('assets?status=allocated')),
          s('Under maintenance', assets['under_maintenance'], 'tools', at('assets?status=under_maintenance'), 'warn'),
          s('Damaged', assets['damaged'], 'exclamation-triangle', at('assets?status=damaged'), _tone(assets['damaged'], 'bad', '')),
        ]),
      ],
      if (stock != null || requests != null) ...[
        statsTitle('Stock and requests'),
        stats([
          if (stock != null) ...[
            s('Stock items', stock['items'], 'box-seam', at('stock')),
            s('Low stock', stock['low'], 'graph-down-arrow', at('stock/low'), _tone(stock['low'], 'bad')),
            s('Units issued this month', stock['issued'], 'box-arrow-up', at('stock/transactions?type=issue')),
            if (stock.integer('waiting') > 0 || p.can('stock.approve')) s('Stock awaiting approval', stock['waiting'], 'hourglass-split', at('stock/transactions?status=pending'), 'warn'),
          ],
          if (requests != null) ...[
            s('Pending equipment requests', requests, 'hand-index-thumb', at('requests?status=open'), 'warn'),
            s('Returns to inspect', d['pendingReturns'], 'arrow-return-left', at('returns?status=open'), 'warn'),
          ],
        ]),
      ],
      if (tickets != null) ...[
        statsTitle('Support'),
        stats([
          s('Open tickets', p.values('ticketOpen').fold<int>(0, (n, k) => n + tickets.integer(k)), 'ticket-detailed', at('tickets?status=open')),
          s('Critical and open', tickets['critical'], 'exclamation-octagon', at('tickets?priority=critical&status=open'), _tone(tickets['critical'], 'bad')),
          s('Unassigned', tickets['unassigned'], 'person-x', at('tickets?view=unassigned'), _tone(tickets['unassigned'], 'warn')),
          s('Overdue', tickets['overdue'], 'alarm', at('tickets?view=overdue'), _tone(tickets['overdue'], 'bad')),
          s('Resolved', tickets['resolved'], 'check2-circle', at('tickets?status=resolved'), 'good'),
          s('Closed', tickets['closed'], 'lock', at('tickets?status=closed')),
          s('Average hours to resolve', _hours(d['hours']), 'stopwatch', p.can('reports.tickets') ? 'reports/resolution-time' : null),
        ]),
      ],
      if (jobs != null) ...[
        statsTitle('Maintenance'),
        stats([
          s('New requests', jobs['new_requests'], 'inbox', 'maintenance/requests?status=submitted', _tone(jobs['new_requests'], 'warn', '')),
          s('Upcoming', jobs['upcoming'], 'calendar-event', at('maintenance?view=upcoming')),
          s('Overdue', jobs['overdue'], 'alarm', at('maintenance?view=overdue'), _tone(jobs['overdue'], 'bad')),
          s('In progress', jobs['in_progress'], 'play-circle', at('maintenance?status=in_progress')),
          s('Completed', jobs['completed'], 'check2-circle', at('maintenance?status=completed'), 'good'),
          if (d['cost'] != null) s('Cost in the chosen period', p.money(d['cost']), 'cash-stack', at('maintenance/expenses?from=${f.text('from')}&to=${f.text('to')}'), 'wide'),
        ]),
      ],
      if (mine != null) ...[
        statsTitle('My overview'),
        stats([
          s('Allocated to me', mine['allocated'], 'pc-display', 'allocations?status=active'),
          s('Open requests', mine['requests'], 'hand-index-thumb', 'requests'),
          s('Open tickets', mine['tickets'], 'ticket-detailed', 'tickets?view=mine&status=open'),
          s('Resolved, to confirm', mine['resolved'], 'chat-square-heart', 'tickets?view=mine&status=resolved', 'good'),
          s('Unread notifications', _sum(d['unread']), 'bell', 'notifications?view=unread'),
        ]),
        _feedOf(p, 'myAssets', 'My equipment', 'allocations', (a) => ('allocations/${a.text('id')}', a.text('asset_name'), a.text('asset_code'), 'Since ${date(a['issued_at'])}'), 'No equipment allocated to you', 'pc-display'),
        _feedOf(p, 'myTickets', 'My tickets', 'tickets?view=mine', (t) => ('tickets/${t.text('id')}', t.text('subject'), '${t.text('ticket_no')}, ${blank(t['technician_name']) ? 'not assigned yet' : 'with ${t.text('technician_name')}'}', sub(status(t['status']), date(t['updated_at']))), 'No tickets', 'ticket-detailed'),
        _requests(d.list('myRequests'), 'My equipment requests'),
        _feedOf(p, 'myMaintenance', 'My maintenance requests', 'maintenance/requests', (r) => ('maintenance/requests/${r.text('id')}', r.text('asset_name'), r.text('request_no'), status(r['status'])), 'No maintenance requests', 'tools'),
        panel('Recent notifications', more: ('notifications', 'Show all'), [notificationItems(p, d.list('notes'))]),
        panel('My recent activity', [
          if (d.list('myActivity').isEmpty) empty('Nothing yet', '', 'clock-history') else body(timeline([for (final a in d.list('myActivity')) (boldText(label(a['action']), ' ${a.text('description')}'), dateTime(a['created_at']))])),
        ]),
      ],
      if (d.list('charts').isNotEmpty) ...[statsTitle('Trends and distribution'), for (final c in d.list('charts')) chart(c)],
      if (oversight) ...[
        statsTitle('Needs attention'),
        _feedOf(p, 'criticalTickets', 'Critical tickets', at('tickets?priority=critical&status=open'), (t) => ('tickets/${t.text('id')}', t.text('subject'), '${t.text('ticket_no')}, ${t.text('branch_name')}', status(t['status'])), 'No open critical tickets', 'check2-circle'),
        _feedOf(p, 'low', 'Low stock', at('stock/low'), (l) => ('stock/items/${l.text('stock_item_id')}', l.text('name'), l.text('branch_name'), boldText(number(l['quantity']), ' of min. ${number(l['min_quantity'])}')), 'All stock is above its minimum', 'check2-circle'),
        if (d['openRequests'] != null) _requests(d.list('openRequests'), 'Requests waiting for a decision'),
        _feedOf(p, 'attention', d['warranties'] != null ? 'Damaged or lost assets' : 'Damaged assets and warranties', at('assets?status=damaged'), (a) => _asset(a, sub(status(a['status']), d['warranties'] == null && !blank(a['warranty_expiry']) ? 'Warranty ${date(a['warranty_expiry'])}' : null)), 'Nothing needs attention', 'check2-circle'),
        if (d['upcoming'] != null) panel('Maintenance calendar', more: ('maintenance/calendar', 'Open calendar'), [if (d.list('upcoming').isEmpty) empty('No open maintenance', '', 'calendar3') else for (final m in d.list('upcoming')) _agenda(m)]),
        _feedOf(p, 'warranties', 'Warranties ending within 90 days', 'assets?warranty=90', (a) => ('assets/${a.text('id')}', a.text('name'), '${a.text('asset_code')}, ${a.text('branch_name')}', date(a['warranty_expiry'])), 'No warranty ends soon', 'shield-check'),
        ..._recent(p),
      ],
    ],
  );
}

double _sum(Object? v) => switch (v) { final Map<dynamic, dynamic> m => m.values.fold(0, (a, b) => a + toNumber(b)), final List<dynamic> l => l.fold(0, (a, b) => a + toNumber(b)), _ => toNumber(v) };

Widget _agenda(Json m) => Builder(builder: (context) {
      final late = m.flag('is_late');
      final day = DateTime.tryParse(m.text('scheduled_date'));
      final color = late ? Palette.bad : Palette.ink;
      return InkWell(
        onTap: () => openPath(context, 'maintenance/${m.text('id')}'),
        child: Container(
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Palette.line2))),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          child: Row(spacing: 14, children: [
            Container(
              width: 44, padding: const EdgeInsets.symmetric(vertical: 4),
              decoration: BoxDecoration(color: late ? Palette.badSoft : Palette.line2, borderRadius: BorderRadius.circular(8)),
              child: Column(children: [
                Text(day == null ? '–' : '${day.day}', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, height: 1.15, color: color)),
                Text(day == null ? 'Open' : date(m['scheduled_date']).split(' ')[1], style: TextStyle(fontSize: .72 * rem, color: late ? Palette.bad : Palette.ink2)),
              ]),
            ),
            Expanded(child: Strong('maintenance/${m.text('id')}', m.text('asset_name'), '${m.text('maintenance_no')}, ${label(m['maintenance_type'])}')),
            status(late ? 'overdue' : m['status']),
          ]),
        ),
      );
    });

List<Widget?> _recent(Site p) => [
if (p.d['unread'] != null)
        panel('Unread notifications', more: const ('notifications', 'Show all'), [
          if (_sum(p.d['unread']) == 0)
            empty('You are up to date', '', 'bell')
          else
            SiteTable(['', num_('')], [
              for (final e in p.d.object('unread').entries)
                if (toNumber(e.value) > 0) [Strong('notifications?view=unread&category=${e.key}', switch (p.cfg.object('notificationCategories')[e.key]) { final List<dynamic> l => l.first, _ => label(e.key) }), number(e.value)],
            ]),
        ]),
      statsTitle('Recent'),
      if (p.d['recentTickets'] != null)
        panel('Tickets', more: ('tickets', 'Show all'), [
          if (p.d.list('recentTickets').isEmpty) empty('No tickets', '', 'ticket-detailed') else SiteTable(const ['', '', ''], [for (final t in p.d.list('recentTickets')) [Strong('tickets/${t.text('id')}', t.text('subject'), '${t.text('ticket_no')}, ${date(t['created_at'])}'), status(t['priority']), status(t['status'])]]),
        ]),
      _feedOf(p, 'transactions', 'Stock transactions', 'stock/transactions', (t) => ('stock/transactions/${t.text('id')}', t.text('item_name'), '${t.text('transaction_no')}, ${t.text('branch_name')}', inline([status(t['status'] == 'approved' ? t['type'] : t['status']), '${p.isOne('inboundStock', t['type']) ? '+' : '−'}${number(t['quantity'])}'])), 'No transactions yet', 'arrow-left-right'),
      _feedOf(p, 'allocations', 'Allocations', 'allocations', (a) => ('allocations/${a.text('id')}', a.text('asset_name'), '${a.text('user_name')}, ${date(a['issued_at'])}', status(a['status'])), 'No allocations yet', 'person-check'),
      _feedOf(p, 'returns', 'Returns', 'returns', (r) => ('returns/${r.text('id')}', r.text('asset_name'), '${r.text('return_no')}, ${r.text('user_name')}', status(r['status'])), 'No returns yet', 'arrow-return-left'),
      _feedOf(p, 'assetHistory', 'Asset transactions', 'asset-history', (h) => ('assets/${h.text('asset_id')}', h.text('asset_name'), cut(h['description'], 90), date(h['created_at'])), 'No asset transactions yet', 'clock-history'),
      _feedOf(p, 'ticketHistory', 'Ticket history', 'ticket-history', (h) => ('tickets/${h.text('ticket_id')}', '${h.text('ticket_no')} ${h.text('subject')}', p.names('ticketEvents')[h['event']] ?? label(h['event']), date(h['created_at'])), 'No ticket history yet', 'clock-history'),
      _feedOf(p, 'maintenanceHistory', 'Maintenance history', 'maintenance/history', (h) => ('maintenance/${h.text('maintenance_id')}', h.text('maintenance_no'), '${label(h['event'] == 'status' ? h['to_status'] : h['event'])}, ${h['full_name'] ?? 'System'}', date(h['created_at'])), 'No maintenance history yet', 'clock-history'),
      if (p.d['activity'] != null) panel('Activity', more: const ('audit-logs', 'Show all'), [body(timeline([for (final a in p.d.list('activity')) (boldText(label(a['action']), ' ${a.text('description')}'), '${a['full_name'] ?? 'System'}, ${dateTime(a['created_at'])}')]))]),
    ];

SitePage inventoryPage(Site p) {
  final d = p.d;
  final a = d['assets'] == null ? null : d.object('assets');
  final stock = d['stock'] == null ? null : d.object('stock');
  return SitePage(
    'Inventory dashboard',
    intro: 'Figures cover ${p.f.text('scope_name')}. The period applies to movements and allocations.',
    actions: [
      if (p.can('assets.manage')) go('assets/create', 'Add asset', icon: 'plus-lg'),
      if (p.can('stock.manage')) go('stock/in', 'Stock in', icon: 'box-arrow-in-down', look: ButtonLook.primary),
    ],
    content: [
      dashboardTabs(p),
      dashboardFilters(p),
      if (a != null) ...[
        statsTitle('Assets'),
        stats([
          StatCard('Registered', a['registered'], 'pc-display', path: p.can('reports.inventory') ? 'reports/total-inventory' : 'assets'),
          StatCard('Available', a['available'], 'check2-circle', path: 'assets?status=available', tone: 'good'),
          StatCard('Allocated', a['allocated'], 'person-badge', path: 'assets?status=allocated'),
          StatCard('Under maintenance', a['under_maintenance'], 'tools', path: 'assets?status=under_maintenance', tone: 'warn'),
          StatCard('Damaged', a['damaged'], 'exclamation-triangle', path: 'assets?status=damaged', tone: 'bad'),
          StatCard('Disposed', a['disposed'], 'archive', path: 'assets?status=disposed'),
        ]),
      ],
      if (stock != null || d['pendingRequests'] != null) ...[
        statsTitle('Stock and requests'),
        stats([
          if (stock != null) ...[StatCard('Stock items', stock['items'], 'box-seam', path: 'stock'), StatCard('Low-stock items', stock['low'], 'graph-down-arrow', path: 'stock/low', tone: _tone(stock['low'], 'bad'))],
          if (d['pendingRequests'] != null) StatCard('Pending requests', d['pendingRequests'], 'hand-index-thumb', path: 'requests?status=open', tone: 'warn'),
        ]),
      ],
      for (final c in d.list('charts')) chart(c),
      statsTitle('Activity'),
      chart(d.object('movements')),
      chart(d.object('lowChart')),
      if (d['transactions'] != null)
        panel('Recent stock transactions', more: ('stock/transactions', 'Show all'), [
          if (d.list('transactions').isEmpty)
            empty('No transactions in this period', '', 'clock-history')
          else
            SiteTable(['', '', num_('')], [
              for (final t in d.list('transactions'))
                [Strong('stock/transactions/${t.text('id')}', t.text('item_name'), '${t.text('transaction_no')}, ${t.text('branch_name')}, ${date(t['transaction_date'])}'), status(t['status'] == 'approved' ? t['type'] : t['status']), '${p.isOne('inboundStock', t['type']) ? '+' : '−'}${number(t['quantity'])}'],
            ]),
        ]),
      if (d['allocations'] != null)
        panel('Recent allocations', more: ('allocations', 'Show all'), [
          if (d.list('allocations').isEmpty)
            empty('No allocations in this period', '', 'person-check')
          else
            SiteTable(['', '', num_('')], [for (final x in d.list('allocations')) [Strong('allocations/${x.text('id')}', x.text('asset_name'), x.text('asset_code')), sub(x['user_name'], date(x['issued_at'])), status(x['status'])]]),
        ]),
      _feedOf(p, 'warranties', 'Warranties ending within 90 days', 'assets?warranty=90', (x) => ('assets/${x.text('id')}', x.text('name'), '${x.text('asset_code')}, ${x.text('branch_name')}', date(x['warranty_expiry'])), 'No warranty ends soon', 'shield-check'),
      _feedOf(p, 'low', 'Low stock', 'stock/low', (l) => ('stock/items/${l.text('stock_item_id')}', l.text('name'), l.text('branch_name'), boldText(l.text('quantity'), ' of min. ${l.text('min_quantity')} ${l.text('unit')}')), 'All stock is above its minimum', 'check2-circle'),
    ],
  );
}

SitePage analyticsPage(Site p) {
  final f = p.f;
  Object? cell(Object? c) => c is! Map ? c : (c['status'] != null ? status(c['status']) : (blank(c['sub']) ? link(c['path'] as String?, c['text']) : sub(link(c['path'] as String?, c['text']), c['sub'])));
  return SitePage(
    'Analytics',
    intro: 'Figures cover ${f.text('scope_name')}, ${date(f['from'])} to ${date(f['to'])}. They show what happened, not why.',
    content: [
      dashboardTabs(p),
      ViewTabs(f.text('view'), p.d.object('tabs').map((k, v) => MapEntry(k, '$v')), keep: const ['from', 'to', 'branch_id']),
      dashboardFilters(p),
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          for (final (kind, text) in const [('measured', 'counted from the records'), ('calculated', 'worked out from them with a formula'), ('estimate', 'a projection that can turn out differently')]) ...[basis(kind), Text(text, style: const TextStyle(color: Palette.ink2, fontSize: .82 * rem))],
        ]),
      ),
      stats([for (final c in p.d.list('cards')) StatCard(c.text('label'), c['value'], c.text('icon'), path: c.textOrNull('path'), tone: c.text('tone'))]),
      for (final c in p.d.list('charts')) chart(c),
      for (final t in p.d['tables'] as List<dynamic>? ?? const [])
        if (t case [final Object heading, final Object kind, final Object? note, final List<dynamic> heads, final Object? rows, final Object? none])
          panel('$heading', trailing: basis('$kind'), [
            Padding(padding: const EdgeInsets.fromLTRB(18, 10, 18, 10), child: Text('$note', style: const TextStyle(fontSize: .81 * rem, color: Palette.ink2))),
            if (rows is! List || rows.isEmpty) empty('$none', '', 'check2-circle') else SiteTable([for (final h in heads) '$h'], [for (final r in rows) [for (final c in r is Map ? r.values : r as List<dynamic>) cell(c)]]),
          ]),
    ],
  );
}

/// Kept here because the ticket and maintenance dashboards show the same lists
Widget ticketFeed(Site p, String heading, String more, List<Json> rows, String none) => panel(heading, more: rows.isEmpty ? null : (more, 'Show all'), [if (rows.isEmpty) empty(none, '', 'ticket-detailed') else ticketRows(p, rows)]);
Widget jobFeed(String heading, String more, List<Json> rows, String none) => panel(heading, more: rows.isEmpty ? null : (more, 'Show all'), [if (rows.isEmpty) empty(none, '', 'tools') else maintenanceRows(rows)]);
