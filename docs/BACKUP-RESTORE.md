# Backup and restore

The full guide with production, restore test and routine is [BACKUP.md](BACKUP.md). In short, on the development computer:

```powershell
docker compose exec backend php spark aaib:backup
```

The backup holds the database and all uploaded files, also photos from phones. Copy it to another drive: [BACKUP.md](BACKUP.md#development-system-windows-powershell).

Not in the backup, and to be kept separately in a safe place: `.env` or `.env.production`, `docker/secrets`, and the signing key of the mobile application (`mobile/android/key.properties` and the key file).
**Without the signing key no update of the installed application is possible.**

After a restore, phones that signed in after the backup have to sign in again.
