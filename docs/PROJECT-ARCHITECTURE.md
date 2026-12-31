# Project architecture

One page about the whole system. Details of web, backend, business rules and roles: [ARCHITECTURE.md](ARCHITECTURE.md).

```mermaid
flowchart LR
    B["Browser: frontend/"] -->|"session cookie, CSRF token"| N["Nginx"]
    M["Phone: mobile/"] -->|"/api/v1/, token"| N
    N -->|"/api/"| A["backend/: CodeIgniter 4, REST API"]
    A --> D[("MySQL")]
    A --> U["Uploaded files, private"]
    A -->|"scheduler, queue"| S["SMTP server"]
    A -->|"scheduler, queue"| F["Firebase Cloud Messaging"]
    F --> M
```

| Part | Folder | Technology | Task |
|---|---|---|---|
| Web application | `frontend/` | HTML, CSS, Bootstrap 5, JavaScript, Chart.js | All functions, administration, reports |
| Mobile application | `mobile/` | Flutter, Riverpod, Dio, GoRouter | The same functions on the phone; scanner, camera, push messages |
| Backend | `backend/` | PHP 8.4, CodeIgniter 4 | Business rules, permissions, files, jobs |
| Database | Docker volume | MySQL 8.4 | The only place where data is kept |
| Containers | `docker/`, `docker-compose*.yml` | Docker, Nginx | Development and production |

**One API, one set of rules.** Web and mobile call the same endpoints. Neither has a database password. Both hide what a role cannot use, but the backend checks every request again: signed in, permission, and this record.

## Mobile application

It is the website as a phone application: the same menu, pages, addresses, texts, colours, font and icons, drawn with Flutter instead of HTML.

```
mobile/lib/
├── main.dart, router.dart   Start; who may see which address
├── site/                    The pages of the website
│   ├── menu.dart            The menu (frontend/components/sidebar.html)
│   ├── routes.dart          Address → page and data (frontend/assets/js/routes.js)
│   ├── page.dart            The frame: loads the data, bar at the top, reload, messages
│   ├── ui.dart, form.dart, filters.dart, chart.dart   Tables, panels, forms, filters, charts
│   └── pages/               One file for each area (frontend/pages/)
├── screens/                 What only the phone has: sign-in pages, scanner
├── core/                    Settings, API client, token store, colours, texts
├── providers/, repositories/, models/   Sign-in and session (Riverpod)
└── services/                Push messages
```

A page is a function: it gets the data of its address and gives back its content, as the page modules of the website do. Forms send the same fields to the same addresses. Which buttons a record shows comes from the server (`allow`, `next`), so the workflow is not repeated.
After every change the open pages read their data again. Nothing but the token is stored on the phone; without a connection the application says so and keeps the sign-in.

**A change to a page of the website** needs the same change in `mobile/lib/site/pages/`. `flutter test` compares the menu and the addresses with the files of the website and fails when one is missing.
Not taken over: the two pages made for a printer. Reports are saved as PDF or Excel instead; work orders are printed from the website.

## A push message

1. An event, for example "ticket assigned", creates a row in `notifications`, as before. If the person uses a phone with push messages, the row is queued (`push_status`).
2. The scheduler of the backend sends the queue to Firebase every minute and repeats failures later. A phone that Firebase no longer knows is taken off.
3. A tap opens the record. The messages pass through Google, so the text of internal notes is left out.

Without a Firebase key all this is switched off, and the list of notifications still works.
