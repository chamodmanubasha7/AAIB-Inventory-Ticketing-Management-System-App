<?php

namespace App\Services;

use CodeIgniter\Email\Email;

/** Sends notifications by e-mail: templates, delivery, retries and the delivery log. */
class EmailNotificationService extends BaseService
{
    /** Minutes to wait after each failed attempt. After the last one the message counts as failed. */
    private const RETRY_AFTER = [5, 30, 120, 720];

    /** What can stand in a template: placeholder => meaning */
    public const PLACEHOLDERS = [
        'name' => 'Name of the recipient', 'title' => 'Title of the notification', 'message' => 'Text of the notification', 'reference' => 'Number of the record, such as TKT-2026-00012',
        'link' => 'Address of the page', 'date' => 'Date and time of the event', 'organisation' => 'Name of the organisation', 'system' => 'Name of this system',
    ];

    /** slug => [name, subject, text, notification types]; "general" is used for every other type */
    public const TEMPLATES = [
        'account_created'       => ['Account creation', 'Your account in {system}', "Dear {name},\n\nAn account was created for you in {system}.\n\n{message}", ['account_created']],
        'password_reset'        => ['Password reset', 'Reset your password', "Dear {name},\n\nUse the button below to choose a new password. {message}\n\nIf you did not ask for this, ignore this message.", []],
        'request_decision'      => ['Equipment request approved or rejected', '{title}', "Dear {name},\n\nThere is a decision about your equipment request.\n\n{message}", ['request_approved', 'request_rejected']],
        'ticket_created'        => ['Ticket creation', '{title}', "Dear {name},\n\nA support ticket was created.\n\n{message}", ['ticket_created']],
        'ticket_assigned'       => ['Ticket assignment', '{title}', "Dear {name},\n\n{message}", ['ticket_assigned', 'ticket_reassigned']],
        'ticket_status'         => ['Ticket status changes', '{title}', "Dear {name},\n\nThe status of a ticket has changed.\n\n{message}", ['ticket_status', 'ticket_resolved', 'ticket_closed', 'ticket_reopened', 'ticket_information', 'ticket_rejected']],
        'maintenance_scheduled' => ['Maintenance scheduling', '{title}', "Dear {name},\n\n{message}", ['maintenance_assigned', 'maintenance_rescheduled', 'maintenance_reassigned', 'maintenance_schedule']],
        'maintenance_reminder'  => ['Maintenance reminders', '{title}: {reference}', "Dear {name},\n\nThis is a reminder about planned maintenance.\n\n{message}", ['maintenance_upcoming', 'maintenance_overdue']],
        'critical_alert'        => ['Critical alerts', 'Attention: {title}', "Dear {name},\n\nThis needs your attention:\n\n{message}", ['ticket_critical', 'ticket_overdue', 'ticket_response_late', 'maintenance_emergency', 'maintenance_inspection_failed', 'low_stock']],
        'general'               => ['All other notifications', '{title}', "Dear {name},\n\n{message}", []],
    ];

    /** Text of these stays inside the application, where the permission of the reader is checked. */
    public const CONFIDENTIAL = ['ticket_note' => 'Sign in to read the internal note.'];

    public static function templateOf(string $type): string
    {
        foreach (self::TEMPLATES as $slug => [, , , $types]) {
            if (in_array($type, $types, true)) {
                return $slug;
            }
        }

        return 'general';
    }

    /** Explains what is missing in the .env file, or NULL when messages can be sent. */
    public function problem(): ?string
    {
        $c = config('Email');

        return match (true) {
            $c->fromEmail === ''                                 => 'No sender address: set email.fromEmail in the .env file.',
            $c->protocol !== 'smtp'                              => 'Set email.protocol = smtp in the .env file. The container has no mail program of its own.',
            $c->SMTPHost === ''                                  => 'No mail server: set email.SMTPHost in the .env file.',
            default                                              => null,
        };
    }

    /** Switched on in the settings and possible */
    public function ready(): bool
    {
        return service('settings')->get('email_enabled') === '1' && $this->problem() === null;
    }

