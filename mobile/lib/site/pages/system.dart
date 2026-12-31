import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../filters.dart';
import '../form.dart';
import '../ui.dart';
import 'shared.dart';

// ---- Employees and roles

SitePage usersPage(Site p) => SitePage(
      'Employees',
      actions: [if (p.can('users.manage')) go('users/create', 'Add employee', icon: 'person-plus', look: ButtonLook.primary)],
      content: [
        listPanel(
          p,
          FilterBar(p, {'branch_id': Filter('All branches', p.d['branches']), 'department_id': Filter('All departments', p.d['departments']), 'role_id': Filter('All roles', p.d['roles']), 'status': const Filter('All states', {'active': 'Active', 'inactive': 'Inactive'})}, placeholder: 'Name, ID, e-mail or phone'),
          const [H('Employee', sort: 'name'), H('ID', sort: 'no'), H('Role', sort: 'role'), H('Branch', sort: 'branch'), 'Department', 'State', H('Last sign-in', sort: 'login')],
          (rows) => [for (final u in rows) [Row(mainAxisSize: MainAxisSize.min, spacing: 8, children: [Avatar(u), Flexible(child: Strong('users/${u.text('id')}', u['full_name'], u['email']))]), u['employee_no'], u['role_name'], u['branch_name'], u['department_name'], status(u['status']), blank(u['last_login_at']) ? 'Never' : dateTime(u['last_login_at'])]],
          empty('No employees found', 'Change the filters.', 'people'),
        ),
      ],
    );

const _passwordRule = 'At least 10 characters with upper-case and lower-case letters and a number.';

SitePage userFormPage(Site p) {
  final u = p.d['user'] == null ? null : p.d.object('user');
  return SitePage(u == null ? 'Add employee' : 'Edit employee', back: const [('/users', 'Employees')], content: [
    formPanel(u == null ? 'POST /users' : 'PUT /users/${u.text('id')}', [
      part('Person'),
      SiteField(FieldType.text, 'full_name', 'Full name', u?['full_name'], required: true),
      SiteField(FieldType.text, 'employee_no', 'Employee ID', u?['employee_no'], required: true),
      SiteField(FieldType.email, 'email', 'E-mail (used to sign in)', u?['email'], required: true),
      SiteField(FieldType.phone, 'phone', 'Phone', u?['phone']),
      part('Position and access'),
      SiteField(FieldType.select, 'branch_id', 'Branch', u?['branch_id'], required: true, options: p.d['branches']),
      SiteField(FieldType.select, 'department_id', 'Department', u?['department_id'], options: p.d['departments'], empty: 'None'),
      SiteField(FieldType.text, 'job_position', 'Job position', u?['job_position']),
      SiteField(FieldType.select, 'role_id', 'Role', u?['role_id'], required: true, options: p.d['roles'], hint: 'The role decides what this person can see and do.'),
      if (u == null) const SiteField(FieldType.password, 'password', 'Temporary password', null, required: true, hint: '$_passwordRule It must be changed at the first sign-in.'),
    ], 'Save'),
  ]);
}

