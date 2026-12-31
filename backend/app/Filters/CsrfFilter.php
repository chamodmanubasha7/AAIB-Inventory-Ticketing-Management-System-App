<?php

namespace App\Filters;

use App\Services\AuthService;
use CodeIgniter\Filters\CSRF;
use CodeIgniter\HTTP\RequestInterface;

/**
 * CSRF protects browsers, which add the session cookie to forged requests by themselves. The mobile application
 * sends a token in the "Authorization" header, which another website cannot do, and AuthService ignores the
 * session cookie of such a request. So these need no CSRF token. All others do.
 */
class CsrfFilter extends CSRF
{
    /** Used by the mobile application before it has a token. They neither read nor start a session. */
    private const WITHOUT_SESSION = ['api/auth/mobile/login', 'api/auth/mobile/forgot-password'];

    public function before(RequestInterface $request, $arguments = null)
    {
        if (AuthService::bearerToken($request) !== null || in_array(uri_string(), self::WITHOUT_SESSION, true)) {
            return;
        }

        return parent::before($request, $arguments);
    }
}
