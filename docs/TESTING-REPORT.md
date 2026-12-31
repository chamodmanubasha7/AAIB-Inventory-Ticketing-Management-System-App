# Testing report: mobile application and whole system

Made on 31 December 2026 on the development computer, with synthetic data in an own database. Every row was really executed; what was not is listed at the end.
Test cases of the web application and the backend: [TEST_REPORT.md](TEST_REPORT.md). How to run tests: [TESTING.md](TESTING.md), [MOBILE-SETUP.md](MOBILE-SETUP.md#4-tests).

## 1. Backend

| Check | Result |
|---|---|
| Existing 21 test classes before any change | 169 tests passed |
| All 22 classes after the changes, five side by side | 180 tests passed |
| New class `MobileTest`: sign-in with token, wrong password, blocked attempts, rights of the owner only, CSRF still needed without a token, sign-out, list of phones, new password, scanned codes, push messages, refused push messages, phone that changes hands | 11 tests passed, 112 checks |
| Migration 12 on an existing database; `/api/v1/` over Nginx; browser sign-in without a CSRF token refused | Passed |
| `composer audit` | No known faults in packages |
| Production compose file with the new secret | Valid; the containers were not started again |

Found and corrected on the way: `/api/v1/` first answered 500 because of the order of two lines in the Nginx settings.

## 2. Mobile application without a phone

The application has the pages of the website since the second version of 31 December. All rows were done with that version.

| Check | Result |
|---|---|
| `flutter analyze` | No issues |
| `flutter test`: address rules of a release, reading of API values, closed pages, token handling, sign-in and sign-out, lost connection, withdrawn token, temporary password, menu, filters, forms with messages of the server, empty and error states, double font size, file rules | 21 tests passed |
| Menu and addresses compared with `sidebar.html` and `routes.js` of the website | The same; only the two print pages are left out |
| **Every page** opened as super administrator on the width of a phone (more than 100: lists, forms, records, all reports), with real data | All opened, nothing too wide |
| Every entry of the menu for each of the other six roles | All opened |
| **Employee**, complete way against the real API: ticket with equipment, comment, unknown and known code, request and cancel, maintenance request, return, notifications, sign out | Passed |
| **Technician**: accept, start, progress, checklist, spare part from stock, completion report, ticket accepted and started | Passed |
| **Inventory officer**: new asset, purchase with delivery, issue of an approved request | Passed |
| Somebody else's job and the list of employees opened by address | Refused by the server |

Found and corrected on the way: the back button of the phone left the application while the menu was open; pulling down a form threw away what was typed; the buttons for files could not be reached one by one with a screen reader.

## 3. Android

On the emulator with Android 16 (API 36), against the real API on the same computer. Rows marked * were done with the first version; that part of the application did not change, or only its look.

| Check | Result |
|---|---|
| Build, install and start: debug and release | Passed |
| All 13 ways of section 2 on the phone. After that only four small details were changed (pull down, screen reader, keyboard, width of a table column); the ways of employee, technician and officer were repeated on the computer | Passed |
| List of assets saved as PDF: the phone asks where to save it | Passed |
| Pages looked at beside the website: sign-in, menu, dashboard, assets, tickets, calendar, stock, roles, settings, employees | Same look |
| Sign-in is still there after the application was closed and started again * | Passed |
| Camera permission is asked for only when the scanner opens * | Passed |
| **QR code** held in front of the emulated camera * | Read; the right equipment was shown |
| Number typed in, then *Report a problem*: the equipment is filled in * | Passed |
| **Photo** taken with the emulated camera and sent with a ticket | Stored on the server and shown in the ticket |
| No network at the start * | Clear message; *Try again* works once the network is back |
| Text size 1.8 on the start page and the ticket list * | Readable, nothing cut off except the number at the bell, which was corrected |
| Sign out * | Back to the sign-in page; the access of the phone is deleted on the server |
| Notification channel | Created |
| Release without a signing key * | Unsigned, cannot be installed |
| Release without an `https` address (signed for the test with a throw-away key) * | Refuses to work and says why |
| Release settings: no unencrypted traffic, no backup of the data, only the permissions for internet, camera and notifications besides those of the libraries * | Confirmed in the finished file |

## 4. Not tested

- **Push messages to a real phone.** The sending is tested with a simulated Firebase; a Firebase project does not exist yet
- **A real camera.** Scanning and photos were tested with the camera of the emulator, which shows a drawn room
- A real phone, other Android versions than the one named above, tablets
- iOS: the source is prepared, but was never compiled
- A signed release, because the signing key and the address of the server do not exist yet
- Screen readers with real users; work by employees of AAIB: [UAT_PLAN.md](UAT_PLAN.md)
- An independent security test