SitePage userPage(Site p) {
  final u = p.d.object('user');
  final id = u.text('id');
  final change = p.d.flag('mayChange');
  final other = u.integer('id') != p.session.userId;
  final allocations = p.d.list('allocations');
  final activity = p.d.list('activity');
  return SitePage(
    u.text('full_name'),
    back: const [('/users', 'Employees')],
    actions: [
      if (change) go('users/edit/$id', 'Edit', icon: 'pencil', look: ButtonLook.primary),
      if (change && other) activeButton('/users/$id/status', u['status'] == 'active', look: u['status'] == 'active' ? ButtonLook.danger : ButtonLook.plain, confirm: 'Deactivate ${u.text('full_name')}? The person is signed out at once.'),
    ],
    content: [
      panel(null, [
        Padding(padding: const EdgeInsets.fromLTRB(18, 18, 18, 0), child: Align(alignment: Alignment.centerLeft, child: Avatar(u, size: 72))),
        body(facts({'Employee ID': u['employee_no'], 'E-mail': u['email'], 'Phone': u['phone'], 'Job position': u['job_position'], 'Branch': u['branch_name'], 'Department': u['department_name'], 'Role': u['role_name'], 'State': status(u['status']), 'Created': dateTime(u['created_at']), 'Last sign-in': blank(u['last_login_at']) ? 'Never' : dateTime(u['last_login_at'])})),
      ]),
      panel('Equipment held', [
        if (allocations.isEmpty)
          empty('No equipment allocated', '', 'pc-display')
        else
          SiteTable(const ['Asset', 'Allocation', 'Issued', 'Expected return'], [for (final a in allocations) [sub(a['asset_name'], a['asset_code'], bold: true), link(p.can('allocations.view') ? 'allocations/${a.text('id')}' : null, a['allocation_no']), date(a['issued_at']), date(a['expected_return'])]]),
      ]),
      if (change && other)
        panel('Reset password', [
          SiteForm('POST /users/$id/password', const [SiteField(FieldType.password, 'new_password', 'Temporary password', null, required: true, hint: _passwordRule)], const [Submit('Set password', look: ButtonLook.plain)], confirm: 'Set a new temporary password? Current sessions of this person end.'),
        ]),
      if (p.d['activity'] != null)
        panel('Activity', more: ('audit-logs?user_id=$id', 'Show all'), [body(activity.isEmpty ? muted('No activity yet.') : timeline([for (final a in activity) (label(a['action']), dateTime(a['created_at']))]))]),
    ],
  );
}

SitePage rolesPage(Site p) => SitePage(
      'Roles and permissions',
      actions: [go('roles/create', 'Add role', icon: 'plus-lg', look: ButtonLook.primary)],
      content: [
        panel(null, [
          SiteTable(['Role', num_('Users'), num_('Permissions'), 'Type', ''], [
            for (final r in p.d.list('roles'))
              [
                sub(r['name'], r['description'], bold: true), r['user_count'], r['permission_count'], '${r.flag('is_system') ? 'Built in' : 'Custom'}${r.flag('is_privileged') ? ', administrator' : ''}',
                inline([go('roles/edit/${r.text('id')}', r['slug'] == 'super_admin' ? 'View' : 'Edit'), if (!r.flag('is_system') && r.integer('user_count') == 0) Post('DELETE /roles/${r.text('id')}', 'Delete', look: ButtonLook.danger, confirm: 'Delete the role “${r.text('name')}”?')]),
              ],
          ]),
        ]),
      ],
    );

SitePage roleFormPage(Site p) {
  final r = p.d['role'] == null ? null : p.d.object('role');
  final locked = r?['slug'] == 'super_admin';
  final granted = p.d.strings('granted').toSet();
  return SitePage(r == null ? 'Add role' : r.text('name'), back: const [('/roles', 'Roles and permissions')], intro: locked ? 'This role always has every permission and cannot be changed.' : null, content: [
    panel(null, [
      SiteForm(r == null ? 'POST /roles' : 'PUT /roles/${r.text('id')}', [
        SiteField(FieldType.text, 'name', 'Name', r?['name'], required: true, disabled: locked),
        SiteField(FieldType.text, 'description', 'Description', r?['description'], disabled: locked),
        SiteField(FieldType.checkbox, 'is_privileged', 'Administrator role', r?['is_privileged'], disabled: locked, hint: 'Only people who may manage administrators can assign it or edit its users.'),
        for (final e in p.d.object('modules').entries)
          SiteField(FieldType.checks, 'permissions[]', e.key, granted.where(choices(e.value).map((x) => x.$1).contains), options: e.value, disabled: locked),
      ], [if (!locked) const Submit('Save role')], cancel: !locked, foot: true),
    ]),
  ]);
}

// ---- Reports, audit log and search

