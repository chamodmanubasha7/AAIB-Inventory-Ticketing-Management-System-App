# Installation with Docker

Everything runs in Docker: Nginx, PHP with Apache, MySQL and phpMyAdmin. You do not need XAMPP, PHP, Composer or MySQL on
your computer. All commands are for **Windows PowerShell**, in the project folder.

| Service | Content | Address |
|---|---|---|
| `frontend` | Nginx with the pages; passes `/api/` on to the backend | <http://localhost:8080> |
| `backend` | PHP 8.4, Apache, CodeIgniter 4 (REST API) | only through the frontend: <http://localhost:8080/api/health> |
| `db` | MySQL 8.4 | `db:3306` for the other containers, `127.0.0.1:3311` for programs on this computer |
| `phpmyadmin` | phpMyAdmin 5.2 | <http://localhost:8081> |

## 1. First start

**1. Install and start [Docker Desktop](https://www.docker.com/products/docker-desktop/).** Wait until it says that the engine is running.

**2. Create `.env` and the passwords:**

```powershell
powershell -ExecutionPolicy Bypass -File docker\setup.ps1
```

Is port 8080 used by another program? Choose another one:

```powershell
powershell -ExecutionPolicy Bypass -File docker\setup.ps1 -AppPort 8082
```

The script never changes passwords that already exist.

**3. Build and start.** The first time takes several minutes.

```powershell
docker compose up -d --build
docker compose ps
```

`frontend`, `backend` and `db` must show `healthy`. <http://localhost:8080/api/health> answers `"status": "ok"` when backend and database work together.

**4. Create the tables and the needed data:**

```powershell
docker compose exec backend php spark migrate
docker compose exec backend php spark db:seed InitialSeeder
```

**5. Create the first Super Admin.** It asks for the details; the password stays invisible while you type.

```powershell
docker compose exec backend php spark db:seed SuperAdminSeeder
```

**6. Open <http://localhost:8080>** (or your port) and sign in.

### Seeders

| Seeder | Creates |
|---|---|
| `InitialSeeder` | 49 permissions, 7 roles and their links, Head Office, departments, categories, settings. Safe to repeat. |
| `SuperAdminSeeder` | The first Super Admin. Does nothing when there is one. |
| `DemoSeeder` | One test account for each role. Refuses to run in production. |

### Test accounts (never for real use)

```powershell
docker compose exec backend php spark db:seed DemoSeeder
```

| Role | E-mail |
|---|---|
| Super Admin | `superadmin@aaib.test` |
| Admin | `admin@aaib.test` |
| Inventory Officer | `inventory@aaib.test` |
| Branch Manager | `manager@aaib.test` |
| Staff | `staff@aaib.test` |
| Technician | `technician@aaib.test` |
| Auditor | `auditor@aaib.test` |

Password for all: `Aaib@Test2026`

## 2. Daily commands

| Task | Command |
|---|---|
| Start | `docker compose up -d` |
| Start after changing files in `docker\` | `docker compose up -d --build` |
| Show the state | `docker compose ps` |
| Messages of PHP | `docker compose logs -f backend` (stop with Ctrl+C) |
| Messages of Nginx | `docker compose logs -f frontend` |
| Database log | `docker compose logs -f db` |
| Open a shell in the container | `docker compose exec backend bash` |
| PHP version | `docker compose exec backend php -v` |
| Install PHP packages | `docker compose exec backend composer install` |
| New migrations | `docker compose exec backend php spark migrate` |
| Restart | `docker compose restart` |
| Stop | `docker compose down` |

> **Never use `docker compose down -v` to restart.** The `-v` deletes the volumes: the whole database, all uploaded
> files and the backups inside them.

Changes in `frontend` (pages, CSS, JavaScript) and `backend` (PHP) are visible at once. A changed `.env` port needs `docker compose up -d`.

`php spark migrate:refresh` also **deletes all data**. Use it only on a test system.

## 3. phpMyAdmin

Open <http://localhost:8081>.

- User: `aaib_user`
- Password: the value of `DB_PASSWORD` in `.env`

Use it to look at data. Changes made there skip the rules and the audit log.

### MySQL Workbench

Create a connection with host `127.0.0.1`, port `3311`, user `aaib_user`, the password from `DB_PASSWORD` and the
schema `aaib_inventory_system`. Port 3306 would be a MySQL installed on Windows, not this one. Another port: set
`DB_HOST_PORT` in `.env`, then run `docker compose up -d`.

## 4. Settings and passwords

| Setting in `.env` | Meaning |
|---|---|
| `CI_ENVIRONMENT` | `development` shows error details; `production` hides them |
| `APP_PORT`, `PMA_PORT` | Ports on your computer |
| `DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD` | Used by MySQL when it is first created, and by the application |
| `app.baseURL` | Address of the application; follows `APP_PORT` |
| `AAIB_SCHEDULER` | `on` (or missing): the backend container runs the automatic jobs. `off`: it does not |
| `email.*` | Mail server |

The MySQL administrator (`root`) password is in `docker\secrets\db_root_password.txt`. The application never gets it.

`.env` and `docker\secrets` are ignored by Git. Never send them to anybody.

MySQL stores its passwords in the database volume at the first start. Changing `.env` later does not change them there.

## 5. Where data is kept

| Volume | Content |
|---|---|
| `aaib-inventory_db_data` | Database |
| `aaib-inventory_writable` | Uploads, sessions, logs, backups |
| `aaib-inventory_vendor` | PHP packages; updated automatically when `composer.lock` changes |

They survive a restart, `docker compose down` and a rebuild.

## 6. E-mail (optional)

Without e-mail, notifications appear only inside the application, and "Forgot password" cannot send a link. In
development the link is written to the log instead:

```powershell
docker compose exec backend bash -c "grep -h 'reset link' writable/logs/*.log | tail -n 1"
```

An administrator can also set a temporary password on the employee's page.

For real e-mail:

1. In `.env`, remove the `#` in front of the `email.` lines and enter the data of your mail server. For port 587 use
   `email.SMTPCrypto = tls`, for port 465 `ssl`. `email.fromEmail` is the sender address. The password stays in `.env`; it is never
   shown in the application and must never go to GitHub.
2. Sign in as Super Admin → **Notification Settings** → *Send test e-mail*. The message goes to your own address.
3. Switch on *Also send notifications by e-mail* and save. Password links are sent even without this switch.

The page tells you what is missing. *E-mail delivery* lists what was sent and why something failed. A refused message is tried again
after 5 minutes, 30 minutes, 2 hours and 12 hours, then it counts as failed; *Send failed messages again* puts it back in the queue.
Each employee can switch off e-mail for a category under *Notifications* → *E-mail preferences*.

## 7. Automatic jobs, updates and backups

### Automatic jobs

The `backend` container starts `php spark aaib:schedule` every minute. No other program or open browser is needed; Docker must be running.

| Job | Usual interval |
|---|---|
| Create due maintenance, maintenance reminders, low-stock warnings | every hour |
| Ticket due dates (soon due, overdue, not answered) | every 15 minutes |
| Send e-mails | every minute |
| Warranty reminders, remove old notifications and logs, backup | once a day |

Change the intervals in **Notification Settings**. *Automatic jobs* on that page shows when each job ran and what it did. Nobody gets the
same reminder twice, even when the container restarts or a job is started by hand.

```powershell
docker compose exec backend php spark aaib:schedule          # jobs that are due
docker compose exec backend php spark aaib:schedule --all    # all jobs now
docker compose exec backend cat writable/logs/scheduler-last-run.log
```

**Production.** The same container does the work, so nothing else has to be set up. If the server should do it instead, set
`AAIB_SCHEDULER = off` in `.env`, run `docker compose up -d`, and add this line to cron on the server:

```
* * * * * cd /path/to/project && docker compose exec -T backend php spark aaib:schedule
```

With several backend containers, two runs at the same moment are harmless: a lock in the database lets only one work.
`php spark aaib:schedule --all` runs every job once.

### Updates

After an update of the code, save the database first and then run the new migrations. Existing records are kept.
`--build` is needed when files in `docker` have changed.

**Coming from the version with one `app` container** (before 31 December 2026): use `docker compose up -d --build --remove-orphans` once. It removes the old
container, not the data: `.env`, passwords, database and uploads stay. The addresses of the pages are the same as before.

```powershell
docker compose exec backend php spark aaib:backup
docker compose up -d --build
docker compose exec backend php spark migrate
```

### Backups

The scheduler saves the database and the uploads once a day, inside the volume. Before every update, and whenever you want:

```powershell
docker compose exec backend php spark aaib:backup
docker compose exec backend php spark aaib:restore-test      # proves that it can be restored
docker compose cp backend:/var/www/html/writable/backups D:\aaib-backup
```

The last line copies the backups to another drive. Do that every day. Restoring: [BACKUP.md](BACKUP.md).

## 8. Git and GitHub

The project is on <https://github.com/chamodmanubasha7/AAIB-Inventory-Ticketing-Management-System-App>. Downloading it, branches, daily work and pull requests are described
in [DEVELOPMENT-GUIDELINES.md](DEVELOPMENT-GUIDELINES.md).

**Check that no secret is included** before you push. The first command must show nothing. The second must show three lines.

```powershell
git ls-files | Select-String '(^|/)\.env$|^\.env\.production$|secrets/.*\.txt|^backend/vendor/|\.(sql|gz|pem|key|pfx)$|^backend/writable/(logs|uploads|backups|session)/.*\.(log|jpg|png|pdf)$'
git check-ignore .env .env.production docker/secrets/db_root_password.txt
```

Everybody can read a public repository. *Settings* → *General* → *Change visibility* makes it private. If a password ever reaches GitHub, change that password; deleting the file is not enough.

## 9. Real use

This setup is for development. A server needs its own configuration, with HTTPS, without phpMyAdmin and without test accounts: [DEPLOYMENT.md](DEPLOYMENT.md).

## 10. Problems

| Message or symptom | Solution |
|---|---|
| `Bind for 127.0.0.1:8080 failed: port is already allocated` | Another program uses the port. Change `APP_PORT` in `.env`, then `docker compose up -d` |
| `Run docker\setup.ps1 first …` | `.env` is missing or has no `DB_PASSWORD`: section 1, step 2 |
| `Cannot connect to the Docker daemon` or `dockerDesktopLinuxEngine` | Start Docker Desktop and wait |
| "Something went wrong", and the log says "Table … doesn't exist" | Run the migrations: section 1, step 4 |
| `Access denied for user 'aaib_user'` | `.env` has another password than the database volume. Put the former password back. |
| "The system is not available right now" | The backend is stopped or still starting: `docker compose ps`, then `docker compose logs backend` |
| "The system cannot be reached" | Docker is stopped, or the network is down |
| Page looks old after a change | Reload with Ctrl+F5 |
| Links in e-mails or on printed pages point to the wrong address | Set `APP_PORT`; `app.baseURL` in `.env` follows it |
| `container aaib-inventory-db-1 is unhealthy` | Read `docker compose logs db`, then try `docker compose up -d` again |
| "The automatic jobs are not running" in Notification Settings | `docker compose up -d --build`, wait two minutes. Then read `backend/writable/logs/scheduler-last-run.log` (section 7) |
| "Something went wrong" | `docker compose exec backend bash -c "tail -n 30 writable/logs/*.log"` |
