import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/auth_provider.dart';
import 'routes.dart';
import 'ui.dart';

/// (address, text, icon, shown to people with one of these permissions). A text alone starts a group.
/// The same entries as frontend/components/sidebar.html. The server checks the permissions again for every request.
const menuEntries = <Object>[
  ('dashboard', 'Dashboard', 'grid-1x2', ''),
  'Organisation',
  ('users', 'User Management', 'people', 'users.view,users.manage'),
  ('roles', 'Roles & Permissions', 'shield-lock', 'roles.manage'),
  ('branches', 'Branches', 'building', 'branches.manage'),
  ('departments', 'Departments', 'diagram-3', 'departments.manage'),
  ('locations', 'Locations', 'geo-alt', 'branches.manage'),
  'Inventory',
  ('inventory', 'Inventory Dashboard', 'clipboard-data', 'assets.view,stock.view'),
  ('assets', 'Asset Management', 'pc-display', 'assets.view'),
  ('asset-history', 'Asset History', 'clock-history', 'assets.view'),
  ('catalogue', 'Available Equipment', 'grid', 'assets.catalogue'),
  ('categories', 'Categories', 'tags', 'categories.manage'),
  ('suppliers', 'Suppliers', 'truck', 'suppliers.manage'),
  ('stock', 'Stock Management', 'box-seam', 'stock.view,stock.manage'),
  ('stock/low', 'Low Stock Items', 'graph-down-arrow', 'stock.view,stock.manage'),
  ('purchases', 'Purchases & Deliveries', 'receipt', 'stock.view,stock.manage'),
  'Allocation',
  ('requests', 'Equipment Requests', 'hand-index-thumb', 'requests.create,requests.view'),
  ('allocations', 'Asset Allocation', 'person-check', 'requests.create,allocations.view'),
  ('returns', 'Asset Returns', 'arrow-return-left', 'requests.create,allocations.view'),
  ('transfers', 'Branch Transfers', 'arrow-left-right', 'transfers.view'),
  'Support',
  ('tickets/dashboard', 'Ticket Dashboard', 'speedometer2', 'tickets.create,tickets.view,tickets.work,tickets.assign,tickets.inventory'),
  ('tickets', 'Ticket Management', 'ticket-detailed', 'tickets.create,tickets.view,tickets.work,tickets.assign,tickets.inventory'),
  ('ticket-workload', 'Technician Workload', 'person-gear', 'tickets.view,tickets.assign'),
  ('ticket-history', 'Ticket History', 'clock-history', 'tickets.view,tickets.assign,tickets.work'),
  ('ticket-feedback', 'Ticket Feedback', 'chat-square-heart', 'tickets.view,tickets.assign'),
  ('ticket-categories', 'Ticket Categories', 'bookmark', 'tickets.categories'),
  ('ticket-policies', 'SLA & Workflow', 'stopwatch', 'tickets.policies'),
  'Maintenance',
  ('maintenance/dashboard', 'Maintenance Dashboard', 'speedometer', 'maintenance.view,maintenance.manage,maintenance.work'),
  ('maintenance/requests', 'Maintenance Requests', 'inbox', 'maintenance.request,maintenance.view,maintenance.manage,maintenance.approve'),
  ('maintenance', 'Maintenance Records', 'tools', 'maintenance.view,maintenance.manage,maintenance.work'),
  ('maintenance/calendar', 'Calendar', 'calendar3', 'maintenance.view,maintenance.manage,maintenance.work'),
  ('maintenance/schedules', 'Schedules', 'calendar-week', 'maintenance.view,maintenance.manage'),
  ('maintenance/work-orders', 'Work Orders', 'file-earmark-text', 'maintenance.view,maintenance.manage,maintenance.work'),
  ('maintenance/assignments', 'Technician Assignment', 'person-check', 'maintenance.view,maintenance.manage'),
  ('maintenance/inspections', 'Inspections', 'clipboard-data', 'maintenance.view,maintenance.manage,maintenance.work'),
  ('maintenance/parts', 'Spare Parts Usage', 'nut', 'maintenance.view,maintenance.manage,maintenance.work'),
  ('maintenance/expenses', 'Maintenance Expenses', 'cash-stack', 'maintenance.costs'),
  ('maintenance/history', 'Asset Maintenance History', 'clock-history', 'maintenance.view,maintenance.manage,maintenance.work'),
  ('maintenance/checklists', 'Checklist Templates', 'ui-checks', 'maintenance.settings'),
  ('maintenance/settings', 'Maintenance Settings', 'sliders', 'maintenance.settings'),
  'System',
  ('notifications', 'Notifications', 'bell', ''),
  ('announcements', 'Announcements', 'megaphone', 'announcements.send'),
  ('analytics', 'Analytics', 'graph-up', 'reports.inventory,reports.tickets,reports.maintenance'),
  ('reports', 'Reports', 'bar-chart-line', 'reports.inventory,reports.stock,reports.allocations,reports.tickets,reports.maintenance,reports.users,audit.view'),
  ('audit-logs', 'Audit Logs', 'journal-text', 'audit.view'),
  ('notification-settings', 'Notification Settings', 'envelope-at', 'settings.manage'),
  ('settings', 'Settings', 'gear', 'settings.manage'),
];

