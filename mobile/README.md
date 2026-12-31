# AAIB Inventory & Ticketing: mobile application

The website as a phone application (Flutter): same menu, pages, colours and rules. It uses the same server, through `/api/v1/`. How it is built: [docs/PROJECT-ARCHITECTURE.md](../docs/PROJECT-ARCHITECTURE.md#mobile-application).

```powershell
flutter pub get
flutter run --dart-define-from-file=config/development.json
```

The folder must not have `&` in its path. Setup, tests, push messages and releases: [docs/MOBILE-SETUP.md](../docs/MOBILE-SETUP.md).
