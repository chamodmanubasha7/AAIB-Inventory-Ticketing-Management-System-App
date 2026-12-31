<?php

namespace Tests\Support;

/** Opens every page for some of the roles. Two classes share the roles, so that they can run side by side. */
abstract class PageTestCase extends AppTestCase
{
    /** @return string[] */
    abstract protected function roles(): array;

    /** Reads the data of every page and form as each role, and checks for errors. */
    public function testEveryPageRendersForEveryRole(): void
    {
        $asset = $this->makeAsset('TB1');
        $item  = $this->makeStockItem(20, 'TB1');
        $t     = $this->makeTicket(['asset_id' => '']);
        $this->ok('inventory_officer', 'allocations', ['asset_id' => $asset, 'user_id' => $this->user('staff')['id']]);
        $this->ok('admin', 'suppliers', ['name' => 'Page Supplier', 'description' => 'Toner']);
        $supplier = $this->id('suppliers', ['name' => 'Page Supplier']);
        $tech = $this->user('technician')['id'];
        $this->ok('staff', 'maintenance/requests', ['asset_id' => $asset, 'maintenance_type' => 'corrective', 'priority' => 'high', 'problem_description' => 'Fan is loud']);
        $request = $this->id('maintenance_requests', []);
        $this->ok('admin', "maintenance/requests/{$request}/approve");
        $job = $this->id('maintenance_records', ['request_id' => $request]);
        $this->ok('admin', "PUT maintenance/{$job}", ['technician_id' => $tech, 'scheduled_date' => date('Y-m-d'), 'instructions' => 'Bring a spare fan']);
        $this->ok('admin', "maintenance/{$job}/work-order", ['instructions' => 'Replace the fan']);
        $order = $this->id('maintenance_work_orders', []);
        $this->ok('admin', "maintenance/work-orders/{$order}/approve");
        $this->ok('admin', "maintenance/{$job}/inspections", ['template_id' => 1]);
        $inspection = $this->id('maintenance_inspections', []);
        $this->ok('technician', "maintenance/{$job}/status", ['status' => 'in_progress']);
        $this->ok('technician', "maintenance/{$job}/expenses", ['category' => 'labour', 'description' => 'Two hours', 'quantity' => 2, 'unit_cost' => '750', 'expense_date' => date('Y-m-d')]);
        $expense = $this->id('maintenance_expenses', []);
        $this->ok('technician', "maintenance/{$job}/parts", ['stock_item_id' => $item, 'quantity' => 1, 'unit_cost' => '10', 'used_on' => date('Y-m-d'), 'request_key' => bin2hex(random_bytes(16))]);
        $this->ok('admin', 'maintenance/schedules', ['asset_id' => $asset, 'title' => 'Monthly check', 'maintenance_type' => 'inspection', 'priority' => 'medium', 'recurrence' => 'monthly', 'start_date' => date('Y-m-d', strtotime('+2 days')), 'technician_id' => $tech]);
        $schedule = $this->id('maintenance_schedules', []);
        $forms = ["maintenance/{$job}", "maintenance/requests/{$request}", 'maintenance/requests/form', "maintenance/requests/form?ticket={$t}", "maintenance/work-orders/{$order}", "maintenance/work-orders/{$order}/print", "maintenance/inspections/{$inspection}", "maintenance/expenses/{$expense}/form", "maintenance/schedules/{$schedule}", "maintenance/schedules/{$schedule}/form", 'maintenance/checklists/form', 'maintenance/checklists/1/form',
            'maintenance?view=upcoming', 'maintenance?view=overdue&sort=priority&dir=desc', 'maintenance?view=reports', 'maintenance?view=mine&status=open&q=fan&overdue=1', "maintenance/history?asset_id={$asset}", 'maintenance/calendar?month=2027-02&type=inspection', 'dashboard/maintenance?from=2026-01-01&to=2027-06-30', 'maintenance/requests?view=pending', 'maintenance/parts?state=returned', 'maintenance/expenses?category=labour&sort=total', 'maintenance/assignments?availability=working', 'maintenance/inspections?outcome=open', 'reports/maintenance-cost', 'users/form', 'users/' . $this->user('staff')['id'] . '/form', 'users/' . $this->user('staff')['id'], 'roles/form', 'roles/1/form', 'roles/5/form', 'branches/form', 'branches/1/form', 'departments/form', 'locations/form', 'categories/form', 'suppliers/form', 'ticket-categories/form',
            'assets/form', "assets/{$asset}", "assets/{$asset}/form", 'stock/items/form', "stock/items/{$item}", "stock/items/{$item}/form", 'stock/in/form', 'stock/out/form', 'stock/adjustment/form', 'stock/history', 'stock/history/1', "assets/{$asset}/history", "categories/1", "suppliers/{$supplier}", 'allocations?view=history', 'transfers?view=current', 'dashboard/inventory?from=2020-01-01&to=2026-01-31', 'stock?level=out', 'purchases/form', 'equipment-requests/form', 'allocations/form', 'transfers/form', 'tickets/form', "tickets/{$t}", "tickets/{$t}/form", 'dashboard/tickets?from=2026-01-01&to=2026-06-30', 'tickets?view=mine', 'tickets?view=assigned', 'tickets?view=unassigned', 'tickets?view=overdue&sort=due&dir=desc', 'ticket-history?event=priority', 'ticket-workload', 'ticket-feedback?state=withdrawn', 'ticket-policies', 'ticket-policies?view=workflow', 'reports/sla-performance', 'maintenance/form', 'maintenance/history', 'maintenance/schedules', 'maintenance/schedules/form',
            'profile', 'notifications/latest', 'search?q=asset', 'reports/total-inventory',
            'dashboard/summary?from=2026-01-01&branch_id=' . $this->branch('TB1'), 'dashboard/inventory?branch_id=' . $this->branch('TB1'), 'dashboard/tickets?branch_id=' . $this->branch('TB1'), 'analytics', 'analytics?view=tickets', 'analytics?view=maintenance&branch_id=' . $this->branch('TB1'), 'search?q=asset&type=assets', 'reports/system-audit?sort=action&dir=desc',
            'notifications?view=archived&category=tickets', 'notifications?view=unread&q=a', 'notifications/preferences', 'announcements', 'notification-settings', 'notification-settings?view=templates', 'notification-settings?view=log', 'notification-settings?view=jobs', 'notification-settings/templates/general', 'audit-logs?record_type=asset&user_id=1'];
        // Every list and form without a number in its address: open with the permission, closed without it
        $routes = service('routes')->loadRoutes();
        $lists  = [];
        foreach (array_keys($routes->getRoutes('GET')) as $path) {
            if (! str_contains($path, '(') && ! in_array($path, ['api/files/logo', 'api/maintenance/form', 'api/asset-lookup'], true)) {
                $lists[substr($path, 4)] = array_map(static fn ($p) => explode(',', substr($p, 5)), array_filter($routes->getFiltersForRoute($path, 'GET'), static fn ($x) => str_starts_with((string) $x, 'perm:')));
            }
        }
        $opened = 0;
        foreach ($this->roles() as $role) {
            $granted = \App\Database\Seeds\InitialSeeder::ROLES[$role][3];
            foreach ($lists as $path => $needs) {
                $may = $granted === '*' || ! array_filter($needs, static fn ($any) => ! array_intersect($any, $granted));
                if ($path === 'reports' && in_array($role, ['staff', 'technician'], true)) {
                    continue; // no report at all: "not found"
                }
                $this->assertStatusCode($may ? 200 : 403, $role, 'GET', $path);
                $this->assertSame(['success', 'message', 'data'], array_slice(array_keys($this->answer()), 0, 3), "{$path}: every answer has the same form");
                $this->assertDoesNotMatchRegularExpression('/"(password_hash|token_hash|auth_mark|stored_name)"/', (string) $this->last()->response()->getBody(), $path);
                $opened += $may;
            }
            foreach ($forms as $path) {
                try {
                    $code = $this->go($role, 'GET', $path)->response()->getStatusCode();
                } catch (\CodeIgniter\Exceptions\PageNotFoundException) {
                    $code = 404;
                }
                $this->assertContains($code, $role === 'super_admin' && ! str_contains($path, '?ticket=') ? [200] : [200, 403, 404], "{$path} as {$role}");
            }
        }
        $this->assertGreaterThan(20, $opened);
    }
}
