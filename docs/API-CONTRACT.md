# API contract between frontend and backend

For the developers of frontend, backend and mobile application. It says exactly what they may send and what the backend answers, for all 263 endpoints. **Do not invent an address or a field:** if something is
missing here, ask for it first (see [Changing the contract](#changing-the-contract)).

All endpoints below **exist and are tested**. [Planned endpoints](#planned-endpoints) are listed apart. The descriptions were generated from the routes, the validation rules and the answers recorded
while the automated tests ran; the examples were recorded on 31 December 2026 in a new installation with the test accounts. The source is `backend/app/Config/Routes.php`; the current list:

```powershell
docker compose exec backend php spark routes
```

## Planned endpoints

None at the moment. A planned endpoint is entered here until it is on the branch `develop`:

| Status | Method and address | Purpose | Request | Answer | Asked by |
|---|---|---|---|---|---|
| – | – | – | – | – | – |

## Changing the contract

1. Write the wish into the table above, with an example of request and answer, and open a pull request to `develop`. Both developers agree there.
2. The backend developer builds the endpoint with a test, moves the entry to its section, and merges.
3. The frontend developer uses it after that.

Adding a field does not break anything. **Renaming or removing** a field, or making a field required, breaks the pages: change both sides at the same time and test together.

## Basics

| | |
|---|---|
| Base address | `/api`, on the same address as the pages, for example `http://localhost:8080/api/assets`. It is set once, as `API_BASE_URL` in `frontend/assets/js/api.js` |
| Version | `/api/v1/…` is the same as `/api/…`. The mobile application uses `/api/v1/`, so that a later version 2 can exist beside it |
| Body | JSON (`Content-Type: application/json`), or `multipart/form-data` when files are sent |
| Answer | JSON, except for files |
| Sign-in | Session cookie `aaib_session` (HttpOnly, SameSite=Lax, in production also Secure); the browser has no keys or tokens to store. The mobile application uses a token instead, see [Sign-in of the mobile application](#sign-in-of-the-mobile-application) |

Every answer has the same form:

```json
{ "success": true, "message": "Supplier added.", "data": { "id": 12, "redirect": "/suppliers" } }
```

```json
{ "success": false, "message": "Please correct the highlighted fields.", "data": null,
  "code": "invalid", "errors": { "name": "The Name field is required." } }
```

`message` can be shown to the user. `errors` names the fields. `redirect` is the page that makes sense next. `data.level` = `warning` or `error`
means: the request worked, but the user should look at the message.

### Methods

GET reads and changes nothing. POST creates a record or runs a step such as *approve*. PUT saves a form. PATCH switches a state; repeating it does no harm. DELETE removes a
record that is not in use; assets and employees are only deactivated, because their history must stay.

Forms with files for PUT are sent as POST with the field `_method=PUT`, because PHP reads files only from POST.

### Status codes

These can come from any endpoint. The sections below list only what is special.

| Status | `code` | Meaning |
|---|---|---|
| 200 / 201 | | Done / created |
| 400 | | The body is not valid JSON |
| 401 | `signed_out` | Not signed in, or the session has ended |
| 403 | `forbidden` | Your role does not have the permission |
| 403 | `csrf` | The CSRF token is missing or old: get a new one from `/api/app` |
| 403 | `password_change_required` | A temporary password must be changed first |
| 404 | | Unknown address, no such record, or a record you may not see. It does not say which |
| 409 | | Valid, but a business rule forbids it now, for example "not enough in stock" |
| 410 | | The password link has expired or was used |
| 413 | | More than 64 MB were sent |
| 422 | `invalid` | One or more fields are wrong, see `errors` |
| 429 | | Too many attempts |
| 500 | | An error in the program. Details are only in the log on the server |
| 503 | | Backend or database does not answer |

### Sign-in and CSRF

1. `GET /api/app` sets the cookie and returns `data.csrf`.
2. `POST /api/auth/login` with the header `X-CSRF-TOKEN`. The answer holds the user, the permissions and a **new** `csrf`.
3. Send that token with every POST, PUT, PATCH and DELETE.

In the frontend, `assets/js/api.js` does all of this. Example in PowerShell:

```powershell
$app = Invoke-RestMethod http://localhost:8080/api/app -SessionVariable s
$body = @{ email = 'you@example.lk'; password = 'your password' } | ConvertTo-Json
$me  = Invoke-RestMethod http://localhost:8080/api/auth/login -WebSession $s -Method Post -ContentType 'application/json' -Headers @{ 'X-CSRF-TOKEN' = $app.data.csrf } -Body $body
Invoke-RestMethod http://localhost:8080/api/assets -WebSession $s
```

### Sign-in of the mobile application

1. `POST /api/v1/auth/mobile/login` returns `data.accessToken` once. The application keeps it in the Android Keystore or the iOS Keychain.
2. Every further request has the header `Authorization: Bearer <accessToken>`. No cookie and no CSRF token are needed. A request with this header is judged only by its token, never by a session cookie.
3. The token ends 30 days after the last use, at the latest 180 days after the sign-in, and at once with `POST /api/v1/auth/logout`, a new password on another device, signing out the phone in the list, or
   deactivation of the account. The answer is then 401 `signed_out`.

The database holds only a SHA-256 hash of the token. All endpoints below work with it, with the same permissions as in the browser.

### Fields and permissions

In the field tables, `–` under *Required* means optional, or needed only in some cases; *depends* means it depends on another field. If something is missing, the answer says what.

Each endpoint names the permission it needs; with "or", one of them is enough. "Signed in" means every employee. On top of that the backend checks each record:
own branch, own ticket, own allocation. Which role has which permission: [ARCHITECTURE.md](ARCHITECTURE.md#roles-at-installation). Costs, internal notes and similar values are left
out of the answer for people who may not see them.

### Lists

Query: `q` (search), `sort`, `dir` (`asc`, `desc`), `page`, and the filters named at the endpoint. Dates are `YYYY-MM-DD`. The answer holds `rows` and
`pager` (`page`, `pages`, `perPage`, `total`). The number of rows per page is a system setting.

### Uploads and downloads

Pictures JPG, PNG, WebP up to 5 MB; documents PDF, Word, Excel, TXT up to 10 MB. Name, size and real content are checked. Files get a random name outside the web folder and
can only be read through `/api/files/…`, which checks the permission for the record they belong to.

### Reading the examples

Each section starts with real examples to open. Lists in them are shortened to one entry (simple values to three), except `lists` in the answer of the sign-in, which holds every status and choice. The CSRF token is replaced. Numbers sent as text are accepted. **Errors that every
endpoint can return** (401, 403, 404, 500 …) are in the table above and not repeated each time.

## Contents

- [Sign-in and account](#sign-in-and-account) (14)
- [System](#system) (2)
- [Dashboards and search](#dashboards-and-search) (6)
- [Users](#users) (9)
- [Roles](#roles) (7)
- [Branches, locations, departments](#branches-locations-departments) (24)
- [Categories](#categories) (16)
- [Suppliers](#suppliers) (8)
- [Assets](#assets) (16)
- [Stock](#stock) (18)
- [Purchases](#purchases) (6)
- [Equipment requests](#equipment-requests) (8)
- [Allocations](#allocations) (4)
- [Returns](#returns) (4)
- [Transfers](#transfers) (10)
- [Tickets](#tickets) (22)
- [Maintenance](#maintenance) (61)
- [Notifications](#notifications) (17)
- [Reports](#reports) (3)
- [Audit log and settings](#audit-log-and-settings) (3)
- [Files](#files) (5)

## Sign-in and account

| Method | Address | Permission |
|---|---|---|
| GET | `/api/auth/reset-password/{code}` | public |
| GET | `/api/auth/me` | signed in |
| POST | `/api/auth/login` | public |
| POST | `/api/auth/forgot-password` | public |
| POST | `/api/auth/reset-password` | public |
| POST | `/api/auth/logout` | signed in |
| POST | `/api/auth/change-password` | signed in |
| POST | `/api/auth/mobile/login` | public |
| POST | `/api/auth/mobile/forgot-password` | public |
| GET | `/api/auth/devices` | signed in |
| DELETE | `/api/auth/devices/{id}` | signed in |
| PUT | `/api/auth/push-token` | signed in, only with a token |
| GET | `/api/profile` | signed in |
| PUT | `/api/profile` | signed in |

<details><summary><b>Examples of requests and answers</b></summary>

`GET /api/app` as nobody signed in, status **200**

```json
{
  "success": true, "message": "",
  "data": {
    "settings": {
      "org_name": "Agriculture and Agrarian Insurance Board", "org_short_name": "AAIB", "system_name": "AAIB Inventory & Ticketing Management System",
      "logo_file": ""
    },
    "signedIn": false, "rememberDays": 30, "csrf": "9f2c…"
  }
}
```

`POST /api/auth/login` as nobody signed in, status **401**

Request:

```json
{ "email": "admin@aaib.test", "password": "wrong password" }
```

Answer:

```json
{ "success": false, "message": "The e-mail or password is not correct, or the account is inactive.", "data": null }
```

`POST /api/auth/login` as nobody signed in, status **200**

Request:

```json
{ "email": "staff@aaib.test", "password": "your password", "remember": "1" }
```

Answer:

```json
{
  "success": true, "message": "You are signed in.",
  "data": {
    "user": {
      "id": 5, "employee_no": "T-005", "full_name": "Test Employee", "email": "staff@aaib.test", "phone": null, "role_id": 5, "branch_id": 2,
      "department_id": 1, "job_position": "Management Assistant", "status": "active", "profile_image": null, "must_change_password": 0,
      "last_login_at": "2026-12-31 10:17:16", "created_at": "2026-12-31 10:17:15", "updated_at": "2026-12-31 10:17:15", "role_slug": "staff",
      "role_name": "Staff", "branch_name": "Test Branch", "department_name": "Administration"
    },
    "permissions": [ "assets.catalogue", "maintenance.request", "requests.create" ],
    "branchScope": 2, "scopeName": "Test Branch", "unread": 0,
    "settings": {
      "org_name": "Agriculture and Agrarian Insurance Board", "org_short_name": "AAIB", "system_name": "AAIB Inventory & Ticketing Management System",
      "currency": "LKR", "ticket_feedback_scale": "5", "ticket_reopen_days": "14", "maintenance_reminder_days": "7", "maintenance_job_limit": "5"
    },
    "lists": {
      "assetConditions": [ "excellent", "good", "fair", "damaged", "unserviceable" ],
      "assetStatuses": [ "available", "allocated", "under_maintenance", "damaged", "lost", "disposed" ],
      "manualAssetStatuses": [ "available", "damaged", "lost" ],
      "requestStatuses": [ "submitted", "under_review", "approved", "rejected", "issued", "cancelled" ],
      "requestOpen": [ "submitted", "under_review", "approved" ],
      "requestUndecided": [ "submitted", "under_review" ],
      "returnStatuses": [ "pending", "further_inspection", "approved", "rejected" ],
      "returnOpen": [ "pending", "further_inspection" ],
      "transferStatuses": [ "requested", "under_review", "approved", "dispatched", "received", "rejected", "cancelled" ],
      "transferOpen": [ "requested", "under_review", "approved", "dispatched" ],
      "stockTypes": [ "receive", "issue", "adjust_in", "adjust_out", "transfer_out", "transfer_in" ],
      "stockStatuses": [ "pending", "approved", "rejected" ],
      "purchaseStatuses": [ "ordered", "partially_received", "received", "cancelled" ],
      "ticketPriorities": [ "low", "medium", "high", "critical" ],
      "ticketStatuses": [ "submitted", "under_review", "assigned", "in_progress", "pending", "resolved", "closed", "rejected", "reopened" ],
      "ticketWaiting": { "information": "Information from the requester", "approval": "Approval", "spare_parts": "Spare parts", "other": "Something else" },
      "ticketOpen": [ "submitted", "under_review", "assigned", "in_progress", "pending", "reopened" ],
      "maintenanceTypes": [ "preventive", "corrective", "emergency", "inspection" ],
      "maintenanceStatuses": [ "requested", "scheduled", "in_progress", "pending", "on_hold", "awaiting_approval", "completed", "cancelled" ],
      "maintenanceOpen": [ "requested", "scheduled", "in_progress", "pending", "on_hold", "awaiting_approval" ],
      "maintenanceStarted": [ "in_progress", "pending", "on_hold", "awaiting_approval" ],
      "maintenanceResults": [ "repaired", "serviced", "no_fault_found", "not_repairable" ],
      "maintenanceRequestStatuses": [ "submitted", "under_review", "approved", "rejected", "scheduled", "in_progress", "completed", "cancelled" ],
      "maintenanceRequestOpen": [ "submitted", "under_review", "approved", "scheduled", "in_progress" ],
      "workOrderStatuses": [ "created", "approved", "assigned", "in_progress", "on_hold", "completed", "cancelled" ],
      "scheduleStatuses": [ "active", "paused", "completed", "cancelled" ],
      "recurrences": {
        "once": "Once", "daily": "Daily", "weekly": "Weekly", "monthly": "Monthly", "quarterly": "Quarterly", "half_yearly": "Half-yearly",
        "yearly": "Yearly", "custom": "Custom number of days"
      },
      "inspectionOutcomes": [ "pass", "fail", "requires_attention", "not_applicable" ],
      "expenseCategories": {
        "spare_parts": "Spare parts bought directly", "labour": "Labour", "external_service": "External service charges", "transport": "Transport",
        "other": "Other"
      },
      "notificationCategories": {
        "inventory": [ "Inventory", "box-seam" ], "tickets": [ "Tickets", "ticket-detailed" ], "maintenance": [ "Maintenance", "tools" ],
        "account": [ "Account", "person-badge" ], "system": [ "System", "megaphone" ]
      },
      "emailTemplates": [], "emailPlaceholders": [], "jobs": [], "jobIntervals": [],
      "ticketEvents": {
        "status": "Status", "assignment": "Assignment", "priority": "Priority", "due_date": "Due date", "feedback": "Feedback",
        "maintenance": "Maintenance"
      },
      "assetActivities": {
        "created": [ "created" ], "updated": [ "updated", "file" ], "allocation": [ "allocated" ], "return": [ "return", "returned" ],
        "transfer": [ "transfer" ], "maintenance": [ "maintenance" ], "ticket": [ "ticket" ], "status_change": [ "status", "activated", "deactivated" ],
        "disposal": [ "disposed" ]
      },
      "newTicketDays": 7, "noteAlways": [ "rejected", "reopened", "resolved" ],
      "maintenanceTitles": {
        "": "Maintenance records", "upcoming": "Upcoming maintenance", "overdue": "Overdue maintenance", "reports": "Completion reports",
        "mine": "My maintenance jobs"
      },
      "inboundStock": [ "receive", "adjust_in", "transfer_in" ]
    },
    "csrf": "9f2c…", "timezone": "Asia/Colombo"
  }
}
```

`GET /api/assets` as nobody signed in, status **401**

```json
{ "success": false, "message": "Please sign in to continue.", "data": null, "code": "signed_out" }
```

</details>

### GET /api/auth/reset-password/{code}

One entry.

- **Sign-in:** not needed
- **Answer:** 200, `data`: `valid`
- **Errors:** 410 “This link is invalid or has expired. Request a new one.”

### GET /api/auth/me

The signed-in user with permissions, lists and settings.

- **Sign-in:** needed. **Permission:** none, every employee
- **Answer:** 200, `data`: `user` (id, employee_no, full_name, email, phone, role_id, branch_id, department_id, job_position, status, profile_image, must_change_password, last_login_at, created_at, …), `permissions[]`, `branchScope`, `scopeName`, `unread`, `settings` (org_name, org_short_name, system_name, currency, ticket_feedback_scale, ticket_reopen_days, maintenance_reminder_days, maintenance_job_limit), `lists` (assetConditions, assetStatuses, manualAssetStatuses, requestStatuses, requestOpen, requestUndecided, returnStatuses, returnOpen, transferStatuses, transferOpen, stockTypes, stockStatuses, purchaseStatuses, ticketPriorities, …), `csrf`, `timezone`

### POST /api/auth/login

Message on success: “You are signed in.”

- **Sign-in:** not needed
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `email` | yes | E-mail: e-mail address, at most 150 characters |
| `password` | yes | Password: at most 255 characters |
| `remember` | – | `1` = stay signed in for 30 days |

- **Answer:** 200, `data`: `user` (id, employee_no, full_name, email, phone, role_id, branch_id, department_id, job_position, status, profile_image, must_change_password, last_login_at, created_at, …), `permissions[]`, `branchScope`, `scopeName`, `unread`, `settings` (org_name, org_short_name, system_name, currency, ticket_feedback_scale, ticket_reopen_days, maintenance_reminder_days, maintenance_job_limit), `lists` (assetConditions, assetStatuses, manualAssetStatuses, requestStatuses, requestOpen, requestUndecided, returnStatuses, returnOpen, transferStatuses, transferOpen, stockTypes, stockStatuses, purchaseStatuses, ticketPriorities, …), `csrf`, `timezone`
- **Errors:** 401 “The e-mail or password is not correct, or the account is inactive.”; 429 “Too many attempts. Wait a few minutes and try again.”; 422 a field is wrong

### POST /api/auth/forgot-password

Message on success: “If the address belongs to an active account, a reset link was sent. It is valid for one hour.”

- **Sign-in:** not needed
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `email` | yes | E-mail: e-mail address, at most 150 characters |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 422 a field is wrong

### POST /api/auth/reset-password

Message on success: “Your password was changed. Sign in with the new one.”

- **Sign-in:** not needed
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `token` | – | from the link in the e-mail |
| `password` | yes | New password: at most 72 characters, upper and lower case letters and a digit |
| `password_confirm` | yes | Repeat password: same as `password` |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 410 “This link is invalid or has expired. Request a new one.”; 422 a field is wrong

### POST /api/auth/logout

Message on success: “You are signed out.”

- **Sign-in:** needed. **Permission:** none, every employee
- **Answer:** 200, `data`: `redirect`

### POST /api/auth/change-password

Message on success: “Your password was changed. Other sessions were signed out.”

- **Sign-in:** needed. **Permission:** none, every employee
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `current` | yes | Current password: at most 255 characters |
| `password` | yes | New password: at most 72 characters, upper and lower case letters and a digit, not the same as `current` |
| `password_confirm` | yes | Repeat password: same as `password` |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 409 “The current password is not correct.”; 422 a field is wrong

### POST /api/auth/mobile/login

Message on success: “You are signed in.”

- **Sign-in:** not needed, no CSRF token
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `email`, `password` | yes | As in `/api/auth/login` |
| `device_name` | yes | Name in the list of phones, at most 100 characters |
| `platform` | yes | `android` or `ios` |
| `app_version` | – | at most 30 characters |

- **Answer:** 200, `data`: `accessToken`, and the same fields as `/api/auth/login`; `csrf` is `null`
- **Errors:** 401 “The e-mail or password is not correct, or the account is inactive.”; 429 too many attempts, counted together with the sign-in in the browser; 422 a field is wrong

### POST /api/auth/mobile/forgot-password

The same as `/api/auth/forgot-password`, without a CSRF token. The link in the e-mail opens the page of the web application.

### GET /api/auth/devices

Phones on which the user is signed in.

- **Sign-in:** needed. **Permission:** none, every employee
- **Answer:** 200, `data`: `rows[]` (id, device_name, platform, app_version, last_used_at, last_ip, created_at, is_push_on, is_current)

### DELETE /api/auth/devices/{id}

Message on success: “The phone was signed out.”

- **Sign-in:** needed. **Permission:** none, only own phones
- **Answer:** 200, no `data`
- **Errors:** 404 no such phone, or not yours

### PUT /api/auth/push-token

Message on success: “Saved.”

- **Sign-in:** needed, with a token. **Permission:** none, every employee
- **Body:** `push_token`: address of the phone at Firebase, at most 512 characters; empty stops the messages
- **Answer:** 200, no `data`
- **Errors:** 409 “Only the mobile application can do this.”; 422 a field is wrong

### GET /api/profile

Data of the page.

- **Sign-in:** needed. **Permission:** none, every employee
- **Answer:** 200, `data`: `user` (id, employee_no, full_name, email, phone, role_id, branch_id, department_id, job_position, status, profile_image, must_change_password, last_login_at, created_at, …)

### PUT /api/profile

Message on success: “Your profile was saved.”

- **Sign-in:** needed. **Permission:** none, every employee
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `phone` | no | Phone: at most 30 characters, digits, spaces and + ( ) - |
| `profile_image` | no | picture (JPG, PNG, WebP) |

- **Answer:** 200, no `data`
- **Errors:** 422 a field is wrong

## System

| Method | Address | Permission |
|---|---|---|
| GET | `/api/app` | public |
| GET | `/api/health` | public |

### GET /api/app

Names, logo and CSRF token; the first request of every page.

- **Sign-in:** not needed
- **Answer:** 200, `data`: `settings` (org_name, org_short_name, system_name, logo_file), `signedIn`, `rememberDays`, `csrf`

### GET /api/health

Do application and database answer?

- **Sign-in:** not needed
- **Answer:** 200, `data`: `status`

## Dashboards and search

| Method | Address | Permission |
|---|---|---|
| GET | `/api/analytics` | `reports.inventory` or `reports.tickets` or `reports.maintenance` |
| GET | `/api/dashboard/summary` | signed in |
| GET | `/api/dashboard/inventory` | `assets.view` or `stock.view` |
| GET | `/api/dashboard/tickets` | `tickets.create` or `tickets.view` or `tickets.work` or `tickets.assign` or `tickets.inventory` |
| GET | `/api/dashboard/maintenance` | `maintenance.view` or `maintenance.manage` or `maintenance.work` |
| GET | `/api/search` | signed in |

<details><summary><b>Examples of requests and answers</b></summary>

`GET /api/dashboard/inventory` as Inventory Officer, status **200**

```json
{
  "success": true, "message": "",
  "data": {
    "f": {
      "from": "2026-07-01", "to": "2026-12-31", "branch_id": "", "q": "", "sort": "", "dir": "", "branches": [ {"id": 1, "name": "Head Office"} ],
      "scope_name": "all branches"
    },
    "assets": { "registered": 5, "available": 3, "allocated": 1, "under_maintenance": 1, "damaged": 0, "lost": 0, "disposed": 0, "inactive": 0 },
    "charts": [
      {
        "title": "Assets by category", "type": "hbar", "labels": [ "Computer Equipment" ], "series": [ {"name": "Assets", "values": [5]} ],
        "empty": "No assets registered yet.", "basis": "", "note": ""
      }
    ],
    "warranties": [],
    "stock": { "units": 20, "low": 0, "out": 0, "received": 20, "issued": 0, "items": 1, "waiting": 0 },
    "low": [],
    "movements": {
      "title": "Monthly stock movements", "type": "line", "labels": [ "Jul 2026", "Aug 2026", "Sep 2026" ],
      "series": [ {"name": "Received", "values": [0, 0, 0]} ],
      "empty": "No stock movements in this period.", "basis": "", "note": ""
    },
    "lowChart": null,
    "transactions": [
      {
        "id": 1, "transaction_no": "STK-2026-00001", "stock_item_id": 1, "branch_id": 1, "type": "receive", "quantity": "20", "previous_quantity": 0,
        "updated_quantity": "20", "unit_cost": "1500.00", "supplier_id": 1, "delivery_id": null, "transfer_id": null, "issued_to": null,
        "department_id": null, "reference_no": null, "invoice_no": null, "movement_date": "2026-12-31", "reason": "Delivery", "status": "approved",
        "created_by": "3", "reviewed_by": null, "reviewed_at": null, "review_note": null, "transaction_date": "2026-12-31 10:17:19",
        "item_name": "Printer paper A4", "item_code": "ITM-00001", "unit": "box", "branch_name": "Head Office", "user_name": "Test Inventory Officer",
        "reviewer_name": null, "issued_name": null, "department_name": null, "supplier_name": "Example Supplier", "delivery_no": null,
        "purchase_id": null, "transfer_no": null
      }
    ],
    "pendingRequests": 0,
    "allocations": [
      {
        "id": 1, "allocation_no": "ALC-2026-00001", "asset_id": 3, "stock_item_id": null, "quantity": "1", "stock_transaction_id": null, "user_id": 5,
        "branch_id": 2, "department_id": null, "request_id": null, "issued_by": "3", "issued_at": "2026-12-31 10:17:19",
        "expected_return": "2027-01-30", "condition_out": "good", "notes": "With charger", "status": "active", "returned_at": null,
        "active_asset_id": 3, "asset_code": "AAIB-COM-00003", "asset_name": "Laptop 3", "asset_status": "allocated", "unit": null,
        "transaction_no": null, "user_name": "Test Employee", "employee_no": "T-005", "branch_name": "Test Branch",
        "issuer_name": "Test Inventory Officer", "request_no": null, "department_name": "Administration", "for_department": null
      }
    ]
  }
}
```

`GET /api/search?q=laptop` as Staff, status **200**

```json
{
  "success": true, "message": "",
  "data": {
    "f": { "type": "", "q": "laptop", "sort": "", "dir": "" },
    "types": { "assets": "Available equipment", "tickets": "Tickets", "maintenance-requests": "Maintenance requests", "requests": "Equipment requests" },
    "groups": {
      "assets": {
        "heading": "Available equipment", "list": "catalogue", "more": false,
        "rows": [ {"url": "requests/create?asset=2", "code": "AAIB-COM-00002", "name": "Laptop 2", "status": "good"} ]
      },
      "requests": {
        "heading": "Equipment requests", "list": "requests", "more": false,
        "rows": [ {"url": "requests/1", "code": "REQ-2026-00001", "name": "Test Employee", "status": "approved"} ]
      }
    }
  }
}
```

</details>

### GET /api/analytics

Data of the page.

- **Sign-in:** needed. **Permission:** `reports.inventory` or `reports.tickets` or `reports.maintenance`
- **Query:** `from`, `to`, `branch_id`, `view`, `q`, `sort`, `dir`
- **Answer:** 200, `data`: `f` (filters used), `tabs` (inventory, tickets, maintenance), `cards[]` (label, value, icon, path, tone), `charts[]` (title, type, labels, series, empty, basis, note), `tables[]`

### GET /api/dashboard/summary

Data of the page.

- **Sign-in:** needed. **Permission:** none, every employee
- **Query:** `from`, `to`, `branch_id`, `q`, `sort`, `dir`
- **Answer:** 200, `data`: `f` (filters used), `charts[]` (title, type, labels, series, empty, basis, note), `unread` (inventory, tickets, maintenance, account, system), `oversight`, `mine` (allocated, requests, tickets, resolved), `myRequests[]`, `myTickets[]` (id, ticket_no, requester_id, branch_id, department_id, asset_id, category_id, subject, description, priority, status, waiting_for, technician_id, first_response_at, …), `myActivity[]` (action, description, created_at), `myAssets[]` (id, allocation_no, asset_id, stock_item_id, quantity, stock_transaction_id, user_id, branch_id, department_id, request_id, issued_by, issued_at, expected_return, condition_out, …), `notes[]` (id, user_id, type, category, title, message, link, event_key, email_status, email_attempts, email_next_at, read_at, archived_at, created_at), `myMaintenance[]` (id, request_no, asset_id, branch_id, department_id, ticket_id, inspection_id, requester_id, maintenance_type, priority, problem_description, requested_date, status, reviewed_by, …), `assets` (total, available, allocated, under_maintenance, damaged, lost), `attention[]`, `warranties[]`, `stock` (units, low, out, received, issued, items, waiting), `low[]` (id, stock_item_id, branch_id, quantity, min_quantity, updated_at, low_notified_at, name, item_code, unit, branch_name), `transactions[]` (id, transaction_no, stock_item_id, branch_id, type, quantity, previous_quantity, updated_quantity, unit_cost, supplier_id, delivery_id, transfer_id, issued_to, department_id, …), `pendingRequests`, `pendingReturns`, `openRequests[]`, `allocations[]` (id, allocation_no, asset_id, stock_item_id, quantity, stock_transaction_id, user_id, branch_id, department_id, request_id, issued_by, issued_at, expected_return, condition_out, …), `maintenance` (total, overdue, upcoming, requested, scheduled, in_progress, pending, on_hold, awaiting_approval, completed, cancelled, type_preventive, type_corrective, type_emergency, …), `upcoming[]` (id, maintenance_no, asset_id, branch_id, ticket_id, request_id, schedule_id, occurrence_date, maintenance_type, priority, problem_description, technician_id, scheduled_date, start_time, …), `cost`, `org` (users, active, branches, departments), `tickets` (total, new, critical, overdue, unassigned, submitted, under_review, assigned, in_progress, pending, resolved, closed, rejected, reopened), `hours`, `criticalTickets[]` (id, ticket_no, requester_id, branch_id, department_id, asset_id, category_id, subject, description, priority, status, waiting_for, technician_id, first_response_at, …), `recentTickets[]` (id, ticket_no, requester_id, branch_id, department_id, asset_id, category_id, subject, description, priority, status, waiting_for, technician_id, first_response_at, …), `activity[]` (id, user_id, action, module, record_type, record_id, description, old_values, new_values, ip_address, created_at, full_name, employee_no), `tech` (assigned, critical, in_progress, m_pending, m_upcoming, m_progress, m_completed, resolved, hours, m_overdue), `techTickets[]` (id, ticket_no, requester_id, branch_id, department_id, asset_id, category_id, subject, description, priority, status, waiting_for, technician_id, first_response_at, …), `techJobs[]` (id, maintenance_no, asset_id, branch_id, ticket_id, request_id, schedule_id, occurrence_date, maintenance_type, priority, problem_description, technician_id, scheduled_date, start_time, …), `assetHistory[]` (id, asset_id, event, description, reference_no, reference_link, user_id, created_at, asset_code, asset_name, full_name), `returns[]`, `ticketHistory[]` (id, ticket_id, user_id, event, from_status, to_status, note, created_at, full_name, ticket_no, subject), `maintenanceHistory[]` (id, maintenance_id, request_id, schedule_id, user_id, event, from_status, to_status, note, details, created_at, maintenance_no, full_name)

### GET /api/dashboard/inventory

Data of the page.

- **Sign-in:** needed. **Permission:** `assets.view` or `stock.view`
- **Query:** `from`, `to`, `branch_id`, `q`, `sort`, `dir`
- **Answer:** 200, `data`: `f` (filters used), `assets` (registered, available, allocated, under_maintenance, damaged, lost, disposed, inactive), `charts[]` (title, type, labels, series, empty, basis, note), `warranties[]` (id, asset_code, name, warranty_expiry, branch_name), `stock` (units, low, out, received, issued, items, waiting), `low[]` (id, stock_item_id, branch_id, quantity, min_quantity, updated_at, low_notified_at, name, item_code, unit, branch_name), `movements` (title, type, labels, series, empty, basis, note), `lowChart` (title, type, labels, series, empty, basis, note), `transactions[]` (id, transaction_no, stock_item_id, branch_id, type, quantity, previous_quantity, updated_quantity, unit_cost, supplier_id, delivery_id, transfer_id, issued_to, department_id, …), `pendingRequests`, `allocations[]` (id, allocation_no, asset_id, stock_item_id, quantity, stock_transaction_id, user_id, branch_id, department_id, request_id, issued_by, issued_at, expected_return, condition_out, …)

### GET /api/dashboard/tickets

Data of the page.

- **Sign-in:** needed. **Permission:** `tickets.create` or `tickets.view` or `tickets.work` or `tickets.assign` or `tickets.inventory`
- **Query:** `from`, `to`, `branch_id`, `q`, `sort`, `dir`
- **Answer:** 200, `data`: `f` (filters used), `n` (total, new, critical, overdue, unassigned, submitted, under_review, assigned, in_progress, pending, resolved, closed, rejected, reopened), `recent[]` (id, ticket_no, requester_id, branch_id, department_id, asset_id, category_id, subject, description, priority, status, waiting_for, technician_id, first_response_at, …), `updated[]` (id, ticket_no, requester_id, branch_id, department_id, asset_id, category_id, subject, description, priority, status, waiting_for, technician_id, first_response_at, …), `oversee`, `charts[]` (title, type, labels, series, empty, basis, note), `monthly[]` (title, type, labels, series, empty, basis, note), `critical[]` (id, ticket_no, requester_id, branch_id, department_id, asset_id, category_id, subject, description, priority, status, waiting_for, technician_id, first_response_at, …), `overdue[]` (id, ticket_no, requester_id, branch_id, department_id, asset_id, category_id, subject, description, priority, status, waiting_for, technician_id, first_response_at, …), `unassigned[]` (id, ticket_no, requester_id, branch_id, department_id, asset_id, category_id, subject, description, priority, status, waiting_for, technician_id, first_response_at, …), `workload` (title, type, labels, series, empty, basis, note), `assigned[]`

### GET /api/dashboard/maintenance

Data of the page.

- **Sign-in:** needed. **Permission:** `maintenance.view` or `maintenance.manage` or `maintenance.work`
- **Query:** `from`, `to`, `branch_id`, `q`, `sort`, `dir`
- **Answer:** 200, `data`: `f` (filters used), `n` (total, overdue, upcoming, requested, scheduled, in_progress, pending, on_hold, awaiting_approval, completed, cancelled, type_preventive, type_corrective, type_emergency, …), `charts[]` (title, type, labels, series, empty, basis, note), `oversee`, `cost`, `branches[]` (id, name), `lists` (upcoming, overdue, critical, mine, assigned), `recent[]` (id, maintenance_id, request_id, schedule_id, user_id, event, from_status, to_status, note, details, created_at, maintenance_no, full_name), `attention[]`

### GET /api/search

Data of the page.

- **Sign-in:** needed. **Permission:** none, every employee
- **Query:** `type`, `q`, `sort`, `dir`
- **Answer:** 200, `data`: `f` (filters used), `types` (assets, tickets, maintenance, work-orders, maintenance-requests, requests, transfers, stock, employees, branches, departments, suppliers), `groups` (assets, maintenance, work-orders, maintenance-requests)

## Users

| Method | Address | Permission |
|---|---|---|
| GET | `/api/users` | `users.view` or `users.manage` |
| GET | `/api/users/{id}` | `users.view` or `users.manage` |
| GET | `/api/users/form` | `users.manage` |
| GET | `/api/users/{id}/form` | `users.manage` |
| POST | `/api/users` | `users.manage` |
| POST | `/api/users/{id}/password` | `users.manage` |
| PATCH | `/api/users/{id}/status` | `users.manage` |
| PUT | `/api/users/{id}` | `users.manage` |
| DELETE | `/api/users/{id}` | `users.manage` |

<details><summary><b>Examples of requests and answers</b></summary>

`GET /api/users?q=employee` as Super Admin, status **200**

```json
{
  "success": true, "message": "",
  "data": {
    "f": { "branch_id": "", "department_id": "", "role_id": "", "status": "", "q": "employee", "sort": "", "dir": "" },
    "roles": [ {"id": 1, "name": "Super Admin"} ], "branches": [ {"id": 1, "name": "Head Office"} ],
    "departments": [ {"id": 1, "name": "Administration"} ],
    "rows": [
      {
        "id": 5, "employee_no": "T-005", "full_name": "Test Employee", "email": "staff@aaib.test", "phone": null, "role_id": 5, "branch_id": 2,
        "department_id": 1, "job_position": "Management Assistant", "status": "active", "profile_image": null, "last_login_at": "2026-12-31 10:17:16",
        "created_at": "2026-12-31 10:17:15", "updated_at": "2026-12-31 10:17:15", "role_name": "Staff", "role_slug": "staff", "is_privileged": 0,
        "branch_name": "Test Branch", "department_name": "Administration"
      }
    ],
    "pager": { "page": 1, "pages": 1, "perPage": 15, "total": 1 },
    "total": 1
  }
}
```

`POST /api/users` as Super Admin, status **201**

Request:

```json
{
  "employee_no": "E-101", "full_name": "Example Employee", "email": "employee@example.lk", "role_id": "7", "branch_id": "1", "status": "active",
  "password": "Example-Pass-1"
}
```

Answer:

```json
{
  "success": true, "message": "Employee account created. The temporary password must be changed at the first login.",
  "data": { "id": 8, "redirect": "/users/8" }
}
```

`GET /api/users` as Staff, status **403**

```json
{ "success": false, "message": "You do not have permission to do this.", "data": null, "code": "forbidden" }
```

</details>

### GET /api/users

List, page by page.

- **Sign-in:** needed. **Permission:** `users.view` or `users.manage`
- **Query:** `branch_id`, `department_id`, `role_id`, `status`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `roles[]` (id, name), `branches[]` (id, name), `departments[]` (id, name), `rows[]` (id, employee_no, full_name, email, phone, role_id, branch_id, department_id, job_position, status, profile_image, last_login_at, created_at, updated_at, …), `pager`, `total`

### GET /api/users/{id}

One record.

- **Sign-in:** needed. **Permission:** `users.view` or `users.manage`
- **Answer:** 200, `data`: `user` (id, employee_no, full_name, email, phone, role_id, branch_id, department_id, job_position, status, profile_image, last_login_at, created_at, updated_at, …), `mayChange`, `allocations[]` (id, allocation_no, asset_id, stock_item_id, quantity, stock_transaction_id, user_id, branch_id, department_id, request_id, issued_by, issued_at, expected_return, condition_out, …), `activity[]` (id, user_id, action, module, record_type, record_id, description, old_values, new_values, ip_address, created_at)
- **Errors:** 404 no such record, or not yours to see

### GET /api/users/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `users.manage`
- **Answer:** 200, `data`: `user`, `roles[]` (id, name), `branches[]` (id, name), `departments[]` (id, name)

### GET /api/users/{id}/form

The record and the choices for its form.

- **Sign-in:** needed. **Permission:** `users.manage`
- **Answer:** 200, `data`: `user` (id, employee_no, full_name, email, phone, role_id, branch_id, department_id, job_position, status, profile_image, last_login_at, created_at, updated_at, …), `roles[]` (id, name), `branches[]` (id, name), `departments[]` (id, name)
- **Errors:** 404 no such record, or not yours to see

### POST /api/users

Message on success: “Employee account created. The temporary password must be changed at the first login.”

- **Sign-in:** needed. **Permission:** `users.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `employee_no` | yes | Employee ID: at most 30 characters, letters, digits, - and /, not used yet |
| `full_name` | yes | Full name: at most 150 characters |
| `email` | yes | E-mail: e-mail address, at most 150 characters, not used yet |
| `phone` | no | Phone: at most 30 characters, digits, spaces and + ( ) - |
| `role_id` | yes | Role: id of an existing record of `roles` |
| `branch_id` | yes | Branch: id of an existing record of `branches` |
| `department_id` | no | Department: id of an existing record of `departments` |
| `job_position` | no | Job position: at most 120 characters |
| `password` | yes | Temporary password: at most 72 characters, upper and lower case letters and a digit |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 422 a field is wrong

### POST /api/users/{id}/password

Message on success: “Temporary password set. The employee must change it at the next login.”

- **Sign-in:** needed. **Permission:** `users.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `new_password` | yes | Temporary password: at most 72 characters, upper and lower case letters and a digit |

- **Answer:** 200, no `data`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### PATCH /api/users/{id}/status

Message on success: “Account status changed.”

- **Sign-in:** needed. **Permission:** `users.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `status` | – | `active` or `inactive`; without it, the opposite of the current state |

- **Answer:** 200, no `data`
- **Errors:** 409 “You cannot deactivate your own account.”; 422 a field is wrong; 404 no such record, or not yours to see

### PUT /api/users/{id}

Message on success: “Employee saved.”

- **Sign-in:** needed. **Permission:** `users.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `employee_no` | yes | Employee ID: at most 30 characters, letters, digits, - and /, not used yet |
| `full_name` | yes | Full name: at most 150 characters |
| `email` | yes | E-mail: e-mail address, at most 150 characters, not used yet |
| `phone` | no | Phone: at most 30 characters, digits, spaces and + ( ) - |
| `role_id` | yes | Role: id of an existing record of `roles` |
| `branch_id` | yes | Branch: id of an existing record of `branches` |
| `department_id` | no | Department: id of an existing record of `departments` |
| `job_position` | no | Job position: at most 120 characters |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### DELETE /api/users/{id}

Message on success: “Account status changed.”

- **Sign-in:** needed. **Permission:** `users.manage`
- **Answer:** 200, no `data`
- **Errors:** 409 “You cannot deactivate your own account.”; 404 no such record, or not yours to see

## Roles

| Method | Address | Permission |
|---|---|---|
| GET | `/api/roles` | `roles.manage` |
| GET | `/api/roles/form` | `roles.manage` |
| GET | `/api/roles/{id}` | `roles.manage` |
| GET | `/api/roles/{id}/form` | `roles.manage` |
| POST | `/api/roles` | `roles.manage` |
| PUT | `/api/roles/{id}` | `roles.manage` |
| DELETE | `/api/roles/{id}` | `roles.manage` |

### GET /api/roles

Data of the page.

- **Sign-in:** needed. **Permission:** `roles.manage`
- **Answer:** 200, `data`: `roles[]` (id, slug, name, description, is_system, is_privileged, created_at, updated_at, user_count, permission_count)

### GET /api/roles/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `roles.manage`
- **Answer:** 200, `data`: `role`, `granted[]`, `modules` (General, Users, Organisation, Assets, Stock, Allocation, Tickets, Maintenance, Reports, System)

### GET /api/roles/{id}

One record.

- **Sign-in:** needed. **Permission:** `roles.manage`
- **Answer:** 200, `data`: `role` (id, slug, name, description, is_system, is_privileged, created_at, updated_at), `granted[]`
- **Errors:** 404 no such record, or not yours to see

### GET /api/roles/{id}/form

The record and the choices for its form.

- **Sign-in:** needed. **Permission:** `roles.manage`
- **Answer:** 200, `data`: `role` (id, slug, name, description, is_system, is_privileged, created_at, updated_at), `granted[]`, `modules` (General, Users, Organisation, Assets, Stock, Allocation, Tickets, Maintenance, Reports, System)
- **Errors:** 404 no such record, or not yours to see

### POST /api/roles

Message on success: “Role saved.”

- **Sign-in:** needed. **Permission:** `roles.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `name` | yes | Name: at most 80 characters, not used yet |
| `description` | no | Description: at most 255 characters |
| `is_privileged` | – | `1` = only for people who may manage administrators |
| `permissions` | – | list of permission ids |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 422 a field is wrong

### PUT /api/roles/{id}

Message on success: “Role saved.”

- **Sign-in:** needed. **Permission:** `roles.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `name` | yes | Name: at most 80 characters, not used yet |
| `description` | no | Description: at most 255 characters |
| `is_privileged` | – | `1` = only for people who may manage administrators |
| `permissions` | – | list of permission ids |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 409 “The Super Admin role always keeps every permission and cannot be changed.”; 422 a field is wrong; 404 no such record, or not yours to see

### DELETE /api/roles/{id}

Message on success: “Role deleted.”

- **Sign-in:** needed. **Permission:** `roles.manage`
- **Answer:** 200, `data`: `redirect`
- **Errors:** 409 “Built-in roles and roles in use cannot be deleted.”; 404 no such record, or not yours to see

## Branches, locations, departments

| Method | Address | Permission |
|---|---|---|
| GET | `/api/branches` | `branches.manage` |
| GET | `/api/branches/form` | `branches.manage` |
| GET | `/api/branches/{id}/form` | `branches.manage` |
| GET | `/api/branches/{id}` | `branches.manage` |
| POST | `/api/branches` | `branches.manage` |
| PATCH | `/api/branches/{id}/status` | `branches.manage` |
| PUT | `/api/branches/{id}` | `branches.manage` |
| DELETE | `/api/branches/{id}` | `branches.manage` |
| GET | `/api/departments` | `departments.manage` |
| GET | `/api/departments/form` | `departments.manage` |
| GET | `/api/departments/{id}/form` | `departments.manage` |
| GET | `/api/departments/{id}` | `departments.manage` |
| POST | `/api/departments` | `departments.manage` |
| PATCH | `/api/departments/{id}/status` | `departments.manage` |
| PUT | `/api/departments/{id}` | `departments.manage` |
| DELETE | `/api/departments/{id}` | `departments.manage` |
| GET | `/api/locations` | `branches.manage` |
| GET | `/api/locations/form` | `branches.manage` |
| GET | `/api/locations/{id}/form` | `branches.manage` |
| GET | `/api/locations/{id}` | `branches.manage` |
| POST | `/api/locations` | `branches.manage` |
| PATCH | `/api/locations/{id}/status` | `branches.manage` |
| PUT | `/api/locations/{id}` | `branches.manage` |
| DELETE | `/api/locations/{id}` | `branches.manage` |

### GET /api/branches

List, page by page.

- **Sign-in:** needed. **Permission:** `branches.manage`
- **Query:** `active`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `route`, `title`, `singular`, `intro`, `f` (filters used), `columns` (code, name, phone, address), `extraFilters[]`, `rows[]` (id, code, name, address, phone, email, is_active, created_at, updated_at), `pager`, `total`

### GET /api/branches/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `branches.manage`
- **Answer:** 200, `data`: `route`, `title`, `singular`, `intro`, `row`, `fields[]` (name, type, label, options)

### GET /api/branches/{id}/form

The record and the choices for its form.

- **Sign-in:** needed. **Permission:** `branches.manage`
- **Answer:** 200, `data`: `route`, `title`, `singular`, `intro`, `row` (id, code, name, address, phone, email, is_active, created_at, updated_at), `fields[]` (name, type, label, options)
- **Errors:** 404 no such record, or not yours to see

### GET /api/branches/{id}

One record.

- **Sign-in:** needed. **Permission:** `branches.manage`
- **Answer:** 200, `data`: `id`, `code`, `name`, `address`, `phone`, `email`, `is_active`, `created_at`, `updated_at`
- **Errors:** 404 no such record, or not yours to see

### POST /api/branches

Message on success: “Branch added.”

- **Sign-in:** needed. **Permission:** `branches.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `code` | yes | Code: letters and digits, at most 10 characters, not used yet |
| `name` | yes | Name: at most 120 characters, not used yet |
| `phone` | no | Phone: at most 30 characters, digits, spaces and + ( ) - |
| `email` | no | E-mail: e-mail address, at most 150 characters |
| `address` | no | Address: at most 255 characters |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 422 a field is wrong

### PATCH /api/branches/{id}/status

Message on success: “Branch deactivated.”

- **Sign-in:** needed. **Permission:** `branches.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `status` | – | `active` or `inactive`; without it, the opposite of the current state |

- **Answer:** 200, no `data`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### PUT /api/branches/{id}

Message on success: “Branch saved.”

- **Sign-in:** needed. **Permission:** `branches.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `code` | yes | Code: letters and digits, at most 10 characters, not used yet |
| `name` | yes | Name: at most 120 characters, not used yet |
| `phone` | no | Phone: at most 30 characters, digits, spaces and + ( ) - |
| `email` | no | E-mail: e-mail address, at most 150 characters |
| `address` | no | Address: at most 255 characters |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### DELETE /api/branches/{id}

Message on success: “Branch deleted.”

- **Sign-in:** needed. **Permission:** `branches.manage`
- **Answer:** 200, no `data`
- **Errors:** 409 ““Head Office” is in use and cannot be deleted. Deactivate it instead.”; 404 no such record, or not yours to see

### GET /api/departments

List, page by page.

- **Sign-in:** needed. **Permission:** `departments.manage`
- **Query:** `active`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `route`, `title`, `singular`, `intro`, `f` (filters used), `columns` (code, name, description), `extraFilters[]`, `rows[]` (id, code, name, description, is_active, created_at, updated_at), `pager`, `total`

### GET /api/departments/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `departments.manage`
- **Answer:** 200, `data`: `route`, `title`, `singular`, `intro`, `row`, `fields[]` (name, type, label, options)

### GET /api/departments/{id}/form

The record and the choices for its form.

- **Sign-in:** needed. **Permission:** `departments.manage`
- **Answer:** 200, `data`: `route`, `title`, `singular`, `intro`, `row` (id, code, name, description, is_active, created_at, updated_at), `fields[]` (name, type, label, options)
- **Errors:** 404 no such record, or not yours to see

### GET /api/departments/{id}

One record.

- **Sign-in:** needed. **Permission:** `departments.manage`
- **Answer:** 200, `data`: `id`, `code`, `name`, `description`, `is_active`, `created_at`, `updated_at`
- **Errors:** 404 no such record, or not yours to see

### POST /api/departments

Message on success: “Department added.”

- **Sign-in:** needed. **Permission:** `departments.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `code` | yes | Code: letters and digits, at most 10 characters, not used yet |
| `name` | yes | Name: at most 120 characters, not used yet |
| `description` | no | Description: at most 255 characters |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 422 a field is wrong

### PATCH /api/departments/{id}/status

Message on success: “Department deactivated.”

- **Sign-in:** needed. **Permission:** `departments.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `status` | – | `active` or `inactive`; without it, the opposite of the current state |

- **Answer:** 200, no `data`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### PUT /api/departments/{id}

Message on success: “Department saved.”

- **Sign-in:** needed. **Permission:** `departments.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `code` | yes | Code: letters and digits, at most 10 characters, not used yet |
| `name` | yes | Name: at most 120 characters, not used yet |
| `description` | no | Description: at most 255 characters |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### DELETE /api/departments/{id}

Message on success: “Department deleted.”

- **Sign-in:** needed. **Permission:** `departments.manage`
- **Answer:** 200, no `data`
- **Errors:** 404 no such record, or not yours to see

### GET /api/locations

List, page by page.

- **Sign-in:** needed. **Permission:** `branches.manage`
- **Query:** `active`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `route`, `title`, `singular`, `intro`, `f` (filters used), `columns` (branch_name, name, description), `extraFilters[]`, `rows[]`, `pager`, `total`

### GET /api/locations/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `branches.manage`
- **Answer:** 200, `data`: `route`, `title`, `singular`, `intro`, `row`, `fields[]` (name, type, label, options)

### GET /api/locations/{id}/form

The record and the choices for its form.

- **Sign-in:** needed. **Permission:** `branches.manage`
- **Answer:** 200, `data`: `route`, `title`, `singular`, `intro`, `row` (id, branch_id, name, description, is_active, created_at, updated_at), `fields[]` (name, type, label, options)
- **Errors:** 404 no such record, or not yours to see

### GET /api/locations/{id}

One record.

- **Sign-in:** needed. **Permission:** `branches.manage`
- **Answer:** 200, `data`: `id`, `branch_id`, `name`, `description`, `is_active`, `created_at`, `updated_at`
- **Errors:** 404 no such record, or not yours to see

### POST /api/locations

Message on success: “Location added.”

- **Sign-in:** needed. **Permission:** `branches.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `branch_id` | yes | Branch: id of an existing record of `branches` |
| `name` | yes | Name: at most 120 characters |
| `description` | no | Description: at most 255 characters |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 422 a field is wrong

### PATCH /api/locations/{id}/status

Message on success: “Location deactivated.”

- **Sign-in:** needed. **Permission:** `branches.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `status` | – | `active` or `inactive`; without it, the opposite of the current state |

- **Answer:** 200, no `data`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### PUT /api/locations/{id}

Message on success: “Location saved.”

- **Sign-in:** needed. **Permission:** `branches.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `name` | yes | Name: at most 120 characters |
| `description` | no | Description: at most 255 characters |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### DELETE /api/locations/{id}

Message on success: “Location deleted.”

- **Sign-in:** needed. **Permission:** `branches.manage`
- **Answer:** 200, no `data`
- **Errors:** 404 no such record, or not yours to see

## Categories

| Method | Address | Permission |
|---|---|---|
| GET | `/api/categories` | `categories.manage` |
| GET | `/api/categories/form` | `categories.manage` |
| GET | `/api/categories/{id}/form` | `categories.manage` |
| GET | `/api/categories/{id}` | `categories.manage` or `assets.view` |
| POST | `/api/categories` | `categories.manage` |
| PATCH | `/api/categories/{id}/status` | `categories.manage` |
| PUT | `/api/categories/{id}` | `categories.manage` |
| DELETE | `/api/categories/{id}` | `categories.manage` |
| GET | `/api/ticket-categories` | `tickets.categories` |
| GET | `/api/ticket-categories/form` | `tickets.categories` |
| GET | `/api/ticket-categories/{id}/form` | `tickets.categories` |
| GET | `/api/ticket-categories/{id}` | `tickets.categories` |
| POST | `/api/ticket-categories` | `tickets.categories` |
| PATCH | `/api/ticket-categories/{id}/status` | `tickets.categories` |
| PUT | `/api/ticket-categories/{id}` | `tickets.categories` |
| DELETE | `/api/ticket-categories/{id}` | `tickets.categories` |

### GET /api/categories

List, page by page.

- **Sign-in:** needed. **Permission:** `categories.manage`
- **Query:** `active`, `kind`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `route`, `title`, `singular`, `intro`, `f` (filters used), `columns` (code, name, kind, description, asset_count, created_at), `extraFilters` (kind), `rows[]` (id, code, name, kind, description, is_active, created_at, updated_at, asset_count, item_count), `pager`, `total`

### GET /api/categories/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `categories.manage`
- **Answer:** 200, `data`: `route`, `title`, `singular`, `intro`, `row`, `fields[]` (name, type, label, options)

### GET /api/categories/{id}/form

The record and the choices for its form.

- **Sign-in:** needed. **Permission:** `categories.manage`
- **Answer:** 200, `data`: `route`, `title`, `singular`, `intro`, `row` (id, code, name, kind, description, is_active, created_at, updated_at), `fields[]` (name, type, label, options)
- **Errors:** 404 no such record, or not yours to see

### GET /api/categories/{id}

One record.

- **Sign-in:** needed. **Permission:** `categories.manage` or `assets.view`
- **Answer:** 200, `data`: `c` (id, code, name, kind, description, is_active, created_at, updated_at, asset_count, item_count), `counts` (registered, available, allocated, under_maintenance, damaged, lost, disposed, inactive), `assets[]` (id, asset_code, name, category_id, description, serial_number, model, manufacturer, purchase_date, purchase_cost, invoice_no, supplier_id, warranty_start, warranty_expiry, …)
- **Errors:** 404 no such record, or not yours to see

### POST /api/categories

Message on success: “Category added.”

- **Sign-in:** needed. **Permission:** `categories.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `code` | yes | Code: letters and digits, at most 10 characters, not used yet |
| `name` | yes | Name: at most 120 characters, not used yet |
| `kind` | yes | Used for: `asset`, `consumable`, `both` |
| `description` | no | Description: at most 255 characters |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 422 a field is wrong

### PATCH /api/categories/{id}/status

Message on success: “Category deactivated.”

- **Sign-in:** needed. **Permission:** `categories.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `status` | – | `active` or `inactive`; without it, the opposite of the current state |

- **Answer:** 200, no `data`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### PUT /api/categories/{id}

Message on success: “Category saved.”

- **Sign-in:** needed. **Permission:** `categories.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `code` | yes | Code: letters and digits, at most 10 characters, not used yet |
| `name` | yes | Name: at most 120 characters, not used yet |
| `kind` | yes | Used for: `asset`, `consumable`, `both` |
| `description` | no | Description: at most 255 characters |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### DELETE /api/categories/{id}

Message on success: “Category deleted.”

- **Sign-in:** needed. **Permission:** `categories.manage`
- **Answer:** 200, no `data`
- **Errors:** 409 ““Counted” is in use and cannot be deleted. Deactivate it instead.”; 404 no such record, or not yours to see

### GET /api/ticket-categories

List, page by page.

- **Sign-in:** needed. **Permission:** `tickets.categories`
- **Query:** `active`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `route`, `title`, `singular`, `intro`, `f` (filters used), `columns` (name, description), `extraFilters[]`, `rows[]` (id, name, description, is_active, created_at, updated_at), `pager`, `total`

### GET /api/ticket-categories/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `tickets.categories`
- **Answer:** 200, `data`: `route`, `title`, `singular`, `intro`, `row`, `fields[]` (name, type, label, options)

### GET /api/ticket-categories/{id}/form

The record and the choices for its form.

- **Sign-in:** needed. **Permission:** `tickets.categories`
- **Answer:** 200, `data`: `route`, `title`, `singular`, `intro`, `row` (id, name, description, is_active, created_at, updated_at), `fields[]` (name, type, label, options)
- **Errors:** 404 no such record, or not yours to see

### GET /api/ticket-categories/{id}

One record.

- **Sign-in:** needed. **Permission:** `tickets.categories`
- **Answer:** 200, `data`: `id`, `name`, `description`, `is_active`, `created_at`, `updated_at`
- **Errors:** 404 no such record, or not yours to see

### POST /api/ticket-categories

Message on success: “Ticket category added.”

- **Sign-in:** needed. **Permission:** `tickets.categories`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `name` | yes | Name: at most 120 characters, not used yet |
| `description` | no | Description: at most 255 characters |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 422 a field is wrong

### PATCH /api/ticket-categories/{id}/status

Message on success: “Ticket category deactivated.”

- **Sign-in:** needed. **Permission:** `tickets.categories`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `status` | – | `active` or `inactive`; without it, the opposite of the current state |

- **Answer:** 200, no `data`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### PUT /api/ticket-categories/{id}

Message on success: “Ticket category saved.”

- **Sign-in:** needed. **Permission:** `tickets.categories`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `name` | yes | Name: at most 120 characters, not used yet |
| `description` | no | Description: at most 255 characters |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### DELETE /api/ticket-categories/{id}

Message on success: “Ticket category deleted.”

- **Sign-in:** needed. **Permission:** `tickets.categories`
- **Answer:** 200, no `data`
- **Errors:** 404 no such record, or not yours to see

## Suppliers

| Method | Address | Permission |
|---|---|---|
| GET | `/api/suppliers` | `suppliers.manage` |
| GET | `/api/suppliers/form` | `suppliers.manage` |
| GET | `/api/suppliers/{id}/form` | `suppliers.manage` |
| GET | `/api/suppliers/{id}` | `suppliers.manage` or `assets.view` |
| POST | `/api/suppliers` | `suppliers.manage` |
| PATCH | `/api/suppliers/{id}/status` | `suppliers.manage` |
| PUT | `/api/suppliers/{id}` | `suppliers.manage` |
| DELETE | `/api/suppliers/{id}` | `suppliers.manage` |

### GET /api/suppliers

List, page by page.

- **Sign-in:** needed. **Permission:** `suppliers.manage`
- **Query:** `active`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `route`, `title`, `singular`, `intro`, `f` (filters used), `columns` (name, contact_person, phone, email), `extraFilters[]`, `rows[]` (id, name, contact_person, phone, email, address, registration_no, description, is_active, created_at, updated_at), `pager`, `total`

### GET /api/suppliers/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `suppliers.manage`
- **Answer:** 200, `data`: `route`, `title`, `singular`, `intro`, `row`, `fields[]` (name, type, label, options)

### GET /api/suppliers/{id}/form

The record and the choices for its form.

- **Sign-in:** needed. **Permission:** `suppliers.manage`
- **Answer:** 200, `data`: `route`, `title`, `singular`, `intro`, `row` (id, name, contact_person, phone, email, address, registration_no, description, is_active, created_at, updated_at), `fields[]` (name, type, label, options)
- **Errors:** 404 no such record, or not yours to see

### GET /api/suppliers/{id}

One record.

- **Sign-in:** needed. **Permission:** `suppliers.manage` or `assets.view`
- **Answer:** 200, `data`: `s` (id, name, contact_person, phone, email, address, registration_no, description, is_active, created_at, updated_at), `counts` (registered, available, allocated, under_maintenance, damaged, lost, disposed, inactive), `assets[]` (id, asset_code, name, category_id, description, serial_number, model, manufacturer, purchase_date, purchase_cost, invoice_no, supplier_id, warranty_start, warranty_expiry, …), `purchases[]`, `receipts[]`
- **Errors:** 404 no such record, or not yours to see

### POST /api/suppliers

Message on success: “Supplier added.”

- **Sign-in:** needed. **Permission:** `suppliers.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `name` | yes | Name: at most 150 characters, not used yet |
| `registration_no` | no | Business registration no.: at most 50 characters |
| `contact_person` | no | Contact person: at most 120 characters |
| `phone` | no | Phone: at most 30 characters, digits, spaces and + ( ) - |
| `email` | no | E-mail: e-mail address, at most 150 characters |
| `address` | no | Address: at most 255 characters |
| `description` | no | Description: at most 500 characters |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 422 a field is wrong

### PATCH /api/suppliers/{id}/status

Message on success: “Supplier deactivated.”

- **Sign-in:** needed. **Permission:** `suppliers.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `status` | – | `active` or `inactive`; without it, the opposite of the current state |

- **Answer:** 200, no `data`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### PUT /api/suppliers/{id}

Message on success: “Supplier saved.”

- **Sign-in:** needed. **Permission:** `suppliers.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `name` | yes | Name: at most 150 characters, not used yet |
| `registration_no` | no | Business registration no.: at most 50 characters |
| `contact_person` | no | Contact person: at most 120 characters |
| `phone` | no | Phone: at most 30 characters, digits, spaces and + ( ) - |
| `email` | no | E-mail: e-mail address, at most 150 characters |
| `address` | no | Address: at most 255 characters |
| `description` | no | Description: at most 500 characters |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### DELETE /api/suppliers/{id}

Message on success: “Supplier deleted.”

- **Sign-in:** needed. **Permission:** `suppliers.manage`
- **Answer:** 200, no `data`
- **Errors:** 409 ““Api Supplier 2” is in use and cannot be deleted. Deactivate it instead.”; 404 no such record, or not yours to see

## Assets

| Method | Address | Permission |
|---|---|---|
| GET | `/api/asset-history` | `assets.view` |
| GET | `/api/assets` | `assets.view` |
| GET | `/api/assets/{id}` | `assets.view` |
| GET | `/api/assets/{id}/history` | `assets.view` |
| GET | `/api/assets/export/{excel\|pdf}` | signed in |
| GET | `/api/assets/form` | `assets.manage` |
| GET | `/api/assets/{id}/form` | `assets.manage` |
| POST | `/api/assets` | `assets.manage` |
| POST | `/api/assets/{id}/status` | `assets.manage` |
| POST | `/api/assets/{id}/dispose` | `assets.dispose` |
| PATCH | `/api/assets/{id}/active` | `assets.manage` |
| PUT | `/api/assets/{id}` | `assets.manage` |
| DELETE | `/api/assets/{id}` | `assets.manage` |
| DELETE | `/api/assets/{id}/files/{fileId}` | `assets.manage` |
| GET | `/api/catalogue` | `assets.catalogue` |
| GET | `/api/asset-lookup` | `assets.view` or `assets.catalogue` |

<details><summary><b>Examples of requests and answers</b></summary>

`POST /api/assets` as Inventory Officer, status **201**

Request:

```json
{
  "name": "Laptop", "category_id": 1, "branch_id": 1, "asset_condition": "good", "serial_number": "SN-1001", "purchase_date": "2026-12-01",
  "purchase_cost": "150000"
}
```

Answer:

```json
{ "success": true, "message": "Asset registered.", "data": {"id": 1, "redirect": "/assets/1"} }
```

`GET /api/assets?q=laptop&status=available` as Inventory Officer, status **200**

```json
{
  "success": true, "message": "",
  "data": {
    "f": {
      "category_id": "", "branch_id": "", "department_id": "", "status": "available", "condition": "", "active": "", "supplier_id": "",
      "purchased_from": "", "purchased_to": "", "warranty": "", "q": "laptop", "sort": "", "dir": ""
    },
    "suppliers": [ {"id": 1, "name": "Example Supplier"} ],
    "categories": [ {"id": 1, "name": "Computer Equipment"} ],
    "branches": [ {"id": 1, "name": "Head Office"} ], "departments": [ {"id": 1, "name": "Administration"} ],
    "rows": [
      {
        "id": 5, "asset_code": "AAIB-COM-00005", "name": "Laptop 5", "category_id": 1, "description": null, "serial_number": "SN-1005", "model": null,
        "manufacturer": null, "purchase_date": null, "purchase_cost": null, "invoice_no": null, "supplier_id": null, "warranty_start": null,
        "warranty_expiry": null, "warranty_notified_for": null, "branch_id": 2, "department_id": null, "location_id": null, "asset_condition": "good",
        "status": "available", "is_active": 1, "disposed_at": null, "disposal_reason": null, "next_service_date": null, "created_by": "3",
        "created_at": "2026-12-31 10:17:18", "updated_at": "2026-12-31 10:17:18", "category_name": "Computer Equipment", "branch_name": "Test Branch",
        "department_name": null, "location_name": null, "supplier_name": null, "creator_name": "Test Inventory Officer", "allocation_id": null,
        "holder_id": null, "holder_name": null
      }
    ],
    "pager": { "page": 1, "pages": 1, "perPage": 15, "total": 5 },
    "total": 5
  }
}
```

`GET /api/assets/1` as Inventory Officer, status **200**

```json
{
  "success": true, "message": "",
  "data": {
    "a": {
      "id": 1, "asset_code": "AAIB-COM-00001", "name": "Laptop", "category_id": 1, "description": null, "serial_number": "SN-1001", "model": null,
      "manufacturer": null, "purchase_date": "2026-12-01", "purchase_cost": "150000.00", "invoice_no": null, "supplier_id": null,
      "warranty_start": null, "warranty_expiry": null, "warranty_notified_for": null, "branch_id": 1, "department_id": null, "location_id": null,
      "asset_condition": "good", "status": "available", "is_active": 1, "disposed_at": null, "disposal_reason": null, "next_service_date": null,
      "created_by": "3", "created_at": "2026-12-31 10:17:17", "updated_at": "2026-12-31 10:17:17", "category_name": "Computer Equipment",
      "branch_name": "Head Office", "department_name": null, "location_name": null, "supplier_name": null, "creator_name": "Test Inventory Officer",
      "allocation_id": null, "holder_id": null, "holder_name": null
    },
    "files": [],
    "history": [
      {
        "id": 1, "asset_id": 1, "event": "created", "description": "Asset AAIB-COM-00001 registered", "reference_no": null, "reference_link": null,
        "user_id": 3, "created_at": "2026-12-31 10:17:17", "asset_code": "AAIB-COM-00001", "asset_name": "Laptop",
        "full_name": "Test Inventory Officer"
      }
    ],
    "allocations": [], "maintenance": [], "tickets": []
  }
}
```

`POST /api/assets` as Inventory Officer, status **422**

Request:

```json
{ "name": "", "category_id": 1, "branch_id": 1, "asset_condition": "good" }
```

Answer:

```json
{
  "success": false, "message": "Please correct the highlighted fields.", "data": null, "code": "invalid",
  "errors": { "name": "Asset name is required." }
}
```

</details>

### GET /api/asset-lookup

Finds one asset by the asset number or serial number that a phone has scanned.

- **Sign-in:** needed. **Permission:** `assets.view` or `assets.catalogue`
- **Query:** `code` (needed, at most 100 characters)
- **Answer:** 200, `data`: `a` (id, asset_code, name, description, model, manufacturer, serial_number, asset_condition, status, category_name, branch_name, location_name; with `full` also warranty_expiry, department_name, holder_name),
  `full` (the whole record may be opened), `mine` (issued to the user), `requestable`
- **Errors:** 404 no such asset, or in another branch; 422 `code` is missing

### GET /api/asset-history

List, page by page.

- **Sign-in:** needed. **Permission:** `assets.view`
- **Query:** `activity`, `branch_id`, `from`, `to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `a`, `f` (filters used), `branches[]` (id, name), `rows[]` (id, asset_id, event, description, reference_no, reference_link, user_id, created_at, asset_code, asset_name, full_name), `pager`, `total`

### GET /api/assets

List, page by page.

- **Sign-in:** needed. **Permission:** `assets.view`
- **Query:** `category_id`, `branch_id`, `department_id`, `status`, `condition`, `active`, `supplier_id`, `purchased_from`, `purchased_to`, `warranty`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `suppliers[]` (id, name), `categories[]` (id, name), `branches[]` (id, name), `departments[]` (id, name), `rows[]` (id, asset_code, name, category_id, description, serial_number, model, manufacturer, purchase_date, purchase_cost, invoice_no, supplier_id, warranty_start, warranty_expiry, …), `pager`, `total`

### GET /api/assets/{id}

One record.

- **Sign-in:** needed. **Permission:** `assets.view`
- **Answer:** 200, `data`: `a` (id, asset_code, name, category_id, description, serial_number, model, manufacturer, purchase_date, purchase_cost, invoice_no, supplier_id, warranty_start, warranty_expiry, …), `files[]`, `history[]` (id, asset_id, event, description, reference_no, reference_link, user_id, created_at, asset_code, asset_name, full_name), `allocations[]` (id, allocation_no, asset_id, stock_item_id, quantity, stock_transaction_id, user_id, branch_id, department_id, request_id, issued_by, issued_at, expected_return, condition_out, …), `maintenance[]` (id, maintenance_no, asset_id, branch_id, ticket_id, request_id, schedule_id, occurrence_date, maintenance_type, priority, problem_description, technician_id, scheduled_date, start_time, …), `tickets[]` (id, ticket_no, requester_id, branch_id, department_id, asset_id, category_id, subject, description, priority, status, waiting_for, technician_id, first_response_at, …)
- **Errors:** 404 no such record, or not yours to see

### GET /api/assets/{id}/history

List, page by page.

- **Sign-in:** needed. **Permission:** `assets.view`
- **Query:** `activity`, `branch_id`, `from`, `to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `a` (id, asset_code, name, category_id, description, serial_number, model, manufacturer, purchase_date, purchase_cost, invoice_no, supplier_id, warranty_start, warranty_expiry, …), `f` (filters used), `branches[]` (id, name), `rows[]` (id, asset_id, event, description, reference_no, reference_link, user_id, created_at, asset_code, asset_name, full_name), `pager`, `total`
- **Errors:** 404 no such record, or not yours to see

### GET /api/assets/export/{excel|pdf}

The asset list as a file.

- **Sign-in:** needed. **Permission:** none, every employee
- **Query:** `category_id`, `branch_id`, `department_id`, `status`, `condition`, `active`, `supplier_id`, `purchased_from`, `purchased_to`, `warranty`, `q`, `sort`, `dir`
- **Answer:** 200

### GET /api/assets/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `assets.manage`
- **Answer:** 200, `data`: `a`, `suppliers[]` (id, name), `locations[]`, `categories[]` (id, name), `branches[]` (id, name), `departments[]` (id, name)

### GET /api/assets/{id}/form

The record and the choices for its form.

- **Sign-in:** needed. **Permission:** `assets.manage`
- **Answer:** 200, `data`: `a` (id, asset_code, name, category_id, description, serial_number, model, manufacturer, purchase_date, purchase_cost, invoice_no, supplier_id, warranty_start, warranty_expiry, …), `suppliers[]` (id, name), `locations[]`, `categories[]` (id, name), `branches[]` (id, name), `departments[]` (id, name)
- **Errors:** 404 no such record, or not yours to see

### POST /api/assets

Message on success: “Asset registered.”

- **Sign-in:** needed. **Permission:** `assets.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `name` | yes | Asset name: at most 150 characters |
| `category_id` | yes | Category: id of an existing record of `categories` |
| `description` | no | Description: at most 2000 characters |
| `serial_number` | no | Serial number: at most 100 characters, not used yet |
| `model` | no | Model: at most 120 characters |
| `manufacturer` | no | Manufacturer: at most 120 characters |
| `purchase_date` | no | Purchase date: `YYYY-MM-DD` |
| `purchase_cost` | no | Purchase cost: number, at least 0, below 1000000000000 |
| `invoice_no` | no | Invoice number: at most 80 characters |
| `supplier_id` | no | Supplier: id of an existing record of `suppliers` |
| `warranty_start` | no | Warranty start: `YYYY-MM-DD` |
| `warranty_expiry` | no | Warranty expiry: `YYYY-MM-DD` |
| `department_id` | no | Department: id of an existing record of `departments` |
| `location_id` | no | Location: id of an existing record of `locations` |
| `branch_id` | yes | Branch: id of an existing record of `branches` |
| `asset_condition` | yes | Condition: `excellent`, `good`, `fair`, `damaged`, `unserviceable` |
| `files` | – | files, see [Uploads](#uploads-and-downloads); field name `files[]` |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 409 “The warranty cannot expire before it starts.”; 422 a field is wrong

### POST /api/assets/{id}/status

Message on success: “Asset status updated.”

- **Sign-in:** needed. **Permission:** `assets.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `status` | – | new status |
| `asset_condition` | – | new condition |
| `note` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “A damaged or unserviceable asset cannot be marked as available.”, “Choose a valid status and condition.”, “Give a reason for the change.”, “A disposed asset cannot change status.”; 404 no such record, or not yours to see

### POST /api/assets/{id}/dispose

Message on success: “Asset disposed. Its history stays available.”

- **Sign-in:** needed. **Permission:** `assets.dispose`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `reason` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “This asset is allocated to an employee. Complete its return before you dispose of it.”; 404 no such record, or not yours to see

### PATCH /api/assets/{id}/active

Message on success: “Asset activated.”

- **Sign-in:** needed. **Permission:** `assets.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `status` | – | `active` or `inactive`; without it, the opposite of the current state |

- **Answer:** 200, no `data`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### PUT /api/assets/{id}

Message on success: “Asset saved.”

- **Sign-in:** needed. **Permission:** `assets.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `name` | yes | Asset name: at most 150 characters |
| `category_id` | yes | Category: id of an existing record of `categories` |
| `description` | no | Description: at most 2000 characters |
| `serial_number` | no | Serial number: at most 100 characters, not used yet |
| `model` | no | Model: at most 120 characters |
| `manufacturer` | no | Manufacturer: at most 120 characters |
| `purchase_date` | no | Purchase date: `YYYY-MM-DD` |
| `purchase_cost` | no | Purchase cost: number, at least 0, below 1000000000000 |
| `invoice_no` | no | Invoice number: at most 80 characters |
| `supplier_id` | no | Supplier: id of an existing record of `suppliers` |
| `warranty_start` | no | Warranty start: `YYYY-MM-DD` |
| `warranty_expiry` | no | Warranty expiry: `YYYY-MM-DD` |
| `department_id` | no | Department: id of an existing record of `departments` |
| `location_id` | no | Location: id of an existing record of `locations` |
| `files` | – | files, see [Uploads](#uploads-and-downloads); field name `files[]` |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### DELETE /api/assets/{id}

Message on success: “Asset deactivated. Its history stays available.”

- **Sign-in:** needed. **Permission:** `assets.manage`
- **Answer:** 200, `data`: `redirect`
- **Errors:** 404 no such record, or not yours to see

### DELETE /api/assets/{id}/files/{fileId}

Message on success: “File removed.”

- **Sign-in:** needed. **Permission:** `assets.manage`
- **Answer:** 200, no `data`
- **Errors:** 404 no such record, or not yours to see

### GET /api/catalogue

List, page by page.

- **Sign-in:** needed. **Permission:** `assets.catalogue`
- **Query:** `category_id`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `categories[]` (id, name), `stock[]` (id, item_code, name, unit, description, category_name, quantity), `rows[]` (id, asset_code, name, description, model, manufacturer, asset_condition, category_name, location_name), `pager`, `total`

## Stock

| Method | Address | Permission |
|---|---|---|
| GET | `/api/stock` | `stock.view` or `stock.manage` |
| GET | `/api/stock/items/{id}` | `stock.view` or `stock.manage` |
| GET | `/api/stock/low` | `stock.view` or `stock.manage` |
| GET | `/api/stock/history` | `stock.view` or `stock.manage` |
| GET | `/api/stock/history/{id}` | `stock.view` or `stock.manage` |
| GET | `/api/stock/items/form` | `stock.manage` |
| GET | `/api/stock/items/{id}/form` | `stock.manage` |
| GET | `/api/stock/in/form` | `stock.manage` |
| GET | `/api/stock/out/form` | `stock.manage` |
| GET | `/api/stock/adjustment/form` | `stock.manage` |
| POST | `/api/stock/items` | `stock.manage` |
| POST | `/api/stock/in` | `stock.manage` |
| POST | `/api/stock/out` | `stock.manage` |
| POST | `/api/stock/adjustment` | `stock.manage` |
| POST | `/api/stock/history/{id}/approve` | `stock.approve` |
| POST | `/api/stock/history/{id}/reject` | `stock.approve` |
| PUT | `/api/stock/items/{id}` | `stock.manage` |
| PUT | `/api/stock/items/{id}/minimum` | `stock.manage` |

<details><summary><b>Examples of requests and answers</b></summary>

`POST /api/stock/items` as Inventory Officer, status **201**

Request:

```json
{ "name": "Printer paper A4", "category_id": 6, "unit": "box" }
```

Answer:

```json
{ "success": true, "message": "Stock item added. Receive stock to set its first quantity.", "data": {"id": 1, "redirect": "/stock/items/1"} }
```

`GET /api/stock` as Inventory Officer, status **200**

```json
{
  "success": true, "message": "",
  "data": {
    "f": { "category_id": "", "branch_id": "", "level": "", "active": "", "q": "", "sort": "", "dir": "" },
    "cards": { "units": 20, "low": 0, "out": 0, "received": 20, "issued": 0, "items": 1, "waiting": 0 },
    "categories": [ {"id": 6, "name": "Electrical Equipment"} ],
    "branches": [ {"id": 1, "name": "Head Office"} ],
    "rows": [
      {
        "id": 1, "item_code": "ITM-00001", "name": "Printer paper A4", "category_id": 6, "unit": "box", "supplier_id": null, "description": null,
        "is_active": 1, "created_at": "2026-12-31 10:17:19", "updated_at": "2026-12-31 10:17:19", "category_name": "Electrical Equipment",
        "quantity": "20", "min_quantity": "5", "low_count": 0
      }
    ],
    "pager": { "page": 1, "pages": 1, "perPage": 15, "total": 1 },
    "total": 1
  }
}
```

`POST /api/stock/out` as Inventory Officer, status **409**

Request:

```json
{
  "stock_item_id": 1, "branch_id": 1, "quantity": 500, "issued_to": 5, "transaction_date": "2026-12-31", "reason": "Office use",
  "request_key": "942e484bdd0040cf91502ad51d87f8b5"
}
```

Answer:

```json
{ "success": false, "message": "Only 20 box of Printer paper A4 in stock at this branch; 500 cannot be taken out.", "data": null }
```

</details>

### GET /api/stock

List, page by page.

- **Sign-in:** needed. **Permission:** `stock.view` or `stock.manage`
- **Query:** `category_id`, `branch_id`, `level`, `active`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `cards` (units, low, out, received, issued, items, waiting), `categories[]` (id, name), `branches[]` (id, name), `rows[]` (id, item_code, name, category_id, unit, supplier_id, description, is_active, created_at, updated_at, category_name, quantity, min_quantity, low_count), `pager`, `total`

### GET /api/stock/items/{id}

One record.

- **Sign-in:** needed. **Permission:** `stock.view` or `stock.manage`
- **Answer:** 200, `data`: `item` (id, item_code, name, category_id, unit, supplier_id, description, is_active, created_at, updated_at, category_name, supplier_name), `levels[]` (id, stock_item_id, branch_id, quantity, min_quantity, updated_at, low_notified_at, branch_name), `transactions[]` (id, transaction_no, stock_item_id, branch_id, type, quantity, previous_quantity, updated_quantity, unit_cost, supplier_id, delivery_id, transfer_id, issued_to, department_id, …)
- **Errors:** 404 no such record, or not yours to see

### GET /api/stock/low

List, page by page.

- **Sign-in:** needed. **Permission:** `stock.view` or `stock.manage`
- **Query:** `category_id`, `branch_id`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `categories[]` (id, name), `branches[]` (id, name), `rows[]` (id, item_code, name, unit, category_name, branch_name, branch_id, quantity, min_quantity, supplier_name, shortage), `pager`, `total`

### GET /api/stock/history

List, page by page.

- **Sign-in:** needed. **Permission:** `stock.view` or `stock.manage`
- **Query:** `type`, `status`, `branch_id`, `item_id`, `from`, `to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `items[]` (id, name), `branches[]` (id, name), `rows[]` (id, transaction_no, stock_item_id, branch_id, type, quantity, previous_quantity, updated_quantity, unit_cost, supplier_id, delivery_id, transfer_id, issued_to, department_id, …), `pager`, `total`

### GET /api/stock/history/{id}

One record.

- **Sign-in:** needed. **Permission:** `stock.view` or `stock.manage`
- **Answer:** 200, `data`: `t` (id, transaction_no, stock_item_id, branch_id, type, quantity, previous_quantity, updated_quantity, unit_cost, supplier_id, delivery_id, transfer_id, issued_to, department_id, …)
- **Errors:** 404 no such record, or not yours to see

### GET /api/stock/items/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `stock.manage`
- **Answer:** 200, `data`: `item`, `categories[]` (id, name), `suppliers[]` (id, name)

### GET /api/stock/items/{id}/form

The record and the choices for its form.

- **Sign-in:** needed. **Permission:** `stock.manage`
- **Answer:** 200, `data`: `item` (id, item_code, name, category_id, unit, supplier_id, description, is_active, created_at, updated_at), `categories[]` (id, name), `suppliers[]` (id, name)
- **Errors:** 404 no such record, or not yours to see

### GET /api/stock/in/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `stock.manage`
- **Query:** `item`, `branch`
- **Answer:** 200, `data`: `mode`, `items[]` (id, name), `branches[]` (id, name), `suppliers[]` (id, name), `users[]`, `departments[]`, `item`, `branch`, `needsApproval`

### GET /api/stock/out/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `stock.manage`
- **Query:** `item`, `branch`
- **Answer:** 200, `data`: `mode`, `items[]` (id, name), `branches[]` (id, name), `suppliers[]`, `users[]` (id, name), `departments[]` (id, name), `item`, `branch`, `needsApproval`

### GET /api/stock/adjustment/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `stock.manage`
- **Query:** `item`, `branch`
- **Answer:** 200, `data`: `mode`, `items[]` (id, name), `branches[]` (id, name), `suppliers[]`, `users[]`, `departments[]`, `item`, `branch`, `needsApproval`

### POST /api/stock/items

Message on success: “Stock item added. Receive stock to set its first quantity.”

- **Sign-in:** needed. **Permission:** `stock.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `name` | yes | Item name: at most 150 characters, not used yet |
| `category_id` | yes | Category: id of an existing record of `categories` |
| `unit` | yes | Unit: at most 20 characters |
| `supplier_id` | no | Preferred supplier: id of an existing record of `suppliers` |
| `description` | no | Description: at most 500 characters |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 422 a field is wrong

### POST /api/stock/in

Message on success: “Stock updated.”

- **Sign-in:** needed. **Permission:** `stock.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `stock_item_id` | yes | Item: id of an existing record of `stock_items` |
| `branch_id` | yes | Branch: id of an existing record of `branches` |
| `quantity` | yes | Quantity: whole number above 0, below 1000000 |
| `reference_no` | no | Reference number: at most 80 characters |
| `reason` | yes | Reason: at most 500 characters |
| `unit_cost` | no | Unit cost: number, at least 0, below 10000000000 |
| `supplier_id` | no | Supplier: id of an existing record of `suppliers` |
| `invoice_no` | no | Invoice number: at most 80 characters |
| `movement_date` | no | Delivery date: `YYYY-MM-DD` |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 409 “The date cannot be in the future.”; 422 a field is wrong

### POST /api/stock/out

Message on success: “Stock updated.”

- **Sign-in:** needed. **Permission:** `stock.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `stock_item_id` | yes | Item: id of an existing record of `stock_items` |
| `branch_id` | yes | Branch: id of an existing record of `branches` |
| `quantity` | yes | Quantity: whole number above 0, below 1000000 |
| `reference_no` | no | Reference number: at most 80 characters |
| `reason` | yes | Reason: at most 500 characters |
| `issued_to` | yes | Receiving employee: id of an existing record of `users` |
| `department_id` | no | Department: id of an existing record of `departments` |
| `movement_date` | no | Issue date: `YYYY-MM-DD` |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 409 “Only 3 pcs of Item … in stock at this branch; 4 cannot be taken out.”, “Only 5 pcs of Item … in stock at this branch; 6 cannot be taken out.”; 422 a field is wrong

### POST /api/stock/adjustment

Message on success: “Transaction submitted. The stock changes after approval.”

- **Sign-in:** needed. **Permission:** `stock.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `direction` | yes | Direction: `adjust_in`, `adjust_out` |
| `stock_item_id` | yes | Item: id of an existing record of `stock_items` |
| `branch_id` | yes | Branch: id of an existing record of `branches` |
| `quantity` | yes | Quantity: whole number above 0, below 1000000 |
| `reference_no` | no | Reference number: at most 80 characters |
| `reason` | yes | Reason: at most 500 characters |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 422 a field is wrong

### POST /api/stock/history/{id}/approve

Message on success: “Transaction approved and posted.”

- **Sign-in:** needed. **Permission:** `stock.approve`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `note` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “This transaction has already been reviewed.”, “Only 2 pcs of Item … in stock at this branch; 8 cannot be taken out.”; 404 no such record, or not yours to see

### POST /api/stock/history/{id}/reject

Message on success: “Transaction rejected.”

- **Sign-in:** needed. **Permission:** `stock.approve`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `note` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 404 no such record, or not yours to see

### PUT /api/stock/items/{id}

Message on success: “Stock item saved.”

- **Sign-in:** needed. **Permission:** `stock.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `name` | yes | Item name: at most 150 characters, not used yet |
| `category_id` | yes | Category: id of an existing record of `categories` |
| `unit` | yes | Unit: at most 20 characters |
| `supplier_id` | no | Preferred supplier: id of an existing record of `suppliers` |
| `description` | no | Description: at most 500 characters |
| `is_active` | – | `1` or `0` |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### PUT /api/stock/items/{id}/minimum

Message on success: “Minimum stock saved.”

- **Sign-in:** needed. **Permission:** `stock.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `branch_id` | yes | Branch: id of an existing record of `branches` |
| `min_quantity` | yes | Minimum: whole number, below 1000000 |

- **Answer:** 200, no `data`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

## Purchases

| Method | Address | Permission |
|---|---|---|
| GET | `/api/purchases` | `stock.view` or `stock.manage` |
| GET | `/api/purchases/{id}` | `stock.view` or `stock.manage` |
| GET | `/api/purchases/form` | `stock.manage` |
| POST | `/api/purchases` | `stock.manage` |
| POST | `/api/purchases/{id}/deliveries` | `stock.manage` |
| POST | `/api/purchases/{id}/cancel` | `stock.manage` |

### GET /api/purchases

List, page by page.

- **Sign-in:** needed. **Permission:** `stock.view` or `stock.manage`
- **Query:** `status`, `branch_id`, `supplier_id`, `from`, `to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `branches[]` (id, name), `suppliers[]` (id, name), `rows[]`, `pager`, `total`

### GET /api/purchases/{id}

One record.

- **Sign-in:** needed. **Permission:** `stock.view` or `stock.manage`
- **Answer:** 200, `data`: `p` (id, purchase_no, supplier_id, branch_id, order_date, reference_no, notes, status, created_by, created_at, updated_at, supplier_name, branch_name, user_name, …), `lines[]` (id, purchase_id, stock_item_id, quantity, received_quantity, unit_cost, name, item_code, unit), `deliveries[]` (id, delivery_no, purchase_id, delivery_note_no, invoice_no, delivered_on, notes, received_by, created_at, full_name, units)
- **Errors:** 404 no such record, or not yours to see

### GET /api/purchases/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `stock.manage`
- **Answer:** 200, `data`: `branches[]` (id, name), `suppliers[]` (id, name), `items[]` (id, name)

### POST /api/purchases

Message on success: “Purchase recorded.”

- **Sign-in:** needed. **Permission:** `stock.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `supplier_id` | yes | Supplier: id of an existing record of `suppliers` |
| `branch_id` | yes | Branch: id of an existing record of `branches` |
| `order_date` | yes | Order date: `YYYY-MM-DD` |
| `reference_no` | no | Reference: at most 80 characters |
| `notes` | no | Notes: at most 500 characters |
| `item` | – | list of stock item ids |
| `qty` | – | list of quantities, same order |
| `cost` | – | list of unit prices, same order; may be empty |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 422 a field is wrong

### POST /api/purchases/{id}/deliveries

Message on success: “Delivery recorded and stock updated.”

- **Sign-in:** needed. **Permission:** `stock.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `delivered_on` | yes | Delivery date: `YYYY-MM-DD` |
| `delivery_note_no` | no | Delivery note no.: at most 80 characters |
| `invoice_no` | no | Invoice number: at most 80 characters |
| `notes` | no | Notes: at most 500 characters |
| `received` | – | object: purchase line id → quantity |

- **Answer:** 200, no `data`
- **Errors:** 409 “The received quantity must be between 0 and the 10 still outstanding.”; 422 a field is wrong; 404 no such record, or not yours to see

### POST /api/purchases/{id}/cancel

Message on success: “Purchase cancelled.”

- **Sign-in:** needed. **Permission:** `stock.manage`
- **Answer:** 200, no `data`
- **Errors:** 409 “Only a purchase without deliveries can be cancelled.”; 404 no such record, or not yours to see

## Equipment requests

| Method | Address | Permission |
|---|---|---|
| GET | `/api/equipment-requests` | `requests.create` or `requests.view` |
| GET | `/api/equipment-requests/form` | `requests.create` |
| GET | `/api/equipment-requests/{id}` | `requests.create` or `requests.view` |
| POST | `/api/equipment-requests` | `requests.create` |
| POST | `/api/equipment-requests/{id}/start-review` | `requests.approve` |
| POST | `/api/equipment-requests/{id}/approve` | `requests.approve` |
| POST | `/api/equipment-requests/{id}/reject` | `requests.approve` |
| POST | `/api/equipment-requests/{id}/cancel` | `requests.create` |

<details><summary><b>Examples of requests and answers</b></summary>

`POST /api/equipment-requests` as Staff, status **201**

Request:

```json
{ "kind": "asset", "asset_id": 2, "quantity": 1, "purpose": "Field work", "needed_from": "2027-01-01" }
```

Answer:

```json
{ "success": true, "message": "Your request was submitted.", "data": {"id": 1, "redirect": "/requests/1"} }
```

`GET /api/equipment-requests` as Inventory Officer, status **200**

```json
{
  "success": true, "message": "",
  "data": {
    "f": { "status": "", "branch_id": "", "mine": "", "from": "", "to": "", "q": "", "sort": "", "dir": "" },
    "branches": [ {"id": 1, "name": "Head Office"} ],
    "rows": [
      {
        "id": 1, "request_no": "REQ-2026-00001", "user_id": 5, "branch_id": 2, "asset_id": 2, "stock_item_id": null, "category_id": 1, "quantity": "1",
        "purpose": "Field work", "needed_from": "2027-01-01", "expected_return": null, "status": "submitted", "reviewed_by": null, "reviewed_at": null,
        "review_note": null, "created_at": "2026-12-31 10:17:19", "updated_at": "2026-12-31 10:17:19", "user_name": "Test Employee",
        "employee_no": "T-005", "branch_name": "Test Branch", "category_name": "Computer Equipment", "asset_code": "AAIB-COM-00002",
        "asset_name": "Laptop 2", "unit": null, "reviewer_name": null, "allocation_id": null, "allocation_no": null
      }
    ],
    "pager": { "page": 1, "pages": 1, "perPage": 15, "total": 1 },
    "total": 1
  }
}
```

`POST /api/equipment-requests/1/reject` as Inventory Officer, status **409**

Request:

```json
{ "note": "" }
```

Answer:

```json
{ "success": false, "message": "Give a reason for the rejection.", "data": null }
```

`POST /api/equipment-requests/1/approve` as Inventory Officer, status **200**

Request:

```json
{ "note": "Agreed" }
```

Answer:

```json
{ "success": true, "message": "Request approved.", "data": null }
```

</details>

### GET /api/equipment-requests

List, page by page.

- **Sign-in:** needed. **Permission:** `requests.create` or `requests.view`
- **Query:** `status`, `branch_id`, `mine`, `from`, `to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `branches[]` (id, name), `rows[]`, `pager`, `total`

### GET /api/equipment-requests/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `requests.create`
- **Query:** `asset`, `item`
- **Answer:** 200, `data`: `assets[]` (id, name), `categories[]` (id, name), `asset`, `item`, `items[]` (id, name)

### GET /api/equipment-requests/{id}

One record.

- **Sign-in:** needed. **Permission:** `requests.create` or `requests.view`
- **Answer:** 200, `data`: `r` (id, request_no, user_id, branch_id, asset_id, stock_item_id, category_id, quantity, purpose, needed_from, expected_return, status, reviewed_by, reviewed_at, …), `level`, `issueStock`, `departments[]` (id, name), `assets[]` (id, name)
- **Errors:** 404 no such record, or not yours to see

### POST /api/equipment-requests

Message on success: “Your request was submitted.”

- **Sign-in:** needed. **Permission:** `requests.create`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `kind` | – | `asset` or `stock` |
| `asset_id` | no | Equipment: id of an existing record of `assets` |
| `category_id` | no | Category: id of an existing record of `categories` |
| `stock_item_id` | depends | Item: id of an existing record of `stock_items` |
| `quantity` | depends | Quantity: whole number above 0, below 1000000 |
| `purpose` | yes | Reason: at most 500 characters |
| `needed_from` | yes | Needed from: `YYYY-MM-DD` |
| `expected_return` | no | Expected return: `YYYY-MM-DD` |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 409 “You already have an open request for this equipment.”; 422 a field is wrong

### POST /api/equipment-requests/{id}/start-review

Message on success: “The request is now under review.”

- **Sign-in:** needed. **Permission:** `requests.approve`
- **Answer:** 200, no `data`
- **Errors:** 409 “This request is under review, so this step is no longer possible.”; 404 no such record, or not yours to see

### POST /api/equipment-requests/{id}/approve

Message on success: “Request approved.”

- **Sign-in:** needed. **Permission:** `requests.approve`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `note` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “You cannot decide on your own request.”, “This request is cancelled, so this step is no longer possible.”, “This record belongs to another branch.”; 404 no such record, or not yours to see

### POST /api/equipment-requests/{id}/reject

Message on success: “Request rejected.”

- **Sign-in:** needed. **Permission:** `requests.approve`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `note` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “Give a reason for the rejection.”; 404 no such record, or not yours to see

### POST /api/equipment-requests/{id}/cancel

Message on success: “Request cancelled.”

- **Sign-in:** needed. **Permission:** `requests.create`
- **Answer:** 200, no `data`
- **Errors:** 409 “Only your own open requests can be cancelled.”; 404 no such record, or not yours to see

## Allocations

| Method | Address | Permission |
|---|---|---|
| GET | `/api/allocations` | `requests.create` or `allocations.view` |
| GET | `/api/allocations/form` | `allocations.manage` |
| GET | `/api/allocations/{id}` | `requests.create` or `allocations.view` |
| POST | `/api/allocations` | `allocations.manage` |

<details><summary><b>Examples of requests and answers</b></summary>

`POST /api/allocations` as Inventory Officer, status **201**

Request:

```json
{ "asset_id": 3, "user_id": 5, "expected_return": "2027-01-30", "notes": "With charger" }
```

Answer:

```json
{ "success": true, "message": "Equipment issued.", "data": {"id": 1, "redirect": "/allocations/1"} }
```

`GET /api/allocations` as Inventory Officer, status **200**

```json
{
  "success": true, "message": "",
  "data": {
    "f": { "view": "", "status": "", "branch_id": "", "mine": "", "from": "", "to": "", "q": "", "sort": "", "dir": "" },
    "branches": [ {"id": 1, "name": "Head Office"} ],
    "rows": [
      {
        "id": 1, "allocation_no": "ALC-2026-00001", "asset_id": 3, "stock_item_id": null, "quantity": "1", "stock_transaction_id": null, "user_id": 5,
        "branch_id": 2, "department_id": null, "request_id": null, "issued_by": "3", "issued_at": "2026-12-31 10:17:19",
        "expected_return": "2027-01-30", "condition_out": "good", "notes": "With charger", "status": "active", "returned_at": null,
        "active_asset_id": 3, "asset_code": "AAIB-COM-00003", "asset_name": "Laptop 3", "asset_status": "allocated", "unit": null,
        "transaction_no": null, "user_name": "Test Employee", "employee_no": "T-005", "branch_name": "Test Branch",
        "issuer_name": "Test Inventory Officer", "request_no": null, "department_name": "Administration", "for_department": null
      }
    ],
    "pager": { "page": 1, "pages": 1, "perPage": 15, "total": 1 },
    "total": 1
  }
}
```

`POST /api/allocations` as Inventory Officer, status **409**

Request:

```json
{ "asset_id": 3, "user_id": 5 }
```

Answer:

```json
{ "success": false, "message": "AAIB-COM-00003 is not available.", "data": null }
```

</details>

### GET /api/allocations

List, page by page.

- **Sign-in:** needed. **Permission:** `requests.create` or `allocations.view`
- **Query:** `view`, `status`, `branch_id`, `mine`, `from`, `to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `branches[]` (id, name), `rows[]` (id, allocation_no, asset_id, stock_item_id, quantity, stock_transaction_id, user_id, branch_id, department_id, request_id, issued_by, issued_at, expected_return, condition_out, …), `pager`, `total`

### GET /api/allocations/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `allocations.manage`
- **Query:** `asset`
- **Answer:** 200, `data`: `assets[]`, `users[]` (id, name), `asset`, `departments[]` (id, name), `items[]` (id, name), `branches[]` (id, name)

### GET /api/allocations/{id}

One record.

- **Sign-in:** needed. **Permission:** `requests.create` or `allocations.view`
- **Answer:** 200, `data`: `a` (id, allocation_no, asset_id, stock_item_id, quantity, stock_transaction_id, user_id, branch_id, department_id, request_id, issued_by, issued_at, expected_return, condition_out, …), `returns[]` (id, return_no, allocation_id, requested_by, reason, return_date, status, inspected_by, inspected_at, condition_in, resulting_status, damage_description, inspection_notes, created_at, …)
- **Errors:** 404 no such record, or not yours to see

### POST /api/allocations

Message on success: “Equipment issued.”

- **Sign-in:** needed. **Permission:** `allocations.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `kind` | – | `asset` or `stock` |
| `request_id` | no | Request: id of an existing record of `equipment_requests` |
| `asset_id` | depends | Asset: id of an existing record of `assets` |
| `stock_item_id` | depends | Item: id of an existing record of `stock_items` |
| `quantity` | depends | Quantity: whole number above 0, below 1000000 |
| `branch_id` | depends | Branch: id of an existing record of `branches` |
| `department_id` | no | Department: id of an existing record of `departments` |
| `user_id` | depends | Employee: id of an existing record of `users` |
| `expected_return` | no | Expected return: `YYYY-MM-DD` |
| `notes` | no | Notes: at most 500 characters |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 409 “Equipment can only be issued for an approved request.”, “AAIB-COM-00004 is not available.”, “AAIB-COM-00005 is being transferred to another branch.”, “Only 8 were approved.”, “AAIB-COM-00001 is not available.”, “Only 3 pcs of Item … in stock at this branch; 4 cannot be taken out.” and others; 422 a field is wrong

## Returns

| Method | Address | Permission |
|---|---|---|
| GET | `/api/returns` | `requests.create` or `allocations.view` |
| GET | `/api/returns/{id}` | `requests.create` or `allocations.view` |
| POST | `/api/returns` | `requests.create` or `allocations.manage` |
| POST | `/api/returns/{id}/inspect` | `allocations.manage` |

<details><summary><b>Examples of requests and answers</b></summary>

`POST /api/returns` as Staff, status **201**

Request:

```json
{ "allocation_id": 1, "reason": "No longer needed", "return_date": "2026-12-31" }
```

Answer:

```json
{ "success": true, "message": "Return submitted for inspection.", "data": {"id": 1, "redirect": "/returns/1"} }
```

`GET /api/returns` as Inventory Officer, status **200**

```json
{
  "success": true, "message": "",
  "data": {
    "f": { "status": "", "branch_id": "", "mine": "", "from": "", "to": "", "q": "", "sort": "", "dir": "" },
    "branches": [ {"id": 1, "name": "Head Office"} ],
    "rows": [
      {
        "id": 1, "return_no": "RET-2026-00001", "allocation_id": 1, "requested_by": "5", "reason": "No longer needed", "return_date": "2026-12-31",
        "status": "pending", "inspected_by": null, "inspected_at": null, "condition_in": null, "resulting_status": null, "damage_description": null,
        "inspection_notes": null, "created_at": "2026-12-31 10:17:20", "updated_at": "2026-12-31 10:17:20", "allocation_no": "ALC-2026-00001",
        "user_id": 5, "branch_id": 2, "issued_at": "2026-12-31 10:17:19", "condition_out": "good", "asset_id": 3, "asset_code": "AAIB-COM-00003",
        "asset_name": "Laptop 3", "user_name": "Test Employee", "branch_name": "Test Branch", "inspector_name": null
      }
    ],
    "pager": { "page": 1, "pages": 1, "perPage": 15, "total": 1 },
    "total": 1
  }
}
```

`GET /api/returns/999` as Inventory Officer, status **404**

```json
{ "success": false, "message": "The record does not exist or you do not have access to it.", "data": null }
```

</details>

### GET /api/returns

List, page by page.

- **Sign-in:** needed. **Permission:** `requests.create` or `allocations.view`
- **Query:** `status`, `branch_id`, `mine`, `from`, `to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `branches[]` (id, name), `rows[]`, `pager`, `total`

### GET /api/returns/{id}

One record.

- **Sign-in:** needed. **Permission:** `requests.create` or `allocations.view`
- **Answer:** 200, `data`: `r` (id, return_no, allocation_id, requested_by, reason, return_date, status, inspected_by, inspected_at, condition_in, resulting_status, damage_description, inspection_notes, created_at, …)
- **Errors:** 404 no such record, or not yours to see

### POST /api/returns

Message on success: “Return submitted for inspection.”

- **Sign-in:** needed. **Permission:** `requests.create` or `allocations.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `allocation_id` | yes | Allocation: whole number above 0 |
| `reason` | – | text |
| `return_date` | – | `YYYY-MM-DD` |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 409 “This equipment is not allocated to you.”, “Consumable stock is not returned. Record leftovers as an adjustment.”, “The return date must lie between the day of issue and today.”, “A return of this equipment is already waiting for inspection.”, “This equipment has already been returned.”; 422 a field is wrong

### POST /api/returns/{id}/inspect

Message on success: “Return approved and asset status updated.”

- **Sign-in:** needed. **Permission:** `allocations.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `decision` | – | `approve`, `reject` or `further_inspection` |
| `condition_in` | – | condition found: `excellent`, `good`, `fair`, `damaged`, `unserviceable` |
| `resulting_status` | – | new status of the asset |
| `notes` | – | text |
| `damage_description` | – | text |
| `maintenance` | – | `1` = also open a maintenance job |

- **Answer:** 200, no `data`
- **Errors:** 409 “A damaged or unserviceable asset cannot be marked as available.”, “Describe what has to be inspected.”, “Describe the damage.”, “This return has already been inspected.”; 404 no such record, or not yours to see

## Transfers

| Method | Address | Permission |
|---|---|---|
| GET | `/api/transfers` | `transfers.view` |
| GET | `/api/transfers/form` | `transfers.manage` |
| GET | `/api/transfers/{id}` | `transfers.view` |
| POST | `/api/transfers` | `transfers.manage` |
| POST | `/api/transfers/{id}/review` | `transfers.manage` or `transfers.approve` or `transfers.branch` |
| POST | `/api/transfers/{id}/dispatch` | `transfers.manage` |
| POST | `/api/transfers/{id}/approve` | `transfers.approve` |
| POST | `/api/transfers/{id}/reject` | `transfers.approve` |
| POST | `/api/transfers/{id}/receive` | `transfers.manage` or `transfers.branch` |
| POST | `/api/transfers/{id}/cancel` | `transfers.manage` |

<details><summary><b>Examples of requests and answers</b></summary>

`POST /api/transfers` as Inventory Officer, status **201**

Request:

```json
{ "kind": "asset", "asset_id": 4, "to_branch_id": 1, "reason": "Needed in the branch" }
```

Answer:

```json
{ "success": true, "message": "Transfer requested.", "data": {"id": 1, "redirect": "/transfers/1"} }
```

`GET /api/transfers` as Inventory Officer, status **200**

```json
{
  "success": true, "message": "",
  "data": {
    "f": { "view": "", "status": "", "branch_id": "", "from": "", "to": "", "q": "", "sort": "", "dir": "" },
    "branches": [ {"id": 1, "name": "Head Office"} ],
    "rows": [
      {
        "id": 1, "transfer_no": "TRF-2026-00001", "asset_id": 4, "stock_item_id": null, "quantity": "1", "from_branch_id": 2, "to_branch_id": 1,
        "to_department_id": null, "reason": "Needed in the branch", "status": "requested", "requested_by": "3", "reviewed_by": null,
        "reviewed_at": null, "approved_by": null, "approved_at": null, "dispatched_by": null, "dispatched_at": null, "received_by": null,
        "received_at": null, "decision_note": null, "dispatch_note": null, "receipt_note": null, "created_at": "2026-12-31 10:17:20",
        "updated_at": "2026-12-31 10:17:20", "asset_code": "AAIB-COM-00004", "asset_name": "Laptop 4", "unit": null, "reviewer_name": null,
        "dispatcher_name": null, "from_name": "Test Branch", "to_name": "Head Office", "department_name": null,
        "requester_name": "Test Inventory Officer", "approver_name": null, "receiver_name": null
      }
    ],
    "pager": { "page": 1, "pages": 1, "perPage": 15, "total": 1 },
    "total": 1
  }
}
```

`GET /api/transfers` as Staff, status **403**

```json
{ "success": false, "message": "You do not have permission to do this.", "data": null, "code": "forbidden" }
```

</details>

### GET /api/transfers

List, page by page.

- **Sign-in:** needed. **Permission:** `transfers.view`
- **Query:** `view`, `status`, `branch_id`, `from`, `to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `branches[]` (id, name), `rows[]`, `pager`, `total`

### GET /api/transfers/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `transfers.manage`
- **Query:** `asset`, `item`
- **Answer:** 200, `data`: `assets[]`, `branches[]` (id, name), `departments[]` (id, name), `asset`, `items[]` (id, name), `item`

### GET /api/transfers/{id}

One record.

- **Sign-in:** needed. **Permission:** `transfers.view`
- **Answer:** 200, `data`: `t` (id, transfer_no, asset_id, stock_item_id, quantity, from_branch_id, to_branch_id, to_department_id, reason, status, requested_by, reviewed_by, reviewed_at, approved_by, …)
- **Errors:** 404 no such record, or not yours to see

### POST /api/transfers

Message on success: “Transfer requested.”

- **Sign-in:** needed. **Permission:** `transfers.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `kind` | – | `asset` or `stock` |
| `asset_id` | depends | Asset: id of an existing record of `assets` |
| `stock_item_id` | depends | Item: id of an existing record of `stock_items` |
| `quantity` | depends | Quantity: whole number above 0, below 1000000 |
| `from_branch_id` | depends | Sending branch: id of an existing record of `branches` |
| `to_branch_id` | yes | Receiving branch: id of an existing record of `branches` |
| `to_department_id` | no | Receiving department: id of an existing record of `departments` |
| `reason` | yes | Reason: at most 500 characters |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 409 “It is already in that branch.”, “Only 10 pcs of Item … in stock at the sending branch.”, “There already is an open transfer of this item to that branch.”; 422 a field is wrong

### POST /api/transfers/{id}/review

Message on success: “Review recorded. The transfer now waits for approval.”

- **Sign-in:** needed. **Permission:** `transfers.manage` or `transfers.approve` or `transfers.branch`
- **Answer:** 200, no `data`
- **Errors:** 409 “This step belongs to another branch.”; 404 no such record, or not yours to see

### POST /api/transfers/{id}/dispatch

Message on success: “Dispatch recorded. The receiving branch can now confirm the arrival.”

- **Sign-in:** needed. **Permission:** `transfers.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `note` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “This transfer is dispatched, so this step is not possible now.”, “Only 4 are left in stock at the sending branch.”; 404 no such record, or not yours to see

### POST /api/transfers/{id}/approve

Message on success: “Transfer approved. It can now be dispatched.”

- **Sign-in:** needed. **Permission:** `transfers.approve`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `note` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “This transfer is requested, so this step is not possible now.”; 404 no such record, or not yours to see

### POST /api/transfers/{id}/reject

Message on success: “Transfer rejected.”

- **Sign-in:** needed. **Permission:** `transfers.approve`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `note` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “Give a reason for the rejection.”; 404 no such record, or not yours to see

### POST /api/transfers/{id}/receive

Message on success: “Arrival confirmed. The receiving branch now holds it.”

- **Sign-in:** needed. **Permission:** `transfers.manage` or `transfers.branch`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `note` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “This transfer is approved, so this step is not possible now.”, “This step belongs to another branch.”, “This transfer is requested, so this step is not possible now.”, “This transfer is received, so this step is not possible now.”; 404 no such record, or not yours to see

### POST /api/transfers/{id}/cancel

Message on success: “Transfer cancelled.”

- **Sign-in:** needed. **Permission:** `transfers.manage`
- **Answer:** 200, no `data`
- **Errors:** 409 “This transfer is dispatched, so this step is not possible now.”; 404 no such record, or not yours to see

## Tickets

| Method | Address | Permission |
|---|---|---|
| GET | `/api/ticket-feedback` | `tickets.view` or `tickets.assign` |
| POST | `/api/ticket-feedback/{id}/withdraw` | `tickets.assign` |
| GET | `/api/ticket-history` | `tickets.view` or `tickets.assign` or `tickets.work` |
| GET | `/api/ticket-policies` | `tickets.policies` |
| POST | `/api/ticket-policies/steps` | `tickets.policies` |
| PUT | `/api/ticket-policies/targets` | `tickets.policies` |
| PUT | `/api/ticket-policies/rules` | `tickets.policies` |
| PUT | `/api/ticket-policies/workflow` | `tickets.policies` |
| GET | `/api/ticket-workload` | `tickets.view` or `tickets.assign` |
| GET | `/api/tickets` | `tickets.create` or `tickets.view` or `tickets.work` or `tickets.assign` or `tickets.inventory` |
| GET | `/api/tickets/{id}` | `tickets.create` or `tickets.view` or `tickets.work` or `tickets.assign` or `tickets.inventory` |
| GET | `/api/tickets/{id}/form` | `tickets.create` or `tickets.view` or `tickets.work` or `tickets.assign` or `tickets.inventory` |
| GET | `/api/tickets/form` | `tickets.create` |
| POST | `/api/tickets/{id}/status` | `tickets.create` or `tickets.view` or `tickets.work` or `tickets.assign` or `tickets.inventory` |
| POST | `/api/tickets/{id}/comments` | `tickets.create` or `tickets.view` or `tickets.work` or `tickets.assign` or `tickets.inventory` |
| POST | `/api/tickets/{id}/files` | `tickets.create` or `tickets.view` or `tickets.work` or `tickets.assign` or `tickets.inventory` |
| POST | `/api/tickets/{id}/feedback` | `tickets.create` or `tickets.view` or `tickets.work` or `tickets.assign` or `tickets.inventory` |
| POST | `/api/tickets` | `tickets.create` |
| POST | `/api/tickets/{id}/assign` | `tickets.assign` |
| POST | `/api/tickets/{id}/plan` | `tickets.assign` |
| POST | `/api/tickets/{id}/accept` | `tickets.work` |
| PUT | `/api/tickets/{id}` | `tickets.create` or `tickets.view` or `tickets.work` or `tickets.assign` or `tickets.inventory` |

<details><summary><b>Examples of requests and answers</b></summary>

`POST /api/tickets` as Staff, status **201**

Request:

```json
{ "subject": "Printer does not print", "description": "The printer in room 2 shows an error.", "category_id": 8, "priority": "medium" }
```

Answer:

```json
{ "success": true, "message": "Your ticket was submitted. You will be notified about the progress.", "data": {"id": 1, "redirect": "/tickets/1"} }
```

`GET /api/tickets` as Super Admin, status **200**

```json
{
  "success": true, "message": "",
  "data": {
    "f": {
      "status": "", "priority": "", "category_id": "", "branch_id": "", "department_id": "", "technician_id": "", "asset_id": "", "view": "",
      "from": "", "to": "", "due_from": "", "due_to": "", "q": "", "sort": "", "dir": ""
    },
    "oversee": true,
    "categories": [ {"id": 8, "name": "Building Maintenance"} ],
    "departments": [ {"id": 1, "name": "Administration"} ], "branches": [ {"id": 1, "name": "Head Office"} ],
    "technicians": [ {"id": 1, "name": "Test Super Admin (T-001)"} ],
    "rows": [
      {
        "id": 1, "ticket_no": "TKT-2026-00001", "requester_id": 5, "branch_id": 2, "department_id": 1, "asset_id": null, "category_id": 8,
        "subject": "Printer does not print", "description": "The printer in room 2 shows an error.", "priority": "medium", "status": "submitted",
        "waiting_for": null, "technician_id": null, "first_response_at": null, "response_due_at": null, "resolution_due_at": null, "due_at": null,
        "resolution": null, "resolved_at": null, "closed_at": null, "response_notified_for": null, "due_notified_for": null,
        "overdue_notified_for": null, "created_at": "2026-12-31 10:17:21", "updated_at": "2026-12-31 10:17:21",
        "category_name": "Building Maintenance", "requester_name": "Test Employee", "requester_no": "T-005", "requester_email": "staff@aaib.test",
        "requester_phone": null, "branch_name": "Test Branch", "department_name": "Administration", "technician_name": null, "asset_code": null,
        "asset_name": null, "asset_model": null, "asset_serial": null, "asset_status": null, "asset_condition": null, "warranty_expiry": null,
        "feedback_id": null, "rating": null, "scale": null, "feedback": null, "feedback_at": null
      }
    ],
    "pager": { "page": 1, "pages": 1, "perPage": 15, "total": 1 },
    "total": 1
  }
}
```

`POST /api/tickets/1/assign` as Super Admin, status **200**

Request:

```json
{ "technician_id": 6, "note": "Please look today" }
```

Answer:

```json
{ "success": true, "message": "Ticket assigned.", "data": null }
```

`POST /api/tickets/1/status` as Super Admin, status **409**

Request:

```json
{ "status": "closed" }
```

Answer:

```json
{ "success": false, "message": "You cannot change this ticket from Assigned to Closed.", "data": null }
```

</details>

### GET /api/ticket-feedback

List, page by page.

- **Sign-in:** needed. **Permission:** `tickets.view` or `tickets.assign`
- **Query:** `technician_id`, `branch_id`, `rating`, `state`, `from`, `to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `technicians[]` (id, name), `branches[]` (id, name), `rows[]` (id, ticket_id, user_id, technician_id, rating, scale, comment, created_at, withdrawn_at, withdrawn_by, withdraw_reason, active_ticket_id, ticket_no, subject, …), `pager`, `total`

### POST /api/ticket-feedback/{id}/withdraw

Message on success: “Feedback withdrawn. The requester can give it again.”

- **Sign-in:** needed. **Permission:** `tickets.assign`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `reason` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “Give a reason.”, “You cannot withdraw this feedback.”; 404 no such record, or not yours to see

### GET /api/ticket-history

List, page by page.

- **Sign-in:** needed. **Permission:** `tickets.view` or `tickets.assign` or `tickets.work`
- **Query:** `event`, `status`, `branch_id`, `from`, `to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `branches[]` (id, name), `rows[]` (id, ticket_id, user_id, event, from_status, to_status, note, created_at, full_name, ticket_no, subject), `pager`, `total`

### GET /api/ticket-policies

Data of the page.

- **Sign-in:** needed. **Permission:** `tickets.policies`
- **Query:** `view=workflow`
- **Answer:** 200, `data`: `view`, `policies` (low, medium, high, critical), `rules` (sla_calendar, sla_days, sla_start, sla_end, sla_holidays, ticket_reminder_hours, ticket_reopen_days, ticket_feedback_scale), `steps[]` (id, from_status, to_status, by_manager, by_technician, by_requester, note_required, is_active, updated_by, updated_at)

### POST /api/ticket-policies/steps

Message on success: “Step added.”

- **Sign-in:** needed. **Permission:** `tickets.policies`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `from_status` | – | ticket status |
| `to_status` | – | ticket status |
| `who` | – | who may take this step |

- **Answer:** 200, no `data`
- **Errors:** 409 “This step is not possible. A ticket is closed only after it was resolved, finished tickets can only be reopened, and “Assigned” is set by assigning a technician.”, “This step is already in the list. Switch it on there.”

### PUT /api/ticket-policies/targets

Message on success: “Targets saved. They apply to new tickets.”

- **Sign-in:** needed. **Permission:** `tickets.policies`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `description_low` | yes | Low: meaning: at most 255 characters |
| `response_low` | no | Low: response target: number |
| `resolution_low` | no | Low: resolution target: number |
| `description_medium` | yes | Medium: meaning: at most 255 characters |
| `response_medium` | no | Medium: response target: number |
| `resolution_medium` | no | Medium: resolution target: number |
| `description_high` | yes | High: meaning: at most 255 characters |
| `response_high` | no | High: response target: number |
| `resolution_high` | no | High: resolution target: number |
| `description_critical` | yes | Critical: meaning: at most 255 characters |
| `response_critical` | no | Critical: response target: number |
| `resolution_critical` | no | Critical: resolution target: number |

- **Answer:** 200, no `data`
- **Errors:** 409 “High: the response target cannot be longer than the resolution target.”, “High: the response target must be between 0.1 and 8760 hours, or empty.”; 422 a field is wrong

### PUT /api/ticket-policies/rules

Message on success: “Rules saved.”

- **Sign-in:** needed. **Permission:** `tickets.policies`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `sla_calendar` | yes | Time that counts: `always`, `working` |
| `sla_start` | no | Start of work: `HH:MM` |
| `sla_end` | no | End of work: `HH:MM` |
| `sla_holidays` | no | Holidays: at most 4000 characters |
| `ticket_reminder_hours` | yes | Reminder: whole number above 0, at most 720 |
| `ticket_reopen_days` | yes | Reopening period: whole number, at most 365 |
| `ticket_feedback_scale` | yes | Rating scale: `3`, `5`, `10` |
| `sla_days` | – | list of working days |

- **Answer:** 200, no `data`
- **Errors:** 409 “Enter the working hours. The end must be later than the start.”, “Choose at least one working day.”, ““31.12.2026” is not a date. Write holidays as 2026-12-25, one on each line.”; 422 a field is wrong

### PUT /api/ticket-policies/workflow

Message on success: “Workflow saved.”

- **Sign-in:** needed. **Permission:** `tickets.policies`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `step` | – | object: step id → settings |

- **Answer:** 200, no `data`
- **Errors:** 409 “Choose who may change a ticket from Submitted to Under Review, or switch the step off.”

### GET /api/ticket-workload

Data of the page.

- **Sign-in:** needed. **Permission:** `tickets.view` or `tickets.assign`
- **Answer:** 200, `data`: `rows[]` (id, employee_no, full_name, profile_image, job_position, branch_name, open, waiting, in_progress, pending, critical, overdue, resolved, jobs), `chart` (title, type, labels, series, empty, basis, note), `unassigned[]` (id, ticket_no, requester_id, branch_id, department_id, asset_id, category_id, subject, description, priority, status, waiting_for, technician_id, first_response_at, …)

### GET /api/tickets

List, page by page.

- **Sign-in:** needed. **Permission:** `tickets.create` or `tickets.view` or `tickets.work` or `tickets.assign` or `tickets.inventory`
- **Query:** `status`, `priority`, `category_id`, `branch_id`, `department_id`, `technician_id`, `asset_id`, `view`, `from`, `to`, `due_from`, `due_to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `oversee`, `categories[]` (id, name), `departments[]` (id, name), `branches[]` (id, name), `technicians[]` (id, name), `rows[]` (id, ticket_no, requester_id, branch_id, department_id, asset_id, category_id, subject, description, priority, status, waiting_for, technician_id, first_response_at, …), `pager`, `total`

### GET /api/tickets/{id}

One record.

- **Sign-in:** needed. **Permission:** `tickets.create` or `tickets.view` or `tickets.work` or `tickets.assign` or `tickets.inventory`
- **Answer:** 200, `data`: `t` (id, ticket_no, requester_id, branch_id, department_id, asset_id, category_id, subject, description, priority, status, waiting_for, technician_id, first_response_at, …), `internal`, `busy`, `allow` (comment, accept, edit, isAssignee, isManager, giveFeedback), `sla` (response, resolution), `next[]`, `comments[]` (id, ticket_id, parent_id, user_id, body, is_internal, created_at, full_name, role_name), `attachments[]` (id, ticket_id, comment_id, kind, original_name, mime_type, size_bytes, uploaded_by, created_at, full_name), `history[]` (id, ticket_id, user_id, event, from_status, to_status, note, created_at, full_name), `assignments[]` (id, ticket_id, technician_id, assigned_by, note, due_at, status, assigned_at, accepted_at, ended_at, technician_name, assigner_name), `canAssign`, `technicians[]` (id, employee_no, full_name, profile_image, job_position, branch_name, open, waiting, in_progress, pending, critical, overdue, resolved, jobs), `requests[]` (id, request_no, maintenance_type, requested_date, status, maintenance_id, readable), `maintenance[]` (id, maintenance_no, maintenance_type, scheduled_date, completed_at, result, status, technician_name, readable), `earlier[]` (id, ticket_no, requester_id, branch_id, department_id, asset_id, category_id, subject, description, priority, status, waiting_for, technician_id, first_response_at, …)
- **Errors:** 404 no such record, or not yours to see

### GET /api/tickets/{id}/form

The record and the choices for its form.

- **Sign-in:** needed. **Permission:** `tickets.create` or `tickets.view` or `tickets.work` or `tickets.assign` or `tickets.inventory`
- **Answer:** 200, `data`: `t` (id, ticket_no, requester_id, branch_id, department_id, asset_id, category_id, subject, description, priority, status, waiting_for, technician_id, first_response_at, …), `categories[]` (id, name), `assets[]` (id, name), `asset`, `policies` (low, medium, high, critical), `ownPriority`
- **Errors:** 404 no such record, or not yours to see

### GET /api/tickets/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `tickets.create`
- **Query:** `asset`
- **Answer:** 200, `data`: `t`, `categories[]` (id, name), `assets[]` (id, name), `asset`, `policies` (low, medium, high, critical), `ownPriority`

### POST /api/tickets/{id}/status

Message on success: “Ticket status updated.”

- **Sign-in:** needed. **Permission:** `tickets.create` or `tickets.view` or `tickets.work` or `tickets.assign` or `tickets.inventory`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `status` | – | new status |
| `note` | – | text |
| `waiting_for` | – | only for `pending`: `information`, `approval`, `spare_parts`, `other` |

- **Answer:** 200, no `data`
- **Errors:** 409 “You cannot change this ticket from Assigned to Closed.”, “Give a reason for this change.”, “Describe how the problem was solved.”, “You cannot change this ticket from Rejected to Reopened.”, “You cannot change this ticket from Submitted to Under Review.”, “You cannot change this ticket from Submitted to Resolved.”; 404 no such record, or not yours to see

### POST /api/tickets/{id}/comments

Message on success: “Comment added.”

- **Sign-in:** needed. **Permission:** `tickets.create` or `tickets.view` or `tickets.work` or `tickets.assign` or `tickets.inventory`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `body` | yes | Comment: at most 5000 characters |
| `is_internal` | – | `1` = only for people who may read internal notes |
| `parent_id` | – | id of the comment that is answered |
| `files` | – | files, see [Uploads](#uploads-and-downloads); field name `files[]` |

- **Answer:** 200, no `data`
- **Errors:** 409 “You cannot comment on this ticket.”, “The comment you answer does not exist.”; 422 a field is wrong; 404 no such record, or not yours to see

### POST /api/tickets/{id}/files

Message on success: “Files added.”

- **Sign-in:** needed. **Permission:** `tickets.create` or `tickets.view` or `tickets.work` or `tickets.assign` or `tickets.inventory`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `files` | – | files, see [Uploads](#uploads-and-downloads); field name `files[]` |

- **Answer:** 200, no `data`
- **Errors:** 404 no such record, or not yours to see

### POST /api/tickets/{id}/feedback

Message on success: “Thank you for your feedback.”

- **Sign-in:** needed. **Permission:** `tickets.create` or `tickets.view` or `tickets.work` or `tickets.assign` or `tickets.inventory`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `rating` | – | 1 to 5 |
| `feedback` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “Feedback can be given once, by the requester, after the ticket is resolved.”, “Choose a rating from 1 to 5.”; 404 no such record, or not yours to see

### POST /api/tickets

Message on success: “Your ticket was submitted. You will be notified about the progress.”

- **Sign-in:** needed. **Permission:** `tickets.create`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `subject` | yes | Subject: at least 5 characters, at most 200 characters |
| `description` | yes | Problem description: at most 5000 characters |
| `category_id` | yes | Category: id of an existing record of `ticket_categories` |
| `asset_id` | no | Related equipment: id of an existing record of `assets` |
| `priority` | yes | Priority: `low`, `medium`, `high`, `critical` |
| `files` | – | files, see [Uploads](#uploads-and-downloads); field name `files[]` |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 409 “Choose equipment of your own branch.”; 422 a field is wrong

### POST /api/tickets/{id}/assign

Message on success: “Ticket assigned.”

- **Sign-in:** needed. **Permission:** `tickets.assign`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `technician_id` | – | id of an active technician |
| `note` | – | text |
| `due_at` | – | `YYYY-MM-DDTHH:MM` |

- **Answer:** 200, no `data`
- **Errors:** 409 “Choose an active technician.”, “The due date must be in the future.”, “The ticket is already assigned to this technician.”; 404 no such record, or not yours to see

### POST /api/tickets/{id}/plan

Message on success: “Ticket plan updated.”

- **Sign-in:** needed. **Permission:** `tickets.assign`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `priority` | – | `low`, `medium`, `high`, `critical` |
| `due_at` | – | `YYYY-MM-DDTHH:MM` |
| `reason` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “Give a reason for this change.”, “Nothing was changed.”, “Choose a priority.”; 404 no such record, or not yours to see

### POST /api/tickets/{id}/accept

Message on success: “Assignment accepted.”

- **Sign-in:** needed. **Permission:** `tickets.work`
- **Answer:** 200, no `data`
- **Errors:** 409 “There is no new assignment for you to accept.”; 404 no such record, or not yours to see

### PUT /api/tickets/{id}

Message on success: “Ticket saved.”

- **Sign-in:** needed. **Permission:** `tickets.create` or `tickets.view` or `tickets.work` or `tickets.assign` or `tickets.inventory`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `subject` | yes | Subject: at least 5 characters, at most 200 characters |
| `description` | yes | Problem description: at most 5000 characters |
| `category_id` | yes | Category: id of an existing record of `ticket_categories` |
| `asset_id` | no | Related equipment: id of an existing record of `assets` |
| `priority` | yes | Priority: `low`, `medium`, `high`, `critical` |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 409 “This ticket can no longer be edited.”; 422 a field is wrong; 404 no such record, or not yours to see

## Maintenance

| Method | Address | Permission |
|---|---|---|
| GET | `/api/maintenance` | `maintenance.view` or `maintenance.manage` or `maintenance.work` |
| GET | `/api/maintenance/history` | `maintenance.view` or `maintenance.manage` or `maintenance.work` |
| GET | `/api/maintenance/calendar` | `maintenance.view` or `maintenance.manage` or `maintenance.work` |
| GET | `/api/maintenance/form` | `maintenance.manage` or `maintenance.work` |
| GET | `/api/maintenance/{id}` | `maintenance.view` or `maintenance.manage` or `maintenance.work` |
| GET | `/api/maintenance/assignments` | `maintenance.view` or `maintenance.manage` |
| GET | `/api/maintenance/settings` | `maintenance.settings` |
| GET | `/api/maintenance/requests` | `maintenance.request` or `maintenance.view` or `maintenance.manage` or `maintenance.approve` |
| GET | `/api/maintenance/requests/{id}` | `maintenance.request` or `maintenance.view` or `maintenance.manage` or `maintenance.approve` |
| GET | `/api/maintenance/requests/form` | `maintenance.request` |
| GET | `/api/maintenance/requests/{id}/form` | `maintenance.request` |
| GET | `/api/maintenance/schedules` | `maintenance.view` or `maintenance.manage` |
| GET | `/api/maintenance/schedules/{id}` | `maintenance.view` or `maintenance.manage` |
| GET | `/api/maintenance/schedules/form` | `maintenance.manage` |
| GET | `/api/maintenance/schedules/{id}/form` | `maintenance.manage` |
| GET | `/api/maintenance/work-orders` | `maintenance.view` or `maintenance.manage` or `maintenance.work` |
| GET | `/api/maintenance/work-orders/{id}` | `maintenance.view` or `maintenance.manage` or `maintenance.work` |
| GET | `/api/maintenance/work-orders/{id}/print` | `maintenance.view` or `maintenance.manage` or `maintenance.work` |
| GET | `/api/maintenance/inspections` | `maintenance.view` or `maintenance.manage` or `maintenance.work` |
| GET | `/api/maintenance/inspections/{id}` | `maintenance.view` or `maintenance.manage` or `maintenance.work` |
| GET | `/api/maintenance/checklists` | `maintenance.settings` |
| GET | `/api/maintenance/checklists/form` | `maintenance.settings` |
| GET | `/api/maintenance/checklists/{id}/form` | `maintenance.settings` |
| GET | `/api/maintenance/parts` | `maintenance.view` or `maintenance.manage` or `maintenance.work` |
| GET | `/api/maintenance/expenses` | `maintenance.costs` |
| GET | `/api/maintenance/expenses/{id}/form` | `maintenance.manage` or `maintenance.work` or `maintenance.approve` |
| POST | `/api/maintenance` | `maintenance.manage` or `maintenance.work` |
| POST | `/api/maintenance/{id}/status` | `maintenance.manage` or `maintenance.work` |
| POST | `/api/maintenance/{id}/notes` | `maintenance.manage` or `maintenance.work` |
| POST | `/api/maintenance/{id}/accept` | `maintenance.work` |
| POST | `/api/maintenance/{id}/report` | `maintenance.manage` or `maintenance.work` |
| POST | `/api/maintenance/{id}/complete` | `maintenance.approve` |
| POST | `/api/maintenance/{id}/return-report` | `maintenance.approve` |
| POST | `/api/maintenance/{id}/correct` | `maintenance.approve` |
| POST | `/api/maintenance/requests` | `maintenance.request` |
| POST | `/api/maintenance/requests/{id}/cancel` | `maintenance.request` |
| POST | `/api/maintenance/requests/{id}/comments` | `maintenance.request` or `maintenance.manage` or `maintenance.approve` |
| POST | `/api/maintenance/requests/{id}/start-review` | `maintenance.approve` |
| POST | `/api/maintenance/requests/{id}/approve` | `maintenance.approve` |
| POST | `/api/maintenance/requests/{id}/reject` | `maintenance.approve` |
| POST | `/api/maintenance/schedules` | `maintenance.manage` |
| POST | `/api/maintenance/schedules/generate` | `maintenance.manage` |
| POST | `/api/maintenance/schedules/{id}/status` | `maintenance.manage` |
| POST | `/api/maintenance/{id}/work-order` | `maintenance.manage` |
| POST | `/api/maintenance/work-orders/{id}/approve` | `maintenance.approve` |
| POST | `/api/maintenance/{id}/inspections` | `maintenance.manage` or `maintenance.work` |
| POST | `/api/maintenance/inspections/{id}/follow-up` | `maintenance.manage` or `maintenance.work` |
| POST | `/api/maintenance/checklists` | `maintenance.settings` |
| POST | `/api/maintenance/{id}/parts` | `maintenance.manage` or `maintenance.work` or `maintenance.parts` |
| POST | `/api/maintenance/parts/{id}/return` | `maintenance.manage` or `maintenance.work` or `maintenance.parts` |
| POST | `/api/maintenance/{id}/expenses` | `maintenance.manage` or `maintenance.work` or `maintenance.approve` |
| POST | `/api/maintenance/expenses/{id}/void` | `maintenance.manage` or `maintenance.work` or `maintenance.approve` |
| PATCH | `/api/maintenance/checklists/{id}/status` | `maintenance.settings` |
| PUT | `/api/maintenance/{id}` | `maintenance.manage` |
| PUT | `/api/maintenance/settings` | `maintenance.settings` |
| PUT | `/api/maintenance/requests/{id}` | `maintenance.request` |
| PUT | `/api/maintenance/schedules/{id}` | `maintenance.manage` |
| PUT | `/api/maintenance/work-orders/{id}` | `maintenance.manage` |
| PUT | `/api/maintenance/inspections/{id}` | `maintenance.manage` or `maintenance.work` |
| PUT | `/api/maintenance/checklists/{id}` | `maintenance.settings` |
| PUT | `/api/maintenance/expenses/{id}` | `maintenance.manage` or `maintenance.work` or `maintenance.approve` |

<details><summary><b>Examples of requests and answers</b></summary>

`POST /api/maintenance` as Super Admin, status **201**

Request:

```json
{
  "asset_id": 1, "maintenance_type": "corrective", "priority": "medium", "problem_description": "Does not start", "technician_id": 6,
  "scheduled_date": "2026-12-31"
}
```

Answer:

```json
{ "success": true, "message": "Maintenance created.", "data": {"id": 1, "redirect": "/maintenance/1"} }
```

`GET /api/maintenance` as Super Admin, status **200**

```json
{
  "success": true, "message": "",
  "data": {
    "f": {
      "view": "", "status": "", "type": "", "priority": "", "branch_id": "", "department_id": "", "category_id": "", "technician_id": "",
      "asset_id": "", "overdue": "", "from": "", "to": "", "q": "", "sort": "", "dir": ""
    },
    "technicians": [ {"id": 1, "name": "Test Super Admin (T-001)"} ],
    "branches": [ {"id": 1, "name": "Head Office"} ], "departments": [ {"id": 1, "name": "Administration"} ],
    "categories": [ {"id": 1, "name": "Computer Equipment"} ],
    "rows": [
      {
        "id": 1, "maintenance_no": "MNT-2026-00001", "asset_id": 1, "branch_id": 1, "ticket_id": null, "request_id": null, "schedule_id": null,
        "occurrence_date": null, "maintenance_type": "corrective", "priority": "medium", "problem_description": "Does not start", "technician_id": 6,
        "scheduled_date": "2026-12-31", "start_time": null, "end_time": null, "expected_completion": null, "started_at": null, "completed_at": null,
        "condition_before": null, "diagnosis": null, "work_performed": null, "labour_details": null, "inspection_details": null,
        "recommendations": null, "result": null, "condition_after": null, "next_service_date": null, "submitted_by": null, "submitted_at": null,
        "verified_by": null, "verified_at": null, "verification_note": null, "status": "scheduled", "reminded_at": null, "overdue_notified_at": null,
        "requested_by": "1", "created_at": "2026-12-31 10:17:21", "updated_at": "2026-12-31 10:17:21", "asset_code": "AAIB-COM-00001",
        "asset_name": "Laptop", "asset_status": "available", "asset_condition": "good", "category_name": "Computer Equipment",
        "branch_name": "Head Office", "department_name": null, "technician_name": "Test Technician", "requester_name": "Test Super Admin",
        "ticket_no": null, "schedule_title": null, "request_no": null, "request_by": null, "work_order_no": null, "work_order_id": null,
        "work_order_status": null, "submitter_name": null, "verifier_name": null, "total_cost": "0.00", "is_late": false
      }
    ],
    "pager": { "page": 1, "pages": 1, "perPage": 15, "total": 1 },
    "total": 1
  }
}
```

`POST /api/maintenance/1/status` as Technician, status **200**

Request:

```json
{ "status": "in_progress" }
```

Answer:

```json
{ "success": true, "message": "Maintenance status updated.", "data": null }
```

</details>

### GET /api/maintenance

List, page by page.

- **Sign-in:** needed. **Permission:** `maintenance.view` or `maintenance.manage` or `maintenance.work`
- **Query:** `view`, `status`, `type`, `priority`, `branch_id`, `department_id`, `category_id`, `technician_id`, `asset_id`, `overdue`, `from`, `to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `technicians[]` (id, name), `branches[]` (id, name), `departments[]` (id, name), `categories[]` (id, name), `rows[]` (id, maintenance_no, asset_id, branch_id, ticket_id, request_id, schedule_id, occurrence_date, maintenance_type, priority, problem_description, technician_id, scheduled_date, start_time, …), `pager`, `total`

### GET /api/maintenance/history

List, page by page.

- **Sign-in:** needed. **Permission:** `maintenance.view` or `maintenance.manage` or `maintenance.work`
- **Query:** `type`, `branch_id`, `category_id`, `technician_id`, `asset_id`, `from`, `to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `asset` (id, asset_code, name, category_id, description, serial_number, model, manufacturer, purchase_date, purchase_cost, invoice_no, supplier_id, warranty_start, warranty_expiry, …), `technicians[]` (id, name), `branches[]` (id, name), `departments[]` (id, name), `categories[]` (id, name), `rows[]` (id, maintenance_no, asset_id, branch_id, ticket_id, request_id, schedule_id, occurrence_date, maintenance_type, priority, problem_description, technician_id, scheduled_date, start_time, …), `pager`, `total`

### GET /api/maintenance/calendar

Data of the page.

- **Sign-in:** needed. **Permission:** `maintenance.view` or `maintenance.manage` or `maintenance.work`
- **Query:** `month`, `type`, `branch_id`, `technician_id`, `asset_id`, `q`, `sort`, `dir`
- **Answer:** 200, `data`: `f` (filters used), `first`, `days` (2027-04-03), `months` (2025-12, 2026-01, 2026-02, 2026-03, 2026-04, 2026-05, 2026-06, 2026-07, 2026-08, 2026-09, 2026-10, 2026-11, 2026-12, 2027-01, …), `assets[]` (id, name), `branches[]` (id, name), `technicians[]` (id, name)

### GET /api/maintenance/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `maintenance.manage` or `maintenance.work`
- **Query:** `ticket`, `asset`, `date`
- **Answer:** 200, `data`: `ticket` (id, ticket_no, requester_id, branch_id, department_id, asset_id, category_id, subject, description, priority, status, waiting_for, technician_id, first_response_at, …), `assets[]` (id, name), `asset`, `date`, `technicians[]` (id, name), `templates[]` (id, name)

### GET /api/maintenance/{id}

One record.

- **Sign-in:** needed. **Permission:** `maintenance.view` or `maintenance.manage` or `maintenance.work`
- **Answer:** 200, `data`: `m` (is_late, id, maintenance_no, asset_id, branch_id, ticket_id, request_id, schedule_id, occurrence_date, maintenance_type, priority, problem_description, technician_id, scheduled_date, …), `costs`, `next[]`, `parts[]` (id, maintenance_id, stock_item_id, stock_transaction_id, part_name, description, quantity, unit_cost, used_on, request_key, recorded_by, created_at, voided_at, voided_by, …), `expenses[]` (id, maintenance_id, category, description, quantity, unit_cost, total, expense_date, status, void_reason, recorded_by, created_at, updated_at, maintenance_no, …), `allow` (work, accept, plan, review, correct, expense, order, request, ticket), `inspections[]` (id, inspection_no, maintenance_id, template_id, title, instructions, outcome, notes, inspector_id, completed_at, follow_up_ticket_id, created_by, created_at, updated_at, …), `assignments[]` (id, maintenance_id, technician_id, assigned_by, instructions, expected_completion, status, assigned_at, accepted_at, ended_at, open_maintenance_id, technician_name, assigner_name), `history[]` (id, maintenance_id, request_id, schedule_id, user_id, event, from_status, to_status, note, details, created_at, full_name), `files[]`, `order` (id, work_order_no, maintenance_id, instructions, required_parts, status, approved_by, approved_at, created_by, created_at, updated_at), `workload[]` (id, employee_no, full_name, phone, email, job_position, branch_name, department_name, open, waiting, in_progress, paused, reports, overdue, …), `canUseParts`, `stock[]` (id, name), `templates[]` (id, name)
- **Errors:** 404 no such record, or not yours to see

### GET /api/maintenance/assignments

Data of the page.

- **Sign-in:** needed. **Permission:** `maintenance.view` or `maintenance.manage`
- **Query:** `branch_id`, `availability`, `q`, `sort`, `dir`
- **Answer:** 200, `data`: `f` (filters used), `rows[]` (id, employee_no, full_name, phone, email, job_position, branch_name, department_name, open, waiting, in_progress, paused, reports, overdue, …), `branches[]` (id, name), `unassigned[]` (id, maintenance_no, asset_id, branch_id, ticket_id, request_id, schedule_id, occurrence_date, maintenance_type, priority, problem_description, technician_id, scheduled_date, start_time, …)

### GET /api/maintenance/settings

Data of the page.

- **Sign-in:** needed. **Permission:** `maintenance.settings`
- **Answer:** 200, `data`: `s` (currency, maintenance_reminder_days, maintenance_job_limit, maintenance_follow_up, maintenance_follow_up_category), `categories[]` (id, name)

### GET /api/maintenance/requests

List, page by page.

- **Sign-in:** needed. **Permission:** `maintenance.request` or `maintenance.view` or `maintenance.manage` or `maintenance.approve`
- **Query:** `view`, `status`, `type`, `priority`, `branch_id`, `from`, `to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `oversee`, `branches[]` (id, name), `rows[]` (id, request_no, asset_id, branch_id, department_id, ticket_id, inspection_id, requester_id, maintenance_type, priority, problem_description, requested_date, status, reviewed_by, …), `pager`, `total`

### GET /api/maintenance/requests/{id}

One record.

- **Sign-in:** needed. **Permission:** `maintenance.request` or `maintenance.view` or `maintenance.manage` or `maintenance.approve`
- **Answer:** 200, `data`: `r` (id, request_no, asset_id, branch_id, department_id, ticket_id, inspection_id, requester_id, maintenance_type, priority, problem_description, requested_date, status, reviewed_by, …), `allow` (edit, cancel, comment, review), `history[]` (id, maintenance_id, request_id, schedule_id, user_id, event, from_status, to_status, note, details, created_at, full_name), `files[]`
- **Errors:** 404 no such record, or not yours to see

### GET /api/maintenance/requests/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `maintenance.request`
- **Query:** `ticket`, `asset`
- **Answer:** 200, `data`: `r`, `ticket`, `assets[]` (id, name), `asset`

### GET /api/maintenance/requests/{id}/form

The record and the choices for its form.

- **Sign-in:** needed. **Permission:** `maintenance.request`
- **Answer:** 200, `data`: `r` (id, request_no, asset_id, branch_id, department_id, ticket_id, inspection_id, requester_id, maintenance_type, priority, problem_description, requested_date, status, reviewed_by, …), `ticket`, `assets[]`, `asset`
- **Errors:** 404 no such record, or not yours to see

### GET /api/maintenance/schedules

List, page by page.

- **Sign-in:** needed. **Permission:** `maintenance.view` or `maintenance.manage`
- **Query:** `status`, `type`, `branch_id`, `technician_id`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `branches[]` (id, name), `technicians[]` (id, name), `rows[]` (id, schedule_no, asset_id, title, description, maintenance_type, priority, recurrence, interval_days, start_date, end_date, next_due_date, start_time, end_time, …), `pager`, `total`

### GET /api/maintenance/schedules/{id}

One record.

- **Sign-in:** needed. **Permission:** `maintenance.view` or `maintenance.manage`
- **Answer:** 200, `data`: `s` (id, schedule_no, asset_id, title, description, maintenance_type, priority, recurrence, interval_days, start_date, end_date, next_due_date, start_time, end_time, …), `dates[]`, `history[]` (id, maintenance_id, request_id, schedule_id, user_id, event, from_status, to_status, note, details, created_at, full_name), `jobs[]` (id, maintenance_no, asset_id, branch_id, ticket_id, request_id, schedule_id, occurrence_date, maintenance_type, priority, problem_description, technician_id, scheduled_date, start_time, …)
- **Errors:** 404 no such record, or not yours to see

### GET /api/maintenance/schedules/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `maintenance.manage`
- **Query:** `asset`
- **Answer:** 200, `data`: `s`, `assets[]` (id, name), `technicians[]` (id, name), `templates[]` (id, name), `asset`

### GET /api/maintenance/schedules/{id}/form

The record and the choices for its form.

- **Sign-in:** needed. **Permission:** `maintenance.manage`
- **Answer:** 200, `data`: `s` (id, schedule_no, asset_id, title, description, maintenance_type, priority, recurrence, interval_days, start_date, end_date, next_due_date, start_time, end_time, …), `assets[]` (id, name), `technicians[]` (id, name), `templates[]` (id, name), `asset`
- **Errors:** 404 no such record, or not yours to see

### GET /api/maintenance/work-orders

List, page by page.

- **Sign-in:** needed. **Permission:** `maintenance.view` or `maintenance.manage` or `maintenance.work`
- **Query:** `status`, `type`, `branch_id`, `technician_id`, `from`, `to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `branches[]` (id, name), `technicians[]` (id, name), `rows[]` (id, work_order_no, maintenance_id, instructions, required_parts, status, approved_by, approved_at, created_by, created_at, updated_at, maintenance_no, maintenance_type, priority, …), `pager`, `total`

### GET /api/maintenance/work-orders/{id}

One record.

- **Sign-in:** needed. **Permission:** `maintenance.view` or `maintenance.manage` or `maintenance.work`
- **Answer:** 200, `data`: `o` (id, work_order_no, maintenance_id, instructions, required_parts, status, approved_by, approved_at, created_by, created_at, updated_at, maintenance_no, maintenance_type, priority, …), `m` (id, maintenance_no, asset_id, branch_id, ticket_id, request_id, schedule_id, occurrence_date, maintenance_type, priority, problem_description, technician_id, scheduled_date, start_time, …), `allow` (edit, approve), `files[]`, `history[]` (id, maintenance_id, request_id, schedule_id, user_id, event, from_status, to_status, note, details, created_at, full_name)
- **Errors:** 404 no such record, or not yours to see

### GET /api/maintenance/work-orders/{id}/print

Data of the page.

- **Sign-in:** needed. **Permission:** `maintenance.view` or `maintenance.manage` or `maintenance.work`
- **Answer:** 200, `data`: `o` (id, work_order_no, maintenance_id, instructions, required_parts, status, approved_by, approved_at, created_by, created_at, updated_at, maintenance_no, maintenance_type, priority, …), `m` (id, maintenance_no, asset_id, branch_id, ticket_id, request_id, schedule_id, occurrence_date, maintenance_type, priority, problem_description, technician_id, scheduled_date, start_time, …)
- **Errors:** 404 no such record, or not yours to see

### GET /api/maintenance/inspections

List, page by page.

- **Sign-in:** needed. **Permission:** `maintenance.view` or `maintenance.manage` or `maintenance.work`
- **Query:** `outcome`, `branch_id`, `from`, `to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `branches[]` (id, name), `rows[]` (id, inspection_no, maintenance_id, template_id, title, instructions, outcome, notes, inspector_id, completed_at, follow_up_ticket_id, created_by, created_at, updated_at, …), `pager`, `total`

### GET /api/maintenance/inspections/{id}

One record.

- **Sign-in:** needed. **Permission:** `maintenance.view` or `maintenance.manage` or `maintenance.work`
- **Answer:** 200, `data`: `i` (id, inspection_no, maintenance_id, template_id, title, instructions, outcome, notes, inspector_id, completed_at, follow_up_ticket_id, created_by, created_at, updated_at, …), `m` (id, maintenance_no, asset_id, branch_id, ticket_id, request_id, schedule_id, occurrence_date, maintenance_type, priority, problem_description, technician_id, scheduled_date, start_time, …), `lines[]` (id, inspection_id, position, question, instructions, outcome, note, recorded_by, recorded_at, full_name), `edit`, `follow`, `categories[]` (id, name)
- **Errors:** 404 no such record, or not yours to see

### GET /api/maintenance/checklists

List, page by page.

- **Sign-in:** needed. **Permission:** `maintenance.settings`
- **Query:** `category_id`, `active`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `categories[]` (id, name), `rows[]` (id, name, category_id, instructions, is_example, is_active, created_by, created_at, updated_at, category_name, questions, used), `pager`, `total`

### GET /api/maintenance/checklists/form

Choices for an empty form.

- **Sign-in:** needed. **Permission:** `maintenance.settings`
- **Answer:** 200, `data`: `t`, `items[]`, `categories[]` (id, name)

### GET /api/maintenance/checklists/{id}/form

The record and the choices for its form.

- **Sign-in:** needed. **Permission:** `maintenance.settings`
- **Answer:** 200, `data`: `t` (id, name, category_id, instructions, is_example, is_active, created_by, created_at, updated_at), `items[]` (id, template_id, position, question, instructions), `categories[]` (id, name)
- **Errors:** 404 no such record, or not yours to see

### GET /api/maintenance/parts

List, page by page.

- **Sign-in:** needed. **Permission:** `maintenance.view` or `maintenance.manage` or `maintenance.work`
- **Query:** `state`, `branch_id`, `from`, `to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `branches[]` (id, name), `rows[]` (id, maintenance_id, stock_item_id, stock_transaction_id, part_name, description, quantity, unit_cost, used_on, request_key, recorded_by, created_at, voided_at, voided_by, …), `pager`, `total`

### GET /api/maintenance/expenses

List, page by page.

- **Sign-in:** needed. **Permission:** `maintenance.costs`
- **Query:** `category`, `status`, `branch_id`, `from`, `to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `totals` (spare_parts, labour), `branches[]` (id, name), `rows[]` (id, maintenance_id, category, description, quantity, unit_cost, total, expense_date, status, void_reason, recorded_by, created_at, updated_at, maintenance_no, …), `pager`, `total`

### GET /api/maintenance/expenses/{id}/form

The record and the choices for its form.

- **Sign-in:** needed. **Permission:** `maintenance.manage` or `maintenance.work` or `maintenance.approve`
- **Answer:** 200, `data`: `e` (id, maintenance_id, category, description, quantity, unit_cost, total, expense_date, status, void_reason, recorded_by, created_at, updated_at), `m` (id, maintenance_no, asset_id, branch_id, ticket_id, request_id, schedule_id, occurrence_date, maintenance_type, priority, problem_description, technician_id, scheduled_date, start_time, …)
- **Errors:** 404 no such record, or not yours to see

### POST /api/maintenance

Message on success: “Maintenance created.”

- **Sign-in:** needed. **Permission:** `maintenance.manage` or `maintenance.work`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `asset_id` | yes | Asset: id of an existing record of `assets` |
| `ticket_id` | no | Ticket: id of an existing record of `tickets` |
| `maintenance_type` | yes | Type: `preventive`, `corrective`, `emergency`, `inspection` |
| `priority` | yes | Priority: `low`, `medium`, `high`, `critical` |
| `problem_description` | yes | Description: at most 5000 characters |
| `technician_id` | no | Technician: id of an existing record of `users` |
| `scheduled_date` | no | Scheduled date: `YYYY-MM-DD` |
| `start_time` | no | Start time: `HH:MM` |
| `end_time` | no | End time: `HH:MM` |
| `expected_completion` | no | Expected completion: `YYYY-MM-DD` |
| `template_id` | no | Checklist: id of an existing record of `maintenance_checklist_templates` |
| `instructions` | no | Instructions: at most 1000 characters |
| `checklist` | – | `1` = add the checklist of the asset category, or its template id |
| `distinct` | – | `1` = another open problem of the same asset exists; this one is different |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 409 “MNT-2026-00002 is already open for this asset with the same type. Tick “This is a different problem” if both are needed.”, “This asset is disposed and cannot be maintained.”, “MNT-2026-00001 is already open for this ticket.”; 422 a field is wrong

### POST /api/maintenance/{id}/status

Message on success: “Maintenance status updated.”

- **Sign-in:** needed. **Permission:** `maintenance.manage` or `maintenance.work`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `status` | – | new status |
| `note` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “The work order must be approved before the work starts.”, “Assign a technician before the work starts.”, “Give a reason for this change.”; 404 no such record, or not yours to see

### POST /api/maintenance/{id}/notes

Message on success: “Progress recorded.”

- **Sign-in:** needed. **Permission:** `maintenance.manage` or `maintenance.work`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `note` | – | text |
| `files` | – | files, see [Uploads](#uploads-and-downloads); field name `files[]` |

- **Answer:** 200, no `data`
- **Errors:** 409 “This maintenance is not open for you to work on.”; 404 no such record, or not yours to see

### POST /api/maintenance/{id}/accept

Message on success: “Assignment accepted.”

- **Sign-in:** needed. **Permission:** `maintenance.work`
- **Answer:** 200, no `data`
- **Errors:** 409 “There is nothing to accept.”; 404 no such record, or not yours to see

### POST /api/maintenance/{id}/report

Message on success: “Report sent. The job is completed when it has been verified.”

- **Sign-in:** needed. **Permission:** `maintenance.manage` or `maintenance.work`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `diagnosis` | no | Diagnosis: at most 5000 characters |
| `work_performed` | yes | Work performed: at most 5000 characters |
| `labour_details` | no | Labour details: at most 1000 characters |
| `inspection_details` | no | Inspection results and notes: at most 5000 characters |
| `recommendations` | no | Recommendations: at most 5000 characters |
| `result` | yes | Result: `repaired`, `serviced`, `no_fault_found`, `not_repairable` |
| `condition_after` | yes | Condition after the work: `excellent`, `good`, `fair`, `damaged`, `unserviceable` |
| `next_service_date` | no | Next maintenance date: `YYYY-MM-DD` |
| `files` | – | files, see [Uploads](#uploads-and-downloads); field name `files[]` |

- **Answer:** 200, no `data`
- **Errors:** 409 “Finish the checklist first: 1 inspection(s) are still open.”, “An asset that cannot be repaired is damaged or unserviceable.”, “The next maintenance date must be in the future.”; 422 a field is wrong; 404 no such record, or not yours to see

### POST /api/maintenance/{id}/complete

Message on success: “Report approved. The job is completed and the asset is updated.”

- **Sign-in:** needed. **Permission:** `maintenance.approve`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `note` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “There is no report for you to verify.”, “Somebody else has to verify a report that you sent.”; 404 no such record, or not yours to see

### POST /api/maintenance/{id}/return-report

Message on success: “Report returned to the technician.”

- **Sign-in:** needed. **Permission:** `maintenance.approve`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `note` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “Say what has to be corrected.”; 404 no such record, or not yours to see

### POST /api/maintenance/{id}/correct

Message on success: “Report corrected. The earlier version stays in the history.”

- **Sign-in:** needed. **Permission:** `maintenance.approve`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `diagnosis` | no | Diagnosis: at most 5000 characters |
| `work_performed` | yes | Work performed: at most 5000 characters |
| `labour_details` | no | Labour details: at most 1000 characters |
| `inspection_details` | no | Inspection results and notes: at most 5000 characters |
| `recommendations` | no | Recommendations: at most 5000 characters |
| `reason` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “Give a reason for the correction.”; 422 a field is wrong; 404 no such record, or not yours to see

### POST /api/maintenance/requests

Message on success: “Request submitted. You will be notified about the decision.”

- **Sign-in:** needed. **Permission:** `maintenance.request`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `asset_id` | yes | Equipment: id of an existing record of `assets` |
| `ticket_id` | no | Ticket: id of an existing record of `tickets` |
| `maintenance_type` | yes | Type: `preventive`, `corrective`, `emergency`, `inspection` |
| `priority` | yes | Priority: `low`, `medium`, `high`, `critical` |
| `problem_description` | yes | Problem: at least 5 characters, at most 5000 characters |
| `requested_date` | no | Requested date: `YYYY-MM-DD` |
| `distinct` | – | `1` = another open problem of the same asset exists; this one is different |
| `files` | – | files, see [Uploads](#uploads-and-downloads); field name `files[]` |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 409 “The requested date cannot be in the past.”, “Choose equipment of your own branch.”, “The same problem was already reported in MRQ-2026-00001.”, “MRQ-2026-00001 is already open for this equipment. Tick “This is a different problem” if you mean something else.”, “MNT-2026-00001 is already open for this ticket.”; 422 a field is wrong

### POST /api/maintenance/requests/{id}/cancel

Message on success: “Request cancelled.”

- **Sign-in:** needed. **Permission:** `maintenance.request`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `note` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “This request can no longer be cancelled.”; 404 no such record, or not yours to see

### POST /api/maintenance/requests/{id}/comments

Message on success: “Comment added.”

- **Sign-in:** needed. **Permission:** `maintenance.request` or `maintenance.manage` or `maintenance.approve`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `comment` | – | text |
| `files` | – | files, see [Uploads](#uploads-and-downloads); field name `files[]` |

- **Answer:** 200, no `data`
- **Errors:** 404 no such record, or not yours to see

### POST /api/maintenance/requests/{id}/start-review

Message on success: “Review started.”

- **Sign-in:** needed. **Permission:** `maintenance.approve`
- **Answer:** 200, no `data`
- **Errors:** 404 no such record, or not yours to see

### POST /api/maintenance/requests/{id}/approve

Message on success: “Request approved. Plan the date and the technician next.”

- **Sign-in:** needed. **Permission:** `maintenance.approve`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `note` | – | text |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 409 “You cannot decide about this request.”; 404 no such record, or not yours to see

### POST /api/maintenance/requests/{id}/reject

Message on success: “Request rejected.”

- **Sign-in:** needed. **Permission:** `maintenance.approve`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `note` | – | text |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 409 “Give a reason for the rejection.”; 404 no such record, or not yours to see

### POST /api/maintenance/schedules

Message on success: “Schedule saved.”

- **Sign-in:** needed. **Permission:** `maintenance.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `asset_id` | yes | Asset: id of an existing record of `assets` |
| `title` | yes | Title: at most 150 characters |
| `description` | no | Description: at most 5000 characters |
| `maintenance_type` | yes | Type: `preventive`, `inspection` |
| `priority` | yes | Priority: `low`, `medium`, `high`, `critical` |
| `recurrence` | yes | Repeats: `once`, `daily`, `weekly`, `monthly`, `quarterly`, `half_yearly`, `yearly`, `custom` |
| `interval_days` | no | Number of days: whole number above 0, at most 3650 |
| `start_date` | yes | First date: `YYYY-MM-DD` |
| `end_date` | no | Last date: `YYYY-MM-DD` |
| `start_time` | no | Start time: `HH:MM` |
| `end_time` | no | End time: `HH:MM` |
| `technician_id` | no | Technician: id of an existing record of `users` |
| `template_id` | no | Checklist: id of an existing record of `maintenance_checklist_templates` |
| `instructions` | no | Instructions: at most 1000 characters |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 409 “Enter after how many days the work is repeated.”, “The end date cannot be before the start date.”, “This schedule has no date in the future.”, “MSC-2026-00001 has the same title for this asset. Change that schedule instead.”; 422 a field is wrong

### POST /api/maintenance/schedules/generate

Message on success: “Schedules checked. Nothing is due within the reminder period.”

- **Sign-in:** needed. **Permission:** `maintenance.manage`
- **Answer:** 200, no `data`

### POST /api/maintenance/schedules/{id}/status

Message on success: “Schedule paused.”

- **Sign-in:** needed. **Permission:** `maintenance.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `status` | – | new status |
| `note` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “Give a reason for the cancellation.”, “This schedule cannot be changed that way.”; 404 no such record, or not yours to see

### POST /api/maintenance/{id}/work-order

Message on success: “Work order written. It must be approved before the work starts.”

- **Sign-in:** needed. **Permission:** `maintenance.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `instructions` | yes | Instructions: at most 5000 characters |
| `required_parts` | no | Required parts: at most 2000 characters |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 409 “This maintenance already has a work order.”; 422 a field is wrong; 404 no such record, or not yours to see

### POST /api/maintenance/work-orders/{id}/approve

Message on success: “Work order approved.”

- **Sign-in:** needed. **Permission:** `maintenance.approve`
- **Answer:** 200, no `data`
- **Errors:** 404 no such record, or not yours to see

### POST /api/maintenance/{id}/inspections

Message on success: “Checklist added.”

- **Sign-in:** needed. **Permission:** `maintenance.manage` or `maintenance.work`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `template_id` | – | id of a checklist |
| `checklist` | – | text, one question in each line (instead of a template) |

- **Answer:** 200, no `data`
- **Errors:** 409 “This checklist is no longer in use.”; 404 no such record, or not yours to see

### POST /api/maintenance/inspections/{id}/follow-up

Message on success: “Maintenance request created.”

- **Sign-in:** needed. **Permission:** `maintenance.manage` or `maintenance.work`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `kind` | – | `request` or `ticket` |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 409 “This inspection needs no follow-up, or it already has one.”; 404 no such record, or not yours to see

### POST /api/maintenance/checklists

Message on success: “Checklist saved.”

- **Sign-in:** needed. **Permission:** `maintenance.settings`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `name` | yes | Name: at most 150 characters |
| `category_id` | no | Asset category: id of an existing record of `categories` |
| `instructions` | no | Instructions: at most 1000 characters |
| `questions` | – | text, one question in each line |

- **Answer:** 201, `data`: `id`, `redirect`
- **Errors:** 409 “Enter at least one question.”, “There is already a checklist with this name.”; 422 a field is wrong

### POST /api/maintenance/{id}/parts

Message on success: “Part recorded and taken from stock.”

- **Sign-in:** needed. **Permission:** `maintenance.manage` or `maintenance.work` or `maintenance.parts`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `stock_item_id` | yes | Part: id of an existing record of `stock_items` |
| `quantity` | yes | Quantity: whole number above 0, below 100000 |
| `unit_cost` | no | Unit cost: number, at least 0, below 1000000000 |
| `used_on` | yes | Used on: `YYYY-MM-DD` |
| `description` | no | Purpose: at most 255 characters |
| `request_key` | yes | Form: letters and digits, exactly 32 characters |

- **Answer:** 200, no `data`
- **Errors:** 409 “Only 7 pcs of Item … in stock at this branch; 8 cannot be taken out.”, “Only 8 pcs of Item … in stock at this branch; 9 cannot be taken out.”, “The usage date must lie between the start of the work and today.”, “Parts can be recorded while the work is in progress.”; 422 a field is wrong; 404 no such record, or not yours to see

### POST /api/maintenance/parts/{id}/return

Message on success: “Part returned to stock.”

- **Sign-in:** needed. **Permission:** `maintenance.manage` or `maintenance.work` or `maintenance.parts`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `reason` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “Say why the part goes back.”, “This part can no longer be returned.”; 404 no such record, or not yours to see

### POST /api/maintenance/{id}/expenses

Message on success: “Expense recorded.”

- **Sign-in:** needed. **Permission:** `maintenance.manage` or `maintenance.work` or `maintenance.approve`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `category` | yes | Category: `spare_parts`, `labour`, `external_service`, `transport`, `other` |
| `description` | yes | Description: at most 255 characters |
| `quantity` | no | Quantity: number, above 0, below 1000000 |
| `unit_cost` | yes | Unit cost: number, at least 0, below 1000000000 |
| `expense_date` | yes | Date: `YYYY-MM-DD` |
| `files` | – | files, see [Uploads](#uploads-and-downloads); field name `files[]` |

- **Answer:** 200, no `data`
- **Errors:** 409 “The date cannot be in the future.”; 422 a field is wrong; 404 no such record, or not yours to see

### POST /api/maintenance/expenses/{id}/void

Message on success: “Expense cancelled.”

- **Sign-in:** needed. **Permission:** `maintenance.manage` or `maintenance.work` or `maintenance.approve`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `reason` | – | text |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 409 “Give a reason.”; 404 no such record, or not yours to see

### PATCH /api/maintenance/checklists/{id}/status

Message on success: “Checklist deactivated. Earlier inspections keep their questions.”

- **Sign-in:** needed. **Permission:** `maintenance.settings`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `status` | – | `active` or `inactive`; without it, the opposite of the current state |

- **Answer:** 200, no `data`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### PUT /api/maintenance/{id}

Message on success: “Plan saved.”

- **Sign-in:** needed. **Permission:** `maintenance.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `technician_id` | no | Technician: id of an existing record of `users` |
| `scheduled_date` | yes | Date: `YYYY-MM-DD` |
| `start_time` | no | Start time: `HH:MM` |
| `end_time` | no | End time: `HH:MM` |
| `expected_completion` | no | Expected completion: `YYYY-MM-DD` |
| `priority` | no | Priority: `low`, `medium`, `high`, `critical` |
| `instructions` | no | Instructions: at most 1000 characters |
| `note` | no | Reason: at most 500 characters |

- **Answer:** 200, no `data`
- **Errors:** 409 “Choose an active technician.”, “The end time must be after the start time.”, “The scheduled date cannot be in the past.”, “The expected completion cannot be before the scheduled date.”, “Give a reason when you change the date or the technician.”; 422 a field is wrong; 404 no such record, or not yours to see

### PUT /api/maintenance/settings

Message on success: “Maintenance settings saved.”

- **Sign-in:** needed. **Permission:** `maintenance.settings`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `currency` | yes | Currency: alpha, exactly 3 characters |
| `maintenance_reminder_days` | yes | Reminder period: whole number above 0, at most 90 |
| `maintenance_job_limit` | yes | Open jobs: whole number above 0, at most 100 |
| `maintenance_follow_up` | yes | Failed inspections: `manual`, `request`, `ticket` |
| `maintenance_follow_up_category` | no | Ticket category: id of an existing record of `ticket_categories` |

- **Answer:** 200, no `data`
- **Errors:** 409 “Choose the category for the tickets.”; 422 a field is wrong

### PUT /api/maintenance/requests/{id}

Message on success: “Request saved.”

- **Sign-in:** needed. **Permission:** `maintenance.request`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `maintenance_type` | yes | Type: `preventive`, `corrective`, `emergency`, `inspection` |
| `priority` | yes | Priority: `low`, `medium`, `high`, `critical` |
| `problem_description` | yes | Problem: at least 5 characters, at most 5000 characters |
| `requested_date` | no | Requested date: `YYYY-MM-DD` |
| `distinct` | – | `1` = another open problem of the same asset exists; this one is different |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 409 “This request can no longer be edited.”; 422 a field is wrong; 404 no such record, or not yours to see

### PUT /api/maintenance/schedules/{id}

Message on success: “Schedule saved.”

- **Sign-in:** needed. **Permission:** `maintenance.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `asset_id` | yes | Asset: id of an existing record of `assets` |
| `title` | yes | Title: at most 150 characters |
| `description` | no | Description: at most 5000 characters |
| `maintenance_type` | yes | Type: `preventive`, `inspection` |
| `priority` | yes | Priority: `low`, `medium`, `high`, `critical` |
| `recurrence` | yes | Repeats: `once`, `daily`, `weekly`, `monthly`, `quarterly`, `half_yearly`, `yearly`, `custom` |
| `interval_days` | no | Number of days: whole number above 0, at most 3650 |
| `start_date` | yes | First date: `YYYY-MM-DD` |
| `end_date` | no | Last date: `YYYY-MM-DD` |
| `start_time` | no | Start time: `HH:MM` |
| `end_time` | no | End time: `HH:MM` |
| `technician_id` | no | Technician: id of an existing record of `users` |
| `template_id` | no | Checklist: id of an existing record of `maintenance_checklist_templates` |
| `instructions` | no | Instructions: at most 1000 characters |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### PUT /api/maintenance/work-orders/{id}

Message on success: “Work order saved.”

- **Sign-in:** needed. **Permission:** `maintenance.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `instructions` | yes | Instructions: at most 5000 characters |
| `required_parts` | no | Required parts: at most 2000 characters |

- **Answer:** 200, no `data`
- **Errors:** 409 “This work order can no longer be changed.”; 422 a field is wrong; 404 no such record, or not yours to see

### PUT /api/maintenance/inspections/{id}

Message on success: “Inspection completed.”

- **Sign-in:** needed. **Permission:** `maintenance.manage` or `maintenance.work`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `outcome` | – | object: line id → `pass`, `fail`, `requires_attention`, `not_applicable` |
| `notes` | – | object: line id → text |
| `finish` | – | `1` = close the inspection |
| `general` | – | text |

- **Answer:** 200, no `data`
- **Errors:** 409 “This maintenance is not open for you to work on.”, ““Tire condition” has no result yet.”, “Describe what is wrong: “Engine condition”.”, “This inspection is completed and can no longer be changed.”; 404 no such record, or not yours to see

### PUT /api/maintenance/checklists/{id}

Message on success: “Checklist saved.”

- **Sign-in:** needed. **Permission:** `maintenance.settings`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `name` | yes | Name: at most 150 characters |
| `category_id` | no | Asset category: id of an existing record of `categories` |
| `instructions` | no | Instructions: at most 1000 characters |
| `questions` | – | text, one question in each line |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 422 a field is wrong; 404 no such record, or not yours to see

### PUT /api/maintenance/expenses/{id}

Message on success: “Expense saved.”

- **Sign-in:** needed. **Permission:** `maintenance.manage` or `maintenance.work` or `maintenance.approve`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `category` | yes | Category: `spare_parts`, `labour`, `external_service`, `transport`, `other` |
| `description` | yes | Description: at most 255 characters |
| `quantity` | no | Quantity: number, above 0, below 1000000 |
| `unit_cost` | yes | Unit cost: number, at least 0, below 1000000000 |
| `expense_date` | yes | Date: `YYYY-MM-DD` |
| `files` | – | files, see [Uploads](#uploads-and-downloads); field name `files[]` |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 409 “This expense can no longer be changed.”; 422 a field is wrong; 404 no such record, or not yours to see

## Notifications

| Method | Address | Permission |
|---|---|---|
| GET | `/api/announcements` | `announcements.send` |
| POST | `/api/announcements` | `announcements.send` |
| GET | `/api/notification-settings` | `settings.manage` |
| GET | `/api/notification-settings/templates/{name}` | `settings.manage` |
| POST | `/api/notification-settings/test` | `settings.manage` |
| POST | `/api/notification-settings/retry` | `settings.manage` |
| POST | `/api/notification-settings/run` | `settings.manage` |
| POST | `/api/notification-settings/templates/{name}/reset` | `settings.manage` |
| PUT | `/api/notification-settings` | `settings.manage` |
| PUT | `/api/notification-settings/templates/{name}` | `settings.manage` |
| GET | `/api/notifications` | signed in |
| GET | `/api/notifications/latest` | signed in |
| GET | `/api/notifications/{id}` | signed in |
| GET | `/api/notifications/preferences` | signed in |
| POST | `/api/notifications/read-all` | signed in |
| PATCH | `/api/notifications/{id}/{read\|unread\|archive\|restore}` | signed in |
| PUT | `/api/notifications/preferences` | signed in |

<details><summary><b>Examples of requests and answers</b></summary>

`GET /api/notifications/latest` as Technician, status **200**

```json
{
  "success": true, "message": "",
  "data": {
    "unread": 2,
    "rows": [
      {
        "id": 25, "user_id": 6, "type": "maintenance_assigned", "category": "maintenance", "title": "Maintenance assigned to you",
        "message": "MNT-2026-00001: AAIB-COM-00001 Laptop on 31 Dec 2026", "link": "maintenance/1", "event_key": null, "email_status": "none",
        "email_attempts": 0, "email_next_at": null, "read_at": null, "archived_at": null, "created_at": "2026-12-31 10:17:21"
      }
    ]
  }
}
```

`GET /api/notifications` as Technician, status **200**

```json
{
  "success": true, "message": "",
  "data": {
    "f": { "view": "", "category": "", "from": "", "to": "", "q": "", "sort": "", "dir": "" },
    "days": 365,
    "rows": [
      {
        "id": 25, "user_id": 6, "type": "maintenance_assigned", "category": "maintenance", "title": "Maintenance assigned to you",
        "message": "MNT-2026-00001: AAIB-COM-00001 Laptop on 31 Dec 2026", "link": "maintenance/1", "event_key": null, "email_status": "none",
        "email_attempts": 0, "email_next_at": null, "read_at": null, "archived_at": null, "created_at": "2026-12-31 10:17:21"
      }
    ],
    "pager": { "page": 1, "pages": 1, "perPage": 15, "total": 2 },
    "total": 2
  }
}
```

`PATCH /api/notifications/25/read` as Technician, status **200**

```json
{
  "success": true, "message": "Marked as read.",
  "data": {
    "unread": 1,
    "rows": [
      {
        "id": 25, "user_id": 6, "type": "maintenance_assigned", "category": "maintenance", "title": "Maintenance assigned to you",
        "message": "MNT-2026-00001: AAIB-COM-00001 Laptop on 31 Dec 2026", "link": "maintenance/1", "event_key": null, "email_status": "none",
        "email_attempts": 0, "email_next_at": null, "read_at": "2026-12-31 10:17:22", "archived_at": null, "created_at": "2026-12-31 10:17:21"
      }
    ]
  }
}
```

</details>

### GET /api/announcements

Data of the page.

- **Sign-in:** needed. **Permission:** `announcements.send`
- **Answer:** 200, `data`: `sent[]`, `branches[]` (id, name), `roles[]` (id, name)

### POST /api/announcements

Message on success: “The announcement was sent.”

- **Sign-in:** needed. **Permission:** `announcements.send`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `title` | yes | Title: at most 150 characters |
| `message` | yes | Message: at most 500 characters |
| `branch_id` | no | Branch: id of an existing record of `branches` |
| `role_id` | no | Role: id of an existing record of `roles` |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 422 a field is wrong

### GET /api/notification-settings

Data of the page.

- **Sign-in:** needed. **Permission:** `settings.manage`
- **Query:** `view`, `q`, `sort`, `dir`
- **Answer:** 200, `data`: `view`, `problem`, `counts` (queued, sent, failed), `late`, `seen`, `s` (email_enabled, schedule_maintenance_create, schedule_maintenance, schedule_tickets, schedule_low_stock, schedule_warranty, schedule_emails, schedule_cleanup, schedule_backup, notification_retention_days, backup_keep_days), `last` (backup, cleanup, emails, low_stock, maintenance, maintenance_create, tickets, warranty), `rows[]` (id, job, source, started_at, finished_at, status, items, runs, message), `changed[]`

### GET /api/notification-settings/templates/{name}

One entry.

- **Sign-in:** needed. **Permission:** `settings.manage`
- **Answer:** 200, `data`: `slug`, `name`, `t` (subject, body, changed), `preview`

### POST /api/notification-settings/test

Message on success: “The mail server accepted the test message. Check your inbox.”

- **Sign-in:** needed. **Permission:** `settings.manage`
- **Answer:** 200, no `data`
- **Errors:** 409 “No sender address: set email.fromEmail in the .env file.”

### POST /api/notification-settings/retry

Message on success: “Failed messages are waiting to be sent again.”

- **Sign-in:** needed. **Permission:** `settings.manage`
- **Answer:** 200, no `data`

### POST /api/notification-settings/run

Message on success: “All jobs have run.”

- **Sign-in:** needed. **Permission:** `settings.manage`
- **Answer:** 200, no `data`

### POST /api/notification-settings/templates/{name}/reset

Message on success: “The original text is used again.”

- **Sign-in:** needed. **Permission:** `settings.manage`
- **Answer:** 200, no `data`

### PUT /api/notification-settings

Message on success: “Settings saved, but no e-mail can be sent yet. No sender address: set email.fromEmail in the .env file.”

- **Sign-in:** needed. **Permission:** `settings.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `notification_retention_days` | yes | Keep notifications: whole number above 0, at least 30, at most 3650 |
| `backup_keep_days` | yes | Keep automatic backups: whole number above 0, at most 365 |
| `schedule_maintenance_create` | yes | Create due maintenance jobs: `0`, `1`, `5`, `15`, `60`, `360`, `1440` |
| `schedule_maintenance` | yes | Maintenance reminders: `0`, `1`, `5`, `15`, `60`, `360`, `1440` |
| `schedule_tickets` | yes | Ticket due dates: `0`, `1`, `5`, `15`, `60`, `360`, `1440` |
| `schedule_low_stock` | yes | Low-stock warnings: `0`, `1`, `5`, `15`, `60`, `360`, `1440` |
| `schedule_warranty` | yes | Warranty reminders: `0`, `1`, `5`, `15`, `60`, `360`, `1440` |
| `schedule_emails` | yes | Send e-mails: `0`, `1`, `5`, `15`, `60`, `360`, `1440` |
| `schedule_cleanup` | yes | Remove old notifications and logs: `0`, `1`, `5`, `15`, `60`, `360`, `1440` |
| `schedule_backup` | yes | Back up the database and files: `0`, `1`, `5`, `15`, `60`, `360`, `1440` |
| `email_enabled` | – | `1` or `0` |

- **Answer:** 200, `data`: `level`
- **Errors:** 422 a field is wrong

### PUT /api/notification-settings/templates/{name}

Message on success: “Template saved.”

- **Sign-in:** needed. **Permission:** `settings.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `subject` | yes | Subject: at most 200 characters |
| `body` | yes | Text: at most 5000 characters |

- **Answer:** 200, `data`: `redirect`
- **Errors:** 409 “Unknown placeholder: {password}.”; 422 a field is wrong

### GET /api/notifications

List, page by page.

- **Sign-in:** needed. **Permission:** none, every employee
- **Query:** `view`, `category`, `from`, `to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `days`, `rows[]` (id, user_id, type, category, title, message, link, event_key, email_status, email_attempts, email_next_at, read_at, archived_at, created_at), `pager`, `total`

### GET /api/notifications/latest

Data of the page.

- **Sign-in:** needed. **Permission:** none, every employee
- **Answer:** 200, `data`: `unread`, `rows[]` (id, user_id, type, category, title, message, link, event_key, email_status, email_attempts, email_next_at, read_at, archived_at, created_at)

### GET /api/notifications/{id}

One record.

- **Sign-in:** needed. **Permission:** none, every employee
- **Answer:** 200, `data`: `n` (id, user_id, type, category, title, message, link, event_key, email_status, email_attempts, email_next_at, read_at, archived_at, created_at)
- **Errors:** 404 no such record, or not yours to see

### GET /api/notifications/preferences

Data of the page.

- **Sign-in:** needed. **Permission:** none, every employee
- **Answer:** 200, `data`: `off[]`, `ready`, `address`

### POST /api/notifications/read-all

Message on success: “All notifications are marked as read.”

- **Sign-in:** needed. **Permission:** none, every employee
- **Answer:** 200, `data`: `unread`, `rows[]` (id, user_id, type, category, title, message, link, event_key, email_status, email_attempts, email_next_at, read_at, archived_at, created_at)

### PATCH /api/notifications/{id}/{read|unread|archive|restore}

Message on success: “Marked as read.”

- **Sign-in:** needed. **Permission:** none, every employee
- **Answer:** 200, `data`: `unread`, `rows[]` (id, user_id, type, category, title, message, link, event_key, email_status, email_attempts, email_next_at, read_at, archived_at, created_at)
- **Errors:** 404 no such record, or not yours to see

### PUT /api/notifications/preferences

Message on success: “Your choice was saved.”

- **Sign-in:** needed. **Permission:** none, every employee
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `email_inventory` | – | `1` or `0` |
| `email_tickets` | – | `1` or `0` |
| `email_maintenance` | – | `1` or `0` |
| `email_account` | – | `1` or `0` |
| `email_system` | – | `1` or `0` |

- **Answer:** 200, no `data`

## Reports

| Method | Address | Permission |
|---|---|---|
| GET | `/api/reports` | signed in |
| GET | `/api/reports/{report}` | that of the report |
| GET | `/api/reports/{report}/{pdf\|excel\|csv\|print}` | that of the report |

<details><summary><b>Examples of requests and answers</b></summary>

`GET /api/reports/total-inventory` as Super Admin, status **200**

```json
{
  "success": true, "message": "",
  "data": {
    "report": {
      "dateLabel": "Purchased", "employeeLabel": "Held by", "title": "Complete asset register",
      "about": "Every registered asset, including disposed ones.",
      "statuses": [ "available", "allocated", "under_maintenance" ],
      "key": "total-inventory",
      "has": {
        "date": true, "periodInQuery": false, "branch": true, "branchInQuery": false, "category": true, "status": true, "priority": false,
        "type": false, "search": true
      },
      "columns": [ {"key": "asset_code", "heading": "Asset ID", "format": "text"} ]
    },
    "f": {
      "from": "", "to": "", "branch_id": "", "category_id": "", "status": "", "priority": "", "technician_id": "", "asset_id": "", "type": "",
      "department_id": "", "employee_id": "", "q": "", "sort": "", "dir": ""
    },
    "rows": [
      {
        "asset_code": "AAIB-COM-00001", "name": "Laptop", "category": "Computer Equipment", "serial_number": "SN-1001", "model": null,
        "branch": "Head Office", "department": null, "location": null, "asset_condition": "good", "status": "under_maintenance",
        "purchase_date": "2026-12-01", "purchase_cost": "150000.00", "invoice_no": null, "manufacturer": null, "supplier": null,
        "warranty_start": null, "warranty_expiry": null, "warranty_days": null, "disposed_at": null, "disposal_reason": null, "holder": null
      }
    ],
    "total": 5, "sums": { "purchase_cost": 150000 },
    "pager": { "page": 1, "pages": 1, "perPage": 15, "total": 5 },
    "branches": [ {"id": 1, "name": "Head Office"} ], "technicians": [], "departments": [ {"id": 1, "name": "Administration"} ],
    "employees": [ {"id": 8, "name": "Example Employee (E-101)"} ],
    "assets": [],
    "categories": [ {"id": 1, "name": "Computer Equipment"} ]
  }
}
```

`GET /api/reports/total-inventory` as Staff, status **404**

```json
{ "success": false, "message": "The record does not exist or you do not have access to it.", "data": null }
```

</details>

### GET /api/reports

Data of the page.

- **Sign-in:** needed. **Permission:** none, every employee
- **Answer:** 200, `data`: `groups[]` (name, reports)

### GET /api/reports/{report}

The report with its filters, rows and totals.

- **Sign-in:** needed. **Permission:** that of the report
- **Query:** `from`, `to`, `branch_id`, `category_id`, `status`, `priority`, `technician_id`, `asset_id`, `type`, `department_id`, `employee_id`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `report` (dateLabel, employeeLabel, title, about, statuses, key, has, columns), `f` (filters used), `rows[]` (maintenance_no, work_order_no, asset_code, asset, maintenance_type, priority, branch, technician, ticket_no, problem_description, created_at, scheduled_date, expected_completion, started_at, …), `total`, `sums` (assigned, resolved, open, overdue, maintenance), `pager`, `branches[]` (id, name), `technicians[]` (id, name), `departments[]` (id, name), `employees[]` (id, name), `assets[]` (id, name), `categories[]` (id, name)

### GET /api/reports/{report}/{pdf|excel|csv|print}

The report as a file; `print` returns the data for the print page.

- **Sign-in:** needed. **Permission:** that of the report
- **Query:** `from`, `to`, `branch_id`, `category_id`, `status`, `priority`, `technician_id`, `asset_id`, `type`, `department_id`, `employee_id`, `q`, `sort`, `dir`
- **Answer:** 200, `data`: `report` (dateLabel, employeeLabel, title, about, statuses, key, has, columns), `rows[]` (ticket_no, subject, category, priority, status, requester, branch, department, technician, created_at, due_at, age_days, waiting_for, first_response_at, …), `total`, `sums` (assigned, resolved, open, overdue, maintenance), `criteria`, `truncated`

## Audit log and settings

| Method | Address | Permission |
|---|---|---|
| GET | `/api/audit-logs` | `audit.view` |
| GET | `/api/settings` | `settings.manage` |
| PUT | `/api/settings` | `settings.manage` |

### GET /api/audit-logs

List, page by page.

- **Sign-in:** needed. **Permission:** `audit.view`
- **Query:** `module`, `action`, `record_type`, `record_id`, `user_id`, `from`, `to`, `q`, `sort`, `dir`, `page`
- **Answer:** 200, `data`: `f` (filters used), `modules` (allocations, assets, auth, maintenance, stock, suppliers, tickets), `actions` (access_denied, asset_created, asset_updated, created, equipment_allocated, maintenance_created, maintenance_expense_added, maintenance_part_added, maintenance_planned, maintenance_request_approved, maintenance_request_created, maintenance_status_changed, schedule_created, stock_issue, …), `types` (allocation, asset, maintenance, maintenance_request, maintenance_schedule, stock_item, stock_transaction, supplier, ticket, user, work_order), `users[]` (id, name), `rows[]` (id, user_id, action, module, record_type, record_id, description, old_values, new_values, ip_address, created_at, full_name, employee_no, page), `pager`, `total`

### GET /api/settings

Data of the page.

- **Sign-in:** needed. **Permission:** `settings.manage`
- **Answer:** 200, `data`: `s` (org_name, org_short_name, system_name, org_address, org_phone, org_email, logo_file, items_per_page, ticket_reopen_days, ticket_reminder_hours, ticket_feedback_scale, sla_calendar, sla_days, sla_start, …)

### PUT /api/settings

Message on success: “Settings saved.”

- **Sign-in:** needed. **Permission:** `settings.manage`
- **Body:**

| Field | Required | Meaning |
|---|---|---|
| `org_name` | yes | Organisation name: at most 150 characters |
| `org_short_name` | yes | Short name: letters and digits, at most 10 characters |
| `system_name` | yes | System name: at most 150 characters |
| `org_address` | no | Address: at most 255 characters |
| `org_phone` | no | Phone: at most 30 characters |
| `org_email` | no | E-mail: e-mail address |
| `items_per_page` | yes | Rows per page: whole number above 0, at least 5, at most 100 |
| `stock_approval` | yes | Stock approval: `none`, `adjustments`, `all` |
| `stock_default_minimum` | yes | Default minimum stock: whole number, below 1000000 |
| `warranty_reminder_days` | yes | Warranty reminder period: whole number above 0, at most 365 |
| `maintenance_reminder_days` | yes | Reminder period: whole number above 0, at most 90 |
| `stock_alerts_enabled` | – | `1` or `0` |
| `logo` | no | picture (JPG, PNG, WebP) |

- **Answer:** 200, no `data`
- **Errors:** 422 a field is wrong

## Files

| Method | Address | Permission |
|---|---|---|
| GET | `/api/files/logo` | public |
| GET | `/api/files/avatar/{id}` | signed in |
| GET | `/api/files/asset/{id}` | signed in |
| GET | `/api/files/ticket/{id}` | signed in |
| GET | `/api/files/maintenance/{id}` | signed in |

### GET /api/files/logo

The file itself, not JSON.

- **Sign-in:** not needed
- **Answer:** 200

### GET /api/files/avatar/{id}

The file itself, not JSON.

- **Sign-in:** needed. **Permission:** none, every employee
- **Answer:** 200
- **Errors:** 404 no such record, or not yours to see

### GET /api/files/asset/{id}

The file itself, not JSON.

- **Sign-in:** needed. **Permission:** none, every employee
- **Query:** `download=1`
- **Answer:** 200
- **Errors:** 404 no such record, or not yours to see

### GET /api/files/ticket/{id}

The file itself, not JSON.

- **Sign-in:** needed. **Permission:** none, every employee
- **Query:** `download=1`
- **Answer:** 200
- **Errors:** 404 no such record, or not yours to see

### GET /api/files/maintenance/{id}

The file itself, not JSON.

- **Sign-in:** needed. **Permission:** none, every employee
- **Query:** `download=1`
- **Answer:** 200
- **Errors:** 404 no such record, or not yours to see
