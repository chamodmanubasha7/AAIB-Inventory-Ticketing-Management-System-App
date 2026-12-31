<?php

use App\Database\Seeds\DemoSeeder;
use App\Services\PushNotificationService;
use Config\Services;
use Tests\Support\AppTestCase;

/** Mobile application: sign-in with a token, phones, scanning and push messages. */
final class MobileTest extends AppTestCase
{
    protected function setUp(): void
    {
        parent::setUp();
        config('Firebase')->credentialsFile = '';
        Services::resetSingle('push');
        Services::resetSingle('throttler'); // starts without earlier sign-in attempts
    }

    private function signIn(string $role, array $data = []): string
    {
        $this->headers = [];
        $this->go(null, 'POST', 'auth/mobile/login', $data + ['email' => DemoSeeder::ACCOUNTS[$role][2], 'password' => DemoSeeder::PASSWORD, 'device_name' => 'Test phone', 'platform' => 'android', 'app_version' => '1.0.0']);
        $this->last()->assertStatus(200);

        return $this->answer('data.accessToken');
    }

    /** A request of the phone: with a token, without a session. $cookie adds the session of another user. */
    private function phone(string $token, string $method, string $path, array $data = [], ?string $cookie = null): int
    {
        $this->withHeaders(['Authorization' => 'Bearer ' . $token]);
        try {
            return $this->go($cookie, $method, $path, $data)->response()->getStatusCode();
        } finally {
            $this->headers = [];
            Services::resetSingle('request');
        }
    }

    private function device(string $token): ?array
    {
        return db_connect()->table('mobile_devices')->where('selector', substr($token, 0, 24))->get()->getRowArray();
    }

    public function testSignInGivesATokenAndNoSession(): void
    {
        $token = $this->signIn('staff');
        $this->assertMatchesRegularExpression('/^[0-9a-f]{24}\.[0-9a-f]{64}$/', $token);
        $this->assertSame('Test Employee', $this->answer('data.user.full_name'));
        $this->assertContains('tickets.create', $this->answer('data.permissions'));
        $this->assertArrayNotHasKey('user_id', $_SESSION);
        $row = $this->device($token);
        $this->assertSame(hash('sha256', substr($token, 25)), $row['token_hash']);
        $this->assertStringNotContainsString(substr($token, 25), json_encode($row), 'Only the hash is stored');
        $this->assertSame(200, $this->phone($token, 'GET', 'auth/me'));
        $this->assertSame('staff@aaib.test', $this->answer('data.user.email'));
        $this->assertSame(200, $this->phone($token, 'GET', 'dashboard/summary'));
    }

    public function testWrongPasswordInactiveAccountAndBadTokens(): void
    {
        $login = ['email' => 'staff@aaib.test', 'password' => 'wrong-Password1', 'device_name' => 'x', 'platform' => 'android'];
        $this->assertStatusCode(401, null, 'POST', 'auth/mobile/login', $login);
        $this->assertStatusCode(422, null, 'POST', 'auth/mobile/login', ['platform' => 'windows'] + $login);
        $token = $this->signIn('technician');
        foreach (['x', substr($token, 0, 24) . '.' . str_repeat('0', 64), str_repeat('0', 24) . substr($token, 24)] as $bad) {
            $this->assertSame(401, $this->phone($bad, 'GET', 'auth/me'));
        }
        db_connect()->table('users')->where('id', $this->user('technician')['id'])->update(['status' => 'inactive']);
        $this->assertSame(401, $this->phone($token, 'GET', 'auth/me'));
        db_connect()->table('users')->where('id', $this->user('technician')['id'])->update(['status' => 'active']);
        db_connect()->table('mobile_devices')->where('id', $this->device($token)['id'])->update(['expires_at' => date('Y-m-d H:i:s', time() - 5)]);
        $this->assertSame(401, $this->phone($token, 'GET', 'auth/me'));
    }

    public function testRepeatedFailuresAreBlocked(): void
    {
        for ($i = 0; $i < 6; $i++) {
            $this->go(null, 'POST', 'auth/mobile/login', ['email' => 'auditor@aaib.test', 'password' => 'wrong-Password1', 'device_name' => 'x', 'platform' => 'ios']);
        }
        $this->last()->assertStatus(429);
    }

    public function testATokenHasTheRightsOfItsOwnerOnly(): void
    {
        $token = $this->signIn('staff');
        $this->assertSame(403, $this->phone($token, 'GET', 'users'));
        // The session of an administrator in the same request must not help, nor stand in for a bad token
        $this->assertSame(403, $this->phone($token, 'GET', 'users', [], 'super_admin'));
        $this->assertSame(401, $this->phone('bad', 'GET', 'users', [], 'super_admin'));
    }

