# Production deployment

For the person who puts the system on a server. Backups and restoring: [BACKUP.md](BACKUP.md).

**State:** the production configuration was built and tested on a Windows computer with Docker Desktop, over HTTPS with a local
certificate. It has **not** been installed on a real server yet, because server, domain name and mail account have not been chosen.

## 1. Where it can run

| Option | Suitable? | Remarks |
|---|---|---|
| Virtual server with Docker (Ubuntu 24.04 LTS), at a provider or in the AAIB data centre | **Recommended** | 2 processors, 4 GB memory, 40 GB disk are a reasonable start. Everything in this document applies as written |
| Cloud virtual machine (AWS, Azure, Google) | Yes | The same steps. Open only ports 80 and 443 in the firewall of the provider |
| Container platforms (Cloud Run, ECS, App Service) | With changes | They expect a separate database service and separate file storage. Uploads, sessions and backups are files here |
| Shared web hosting without Docker | Not with these files | Needs PHP 8.2 or newer with `intl`, `mysqli`, `gd`, `zip`, `mbstring`, a MySQL 8 database, shell access and a cron job. The backend's document root must point to `backend/public`, the pages come from `frontend`, and `/api` must lead to the backend. If the provider cannot do that, do not use it, because `.env` and uploads would be reachable |
| A Windows computer with Docker Desktop | Only for trials | It stops when the user signs out or Windows restarts for an update |

Clarify first: may the data (employee names, assets) be stored outside AAIB or outside Sri Lanka? That decides between the first two options.

## 2. How production is built

```mermaid
flowchart LR
    U["Employees (browser)"] -->|"HTTPS 443"| P
    subgraph server["Server with Docker"]
        subgraph front["network: front"]
            P["proxy: Caddy, certificate, HTTPS"]
        end
        subgraph mid["networks front and middle"]
            F["frontend: Nginx, pages"]
        end
        subgraph both["networks middle and back"]
            A["backend: Apache, PHP, CodeIgniter, scheduler"]
        end
        subgraph back["network: back, no internet"]
            D[("db: MySQL 8.4")]
        end
        P -->|"HTTP 80"| F
        F -->|"/api/"| A
        A -->|"3306"| D
        V1[["volume writable: uploads, sessions, logs"]] --- A
        V2[["volume db_data"]] --- D
        B[["folder BACKUP_DIR"]] --- A
    end
    A -->|"SMTP"| M["AAIB mail server"]
    B -.->|"copy every day"| O["Other place"]
```

| | Development: `docker-compose.yml` | Production: `docker-compose.production.yml` | Automated tests |
|---|---|---|---|
| Project name, volumes | `aaib-inventory` | `aaib-production` | – |
| Settings | `.env` | `.env.production` | `phpunit.dist.xml` |
| Database | `aaib_inventory_system` | its own, in its own volume | `aaib_test_…`, rebuilt for each run |
| Code | the folders `frontend` and `backend`, changes are visible at once | inside two images, read-only | `backend` |
| Error details in the browser | yes | never | – |
| Open ports | only for this computer | 80 and 443; frontend, backend and database are not reachable directly | – |
| phpMyAdmin | yes | no | – |
| Test packages, Composer | yes | no | yes |

Further protection in production: the backend runs without root rights, without Linux capabilities and with a read-only file
system; the database has no way to the internet; container logs are limited to 5 files of 10 MB; containers restart by themselves; memory is limited.

## 3. Installation on Ubuntu

