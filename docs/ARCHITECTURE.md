# Architecture

State: 31 December 2026, after the division into frontend and backend ([RESTRUCTURING.md](RESTRUCTURING.md)). This document describes the code that is in the project, not a plan for later.

| Phase 1 deliverable | Where |
|---|---|
| 1. Existing project analysis | Section 1 |
| 2. System architecture | Section 2 |
| 3. Complete MySQL schema | [DATA_DICTIONARY.md](DATA_DICTIONARY.md): every column, key, default and index |
| 4. ER diagram | [DATA_DICTIONARY.md](DATA_DICTIONARY.md#complete-er-diagram) (complete), [DATABASE.md](DATABASE.md) (by area) |
| 5. Relationships and business logic | Sections 3 and 4, [DATABASE.md](DATABASE.md) |
| 6. Folder structure | Section 6 |
| 7. Authentication and authorization | Section 5 |
| 8. Roadmap | Section 7 |
| Missing requirements and risks | Section 8 |

## 1. Existing project

| Item | Found |
|---|---|
| Framework | CodeIgniter 4.7.7, needs PHP 8.2 or newer |
| Frontend | HTML, CSS, Bootstrap 5.3 and plain JavaScript in `frontend`: 13 shared scripts and one module for each page. No Node.js, no build step |
| Controllers | 47 files in `backend/app/Controllers/Api`; they answer with JSON. Most are thin and call a service |
| Services | 29 files, with the business rules |
| Models | 40 files, for searches and lists |
| Views | 7 PHP files, only for what the server itself writes: PDF, e-mail, command-line errors |
| Endpoints | 263, in one file, `backend/app/Config/Routes.php`; everything except sign-in, password reset, logo and health check needs a signed-in user. List: [API-CONTRACT.md](API-CONTRACT.md) |
| Migrations | 11, creating 55 tables |
| Seeders | `InitialSeeder` (needed data), `SuperAdminSeeder` (first administrator), `DemoSeeder` (test accounts, refuses production) |
| Environment | Docker Compose: `frontend`, `backend`, `db`, `phpmyadmin`. Production: `proxy`, `frontend`, `backend`, `db`, see [DEPLOYMENT.md](DEPLOYMENT.md) |
| Authentication | Session sign-in, remember me, password reset, forced password change, sign-in limit |
| Libraries for the application | `dompdf` (PDF), `phpspreadsheet` (Excel) |
| Libraries for tests | `phpunit` |
| Database settings | In `.env`, created by `docker\setup.ps1` |
| Tests | 169, see [TEST_REPORT.md](TEST_REPORT.md) |
| Version control | GitHub, with the branches `main`, `develop`, `feature/backend-development` and `feature/frontend-design`: [DEVELOPMENT-GUIDELINES.md](DEVELOPMENT-GUIDELINES.md) |

All 27 tables requested for phase 1 exist. The others are:

| Table | Why it is needed |
|---|---|
| `locations` | Rooms inside a branch |
| `password_resets` | Reset links that expire and work once |
| `remember_tokens` | Browsers that stay signed in |
| `number_sequences` | References without duplicates |
| `asset_files`, `maintenance_attachments` | Pictures and documents |
| `asset_history` | Life of an asset, readable without the audit log |
| `stock_items`, `stock_levels` | An article is described once; its quantity is kept for each branch |
| `purchases`, `purchase_items`, `deliveries` | Orders with partial deliveries |
| `maintenance_requests` | Request and its approval, separate from the job that follows |
| `maintenance_assignments`, `maintenance_work_orders` | Every technician of a job; the written order |
| `maintenance_checklist_templates`, `maintenance_checklist_items` | Questions that AAIB can change |
| `maintenance_inspections`, `maintenance_inspection_results` | Inspections with their own copy of the questions |
| `maintenance_expenses` | Labour, services, transport and other cost |
| `maintenance_history` | Every step of requests, jobs and schedules, with earlier versions |
| `ticket_sla_policies` | Response and resolution target of each priority |
| `ticket_status_transitions` | Allowed steps between ticket statuses, and who may take them |
| `ticket_feedback` | Ratings, including withdrawn ones |
| `notification_preferences`, `notification_templates` | Who does not want e-mail for a category; e-mail texts changed by AAIB |
| `notification_logs`, `scheduled_notification_logs` | Result of every e-mail and of every automatic job |
| `report_export_logs` | Who exported or printed which report, with its filters |

No duplicate tables were found.

## 2. System architecture

```mermaid
flowchart LR
    subgraph browser["Browser: files of frontend/"]
        P["Page module"] --> J["api.js"]
    end
    subgraph server["backend/"]
        F["Filters: CSRF, auth, perm"] --> C[Controller]
        C -->|check input| V[Validation rules]
        C -->|change data| S[Service]
        C -->|read lists| M[Model]
        S --> A["Audit and notifications"]
    end
    N["Nginx"] -->|"pages, CSS, JavaScript"| P
    J -->|"/api/…, JSON"| N
    N -->|"/api/"| F
    S --> D[(MySQL)]
    M --> D
    A --> D
```

| Layer | Folder | Responsibility | Must not |
|---|---|---|---|
| Page | `frontend/pages` | Turn the data of one endpoint into HTML, always escaped | Decide who may do something; contain data |
| Shared scripts | `frontend/assets/js` | Requests, forms, messages, lists, charts, sign-in state | Know business rules |
| Filter | `backend/app/Filters` | Signed in? Has the permission? Security headers | Know business rules |
| Controller | `backend/app/Controllers/Api` | Read and validate input, call a service, answer with JSON | Change stock or status itself |
| Service | `backend/app/Services` | Business rules, transactions, row locks, audit, notifications | Know about HTTP |
| Model | `backend/app/Models` | Search, filter, sort, paginate | Decide who may do something |
| Validation | `backend/app/Validation`, rules in controllers | Input format | – |
| Command | `backend/app/Commands` | Jobs without a browser: automatic jobs, backup, restore, first administrator | – |

The frontend has no database password and no way to MySQL. It hides buttons nobody may use, but only for convenience: the backend checks every request again.

### How a page is shown

1. Nginx sends `index.html` for every page address, and `login.html` for the sign-in pages.
2. `app.js` asks `GET /api/auth/me` for the user, the permissions and the settings. A signed-out visitor goes to the sign-in page.
3. `router.js` finds the address in `routes.js`, loads the page module and the data of its endpoint, and shows the result. Further clicks load only data, not the whole page.
4. A form is sent by `forms.js` through `api.js`. Errors of single fields appear beside the field, other messages above the page.

| File in `frontend/assets/js` | Task |
|---|---|
| `api.js` | The only place that calls the backend: addresses, JSON, files, CSRF token, errors |
| `auth.js` | Who is signed in, `can()`, sign-out, session ended |
| `app.js`, `router.js`, `routes.js` | Start, menu, page addresses, browser history |
| `ui.js`, `format.js` | Escaping (`html` template), form fields, tables, badges, dates and amounts |
| `forms.js`, `form-errors.js`, `lists.js` | Forms, confirmations, dependent fields; search, filter, sorting and paging without reloading |
| `charts.js`, `notifications.js`, `login.js` | Charts; bell; sign-in pages |

**Why services and not only MVC?** One action often changes several tables. Completing a repair changes the job, the asset, the
ticket, the history, the audit log and the notifications. A service does this in one transaction, and the
same rule holds whether it is started by a page or by a command.

**Services instead of libraries.** `backend/app/Libraries` only holds the common form of the answers (`Api`, `ApiExceptionHandler`). CodeIgniter's service container (`backend/app/Config/Services.php`) already
gives shared objects: `service('stock')`, `service('tickets')`. A second place for the same kind of class would only confuse.

**Reusable parts.** `MasterController` serves six simple lists (branches, departments, locations, categories, suppliers, ticket
categories). On the pages, `ui.js` creates form fields, status badges and tables, and `pages/shared` holds parts used by several modules. `ReportService` defines all 68 reports, so
the screen, PDF and Excel always show the same data. `ExportService` writes the PDF and Excel files for reports and for the asset list.

### Containers

```mermaid
flowchart TB
    subgraph dev["Development: docker-compose.yml, one computer"]
        B1[Browser] -->|"localhost, port 8080"| F1["frontend: Nginx"]
        F1 -->|"/api/"| A1["backend: Apache, PHP, scheduler"]
        B1 -->|"localhost, port 8081"| M1[phpMyAdmin]
        A1 --> D1[(MySQL)]
        M1 --> D1
    end
    subgraph prod["Production: docker-compose.production.yml, server"]
        B2[Browser] -->|HTTPS| P2["proxy: Caddy"]
        P2 --> F2["frontend: Nginx"]
        F2 -->|"/api/"| A2["backend: Apache, PHP, scheduler"]
        A2 --> D2[(MySQL, no way in or out)]
        A2 --> S2["SMTP server of AAIB"]
        A2 --> K2["Folder for backups"]
    end
```

Pages and API have the same address. So the session cookie works without cross-origin rules (CORS), and `SameSite` protects it.
MySQL also has the port 3311 in development, open only for programs on this computer (MySQL Workbench); in production it has none.

### How the modules are connected

```mermaid
flowchart LR
    REQ[Equipment requests] --> ALC[Allocation] --> RET[Returns]
    ALC --> AST[Assets]
    RET --> AST
    ALC --> STK[Stock]
    TRF[Transfers] --> AST
    TRF --> STK
    PUR[Purchases] --> STK
    TKT[Tickets] --> MNT[Maintenance]
    TKT -.about.-> AST
    MNT --> AST
    MNT -->|spare parts| STK
    ALL["every module"] --> NTF[Notifications, e-mail]
    ALL --> AUD[Audit log]
    ALL --> REP[Dashboards, reports, search]
```

## 3. Main relationships

| Relationship | Type | Meaning |
|---|---|---|
| roles – permissions | many to many | through `role_permissions` |
| roles – users | one to many | each user has exactly one role |
| branches – users, assets, tickets | one to many | decides who sees a record |
| assets – asset_allocations | one to many | many over time, only one active |
| equipment_requests – asset_allocations | one to zero or one | a request is issued at most once |
| stock_items – equipment_requests, asset_allocations, asset_transfers | one to many | each of these records is about one asset or about a quantity of one stock item |
| asset_transfers – stock_transactions | one to two | `transfer_out` when sent, `transfer_in` when received |
| asset_allocations – asset_returns | one to many | a rejected return can be requested again |
| stock_items – branches | many to many | through `stock_levels`, with the quantity |
| purchases – deliveries | one to many | goods can arrive in parts |
| deliveries – stock_transactions | one to many | each received line changes the stock |
| tickets – ticket_assignments | one to many | keeps earlier technicians, with due date and result |
| tickets – ticket_feedback | one to many | many over time, only one valid |
| ticket_comments – ticket_comments | one to many | replies, one level deep |
| tickets – maintenance_records | one to many | optional; maintenance can exist without a ticket |
| maintenance_schedules – maintenance_records | one to many | each due date creates one job |
| maintenance_requests – maintenance_records | one to zero or one | an approved request opens exactly one job |
| maintenance_records – maintenance_work_orders | one to zero or one | asset, technician and dates come from the job |
| maintenance_records – maintenance_inspections | one to many | |
| maintenance_inspections – maintenance_requests | one to zero or one | follow-up of a failed inspection |
| stock_transactions – spare_part_usages | one to zero or one | empty for parts bought directly; kept by the application, not by a unique key |

**Normalisation.** The schema follows third normal form with a few deliberate copies: `stock_levels.quantity`, `assets.status`,
`tickets.technician_id` and `purchase_items.received_quantity` could be calculated from history. They are stored because almost every
page needs them. The service that writes the history changes the copy in the same transaction.

## 4. Business logic

| Process | How it works | Protection |
|---|---|---|
| Individual assets | One row in `assets`, ID such as `AAIB-COM-00001` | Unique `asset_code` and `serial_number` |
| Quantity stock | `stock_levels`, one row for each item and branch | Unique pair, `CHECK (quantity >= 0)` |
| Stock in and out | Create a transaction, lock the level row, check, change, save quantity before and after | Row lock: two people cannot issue the same last item |
| Adjustment | Waits as `pending`; stock changes only on approval | Not by the person who recorded it |
| Equipment request | `submitted` → `under_review` → `approved` → `issued`, or `rejected`, `cancelled` | Nothing is reserved or taken from stock before the issue |
| Allocation | Issue an asset or a quantity from stock; an asset becomes `allocated` | Unique `active_asset_id`: one holder at a time |
| Return | Request → inspection, if needed `further_inspection`; condition decides the new status | Allocation is closed, never deleted |
| Branch transfer | `requested` → `under_review` → `approved` → `dispatched` → `received`, or `rejected`, `cancelled` | Reviewed by the sending branch, confirmed by the receiving one; both are told. Asset must be free; its branch changes only on arrival. Stock leaves at dispatch and is added on arrival |
| Asset history | Every step writes a row with the number of its record, for example `ALC-2026-00001` | No page to edit or delete |
| Ticket creation | Reference such as `TKT-2026-00001`, first history row | Unique `ticket_no`; requester and status never come from the form; the asset is not changed |
| Assignment | New row in `ticket_assignments`; the former one becomes `reassigned` and gets an end time | Only active technicians; Branch Managers only in their branch |
| Ticket status | Only active steps in `ticket_status_transitions`, for the people named there | `TicketWorkflowService` refuses steps that make no sense, such as closing an unsolved ticket. Each step writes `ticket_history` |
| Priority, due date | Changed with a reason | Written to `ticket_history` |
| Targets (SLA) | `SlaService` adds the hours of the priority to the creation time, by the clock or in working hours only | No target, no due date, never late. *Pending* does not stop the clock |
| Ticket reminders | The scheduler reports tickets that are due soon, overdue or not answered | The date is stored after sending, so each date is reported once |
| Internal notes | Left out of pages, files and notifications for people who may not read them | Checked again when a file is opened |
| Feedback | Once for each solution; a manager can withdraw it with a reason, reopening withdraws it, too | Unique `active_ticket_id`; old feedback stays |
| Maintenance request | `submitted` → `under_review` → `approved` → `scheduled` → `in_progress` → `completed`, or `rejected`, `cancelled` | The same open problem is refused; another problem needs a confirmation |
| Maintenance job | `requested` → `scheduled` → `in_progress` (`pending`, `on_hold`) → `awaiting_approval` → `completed`, or `cancelled` | Completed only when somebody other than the sender approves the report. Only then the asset gets its new status |
| Work order | Optional. Its status follows the job | Without approval the work cannot start |
| Maintenance schedule | The scheduler creates jobs that are due and copies the checklist. All dates are counted from the first date | Unique schedule and date: no job twice. Missed dates are skipped and noted; disposed assets end the schedule |
| Inspection | Pass, fail, requires attention or not applicable; a finding is required for problems | Closed after *Finish*. A follow-up request or ticket is created by people, or automatically if set |
| Maintenance cost | Parts from stock plus expenses; drafts can be edited until the report is approved | Shown only with "View maintenance costs", and to the assigned technician |
| Spare parts | A part creates a normal `issue` transaction; an unused part goes back with `adjust_in` | One database transaction; a key in the form makes sure that sending it twice takes the part once |
| Notifications | One row for each receiver; e-mail is queued and sent by the scheduler. Text of internal notes never goes into an e-mail | A mail failure does not undo the work; retries after 5 minutes, 30 minutes, 2 hours and 12 hours |
| Automatic jobs | The app container calls `aaib:schedule` every minute; `SchedulerService` runs what is due | Database lock: one run at a time. Each job stores what it reported: no duplicates |
| Dashboards, analytics | Live queries of `DashboardService`, the three module services and `AnalyticsService`, limited like the lists. The branch filter only narrows what a person may see | Analytics marks each figure as measured, calculated or estimate |
| Reports | Total and sums are counted by MySQL over all rows. CSV reads line by line | Every export is written to `report_export_logs` and to the audit log |
| Audit | User, action, kind and number of the record, old and new values, address. Refused pages are recorded, too | No page to edit or delete; passwords and keys are left out |

**Transactions** use *read committed*. With MySQL's usual setting, a check after waiting for a lock would see the state from before the wait.
`BaseService` sets this; services must not start transactions in another way.

**Numbers without duplicates.** `number_sequences` is increased with one atomic SQL statement, so two people saving at the
same moment get different numbers. The unique key is the second safeguard. A number can be skipped, never repeated.

## 5. Authentication and authorization

### Sign-in

- Passwords are stored as a hash (`password_hash`), never as text.
- After sign-in the session gets a new ID and holds only the user's ID and a check value.
- The user is read from the database on every request. A deactivated account, or a password changed elsewhere, ends the session at once.
- Repeated failed sign-ins are blocked for a while. Reset links expire after 60 minutes and work once.
- "Remember me" lasts 30 days. The database keeps only a hash of the cookie. Signing out, a new password or deactivating the account ends it.
- Every change needs the CSRF token of the session in the header `X-CSRF-TOKEN`.
- The session number is in a cookie that scripts cannot read (`HttpOnly`), limited to this address (`SameSite=Lax`), in production sent over HTTPS only (`Secure`). Nothing about the sign-in is kept in `localStorage`.
- The session number changes at sign-in, sign-out and password change, not by time: pages send several requests at once, and a change in between would sign people out.

**Mobile application.** It has no session and no cookie. The sign-in returns a random token, which the phone keeps in the Android Keystore or the iOS Keychain and sends as `Authorization: Bearer …`. The database holds only its hash
(`mobile_devices`). It ends after 30 days without use, after 180 days at the latest, and at once with the sign-out, a new password, deactivation, or when the user signs out a lost phone. A request with a token is judged only by the token,
so it needs no CSRF token; a request without one still does.

### Three checks

A request has to pass all three. Hiding a button is only for convenience.

**1. Filter `auth`: is somebody signed in?** It covers the whole route group.

**2. Filter `perm`: may this role use this function?** Any one of the listed permissions is enough.

```php
$routes->post('stock/history/(:num)/approve', 'StockController::approve/$1', ['filter' => 'perm:stock.approve']);
```

**3. Service or controller: may this person use *this record*?** A filter cannot know which branch a record belongs to.

```php
if (! service('auth')->inScope($txn['branch_id'])) {
    $this->fail('This transaction belongs to another branch.');
}
```

Records of other branches answer "not found", so nobody learns that they exist.
`can('assets.manage')` answers yes or no, in controllers and also in the page modules. Values somebody may not see, such as costs, are left out of the answer.

### Roles at installation

R = read, W = work with, A = approve or assign, own = own records only, – = no access.

| Area | Super Admin | Admin | Inventory Officer | Branch Manager | Staff | Technician | Auditor |
|---|---|---|---|---|---|---|---|
| Records of | all branches | all branches | all branches | own branch | own | own and assigned | all branches |
| Users | W | W, no admins | – | R | – | – | – |
| Roles, settings | W | – | – | – | – | – | – |
| Branches, departments | W | W | – | – | – | – | – |
| Assets | W, dispose | W, dispose | W | R | free items | free items | R |
| Stock, purchases | W, A | W, A | W | R | – | – | R |
| Equipment requests | A | A | A | A | own | own | R |
| Allocation, returns | W | W | W | R | own | own | R |
| Transfers | W, A | W, A | W | R, review and confirm for own branch | – | – | R |
| Tickets | A | A | R when linked to equipment, own | A, own branch | own | own and assigned | R |
| Ticket targets and workflow | W | W | – | – | – | – | – |
| Maintenance | W | W | R, spare parts | R, A | own requests | assigned | R |
| Maintenance cost | W | W | – | R | – | own jobs | R |
| Reports, analytics | all | all | inventory, stock, allocation, asset transactions | own branch; not employees, activity or audit | – | – | all |
| Announcements | W | W | – | – | – | – | – |
| Notification settings | W | – | – | – | – | – | – |
| Audit log | R | R | – | – | – | – | R |

The code checks 49 permissions, never role names. A Super Admin can change this table under **Roles** without programming.

## 6. Folder structure

```
frontend/                        Served by Nginx. No PHP, no passwords
├── index.html                   Frame of all pages after the sign-in
├── login.html                   Sign-in, forgotten password, new password
├── pages/<module>/              One JavaScript module for each page
├── components/                  sidebar, navbar, footer, notification-dropdown, modal (HTML)
└── assets/
    ├── css/                     style, components, dashboard, responsive
    ├── js/                      api, auth, app, router, routes, ui, forms, lists, charts …
    ├── images/, icons/
    └── libraries/               Bootstrap, Chart.js, Inter (stored here, no internet needed)
backend/                         CodeIgniter 4, answers only with JSON and files
├── app/
│   ├── Commands/                CreateAdmin, Schedule, Backup, RestoreTest, Restore
│   ├── Config/                  Routes, Filters, Services, Validation, Aaib (statuses, upload limits)
│   ├── Controllers/Api/         One controller for each kind of record; BaseController, MasterController
│   ├── Database/                Migrations, Seeds
│   ├── Exceptions/              ApiException, BusinessException (a broken rule, shown to the user as a message)
│   ├── Filters/                 AuthFilter, CsrfFilter, PermissionFilter, SecurityHeadersFilter
│   ├── Helpers/, Language/en/
│   ├── Libraries/               Api (form of the answers), ApiExceptionHandler
│   ├── Models/                  BaseModel and one model for each list
│   ├── Services/                BaseService and one service for each module
│   ├── Validation/              PasswordRules
│   └── Views/                   PDF, e-mail, command-line errors
├── public/                      index.php, the only folder Apache may show
├── tests/                       _support, feature
├── writable/                    Logs, sessions, uploads, backups (private)
└── composer.json, composer.lock, spark, phpunit.dist.xml
docker/
├── nginx/                       Settings and image of the frontend
├── backend/                     Settings and image of the backend
├── mysql/, production/          First start of the database; HTTPS proxy
├── secrets/, certs/             Never shared
└── setup.ps1, setup-production.ps1, setup-production.sh
mobile/                          Mobile application (Flutter), see MOBILE-SETUP.md
docs/                            This documentation
docker-compose.yml               Development
docker-compose.production.yml    Production
.env                             Passwords and addresses, never shared
```

**Why `frontend/pages` holds JavaScript and not HTML files.** Every page needs data and permissions of the signed-in person. A module builds the HTML from the answer of the API;
an HTML file with example values would have to be rebuilt by a script anyway.

**Adding a module:** a new migration → permissions in `InitialSeeder` → service → model → controller in `Controllers/Api` → route with `perm` →
page module in `frontend/pages` → its address in `routes.js` → menu entry in `components/sidebar.html` → tests. Never change a migration that has already run on a real database; add a new one.

## 7. Roadmap

The modules already exist. The remaining work is checking them with AAIB and going live.

| # | Step | State | Still to do |
|---|---|---|---|
| 1 | Project configuration | Built with Docker, tested | – |
| 2 | Database | Built and tested | – |
| 3 | Authentication | Built and tested | Real mail server for reset links |
| 4 | User management | Built and tested | Enter employees |
| 5 | Branches and departments | Built and tested | Enter the real branches |
| 6 | Inventory | Built and tested | Decide about importing existing assets (section 8) |
| 7 | Stock | Built and tested | Confirm the approval rule |
| 8 | Requests, allocation, returns, transfers | Built and tested | Confirm the approval rule |
| 9 | Tickets | Built and tested | Enter targets and working hours, check the workflow |
| 10 | Maintenance | Built and tested | Replace the example checklists |
| 11 | Notifications | Built and tested | Enter the mail server and switch on e-mail |
| 12 | Dashboards and analytics | Built and tested | – |
| 13 | Reports | Built and tested | Compare with the forms AAIB uses today |
| 14 | Audit log | Built and tested | Decide how long to keep it |
| 15 | Testing and deployment | Production setup built and tested on this computer | Server, domain, certificate, mail account, trial with real users, independent security test |

Suggested order: answer the questions in section 8 → trial in one branch → all branches.

## 8. Missing requirements and possible problems

### Questions for AAIB

| Question | What the system does now |
|---|---|
| Who approves stock changes, requests and transfers? Does it depend on the value? | One approval, no value limit; purchases need no approval |
| Who confirms that a transferred asset has arrived? | The Branch Manager of the receiving branch, or an Inventory Officer or administrator if the branch has no manager |
| How do existing assets get into the system? | One by one; there is no import from Excel |
| Does AAIB have its own asset numbers or labels? | The system creates numbers. The mobile application reads codes with the asset number or serial number; printing labels is not part of the system |
| Is depreciation or a link to the accounts needed? | Only the purchase cost is kept |
| Are regular stock counts needed? | Only single adjustments; no counting sheets |
| What if fewer pieces arrive than were sent? | The full quantity is received; record the difference as an adjustment |
| Is Sinhala or Tamil needed? | English only |
| How long must records and logs be kept? | Records and the audit log are kept. Read notifications are deleted after 365 days, technical logs after 60, automatic backups after 14 |
| Which response and resolution times apply? Do they stop while a ticket is on hold? | None until you enter them. They do not stop on hold |
| Which inspection questions are official? | Two examples (computer, vehicle), marked as examples |
| May a Branch Manager verify maintenance of the own branch? | Yes, and an Admin, but never the person who sent the report |
| What happens to late tickets? | Technician and ticket managers get one reminder; there is no further escalation |
| Can one person have two roles? | No. Create a combined role instead |

### Technical risks

| Risk | Effect | Recommendation |
|---|---|---|
| Two developers change the same project | Work gets lost or no longer fits together | Own folders and branches, pull requests: [DEVELOPMENT-GUIDELINES.md](DEVELOPMENT-GUIDELINES.md) |
| Project is inside OneDrive | Files can be locked; `.env` is copied to the cloud | Move it, for example to `C:\aaib` |
| Audit log is protected only by the application | Someone with the database password can change it | Limit database access; later use a MySQL account that may only add audit rows |
| Some rules are checked only by the application, for example one open transfer for each asset, or the location belonging to the branch | Direct SQL changes can break them | Never change data by SQL |
| The audit log grows without limit | Measured with 200,000 entries: still fast | Agree on a keeping period |
| Backups are saved on the same disk, although automatically | Lost together with the disk | Copy to another place every day |
| `docker compose down -v` deletes all volumes | Database, uploads and backups are lost | Never use `-v`; copy backups to another drive |
