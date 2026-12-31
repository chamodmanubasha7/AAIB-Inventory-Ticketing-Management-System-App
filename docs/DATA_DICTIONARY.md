# Data dictionary

All 56 tables, 633 columns and 149 foreign keys, read from a database created by the migrations on 31 December 2026.
The migrations in `backend/app/Database/Migrations` are the source; change tables only with a new migration.

- Engine InnoDB, character set utf8mb4.
- "Null" shows whether the column may be empty. "Default" is empty when there is none.
- Foreign keys refuse to delete a parent that is still used, unless "cascade" is noted.
- PK = primary key, FK = foreign key, UQ = unique.

## Complete ER diagram

`||--o{` means one to many; `|o--o{` means the link is optional. Smaller diagrams for each area are in [DATABASE.md](DATABASE.md).

```mermaid
erDiagram
    roles ||--o{ role_permissions : role_id
    permissions ||--o{ role_permissions : permission_id
    roles ||--o{ users : role_id
    branches ||--o{ users : branch_id
    departments |o--o{ users : department_id
    users ||--o{ remember_tokens : user_id
    users ||--o{ password_resets : user_id
    users ||--o{ mobile_devices : user_id
    branches ||--o{ locations : branch_id
    categories ||--o{ assets : category_id
    suppliers |o--o{ assets : supplier_id
    branches ||--o{ assets : branch_id
    departments |o--o{ assets : department_id
    locations |o--o{ assets : location_id
    users |o--o{ assets : created_by
    assets ||--o{ asset_files : asset_id
    users |o--o{ asset_files : uploaded_by
    assets ||--o{ asset_history : asset_id
    users |o--o{ asset_history : user_id
    users ||--o{ equipment_requests : user_id
    branches ||--o{ equipment_requests : branch_id
    assets |o--o{ equipment_requests : asset_id
    stock_items |o--o{ equipment_requests : stock_item_id
    categories ||--o{ equipment_requests : category_id
    users |o--o{ equipment_requests : reviewed_by
    assets |o--o{ asset_allocations : asset_id
    stock_items |o--o{ asset_allocations : stock_item_id
    stock_transactions |o--o{ asset_allocations : stock_transaction_id
    users ||--o{ asset_allocations : user_id
    branches ||--o{ asset_allocations : branch_id
    departments |o--o{ asset_allocations : department_id
    equipment_requests |o--o| asset_allocations : request_id
    users ||--o{ asset_allocations : issued_by
    asset_allocations ||--o{ asset_returns : allocation_id
    users ||--o{ asset_returns : requested_by
    users |o--o{ asset_returns : inspected_by
    assets |o--o{ asset_transfers : asset_id
    stock_items |o--o{ asset_transfers : stock_item_id
    branches ||--o{ asset_transfers : from_branch_id
    branches ||--o{ asset_transfers : to_branch_id
    departments |o--o{ asset_transfers : to_department_id
    users ||--o{ asset_transfers : requested_by
    users |o--o{ asset_transfers : reviewed_by
    users |o--o{ asset_transfers : approved_by
    users |o--o{ asset_transfers : dispatched_by
    users |o--o{ asset_transfers : received_by
    categories ||--o{ stock_items : category_id
    suppliers |o--o{ stock_items : supplier_id
    stock_items ||--o{ stock_levels : stock_item_id
    branches ||--o{ stock_levels : branch_id
    stock_items ||--o{ stock_transactions : stock_item_id
    branches ||--o{ stock_transactions : branch_id
    suppliers |o--o{ stock_transactions : supplier_id
    deliveries |o--o{ stock_transactions : delivery_id
    asset_transfers |o--o{ stock_transactions : transfer_id
    users |o--o{ stock_transactions : issued_to
    departments |o--o{ stock_transactions : department_id
    users ||--o{ stock_transactions : created_by
    users |o--o{ stock_transactions : reviewed_by
    suppliers ||--o{ purchases : supplier_id
    branches ||--o{ purchases : branch_id
    users ||--o{ purchases : created_by
    purchases ||--o{ purchase_items : purchase_id
    stock_items ||--o{ purchase_items : stock_item_id
    purchases ||--o{ deliveries : purchase_id
    users ||--o{ deliveries : received_by
    users ||--o{ tickets : requester_id
    branches ||--o{ tickets : branch_id
    departments |o--o{ tickets : department_id
    assets |o--o{ tickets : asset_id
    ticket_categories ||--o{ tickets : category_id
    users |o--o{ tickets : technician_id
    tickets ||--o{ ticket_assignments : ticket_id
    users ||--o{ ticket_assignments : technician_id
    users ||--o{ ticket_assignments : assigned_by
    tickets ||--o{ ticket_comments : ticket_id
    ticket_comments |o--o{ ticket_comments : parent_id
    users ||--o{ ticket_comments : user_id
    tickets ||--o{ ticket_attachments : ticket_id
    ticket_comments |o--o{ ticket_attachments : comment_id
    users |o--o{ ticket_attachments : uploaded_by
    tickets ||--o{ ticket_history : ticket_id
    users |o--o{ ticket_history : user_id
    tickets ||--o{ ticket_feedback : ticket_id
    users ||--o{ ticket_feedback : user_id
    users |o--o{ ticket_feedback : technician_id
    users |o--o{ ticket_feedback : withdrawn_by
    users |o--o{ ticket_sla_policies : updated_by
    users |o--o{ ticket_status_transitions : updated_by
    assets ||--o{ maintenance_requests : asset_id
    branches ||--o{ maintenance_requests : branch_id
    departments |o--o{ maintenance_requests : department_id
    tickets |o--o{ maintenance_requests : ticket_id
    maintenance_inspections |o--o{ maintenance_requests : inspection_id
    users ||--o{ maintenance_requests : requester_id
    users |o--o{ maintenance_requests : reviewed_by
    assets ||--o{ maintenance_schedules : asset_id
    users |o--o{ maintenance_schedules : technician_id
    maintenance_checklist_templates |o--o{ maintenance_schedules : template_id
    users ||--o{ maintenance_schedules : created_by
    assets ||--o{ maintenance_records : asset_id
    branches ||--o{ maintenance_records : branch_id
    tickets |o--o{ maintenance_records : ticket_id
    maintenance_requests |o--o| maintenance_records : request_id
    maintenance_schedules |o--o{ maintenance_records : schedule_id
    users |o--o{ maintenance_records : technician_id
    users |o--o{ maintenance_records : submitted_by
    users |o--o{ maintenance_records : verified_by
    users ||--o{ maintenance_records : requested_by
    maintenance_records ||--o{ maintenance_assignments : maintenance_id
    users ||--o{ maintenance_assignments : technician_id
    users |o--o{ maintenance_assignments : assigned_by
    maintenance_records ||--o| maintenance_work_orders : maintenance_id
    users |o--o{ maintenance_work_orders : approved_by
    users ||--o{ maintenance_work_orders : created_by
    categories |o--o{ maintenance_checklist_templates : category_id
    users |o--o{ maintenance_checklist_templates : created_by
    maintenance_checklist_templates ||--o{ maintenance_checklist_items : template_id
    maintenance_records ||--o{ maintenance_inspections : maintenance_id
    maintenance_checklist_templates |o--o{ maintenance_inspections : template_id
    users |o--o{ maintenance_inspections : inspector_id
    tickets |o--o{ maintenance_inspections : follow_up_ticket_id
    users |o--o{ maintenance_inspections : created_by
    maintenance_inspections ||--o{ maintenance_inspection_results : inspection_id
    users |o--o{ maintenance_inspection_results : recorded_by
    maintenance_records ||--o{ spare_part_usages : maintenance_id
    stock_items |o--o{ spare_part_usages : stock_item_id
    stock_transactions |o--o{ spare_part_usages : stock_transaction_id
    users ||--o{ spare_part_usages : recorded_by
    users |o--o{ spare_part_usages : voided_by
    stock_transactions |o--o{ spare_part_usages : return_transaction_id
    maintenance_records ||--o{ maintenance_expenses : maintenance_id
    users ||--o{ maintenance_expenses : recorded_by
    maintenance_records |o--o{ maintenance_history : maintenance_id
    maintenance_requests |o--o{ maintenance_history : request_id
    maintenance_schedules |o--o{ maintenance_history : schedule_id
    users |o--o{ maintenance_history : user_id
    maintenance_records |o--o{ maintenance_attachments : maintenance_id
    maintenance_requests |o--o{ maintenance_attachments : request_id
    maintenance_expenses |o--o{ maintenance_attachments : expense_id
    users |o--o{ maintenance_attachments : uploaded_by
    users ||--o{ notifications : user_id
    users ||--o{ notification_preferences : user_id
    users |o--o{ notification_templates : updated_by
    notifications |o--o{ notification_logs : notification_id
    users |o--o{ notification_logs : user_id
    users ||--o{ report_export_logs : user_id
    users |o--o{ audit_logs : user_id
    users |o--o{ system_settings : updated_by
    roles {
        int id PK
        varchar slug UK
        varchar name UK
    }
    permissions {
        int id PK
        varchar slug UK
    }
    role_permissions {
        int role_id PK, FK
        int permission_id PK, FK
    }
    users {
        int id PK
        varchar employee_no UK
        varchar email UK
        int role_id FK
        int branch_id FK
        int department_id FK
    }
    remember_tokens {
        int id PK
        int user_id FK
        char selector UK
    }
    password_resets {
        int id PK
        int user_id FK
        char token_hash UK
    }
    branches {
        int id PK
        varchar code UK
        varchar name UK
    }
    departments {
        int id PK
        varchar code UK
        varchar name UK
    }
    locations {
        int id PK
        int branch_id FK
    }
    categories {
        int id PK
        varchar code UK
        varchar name UK
    }
    suppliers {
        int id PK
        varchar name UK
    }
    assets {
        int id PK
        varchar asset_code UK
        int category_id FK
        varchar serial_number UK
        int supplier_id FK
        int branch_id FK
        int department_id FK
        int location_id FK
        int created_by FK
    }
    asset_files {
        int id PK
        int asset_id FK
        varchar stored_name UK
        int uploaded_by FK
    }
    asset_history {
        bigint id PK
        int asset_id FK
        int user_id FK
    }
    equipment_requests {
        int id PK
        varchar request_no UK
        int user_id FK
        int branch_id FK
        int asset_id FK
        int stock_item_id FK
        int category_id FK
        int reviewed_by FK
    }
    asset_allocations {
        int id PK
        varchar allocation_no UK
        int asset_id FK
        int stock_item_id FK
        bigint stock_transaction_id FK
        int user_id FK
        int branch_id FK
        int department_id FK
        int request_id FK, UK
        int issued_by FK
        int active_asset_id UK
    }
    asset_returns {
        int id PK
        varchar return_no UK
        int allocation_id FK
        int requested_by FK
        int inspected_by FK
    }
    asset_transfers {
        int id PK
        varchar transfer_no UK
        int asset_id FK
        int stock_item_id FK
        int from_branch_id FK
        int to_branch_id FK
        int to_department_id FK
        int requested_by FK
        int reviewed_by FK
        int approved_by FK
        int dispatched_by FK
        int received_by FK
    }
    stock_items {
        int id PK
        varchar item_code UK
        varchar name UK
        int category_id FK
        int supplier_id FK
    }
    stock_levels {
        int id PK
        int stock_item_id FK
        int branch_id FK
    }
    stock_transactions {
        bigint id PK
        varchar transaction_no UK
        int stock_item_id FK
        int branch_id FK
        int supplier_id FK
        int delivery_id FK
        int transfer_id FK
        int issued_to FK
        int department_id FK
        int created_by FK
        int reviewed_by FK
    }
    purchases {
        int id PK
        varchar purchase_no UK
        int supplier_id FK
        int branch_id FK
        int created_by FK
    }
    purchase_items {
        int id PK
        int purchase_id FK
        int stock_item_id FK
    }
    deliveries {
        int id PK
        varchar delivery_no UK
        int purchase_id FK
        int received_by FK
    }
    ticket_categories {
        int id PK
        varchar name UK
    }
    tickets {
        int id PK
        varchar ticket_no UK
        int requester_id FK
        int branch_id FK
        int department_id FK
        int asset_id FK
        int category_id FK
        int technician_id FK
    }
    ticket_assignments {
        int id PK
        int ticket_id FK
        int technician_id FK
        int assigned_by FK
    }
    ticket_comments {
        int id PK
        int ticket_id FK
        int parent_id FK
        int user_id FK
    }
    ticket_attachments {
        int id PK
        int ticket_id FK
        int comment_id FK
        varchar stored_name UK
        int uploaded_by FK
    }
    ticket_history {
        bigint id PK
        int ticket_id FK
        int user_id FK
    }
    ticket_feedback {
        int id PK
        int ticket_id FK
        int user_id FK
        int technician_id FK
        int withdrawn_by FK
        int active_ticket_id UK
    }
    ticket_sla_policies {
        int id PK
        enum priority UK
        int updated_by FK
    }
    ticket_status_transitions {
        int id PK
        int updated_by FK
    }
    maintenance_requests {
        int id PK
        varchar request_no UK
        int asset_id FK
        int branch_id FK
        int department_id FK
        int ticket_id FK
        int inspection_id FK
        int requester_id FK
        int reviewed_by FK
    }
    maintenance_schedules {
        int id PK
        varchar schedule_no UK
        int asset_id FK
        int technician_id FK
        int template_id FK
        int created_by FK
    }
    maintenance_records {
        int id PK
        varchar maintenance_no UK
        int asset_id FK
        int branch_id FK
        int ticket_id FK
        int request_id FK, UK
        int schedule_id FK
        int technician_id FK
        int submitted_by FK
        int verified_by FK
        int requested_by FK
    }
    maintenance_assignments {
        int id PK
        int maintenance_id FK
        int technician_id FK
        int assigned_by FK
        int open_maintenance_id UK
    }
    maintenance_work_orders {
        int id PK
        varchar work_order_no UK
        int maintenance_id FK, UK
        int approved_by FK
        int created_by FK
    }
    maintenance_checklist_templates {
        int id PK
        varchar name UK
        int category_id FK
        int created_by FK
    }
    maintenance_checklist_items {
        int id PK
        int template_id FK
    }
    maintenance_inspections {
        int id PK
        varchar inspection_no UK
        int maintenance_id FK
        int template_id FK
        int inspector_id FK
        int follow_up_ticket_id FK
        int created_by FK
    }
    maintenance_inspection_results {
        int id PK
        int inspection_id FK
        int recorded_by FK
    }
    spare_part_usages {
        int id PK
        int maintenance_id FK
        int stock_item_id FK
        bigint stock_transaction_id FK
        char request_key UK
        int recorded_by FK
        int voided_by FK
        bigint return_transaction_id FK
    }
    maintenance_expenses {
        int id PK
        int maintenance_id FK
        int recorded_by FK
    }
    maintenance_history {
        bigint id PK
        int maintenance_id FK
        int request_id FK
        int schedule_id FK
        int user_id FK
    }
    maintenance_attachments {
        int id PK
        int maintenance_id FK
        int request_id FK
        int expense_id FK
        varchar stored_name UK
        int uploaded_by FK
    }
    notifications {
        bigint id PK
        int user_id FK
    }
    notification_preferences {
        int user_id PK, FK
        enum category PK
    }
    notification_templates {
        varchar slug PK
        int updated_by FK
    }
    notification_logs {
        bigint id PK
        bigint notification_id FK
        int user_id FK
    }
    scheduled_notification_logs {
        bigint id PK
    }
    report_export_logs {
        bigint id PK
        int user_id FK
    }
    audit_logs {
        bigint id PK
        int user_id FK
    }
    system_settings {
        varchar setting_key PK
        int updated_by FK
    }
    number_sequences {
        varchar name PK
    }
```

