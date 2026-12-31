# Working together on frontend, backend and mobile application

For the developers of the project. The goal: all work at the same time, and nobody overwrites the work of the other.

Frontend developer? Begin with the short page [FRONTEND-GUIDE.md](FRONTEND-GUIDE.md).

## Who does what

| | Frontend developer | Backend developer |
|---|---|---|
| **Branch** | `feature/frontend-design` | `feature/backend-development` |
| **Own folders** | `frontend/` | `backend/`, `docker/`, `docker-compose*.yml` |
| **Work** | Design, pages, forms, tables, menus, small screens, use of the API | API, database and migrations, sign-in, roles, business rules, Docker, joining both parts |
| **Does not touch** | `backend/`, `docker/` | Design and pages in `frontend/` |

### Rules for the frontend

- Change only files in `frontend/`, unless you agreed otherwise.
- Talk to the backend only through `frontend/assets/js/api.js`. The base address `API_BASE_URL` is set there and nowhere else.
- Follow [API-CONTRACT.md](API-CONTRACT.md). Something is missing? Ask for it; do not invent an address or a field.
- Never connect to MySQL, and never write a password or key into a file. Everybody can read the files of the frontend.
- Do not repeat business rules in JavaScript. The backend decides what is allowed; the page shows its message.
- Hiding a button is not protection. The backend checks every permission itself.

### Mobile application

Branch `feature/mobile-app`, own folder `mobile/`. The rules for the frontend apply here too: only the API, no invented fields, no business rules, no passwords in files. How to start: [MOBILE-SETUP.md](MOBILE-SETUP.md).
A change of an endpoint also changes the phones that have an older version of the application: only add fields, or agree on `/api/v2/`.

### Rules for the backend

- Keep the REST API in CodeIgniter 4, with route, permission and validation for each endpoint.
- Change the database only through a new migration. Never change a migration that others have already run.
- Sign-in, roles and business rules live here, in the services.
- Add or change a test for each change, and update [API-CONTRACT.md](API-CONTRACT.md) in the same pull request.
- Do not change styles or pages without the frontend developer.

### Talk to each other before changing

| File | Why |
|---|---|
| `docs/API-CONTRACT.md` | Both sides depend on it |
| `frontend/assets/js/api.js`, `auth.js`, `router.js`, `routes.js`, `forms.js` | Sign-in, CSRF token, addresses of pages and sending of forms |
| `docker/nginx/*` | Address of the API and security rules for the browser |
| `docker-compose.yml`, `.env.example`, `.gitignore`, `README.md` | Used by both |

## First start (both developers)

