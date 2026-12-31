# Web application: setup

The web application needs no build and no Node.js: Nginx serves the files of `frontend/` as they are.

1. Start the containers: [DOCKER-SETUP.md](DOCKER-SETUP.md).
2. Open <http://localhost:8080>. Test accounts for development: [INSTALLATION.md](INSTALLATION.md#test-accounts-never-for-real-use).
3. Change a file in `frontend/`, save, press Ctrl+F5.

| I want to change | File |
|---|---|
| A page | `frontend/pages/<module>/` |
| The address of a page | `frontend/assets/js/routes.js` |
| Menu, header, bell | `frontend/components/` |
| Colours and layout | `frontend/assets/css/` |
| The address of the API | `API_BASE_URL` in `frontend/assets/js/api.js`, nowhere else |

Rules for working together: [DEVELOPMENT-GUIDELINES.md](DEVELOPMENT-GUIDELINES.md). Endpoints: [API-CONTRACT.md](API-CONTRACT.md).