    public function testOnlyTokensAreExemptFromCsrf(): void
    {
        $token = $this->signIn('staff');
        config('Filters')->globals['before'][] = 'csrf';
        Services::resetSingle('filters');
        $this->assertSame(200, $this->phone($token, 'POST', 'notifications/read-all'));
        // A forged request with the cookie of a browser and an invented token gets nowhere
        $this->assertSame(401, $this->phone('invented', 'POST', 'notifications/read-all', [], 'staff'));
        $this->expectException(\CodeIgniter\Security\Exceptions\SecurityException::class);
        $this->go('staff', 'POST', 'notifications/read-all');
    }

    public function testLogoutAndDevices(): void
    {
        $one = $this->signIn('auditor');
        $two = $this->signIn('auditor', ['device_name' => 'Second phone']);
        $this->phone($one, 'GET', 'auth/devices');
        $rows = array_column($this->answer('data.rows'), null, 'device_name');
        $this->assertTrue($rows['Test phone']['is_current']);
        $this->assertFalse($rows['Second phone']['is_current']);
        $this->assertStringNotContainsString('token', json_encode($rows));

        $other = $this->device($this->signIn('staff'))['id'];
        $this->assertSame(404, $this->phone($one, 'DELETE', "auth/devices/{$other}"), 'A phone of somebody else');
        $this->assertSame(200, $this->phone($one, 'DELETE', 'auth/devices/' . $rows['Second phone']['id']));
        $this->assertSame(401, $this->phone($two, 'GET', 'auth/me'));
        $this->assertSame(200, $this->phone($one, 'POST', 'auth/logout'));
        $this->assertSame(401, $this->phone($one, 'GET', 'auth/me'));
        $this->assertNull($this->device($one));
    }

    public function testPasswordChangeSignsOutTheOtherPhones(): void
    {
        $one = $this->signIn('branch_manager');
        $two = $this->signIn('branch_manager');
        $this->assertSame(200, $this->phone($one, 'POST', 'auth/change-password', ['current' => DemoSeeder::PASSWORD, 'password' => 'Fresh-Pass-2026', 'password_confirm' => 'Fresh-Pass-2026']));
        $this->assertSame(200, $this->phone($one, 'GET', 'auth/me'));
        $this->assertSame(401, $this->phone($two, 'GET', 'auth/me'));
        service('auth')->changePassword((int) $this->user('branch_manager')['id'], DemoSeeder::PASSWORD, true);
        $this->assertSame(401, $this->phone($one, 'GET', 'auth/me'), 'A reset by the administration signs out every phone');
        $token = $this->signIn('branch_manager');
        $this->assertSame(403, $this->phone($token, 'GET', 'dashboard/summary'));
        $this->assertSame('password_change_required', $this->answer('code'));
        db_connect()->table('users')->where('id', $this->user('branch_manager')['id'])->update(['must_change_password' => 0]);
    }

    public function testScannedAssets(): void
    {
        $own   = $this->row('assets', $this->makeAsset('TB1'));
        $other = $this->row('assets', $this->makeAsset('HO'));
        $this->assertSame($own['id'], (string) $this->data('staff', 'asset-lookup?code=' . $own['asset_code'])['a']['id']);
        $byNumber = $this->data('staff', 'asset-lookup?code=' . $own['serial_number']);
        $this->assertTrue($byNumber['requestable']);
        $this->assertFalse($byNumber['full']);
        $this->assertArrayNotHasKey('holder_name', $byNumber['a']);
        $this->assertStatusCode(404, 'staff', 'GET', 'asset-lookup?code=' . $other['asset_code']);
        $this->assertStatusCode(404, 'staff', 'GET', 'asset-lookup?code=UNKNOWN');
        $this->assertStatusCode(422, 'staff', 'GET', 'asset-lookup?code=');
        $this->assertTrue($this->data('inventory_officer', 'asset-lookup?code=' . $other['asset_code'])['full']);
        $this->ok('inventory_officer', 'allocations', ['asset_id' => $own['id'], 'user_id' => $this->user('staff')['id']]);
        $held = $this->data('staff', 'asset-lookup?code=' . $own['asset_code']);
        $this->assertSame([true, false], [$held['mine'], $held['requestable']]);
        $this->assertFalse($this->data('branch_manager', 'asset-lookup?code=' . $own['asset_code'])['mine']);
    }

    /** Firebase is replaced; everything up to the request is real, including the signature. */
    private function firebase(array $answers): object
    {
        $key = openssl_pkey_new(['private_key_bits' => 2048, 'private_key_type' => OPENSSL_KEYTYPE_RSA]);
        openssl_pkey_export($key, $pem);
        $file = tempnam(sys_get_temp_dir(), 'fcm');
        file_put_contents($file, json_encode(['project_id' => 'test-project', 'client_email' => 'push@test-project.example', 'private_key' => $pem]));
        config('Firebase')->credentialsFile = $file;
        $push = new class ($answers) extends PushNotificationService {
            public array $sent  = [];
            public array $signs = [];

            public function __construct(public array $answers)
            {
                parent::__construct();
            }

            protected function request(string $url, array $options): array
            {
                if (str_contains($url, 'oauth2')) {
                    $this->signs[] = $options['form_params']['assertion'];

                    return [200, ['access_token' => 'access']];
                }
                $this->sent[] = $options['json']['message'] + ['url' => $url];

                return array_shift($this->answers) ?? [200, []];
            }
        };
        $push->public = openssl_pkey_get_details($key)['key'];
        Services::injectMock('push', $push);

        return $push;
    }

