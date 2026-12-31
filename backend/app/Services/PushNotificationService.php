<?php

namespace App\Services;

/** Sends copies of notifications to phones through Firebase Cloud Messaging (HTTP v1). The notification itself stays in MySQL. */
class PushNotificationService extends BaseService
{
    /** Minutes to wait after each failed attempt. After the last one the message counts as failed. */
    private const RETRY_AFTER = [1, 5, 30, 120];

    private const TOKEN_URL = 'https://oauth2.googleapis.com/token';
    private const SCOPE     = 'https://www.googleapis.com/auth/firebase.messaging';

    private ?array $account      = null;
    private ?string $accessToken = null;

    /** Explains what is missing, or NULL when messages can be sent. */
    public function problem(): ?string
    {
        return $this->account() ? null : 'Push messages are not set up: the key file of the Firebase service account is missing.';
    }

    /** @return array{project_id:string,client_email:string,private_key:string}|null */
    private function account(): ?array
    {
        if ($this->account === null) {
            $file = config('Firebase')->credentialsFile;
            $json = is_file($file) && is_readable($file) ? json_decode((string) file_get_contents($file), true) : null;
            $ok   = is_array($json) && ! array_filter(['project_id', 'client_email', 'private_key'], static fn ($k) => ! is_string($json[$k] ?? null) || $json[$k] === '');
            $this->account = $ok ? $json : [];
        }

        return $this->account ?: null;
    }

    /** @return array<int,int> those of the users who have a phone that takes push messages, as keys */
    public function reachable(array $userIds): array
    {
        if ($this->problem() !== null) {
            return [];
        }

        return array_flip(array_map('intval', array_column($this->db->table('mobile_devices')->distinct()->select('user_id')->whereIn('user_id', $userIds)
            ->where('push_token IS NOT NULL', null, false)->where('expires_at >', $this->now())->get()->getResultArray(), 'user_id')));
    }

    /**
     * Sends what is waiting; called by the scheduler, so that requests never wait for Firebase.
     *
     * @return array{0:int,1:int} notifications sent and failed
     */
    public function deliverQueued(int $limit = 200): array
    {
        if ($this->problem() !== null) {
            return [0, 0];
        }
        $rows = $this->db->table('notifications n')->select('n.*, u.status user_status')->join('users u', 'u.id = n.user_id')
            ->where('n.push_status', 'queued')->groupStart()->where('n.push_next_at', null)->orWhere('n.push_next_at <=', $this->now())->groupEnd()->orderBy('n.id')->limit($limit)->get()->getResultArray();
        $sent = $failed = 0;
        foreach ($rows as $n) {
            $devices = $n['user_status'] === 'active' && $n['read_at'] === null
                ? $this->db->table('mobile_devices')->where('user_id', $n['user_id'])->where('push_token IS NOT NULL', null, false)->where('expires_at >', $this->now())->get()->getResultArray() : [];
            if (! $devices) {
                $this->update('notifications', (int) $n['id'], ['push_status' => 'none']);

                continue;
            }
            // Counted first: if the program stops now, the message waits instead of being sent in a loop.
            $try  = (int) $n['push_attempts'];
            $wait = self::RETRY_AFTER[$try] ?? null;
            $this->update('notifications', (int) $n['id'], ['push_attempts' => $try + 1, 'push_next_at' => date('Y-m-d H:i:s', time() + 60 * ($wait ?? 120))]);

            $results = array_map(fn ($d) => $this->sendTo($d, $n), $devices);
            if (in_array('sent', $results, true)) {
                $state = 'sent';
                $sent++;
            } elseif (in_array('retry', $results, true)) {
                $state = $wait === null ? 'failed' : 'queued';
                $failed++;
            } else {
                $state = 'none'; // every phone has removed the application
            }
            $this->update('notifications', (int) $n['id'], ['push_status' => $state] + ($state === 'queued' ? [] : ['push_next_at' => null]));
        }

        return [$sent, $failed];
    }

    /** @return string sent, gone (the phone no longer takes messages) or retry */
    private function sendTo(array $device, array $n): string
    {
        $message = [
            'token'        => $device['push_token'],
            'notification' => ['title' => $n['title'], 'body' => EmailNotificationService::CONFIDENTIAL[$n['type']] ?? $n['message']],
            'data'         => ['notification_id' => (string) $n['id'], 'category' => $n['category'], 'link' => (string) $n['link']],
            'android'      => ['priority' => 'HIGH', 'notification' => ['channel_id' => 'aaib_notifications']],
            'apns'         => ['payload' => ['aps' => ['sound' => 'default']]],
        ];
        try {
            $token = $this->accessToken ??= $this->signIn();
            [$status, $body] = $this->request('https://fcm.googleapis.com/v1/projects/' . rawurlencode($this->account()['project_id']) . '/messages:send', ['headers' => ['Authorization' => 'Bearer ' . $token], 'json' => ['message' => $message]]);
        } catch (\Throwable $e) {
            log_message('error', 'Push message could not be sent: ' . $e->getMessage());

            return 'retry';
        }
        if ($status === 200) {
            return 'sent';
        }
        $code = array_column($body['error']['details'] ?? [], 'errorCode')[0] ?? '';
        if ($status === 404 || $code === 'UNREGISTERED') {
            $this->update('mobile_devices', (int) $device['id'], ['push_token' => null]);

            return 'gone';
        }
        if ($status === 401) {
            $this->accessToken = null;
        }
        log_message('error', "Push message refused by Firebase: {$status} " . mb_substr((string) ($body['error']['message'] ?? $code), 0, 300));

        return 'retry';
    }

    /** Exchanges a message signed with the key of the service account for an access token of one hour. */
    private function signIn(): string
    {
        $a      = $this->account();
        $encode = static fn (string $v) => rtrim(strtr(base64_encode($v), '+/', '-_'), '=');
        $jwt    = $encode(json_encode(['alg' => 'RS256', 'typ' => 'JWT'])) . '.' . $encode(json_encode(['iss' => $a['client_email'], 'scope' => self::SCOPE, 'aud' => self::TOKEN_URL, 'iat' => time(), 'exp' => time() + 3600]));
        if (! openssl_sign($jwt, $signature, $a['private_key'], OPENSSL_ALGO_SHA256)) {
            throw new \RuntimeException('The private key of the Firebase service account cannot be used.');
        }
        [$status, $body] = $this->request(self::TOKEN_URL, ['form_params' => ['grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer', 'assertion' => $jwt . '.' . $encode($signature)]]);
        if ($status !== 200 || ! is_string($body['access_token'] ?? null)) {
            throw new \RuntimeException("Google refused the Firebase service account ({$status}).");
        }

        return $body['access_token'];
    }

    /** @return array{0:int,1:array} status and decoded answer */
    protected function request(string $url, array $options): array
    {
        $r = service('curlrequest', [], null, null, false)->post($url, $options + ['http_errors' => false, 'timeout' => 10, 'connect_timeout' => 5]);

        return [$r->getStatusCode(), json_decode((string) $r->getBody(), true) ?? []];
    }
}