The diagram shows key columns only; all columns follow.

## Organisation and access

### roles

Named sets of permissions.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| slug | varchar(50) | no |  | UQ |
| name | varchar(80) | no |  | UQ |
| description | varchar(255) | yes |  |  |
| is_system | tinyint(1) | no | `0` |  |
| is_privileged | tinyint(1) | no | `0` |  |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

### permissions

Single rights that the code checks.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| slug | varchar(80) | no |  | UQ |
| name | varchar(150) | no |  |  |
| module | varchar(50) | no |  |  |

Indexes: (module)

### role_permissions

Which role has which permission.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| role_id | int unsigned | no |  | PK, FK → roles (cascade) |
| permission_id | int unsigned | no |  | PK, FK → permissions (cascade) |

Primary key: (role_id, permission_id)<br>
Indexes: (permission_id)

### users

Employees and their sign-in.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| employee_no | varchar(30) | no |  | UQ |
| full_name | varchar(150) | no |  |  |
| email | varchar(150) | no |  | UQ |
| phone | varchar(30) | yes |  |  |
| password_hash | varchar(255) | no |  |  |
| role_id | int unsigned | no |  | FK → roles |
| branch_id | int unsigned | no |  | FK → branches |
| department_id | int unsigned | yes |  | FK → departments |
| job_position | varchar(120) | yes |  |  |
| status | enum('active','inactive') | no | `active` |  |
| profile_image | varchar(100) | yes |  |  |
| must_change_password | tinyint(1) | no | `0` |  |
| last_login_at | datetime | yes |  |  |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

