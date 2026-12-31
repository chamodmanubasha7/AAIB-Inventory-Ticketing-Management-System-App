# Security audit report

30 December 2026. The audit was done by the same side that developed the system: reading the code, automated tests and attempts to break the rules through
HTTP. **It does not prove that the system is secure.** An independent test on the real server is recommended before real data is entered.

> **Division into frontend and backend, 31 December 2026.** Checked again: automated tests of all 257 endpoints with every role, attack texts on 27 pages in Chrome,
> cookies and headers over HTTPS, private files, data each role receives. Two points were found and corrected: parallel requests could end a session (its number changed by time), and values
> such as costs were first sent to pages that only hid them. The API now leaves them out. Points marked "production" were repeated in the new containers, unless [TEST_REPORT.md](TEST_REPORT.md) says otherwise.

## 1. Problems found

| Severity | Problem | State |
|---|---|---|
| High | No production setup: with the development setup on a server, error details and phpMyAdmin could have been reachable | Corrected: separate production files |
| Medium | Several open transfers of one asset when requested at the same moment | Corrected |
| Medium | Sign-in limit only for each address, not for each account | Corrected: 30 attempts for each account and hour, besides 20 for each address in 5 minutes |
| Medium | Password reset links in the access log | Corrected |
| Medium | Behind a proxy, all visitors would have shared one address | Corrected; forged addresses are ignored |
| Low | Redirects to `http://` in two cases | Corrected |
| Low | Values passed to functions could appear in error reports | Corrected |
| Low | Protective headers missing for static files | Corrected |
| Low | Standard error pages of Apache and CodeIgniter | Corrected |

No SQL injection, no script injection, no way around a permission and no secret in the code was found.

## 2. What was checked

"Test" is an automated test, "production" a check in the production containers, "code" means only read.

### Authentication

| Point | Result | How |
|---|---|---|
| Passwords stored as bcrypt hash | Yes | Database, `AuthTest` |
| New session number after sign-in; session ends on sign-out, new password and deactivation | Yes | Test |
| Session ends after 2 hours without use | Yes | Code |
| Cookies `HttpOnly`, `SameSite`, in production `Secure` | Yes | Production |
| Reset link: 60 minutes, once, stored as hash; same answer for unknown addresses | Yes | Test |
| "Remember me": only a hash is stored, ends with sign-out and password change | Yes | Test |
| Limits for sign-in and reset | Yes | Test |
| Token of the mobile application: only a hash is stored, ends with sign-out, new password, deactivation and after 30 days without use | Yes | `MobileTest` |
| Second factor (code from a phone) | **Not available** | – |

### Authorization

| Point | Result | How |
|---|---|---|
| Every address needs a sign-in, except sign-in, reset, logo, health check | Yes | Test over all routes |
| Forbidden pages and actions refused for each role, also by a direct address | Yes | Test |
| Records of another branch answer "not found"; also files and exports | Yes | Test |
| Nobody can give themselves a role or permission | Yes | Test |
| An auditor cannot change anything | Yes | Test over all changing routes |
| Confidential notes and cost hidden from people without the right, also in exports and e-mails | Yes | Test |

### Application

| Point | Result | How |
|---|---|---|
| SQL injection | Values are bound; sort columns come from a fixed list; attack texts in search, filters and sorting had no effect | Test, code |
| Script injection (XSS) | The frontend escapes all text; the browser is told to run only the scripts of this system (CSP) | Chrome, 27 pages |
| Forged forms (CSRF) | A token is needed for every change, sent as a header | Test |
| Fields nobody should send (role, status, number) | Ignored | Test |
| Two people at once | See [DATABASE_INTEGRITY.md](DATABASE_INTEGRITY.md) | 8 parallel users |
| Formulas in Excel and CSV exports | Neutralised | Test |
| Known faults in packages | None on this day (`composer audit`) | Tool |

### Uploads

| Point | Result | How |
|---|---|---|
| Type decided by the content, not by the name; list of allowed types; size limit | Yes | Test, production |
| Pictures are written anew, which removes hidden content and location data | Yes | Test |
| Random name, stored outside `backend/public`, sent only after checking the right to the record | Yes | Test |
| Virus scan | **Not available**. PDF and Office files are stored as they are | – |

### Sensitive information

| Point | Result | How |
|---|---|---|
| Passwords in the code or image | None | Search, image contents |
| `.env` and `docker/secrets` excluded from Git and from the image | Yes | `git check-ignore`, image |
| `.env`, `app`, `vendor`, `writable` over the web | Not readable: the files are not in the frontend container at all | Over HTTP |
| Audit log and logs without passwords | Yes | Test, log search |
| Error pages in production without path, query or class name | Yes | Production |
| GitHub repository | Contained only `README.md`, no secrets | Read |

### Containers in production

| Point | Result |
|---|---|
| Only the proxy has open ports (80 and 443); the database has no port and no way to the internet | Checked |
| Backend without root rights and without extra Linux rights; frontend and backend read-only | Checked |
| Database user may use only its own database and the one for the restore test | Checked |
| No phpMyAdmin, no test packages, test accounts refused | Checked |

## 3. Remaining risks

| Risk | Recommendation |
|---|---|
| Somebody with the database password can change the audit log | Limit who has it; keep backups in another place |
| No second factor | Restrict the address to the AAIB network or a VPN, at least for administrators |
| No virus scan for uploads | Virus protection on the office computers |
| Passwords are kept in a file on the server | Readable only for the administrator; the setup script sets this |
| Development project lies in OneDrive | `.env` is copied to the cloud. Move the project, for example to `C:\aaib` |
| Test accounts with a published password in the development database | Never copy that database to production |
| Not tested by independent people | Commission a test on the real server |

## 4. Regularly

- Every month: `docker compose exec backend composer audit`, and build the images again to get updates of PHP, MySQL and Caddy
- When somebody leaves: deactivate the account on the same day
- Every quarter: look through accounts, roles and the audit log