    public function testPushMessages(): void
    {
        $staff = (int) $this->user('staff')['id'];
        db_connect()->table('mobile_devices')->truncate();
        $token = $this->signIn('staff');
        $this->assertSame(422, $this->phone($token, 'PUT', 'auth/push-token', ['push_token' => 'not valid!']));
        $this->assertSame(200, $this->phone($token, 'PUT', 'auth/push-token', ['push_token' => 'phone-1:abc']));
        $this->assertStatusCode(409, 'staff', 'PUT', 'auth/push-token', ['push_token' => 'browser']);

        service('notifier')->send([$staff], 'ticket_status', 'Before', 'Not set up', null, true);
        $this->assertSame('none', $this->row('notifications', $this->id('notifications', ['user_id' => $staff, 'title' => 'Before']))['push_status']);

        $fcm = $this->firebase([]);
        service('notifier')->send([$staff, (int) $this->user('admin')['id']], 'ticket_note', 'Internal note', 'Secret text', 'tickets/7', true);
        $id = $this->id('notifications', ['user_id' => $staff, 'title' => 'Internal note']);
        $this->assertSame('queued', $this->row('notifications', $id)['push_status']);
        $this->assertSame('none', $this->row('notifications', $this->id('notifications', ['user_id' => $this->user('admin')['id'], 'title' => 'Internal note']))['push_status'], 'No phone');
        $this->assertSame([1, 0], $fcm->deliverQueued());
        $this->assertSame([0, 0], $fcm->deliverQueued(), 'Nothing is sent twice');
        $m = $fcm->sent[0];
        $this->assertSame('phone-1:abc', $m['token']);
        $this->assertStringContainsString('/test-project/', $m['url']);
        $this->assertSame(['notification_id' => (string) $id, 'category' => 'tickets', 'link' => 'tickets/7'], $m['data']);
        $this->assertStringNotContainsString('Secret text', json_encode($m), 'Internal notes stay inside the system');
        [$head, $body, $signature] = explode('.', $fcm->signs[0]);
        $this->assertSame(1, openssl_verify("{$head}.{$body}", base64_decode(strtr($signature, '-_', '+/')), $fcm->public, OPENSSL_ALGO_SHA256));
        $this->assertSame('sent', $this->row('notifications', $id)['push_status']);
        $this->assertSame('0', service('scheduler')->run(true)['push']);
    }

    public function testRefusedPushMessages(): void
    {
        $staff = (int) $this->user('staff')['id'];
        db_connect()->table('mobile_devices')->truncate();
        $token = $this->signIn('staff');
        $this->phone($token, 'PUT', 'auth/push-token', ['push_token' => 'phone-2']);
        $fcm = $this->firebase(array_fill(0, 5, [503, []]));
        service('notifier')->send([$staff], 'announcement', 'Retry', 'x', null, true);
        $id = $this->id('notifications', ['user_id' => $staff, 'title' => 'Retry']);
        for ($i = 1; $i <= 5; $i++) {
            db_connect()->table('notifications')->where('id', $id)->update(['push_next_at' => null]);
            $this->assertSame([0, 1], $fcm->deliverQueued());
            $this->assertSame($i < 5 ? 'queued' : 'failed', $this->row('notifications', $id)['push_status']);
        }
        // The application was removed from the phone: its address is forgotten, the phone stays signed in
        $fcm->answers = [[404, ['error' => ['details' => [['errorCode' => 'UNREGISTERED']]]]]];
        service('notifier')->send([$staff], 'announcement', 'Gone', 'x', null, true);
        $this->assertSame([0, 0], $fcm->deliverQueued());
        $this->assertNull($this->device($token)['push_token']);
        $this->assertSame(200, $this->phone($token, 'GET', 'auth/me'));
    }

    public function testAPhoneThatChangesHandsNoLongerGetsOldMessages(): void
    {
        $a = $this->signIn('staff');
        $b = $this->signIn('auditor');
        $this->phone($a, 'PUT', 'auth/push-token', ['push_token' => 'same-phone']);
        $this->phone($b, 'PUT', 'auth/push-token', ['push_token' => 'same-phone']);
        $this->assertNull($this->device($a)['push_token']);
        $this->assertSame('same-phone', $this->device($b)['push_token']);
        $this->phone($b, 'PUT', 'auth/push-token', ['push_token' => '']);
        $this->assertNull($this->device($b)['push_token']);
    }
}