Indexes: (branch_id); (department_id); (role_id); (full_name); (status)

### remember_tokens

Browsers that stay signed in; only a hash is stored.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| user_id | int unsigned | no |  | FK → users (cascade) |
| selector | char(24) | no |  | UQ |
| token_hash | char(64) | no |  |  |
| expires_at | datetime | no |  |  |
| created_at | datetime | no |  |  |

Indexes: (user_id); (expires_at)

### password_resets

One-time reset links; only a hash is stored.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| user_id | int unsigned | no |  | FK → users (cascade) |
| token_hash | char(64) | no |  | UQ |
| expires_at | datetime | no |  |  |
| used_at | datetime | yes |  |  |
| created_at | datetime | no |  |  |

Indexes: (user_id)

### branches

Head Office and branches.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| code | varchar(10) | no |  | UQ |
| name | varchar(120) | no |  | UQ |
| address | varchar(255) | yes |  |  |
| phone | varchar(30) | yes |  |  |
| email | varchar(150) | yes |  |  |
| is_active | tinyint(1) | no | `1` |  |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

### departments

Departments, shared by all branches.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| code | varchar(10) | no |  | UQ |
| name | varchar(120) | no |  | UQ |
| description | varchar(255) | yes |  |  |
| is_active | tinyint(1) | no | `1` |  |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

### locations

Rooms or places inside a branch.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| branch_id | int unsigned | no |  | FK → branches |
| name | varchar(120) | no |  |  |
| description | varchar(255) | yes |  |  |
| is_active | tinyint(1) | no | `1` |  |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

Unique together: (branch_id, name)

## Assets

### categories

Groups for assets and stock items.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| code | varchar(10) | no |  | UQ |
| name | varchar(120) | no |  | UQ |
| kind | enum('asset','consumable','both') | no | `asset` |  |
| description | varchar(255) | yes |  |  |
| is_active | tinyint(1) | no | `1` |  |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

### suppliers

Companies that deliver assets and stock.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| name | varchar(150) | no |  | UQ |
| contact_person | varchar(120) | yes |  |  |
| phone | varchar(30) | yes |  |  |
| email | varchar(150) | yes |  |  |
| address | varchar(255) | yes |  |  |
| registration_no | varchar(50) | yes |  |  |
| description | varchar(500) | yes |  |  |
| is_active | tinyint(1) | no | `1` |  |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

### assets

