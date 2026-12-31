import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'pages/allocation.dart';
import 'pages/dashboard.dart';
import 'pages/inventory.dart';
import 'pages/maintenance.dart';
import 'pages/notifications.dart';
import 'pages/shared.dart';
import 'pages/system.dart';
import 'pages/tickets.dart';
import 'site.dart';

/*
 * The pages have the addresses of the website (frontend/assets/js/routes.js):
 *
 *   'address of the page': (page, 'address of its data below /api/v1')
 *
 * "#" stands for a number and "*" for a name; both are passed on. NULL = the page needs no data.
 */
const Map<String, (PageBuilder, String?)> _pages = {
  'dashboard': (dashboardPage, 'dashboard/summary'),
  'inventory': (inventoryPage, 'dashboard/inventory'),
  'analytics': (analyticsPage, 'analytics'),
  'search': (searchPage, 'search'),
  'profile': (profilePage, 'profile'),
  'profile/password': (passwordPage, null),
  'profile/devices': (devicesPage, 'auth/devices'),
  'notifications': (notificationsPage, 'notifications'),
  'notifications/preferences': (preferencesPage, 'notifications/preferences'),
  'notifications/#': (notificationPage, 'notifications/#'),
  'announcements': (announcementsPage, 'announcements'),
  'notification-settings': (notificationSettingsPage, 'notification-settings'),
  'notification-settings/templates/*': (templatePage, 'notification-settings/templates/*'),

  'users': (usersPage, 'users'),
  'users/create': (userFormPage, 'users/form'),
  'users/edit/#': (userFormPage, 'users/#/form'),
  'users/#': (userPage, 'users/#'),
  'roles': (rolesPage, 'roles'),
  'roles/create': (roleFormPage, 'roles/form'),
  'roles/edit/#': (roleFormPage, 'roles/#/form'),
  'suppliers/#': (supplierPage, 'suppliers/#'),
  'categories/#': (categoryPage, 'categories/#'),

  'catalogue': (cataloguePage, 'catalogue'),
  'assets': (assetsPage, 'assets'),
  'assets/create': (assetFormPage, 'assets/form'),
  'assets/edit/#': (assetFormPage, 'assets/#/form'),
  'assets/#': (assetPage, 'assets/#'),
  'asset-history': (assetHistoryPage, 'asset-history'),
  'assets/#/history': (assetHistoryPage, 'assets/#/history'),

  'stock': (stockPage, 'stock'),
  'stock/low': (lowStockPage, 'stock/low'),
  'stock/items/create': (stockItemFormPage, 'stock/items/form'),
  'stock/items/edit/#': (stockItemFormPage, 'stock/items/#/form'),
  'stock/items/#': (stockItemPage, 'stock/items/#'),
  'stock/in': (stockMovePage, 'stock/in/form'),
  'stock/out': (stockMovePage, 'stock/out/form'),
  'stock/adjust': (stockMovePage, 'stock/adjustment/form'),
  'stock/transactions': (stockTransactionsPage, 'stock/history'),
  'stock/transactions/#': (stockTransactionPage, 'stock/history/#'),
  'purchases': (purchasesPage, 'purchases'),
  'purchases/create': (purchaseFormPage, 'purchases/form'),
  'purchases/#': (purchasePage, 'purchases/#'),

  'requests': (requestsPage, 'equipment-requests'),
  'requests/create': (requestFormPage, 'equipment-requests/form'),
  'requests/#': (requestPage, 'equipment-requests/#'),
  'allocations': (allocationsPage, 'allocations'),
  'allocations/create': (allocationFormPage, 'allocations/form'),
  'allocations/#': (allocationPage, 'allocations/#'),
  'returns': (returnsPage, 'returns'),
  'returns/#': (returnPage, 'returns/#'),
  'transfers': (transfersPage, 'transfers'),
  'transfers/create': (transferFormPage, 'transfers/form'),
  'transfers/#': (transferPage, 'transfers/#'),

  'tickets': (ticketsPage, 'tickets'),
  'tickets/dashboard': (ticketDashboardPage, 'dashboard/tickets'),
  'tickets/create': (ticketFormPage, 'tickets/form'),
  'tickets/#/edit': (ticketFormPage, 'tickets/#/form'),
  'tickets/#': (ticketPage, 'tickets/#'),
  'ticket-history': (ticketHistoryPage, 'ticket-history'),
  'ticket-workload': (workloadPage, 'ticket-workload'),
  'ticket-feedback': (feedbackPage, 'ticket-feedback'),
  'ticket-policies': (policiesPage, 'ticket-policies'),

  'maintenance': (maintenancePage, 'maintenance'),
  'maintenance/dashboard': (maintenanceDashboardPage, 'dashboard/maintenance'),
  'maintenance/create': (maintenanceFormPage, 'maintenance/form'),
  'maintenance/#': (maintenanceJobPage, 'maintenance/#'),
  'maintenance/history': (maintenanceHistoryPage, 'maintenance/history'),
  'maintenance/calendar': (calendarPage, 'maintenance/calendar'),
  'maintenance/assignments': (assignmentsPage, 'maintenance/assignments'),
  'maintenance/settings': (maintenanceSettingsPage, 'maintenance/settings'),
  'maintenance/requests': (maintenanceRequestsPage, 'maintenance/requests'),
  'maintenance/requests/create': (maintenanceRequestFormPage, 'maintenance/requests/form'),
  'maintenance/requests/edit/#': (maintenanceRequestFormPage, 'maintenance/requests/#/form'),
  'maintenance/requests/#': (maintenanceRequestPage, 'maintenance/requests/#'),
  'maintenance/schedules': (schedulesPage, 'maintenance/schedules'),
  'maintenance/schedules/create': (scheduleFormPage, 'maintenance/schedules/form'),
  'maintenance/schedules/edit/#': (scheduleFormPage, 'maintenance/schedules/#/form'),
  'maintenance/schedules/#': (schedulePage, 'maintenance/schedules/#'),
  'maintenance/work-orders': (workOrdersPage, 'maintenance/work-orders'),
  'maintenance/work-orders/#': (workOrderPage, 'maintenance/work-orders/#'),
  'maintenance/inspections': (inspectionsPage, 'maintenance/inspections'),
  'maintenance/inspections/#': (inspectionPage, 'maintenance/inspections/#'),
  'maintenance/checklists': (checklistsPage, 'maintenance/checklists'),
  'maintenance/checklists/create': (checklistFormPage, 'maintenance/checklists/form'),
  'maintenance/checklists/edit/#': (checklistFormPage, 'maintenance/checklists/#/form'),
  'maintenance/parts': (partsPage, 'maintenance/parts'),
  'maintenance/expenses': (expensesPage, 'maintenance/expenses'),
  'maintenance/expenses/edit/#': (expenseFormPage, 'maintenance/expenses/#/form'),

  'reports': (reportsPage, 'reports'),
  'reports/*': (reportPage, 'reports/*'),
  'audit-logs': (auditPage, 'audit-logs'),
  'settings': (settingsPage, 'settings'),
};

