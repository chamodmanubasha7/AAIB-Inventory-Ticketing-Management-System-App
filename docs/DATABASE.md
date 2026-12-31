# Database

55 tables, created by eleven migrations in `backend/app/Database/Migrations`. The diagrams show the main links.
Links to `users` that only record who did something (`created_by`, `reviewed_by`, …) are left out.
Mermaid diagrams are shown by GitHub and by VS Code with a Mermaid extension.

## Organisation and access

```mermaid
erDiagram
    roles ||--o{ role_permissions : has
    permissions ||--o{ role_permissions : "granted by"
    roles ||--o{ users : "is role of"
    branches ||--o{ users : employs
    departments ||--o{ users : "belongs to"
    branches ||--o{ locations : contains
    users ||--o{ password_resets : requests
    users ||--o{ remember_tokens : "stays signed in with"
    users ||--o{ notifications : receives
    users ||--o{ audit_logs : causes
```

`system_settings` and `number_sequences` (next number for asset IDs, tickets and so on) stand alone.

## Assets and allocation

```mermaid
erDiagram
    categories ||--o{ assets : classifies
    suppliers ||--o{ assets : supplied
    branches ||--o{ assets : keeps
    departments ||--o{ assets : uses
    locations ||--o{ assets : "is place of"
    assets ||--o{ asset_files : has
    assets ||--o{ asset_history : has
    users ||--o{ equipment_requests : makes
    assets ||--o{ equipment_requests : "asked for in"
    categories ||--o{ equipment_requests : "asked for in"
    equipment_requests ||--o| asset_allocations : "leads to"
    assets ||--o{ asset_allocations : "issued in"
    users ||--o{ asset_allocations : holds
    asset_allocations ||--o{ asset_returns : "ends with"
    assets ||--o{ asset_transfers : moves
    branches ||--o{ asset_transfers : "from and to"
    stock_items |o--o{ equipment_requests : "asked for in"
    stock_items |o--o{ asset_allocations : "issued in"
    stock_items |o--o{ asset_transfers : moves
```

## Stock

```mermaid
erDiagram
    categories ||--o{ stock_items : classifies
    suppliers ||--o{ stock_items : supplies
    stock_items ||--o{ stock_levels : "quantity in"
    branches ||--o{ stock_levels : keeps
    stock_items ||--o{ stock_transactions : changes
    branches ||--o{ stock_transactions : "happens in"
    suppliers ||--o{ purchases : receives
    branches ||--o{ purchases : "ordered for"
    purchases ||--|{ purchase_items : contains
    stock_items ||--o{ purchase_items : "ordered in"
    purchases ||--o{ deliveries : "arrives in"
    deliveries ||--o{ stock_transactions : creates
    asset_transfers |o--o{ stock_transactions : "out and in"
    stock_transactions |o--o| asset_allocations : "taken by"
```

## Tickets

```mermaid
erDiagram
    users ||--o{ tickets : reports
    ticket_categories ||--o{ tickets : classifies
    assets ||--o{ tickets : "is about"
    tickets ||--o{ ticket_assignments : has
    users ||--o{ ticket_assignments : "technician in"
    tickets ||--o{ ticket_comments : has
    tickets ||--o{ ticket_attachments : has
    ticket_comments ||--o{ ticket_attachments : has
    ticket_comments ||--o{ ticket_comments : "answered by"
    tickets ||--o{ ticket_history : has
    tickets ||--o{ ticket_feedback : "rated in"
```

## Maintenance

```mermaid
erDiagram
    assets ||--o{ maintenance_requests : "reported in"
    tickets |o--o{ maintenance_requests : "leads to"
    maintenance_requests |o--o| maintenance_records : "opens when approved"
    tickets |o--o{ maintenance_records : "leads to"
    assets ||--o{ maintenance_schedules : "planned for"
    maintenance_schedules |o--o{ maintenance_records : creates
    assets ||--o{ maintenance_records : "serviced in"
    maintenance_records ||--o{ maintenance_assignments : has
    users ||--o{ maintenance_assignments : "technician in"
    maintenance_records ||--o| maintenance_work_orders : "ordered by"
    maintenance_checklist_templates ||--o{ maintenance_checklist_items : has
    maintenance_checklist_templates |o--o{ maintenance_schedules : "used by"
    maintenance_records ||--o{ maintenance_inspections : has
    maintenance_inspections ||--o{ maintenance_inspection_results : has
    maintenance_inspections |o--o| maintenance_requests : "followed by"
    maintenance_records ||--o{ maintenance_expenses : costs
    maintenance_records |o--o{ maintenance_history : has
    maintenance_records |o--o{ maintenance_attachments : has
    maintenance_records ||--o{ spare_part_usages : uses
    stock_transactions ||--o| spare_part_usages : "taken from stock"
```

## Notifications and logs

```mermaid
erDiagram
    users ||--o{ notifications : receives
    users ||--o{ notification_preferences : "e-mail per category"
    notifications |o--o{ notification_logs : "sent as"
    users |o--o{ notification_templates : changed
    users ||--o{ mobile_devices : "signed in on"
    users ||--o{ report_export_logs : exported
    users |o--o{ audit_logs : did
```