**1. Prepare.** Point the domain name to the server. Install Docker as described on
[docs.docker.com](https://docs.docker.com/engine/install/ubuntu/). Allow only what is needed:

```bash
sudo ufw allow OpenSSH && sudo ufw allow 80/tcp && sudo ufw allow 443/tcp && sudo ufw enable
```

Docker opens its own ports past `ufw`. That is fine here, because only the proxy publishes ports.

**2. Get the code.** The branch `main` must contain the project, so merge `develop` first ([DEVELOPMENT-GUIDELINES.md](DEVELOPMENT-GUIDELINES.md#branches-and-pull-requests)):

```bash
sudo mkdir -p /opt/aaib && sudo chown "$USER" /opt/aaib
git clone https://github.com/chamodmanubasha7/AAIB-Inventory-Ticketing-Management-System-App.git /opt/aaib
cd /opt/aaib
```

**3. Create the settings** with new random passwords:

```bash
sudo sh docker/setup-production.sh inventory.example.lk public /var/backups/aaib
sudo nano .env.production
```

| Second word | Certificate |
|---|---|
| `public` | Free, from Let's Encrypt, renewed automatically. The domain must be reachable from the internet |
| `internal` | Signed by Caddy itself, for an office network. Every computer must be told to trust it |
| `files` | From AAIB: save it as `docker/certs/site.crt` and `docker/certs/site.key` |

Enter the mail server in `.env.production` (`MAIL_PROTOCOL=smtp`, host, user, password, sender). Special characters: put the value in single quotes.

**4. Start:**

```bash
alias aaib='sudo docker compose --env-file .env.production -f docker-compose.production.yml'
aaib up -d --build
aaib exec backend php spark migrate
aaib exec backend php spark db:seed InitialSeeder
aaib exec backend php spark aaib:create-admin
aaib ps
```

The alias is a short form for this terminal window. All four services must show `Up`; `frontend`, `backend` and `db` also `healthy`.
Never run `DemoSeeder`; it refuses to work in production.

**5. Go through the checklist in section 5.**

### Trying it on Windows first

```powershell
powershell -ExecutionPolicy Bypass -File docker\setup-production.ps1 -Domain localhost -Tls internal -HttpPort 8880 -HttpsPort 8443 -BackupDir D:\aaib-backup
docker compose --env-file .env.production -f docker-compose.production.yml up -d --build
docker compose --env-file .env.production -f docker-compose.production.yml exec backend php spark migrate
docker compose --env-file .env.production -f docker-compose.production.yml exec backend php spark db:seed InitialSeeder
docker compose --env-file .env.production -f docker-compose.production.yml exec backend php spark aaib:create-admin
```

Open <https://localhost:8443>. The browser warns about the certificate, because only this computer signed it. The development system keeps running beside it.
Stop the trial with `docker compose --env-file .env.production -f docker-compose.production.yml down`.

## 4. Operation

| Task | Command (with the alias) |
|---|---|
| State | `aaib ps` |
| Messages of the web server and PHP | `aaib logs --tail 100 backend` |
| Messages of the application | `aaib exec backend sh -c 'tail -n 50 writable/logs/log-*.log'` |
| Sign-ins, refused pages, changes | In the application: *Audit Logs* |
| Reminders, e-mails, backups | In the application: *Notification Settings* → *Automatic jobs* |
| Look into the database | `aaib exec db sh -c 'MYSQL_PWD=$MYSQL_PASSWORD mysql -u$MYSQL_USER $MYSQL_DATABASE'` |
| Stop, start | `aaib stop`, `aaib start` |

**Update:**

```bash
aaib exec backend php spark aaib:backup
git pull
aaib up -d --build
aaib exec backend php spark migrate
```

The site shows "not available right now" for some seconds. **Going back:** `git checkout <former version>`, `aaib up -d --build`, and if a migration
had already run, restore the backup.

**Never** use `down -v`: it deletes the database and the uploads.

**Changing the database password** in `.env.production` alone is not enough: MySQL keeps the password from the first start. Change it in MySQL first
(`ALTER USER`), then in the file, then `aaib up -d`.

**Security updates.** Once a month: `aaib build --pull`, then `aaib up -d`. Also `aaib pull proxy db`.
Read the release notes before moving to a new main version of MySQL or CodeIgniter.

**Logs.** Application logs are kept for 60 days, container logs up to 50 MB for each container. Production records warnings and errors, not debug details.
Password links and cookies are left out of the access logs.

**Monitoring.** Docker checks `/api/health` in the container every 30 seconds; it needs the application and the database. The address is not reachable from outside.
Outside monitoring can watch `/login`.

**Another program for the schedule.** The backend container does it by itself. For cron instead, set `AAIB_SCHEDULER=off` and call `aaib:schedule` every minute.

**Mobile application.** It uses the same server through `/api/v1/` and needs a valid HTTPS certificate. Building and signing it, and the Firebase key for push
messages: [MOBILE-SETUP.md](MOBILE-SETUP.md). Without the key everything works except push messages.

## 5. Checklist after the installation

Tick only what you have really checked on the server.

| # | Check | How | Done |
|---|---|---|---|
| 1 | `https://…/login` opens without a certificate warning | Browser on another computer | ☐ |
| 2 | `http://…` leads to `https://…` | Browser | ☐ |
| 3 | An unknown address shows a friendly page without technical details | `https://…/abc` | ☐ |
| 4 | `https://…/.env` gives an error, never a file | Browser | ☐ |
| 5 | Database is not reachable from outside | From another computer: `Test-NetConnection <server> -Port 3306` must fail | ☐ |
| 6 | No test accounts | *User Management*: no address ending in `@aaib.test` | ☐ |
| 7 | Passwords differ from the development system | Compare the files on the server only | ☐ |
| 8 | Uploading a picture works, and it is there after `aaib up -d --force-recreate backend` | Profile picture | ☐ |
| 9 | E-mail arrives | *Notification Settings* → *Send test e-mail*, then *Forgot password* | ☐ |
| 10 | Audit log shows the address of the visitor, not `172.30.7.…` or `172.30.8.…` | *Audit Logs* after a sign-in from another computer | ☐ |
| 11 | Automatic jobs run | *Notification Settings* → *Automatic jobs* | ☐ |
| 12 | A backup exists and can be restored | `aaib exec backend php spark aaib:restore-test` | ☐ |
| 13 | Backups are copied to another place | Look there | ☐ |
| 14 | Everything starts again after a restart of the server | `sudo reboot` | ☐ |
| 15 | `.env.production` can only be read by the administrator | `ls -l .env.production` shows `-rw-------` | ☐ |
| 16 | Real branches, departments, employees, roles and settings are entered | In the application | ☐ |
| 17 | Users have accepted the system | [UAT_PLAN.md](UAT_PLAN.md), signed | ☐ |