    /** @return array{subject:string,body:string,changed:bool} */
    public function template(string $slug): array
    {
        $row = $this->db->table('notification_templates')->where('slug', $slug)->get()->getRowArray();
        [, $subject, $body] = self::TEMPLATES[$slug];

        return $row ? ['subject' => $row['subject'], 'body' => $row['body'], 'changed' => true] : ['subject' => $subject, 'body' => $body, 'changed' => false];
    }

    public function saveTemplate(string $slug, string $subject, string $body): void
    {
        preg_match_all('/\{([^{}\s]*)\}/', $subject . ' ' . $body, $m);
        if ($unknown = array_diff($m[1], array_keys(self::PLACEHOLDERS))) {
            $this->fail('Unknown placeholder: {' . implode('}, {', $unknown) . '}.');
        }
        if (preg_match('/[\r\n]/', $subject)) {
            $this->fail('The subject must be a single line.');
        }
        $this->transaction(function () use ($slug, $subject, $body) {
            $old = $this->template($slug);
            $this->db->table('notification_templates')->replace(['slug' => $slug, 'subject' => $subject, 'body' => $body, 'updated_by' => $this->userId() ?: null, 'updated_at' => $this->now()]);
            service('audit')->log('email_template_updated', 'settings', null, self::TEMPLATES[$slug][0], ['subject' => $old['subject'], 'body' => $old['body']], ['subject' => $subject, 'body' => $body]);
        });
    }

    public function resetTemplate(string $slug): void
    {
        $this->db->table('notification_templates')->where('slug', $slug)->delete();
        service('audit')->log('email_template_reset', 'settings', null, self::TEMPLATES[$slug][0]);
    }

    /** @return array{0:string,1:string,2:string} subject, HTML and plain text */
    public function render(string $slug, array $values): array
    {
        $t       = $this->template($slug);
        $values += ['organisation' => setting('org_name'), 'system' => setting('system_name'), 'date' => fmt_datetime($this->now()), 'link' => '', 'reference' => ''];
        // One pass, so that braces inside a value are not replaced again
        $fill    = static fn (string $text) => preg_replace_callback('/\{(\w+)\}/', static fn ($m) => (string) ($values[$m[1]] ?? ''), $text);
        $subject = trim(rtrim(preg_replace('/\s+/', ' ', $fill($t['subject'])), ': '));
        $text    = trim($fill($t['body']));

        return [$subject, view('emails/message', ['subject' => $subject, 'text' => $text, 'link' => $values['link'], 'reference' => $values['reference'], 'date' => $values['date'], 'button' => $slug === 'password_reset' ? 'Choose a new password' : 'Open in the system'], ['saveData' => false]),
            $text . ($values['link'] ? "\n\n" . $values['link'] : '') . "\n\n" . $values['organisation'] . "\n" . $values['system']];
    }

    /** Sends one message now and records the result. */
    public function sendTemplate(string $slug, array $user, array $values, ?int $notificationId = null): bool
    {
        [$subject, $html, $text] = $this->render($slug, $values + ['name' => $user['full_name']]);
        $error = $this->problem();
        try {
            if ($error === null) {
                $mail = $this->transport();
                $mail->initialize(['mailType' => 'html', 'charset' => 'UTF-8', 'wordWrap' => false, 'CRLF' => "\r\n", 'newline' => "\r\n"]);
                $c = config('Email');
                $mail->setFrom($c->fromEmail, $c->fromName ?: setting('org_short_name'));
                $mail->setTo($user['email'])->setSubject($subject)->setMessage($html)->setAltMessage($text);
                $error = $mail->send(false) ? null : $this->clean($mail->printDebugger([]) ?: 'The mail server did not accept the message.');
            }
        } catch (\Throwable $e) {
            $error = $this->clean($e->getMessage());
        }
        if ($error !== null) {
            log_message('error', 'E-mail could not be sent: ' . $error);
        }
        $this->insert('notification_logs', [
            'notification_id' => $notificationId, 'user_id' => $user['id'] ?? null, 'recipient' => $user['email'], 'template' => $slug, 'subject' => mb_substr($subject, 0, 200),
            'status' => $error === null ? 'sent' : 'failed', 'error' => $error, 'created_at' => $this->now(),
        ]);

        return $error === null;
    }

