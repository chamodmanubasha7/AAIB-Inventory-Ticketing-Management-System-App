# AAIB Inventory & Ticketing Management System

A web and mobile inventory and ticketing management system for the **Agriculture and Agrarian Insurance Board (AAIB)**, Sri Lanka, the public institution for agricultural insurance. It manages
inventory, assets, maintenance requests, issue reporting and ticket workflows of the head office and the branches in one place.

**State:** complete and tested in the development system. Not in production yet: server, domain, mail account and the acceptance test by AAIB are missing.

[Installation](#installation) · [Frontend development](#frontend-development) · [Backend development](#backend-development) · [Branches](#branches-and-pull-requests) · [Documents](#documents)

## Main features

| Area | Features |
|---|---|
| Inventory | Asset register with pictures, categories, suppliers, warranty; stock with minimum quantity; purchases and deliveries |
| Requests | Equipment requests, approval, allocation, return with inspection, transfer between branches |
| Tickets | Report a problem, assign, comment, internal notes, response times, rating |
| Maintenance | Requests, schedules, calendar, work orders, inspections with checklists, spare parts, costs |
| Overview | Dashboards for each role, analytics, search, 68 reports as PDF, Excel and CSV |
| Mobile application | The same pages and functions as the website, for every role; also scanning of asset numbers, photos, push messages |
| Administration | 7 roles with 49 permissions, branches, departments, settings, notifications, audit log, daily backup |

## Technology

| Part | Folder | Technology |
|---|---|---|
| Frontend | `frontend` | HTML5, CSS3, Bootstrap 5.3, JavaScript without a framework, Chart.js, Bootstrap Icons; served by Nginx |
| Backend | `backend` | PHP 8.4, CodeIgniter 4.7, REST API |
| Mobile application | `mobile` | Flutter (Dart), Riverpod, Dio, GoRouter; Android first, prepared for iOS |
| Database | Docker volume | MySQL 8.4 |
| Infrastructure | `docker` | Docker Compose, Nginx |

```mermaid
flowchart LR
    H[Phone] -->|"/api/v1/"| N
    B[Browser] -->|"localhost:8080"| N["frontend: Nginx"]
    N -->|"pages, CSS, JavaScript"| B
    N -->|"/api/"| P["backend: CodeIgniter 4"]
    P --> D[(MySQL)]
```

The browser has one address for pages and API. The frontend never reaches the database. People sign in with a session cookie that scripts cannot read; every change needs a CSRF
token; the backend checks role and record of every request. Styles, icons and scripts are stored in the project. Node.js is not needed.

## Folders

```
frontend/              Everything the browser shows
├── pages/             One module for each page
├── components/        Menu, header, footer, bell, dialog
└── assets/            css, js, images, icons, libraries
backend/               CodeIgniter 4
├── app/               Config, Controllers, Models, Services, Filters, Database, Validation …
├── public/            The only folder the web server may show
├── tests/             Automated tests
└── writable/          Logs, sessions, uploads (private)
mobile/                Mobile application (Flutter)
docker/                Settings of Nginx, Apache, PHP, MySQL; setup scripts
docs/                  Documentation
docker-compose.yml     Development; docker-compose.production.yml is for a server
.env.example           Example of the settings, without passwords
```

## Installation

Needs only [Git](https://git-scm.com/download/win) and [Docker Desktop](https://www.docker.com/products/docker-desktop/). No XAMPP, PHP or MySQL on your computer. In Windows PowerShell:

**1. Get the project:**

```powershell
git clone https://github.com/chamodmanubasha7/AAIB-Inventory-Ticketing-Management-System-App.git
cd AAIB-Inventory-Ticketing-Management-System-App
git switch develop
```

**2. Docker.** The script creates `.env` with random passwords:

```powershell
powershell -ExecutionPolicy Bypass -File docker\setup.ps1
docker compose up -d --build
```

**3. Database:** tables, needed data, and either the first administrator or test accounts:

```powershell
docker compose exec backend php spark migrate
docker compose exec backend php spark db:seed InitialSeeder
docker compose exec backend php spark db:seed SuperAdminSeeder     # asks for the first administrator
docker compose exec backend php spark db:seed DemoSeeder           # or: test accounts, only for development
```

**4.** Open <http://localhost:8080>. phpMyAdmin is at <http://localhost:8081>. Port in use? Add `-AppPort 8082` to the first command of step 2.

## Running

```powershell
docker compose up -d                                       # start
docker compose ps                                          # state
docker compose logs --tail 50 backend                      # messages
docker compose exec backend php spark aaib:backup          # backup
docker compose down                                        # stop, data stays
```

**Never use `docker compose down -v`.** It deletes the database and all uploaded files.

## Frontend development

**Start here: [docs/FRONTEND-GUIDE.md](docs/FRONTEND-GUIDE.md).** Branch `feature/frontend-design`, folder `frontend`. Install as above; the backend then runs in Docker and gives the pages real data.

- Save a file and press Ctrl+F5. Nothing has to be built.
- Pages: `frontend/pages`. Address of a page → module and endpoint: `frontend/assets/js/routes.js`.
- Design: `frontend/assets/css`; menu and header: `frontend/components`.

More: [Help for the frontend](docs/DEVELOPMENT-GUIDELINES.md#help-for-the-frontend).

## Backend development

Branch `feature/backend-development`, folder `backend`. Changed code is active at once.

- Endpoints with their permission: `backend/app/Config/Routes.php`. Business rules: `backend/app/Services`.
- Database changes only as a new migration: `docker compose exec backend php spark make:migration Name`.
- All tests, about 3 minutes: `docker compose exec backend bash tests/run-parallel.sh`.

## Mobile development

Branch `feature/mobile-app`, folder `mobile`. Needs Flutter and the Android SDK, and the backend running as above. Everything step by step, also for a real phone and for releases: [docs/MOBILE-SETUP.md](docs/MOBILE-SETUP.md).

```powershell
cd mobile
flutter pub get
flutter run --dart-define-from-file=config/development.json
```

## API

| | |
|---|---|
| Address | `/api`, for example <http://localhost:8080/api/health> |
| Set in | `API_BASE_URL` in `frontend/assets/js/api.js`; Nginx passes it on (`docker/nginx/default.conf`) |
| Answer | `{ "success": true, "message": "…", "data": … }` |
| Mobile | `/api/v1` is the same API; sign-in with a token instead of a cookie |
| Agreement | [docs/API-CONTRACT.md](docs/API-CONTRACT.md) |

## Settings

Everything is in `.env`, which never goes to GitHub, like `docker/secrets`.

| Setting | Meaning |
|---|---|
| `APP_PORT`, `PMA_PORT`, `DB_HOST_PORT` | Ports on your computer: application, phpMyAdmin, MySQL Workbench |
| `DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD` | Database; only the backend uses them |
| `CI_ENVIRONMENT` | `development` or `production` |
| `AAIB_SCHEDULER` | Automatic reminders, e-mails and backup |

All settings: [INSTALLATION.md](docs/INSTALLATION.md#4-settings-and-passwords).

## Branches and pull requests

| Branch | For |
|---|---|
| `main` | Stable and approved; nobody commits here directly |
| `develop` | Frontend and backend together, for testing |
| `feature/frontend-design` | Daily work of the frontend developer |
| `feature/backend-development` | Daily work of the backend developer |
| `feature/mobile-app` | Daily work on the mobile application |
| `feature/docker-configuration` | Changes of the containers |

`feature/…` → pull request → `develop` → tested → pull request → `main`. Never `git push --force`. How to do it, step by step: [DEVELOPMENT-GUIDELINES.md](docs/DEVELOPMENT-GUIDELINES.md).

## Documents

| Document | Content |
|---|---|
| [docs/INSTALLATION.md](docs/INSTALLATION.md) | Docker setup on Windows, commands, settings, e-mail, troubleshooting |
| [docs/PROJECT-ARCHITECTURE.md](docs/PROJECT-ARCHITECTURE.md) | Overview of web, mobile, API and database on one page |
| [docs/MOBILE-SETUP.md](docs/MOBILE-SETUP.md) | Mobile application: start, emulator, real phone, push messages, release |
| [docs/TESTING-REPORT.md](docs/TESTING-REPORT.md) | Checks of the mobile application and of the whole system on 31 December 2026 |
| [docs/SECURITY.md](docs/SECURITY.md) | How the system is protected, what to do in daily work |
| [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) | Installing on a real server, HTTPS, updates |
| [docs/BACKUP.md](docs/BACKUP.md) | Backup, restore, restore test |
| [docs/USER_GUIDE.md](docs/USER_GUIDE.md) | Modules, roles, and how to do each task |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Frontend and backend, business logic, sign-in and roles, folders, open questions |
| **[docs/FRONTEND-GUIDE.md](docs/FRONTEND-GUIDE.md)** | First day and daily work of the frontend developer, on one page |
| **[docs/API-CONTRACT.md](docs/API-CONTRACT.md)** | Agreement between frontend and backend: all 263 endpoints with permission, fields, answers, errors and examples |
| **[docs/DEVELOPMENT-GUIDELINES.md](docs/DEVELOPMENT-GUIDELINES.md)** | Who changes what, branches, daily work, pull requests |
| [docs/RESTRUCTURING.md](docs/RESTRUCTURING.md) | Division into frontend and backend: plan, decisions, problems, [files](docs/RESTRUCTURING_FILES.md) |
| [docs/DATABASE.md](docs/DATABASE.md) | ER diagrams by area, main relationships, business rules |
| [docs/DATA_DICTIONARY.md](docs/DATA_DICTIONARY.md) | Every table and column, complete ER diagram |
| [docs/TESTING.md](docs/TESTING.md) | How to run the tests, what they cover |
| [docs/CLEANUP_REPORT.md](docs/CLEANUP_REPORT.md) | Audit and cleanup: what was removed, what stays and why, results |
| [docs/INTEGRATION_REPORT.md](docs/INTEGRATION_REPORT.md) | Inspection of the whole project, problems found and corrected, changed files |
| [docs/TEST_REPORT.md](docs/TEST_REPORT.md) | Test cases with results |
| [docs/DATABASE_INTEGRITY.md](docs/DATABASE_INTEGRITY.md), [SECURITY_AUDIT.md](docs/SECURITY_AUDIT.md), [PERFORMANCE.md](docs/PERFORMANCE.md) | Audit reports |
| [docs/UAT_PLAN.md](docs/UAT_PLAN.md) | Test plan and forms for the people at AAIB |
| [docs/ACCEPTANCE.md](docs/ACCEPTANCE.md) | Final checklist, known limitations |

## Problems?

| What you see | What to do |
|---|---|
| Port already in use | Another number for `APP_PORT` in `.env`, then `docker compose up -d` |
| "The system is not available right now" | `docker compose ps`; the backend must be `healthy`. Otherwise `docker compose logs backend` |
| Page looks old after a change | Ctrl+F5 |

More: [INSTALLATION.md](docs/INSTALLATION.md#10-problems).
