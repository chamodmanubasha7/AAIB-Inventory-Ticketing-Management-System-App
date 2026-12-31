# Security

How the system protects data, and what everybody has to do. Results of the checks: [SECURITY_AUDIT.md](SECURITY_AUDIT.md) and [TESTING-REPORT.md](TESTING-REPORT.md). It is not a certification, and nobody independent has tested the system yet.

## Protection

| Point | Web | Mobile |
|---|---|---|
| Sign-in | Session cookie that scripts cannot read, CSRF token for every change | Random token in the header; no cookie |
| Kept on the device | Nothing in `localStorage` | Only the token, in the Android Keystore or iOS Keychain; not part of phone backups |
| Kept on the server | Hash of the password | Hash of the token (SHA-256) |
| End of the sign-in | 2 hours without use, sign-out, new password, deactivation | 30 days without use, 180 days, sign-out, new password, deactivation, or signed out from the list of phones |
| Wrong passwords | Blocked after 5 attempts for 5 minutes, counted for both together | the same |
| Permissions | Checked by the backend for every request and record | the same endpoints, the same checks |
| Connection | HTTPS in production | A release build refuses an address without HTTPS |

Uploads are checked by content and size, get a random name and lie outside the web folder. MySQL has no way in from the network. Changes are in the audit log, without passwords and tokens.

**Push messages pass through Google.** They contain the title and text of the notification, for example the number of a ticket. The text of internal notes is never sent, only that there is one. AAIB should decide whether that is acceptable; without a Firebase key nothing is sent.

## Never in Git

`.env`, `.env.production`, `docker/secrets/*`, the Firebase key file, `mobile/config/production.json`, `mobile/android/key.properties`, key files (`*.jks`, `*.keystore`), database dumps, documents of AAIB. `.gitignore` excludes them; still look at `git status` before every commit.

If one of them was pushed, removing the file is not enough: change the password or key at once.

## A phone is lost

1. The owner signs out the phone: *Profile → Signed-in phones* on another phone, or changes the password in the browser. Both end the token at once.
2. If the owner cannot do it, an administrator deactivates the account or sets a temporary password.

## Regularly

See [SECURITY_AUDIT.md](SECURITY_AUDIT.md#4-regularly). For the mobile application also: every few months `flutter pub outdated`, update, test, and publish a new version.
