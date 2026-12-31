<?php

use CodeIgniter\Router\RouteCollection;

/**
 * REST API. Everything is below /api; the pages themselves are files of the frontend (Nginx).
 *
 * Every route below the "auth" group needs a signed-in user; "perm:a,b" additionally
 * needs one of the listed permissions. Record-level checks (own branch, own ticket ...)
 * happen in the controllers and services.
 *
 * GET reads · POST creates or runs a step · PUT changes · PATCH switches a state · DELETE removes.
 * Addresses ending in /form return a record together with the choices for its form.
 *
 * @var RouteCollection $routes
 */
$routes->setDefaultNamespace('App\Controllers\Api');

$routes->group('api', static function (RouteCollection $routes) {
    $routes->get('health', 'SystemController::health');
    $routes->get('app', 'SystemController::app');
    $routes->get('files/logo', 'FileController::logo');
    $routes->post('auth/login', 'AuthController::login');
    $routes->post('auth/mobile/login', 'AuthController::mobileLogin');
    $routes->post('auth/mobile/forgot-password', 'AuthController::forgotPassword');
    $routes->post('auth/forgot-password', 'AuthController::forgotPassword');
    $routes->get('auth/reset-password/(:alphanum)', 'AuthController::checkReset/$1');
    $routes->post('auth/reset-password', 'AuthController::resetPassword');
});