One row for each individual piece of equipment.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| asset_code | varchar(40) | no |  | UQ |
| name | varchar(150) | no |  |  |
| category_id | int unsigned | no |  | FK → categories |
| description | text | yes |  |  |
| serial_number | varchar(100) | yes |  | UQ |
| model | varchar(120) | yes |  |  |
| manufacturer | varchar(120) | yes |  |  |
| purchase_date | date | yes |  |  |
| purchase_cost | decimal(14,2) | yes |  |  |
| invoice_no | varchar(80) | yes |  |  |
| supplier_id | int unsigned | yes |  | FK → suppliers |
| warranty_start | date | yes |  |  |
| warranty_expiry | date | yes |  |  |
| warranty_notified_for | date | yes |  |  |
| branch_id | int unsigned | no |  | FK → branches |
| department_id | int unsigned | yes |  | FK → departments |
| location_id | int unsigned | yes |  | FK → locations |
| asset_condition | enum('excellent','good','fair','damaged','unserviceable') | no | `good` |  |
| status | enum('available','allocated','under_maintenance','damaged','lost','disposed') | no | `available` |  |
| is_active | tinyint(1) | no | `1` |  |
| disposed_at | date | yes |  |  |
| disposal_reason | varchar(500) | yes |  |  |
| next_service_date | date | yes |  |  |
| created_by | int unsigned | yes |  | FK → users |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

Indexes: (category_id); (created_by); (department_id); (location_id); (supplier_id); (branch_id, status); (name); (purchase_date); (status, is_active); (warranty_expiry)

### asset_files

Pictures and documents of an asset.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| asset_id | int unsigned | no |  | FK → assets |
| kind | enum('image','document') | no |  |  |
| original_name | varchar(255) | no |  |  |
| stored_name | varchar(100) | no |  | UQ |
| mime_type | varchar(120) | no |  |  |
| size_bytes | int unsigned | no |  |  |
| uploaded_by | int unsigned | yes |  | FK → users |
| created_at | datetime | no |  |  |

Indexes: (asset_id); (uploaded_by)

### asset_history

What happened to an asset; only added to.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | bigint unsigned | no | auto number | PK |
| asset_id | int unsigned | no |  | FK → assets |
| event | varchar(50) | no |  |  |
| description | varchar(500) | no |  |  |
| reference_no | varchar(30) | yes |  |  |
| reference_link | varchar(60) | yes |  |  |
| user_id | int unsigned | yes |  | FK → users |
| created_at | datetime | no |  |  |

Indexes: (user_id); (asset_id, id); (created_at)

## Requests, allocation, returns and transfers

### equipment_requests

Employee asks for an asset or a category.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| request_no | varchar(30) | no |  | UQ |
| user_id | int unsigned | no |  | FK → users |
| branch_id | int unsigned | no |  | FK → branches |
| asset_id | int unsigned | yes |  | FK → assets |
| stock_item_id | int unsigned | yes |  | FK → stock_items |
| category_id | int unsigned | no |  | FK → categories |
| quantity | int unsigned | no | `1` |  |
| purpose | varchar(500) | no |  |  |
| needed_from | date | no |  |  |
| expected_return | date | yes |  |  |
| status | enum('submitted','under_review','approved','rejected','issued','cancelled') | no | `submitted` |  |
| reviewed_by | int unsigned | yes |  | FK → users |
| reviewed_at | datetime | yes |  |  |
| review_note | varchar(500) | yes |  |  |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

Indexes: (asset_id); (branch_id); (category_id); (reviewed_by); (stock_item_id); (status, branch_id); (user_id, status)<br>
Check: `(quantity > 0)`

### asset_allocations

Who holds which asset, now and in the past.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| allocation_no | varchar(30) | no |  | UQ |
| asset_id | int unsigned | yes |  | FK → assets |
| stock_item_id | int unsigned | yes |  | FK → stock_items |
| quantity | int unsigned | no | `1` |  |
| stock_transaction_id | bigint unsigned | yes |  | FK → stock_transactions |
| user_id | int unsigned | no |  | FK → users |
| branch_id | int unsigned | no |  | FK → branches |
| department_id | int unsigned | yes |  | FK → departments |
| request_id | int unsigned | yes |  | FK → equipment_requests, UQ |
| issued_by | int unsigned | no |  | FK → users |
| issued_at | datetime | no |  |  |
| expected_return | date | yes |  |  |
| condition_out | varchar(20) | yes |  |  |
| notes | varchar(500) | yes |  |  |
| status | enum('active','returned','issued') | no | `active` |  |
| returned_at | datetime | yes |  |  |
| active_asset_id | int unsigned | yes | calculated | UQ |

Indexes: (asset_id); (branch_id); (department_id); (issued_by); (stock_item_id); (stock_transaction_id); (issued_at); (user_id, status)<br>
Check: `((asset_id is null) <> (stock_item_id is null))`<br>
Check: `(quantity > 0)`

### asset_returns

Return and its inspection.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| return_no | varchar(30) | no |  | UQ |
| allocation_id | int unsigned | no |  | FK → asset_allocations |
| requested_by | int unsigned | no |  | FK → users |
| reason | varchar(500) | no |  |  |
| return_date | date | yes |  |  |
| status | enum('pending','further_inspection','approved','rejected') | no | `pending` |  |
| inspected_by | int unsigned | yes |  | FK → users |
| inspected_at | datetime | yes |  |  |
| condition_in | varchar(20) | yes |  |  |
| resulting_status | varchar(30) | yes |  |  |
| damage_description | varchar(1000) | yes |  |  |
| inspection_notes | varchar(500) | yes |  |  |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

Indexes: (allocation_id); (inspected_by); (requested_by); (return_date); (status)

### asset_transfers

Movement of an asset between branches.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| transfer_no | varchar(30) | no |  | UQ |
| asset_id | int unsigned | yes |  | FK → assets |
| stock_item_id | int unsigned | yes |  | FK → stock_items |
| quantity | int unsigned | no | `1` |  |
| from_branch_id | int unsigned | no |  | FK → branches |
| to_branch_id | int unsigned | no |  | FK → branches |
| to_department_id | int unsigned | yes |  | FK → departments |
| reason | varchar(500) | no |  |  |
| status | enum('requested','under_review','approved','dispatched','received','rejected','cancelled') | no | `requested` |  |
| requested_by | int unsigned | no |  | FK → users |
| reviewed_by | int unsigned | yes |  | FK → users |
| reviewed_at | datetime | yes |  |  |
| approved_by | int unsigned | yes |  | FK → users |
| approved_at | datetime | yes |  |  |
| dispatched_by | int unsigned | yes |  | FK → users |
| dispatched_at | datetime | yes |  |  |
| received_by | int unsigned | yes |  | FK → users |
| received_at | datetime | yes |  |  |
| decision_note | varchar(500) | yes |  |  |
| dispatch_note | varchar(500) | yes |  |  |
| receipt_note | varchar(500) | yes |  |  |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

