import 'package:material_ui/material_ui.dart';

import '../filters.dart';
import '../form.dart';
import '../ui.dart';

/// (name, icon) of a kind of notification
(String, String) _category(Site p, Object? key) => switch (p.cfg.object('notificationCategories')['$key']) { [final Object name, final Object icon, ...] => ('$name', '$icon'), _ => ('System', 'megaphone') };

class _Note extends StatelessWidget {
  const _Note(this.p, this.n, {this.actions = const []});
  final Site p;
  final Json n;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final unread = blank(n['read_at']);
    final (name, icon) = _category(p, n['category']);
    return Container(
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Palette.line2))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(
          onTap: () => openPath(context, 'notifications/${n.text('id')}'),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(13, 11, 16, 11),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(width: 7, height: 7, margin: const EdgeInsets.only(top: 7, right: 10), decoration: BoxDecoration(color: unread ? Palette.accent : Colors.transparent, shape: BoxShape.circle)),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(n.text('title'), semanticsLabel: unread ? '${n.text('title')} (unread)' : null, style: TextStyle(fontWeight: unread ? FontWeight.w600 : FontWeight.w500)),
                  Text(n.text('message'), style: const TextStyle(color: Palette.ink2, fontSize: .82 * rem)),
                  const SizedBox(height: 2),
                  Row(children: [bi_(icon, size: 12, color: Palette.ink2), const SizedBox(width: 5), Flexible(child: Text('$name, ${dateTime(n['created_at'])}', style: const TextStyle(color: Palette.ink2, fontSize: .75 * rem)))]),
                ]),
              ),
            ]),
          ),
        ),
        if (actions.isNotEmpty) Padding(padding: const EdgeInsets.only(left: 22, bottom: 4), child: Wrap(children: actions)),
      ]),
    );
  }
}

Widget notificationItems(Site p, List<Json> rows) => rows.isEmpty ? empty('No notifications', '', 'bell') : Column(children: [for (final n in rows) _Note(p, n)]);

SitePage notificationsPage(Site p) {
  final rows = p.d.list('rows');
  final categories = {for (final k in p.cfg.object('notificationCategories').keys) k: _category(p, k).$1};
  return SitePage(
    'Notifications',
    intro: 'Read or archived notifications are removed after ${p.d.text('days')} days. Unread ones stay.',
    actions: [go('notifications/preferences', 'E-mail preferences', icon: 'envelope'), const Post('POST /notifications/read-all', 'Mark all as read', icon: 'check2-all')],
    content: [
      ViewTabs(p.f.text('view'), const {'': 'Inbox', 'unread': 'Unread', 'archived': 'Archive'}),
      panel(null, [
        FilterBar(p, {'category': Filter('All categories', categories)}, dates: true, placeholder: 'Title or text'),
        if (rows.isEmpty)
          empty('No notifications', 'News about your requests, tickets and tasks appears here.', 'bell')
        else ...[
          for (final n in rows)
            _Note(p, n, actions: [
              if (blank(n['read_at'])) Post('PATCH /notifications/${n.text('id')}/read', 'Mark as read', asLink: true) else Post('PATCH /notifications/${n.text('id')}/unread', 'Mark as unread', asLink: true),
              if (blank(n['archived_at'])) Post('PATCH /notifications/${n.text('id')}/archive', 'Archive', asLink: true) else Post('PATCH /notifications/${n.text('id')}/restore', 'Restore', asLink: true),
            ]),
          PagerBar(p.d),
        ],
      ]),
    ],
  );
}

/// Opening a notification marks it as read. When it belongs to a record, that record is shown.
SitePage notificationPage(Site p) {
  final n = p.d.object('n');
  final id = n.text('id');
  return SitePage(
    n.text('title'),
    onOpen: blank(n['read_at']) ? (api) => api.change('PATCH /notifications/$id/read', const []) : null,
    redirect: n.textOrNull('link'),
    back: const [('/notifications', 'Notifications')],
    actions: [blank(n['archived_at']) ? Post('PATCH /notifications/$id/archive', 'Archive', icon: 'archive') : Post('PATCH /notifications/$id/restore', 'Restore')],
    content: [panel(null, [body(prose(n['message'])), body(muted('${_category(p, n['category']).$1}, ${dateTime(n['created_at'])}'), line: true)])],
  );
}

