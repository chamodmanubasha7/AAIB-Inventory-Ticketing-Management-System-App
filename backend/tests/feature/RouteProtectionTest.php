<?php

use App\Database\Seeds\InitialSeeder;
use Tests\Support\AppTestCase;

/** Phase 07: every route against every role, whatever the menu shows. */
final class RouteProtectionTest extends AppTestCase
{
    /** @return array<string,list<string>> "METHOD path" => permissions of the "perm" filters */
    private function protectedRoutes(string $method): array
    {
        $routes = service('routes')->loadRoutes();
        $out    = [];
        foreach ($routes->getRoutes($method) as $path => $handler) {
            foreach ($routes->getFiltersForRoute($path, $method) as $filter) {
                if (str_starts_with((string) $filter, 'perm:')) {
                    $out[$path][] = explode(',', substr($filter, 5));
                }
            }
        }

        return $out;
    }

    private function concrete(string $path): string
    {
        return str_replace(['([0-9]+)', '(read|unread|archive|restore)', '([a-z_]+)', '([a-z-]+)', '([a-zA-Z0-9]+)', '(excel|pdf)', '(pdf|excel)', '(.*)'], ['999999', 'read', 'x', 'x', 'x', 'pdf', 'pdf', 'x'], $path);
    }

    /** The complete matrix: a role without the permission gets 403 for every address, whatever the menu shows. */
    public function testEveryProtectedRouteChecksThePermissionInTheBackend(): void
    {
        $checked = 0;
        foreach (['GET' => 60, 'POST' => 50, 'PUT' => 15, 'PATCH' => 8, 'DELETE' => 8] as $method => $least) {
            $routes = $this->protectedRoutes($method);
            $this->assertGreaterThanOrEqual($least, count($routes), $method);
            foreach ($routes as $path => $filters) {
                foreach (InitialSeeder::ROLES as $role => [, , , $has]) {
                    $may = $has === '*' || ! array_filter($filters, static fn ($any) => ! array_intersect($any, $has));
                    if (! $may) {
                        $this->assertStatusCode(403, $role, $method, substr($this->concrete($path), 4));
                        $checked++;
                    }
                }
                $this->assertStatusCode(401, null, $method, substr($this->concrete($path), 4));
            }
        }
        $this->assertGreaterThan(400, $checked);
    }

    /** Apart from sign-in, the start data, the logo and the health check there is no route without the "auth" filter. */
    public function testOnlyTheSignInPagesArePublic(): void
    {
        $routes = service('routes')->loadRoutes();
        $public = [];
        foreach (['GET', 'POST', 'PUT', 'PATCH', 'DELETE'] as $method) {
            foreach (array_keys($routes->getRoutes($method)) as $path) {
                if (! in_array('auth', $routes->getFiltersForRoute($path, $method), true)) {
                    $public["{$method} {$path}"] = true;
                }
            }
        }
        ksort($public);
        $this->assertSame(['GET api/app', 'GET api/auth/reset-password/([a-zA-Z0-9]+)', 'GET api/files/logo', 'GET api/health', 'POST api/auth/forgot-password', 'POST api/auth/login', 'POST api/auth/mobile/forgot-password', 'POST api/auth/mobile/login', 'POST api/auth/reset-password'], array_keys($public));
    }
}