    protected function transport(): Email
    {
        return service('email', null, false);
    }

    /** Error text for the log, without the account of the mail server */
    private function clean(string $text): string
    {
        $c = config('Email');

        return mb_substr(trim(preg_replace('/\s+/', ' ', str_replace(array_filter([$c->SMTPPass, base64_encode($c->SMTPPass), $c->SMTPUser, base64_encode($c->SMTPUser)], 'strlen'), '***', html_entity_decode(strip_tags($text))))), 0, 500);
    }

    /**
     * Sends what is waiting; called by the scheduler, so that page requests never wait for the mail server.
     *
     * @return array{0:int,1:int} sent and failed
     */
    public function deliverQueued(int $limit = 100): array
    {
        if (! $this->ready()) {
            return [0, 0];
        }
        $rows = $this->db->table('notifications n')->select('n.*, u.id uid, u.email, u.full_name, u.status user_status')->join('users u', 'u.id = n.user_id')
            ->where('n.email_status', 'queued')->groupStart()->where('n.email_next_at', null)->orWhere('n.email_next_at <=', $this->now())->groupEnd()->orderBy('n.id')->limit($limit)->get()->getResultArray();
        $sent = $failed = 0;
        foreach ($rows as $n) {
            if ($n['user_status'] !== 'active' && $n['type'] !== 'account_deactivated') {
                $this->update('notifications', (int) $n['id'], ['email_status' => 'none']);

                continue;
            }
            // The attempt is counted first: if the program stops now, the message waits instead of being sent in a loop.
            $try  = (int) $n['email_attempts'];
            $wait = self::RETRY_AFTER[$try] ?? null;
            $this->update('notifications', (int) $n['id'], ['email_attempts' => $try + 1, 'email_next_at' => date('Y-m-d H:i:s', time() + 60 * ($wait ?? 720))]);
            $message = self::CONFIDENTIAL[$n['type']] ?? $n['message'];
            preg_match('/\b[A-Z][A-Z0-9]*(?:-[A-Z0-9]+)*-\d{5}\b/', $n['title'] . ' ' . $n['message'], $no);
            $ok = $this->sendTemplate(self::templateOf($n['type']), ['id' => $n['uid'], 'email' => $n['email'], 'full_name' => $n['full_name']], [
                'title' => $n['title'], 'message' => $message, 'reference' => $no[0] ?? '', 'date' => fmt_datetime($n['created_at']), 'link' => site_url($n['link'] ?: 'notifications/' . $n['id']),
            ], (int) $n['id']);
            $ok ? $sent++ : $failed++;
            if ($ok || $wait === null) {
                $this->update('notifications', (int) $n['id'], ['email_status' => $ok ? 'sent' : 'failed', 'email_next_at' => null]);
            }
        }
        if ($failed) {
            service('notifier')->send(service('notifier')->holders('settings.manage'), 'system_alert', 'E-mails could not be sent', 'The mail server refused messages. See the delivery log in the notification settings.', 'notification-settings?view=log', true, 'mail_failed:' . date('Y-m-d'));
        }

        return [$sent, $failed];
    }

    /** Puts messages that were given up back into the queue. */
    public function retryFailed(): int
    {
        if ($problem = $this->problem()) {
            $this->fail($problem);
        }
        $this->db->table('notifications')->where('email_status', 'failed')->update(['email_status' => 'queued', 'email_attempts' => 0, 'email_next_at' => null]);

        return $this->db->affectedRows();
    }

    /** @return array{queued:int,sent:int,failed:int} */
    public function counts(): array
    {
        $n = array_column($this->db->table('notifications')->select('email_status, COUNT(*) n', false)->groupBy('email_status')->get()->getResultArray(), 'n', 'email_status');

        return ['queued' => (int) ($n['queued'] ?? 0), 'sent' => (int) ($n['sent'] ?? 0), 'failed' => (int) ($n['failed'] ?? 0)];
    }
}
