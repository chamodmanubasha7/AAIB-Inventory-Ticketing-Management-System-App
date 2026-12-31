<?php

namespace App\Libraries;

use CodeIgniter\HTTP\ResponseInterface;
use CodeIgniter\Pager\Pager;

/**
 * The one format of all JSON answers:
 *
 *   {"success": true, "message": "Asset saved.", "data": {...}}
 *   {"success": false, "message": "…", "data": null, "code": "…", "errors": {"field": "…"}}
 */
final class Api
{
    /** Never leave the server, whatever a query has selected. */
    private const SECRET = ['password_hash', 'password', 'password_confirm', 'token', 'token_hash', 'selector', 'stored_name', 'push_token', 'remember_token', 'auth_mark'];

    /** Names of files in the private upload folder: only their start is sent, which tells the browser when a picture changed. */
    private const FILE_NAMES = ['profile_image', 'logo_file'];

    public static function ok(mixed $data = null, string $message = '', int $status = 200): ResponseInterface
    {
        return self::send($status, ['success' => true, 'message' => $message, 'data' => self::present($data)]);
    }

    /** @param array<string,string> $errors field => message */
    public static function error(int $status, string $message, string $code = '', array $errors = []): ResponseInterface
    {
        return self::send($status, ['success' => false, 'message' => $message, 'data' => null] + ($code !== '' ? ['code' => $code] : []) + ($errors ? ['errors' => $errors] : []));
    }

    private static function send(int $status, array $body): ResponseInterface
    {
        return service('response')->setStatusCode($status)->setHeader('Cache-Control', 'no-store, private')->setJSON($body);
    }

    /**
     * Prepares data for JSON: removes secrets, sends keys and flags as numbers, and turns
     * "id => name" choices into a list, because JavaScript would sort such an object by number.
     */
    public static function present(mixed $value): mixed
    {
        if ($value instanceof Pager) {
            return ['page' => $value->getCurrentPage(), 'pages' => $value->getPageCount(), 'perPage' => $value->getPerPage(), 'total' => $value->getTotal()];
        }
        if (! is_array($value)) {
            return $value === '0' ? 0 : $value;
        }
        if (! array_is_list($value) && array_filter(array_keys($value), 'is_int') === array_keys($value)) {
            if (array_filter($value, 'is_array')) {
                return array_map(self::present(...), array_values($value));
            }

            return array_map(static fn ($id, $name) => ['id' => $id, 'name' => $name], array_keys($value), $value);
        }
        $out = [];
        foreach ($value as $key => $v) {
            if (is_string($key)) {
                if (in_array($key, self::SECRET, true)) {
                    continue;
                }
                if (is_string($v) && in_array($key, self::FILE_NAMES, true)) {
                    $v = substr($v, 0, 8);
                } elseif (is_string($v) && ctype_digit($v) && strlen($v) < 16 && ($key === 'id' || str_ends_with($key, '_id') || str_starts_with($key, 'is_'))) {
                    $v = (int) $v;
                }
            }
            $out[$key] = self::present($v);
        }

        return $out;
    }
}
