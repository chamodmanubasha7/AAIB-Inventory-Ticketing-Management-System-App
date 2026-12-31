<?php

namespace App\Services;

/**
 * Phones that are signed in. Each has a token of its own, which is sent as "Authorization: Bearer ..."
 * and can be withdrawn at any time. Only its hash is stored.
 */
class MobileDeviceService extends BaseService
{
    /** A phone that is not used for this long has to sign in again ... */
    public const IDLE_DAYS = 30;
    /** ... and every phone after this time. */
    public const MAX_DAYS = 180;

    /** @return array{0:array,1:string} the row and the token, which is shown only this once */
    public function register(int $userId, string $name, string $platform, ?string $version): array
    {
        $selector = bin2hex(random_bytes(12));
        $secret   = bin2hex(random_bytes(32));
        $id       = $this->insert('mobile_devices', [
            'user_id' => $userId, 'selector' => $selector, 'token_hash' => hash('sha256', $secret), 'device_name' => $name, 'platform' => $platform, 'app_version' => $version,
            'last_used_at' => $this->now(), 'last_ip' => service('request')->getIPAddress(), 'expires_at' => $this->daysFrom(time(), self::IDLE_DAYS), 'created_at' => $this->now(),
        ]);

        return [$this->db->table('mobile_devices')->where('id', $id)->get()->getRowArray(), $selector . '.' . $secret];
    }

    /** The phone a token belongs to, or NULL when it is wrong, expired or withdrawn. */
    public function find(string $token): ?array
    {
        if (! preg_match('/^([0-9a-f]{24})\.([0-9a-f]{64})$/D', $token, $m)) {
            return null;
        }
        $row = $this->db->table('mobile_devices')->where('selector', $m[1])->where('expires_at >', $this->now())->get()->getRowArray();
        if (! $row || ! hash_equals($row['token_hash'], hash('sha256', $m[2]))) {
            return null;
        }
        // Once in five minutes is exact enough and saves a write for every request
        if (strtotime($row['last_used_at']) < time() - 300) {
            $end = min($this->daysFrom(time(), self::IDLE_DAYS), $this->daysFrom(strtotime($row['created_at']), self::MAX_DAYS));
            $this->update('mobile_devices', (int) $row['id'], ['last_used_at' => $this->now(), 'last_ip' => service('request')->getIPAddress(), 'expires_at' => $end]);
        }

        return $row;
    }

    private function daysFrom(int $time, int $days): string
    {
        return date('Y-m-d H:i:s', $time + $days * DAY);
    }

    /** Phones of the signed-in user */
    public function mine(): array
    {
        $current = service('auth')->deviceId();
        $rows    = $this->db->table('mobile_devices')->select('id, device_name, platform, app_version, last_used_at, last_ip, created_at, push_token IS NOT NULL AS is_push_on', false)
            ->where('user_id', $this->userId())->where('expires_at >', $this->now())->orderBy('last_used_at', 'DESC')->get()->getResultArray();

        return array_map(static fn ($d) => $d + ['is_current' => (int) $d['id'] === $current], $rows);
    }

    /** Signs out one phone of the signed-in user. */
    public function revoke(int $id): bool
    {
        $row = $this->db->table('mobile_devices')->where(['id' => $id, 'user_id' => $this->userId()])->get()->getRowArray();
        if (! $row) {
            return false;
        }
        $this->db->table('mobile_devices')->where('id', $id)->delete();
        service('audit')->log('device_revoked', 'auth', $this->userId(), 'Signed out the phone ' . $row['device_name']);

        return true;
    }

    /** Signs out every phone of a user, apart from the one that is being used. */
    public function revokeAll(int $userId, ?int $except = null): void
    {
        $this->db->table('mobile_devices')->where('user_id', $userId)->where('id !=', $except ?? 0)->delete();
    }

    public function deleteExpired(): void
    {
        $this->db->table('mobile_devices')->where('expires_at <', $this->now())->delete();
    }

    /** Where push messages for this phone go; NULL stops them. */
    public function savePushToken(int $deviceId, ?string $token): void
    {
        $this->transaction(function () use ($deviceId, $token) {
            if ($token !== null) {
                // The same phone may have belonged to somebody else, who must not get messages on it any more
                $this->db->table('mobile_devices')->where('push_token', $token)->where('id !=', $deviceId)->update(['push_token' => null]);
            }
            $this->update('mobile_devices', $deviceId, ['push_token' => $token]);
        });
    }
}