// Branches, departments and other reference data share one list and one form.
const _masterData = ['branches', 'locations', 'departments', 'categories', 'suppliers', 'ticket-categories'];

final List<(RegExp, PageBuilder, String?)> _table = [
  for (final e in {
    ..._pages,
    for (final name in _masterData) ...{name: (masterListPage, name), '$name/create': (masterFormPage, '$name/form'), '$name/edit/#': (masterFormPage, '$name/#/form')},
  }.entries)
    (RegExp('^/${e.key.replaceAll('#', r'(\d+)').replaceAll('*', '([a-z_-]+)')}/?\$'), e.value.$1, e.value.$2),
];

/// '/assets/edit/5' -> the page and '/assets/5/form', or NULL for an unknown address
({PageBuilder build, String? source})? findRoute(String path) {
  for (final (test, build, source) in _table) {
    final m = test.firstMatch(path);
    if (m != null) return (build: build, source: source?.replaceFirst(RegExp('[#*]'), m.groupCount > 0 ? m[1]! : ''));
  }
  return null;
}

const home = '/dashboard';

/// Where the application shows an address of the website: below the dashboard, so that "back" always leads there.
/// NULL for anything that is no page of the application, for example an address of another website.
String? locationOf(String path) {
  final uri = Uri.tryParse(path);
  if (uri == null || uri.hasScheme || uri.hasAuthority || uri.path.isEmpty) return null;
  final page = uri.path.startsWith('/') ? uri.path : '/${uri.path}';
  if (findRoute(page) == null) return null;
  return '${page == home ? home : '$home$page'}${uri.hasQuery ? '?${uri.query}' : ''}';
}

/// '/dashboard/tickets/7' -> '/tickets/7'
String pathOf(String location) => location == home ? home : location.substring(home.length);

/// Opens a page from the menu: only the dashboard stays below it
void openMenu(BuildContext context, String path) {
  final location = locationOf(path);
  if (location != null) context.go(location);
}