Needs [Git](https://git-scm.com/download/win) and [Docker Desktop](https://www.docker.com/products/docker-desktop/). In PowerShell:

```powershell
git clone https://github.com/chamodmanubasha7/AAIB-Inventory-Ticketing-Management-System-App.git
cd AAIB-Inventory-Ticketing-Management-System-App
git switch feature/frontend-design          # backend developer: feature/backend-development

git config user.name  "Your Name"
git config user.email "the e-mail address of your GitHub account"

powershell -ExecutionPolicy Bypass -File docker\setup.ps1
docker compose up -d --build
docker compose exec backend php spark migrate
docker compose exec backend php spark db:seed InitialSeeder
docker compose exec backend php spark db:seed DemoSeeder
```

Open <http://localhost:8080>. `DemoSeeder` creates one test account for each role: [INSTALLATION.md](INSTALLATION.md#test-accounts-never-for-real-use). Everybody has their own database; it is not shared.

To push, the frontend developer must be invited once by the owner of the repository: *Settings* → *Collaborators* → *Add people*.

## Every day

**1. In the morning, get what is new.** Save your own work first (`git status` must be clean):

```powershell
git switch feature/frontend-design          # or feature/backend-development
git pull
git fetch origin
git merge origin/develop
docker compose up -d --build
docker compose exec backend php spark migrate
```

**2. Save your work in small steps:**

```powershell
git status
git add frontend                            # backend developer: git add backend docs
git commit -m "feat: new layout of the asset list"
git push
```

Naming only your own folder after `git add` keeps files of the other part out of your commit.

| Start of the message | For |
|---|---|
| `feat:` | Something new |
| `fix:` | A correction |
| `style:` | Appearance only |
| `docs:` | Documentation |
| `test:` | Tests |
| `chore:` | Settings, Docker, packages |

## Branches and pull requests

```mermaid
flowchart LR
    F[feature/frontend-design] -->|pull request| D[develop]
    B[feature/backend-development] -->|pull request| D
    D -->|pull request, after testing| M[main]
```

| Branch | Meaning |
|---|---|
| `main` | Stable and approved. Nobody commits here directly |
| `develop` | Both parts together, for testing |
| `feature/…` | Daily work of one developer |

**A pull request:** open the repository on GitHub → *Pull requests* → *New pull request* → *base*: `develop`, *compare*: your branch → fill in the list → ask the other developer to review → *Merge*.
Use *Create a merge commit*, not *Squash*, because the feature branches continue afterwards. Do not delete the branch.

**Before merging:**

- [ ] Only the expected files are changed (*Files changed*)
- [ ] The API contract still fits, or both sides were changed together
- [ ] `docker compose exec backend bash tests/run-parallel.sh` passes
- [ ] The changed pages were opened with the roles that use them, also on a narrow window
- [ ] No conflict, no password, no `.env`

**`develop` to `main`:** after both parts were tested together on `develop`.

### When there is a conflict

Git stops and marks the places. Nothing is lost.

```powershell
git status                                  # shows the files
# open each file, keep the right lines, remove the lines with <<<<<<<, ======= and >>>>>>>
git add name-of-the-file
git commit
```

Is it a file of the other developer? Decide together. To give up and return to the state before: `git merge --abort`.

### Never

- `git push --force`: it can delete the work of the other
- `git reset --hard`, `git clean`, or `docker compose down -v` without knowing exactly what gets lost
- Commit `.env`, passwords, certificates, database copies or uploaded documents. Did a password reach GitHub? Change it at once; deleting the file is not enough

## Protecting `main` and `develop`

Only the owner of the repository can do this: *Settings* → *Rules* → *Rulesets* → *New branch ruleset*.

1. Name: `Protect main and develop`. *Enforcement status*: **Active**.
2. *Target branches* → *Add target* → *Include by pattern*: `main`, then once more: `develop`.
3. Switch on *Restrict deletions*, *Block force pushes*, and *Require a pull request before merging* with **1** approval.
4. *Create*.

## Help for the frontend

| Question | Answer |
|---|---|
| Where is a page? | `frontend/pages/<module>/<page>.js`. `assets/js/routes.js` connects the address with the page and its endpoint |
| Do I need to build anything? | No. Save the file and press Ctrl+F5 |
| Colours, spacing, fonts | Variables at the top of `assets/css/style.css`; parts in `components.css`, small screens in `responsive.css` |
| Menu, header, footer | `frontend/components/*.html` |
| Buttons, badges, tables, fields | Ready functions in `assets/js/ui.js`. Use `` html`…` ``: it protects against harmful texts |
| Forms | `<form data-api="POST /assets">` is sent by itself, with token, messages and errors next to the fields |
| Pictures | `frontend/assets/images` |
| A script or font from another website is blocked | On purpose. Store it in `assets/libraries`. Scripts and `onclick` inside HTML are blocked, too |
| What may this user do? | `can('assets.manage')` tells whether to show a button |
| Which values can a status have? | `lists` in the answer of the sign-in; in pages through `cfg` |
| Wrong data or an error 500? | `docker compose logs backend`, then tell the backend developer: page, role, time |

Keep names that JavaScript uses (`id`, `name`, `data-…`) when you change the HTML of a page. Without them, forms and menus stop working.