SitePage reportsPage(Site p) => SitePage('Reports', intro: 'Filter any report by date, branch, category or status, then export it to PDF, Excel or CSV.', content: [
      for (final g in p.d.list('groups')) panel(g.text('name'), [tiles([for (final r in g.list('reports')) tile(r.text('title'), [r.text('about')], const [], 'reports/${r.text('key')}')])]),
    ]);

SitePage reportPage(Site p) {
  final d = p.d;
  final r = d.object('report');
  final has = r.object('has');
  final columns = r.list('columns');
  final sums = d.object('sums');
  bool isNumber(Json c) => const ['number', 'money', 'decimal'].contains(c['format']);
  final query = Uri(queryParameters: {for (final e in p.f.entries) if (e.value is String && !blank(e.value)) e.key: '${e.value}'}).query;
  String file(String type) => 'reports/${r.text('key')}/$type${query.isEmpty ? '' : '?$query'}';
  return SitePage(
    r.text('title'),
    back: const [('/reports', 'Reports')],
    intro: r['about'],
    actions: [Download(file('excel'), 'Excel', icon: 'file-earmark-spreadsheet'), Download(file('pdf'), 'PDF', icon: 'file-earmark-pdf'), Download(file('csv'), 'CSV', icon: 'filetype-csv')],
    content: [
      panel(null, [
        FilterBar(p, {
          if (has.flag('branch') || has.flag('branchInQuery')) 'branch_id': Filter('All branches', d['branches']),
          if (has.flag('category')) 'category_id': Filter('All categories', d['categories']),
          if (has.flag('status')) 'status': Filter('Any ${(r.textOrNull('statusLabel') ?? 'status').toLowerCase()}', r['statusNames'] ?? labelsOf(r.strings('statuses'))),
          if (has.flag('priority')) 'priority': Filter('All priorities', p.labels('ticketPriorities')),
          'technician_id': Filter('All technicians', d['technicians']),
          if (has.flag('type')) 'type': Filter('All types', labelsOf(r['types'] == null ? p.values('maintenanceTypes') : r.strings('types'))),
          'asset_id': Filter('All assets', d['assets']),
        }, dates: has.flag('date') || has.flag('periodInQuery'), search: has.flag('search'), more: {
          if (choices(d['departments']).isNotEmpty) 'department_id': Filter('All departments', d['departments']),
          if (choices(d['employees']).isNotEmpty) 'employee_id': Filter('${r.textOrNull('employeeLabel') ?? 'Employee'}: all', d['employees']),
        }),
        if (d.list('rows').isEmpty)
          empty('No data for these filters', '', 'bar-chart')
        else ...[
          SiteTable(
            [for (final c in columns) H(c.text('heading'), sort: c.text('key'), right: isNumber(c))],
            [for (final row in d.list('rows')) [for (final c in columns) const ['status', 'priority'].contains(c['key']) ? status(row[c['key']]) : formatValue(row[c['key']], c.text('format'))]],
            foot: sums.isEmpty ? null : [for (final (i, c) in columns.indexed) sums.containsKey(c['key']) ? formatValue(sums[c['key']], c.text('format')) : i == 0 ? (d.integer('total') > d.list('rows').length ? 'Total of all rows' : 'Total') : ''],
          ),
          PagerBar(d, one: 'row', many: 'rows'),
        ],
      ]),
    ],
  );
}

Json _parse(Object? text) {
  try {
    final v = jsonDecode('$text');
    return v is Map ? v.cast<String, dynamic>() : {};
  } on FormatException {
    return {};
  }
}

Widget _changes(Json r) {
  final old = _parse(r['old_values']);
  final fresh = _parse(r['new_values']);
  if (old.isEmpty && fresh.isEmpty) return const Text('–');
  return Fold('${(fresh.isEmpty ? old : fresh).length} field(s)', Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    for (final k in {...old.keys, ...fresh.keys})
      Text.rich(TextSpan(children: [
        TextSpan(text: '${label(k)}: ', style: const TextStyle(fontWeight: FontWeight.w600)),
        if (!blank(old[k])) TextSpan(text: '${old[k]} ', style: const TextStyle(color: Palette.bad, decoration: TextDecoration.lineThrough)),
        if (!blank(fresh[k])) TextSpan(text: '${fresh[k]}', style: const TextStyle(color: Palette.good)),
      ])),
  ]));
}

