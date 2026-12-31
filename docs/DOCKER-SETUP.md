# Docker setup

Everything about containers, settings and problems: [INSTALLATION.md](INSTALLATION.md). For a server: [DEPLOYMENT.md](DEPLOYMENT.md). In short, in PowerShell in the project folder:

```powershell
powershell -ExecutionPolicy Bypass -File docker\setup.ps1
```

```powershell
docker compose up -d --build
```

```powershell
docker compose exec backend php spark migrate
```

| Address on this computer | What |
|---|---|
| <http://localhost:8080> | Web application, and the API under `/api/` and `/api/v1/` |
| <http://localhost:8081> | phpMyAdmin, only in development |
| `127.0.0.1:3311` | MySQL for programs on this computer, never open to the network |

The numbers are `APP_PORT`, `PMA_PORT` and `DB_HOST_PORT` in `.env`.

**Moved the project folder?** The containers still look at the old place and become `unhealthy`. Run `docker compose up -d` in the new folder; the data is in volumes and stays.

**Never use `docker compose down -v`.** It deletes the database and all uploaded files.