Indexes: (approved_by); (to_department_id); (dispatched_by); (from_branch_id); (received_by); (requested_by); (reviewed_by); (to_branch_id); (asset_id, status); (status); (stock_item_id, status)<br>
Check: `((asset_id is null) <> (stock_item_id is null))`<br>
Check: `(quantity > 0)`

## Stock and purchasing

### stock_items

Articles counted by quantity.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| item_code | varchar(40) | no |  | UQ |
| name | varchar(150) | no |  | UQ |
| category_id | int unsigned | no |  | FK → categories |
| unit | varchar(20) | no | `pcs` |  |
| supplier_id | int unsigned | yes |  | FK → suppliers |
| description | varchar(500) | yes |  |  |
| is_active | tinyint(1) | no | `1` |  |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

Indexes: (category_id); (supplier_id)

### stock_levels

Current and minimum quantity per item and branch.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| stock_item_id | int unsigned | no |  | FK → stock_items |
| branch_id | int unsigned | no |  | FK → branches |
| quantity | int | no | `0` |  |
| min_quantity | int unsigned | no | `0` |  |
| updated_at | datetime | yes |  |  |
| low_notified_at | datetime | yes |  |  |

Unique together: (stock_item_id, branch_id)<br>
Indexes: (branch_id)<br>
Check: `(quantity >= 0)`

### stock_transactions

Every stock change, with quantity before and after.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | bigint unsigned | no | auto number | PK |
| transaction_no | varchar(30) | no |  | UQ |
| stock_item_id | int unsigned | no |  | FK → stock_items |
| branch_id | int unsigned | no |  | FK → branches |
| type | enum('receive','issue','adjust_in','adjust_out','transfer_out','transfer_in') | no |  |  |
| quantity | int unsigned | no |  |  |
| previous_quantity | int unsigned | yes |  |  |
| updated_quantity | int unsigned | yes |  |  |
| unit_cost | decimal(12,2) | yes |  |  |
| supplier_id | int unsigned | yes |  | FK → suppliers |
| delivery_id | int unsigned | yes |  | FK → deliveries |
| transfer_id | int unsigned | yes |  | FK → asset_transfers |
| issued_to | int unsigned | yes |  | FK → users |
| department_id | int unsigned | yes |  | FK → departments |
| reference_no | varchar(80) | yes |  |  |
| invoice_no | varchar(80) | yes |  |  |
| movement_date | date | yes |  |  |
| reason | varchar(500) | no |  |  |
| status | enum('pending','approved','rejected') | no | `pending` |  |
| created_by | int unsigned | no |  | FK → users |
| reviewed_by | int unsigned | yes |  | FK → users |
| reviewed_at | datetime | yes |  |  |
| review_note | varchar(500) | yes |  |  |
| transaction_date | datetime | no |  |  |

Indexes: (branch_id); (created_by); (delivery_id); (department_id); (issued_to); (reviewed_by); (supplier_id); (transfer_id); (transaction_date); (stock_item_id, branch_id, id); (type, status)<br>
Check: `(quantity > 0)`

### purchases

Orders to a supplier.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| purchase_no | varchar(30) | no |  | UQ |
| supplier_id | int unsigned | no |  | FK → suppliers |
| branch_id | int unsigned | no |  | FK → branches |
| order_date | date | no |  |  |
| reference_no | varchar(80) | yes |  |  |
| notes | varchar(500) | yes |  |  |
| status | enum('ordered','partially_received','received','cancelled') | no | `ordered` |  |
| created_by | int unsigned | no |  | FK → users |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

Indexes: (branch_id); (supplier_id); (created_by); (status)

### purchase_items

Lines of an order.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| purchase_id | int unsigned | no |  | FK → purchases |
| stock_item_id | int unsigned | no |  | FK → stock_items |
| quantity | int unsigned | no |  |  |
| received_quantity | int unsigned | no | `0` |  |
| unit_cost | decimal(12,2) | no | `0.00` |  |

Unique together: (purchase_id, stock_item_id)<br>
Indexes: (stock_item_id)<br>
Check: `(received_quantity <= quantity)`

### deliveries

Goods received for an order.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| delivery_no | varchar(30) | no |  | UQ |
| purchase_id | int unsigned | no |  | FK → purchases |
| delivery_note_no | varchar(80) | yes |  |  |
| invoice_no | varchar(80) | yes |  |  |
| delivered_on | date | no |  |  |
| notes | varchar(500) | yes |  |  |
| received_by | int unsigned | no |  | FK → users |
| created_at | datetime | no |  |  |

Indexes: (purchase_id); (received_by)

## Tickets

### ticket_categories

Groups for tickets.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| name | varchar(120) | no |  | UQ |
| description | varchar(255) | yes |  |  |
| is_active | tinyint(1) | no | `1` |  |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

### tickets

Support requests.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| ticket_no | varchar(30) | no |  | UQ |
| requester_id | int unsigned | no |  | FK → users |
| branch_id | int unsigned | no |  | FK → branches |
| department_id | int unsigned | yes |  | FK → departments |
| asset_id | int unsigned | yes |  | FK → assets |
| category_id | int unsigned | no |  | FK → ticket_categories |
| subject | varchar(200) | no |  |  |
| description | text | no |  |  |
| priority | enum('low','medium','high','critical') | no | `medium` |  |
| status | enum('submitted','under_review','assigned','in_progress','pending','resolved','closed','rejected','reopened') | no | `submitted` |  |
| waiting_for | varchar(20) | yes |  |  |
| technician_id | int unsigned | yes |  | FK → users |
| first_response_at | datetime | yes |  |  |
| response_due_at | datetime | yes |  |  |
| resolution_due_at | datetime | yes |  |  |
| due_at | datetime | yes |  |  |
| resolution | text | yes |  |  |
| resolved_at | datetime | yes |  |  |
| closed_at | datetime | yes |  |  |
| response_notified_for | datetime | yes |  |  |
| due_notified_for | datetime | yes |  |  |
| overdue_notified_for | datetime | yes |  |  |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

Indexes: (asset_id); (branch_id); (category_id); (department_id); (created_at); (due_at); (requester_id); (status, priority); (technician_id, status); (updated_at)

### ticket_assignments

Which technician was assigned, and when.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| ticket_id | int unsigned | no |  | FK → tickets |
| technician_id | int unsigned | no |  | FK → users |
| assigned_by | int unsigned | no |  | FK → users |
| note | varchar(500) | yes |  |  |
| due_at | datetime | yes |  |  |
| status | enum('assigned','accepted','reassigned','completed','cancelled') | no | `assigned` |  |
| assigned_at | datetime | no |  |  |
| accepted_at | datetime | yes |  |  |
| ended_at | datetime | yes |  |  |

Indexes: (assigned_by); (technician_id); (ticket_id, id)

### ticket_comments

