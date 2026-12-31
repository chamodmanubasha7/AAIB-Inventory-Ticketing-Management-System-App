<?php

namespace App\Controllers\Api;

/** Phones on which the signed-in user uses the mobile application. Signing in: AuthController::mobileLogin(). */
class MobileController extends BaseController
{
    public function index()
    {
        return $this->ok(['rows' => service('mobileDevices')->mine()]);
    }

    public function revoke(int $id)
    {
        $this->must(service('mobileDevices')->revoke($id));

        return $this->ok(null, 'The phone was signed out.');
    }

    /** The application tells where its push messages go. An empty value stops them. */
    public function pushToken()
    {
        $data = $this->check(['push_token' => ['Push token', 'permit_empty|max_length[512]|regex_match[/^[A-Za-z0-9_:.\-]+$/]']]);
        $id   = service('auth')->deviceId() ?? $this->fail('Only the mobile application can do this.');
        service('mobileDevices')->savePushToken($id, $data['push_token']);

        return $this->ok(null, 'Saved.');
    }
}