typedef _Entry = (String, String, String, String);

/// The entry a page belongs to: the longest address the page starts with
String? activeEntry(String path) {
  final page = path.substring(1);
  final fits = [for (final e in menuEntries) if (e is _Entry && (page == e.$1 || page.startsWith('${e.$1}/'))) e.$1]..sort((a, b) => b.length - a.length);
  return fits.firstOrNull;
}

class SiteMenu extends ConsumerWidget {
  const SiteMenu(this.path, {super.key});
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final active = activeEntry(path);
    final shown = [for (final e in menuEntries) if (e is! _Entry || e.$4.isEmpty || session.canAny(e.$4.split(','))) e];
    return Drawer(
      child: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
            child: Row(spacing: 11, children: [
              const BrandMark(),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(session.settings.text('org_short_name'), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 1.02 * rem, height: 1.25)),
                  const Text('Inventory & Ticketing', style: TextStyle(color: Palette.ink2, fontSize: .75 * rem)),
                ]),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: TextField(
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(hintText: 'Search records', prefixIcon: bi_('search', size: 14, color: Palette.ink2)),
              onSubmitted: (q) {
                if (q.trim().length < 2) return;
                Navigator.pop(context);
                openMenu(context, 'search?${Uri(queryParameters: {'q': q.trim()}).query}');
              },
            ),
          ),
          const Divider(),
          Expanded(
            child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(12, 8, 12, 24), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final (i, e) in shown.indexed)
                if (e is _Entry)
                  _MenuEntry(e, active: e.$1 == active)
                // A group without entries is not shown
                else if (i + 1 < shown.length && shown[i + 1] is _Entry)
                  Padding(padding: const EdgeInsets.fromLTRB(12, 18, 12, 6), child: Semantics(header: true, child: Text('$e', style: const TextStyle(fontSize: .75 * rem, fontWeight: FontWeight.w600, color: Palette.ink2)))),
            ])),
          ),
        ]),
      ),
    );
  }
}

class _MenuEntry extends StatelessWidget {
  const _MenuEntry(this.e, {required this.active});
  final _Entry e;
  final bool active;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: active, button: true,
        child: Material(
          color: active ? Palette.accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () {
              Navigator.pop(context);
              openMenu(context, e.$1);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              child: Row(spacing: 11, children: [
                Icon(bi(e.$3), size: 17, color: active ? Palette.accent : Palette.menuIcon),
                Expanded(child: Text(e.$2, style: TextStyle(fontSize: .87 * rem, height: 1.3, fontWeight: active ? FontWeight.w600 : FontWeight.w500, color: active ? Palette.accent : Palette.menu))),
              ]),
            ),
          ),
        ),
      );
}

/// The sign of the website while no logo is set
class BrandMark extends StatelessWidget {
  const BrandMark({this.size = 36, super.key});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size, height: size,
        decoration: BoxDecoration(color: Palette.accent, borderRadius: BorderRadius.circular(size * .27)),
        child: Icon(bi('shield-check'), size: size * .55, color: Colors.white),
      );
}