Conversation and internal notes.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| ticket_id | int unsigned | no |  | FK → tickets |
| parent_id | int unsigned | yes |  | FK → ticket_comments |
| user_id | int unsigned | no |  | FK → users |
| body | text | no |  |  |
| is_internal | tinyint(1) | no | `0` |  |
| created_at | datetime | no |  |  |

Indexes: (parent_id); (user_id); (ticket_id, id)

### ticket_attachments

Files of a ticket or comment.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| ticket_id | int unsigned | no |  | FK → tickets |
| comment_id | int unsigned | yes |  | FK → ticket_comments |
| kind | enum('image','document') | no |  |  |
| original_name | varchar(255) | no |  |  |
| stored_name | varchar(100) | no |  | UQ |
| mime_type | varchar(120) | no |  |  |
| size_bytes | int unsigned | no |  |  |
| uploaded_by | int unsigned | yes |  | FK → users |
| created_at | datetime | no |  |  |

Indexes: (comment_id); (ticket_id); (uploaded_by)

### ticket_history

Every step, change of priority and due date; only added to.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | bigint unsigned | no | auto number | PK |
| ticket_id | int unsigned | no |  | FK → tickets |
| user_id | int unsigned | yes |  | FK → users |
| event | varchar(20) | no | `status` |  |
| from_status | varchar(20) | yes |  |  |
| to_status | varchar(20) | no |  |  |
| note | varchar(500) | yes |  |  |
| created_at | datetime | no |  |  |

Indexes: (user_id); (created_at); (ticket_id, id); (event, to_status, ticket_id, created_at)

### ticket_feedback

Ratings; withdrawn ones stay.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| ticket_id | int unsigned | no |  | FK → tickets |
| user_id | int unsigned | no |  | FK → users |
| technician_id | int unsigned | yes |  | FK → users |
| rating | tinyint unsigned | no |  |  |
| scale | tinyint unsigned | no | `5` |  |
| comment | varchar(500) | yes |  |  |
| created_at | datetime | no |  |  |
| withdrawn_at | datetime | yes |  |  |
| withdrawn_by | int unsigned | yes |  | FK → users |
| withdraw_reason | varchar(255) | yes |  |  |
| active_ticket_id | int unsigned | yes | calculated | UQ |

Indexes: (technician_id); (user_id); (withdrawn_by); (created_at); (ticket_id)<br>
Check: `(rating between 1 and scale)`

### ticket_sla_policies

Targets of each priority; empty means no target.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| priority | enum('low','medium','high','critical') | no |  | UQ |
| description | varchar(255) | yes |  |  |
| response_hours | decimal(6,1) | yes |  |  |
| resolution_hours | decimal(6,1) | yes |  |  |
| updated_by | int unsigned | yes |  | FK → users |
| updated_at | datetime | yes |  |  |

Indexes: (updated_by)<br>
Check: `(((response_hours is null) or (response_hours > 0)) and ((resolution_hours is null) or (resolution_hours > 0)))`

### ticket_status_transitions

Allowed status steps and who may take them.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| from_status | varchar(20) | no |  |  |
| to_status | varchar(20) | no |  |  |
| by_manager | tinyint(1) | no | `0` |  |
| by_technician | tinyint(1) | no | `0` |  |
| by_requester | tinyint(1) | no | `0` |  |
| note_required | tinyint(1) | no | `0` |  |
| is_active | tinyint(1) | no | `1` |  |
| updated_by | int unsigned | yes |  | FK → users |
| updated_at | datetime | yes |  |  |

Unique together: (from_status, to_status)<br>
Indexes: (updated_by)

## Maintenance

### maintenance_requests

What employees ask for, and the decision.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| request_no | varchar(30) | no |  | UQ |
| asset_id | int unsigned | no |  | FK → assets |
| branch_id | int unsigned | no |  | FK → branches |
| department_id | int unsigned | yes |  | FK → departments |
| ticket_id | int unsigned | yes |  | FK → tickets |
| inspection_id | int unsigned | yes |  | FK → maintenance_inspections |
| requester_id | int unsigned | no |  | FK → users |
| maintenance_type | enum('preventive','corrective','emergency','inspection') | no | `corrective` |  |
| priority | enum('low','medium','high','critical') | no | `medium` |  |
| problem_description | text | no |  |  |
| requested_date | date | yes |  |  |
| status | enum('submitted','under_review','approved','rejected','scheduled','in_progress','completed','cancelled') | no | `submitted` |  |
| reviewed_by | int unsigned | yes |  | FK → users |
| reviewed_at | datetime | yes |  |  |
| review_note | varchar(500) | yes |  |  |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

Indexes: (department_id); (inspection_id); (requester_id); (reviewed_by); (ticket_id); (asset_id, status); (branch_id, status); (status, created_at)

### maintenance_schedules

Repeating maintenance of an asset.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| schedule_no | varchar(30) | no |  | UQ |
| asset_id | int unsigned | no |  | FK → assets |
| title | varchar(150) | no |  |  |
| description | text | yes |  |  |
| maintenance_type | enum('preventive','inspection') | no | `preventive` |  |
| priority | enum('low','medium','high','critical') | no | `medium` |  |
| recurrence | enum('once','daily','weekly','monthly','quarterly','half_yearly','yearly','custom') | no | `custom` |  |
| interval_days | smallint unsigned | yes |  |  |
| start_date | date | no |  |  |
| end_date | date | yes |  |  |
| next_due_date | date | yes |  |  |
| start_time | time | yes |  |  |
| end_time | time | yes |  |  |
| technician_id | int unsigned | yes |  | FK → users |
| template_id | int unsigned | yes |  | FK → maintenance_checklist_templates |
| instructions | varchar(1000) | yes |  |  |
| status | enum('active','paused','completed','cancelled') | no | `active` |  |
| created_by | int unsigned | no |  | FK → users |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

Indexes: (asset_id); (technician_id); (template_id); (created_by); (status, next_due_date)

### maintenance_records

