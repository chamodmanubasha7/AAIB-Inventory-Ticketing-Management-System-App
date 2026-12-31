<?php

namespace App\Services;

use CodeIgniter\HTTP\RequestInterface;

/** Signed-in user, permission checks and the password reset workflow. */
class AuthService extends BaseService
{
    public const REMEMBER_COOKIE = 'aaib_remember';
    public const REMEMBER_DAYS   = 30;
    private const RESET_MINUTES  = 60;

    private ?array $user        = null;
    private ?array $permissions = null;
    private bool $loaded        = false;
    private ?int $viewBranch    = null;
    private ?array $device      = null;

    public function attempt(string $email, string $password): bool
    {
        if (! $user = $this->verify($email, $password)) {
            return false;
        }
        $this->startSession($user);
        service('audit')->log('login', 'auth', (int) $user['id'], 'Signed in');

        return true;
    }

    /** Signs in the mobile application. Returns its token, or NULL when the account or password is wrong. */
    public function attemptMobile(string $email, string $password, string $device, string $platform, ?string $version): ?string
    {
        if (! $user = $this->verify($email, $password)) {
            return null;
        }
        $this->reset();
        [$this->device, $token] = service('mobileDevices')->register((int) $user['id'], $device, $platform, $version);
        $this->load((int) $user['id']);
        service('audit')->log('login', 'auth', (int) $user['id'], 'Signed in on the phone ' . $device);

        return $token;
    }

    /** The account, when the password is right and it is active */
    private function verify(string $email, string $password): ?array
    {
        $user = $this->db->table('users')->where('email', $email)->get()->getRowArray();

        // Verify against a dummy hash for unknown accounts so timing does not reveal them.
        $hash  = $user['password_hash'] ?? '$2y$12$C6UzMDM.H6dfI/f/IKcEeO7ZQfWkqkGd0yQh3l3lWv0Yk0eGm6m2W';
        $valid = password_verify($password, $hash);
        if (! $user || ! $valid || $user['status'] !== 'active') {
            service('audit')->log('login_failed', 'auth', $user ? (int) $user['id'] : null, 'Failed login for ' . $email);

            return null;
        }

        $changes = ['last_login_at' => $this->now()];
        if (password_needs_rehash($user['password_hash'], PASSWORD_DEFAULT)) {
            $changes['password_hash'] = $user['password_hash'] = password_hash($password, PASSWORD_DEFAULT);
        }
        $this->update('users', (int) $user['id'], $changes);

        return $user;
    }

    /** The token of the mobile application, or NULL for a browser */
    public static function bearerToken(RequestInterface $request): ?string
    {
        return preg_match('/^Bearer +(\S+)$/Di', trim($request->getHeaderLine('Authorization')), $m) ? $m[1] : null;
    }

    /** The phone that sent this request; NULL for a browser */
    public function deviceId(): ?int
    {
        return $this->user() && $this->device ? (int) $this->device['id'] : null;
    }

    private function startSession(array $user): void
    {
        session()->regenerate(true);
        session()->set(['user_id' => (int) $user['id'], 'auth_mark' => $this->mark($user['password_hash'])]);
        $this->reset();
    }

    public function logout(): void
    {
        if ($this->id()) {
            service('audit')->log('logout', 'auth', $this->id(), 'Signed out');
        }
        if ($id = $this->deviceId()) {
            $this->db->table('mobile_devices')->where('id', $id)->delete();
            $this->reset();

            return;
        }
        $this->forgetBrowser();
        session()->remove(['user_id', 'auth_mark']);
        session()->regenerate(true);
        $this->reset();
    }

    /** Keeps this browser signed in after the session has ended. Call it directly after attempt(). */
    public function rememberBrowser(): void
    {
        $selector = bin2hex(random_bytes(12));
        $secret   = bin2hex(random_bytes(32));
        $this->insert('remember_tokens', [
            'user_id' => $this->id(), 'selector' => $selector, 'token_hash' => hash('sha256', $secret),
            'expires_at' => date('Y-m-d H:i:s', time() + self::REMEMBER_DAYS * DAY), 'created_at' => $this->now(),
        ]);
        service('response')->setCookie(self::REMEMBER_COOKIE, $selector . ':' . $secret, self::REMEMBER_DAYS * DAY);
    }

