<?php

namespace App\Services;

/**
 * Regular work that nobody has to start: reminders, warnings, due maintenance, e-mails.
 *
 * "php spark aaib:schedule" runs every minute in the app container and does whatever is due. It may be
 * started as often as you like: a lock keeps two runs apart, and each job remembers what it already did.
 */
class SchedulerService extends BaseService
{
    /** job => [name, setting with the interval in minutes] */
    public const JOBS = [
        'maintenance_create' => ['Create due maintenance jobs', 'schedule_maintenance_create'],
        'maintenance'        => ['Maintenance reminders', 'schedule_maintenance'],
        'tickets'            => ['Ticket due dates', 'schedule_tickets'],
        'low_stock'          => ['Low-stock warnings', 'schedule_low_stock'],
        'warranty'           => ['Warranty reminders', 'schedule_warranty'],
        'emails'             => ['Send e-mails', 'schedule_emails'],
        'push'               => ['Send push messages to phones', 'schedule_push'],
        'cleanup'            => ['Remove old notifications and logs', 'schedule_cleanup'],
        'backup'             => ['Back up the database and files', 'schedule_backup'],
    ];

    private const KEEP_LOG_DAYS = 60;

    /** Selectable intervals in minutes */
    public const INTERVALS = ['0' => 'Never', '1' => 'Every minute', '5' => 'Every 5 minutes', '15' => 'Every 15 minutes', '60' => 'Every hour', '360' => 'Every 6 hours', '1440' => 'Once a day'];

    /**
     * @param bool $all also jobs that are not due yet
     *
     * @return array<string,string>|null result of each job that ran; NULL when another run is still busy
     */
    public function run(bool $all = false, string $source = 'scheduler'): ?array
    {
        $lock = 'aaib_schedule_' . $this->db->getDatabase();
        if ((int) $this->db->query('SELECT GET_LOCK(?, 0) AS got', [$lock])->getRow()->got !== 1) {
            return null;
        }
        try {
            // Nobody else is running, so an open line belongs to a run that was interrupted.
            $this->db->table('scheduled_notification_logs')->where('status', 'running')->update(['status' => 'failed', 'finished_at' => $this->now(), 'message' => 'Interrupted']);
            $last = $this->lastRuns();
            $out  = [];
            foreach (self::JOBS as $job => [, $setting]) {
                $every = (int) service('settings')->get($setting);
                // Half a minute of tolerance, because the runs do not start on the exact second
                if ($all || ($every > 0 && (! isset($last[$job]) || strtotime($last[$job]['finished_at']) <= time() - $every * 60 + 30))) {
                    $out[$job] = $this->execute($job, $source, $last[$job] ?? null);
                }
            }

            return $out;
        } finally {
            $this->db->query('SELECT RELEASE_LOCK(?)', [$lock]);
        }
    }

    private function execute(string $job, string $source, ?array $last): string
    {
        $id = $this->insert('scheduled_notification_logs', ['job' => $job, 'source' => $source, 'started_at' => $this->now()]);
        try {
            [$items, $text] = $this->perform($job);
        } catch (\Throwable $e) {
            log_message('error', "Scheduled job {$job}: " . $e);
            $this->update('scheduled_notification_logs', $id, ['status' => 'failed', 'finished_at' => $this->now(), 'message' => mb_substr($e->getMessage(), 0, 500)]);
            service('notifier')->send(service('notifier')->holders('settings.manage'), 'system_alert', 'Automatic job failed', self::JOBS[$job][0] . '. It runs again at the next time; see the job history.', 'notification-settings?view=jobs', true, "job_failed:{$job}:" . date('Y-m-d'));

            return 'failed: ' . $e->getMessage();
        }
        if ($items === 0 && $last && $last['status'] === 'completed' && (int) $last['items'] === 0 && $last['source'] === $source && $last['message'] === $text) {
            // Nothing happened, as the last time: one line for all of these runs keeps the history short
            $this->db->table('scheduled_notification_logs')->where('id', $id)->delete();
            $this->update('scheduled_notification_logs', (int) $last['id'], ['finished_at' => $this->now(), 'runs' => $last['runs'] + 1]);
        } else {
            $this->update('scheduled_notification_logs', $id, ['status' => 'completed', 'finished_at' => $this->now(), 'items' => $items, 'message' => $text]);
        }

        return $items . ($text ? " ({$text})" : '');
    }

    /** @return array{0:int,1:?string} number of things done, and a remark */
    protected function perform(string $job): array
    {
        switch ($job) {
            case 'maintenance_create': return [service('maintenanceSchedules')->generateDue(), null];
            case 'maintenance':        return [service('maintenance')->sendReminders(), null];
            case 'tickets':            return [service('sla')->sendReminders(), null];
            case 'low_stock':          return [service('stock')->sendLowStockWarnings(), null];
            case 'warranty':           return [service('assets')->sendWarrantyReminders(), null];
            case 'push':
                if ($problem = service('push')->problem()) {
                    return [0, $problem];
                }
                [$sent, $failed] = service('push')->deliverQueued();

                return [$sent, $failed ? "{$failed} failed" : null];
            case 'cleanup':
                service('auth')->deleteExpiredTokens();
                $this->deleteOldLogs();

                return [service('notifier')->cleanUp(), null];
            case 'backup':
                $b = service('backup')->create(true);
                service('backup')->cleanUp();

                return [1, "{$b['tables']} tables, " . number_format($b['bytes'] / 1024) . ' KB'];
            default:
                if (service('settings')->get('email_enabled') !== '1') {
                    return [0, 'E-mail is switched off'];
                }
                if ($problem = service('mailer')->problem()) {
                    return [0, $problem];
                }
                [$sent, $failed] = service('mailer')->deliverQueued();

                return [$sent, $failed ? "{$failed} failed" : null];
        }
    }

    /** The application writes one log file a day. */
    private function deleteOldLogs(): void
    {
        foreach (glob(WRITEPATH . 'logs/log-*.log') as $file) {
            if (filemtime($file) < time() - self::KEEP_LOG_DAYS * DAY) {
                unlink($file);
            }
        }
    }

    /** Latest history line of every job */
    public function lastRuns(): array
    {
        return array_column($this->db->query('SELECT l.* FROM scheduled_notification_logs l JOIN (SELECT MAX(id) id FROM scheduled_notification_logs GROUP BY job) x ON x.id = l.id')->getResultArray(), null, 'job');
    }

    /** Time of the last automatic run, whatever job it was */
    public function lastSeen(): ?string
    {
        return $this->db->table('scheduled_notification_logs')->selectMax('finished_at', 't')->where('source', 'scheduler')->get()->getRow()->t;
    }

    /** TRUE when jobs should have run by now but did not. $seen comes from lastSeen(). */
    public function isLate(?string $seen): bool
    {
        $every = array_filter(array_map(static fn ($j) => (int) service('settings')->get($j[1]), self::JOBS));

        return $every && (! $seen || strtotime($seen) < time() - 60 * max(10, 3 * min($every)));
    }
}