One maintenance job, with its completion report.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| maintenance_no | varchar(30) | no |  | UQ |
| asset_id | int unsigned | no |  | FK → assets |
| branch_id | int unsigned | no |  | FK → branches |
| ticket_id | int unsigned | yes |  | FK → tickets |
| request_id | int unsigned | yes |  | FK → maintenance_requests, UQ |
| schedule_id | int unsigned | yes |  | FK → maintenance_schedules |
| occurrence_date | date | yes |  |  |
| maintenance_type | enum('preventive','corrective','emergency','inspection') | no |  |  |
| priority | enum('low','medium','high','critical') | no | `medium` |  |
| problem_description | text | no |  |  |
| technician_id | int unsigned | yes |  | FK → users |
| scheduled_date | date | yes |  |  |
| start_time | time | yes |  |  |
| end_time | time | yes |  |  |
| expected_completion | date | yes |  |  |
| started_at | datetime | yes |  |  |
| completed_at | datetime | yes |  |  |
| condition_before | varchar(20) | yes |  |  |
| diagnosis | text | yes |  |  |
| work_performed | text | yes |  |  |
| labour_details | varchar(1000) | yes |  |  |
| inspection_details | text | yes |  |  |
| recommendations | text | yes |  |  |
| result | enum('repaired','serviced','no_fault_found','not_repairable') | yes |  |  |
| condition_after | varchar(20) | yes |  |  |
| next_service_date | date | yes |  |  |
| submitted_by | int unsigned | yes |  | FK → users |
| submitted_at | datetime | yes |  |  |
| verified_by | int unsigned | yes |  | FK → users |
| verified_at | datetime | yes |  |  |
| verification_note | varchar(500) | yes |  |  |
| status | enum('requested','scheduled','in_progress','pending','on_hold','awaiting_approval','completed','cancelled') | no | `requested` |  |
| reminded_at | datetime | yes |  |  |
| overdue_notified_at | datetime | yes |  |  |
| requested_by | int unsigned | no |  | FK → users |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

Unique together: (schedule_id, occurrence_date)<br>
Indexes: (branch_id); (requested_by); (submitted_by); (ticket_id); (verified_by); (asset_id, status); (completed_at); (status, scheduled_date); (technician_id, status); (maintenance_type, status)

### maintenance_assignments

Which technician was assigned, and when.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| maintenance_id | int unsigned | no |  | FK → maintenance_records |
| technician_id | int unsigned | no |  | FK → users |
| assigned_by | int unsigned | yes |  | FK → users |
| instructions | varchar(1000) | yes |  |  |
| expected_completion | date | yes |  |  |
| status | enum('assigned','accepted','reassigned','completed','cancelled') | no | `assigned` |  |
| assigned_at | datetime | no |  |  |
| accepted_at | datetime | yes |  |  |
| ended_at | datetime | yes |  |  |
| open_maintenance_id | int unsigned | yes | calculated | UQ |

Indexes: (maintenance_id); (assigned_by); (technician_id, status)

### maintenance_work_orders

Written order for a job.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| work_order_no | varchar(30) | no |  | UQ |
| maintenance_id | int unsigned | no |  | FK → maintenance_records, UQ |
| instructions | text | no |  |  |
| required_parts | text | yes |  |  |
| status | enum('created','approved','assigned','in_progress','on_hold','completed','cancelled') | no | `created` |  |
| approved_by | int unsigned | yes |  | FK → users |
| approved_at | datetime | yes |  |  |
| created_by | int unsigned | no |  | FK → users |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

Indexes: (approved_by); (created_by); (status)

### maintenance_checklist_templates

Checklists that can be reused.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| name | varchar(150) | no |  | UQ |
| category_id | int unsigned | yes |  | FK → categories |
| instructions | varchar(1000) | yes |  |  |
| is_example | tinyint(1) | no | `0` |  |
| is_active | tinyint(1) | no | `1` |  |
| created_by | int unsigned | yes |  | FK → users |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

Indexes: (category_id); (created_by)

### maintenance_checklist_items

Questions of a template.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| template_id | int unsigned | no |  | FK → maintenance_checklist_templates |
| position | smallint unsigned | no |  |  |
| question | varchar(255) | no |  |  |
| instructions | varchar(500) | yes |  |  |

Unique together: (template_id, position)

### maintenance_inspections

One inspection of a job.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| inspection_no | varchar(30) | no |  | UQ |
| maintenance_id | int unsigned | no |  | FK → maintenance_records |
| template_id | int unsigned | yes |  | FK → maintenance_checklist_templates |
| title | varchar(150) | no |  |  |
| instructions | varchar(1000) | yes |  |  |
| outcome | enum('pass','requires_attention','fail') | yes |  |  |
| notes | text | yes |  |  |
| inspector_id | int unsigned | yes |  | FK → users |
| completed_at | datetime | yes |  |  |
| follow_up_ticket_id | int unsigned | yes |  | FK → tickets |
| created_by | int unsigned | yes |  | FK → users |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

Indexes: (inspector_id); (maintenance_id); (template_id); (follow_up_ticket_id); (created_by); (outcome, completed_at)

### maintenance_inspection_results

Questions and answers of an inspection.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| inspection_id | int unsigned | no |  | FK → maintenance_inspections |
| position | smallint unsigned | no | `1` |  |
| question | varchar(255) | no |  |  |
| instructions | varchar(500) | yes |  |  |
| outcome | enum('pass','fail','requires_attention','not_applicable') | yes |  |  |
| note | varchar(500) | yes |  |  |
| recorded_by | int unsigned | yes |  | FK → users |
| recorded_at | datetime | yes |  |  |

Unique together: (inspection_id, position)<br>
Indexes: (recorded_by)

### spare_part_usages

Parts used, from stock or bought directly.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| maintenance_id | int unsigned | no |  | FK → maintenance_records |
| stock_item_id | int unsigned | yes |  | FK → stock_items |
| stock_transaction_id | bigint unsigned | yes |  | FK → stock_transactions |
| part_name | varchar(150) | no |  |  |
| description | varchar(255) | yes |  |  |
| quantity | int unsigned | no |  |  |
| unit_cost | decimal(12,2) | no | `0.00` |  |
| used_on | date | no |  |  |
| request_key | char(32) | yes |  | UQ |
| recorded_by | int unsigned | no |  | FK → users |
| created_at | datetime | no |  |  |
| voided_at | datetime | yes |  |  |
| voided_by | int unsigned | yes |  | FK → users |
| void_reason | varchar(255) | yes |  |  |
| return_transaction_id | bigint unsigned | yes |  | FK → stock_transactions |

Indexes: (stock_item_id); (maintenance_id); (return_transaction_id); (stock_transaction_id); (recorded_by); (voided_by); (used_on)

### maintenance_expenses

Labour, services, transport and other cost.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| maintenance_id | int unsigned | no |  | FK → maintenance_records |
| category | enum('spare_parts','labour','external_service','transport','other') | no |  |  |
| description | varchar(255) | no |  |  |
| quantity | decimal(10,2) | no | `1.00` |  |
| unit_cost | decimal(12,2) | no |  |  |
| total | decimal(16,2) | yes | calculated |  |
| expense_date | date | no |  |  |
| status | enum('draft','approved','void') | no | `draft` |  |
| void_reason | varchar(255) | yes |  |  |
| recorded_by | int unsigned | no |  | FK → users |
| created_at | datetime | yes |  |  |
| updated_at | datetime | yes |  |  |

Indexes: (maintenance_id); (recorded_by); (expense_date, category)<br>
Check: `((quantity > 0) and (unit_cost >= 0))`