SitePage auditPage(Site p) => SitePage('Audit logs', intro: 'Entries cannot be edited or deleted in the application, and they are kept without a time limit.', content: [
      listPanel(
        p,
        FilterBar(p, {'module': Filter('All modules', p.d['modules']), 'action': Filter('All actions', p.d['actions'])}, dates: true, placeholder: 'User, action, details, IP', more: {'user_id': Filter('All users', p.d['users']), 'record_type': Filter('All record types', p.d['types'])}),
        const [H('Time', sort: 'date'), H('User', sort: 'user'), 'Action', 'Record', 'Changes', 'IP address'],
        (rows) => [
          for (final r in rows)
            [
              sub(dateTime(r['created_at']), 'Log ${r.text('id')}'), sub(r['full_name'] ?? 'System', r['employee_no']), sub(label(r['action']), label(r['module']), bold: true),
              sub(blank(r['description']) ? null : r['description'], blank(r['record_id']) ? (blank(r['record_type']) ? null : label(r['record_type'])) : link(r.textOrNull('page'), '${blank(r['record_type']) ? '' : '${label(r['record_type'])} '}ID ${r.text('record_id')}')),
              _changes(r), r['ip_address'],
            ],
        ],
        empty('No entries found', '', 'journal-text'),
      ),
    ]);

SitePage searchPage(Site p) {
  final q = p.f.text('q');
  final groups = p.d.object('groups');
  String address(String path, Map<String, String> query) => '$path?${Uri(queryParameters: query).query}';
  return SitePage('Search', content: [
    panel(null, [
      FilterBar(p, {'type': Filter('Everything', p.d['types'])}, placeholder: 'Number, name or serial number'),
      if (groups.isEmpty) q.length < 2 ? empty('Enter at least two characters', '', 'search') : empty('Nothing found for “$q”', 'Only records you may open are searched.', 'search'),
      for (final e in groups.entries)
        if (groups.object(e.key) case final g) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
            child: Row(children: [
              Expanded(child: Semantics(header: true, child: Text(g.text('heading'), style: const TextStyle(fontWeight: FontWeight.w600)))),
              if (g.flag('more')) if (p.f.text('type').isEmpty) SiteLink(address('search', {'q': q, 'type': e.key}), 'Show more') else if (!blank(g['list'])) SiteLink(address(g.text('list'), {'q': q}), 'Show more'),
            ]),
          ),
          SiteTable(const ['', H('', right: true)], [for (final r in g.list('rows')) [Strong(r.text('url'), r['name'] ?? '–', r['code']), blank(r['status']) ? const Text('') : status(r['status'])]]),
        ],
    ]),
  ]);
}

// ---- Settings and profile

