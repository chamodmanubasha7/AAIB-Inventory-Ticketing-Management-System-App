# Database: ER diagram

The main tables on one page. Diagrams for each area and the business rules: [DATABASE.md](DATABASE.md). Every table and column with the complete diagram: [DATA_DICTIONARY.md](DATA_DICTIONARY.md).

```mermaid
erDiagram
    roles ||--o{ users : has
    roles ||--o{ role_permissions : allows
    permissions ||--o{ role_permissions : "is given by"
    branches ||--o{ users : employs
    users ||--o{ mobile_devices : "signed in on"
    branches ||--o{ assets : keeps
    categories ||--o{ assets : groups
    suppliers |o--o{ assets : delivered
    assets ||--o{ asset_history : records
    categories ||--o{ stock_items : groups
    stock_items ||--o{ stock_levels : "quantity per branch"
    branches ||--o{ stock_levels : has
    stock_items ||--o{ stock_transactions : moved
    users ||--o{ equipment_requests : asks
    equipment_requests |o--o{ allocations : "leads to"
    assets |o--o{ allocations : "issued as"
    users ||--o{ allocations : receives
    users ||--o{ tickets : reports
    assets |o--o{ tickets : concerns
    tickets ||--o{ ticket_comments : has
    tickets ||--o{ ticket_history : records
    assets ||--o{ maintenance_records : "repaired in"
    tickets |o--o{ maintenance_records : "may cause"
    maintenance_records ||--o{ spare_part_usages : uses
    stock_items |o--o{ spare_part_usages : "taken from"
    users ||--o{ notifications : receives
    users |o--o{ audit_logs : did
```

`||` one, `|o` none or one, `o{` any number. The migrations in `backend/app/Database/Migrations` are the source. The mobile application added migration `000012`: the table `mobile_devices` and the columns `push_*` in `notifications`.
