# Mobile application: setup

Flutter application in `mobile/`. Android first; the source is prepared for iOS, but an iOS version can only be built and signed on a Mac with Xcode and has not been built.

## 1. What is needed

| Program | Where from |
|---|---|
| Flutter (stable) | <https://docs.flutter.dev/get-started> |
| Android Studio with Android SDK | <https://developer.android.com/studio> |
| The backend in Docker | [DOCKER-SETUP.md](DOCKER-SETUP.md) |

`flutter doctor` must show no problem for *Flutter* and *Android toolchain*. *Visual Studio* is only for Windows programs and not needed.

> **The path of the project must not contain `&`.** Gradle fails with *'Ticketing' is not recognized*. Move the project to a short path, for example `C:\aaib`, or make a second way to the folder (no administrator needed) and work through it:
>
> ```powershell
> New-Item -ItemType Junction -Path D:\AAIB-App -Target "C:\path\to\AAIB Inventory & Ticketing Management System App"
> ```
>
> A folder outside OneDrive is better anyway: OneDrive uploads several GB of build files and can lock them.

## 2. Start in the emulator

Start an emulator in Android Studio (*Device Manager*), then:

```powershell
cd mobile
```

```powershell
flutter pub get
```

```powershell
flutter run --dart-define-from-file=config/development.json
```

`10.0.2.2` in `config/development.json` is this computer, seen from the emulator. If `APP_PORT` in `.env` is not 8080, change the port there too. The accounts are the ones of the web application.

## 3. A real phone

Connect it by USB with *USB debugging* switched on. This leads port 8080 of the phone to this computer; nothing is opened to the network:

```powershell
adb reverse tcp:8080 tcp:8080
```

```powershell
flutter run --dart-define=API_BASE_URL=http://localhost:8080/api/v1/
```

## 4. Tests

```powershell
flutter analyze
```

```powershell
flutter test
```

`flutter test` needs no server. The complete ways of an employee, a technician and an officer, and one visit to every page, run against a real backend. They create records, so use them **only with a development database** that has the accounts of `DemoSeeder`.
`TEST_PASSWORD` is their password from `backend/app/Database/Seeds/DemoSeeder.php`. In the emulator:

```powershell
flutter test integration_test/app_test.dart --dart-define=TEST_PASSWORD=...
```

The same without a phone, on this computer:

```powershell
flutter test test_e2e/computer_test.dart --dart-define=API_BASE_URL=http://localhost:8080/api/v1/ --dart-define=TEST_PASSWORD=...
```

`--name "employee"` runs one of them.

"Too many attempts" after several runs is the protection of the sign-in. Wait five minutes, or in development `docker compose exec backend php spark cache:clear`.

## 5. Push messages (optional)

They need a Firebase project, which only AAIB can create, because it belongs to a Google account and has terms to accept.

1. <https://console.firebase.google.com>: create a project, add an Android app with the package name `lk.gov.aib.aaib_mobile`. Copy the four values of the app (API key, app ID, sender ID, project ID) into a copy of `config/production.example.json` named `config/production.json`. They are not secret, but belong to one installation.
2. *Project settings → Service accounts → Generate new private key*. **This file is secret.** Save it as `docker/secrets/firebase.json` and enter `FIREBASE_KEY_FILE = ./docker/secrets/firebase.json` in `.env`.
3. `docker compose up -d`. The scheduler sends waiting messages every minute (setting `schedule_push`).

iOS also needs an APNs key from an Apple developer account and the capability *Push Notifications* in Xcode.

## 6. Release for Android

1. **Before the first release** AAIB confirms the package name `lk.gov.aib.aaib_mobile`. It can never be changed afterwards.
2. Create the signing key once and keep it safe. Without it, no update can ever be installed:

   ```powershell
   keytool -genkeypair -v -keystore aaib-release.jks -alias aaib -keyalg RSA -keysize 4096 -validity 10000
   ```

3. Write `mobile/android/key.properties`. Git ignores it and the key:

   ```properties
   storeFile=C:/safe/place/aaib-release.jks
   storePassword=...
   keyAlias=aaib
   keyPassword=...
   ```

4. Enter the address of the server in `config/production.json`. It must start with `https://`; otherwise the application only shows a message.
5. Raise `version` in `pubspec.yaml` and in `lib/core/config/app_config.dart`, then build for Google Play (`appbundle`) or for installing directly (`apk`):

   ```powershell
   flutter build appbundle --dart-define-from-file=config/production.json
   ```

Without `key.properties` the result is unsigned and cannot be installed. That is on purpose.

The icon is a plain equipment box. For the logo of AAIB, replace `ic_launcher*` in `mobile/android/app/src/main/res` and, for iOS, `AppIcon.appiconset`, which still holds the icon of Flutter.

## 7. Codes on equipment

The scanner reads QR codes and barcodes whose content is the **asset number** or the **serial number**, nothing else. The system itself does not print labels. The number can also be typed in.

## 8. Problems

| What you see | What to do |
|---|---|
| "The system cannot be reached" | Is <http://localhost:8080/api/v1/health> open in the browser? Right port in `config/development.json`? On a real phone: `adb reverse` again after every reconnect |
| *'Ticketing' is not recognized* | See the note in section 1 |
| "This build has no secure server address" | Release build without an `https://` address |
| No push messages | Section 5; in the emulator only images with Google APIs receive them |