`scheduled_notification_logs` stands alone: one line for each run of an automatic job; runs without work share a line.

A row in `mobile_devices` is one phone that is signed in to the mobile application. It holds the hash of its token and its address at Firebase, and disappears with the sign-out. The columns `push_*` of `notifications` are the
queue of the push messages.

## Main relationships

- **Assets and stock are separate.** An asset is one item with its own ID and history (a laptop). A stock item
  is counted (reams of paper), with one row in `stock_levels` for each branch.
- **Roles and permissions** are many-to-many. The code asks for a permission, never for a role name, so
  a Super Admin can change what a role may do without programming.
- **Request → allocation → return.** An asset is issued for an approved request. The allocation stays in the
  database after the return, so you can always see who had what.
- **One asset or a quantity.** Requests, allocations and transfers hold either `asset_id` or `stock_item_id` with `quantity`.
  Stock items such as paper are used up, so their allocation is `issued` and is not returned.
- **Ticket → request → maintenance → asset.** A repair can start from a ticket, a request, a schedule or directly. A ticket has
  at most one open request or job, and is closed only by its own workflow. Parts taken from stock create a normal stock transaction.
- **Maintenance cost** is not stored as a total. It is always the sum of `spare_part_usages` and `maintenance_expenses`.
- **Ticket rules** are data: `ticket_sla_policies` holds the targets of each priority and `ticket_status_transitions` the allowed
  steps. They have no foreign key to `tickets`; the link is the priority or the status.
- **History tables** (`asset_history`, `ticket_history`, `maintenance_history`, `stock_transactions`, `audit_logs`) are only added to.

## Rules kept by the database

| Rule | How |
|---|---|
| Stock is never negative | `CHECK (quantity >= 0)`, plus a locked row and a check in the application |
| An asset has at most one active allocation | Unique key on the generated column `active_asset_id` |
| A ticket has at most one valid feedback | Unique key on the generated column `active_ticket_id` |
| A request opens at most one job, and a schedule one job for each date | Unique keys on `maintenance_records` |
| A job has one open assignment and one work order | Unique keys |
| A spare part form is counted once | Unique `request_key` |
| A person is told about one event only once | Unique `user_id` and `event_key` in `notifications` |
| Related records cannot disappear | Foreign keys |
| Several changes belong together | Transactions: all are saved, or none. They use *read committed*, so a check after waiting for a lock sees what others have saved |

## Rules kept by the application

AAIB's own policies were not part of the specification. These are the **assumptions** made. Please check them.

| Assumption | Where to change it |
|---|---|
| Admin, Inventory Officer and Auditor see every branch; other roles only their own | Roles: "See and work with records of every branch" |
| Stock adjustments need approval; receiving and issuing do not | Settings: stock approval |
| Nobody approves their own request or stock transaction | Fixed in the code |
| Equipment is issued only to employees of the branch where it is kept; otherwise transfer it first | Fixed in the code |
| A returned item is inspected before it becomes available | Fixed in the code |
| Used-up stock items are not returned | Fixed in the code |
| A transfer is reviewed, approved, sent and received. Unlike other requests, an approver may approve a transfer they requested | Fixed in the code |
| Branch Managers review transfers that leave their branch and confirm those that arrive. Inventory Officers and Admins can do both for every branch | Roles: "Review outgoing and confirm incoming transfers of the own branch" |
| A backup is made every day; automatic ones are kept for 14 days | Notification Settings |
| Warranty reminders are sent 30 days before the end | Settings |
| Notifications in the application cannot be switched off, only their e-mail | Fixed in the code |
| Read or archived notifications are deleted after 365 days, unread ones never | Notification Settings |
| Audit entries and export records are kept without a time limit | Fixed in the code |
| The checklist must be finished before the report is sent | Fixed in the code |
| Maintenance is completed only after somebody other than the sender approved the report | Fixed in the code; who may approve: Roles |
| A schedule never opens a ticket. A failed inspection opens nothing by itself | Maintenance Settings (for inspections) |
| A technician counts as fully booked from 5 open jobs; this is only a hint | Maintenance Settings |
| Amounts are in LKR | Maintenance Settings |
| Inventory Officers see maintenance and record spare parts, but do not plan and do not see the cost | Roles |
| The requester can reopen a closed ticket for 14 days; managers always can | SLA & Workflow |
| Tickets have no target until you enter hours for each priority | SLA & Workflow |
| Targets run day and night, and also while a ticket is on hold | Working hours: SLA & Workflow. On hold: fixed in the code |
| Status steps and who may take them | SLA & Workflow |
| Branch Managers assign tickets of their own branch | Roles: "Review, prioritise, assign and close tickets" |
| Feedback is a rating from 1 to 5 | SLA & Workflow |
| Minimum stock is 5 unless you set another number | Settings, and each stock item |
| Only the Super Admin changes settings and roles | Roles |
| Assets and employees are deactivated or disposed, never deleted | Fixed in the code |