$routes->group('api', ['filter' => 'auth'], static function (RouteCollection $routes) {
    $routes->get('auth/me', 'AuthController::me');
    $routes->post('auth/logout', 'AuthController::logout');
    $routes->post('auth/change-password', 'ProfileController::savePassword');

    // Mobile application: phones of the signed-in user
    $routes->get('auth/devices', 'MobileController::index');
    $routes->delete('auth/devices/(:num)', 'MobileController::revoke/$1');
    $routes->put('auth/push-token', 'MobileController::pushToken');

    // Dashboards
    $routes->get('dashboard/summary', 'DashboardController::index');
    $routes->get('dashboard/inventory', 'InventoryController::index', ['filter' => 'perm:assets.view,stock.view']);
    $routes->get('dashboard/tickets', 'TicketController::dashboard', ['filter' => 'perm:tickets.create,tickets.view,tickets.work,tickets.assign,tickets.inventory']);
    $routes->get('dashboard/maintenance', 'MaintenanceController::dashboard', ['filter' => 'perm:maintenance.view,maintenance.manage,maintenance.work']);
    $routes->get('search', 'SearchController::index');

    $routes->get('profile', 'ProfileController::index');
    $routes->put('profile', 'ProfileController::update');

    $routes->get('notifications', 'NotificationController::index');
    $routes->get('notifications/latest', 'NotificationController::latest');
    $routes->get('notifications/(:num)', 'NotificationController::show/$1');
    $routes->patch('notifications/(:num)/(read|unread|archive|restore)', 'NotificationController::mark/$1/$2');
    $routes->post('notifications/read-all', 'NotificationController::readAll');
    $routes->get('notifications/preferences', 'NotificationController::preferences');
    $routes->put('notifications/preferences', 'NotificationController::savePreferences');
    $routes->get('announcements', 'AnnouncementController::index', ['filter' => 'perm:announcements.send']);
    $routes->post('announcements', 'AnnouncementController::send', ['filter' => 'perm:announcements.send']);
    $routes->group('notification-settings', ['filter' => 'perm:settings.manage'], static function ($routes) {
        $routes->get('/', 'NotificationSettingsController::index');
        $routes->put('/', 'NotificationSettingsController::save');
        $routes->post('test', 'NotificationSettingsController::test');
        $routes->post('retry', 'NotificationSettingsController::retry');
        $routes->post('run', 'NotificationSettingsController::runJobs');
        $routes->get('templates/([a-z_]+)', 'NotificationSettingsController::template/$1');
        $routes->put('templates/([a-z_]+)', 'NotificationSettingsController::saveTemplate/$1');
        $routes->post('templates/([a-z_]+)/reset', 'NotificationSettingsController::resetTemplate/$1');
    });
    $routes->get('analytics', 'AnalyticsController::index', ['filter' => 'perm:reports.inventory,reports.tickets,reports.maintenance']);

    $routes->get('files/avatar/(:num)', 'FileController::avatar/$1');
    $routes->get('files/asset/(:num)', 'FileController::asset/$1');
    $routes->get('files/ticket/(:num)', 'FileController::ticket/$1');
    $routes->get('files/maintenance/(:num)', 'FileController::maintenance/$1');

    // Users, roles and organisation
    $routes->group('users', ['filter' => 'perm:users.view,users.manage'], static function ($routes) {
        $routes->get('/', 'UserController::index');
        $routes->get('(:num)', 'UserController::show/$1');
    });
    $routes->group('users', ['filter' => 'perm:users.manage'], static function ($routes) {
        $routes->get('form', 'UserController::create');
        $routes->post('/', 'UserController::store');
        $routes->get('(:num)/form', 'UserController::edit/$1');
        $routes->put('(:num)', 'UserController::update/$1');
        $routes->patch('(:num)/status', 'UserController::status/$1');
        $routes->delete('(:num)', 'UserController::delete/$1');
        $routes->post('(:num)/password', 'UserController::resetPassword/$1');
    });
    $routes->group('roles', ['filter' => 'perm:roles.manage'], static function ($routes) {
        $routes->get('/', 'RoleController::index');
        $routes->get('form', 'RoleController::create');
        $routes->post('/', 'RoleController::store');
        $routes->get('(:num)', 'RoleController::show/$1');
        $routes->get('(:num)/form', 'RoleController::edit/$1');
        $routes->put('(:num)', 'RoleController::update/$1');
        $routes->delete('(:num)', 'RoleController::delete/$1');
    });

    // Reference data shares one set of screens (see MasterController)
    foreach ([
        'branches' => ['BranchController', 'branches.manage'], 'locations' => ['LocationController', 'branches.manage'], 'departments' => ['DepartmentController', 'departments.manage'],
        'categories' => ['CategoryController', 'categories.manage'], 'suppliers' => ['SupplierController', 'suppliers.manage'], 'ticket-categories' => ['TicketCategoryController', 'tickets.categories'],
    ] as $path => [$controller, $permission]) {
        $routes->group($path, ['filter' => 'perm:' . $permission], static function ($routes) use ($controller) {
            $routes->get('/', "{$controller}::index");
            $routes->get('form', "{$controller}::create");
            $routes->post('/', "{$controller}::store");
            $routes->get('(:num)/form', "{$controller}::edit/$1");
            $routes->put('(:num)', "{$controller}::update/$1");
            if (! in_array($controller, ['CategoryController', 'SupplierController'], true)) {
                $routes->get('(:num)', "{$controller}::show/$1");
            }
            $routes->patch('(:num)/status', "{$controller}::status/$1");
            $routes->delete('(:num)', "{$controller}::delete/$1");
        });
    }

    // Everybody who may see assets can look up their supplier and category
    $routes->get('suppliers/(:num)', 'SupplierController::show/$1', ['filter' => 'perm:suppliers.manage,assets.view']);
    $routes->get('categories/(:num)', 'CategoryController::show/$1', ['filter' => 'perm:categories.manage,assets.view']);

    // Inventory
    $routes->get('asset-lookup', 'AssetController::lookup', ['filter' => 'perm:assets.view,assets.catalogue']);
    $routes->get('catalogue', 'AssetController::catalogue', ['filter' => 'perm:assets.catalogue']);
    $routes->group('assets', ['filter' => 'perm:assets.view'], static function ($routes) {
        $routes->get('/', 'AssetController::index');
        $routes->get('(:num)', 'AssetController::show/$1');
        $routes->get('(:num)/history', 'AssetController::history/$1');
        $routes->get('export/(excel|pdf)', 'AssetController::export/$1');
    });
    $routes->get('asset-history', 'AssetController::history', ['filter' => 'perm:assets.view']);
    $routes->group('assets', ['filter' => 'perm:assets.manage'], static function ($routes) {
        $routes->get('form', 'AssetController::create');
        $routes->post('/', 'AssetController::store');
        $routes->get('(:num)/form', 'AssetController::edit/$1');
        $routes->put('(:num)', 'AssetController::update/$1');
        $routes->post('(:num)/status', 'AssetController::status/$1');
        $routes->patch('(:num)/active', 'AssetController::active/$1');
        $routes->delete('(:num)', 'AssetController::delete/$1');
        $routes->delete('(:num)/files/(:num)', 'AssetController::deleteFile/$1/$2');
    });
    $routes->post('assets/(:num)/dispose', 'AssetController::dispose/$1', ['filter' => 'perm:assets.dispose']);

    // Stock
    $routes->group('stock', ['filter' => 'perm:stock.view,stock.manage'], static function ($routes) {
        $routes->get('/', 'StockController::index');
        $routes->get('items/(:num)', 'StockController::show/$1');
        $routes->get('low', 'StockController::low');
        $routes->get('history', 'StockController::transactions');
        $routes->get('history/(:num)', 'StockController::transaction/$1');
    });
    $routes->group('stock', ['filter' => 'perm:stock.manage'], static function ($routes) {
        $routes->get('items/form', 'StockController::create');
        $routes->post('items', 'StockController::store');
        $routes->get('items/(:num)/form', 'StockController::edit/$1');
        $routes->put('items/(:num)', 'StockController::update/$1');
        $routes->put('items/(:num)/minimum', 'StockController::minimum/$1');
        $routes->get('in/form', 'StockController::in');
        $routes->post('in', 'StockController::saveIn');
        $routes->get('out/form', 'StockController::out');
        $routes->post('out', 'StockController::saveOut');
        $routes->get('adjustment/form', 'StockController::adjust');
        $routes->post('adjustment', 'StockController::saveAdjust');
    });
    $routes->post('stock/history/(:num)/approve', 'StockController::approve/$1', ['filter' => 'perm:stock.approve']);
    $routes->post('stock/history/(:num)/reject', 'StockController::reject/$1', ['filter' => 'perm:stock.approve']);
    $routes->group('purchases', ['filter' => 'perm:stock.view,stock.manage'], static function ($routes) {
        $routes->get('/', 'PurchaseController::index');
        $routes->get('(:num)', 'PurchaseController::show/$1');
    });
    $routes->group('purchases', ['filter' => 'perm:stock.manage'], static function ($routes) {
        $routes->get('form', 'PurchaseController::create');
        $routes->post('/', 'PurchaseController::store');
        $routes->post('(:num)/deliveries', 'PurchaseController::deliver/$1');
        $routes->post('(:num)/cancel', 'PurchaseController::cancel/$1');
    });

    // Requests, allocations, returns: everybody sees their own records here
    $routes->get('equipment-requests', 'EquipmentRequestController::index', ['filter' => 'perm:requests.create,requests.view']);
    $routes->get('equipment-requests/form', 'EquipmentRequestController::create', ['filter' => 'perm:requests.create']);
    $routes->post('equipment-requests', 'EquipmentRequestController::store', ['filter' => 'perm:requests.create']);
    $routes->get('equipment-requests/(:num)', 'EquipmentRequestController::show/$1', ['filter' => 'perm:requests.create,requests.view']);
    $routes->post('equipment-requests/(:num)/start-review', 'EquipmentRequestController::startReview/$1', ['filter' => 'perm:requests.approve']);
    $routes->post('equipment-requests/(:num)/approve', 'EquipmentRequestController::approve/$1', ['filter' => 'perm:requests.approve']);
    $routes->post('equipment-requests/(:num)/reject', 'EquipmentRequestController::reject/$1', ['filter' => 'perm:requests.approve']);
    $routes->post('equipment-requests/(:num)/cancel', 'EquipmentRequestController::cancel/$1', ['filter' => 'perm:requests.create']);
    $routes->get('allocations', 'AllocationController::index', ['filter' => 'perm:requests.create,allocations.view']);
    $routes->get('allocations/form', 'AllocationController::create', ['filter' => 'perm:allocations.manage']);
    $routes->post('allocations', 'AllocationController::store', ['filter' => 'perm:allocations.manage']);
    $routes->get('allocations/(:num)', 'AllocationController::show/$1', ['filter' => 'perm:requests.create,allocations.view']);
    $routes->get('returns', 'ReturnController::index', ['filter' => 'perm:requests.create,allocations.view']);
    $routes->post('returns', 'ReturnController::store', ['filter' => 'perm:requests.create,allocations.manage']);
    $routes->get('returns/(:num)', 'ReturnController::show/$1', ['filter' => 'perm:requests.create,allocations.view']);
    $routes->post('returns/(:num)/inspect', 'ReturnController::inspect/$1', ['filter' => 'perm:allocations.manage']);

    $routes->get('transfers', 'TransferController::index', ['filter' => 'perm:transfers.view']);
    $routes->get('transfers/form', 'TransferController::create', ['filter' => 'perm:transfers.manage']);
    $routes->post('transfers', 'TransferController::store', ['filter' => 'perm:transfers.manage']);
    $routes->get('transfers/(:num)', 'TransferController::show/$1', ['filter' => 'perm:transfers.view']);
    $routes->post('transfers/(:num)/review', 'TransferController::review/$1', ['filter' => 'perm:transfers.manage,transfers.approve,transfers.branch']);
    $routes->post('transfers/(:num)/dispatch', 'TransferController::dispatch/$1', ['filter' => 'perm:transfers.manage']);
    $routes->post('transfers/(:num)/approve', 'TransferController::approve/$1', ['filter' => 'perm:transfers.approve']);
    $routes->post('transfers/(:num)/reject', 'TransferController::reject/$1', ['filter' => 'perm:transfers.approve']);
    $routes->post('transfers/(:num)/receive', 'TransferController::receive/$1', ['filter' => 'perm:transfers.manage,transfers.branch']);
    $routes->post('transfers/(:num)/cancel', 'TransferController::cancel/$1', ['filter' => 'perm:transfers.manage']);

    // Tickets: TicketService decides per ticket who may do what
    $routes->group('tickets', ['filter' => 'perm:tickets.create,tickets.view,tickets.work,tickets.assign,tickets.inventory'], static function ($routes) {
        $routes->get('/', 'TicketController::index');
        $routes->get('(:num)', 'TicketController::show/$1');
        $routes->get('(:num)/form', 'TicketController::edit/$1');
        $routes->put('(:num)', 'TicketController::update/$1');
        $routes->post('(:num)/status', 'TicketController::status/$1');
        $routes->post('(:num)/comments', 'TicketCommentController::store/$1');
        $routes->post('(:num)/files', 'TicketAttachmentController::store/$1');
        $routes->post('(:num)/feedback', 'TicketFeedbackController::store/$1');
    });
    $routes->get('tickets/form', 'TicketController::create', ['filter' => 'perm:tickets.create']);
    $routes->post('tickets', 'TicketController::store', ['filter' => 'perm:tickets.create']);
    $routes->post('tickets/(:num)/assign', 'TicketAssignmentController::assign/$1', ['filter' => 'perm:tickets.assign']);
    $routes->post('tickets/(:num)/plan', 'TicketController::plan/$1', ['filter' => 'perm:tickets.assign']);
    $routes->post('tickets/(:num)/accept', 'TicketAssignmentController::accept/$1', ['filter' => 'perm:tickets.work']);
    $routes->get('ticket-history', 'TicketController::history', ['filter' => 'perm:tickets.view,tickets.assign,tickets.work']);
    $routes->get('ticket-workload', 'TicketAssignmentController::workload', ['filter' => 'perm:tickets.view,tickets.assign']);
    $routes->get('ticket-feedback', 'TicketFeedbackController::index', ['filter' => 'perm:tickets.view,tickets.assign']);
    $routes->post('ticket-feedback/(:num)/withdraw', 'TicketFeedbackController::withdraw/$1', ['filter' => 'perm:tickets.assign']);
    $routes->group('ticket-policies', ['filter' => 'perm:tickets.policies'], static function ($routes) {
        $routes->get('/', 'TicketSlaController::index');
        $routes->put('targets', 'TicketSlaController::savePolicies');
        $routes->put('rules', 'TicketSlaController::saveRules');
        $routes->put('workflow', 'TicketSlaController::saveWorkflow');
        $routes->post('steps', 'TicketSlaController::addStep');
    });

    // Maintenance: each line names who may use it; the services check the single record.
    $see     = ['filter' => 'perm:maintenance.view,maintenance.manage,maintenance.work'];
    $oversee = ['filter' => 'perm:maintenance.view,maintenance.manage'];
    $manage  = ['filter' => 'perm:maintenance.manage'];
    $work    = ['filter' => 'perm:maintenance.manage,maintenance.work'];
    $approve = ['filter' => 'perm:maintenance.approve'];
    $request = ['filter' => 'perm:maintenance.request'];
    $setup   = ['filter' => 'perm:maintenance.settings'];
    $costs   = ['filter' => 'perm:maintenance.costs'];
    $spend   = ['filter' => 'perm:maintenance.manage,maintenance.work,maintenance.approve'];
    $parts   = ['filter' => 'perm:maintenance.manage,maintenance.work,maintenance.parts'];

    $routes->get('maintenance', 'MaintenanceController::index', $see);
    $routes->get('maintenance/history', 'MaintenanceController::history', $see);
    $routes->get('maintenance/calendar', 'MaintenanceScheduleController::calendar', $see);
    $routes->get('maintenance/form', 'MaintenanceController::create', $work);
    $routes->post('maintenance', 'MaintenanceController::store', $work);
    $routes->get('maintenance/(:num)', 'MaintenanceController::show/$1', $see);
    $routes->post('maintenance/(:num)/status', 'MaintenanceController::status/$1', $work);
    $routes->post('maintenance/(:num)/notes', 'MaintenanceController::note/$1', $work);
    $routes->put('maintenance/(:num)', 'MaintenanceAssignmentController::plan/$1', $manage);
    $routes->post('maintenance/(:num)/accept', 'MaintenanceAssignmentController::accept/$1', ['filter' => 'perm:maintenance.work']);
    $routes->get('maintenance/assignments', 'MaintenanceAssignmentController::index', $oversee);
    $routes->post('maintenance/(:num)/report', 'MaintenanceReportController::submit/$1', $work);
    $routes->post('maintenance/(:num)/complete', 'MaintenanceReportController::complete/$1', $approve);
    $routes->post('maintenance/(:num)/return-report', 'MaintenanceReportController::giveBack/$1', $approve);
    $routes->post('maintenance/(:num)/correct', 'MaintenanceReportController::correct/$1', $approve);
    $routes->get('maintenance/settings', 'MaintenanceController::settings', $setup);
    $routes->put('maintenance/settings', 'MaintenanceController::saveSettings', $setup);

    $anyRequest = ['filter' => 'perm:maintenance.request,maintenance.view,maintenance.manage,maintenance.approve'];
    $routes->get('maintenance/requests', 'MaintenanceRequestController::index', $anyRequest);
    $routes->get('maintenance/requests/(:num)', 'MaintenanceRequestController::show/$1', $anyRequest);
    $routes->get('maintenance/requests/form', 'MaintenanceRequestController::create', $request);
    $routes->post('maintenance/requests', 'MaintenanceRequestController::store', $request);
    $routes->get('maintenance/requests/(:num)/form', 'MaintenanceRequestController::edit/$1', $request);
    $routes->put('maintenance/requests/(:num)', 'MaintenanceRequestController::update/$1', $request);
    $routes->post('maintenance/requests/(:num)/cancel', 'MaintenanceRequestController::cancel/$1', $request);
    $routes->post('maintenance/requests/(:num)/comments', 'MaintenanceRequestController::comment/$1', ['filter' => 'perm:maintenance.request,maintenance.manage,maintenance.approve']);
    $routes->post('maintenance/requests/(:num)/start-review', 'MaintenanceRequestController::startReview/$1', $approve);
    $routes->post('maintenance/requests/(:num)/approve', 'MaintenanceRequestController::approve/$1', $approve);
    $routes->post('maintenance/requests/(:num)/reject', 'MaintenanceRequestController::reject/$1', $approve);

    $routes->get('maintenance/schedules', 'MaintenanceScheduleController::index', $oversee);
    $routes->get('maintenance/schedules/(:num)', 'MaintenanceScheduleController::show/$1', $oversee);
    $routes->get('maintenance/schedules/form', 'MaintenanceScheduleController::create', $manage);
    $routes->post('maintenance/schedules', 'MaintenanceScheduleController::store', $manage);
    $routes->post('maintenance/schedules/generate', 'MaintenanceScheduleController::generate', $manage);
    $routes->get('maintenance/schedules/(:num)/form', 'MaintenanceScheduleController::edit/$1', $manage);
    $routes->put('maintenance/schedules/(:num)', 'MaintenanceScheduleController::update/$1', $manage);
    $routes->post('maintenance/schedules/(:num)/status', 'MaintenanceScheduleController::status/$1', $manage);

    $routes->get('maintenance/work-orders', 'WorkOrderController::index', $see);
    $routes->get('maintenance/work-orders/(:num)', 'WorkOrderController::show/$1', $see);
    $routes->get('maintenance/work-orders/(:num)/print', 'WorkOrderController::printed/$1', $see);
    $routes->post('maintenance/(:num)/work-order', 'WorkOrderController::store/$1', $manage);
    $routes->put('maintenance/work-orders/(:num)', 'WorkOrderController::update/$1', $manage);
    $routes->post('maintenance/work-orders/(:num)/approve', 'WorkOrderController::approve/$1', $approve);

    $routes->get('maintenance/inspections', 'MaintenanceInspectionController::index', $see);
    $routes->get('maintenance/inspections/(:num)', 'MaintenanceInspectionController::show/$1', $see);
    $routes->post('maintenance/(:num)/inspections', 'MaintenanceInspectionController::attach/$1', $work);
    $routes->put('maintenance/inspections/(:num)', 'MaintenanceInspectionController::record/$1', $work);
    $routes->post('maintenance/inspections/(:num)/follow-up', 'MaintenanceInspectionController::followUp/$1', $work);

    $routes->get('maintenance/checklists', 'MaintenanceChecklistController::index', $setup);
    $routes->get('maintenance/checklists/form', 'MaintenanceChecklistController::create', $setup);
    $routes->post('maintenance/checklists', 'MaintenanceChecklistController::store', $setup);
    $routes->get('maintenance/checklists/(:num)/form', 'MaintenanceChecklistController::edit/$1', $setup);
    $routes->put('maintenance/checklists/(:num)', 'MaintenanceChecklistController::update/$1', $setup);
    $routes->patch('maintenance/checklists/(:num)/status', 'MaintenanceChecklistController::status/$1', $setup);

    $routes->get('maintenance/parts', 'SparePartUsageController::index', $see);
    $routes->post('maintenance/(:num)/parts', 'SparePartUsageController::store/$1', $parts);
    $routes->post('maintenance/parts/(:num)/return', 'SparePartUsageController::giveBack/$1', $parts);

    $routes->get('maintenance/expenses', 'MaintenanceExpenseController::index', $costs);
    $routes->post('maintenance/(:num)/expenses', 'MaintenanceExpenseController::store/$1', $spend);
    $routes->get('maintenance/expenses/(:num)/form', 'MaintenanceExpenseController::edit/$1', $spend);
    $routes->put('maintenance/expenses/(:num)', 'MaintenanceExpenseController::update/$1', $spend);
    $routes->post('maintenance/expenses/(:num)/void', 'MaintenanceExpenseController::void/$1', $spend);

    // Reports: ReportController checks the permission of the chosen report
    $routes->get('reports', 'ReportController::index');
    $routes->get('reports/([a-z-]+)', 'ReportController::show/$1');
    $routes->get('reports/([a-z-]+)/(pdf|excel|csv|print)', 'ReportController::export/$1/$2');

    $routes->get('audit-logs', 'AuditLogController::index', ['filter' => 'perm:audit.view']);
    $routes->get('settings', 'SettingsController::index', ['filter' => 'perm:settings.manage']);
    $routes->put('settings', 'SettingsController::save', ['filter' => 'perm:settings.manage']);
});
