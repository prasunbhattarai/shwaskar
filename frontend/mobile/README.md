# Shwaskar phone app

The app for health workers, in Flutter. It was moved over from the earlier prototype and cut down to Sprint 1.

- Log in and log out, with one active device for each account
- Patient list with search
- Add, edit and delete a patient, with a warning about possible duplicates
- Settings: change password and app lock with a PIN

The app needs a connection to the server. Saving offline comes in Sprint 4 and Nepali in Sprint 7.

## Run it

You need Flutter 3.50.4, the Android SDK and the [backend](../../backend/README.md) running on port 8000. Connect an Android phone by USB with USB debugging on, then from the project folder:

```
.\run_dev.ps1
```

If Flutter 3.50.4 is not the one on your PATH, add `-FlutterSdk C:\path\to\flutter`.

By hand:

```
adb reverse tcp:8000 tcp:8000
flutter pub get
flutter run
```

## Server address

A debug build looks for the server on the USB link, then on the address in `DEV_LAN_API_URL`, then on the Android emulator's address. To set one address:

```
flutter run --dart-define=API_BASE_URL=https://api.example.org/api/v1
```

A release build only accepts HTTPS, so it always needs `API_BASE_URL`.

## Check and build

```
dart format lib
flutter analyze
flutter build apk --debug
```

## Folders

| Folder | What is in it |
|---|---|
| `lib/data` | API client, patient and login data, local preferences |
| `lib/l10n` | All text shown in the app |
| `lib/screens` | One file for each screen |
| `lib/theme` | Colours and styles |
| `lib/widgets` | Shared parts |
