<?php

namespace App\Services;

class SettingsService extends BaseService
{
    public const DEFAULTS = [
        'org_name'                  => 'Agriculture and Agrarian Insurance Board',
        'org_short_name'            => 'AAIB',
        'system_name'               => 'AAIB Inventory & Ticketing Management System',
        'org_address'               => '',
        'org_phone'                 => '',
        'org_email'                 => '',
        'logo_file'                 => '',
        'items_per_page'            => '15',
        'ticket_reopen_days'        => '14',
        'ticket_reminder_hours'     => '24',
        'ticket_feedback_scale'     => '5',
        'sla_calendar'              => 'always', // or "working": only working hours count
        'sla_days'                  => '',       // 1 = Monday ... 7 = Sunday
        'sla_start'                 => '',
        'sla_end'                   => '',
        'sla_holidays'              => '',       // dates, one per line
        'stock_approval'            => 'adjustments',
        'stock_alerts_enabled'      => '1',
        'stock_default_minimum'     => '5',
        'email_enabled'             => '0',
        'currency'                  => 'LKR',
        'maintenance_reminder_days' => '7',
        'maintenance_job_limit'     => '5',      // open jobs from which a technician counts as fully booked
        'maintenance_follow_up'     => 'manual', // failed inspection: manual, request or ticket
        'maintenance_follow_up_category' => '',  // ticket category for the choice "ticket"
        'warranty_reminder_days'    => '30',
        'notification_retention_days' => '365',  // read or archived notifications are removed after this time
        // Minutes between two runs of an automatic job, 0 = never (see SchedulerService)
        'schedule_maintenance_create' => '60',
        'schedule_maintenance'        => '60',
        'schedule_tickets'            => '15',
        'schedule_low_stock'          => '60',
        'schedule_warranty'           => '1440',
        'schedule_emails'             => '1',
        'schedule_push'               => '1',
        'schedule_cleanup'            => '1440',
        'schedule_backup'             => '1440',
        'backup_keep_days'            => '14',   // automatic backups are removed after this time
    ];

    private ?array $values = null;

    public function get(string $key): string
    {
        $this->values ??= array_column($this->db->table('system_settings')->get()->getResultArray(), 'setting_value', 'setting_key');

        return (string) ($this->values[$key] ?? self::DEFAULTS[$key] ?? '');
    }

    /** @param array<string,string> $values */
    public function save(array $values): void
    {
        $old = $new = [];
        $this->transaction(function () use ($values, &$old, &$new) {
            foreach (array_intersect_key($values, self::DEFAULTS) as $key => $value) {
                if ($this->get($key) === (string) $value) {
                    continue;
                }
                $old[$key] = $this->get($key);
                $new[$key] = (string) $value;
                $this->db->table('system_settings')->replace([
                    'setting_key' => $key, 'setting_value' => (string) $value, 'updated_by' => $this->userId() ?: null, 'updated_at' => $this->now(),
                ]);
            }
            if ($new) {
                service('audit')->log('settings_updated', 'settings', null, 'System settings changed', $old, $new);
            }
        });
        $this->values = null;
    }
}