SitePage preferencesPage(Site p) {
  final off = p.d.strings('off');
  return SitePage(
    'E-mail preferences',
    back: const [('/notifications', 'Notifications')],
    intro: 'Everything appears in the application. Choose what you also want to receive at ${p.d.text('address')}.',
    content: [
      if (!p.d.flag('ready')) alert('info', 'This system does not send e-mail at the moment. Your choice is kept for later.'),
      formPanel('PUT /notifications/preferences', [
        for (final (c, hint) in const [
          ('inventory', 'Requests, equipment, returns, transfers, stock and warranties'),
          ('tickets', 'New tickets, assignments, comments and due dates'),
          ('maintenance', 'Requests, jobs, reminders and reports'),
          ('account', 'Your role and account status'),
          ('system', 'Announcements'),
        ])
          SiteField(FieldType.checkbox, 'email_$c', _category(p, c).$1, !off.contains(c), hint: hint),
      ], 'Save', cancel: false),
    ],
  );
}

SitePage announcementsPage(Site p) {
  final sent = p.d.list('sent');
  return SitePage(
    'Announcements',
    intro: 'An announcement appears in the notifications of every chosen employee. It cannot be taken back.',
    content: [
      formPanel('POST /announcements', [
        const SiteField(FieldType.text, 'title', 'Title', null, required: true, maxLength: 150),
        const SiteField(FieldType.textarea, 'message', 'Message', null, required: true, maxLength: 500, hint: 'Up to 500 characters.'),
        if (p.d.list('branches').isNotEmpty) SiteField(FieldType.select, 'branch_id', 'Branch', null, options: p.d['branches'], empty: 'All branches'),
        SiteField(FieldType.select, 'role_id', 'Role', null, options: p.d['roles'], empty: 'All roles'),
      ], 'Send', confirm: 'Send this announcement now?', cancel: false, icon: 'megaphone'),
      panel('Sent announcements', [
        if (sent.isEmpty)
          empty('Nothing sent yet', '', 'megaphone')
        else
          SiteTable(['Announcement', 'To', num_('Recipients'), 'Sent'], [
            for (final s in sent) [sub(s['title'], s['message'], bold: true), sub(s['branch'] == 'All' ? 'All branches' : s['branch'], s['role'] == 'All' ? 'All roles' : s['role']), s['recipients'], sub(dateTime(s['created_at']), s['full_name'])],
          ]),
      ]),
    ],
  );
}