### maintenance_history

Every step of requests, jobs and schedules; only added to.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | bigint unsigned | no | auto number | PK |
| maintenance_id | int unsigned | yes |  | FK → maintenance_records |
| request_id | int unsigned | yes |  | FK → maintenance_requests |
| schedule_id | int unsigned | yes |  | FK → maintenance_schedules |
| user_id | int unsigned | yes |  | FK → users |
| event | varchar(20) | no | `status` |  |
| from_status | varchar(20) | yes |  |  |
| to_status | varchar(20) | yes |  |  |
| note | varchar(1000) | yes |  |  |
| details | json | yes |  |  |
| created_at | datetime | no |  |  |

Indexes: (request_id); (schedule_id); (maintenance_id); (user_id); (created_at)

### maintenance_attachments

Pictures, documents and invoices.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| maintenance_id | int unsigned | yes |  | FK → maintenance_records |
| request_id | int unsigned | yes |  | FK → maintenance_requests |
| expense_id | int unsigned | yes |  | FK → maintenance_expenses |
| kind | enum('image','document') | no |  |  |
| original_name | varchar(255) | no |  |  |
| stored_name | varchar(100) | no |  | UQ |
| mime_type | varchar(120) | no |  |  |
| size_bytes | int unsigned | no |  |  |
| uploaded_by | int unsigned | yes |  | FK → users |
| created_at | datetime | no |  |  |

Indexes: (expense_id); (request_id); (maintenance_id); (uploaded_by)

## System

### notifications

Messages for one user, with e-mail status.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | bigint unsigned | no | auto number | PK |
| user_id | int unsigned | no |  | FK → users (cascade) |
| type | varchar(50) | no |  |  |
| category | enum('inventory','tickets','maintenance','account','system') | no | `system` |  |
| title | varchar(150) | no |  |  |
| message | varchar(500) | no |  |  |
| link | varchar(200) | yes |  |  |
| event_key | varchar(120) | yes |  |  |
| email_status | enum('none','queued','sent','failed') | no | `none` |  |
| email_attempts | tinyint unsigned | no | `0` |  |
| email_next_at | datetime | yes |  |  |
| push_status | enum('none','queued','sent','failed') | no | `none` |  |
| push_attempts | tinyint unsigned | no | `0` |  |
| push_next_at | datetime | yes |  |  |
| read_at | datetime | yes |  |  |
| archived_at | datetime | yes |  |  |
| created_at | datetime | no |  |  |

Unique together: (user_id, event_key)<br>
Indexes: (created_at); (email_status, email_next_at); (push_status, push_next_at); (user_id, archived_at, id); (user_id, read_at, id)

### mobile_devices

Phones that are signed in to the mobile application.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | int unsigned | no | auto number | PK |
| user_id | int unsigned | no |  | FK → users (cascade) |
| selector | char(24) | no |  | UQ |
| token_hash | char(64) | no |  |  |
| device_name | varchar(100) | no |  |  |
| platform | enum('android','ios') | no |  |  |
| app_version | varchar(30) | yes |  |  |
| push_token | varchar(512) | yes |  | UQ |
| last_used_at | datetime | no |  |  |
| last_ip | varchar(45) | yes |  |  |
| expires_at | datetime | no |  |  |
| created_at | datetime | no |  |  |

Indexes: (expires_at)

### notification_preferences

Who does not want e-mail for a category.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| user_id | int unsigned | no |  | PK, FK → users (cascade) |
| category | enum('inventory','tickets','maintenance','account','system') | no |  | PK |
| email | tinyint(1) | no | `1` |  |
| updated_at | datetime | no |  |  |

Primary key: (user_id, category)

### notification_templates

E-mail texts changed by AAIB.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| slug | varchar(50) | no |  | PK |
| subject | varchar(200) | no |  |  |
| body | text | no |  |  |
| updated_by | int unsigned | yes |  | FK → users |
| updated_at | datetime | no |  |  |

Indexes: (updated_by)

### notification_logs

Result of every e-mail.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | bigint unsigned | no | auto number | PK |
| notification_id | bigint unsigned | yes |  | FK → notifications |
| user_id | int unsigned | yes |  | FK → users |
| recipient | varchar(150) | no |  |  |
| template | varchar(50) | no |  |  |
| subject | varchar(200) | no |  |  |
| status | enum('sent','failed') | no |  |  |
| error | varchar(500) | yes |  |  |
| created_at | datetime | no |  |  |

Indexes: (notification_id); (user_id); (created_at); (status, created_at)

### scheduled_notification_logs

Runs of the automatic jobs.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | bigint unsigned | no | auto number | PK |
| job | varchar(40) | no |  |  |
| source | enum('scheduler','manual') | no | `scheduler` |  |
| started_at | datetime | no |  |  |
| finished_at | datetime | yes |  |  |
| status | enum('running','completed','failed') | no | `running` |  |
| items | int unsigned | no | `0` |  |
| runs | int unsigned | no | `1` |  |
| message | varchar(500) | yes |  |  |

Indexes: (job, id); (started_at)

### report_export_logs

Who exported or printed which report.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | bigint unsigned | no | auto number | PK |
| user_id | int unsigned | no |  | FK → users |
| report_key | varchar(60) | no |  |  |
| title | varchar(150) | no |  |  |
| format | enum('pdf','excel','csv','print') | no |  |  |
| criteria | varchar(500) | no |  |  |
| row_count | int unsigned | no |  |  |
| ip_address | varchar(45) | yes |  |  |
| created_at | datetime | no |  |  |

Indexes: (user_id); (created_at); (report_key, created_at)

### audit_logs

Who changed what, with old and new values.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| id | bigint unsigned | no | auto number | PK |
| user_id | int unsigned | yes |  | FK → users |
| action | varchar(60) | no |  |  |
| module | varchar(50) | no |  |  |
| record_type | varchar(40) | yes |  |  |
| record_id | bigint unsigned | yes |  |  |
| description | varchar(255) | yes |  |  |
| old_values | json | yes |  |  |
| new_values | json | yes |  |  |
| ip_address | varchar(45) | yes |  |  |
| created_at | datetime | no |  |  |

Indexes: (action); (created_at); (module, record_id); (record_type, record_id); (user_id, created_at)

### system_settings

Settings changed in the application.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| setting_key | varchar(60) | no |  | PK |
| setting_value | text | yes |  |  |
| updated_by | int unsigned | yes |  | FK → users |
| updated_at | datetime | yes |  |  |

Indexes: (updated_by)

### number_sequences

Last used number for each reference.

| Column | Type | Null | Default | Key |
|---|---|---|---|---|
| name | varchar(40) | no |  | PK |
| last_number | int unsigned | no |  |  |