    private function forgetBrowser(): void
    {
        [$selector] = $this->rememberCookie();
        if ($selector !== '') {
            $this->db->table('remember_tokens')->where('selector', $selector)->delete();
            service('response')->deleteCookie(self::REMEMBER_COOKIE);
        }
    }

    /** @return array{string,string} selector and secret, both empty without a valid cookie */
    private function rememberCookie(): array
    {
        $cookie = service('request')->getCookie(self::REMEMBER_COOKIE);

        return is_string($cookie) && preg_match('/^([0-9a-f]{24}):([0-9a-f]{64})$/D', $cookie, $m) ? [$m[1], $m[2]] : ['', ''];
    }

    /** Starts a session from the "remember me" cookie. */
    private function resume(): bool
    {
        [$selector, $secret] = $this->rememberCookie();
        if ($selector === '') {
            return false;
        }
        $row = $this->db->table('remember_tokens t')->select('t.token_hash, u.id, u.password_hash')
            ->join('users u', "u.id = t.user_id AND u.status = 'active'")
            ->where('t.selector', $selector)->where('t.expires_at >', $this->now())->get()->getRowArray();
        if (! $row || ! hash_equals($row['token_hash'], hash('sha256', $secret))) {
            return false;
        }
        $this->update('users', (int) $row['id'], ['last_login_at' => $this->now()]);
        $this->startSession($row);
        service('audit')->log('login', 'auth', (int) $row['id'], 'Signed in by a remembered browser');

        return true;
    }

    /** Signs out every remembered browser of a user. */
    public function forgetAllBrowsers(int $userId): void
    {
        $this->db->table('remember_tokens')->where('user_id', $userId)->delete();
    }

    public function deleteExpiredTokens(): void
    {
        $this->db->table('remember_tokens')->where('expires_at <', $this->now())->delete();
        service('mobileDevices')->deleteExpired();
    }

    /** Forgets cached data, e.g. after the profile or role changed. */
    public function reset(): void
    {
        $this->user   = $this->permissions = $this->viewBranch = $this->device = null;
        $this->loaded = false;
    }

    public function user(): ?array
    {
        if ($this->loaded) {
            return $this->user;
        }
        $this->loaded = true;
        if (is_cli() && ENVIRONMENT !== 'testing') {
            return null;
        }
        // A request with a token counts only by its token. The cookie is not looked at: see CsrfFilter.
        $token = self::bearerToken(service('request'));
        if ($token !== null) {
            $this->device = service('mobileDevices')->find($token);

            return $this->device ? $this->load((int) $this->device['user_id']) : null;
        }
        if (! session('user_id')) {
            $resumed      = $this->resume();
            $this->loaded = true; // startSession() cleared it
            if (! $resumed) {
                return null;
            }
        }

        return $this->load((int) session('user_id'), (string) session('auth_mark'));
    }

    /** @param string|null $mark of the session; a phone has none, its token is deleted when the password changes */
    private function load(int $id, ?string $mark = null): ?array
    {
        $this->loaded = true;
        $user         = $this->db->table('users u')
            ->select('u.*, r.slug role_slug, r.name role_name, b.name branch_name, d.name department_name')
            ->join('roles r', 'r.id = u.role_id')->join('branches b', 'b.id = u.branch_id')->join('departments d', 'd.id = u.department_id', 'left')
            ->where('u.id', $id)->get()->getRowArray();

        // Deactivated accounts and sessions from before a password change stop working at once.
        if (! $user || $user['status'] !== 'active' || ($mark !== null && ! hash_equals($this->mark($user['password_hash']), $mark))) {
            return null;
        }
        unset($user['password_hash']);

        return $this->user = $user;
    }

    public function id(): ?int
    {
        return $this->user() ? (int) $this->user()['id'] : null;
    }

    public function can(string ...$permissions): bool
    {
        if (! $this->user()) {
            return false;
        }
        $mine = $this->permissions();
        foreach ($permissions as $p) {
            if (in_array($p, $mine, true)) {
                return true;
            }
        }

        return false;
    }