SitePage notificationSettingsPage(Site p) {
  final d = p.d;
  final s = d.object('s');
  final view = d.text('view');
  final counts = d.object('counts');
  final problem = d.textOrNull('problem');
  final jobs = p.cfg.object('jobs');
  final templates = p.cfg.object('emailTemplates');
  final seen = blank(d['seen']) ? 'They have never run.' : 'Last run: ${dateTime(d['seen'])}.';
  String first(Object? v) => v is List && v.isNotEmpty ? '${v.first}' : '$v';
  String second(Object? v) => v is List && v.length > 1 ? '${v[1]}' : '';
  final late = d.flag('late') ? alert('warn', 'The automatic jobs are not running. $seen Restart the app container, or see the installation guide.', icon: 'clock-history') : null;
  final rows = d.list('rows');
  return SitePage(
    'Notification settings',
    actions: [
      if (view == '') const Post('POST /notification-settings/test', 'Send test e-mail', icon: 'send'),
      if (view == 'log' && counts.integer('failed') > 0) const Post('POST /notification-settings/retry', 'Try failed e-mails again', icon: 'arrow-repeat'),
      if (view == 'jobs') const Post('POST /notification-settings/run', 'Run all jobs now', icon: 'play'),
    ],
    content: [
      ViewTabs(view, const {'': 'General', 'templates': 'E-mail templates', 'log': 'E-mail delivery', 'jobs': 'Automatic jobs'}),
      if (view == '') ...[
        if (problem != null) alert('warn', 'E-mail is not configured. $problem Notifications inside the application work without it.', icon: 'envelope-exclamation'),
        late,
        formPanel('PUT /notification-settings', [
          part('E-mail'),
          SiteField(FieldType.checkbox, 'email_enabled', 'Also send notifications by e-mail', s['email_enabled'], hint: problem != null ? 'Takes effect as soon as the mail server is configured.' : 'The mail server is configured. Each employee can choose the categories.'),
          part('Automatic jobs'),
          for (final j in jobs.values) SiteField(FieldType.select, second(j), first(j), s[second(j)], required: true, empty: '', options: p.cfg['jobIntervals']),
          info(sub('How early to remind:', linkLine(const [('ticket-policies', 'Tickets'), ('maintenance/settings', 'Maintenance'), ('settings', 'Warranties and stock')]))),
          part('Retention'),
          SiteField(FieldType.number, 'notification_retention_days', 'Keep read and archived notifications (days)', s['notification_retention_days'], required: true, min: 30, max: 3650, hint: 'Audit logs are kept without a time limit.'),
          SiteField(FieldType.number, 'backup_keep_days', 'Keep automatic backups (days)', s['backup_keep_days'], required: true, min: 1, max: 365, hint: 'The three newest stay in any case. Backups you make yourself are never removed.'),
        ], 'Save settings', cancel: false),
      ] else if (view == 'templates')
        panel(null, [
          SiteTable(const ['Used for', 'Text'], [
            for (final t in templates.entries)
              () {
                final c = d.object('changed').object(t.key);
                return [Strong('notification-settings/templates/${t.key}', first(t.value)), c.isEmpty ? 'Original' : 'Changed on ${date(c['updated_at'])}${blank(c['full_name']) ? '' : ' by ${c.text('full_name')}'}'];
              }(),
          ]),
        ])
      else if (view == 'log') ...[
        stats([
          StatCard('Waiting', counts['queued'], 'hourglass-split', tone: 'warn'),
          StatCard('Sent', counts['sent'], 'check2-circle', tone: 'good'),
          StatCard('Failed', counts['failed'], 'x-octagon', tone: counts.integer('failed') > 0 ? 'bad' : ''),
        ]),
        panel('Latest 100 attempts', [
          if (rows.isEmpty) empty('No e-mail was sent yet', problem ?? '', 'envelope') else SiteTable(const ['Time', 'Recipient', 'Subject', 'Result'], [for (final r in rows) [dateTime(r['created_at']), sub(r['full_name'] ?? '–', r['recipient']), sub(r['subject'], templates[r['template']] == null ? r['template'] : first(templates[r['template']])), sub(status(r['status']), r['error'])]]),
        ]),
      ] else ...[
        late,
        panel('Jobs', [
          SiteTable(const ['Job', 'Runs', 'Last run', 'Result'], [
            for (final j in jobs.entries)
              () {
                final l = d.object('last').object(j.key);
                final every = s.text(second(j.value));
                return [Text(first(j.value), style: const TextStyle(fontWeight: FontWeight.w600)), choices(p.cfg['jobIntervals']).where((x) => x.$1 == every).firstOrNull?.$2 ?? 'Every $every minutes', l.isEmpty ? 'Never' : dateTime(l['finished_at']), l.isEmpty ? '–' : sub(status(l['status']), l['message'])];
              }(),
          ]),
        ]),
        panel('History', [
          if (rows.isEmpty)
            empty('Nothing has run yet', '', 'clock-history')
          else
            SiteTable(['Job', 'Time', 'Started by', num_('Done'), 'Result'], [
              for (final r in rows)
                [jobs[r['job']] == null ? r['job'] : first(jobs[r['job']]), sub(dateTime(r['started_at']), r.integer('runs') > 1 ? 'to ${dateTime(r['finished_at'])}, ${number(r['runs'])} runs' : null), r['source'] == 'manual' ? 'A person' : 'The scheduler', number(r['items']), sub(status(r['status']), r['message'])],
            ]),
        ]),
      ],
    ],
  );
}

SitePage templatePage(Site p) {
  final t = p.d.object('t');
  final slug = p.d.text('slug');
  // The preview comes as an HTML page; here only its text is shown
  final preview = p.d.text('preview').replaceAll(RegExp(r'<(style|head|title)[\s\S]*?</\1>'), '').replaceAll(RegExp(r'</(p|div|tr|h\d)>|<br\s*/?>'), '\n').replaceAll(RegExp('<[^>]*>'), '')
      .replaceAll('&nbsp;', ' ').replaceAll('&lt;', '<').replaceAll('&gt;', '>').replaceAll('&quot;', '"').replaceAll('&#039;', "'").replaceAll('&amp;', '&').replaceAll(RegExp(r'[ \t]+'), ' ').replaceAll(RegExp(r'\s*\n\s*(\n\s*)*'), '\n\n').trim();
  return SitePage(
    p.d.text('name'),
    back: const [('/notification-settings?view=templates', 'E-mail templates')],
    actions: [if (t.flag('changed')) Post('POST /notification-settings/templates/$slug/reset', 'Use the original text', confirm: 'Replace your text by the original one?')],
    content: [
      formPanel('PUT /notification-settings/templates/$slug', [
        SiteField(FieldType.text, 'subject', 'Subject', t['subject'], required: true, maxLength: 200),
        SiteField(FieldType.textarea, 'body', 'Text', t['body'], required: true, rows: 9, maxLength: 5000, hint: 'Plain text. An empty line starts a new paragraph. The button with the link, the reference and the footer are added automatically.'),
      ], 'Save template'),
      panel('Preview of the saved text', [body(prose(preview))]),
      panel('Placeholders', [body(facts({for (final e in p.cfg.object('emailPlaceholders').entries) '${e.value}': '{${e.key}}'}))]),
    ],
  );
}
