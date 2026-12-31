# Start here: frontend developer

Your folder is `frontend/`, your branch is `feature/frontend-design`. Nothing needs to be built: HTML, CSS, Bootstrap 5 and JavaScript modules.

## 1. First time

Install [Git](https://git-scm.com/download/win), [Docker Desktop](https://www.docker.com/products/docker-desktop/) and an editor such as VS Code. Start Docker Desktop. Then in PowerShell:

```powershell
git clone https://github.com/chamodmanubasha7/AAIB-Inventory-Ticketing-Management-System-App.git
cd AAIB-Inventory-Ticketing-Management-System-App
git switch feature/frontend-design

git config user.name  "Your Name"
git config user.email "the e-mail address of your GitHub account"

powershell -ExecutionPolicy Bypass -File docker\setup.ps1
docker compose up -d --build --wait
docker compose exec backend php spark migrate
docker compose exec backend php spark db:seed InitialSeeder
docker compose exec backend php spark db:seed DemoSeeder
```

Open <http://localhost:8080>. The accounts for testing, one for each role: [INSTALLATION.md](INSTALLATION.md#test-accounts-never-for-real-use).
Port in use? Use `docker\setup.ps1 -AppPort 8082 -PmaPort 8083` instead, then open port 8082.

You have your own database on your computer. You cannot damage anything of the others.
To push, the owner of the repository must invite you once: *Settings* → *Collaborators* → *Add people*.

## 2. Where is what?

| I want to change | File |
|---|---|
| Colours, fonts, spacing | Variables at the top of `frontend/assets/css/style.css` |
| Buttons, cards, tables, badges | `frontend/assets/css/components.css` |
| Small screens | `frontend/assets/css/responsive.css` |
| Menu, header, footer | `frontend/components/*.html` |
| One page | `frontend/pages/<module>/<page>.js`; `frontend/assets/js/routes.js` shows which address belongs to which file |
| Sign-in page | `frontend/login.html` |
| Pictures | `frontend/assets/images/` |

Save the file and press **Ctrl+F5** in the browser.

**Keep** the `id`, `name` and `data-…` of the HTML: forms and menus need them. More answers: [Help for the frontend](DEVELOPMENT-GUIDELINES.md#help-for-the-frontend).

## 3. Every day

In the morning, get what is new:

```powershell
git switch feature/frontend-design
git pull
git fetch origin
git merge origin/develop
docker compose up -d --build
docker compose exec backend php spark migrate
```

Save your work:

```powershell
git add frontend
git commit -m "style: new look of the dashboard"
git push
```

`git add frontend` takes only your folder, so nothing of the others is changed by accident.

## 4. Hand over your work

GitHub → *Pull requests* → *New pull request* → *base*: `develop`, *compare*: `feature/frontend-design` → *Create* → ask for a review. Do not delete the branch afterwards.

## 5. Please remember

- Change only `frontend/`. You need another field or address from the server? Ask the backend developer and look at [API-CONTRACT.md](API-CONTRACT.md).
- Never commit `.env` or passwords, and never use `git push --force`. The repository is public.
- **The mobile application copies the website.** After a change of the menu, of `routes.js`, or of the fields of a form, tell the developer of the mobile application. Colours and layout can change freely.
