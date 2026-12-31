# Final acceptance checklist

State: 31 December 2026, after the division into frontend and backend. "Verified" means that it was really carried out, not only that code exists. Where: **T** = automated test, **B** = in a browser, **L** = in the
installed development system, **P** = in the production containers on this computer. Details: [TEST_REPORT.md](TEST_REPORT.md).

**The system is not declared ready for production.** The items in "Still open" need decisions and actions by AAIB.

## 1. Checklist

| # | Item | State | Where |
|---|---|---|---|
| 1 | CodeIgniter 4 runs as REST API, pages come from Nginx | Verified | L, P |
| 2 | Docker containers run | Verified | L, P |
| 3 | MySQL connects | Verified | L, P (`/api/health`) |
| 4 | Migrations run, also as an upgrade with existing data | Verified | T, L, P |
| 5 | Authentication | Verified | T, B |
| 6 | Roles and permissions | Verified | T, B |
| 7 | User management | Verified | T |
| 8 | Inventory | Verified | T, B |
| 9 | Stock | Verified | T, B |
| 10 | Allocation and returns | Verified | T, B |
| 11 | Branch transfers | Verified, after correction | T, B |
| 12 | Tickets | Verified | T, B |
| 13 | Ticket assignment | Verified | T, B |
| 14 | Maintenance | Verified | T, B |
| 15 | Spare parts | Verified | T, B |
| 16 | Notifications in the application | Verified | T, B |
| 17 | E-mail | **Partly:** verified with a local test mail server. The mail server of AAIB is not known yet | P |
| 18 | Dashboards show right figures | Verified against the database | T |
| 19 | Reports | Verified, all 68 | T |
| 20 | PDF and Excel | Verified, after correction for long lists | T, B |
| 21 | Audit log | Verified | T |
| 22 | Search and filters | Verified | T, B |
| 23 | Secure uploads | Verified | T, P |
| 24 | Restrictions by role and branch | Verified | T |
| 25 | Responsive pages | Verified in Chrome and Edge at four widths, in Firefox at one; not on real phones | B |
| 26 | Backups can be restored | Verified; on an empty system before the division only | T, L, P |
| 27 | Documentation | Complete; links and diagrams checked | – |
| 28 | Production configuration prepared | Verified on this computer; **not on a real server** | P |

## 2. Still open

| What | Who |
|---|---|
| Choose server, domain name and where data may be stored | AAIB |
| Install on the server and go through the [checklist](DEPLOYMENT.md#5-checklist-after-the-installation) | Technical contact |
| Mail account for sending | AAIB |
| Acceptance test by users, with signatures: [UAT_PLAN.md](UAT_PLAN.md) | AAIB |
| Answer the questions in [ARCHITECTURE.md](ARCHITECTURE.md#questions-for-aaib) | AAIB |
| Independent security test | AAIB |
| Merge the tested version into `main` on GitHub: [DEVELOPMENT-GUIDELINES.md](DEVELOPMENT-GUIDELINES.md) | Project team |

## Known limitations

| Limitation | Effect or way around |
|---|---|
| No import of existing assets | They are entered one by one |
| The mobile application reads QR codes and barcodes that hold the asset number or serial number, but the system does not print labels | Labels have to be made with another program |
| No depreciation, no sheets for counting stock | Not part of the requirements so far |
| English only | – |
| One role for each person | Create a combined role |
| No second factor at sign-in, no virus scan | See [SECURITY_AUDIT.md](SECURITY_AUDIT.md#3-remaining-risks) |
| Selection lists contain every asset | Inconvenient beyond some thousand assets |
| A PDF holds up to 1,000 rows, about 500 with many columns, a print 2,000, Excel 20,000, CSV 100,000 | Use a filter or CSV |
| Targets of tickets also run while a ticket is on hold | – |
| Pages do not update by themselves, except the bell | Load the page again |
| Up to one day of work can be lost after a disk failure | Shorter backup interval |
| One server | If it stops, the system stops |
| Not tested: many people over a long time, Safari, real phones | Trial in one branch first |

## 3. Approval

To be filled in by AAIB only.

| Role | Name | Decision | Date, signature |
|---|---|---|---|
| Project team | | | |
| Technical contact of AAIB | | | |
| Management of AAIB | | | |
