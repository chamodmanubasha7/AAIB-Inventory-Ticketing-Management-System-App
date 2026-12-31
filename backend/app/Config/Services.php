<?php

namespace Config;

use CodeIgniter\Config\BaseService;

/**
 * Services Configuration file.
 *
 * Services are simply other classes/libraries that the system uses
 * to do its job. This is used by CodeIgniter to allow the core of the
 * framework to be swapped out easily without affecting the usage within
 * the rest of your application.
 *
 * This file holds any application-specific services, or service overrides
 * that you might need. An example has been included with the general
 * method format you should use for your service methods. For more examples,
 * see the core Services file at system/Config/Services.php.
 */
class Services extends BaseService
{
    /*
     * public static function example($getShared = true)
     * {
     *     if ($getShared) {
     *         return static::getSharedInstance('example');
     *     }
     *
     *     return new \CodeIgniter\Example();
     * }
     */

    /*
     * Application services. Shared, so each request loads settings and permissions once.
     */
    public static function settings(bool $getShared = true): \App\Services\SettingsService
    {
        return $getShared ? static::getSharedInstance('settings') : new \App\Services\SettingsService();
    }

    public static function audit(bool $getShared = true): \App\Services\AuditService
    {
        return $getShared ? static::getSharedInstance('audit') : new \App\Services\AuditService();
    }

    public static function notifier(bool $getShared = true): \App\Services\NotificationService
    {
        return $getShared ? static::getSharedInstance('notifier') : new \App\Services\NotificationService();
    }

    public static function mailer(bool $getShared = true): \App\Services\EmailNotificationService
    {
        return $getShared ? static::getSharedInstance('mailer') : new \App\Services\EmailNotificationService();
    }

    public static function push(bool $getShared = true): \App\Services\PushNotificationService
    {
        return $getShared ? static::getSharedInstance('push') : new \App\Services\PushNotificationService();
    }

    public static function mobileDevices(bool $getShared = true): \App\Services\MobileDeviceService
    {
        return $getShared ? static::getSharedInstance('mobileDevices') : new \App\Services\MobileDeviceService();
    }

    public static function backup(bool $getShared = true): \App\Services\BackupService
    {
        return $getShared ? static::getSharedInstance('backup') : new \App\Services\BackupService();
    }

    public static function scheduler(bool $getShared = true): \App\Services\SchedulerService
    {
        return $getShared ? static::getSharedInstance('scheduler') : new \App\Services\SchedulerService();
    }

    public static function analytics(bool $getShared = true): \App\Services\AnalyticsService
    {
        return $getShared ? static::getSharedInstance('analytics') : new \App\Services\AnalyticsService();
    }

    public static function auth(bool $getShared = true): \App\Services\AuthService
    {
        return $getShared ? static::getSharedInstance('auth') : new \App\Services\AuthService();
    }

    public static function uploads(bool $getShared = true): \App\Services\UploadService
    {
        return $getShared ? static::getSharedInstance('uploads') : new \App\Services\UploadService();
    }

    public static function assets(bool $getShared = true): \App\Services\AssetService
    {
        return $getShared ? static::getSharedInstance('assets') : new \App\Services\AssetService();
    }

    public static function stock(bool $getShared = true): \App\Services\StockService
    {
        return $getShared ? static::getSharedInstance('stock') : new \App\Services\StockService();
    }

    public static function allocations(bool $getShared = true): \App\Services\AllocationService
    {
        return $getShared ? static::getSharedInstance('allocations') : new \App\Services\AllocationService();
    }

    public static function transfers(bool $getShared = true): \App\Services\TransferService
    {
        return $getShared ? static::getSharedInstance('transfers') : new \App\Services\TransferService();
    }

    public static function tickets(bool $getShared = true): \App\Services\TicketService
    {
        return $getShared ? static::getSharedInstance('tickets') : new \App\Services\TicketService();
    }

    public static function sla(bool $getShared = true): \App\Services\SlaService
    {
        return $getShared ? static::getSharedInstance('sla') : new \App\Services\SlaService();
    }

    public static function ticketWorkflow(bool $getShared = true): \App\Services\TicketWorkflowService
    {
        return $getShared ? static::getSharedInstance('ticketWorkflow') : new \App\Services\TicketWorkflowService();
    }

    public static function ticketDashboard(bool $getShared = true): \App\Services\TicketDashboardService
    {
        return $getShared ? static::getSharedInstance('ticketDashboard') : new \App\Services\TicketDashboardService();
    }

    public static function maintenance(bool $getShared = true): \App\Services\MaintenanceService
    {
        return $getShared ? static::getSharedInstance('maintenance') : new \App\Services\MaintenanceService();
    }

    public static function maintenanceRequests(bool $getShared = true): \App\Services\MaintenanceRequestService
    {
        return $getShared ? static::getSharedInstance('maintenanceRequests') : new \App\Services\MaintenanceRequestService();
    }

    public static function maintenanceSchedules(bool $getShared = true): \App\Services\MaintenanceScheduleService
    {
        return $getShared ? static::getSharedInstance('maintenanceSchedules') : new \App\Services\MaintenanceScheduleService();
    }

    public static function inspections(bool $getShared = true): \App\Services\InspectionService
    {
        return $getShared ? static::getSharedInstance('inspections') : new \App\Services\InspectionService();
    }

    public static function maintenanceCosts(bool $getShared = true): \App\Services\MaintenanceCostService
    {
        return $getShared ? static::getSharedInstance('maintenanceCosts') : new \App\Services\MaintenanceCostService();
    }

    public static function workOrders(bool $getShared = true): \App\Services\WorkOrderService
    {
        return $getShared ? static::getSharedInstance('workOrders') : new \App\Services\WorkOrderService();
    }

    public static function maintenanceDashboard(bool $getShared = true): \App\Services\MaintenanceDashboardService
    {
        return $getShared ? static::getSharedInstance('maintenanceDashboard') : new \App\Services\MaintenanceDashboardService();
    }

    public static function reports(bool $getShared = true): \App\Services\ReportService
    {
        return $getShared ? static::getSharedInstance('reports') : new \App\Services\ReportService();
    }

    public static function inventory(bool $getShared = true): \App\Services\InventoryDashboardService
    {
        return $getShared ? static::getSharedInstance('inventory') : new \App\Services\InventoryDashboardService();
    }

    public static function export(bool $getShared = true): \App\Services\ExportService
    {
        return $getShared ? static::getSharedInstance('export') : new \App\Services\ExportService();
    }
}