    /** @return string[] permissions of the role of the signed-in user */
    public function permissions(): array
    {
        if (! $this->user()) {
            return [];
        }

        return $this->permissions ??= array_column($this->db->table('role_permissions rp')->select('p.slug')
            ->join('permissions p', 'p.id = rp.permission_id')->where('rp.role_id', $this->user['role_id'])->orderBy('p.slug')->get()->getResultArray(), 'slug');
    }

    /** NULL when the user may see every branch, otherwise the only branch they may see. */
    public function branchScope(): ?int
    {
        return $this->can('scope.all_branches') ? $this->viewBranch : (int) ($this->user()['branch_id'] ?? 0);
    }

    /**
     * Shows a dashboard as if the user could see just one branch, for the rest of this request.
     * It can only narrow the view: whoever is bound to a branch keeps their own.
     */
    public function viewBranch(int $branchId): void
    {
        $this->viewBranch = $branchId ?: null;
    }

    /** The branch chosen on a dashboard by somebody who may see all of them */
    public function viewedBranch(): ?int
    {
        return $this->can('scope.all_branches') ? $this->viewBranch : null;
    }

    public function inScope(int|string|null $branchId): bool
    {
        return $this->branchScope() === null || $this->branchScope() === (int) $branchId;
    }

    public function changePassword(int $userId, string $password, bool $mustChange = false): void
    {
        $hash = password_hash($password, PASSWORD_DEFAULT);
        $this->update('users', $userId, ['password_hash' => $hash, 'must_change_password' => (int) $mustChange, 'updated_at' => $this->now()]);
        $this->db->table('password_resets')->where('user_id', $userId)->where('used_at', null)->update(['used_at' => $this->now()]);
        $this->forgetAllBrowsers($userId);
        service('mobileDevices')->revokeAll($userId, $this->deviceId());
        if ($this->deviceId()) {
            $device       = $this->device;
            $this->reset();
            $this->device = $device;
            $this->load((int) $device['user_id']);
        } elseif ((int) session('user_id') === $userId) {
            session()->regenerate(true);
            session()->set('auth_mark', $this->mark($hash));
            $this->reset();
        }
        service('audit')->log('password_changed', 'users', $userId, 'Password changed');
    }

    public function checkPassword(int $userId, string $password): bool
    {
        $row = $this->db->table('users')->select('password_hash')->where('id', $userId)->get()->getRowArray();

        return $row && password_verify($password, $row['password_hash']);
    }

    /** Always silent about whether the address exists. */
    public function requestReset(string $email): void
    {
        $user = $this->db->table('users')->where(['email' => $email, 'status' => 'active'])->get()->getRowArray();
        if (! $user) {
            return;
        }
        $token = bin2hex(random_bytes(32));
        $this->db->table('password_resets')->where('user_id', $user['id'])->where('used_at', null)->update(['used_at' => $this->now()]);
        $this->insert('password_resets', [
            'user_id' => $user['id'], 'token_hash' => hash('sha256', $token),
            'expires_at' => date('Y-m-d H:i:s', time() + self::RESET_MINUTES * 60), 'created_at' => $this->now(),
        ]);
        $link = site_url('reset-password/' . $token);
        $sent = service('mailer')->sendTemplate('password_reset', $user, ['title' => 'Reset your password', 'message' => 'The link is valid for ' . self::RESET_MINUTES . ' minutes and works once.', 'link' => $link]);
        service('audit')->log('password_reset_requested', 'auth', (int) $user['id'], 'Password reset requested');

        if (! $sent && ENVIRONMENT === 'development') {
            // Lets a developer finish the flow without an SMTP server. Never active in production.
            log_message('notice', 'Password reset link (development only): ' . $link);
        }
    }

    public function findReset(string $token): ?array
    {
        return $this->db->table('password_resets pr')->select('pr.*')->join('users u', "u.id = pr.user_id AND u.status = 'active'")
            ->where('pr.token_hash', hash('sha256', $token))->where('pr.used_at', null)->where('pr.expires_at >', $this->now())->get()->getRowArray();
    }

    private function mark(string $hash): string
    {
        return hash('sha256', 'aaib|' . $hash);
    }
}