SitePage settingsPage(Site p) {
  final s = p.d.object('s');
  return SitePage('Settings', content: [
    formPanel('PUT /settings', [
      part('Organisation'),
      SiteField(FieldType.text, 'org_name', 'Organisation name', s['org_name'], required: true),
      SiteField(FieldType.text, 'org_short_name', 'Short name', s['org_short_name'], required: true, hint: 'Also the start of new asset IDs.'),
      SiteField(FieldType.text, 'system_name', 'System name', s['system_name'], required: true),
      files(name: 'logo', text: 'Logo', multiple: false, hint: blank(s['logo_file']) ? 'Square picture works best.' : 'A logo is set. Choose a file to replace it.'),
      SiteField(FieldType.text, 'org_address', 'Address', s['org_address']),
      SiteField(FieldType.phone, 'org_phone', 'Phone', s['org_phone']),
      SiteField(FieldType.email, 'org_email', 'E-mail', s['org_email']),
      info(linkLine(const [('branches', 'Manage branches'), ('locations', 'Manage locations'), ('departments', 'Manage departments'), ('ticket-categories', 'Manage ticket categories'), ('ticket-policies', 'Ticket targets and workflow')])),
      part('Stock'),
      SiteField(FieldType.select, 'stock_approval', 'Transactions that need approval', s['stock_approval'], required: true, empty: '', options: const {'none': 'None', 'adjustments': 'Adjustments', 'all': 'All manual transactions'}, hint: 'People who may approve stock post directly.'),
      SiteField(FieldType.number, 'stock_default_minimum', 'Default minimum stock', s['stock_default_minimum'], required: true, min: 0, hint: 'Used when an item is first stocked at a branch.'),
      SiteField(FieldType.checkbox, 'stock_alerts_enabled', 'Send low-stock warnings', s['stock_alerts_enabled']),
      part('Notifications and general'),
      SiteField(FieldType.number, 'maintenance_reminder_days', 'Remind before maintenance (days)', s['maintenance_reminder_days'], required: true, min: 1, max: 90),
      SiteField(FieldType.number, 'warranty_reminder_days', 'Remind before a warranty ends (days)', s['warranty_reminder_days'], required: true, min: 1, max: 365),
      SiteField(FieldType.number, 'items_per_page', 'Rows per page', s['items_per_page'], required: true, min: 5, max: 100),
      info(linkLine(const [('notification-settings', 'E-mail, templates and automatic jobs')])),
    ], 'Save settings', cancel: false),
  ]);
}

SitePage profilePage(Site p) {
  final u = p.d.object('user');
  return SitePage('My profile', actions: [go('profile/password', 'Change password', icon: 'key'), go('profile/devices', 'Signed-in phones', icon: 'shield-lock')], content: [
    panel(null, [
      Padding(padding: const EdgeInsets.fromLTRB(18, 18, 18, 0), child: Align(alignment: Alignment.centerLeft, child: Avatar(u, size: 72))),
      body(facts({'Name': u['full_name'], 'Employee ID': u['employee_no'], 'E-mail': u['email'], 'Role': u['role_name'], 'Branch': u['branch_name'], 'Department': u['department_name'], 'Job position': u['job_position']})),
      body(muted('An administrator can change these details.')),
    ]),
    formPanel('PUT /profile', title: 'Contact and picture', [
      SiteField(FieldType.phone, 'phone', 'Phone', u['phone']),
      files(name: 'profile_image', text: 'Profile picture', multiple: false, hint: 'JPG, PNG or WebP, up to 5 MB.'),
    ], 'Save', cancel: false),
  ]);
}

SitePage passwordPage(Site p) => SitePage('Change password', back: const [('/profile', 'My profile')], content: [
      formPanel('POST /auth/change-password', const [
        SiteField(FieldType.password, 'current', 'Current password', null, required: true),
        SiteField(FieldType.password, 'password', 'New password', null, required: true, hint: '$_passwordRule Your other phones and browsers will be signed out.'),
        SiteField(FieldType.password, 'password_confirm', 'Repeat new password', null, required: true),
      ], 'Change password', cancel: false),
    ]);

/// Only in the application: the phones this person is signed in on
SitePage devicesPage(Site p) => SitePage('Signed-in phones', back: const [('/profile', 'My profile')], intro: 'Sign out a phone that you lost or no longer use.', content: [
      panel(null, [
        SiteTable(const ['Phone', 'Last used', ''], [
          for (final x in p.d.list('rows'))
            [sub(x['device_name'], x['platform'] == 'ios' ? 'iPhone' : 'Android', bold: true), dateTime(x['last_used_at']), x.flag('is_current') ? 'This phone' : Post('DELETE /auth/devices/${x.text('id')}', 'Sign out', look: ButtonLook.danger, confirm: 'Sign out ${x.text('device_name')}?')],
        ]),
      ]),
    ]);
