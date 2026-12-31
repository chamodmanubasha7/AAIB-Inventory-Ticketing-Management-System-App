<?php

namespace App\Services;

/** Notifications inside the application. EmailNotificationService sends the copies by e-mail. */
class NotificationService extends BaseService
{
    /** key => [name, icon] */
    public const CATEGORIES = [
        'inventory' => ['Inventory', 'box-seam'], 'tickets' => ['Tickets', 'ticket-detailed'], 'maintenance' => ['Maintenance', 'tools'],
        'account' => ['Account', 'person-badge'], 'system' => ['System', 'megaphone'],
    ];

    public static function categoryOf(string $type): string
    {
        return match (true) {
            str_starts_with($type, 'ticket')                                              => 'tickets',
            str_starts_with($type, 'maintenance'), str_starts_with($type, 'work_order')   => 'maintenance',
            str_starts_with($type, 'account')                                             => 'account',
            str_starts_with($type, 'system'), $type === 'announcement'                    => 'system',
            default                                                                       => 'inventory',
        };
    }

    /**
     * @param iterable<int|string|null> $userIds duplicates, blanks and the acting user are skipped
     * @param string|null $event names the event; a person is told about the same event only once
     *
     * @return int number of new notifications
     */
    public function send(iterable $userIds, string $type, string $title, string $message, ?string $link = null, bool $includeSelf = false, ?string $event = null): int
    {
        $ids = [];
        foreach ($userIds as $id) {
            if ($id && ($includeSelf || (int) $id !== $this->userId())) {
                $ids[(int) $id] = true;
            }
        }
        if (! $ids) {
            return 0;
        }
        $category = self::categoryOf($type);
        $mailTo   = $this->wantEmail(array_keys($ids), $type, $category);
        $pushTo   = service('push')->reachable(array_keys($ids));
        $rows     = [];
        foreach (array_keys($ids) as $id) {
            $rows[] = [
                'user_id' => $id, 'type' => $type, 'category' => $category, 'title' => mb_substr($title, 0, 150), 'message' => mb_substr($message, 0, 500),
                'link' => $link, 'event_key' => $event, 'email_status' => isset($mailTo[$id]) ? 'queued' : 'none', 'push_status' => isset($pushTo[$id]) ? 'queued' : 'none', 'created_at' => $this->now(),
            ];
        }

        return (int) $this->db->table('notifications')->ignore($event !== null)->insertBatch($rows);
    }

    /** People who also get this by e-mail. A problem with the mail server is never announced through the mail server. */
    private function wantEmail(array $ids, string $type, string $category): array
    {
        if ($type === 'system_alert' || ! service('mailer')->ready()) {
            return [];
        }
        $off = array_column($this->db->table('notification_preferences')->select('user_id')->whereIn('user_id', $ids)->where(['category' => $category, 'email' => 0])->get()->getResultArray(), 'user_id');

        return array_flip(array_diff($ids, array_map('intval', $off)));
    }

    /** Active users holding a permission who may see records of the given branch. */
    public function holders(string $permission, ?int $branchId = null): array
    {
        $sql = "SELECT u.id FROM users u
                JOIN role_permissions rp ON rp.role_id = u.role_id
                JOIN permissions p ON p.id = rp.permission_id AND p.slug = ?
                WHERE u.status = 'active'";
        $args = [$permission];
        if ($branchId !== null) {
            $sql .= " AND (u.branch_id = ? OR EXISTS (SELECT 1 FROM role_permissions r2 JOIN permissions p2 ON p2.id = r2.permission_id
                      WHERE r2.role_id = u.role_id AND p2.slug = 'scope.all_branches'))";
            $args[] = $branchId;
        }

        return array_column($this->db->query($sql, $args)->getResultArray(), 'id');
    }

    /** Holders who are responsible for this one branch only, such as its manager. */
    public function localHolders(string $permission, int $branchId): array
    {
        return array_diff($this->holders($permission, $branchId), $this->holders('scope.all_branches'));
    }

    /** Unread notifications of the signed-in user by category. */
    public function summary(): array
    {
        $n = array_column($this->db->table('notifications')->select('category, COUNT(*) n', false)->where(['user_id' => $this->userId(), 'read_at' => null, 'archived_at' => null])->groupBy('category')->get()->getResultArray(), 'n', 'category');

        return array_map(static fn ($k) => (int) ($n[$k] ?? 0), array_combine(array_keys(self::CATEGORIES), array_keys(self::CATEGORIES)));
    }

    /** Changes one notification, or all visible ones, of the signed-in user. */
    public function mark(string $action, ?int $id = null): void
    {
        [$changes, $where] = match ($action) {
            'read'    => [['read_at' => $this->now()], ['read_at' => null]],
            'unread'  => [['read_at' => null], []],
            'archive' => [['archived_at' => $this->now()], ['archived_at' => null]],
            'restore' => [['archived_at' => null], []],
        };
        $this->db->table('notifications')->where(['user_id' => $this->userId()] + ($id ? ['id' => $id] : ['archived_at' => null]) + $where)->update($changes);
    }

    /** Announces a message of the administration. A user who sees one branch can only reach that branch. */
    public function announce(string $title, string $message, ?int $branchId, ?int $roleId): int
    {
        $branchId = service('auth')->branchScope() ?? $branchId;
        $b        = $this->db->table('users')->select('id')->where('status', 'active');
        foreach (array_filter(['branch_id' => $branchId, 'role_id' => $roleId]) as $column => $value) {
            $b->where($column, $value);
        }
        $ids = array_column($b->get()->getResultArray(), 'id');
        if (! $ids) {
            $this->fail('Nobody belongs to this selection.');
        }

        return $this->transaction(function () use ($ids, $title, $message, $branchId, $roleId) {
            $n    = $this->send($ids, 'announcement', $title, $message, null, true);
            $name = fn (string $table, ?int $id) => $id ? $this->db->table($table)->where('id', $id)->get()->getRow()->name : 'All';
            service('audit')->log('announcement_sent', 'notifications', null, $title, null, ['title' => $title, 'message' => $message, 'branch' => $name('branches', $branchId), 'role' => $name('roles', $roleId), 'recipients' => $n]);

            return $n;
        });
    }

    /** Archived and read notifications older than the retention period are removed. Unread ones stay. */
    public function cleanUp(): int
    {
        $before = date('Y-m-d H:i:s', strtotime('-' . max(30, (int) service('settings')->get('notification_retention_days')) . ' days'));
        $this->db->table('notifications')->where('created_at <', $before)->where('(read_at IS NOT NULL OR archived_at IS NOT NULL)', null, false)->where('email_status !=', 'queued')->where('push_status !=', 'queued')->delete();
        $n = $this->db->affectedRows();
        $this->db->table('notification_logs')->where('created_at <', $before)->delete();
        $this->db->table('scheduled_notification_logs')->where('started_at <', $before)->where('finished_at <', $before)->delete();

        return $n;
    }
}
