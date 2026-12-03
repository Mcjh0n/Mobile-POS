# Android release build

## App identity

- Display name: **JRT Sales**
- Application ID: `com.example.pos_mobile`
- Current version: `1.0.0+1` (`versionName` 1.0.0, `versionCode` 1)
- Launcher artwork: `android/app/src/main/res/mipmap-*/ic_launcher.png`

The application ID is already used by installed copies, so keep it unchanged
for updates. It is a generic package ID; changing it later would make Android
treat the app as a different app rather than an update.

## One-time release signing setup

The release keystore is stored outside the project at
`%USERPROFILE%\keys\jrt-motorparts.jks` (on the current PC:
`C:\Users\John Mark Fuentes\keys\jrt-motorparts.jks`). Create it and configure
local Gradle credentials by running this from the project root in PowerShell:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\setup_release_signing.ps1
```

The script asks for the signing alias, keystore password, and key password in
that terminal. Passwords are hidden while typed and are never printed. It
writes the local-only `android/key.properties`; `.gitignore` excludes that file
and `*.jks`/`*.keystore` files. Do not commit the properties file or copy it to
an unsecured location.

Back up these signing details securely:

1. `%USERPROFILE%\keys\jrt-motorparts.jks`
2. The alias, keystore password, and private-key password (for example, in a
   password manager).

Losing the keystore or its credentials means you cannot sign an update for
this installed app. Reinstalling a differently signed copy requires erasing
the app's local data first. Keep the generated `build/symbols` directory too;
it is needed to retrace crash reports from this obfuscated build.

## Build and verify

The standard release preparation and build commands are:

```powershell
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols
```

The 64-bit ARM APK is created at
`build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`. Install it over an
existing copy with Android Platform Tools connected to the phone:

```powershell
adb install -r .\build\app\outputs\flutter-apk\app-arm64-v8a-release.apk
```

Other ABI-specific APKs are written beside it. Keep the `build/symbols`
directory with the release archive and keep the keystore separately.

## Version updates

Change the `version:` line in `pubspec.yaml`, using
`major.minor.patch+buildNumber` (for example, `1.0.1+2`). Increase the build
number for every release. Keep the same application ID and sign every update
with the same `%USERPROFILE%\keys\jrt-motorparts.jks` and alias. Back up POS data before
installing an update. A different key or application ID cannot update the
existing installation while preserving its local data.

## Phone release checklist

- First login and PIN change; recovery code setup.
- Add a product, receive stock, and scan a barcode.
- Complete a sale; test printing on the paired printer and share a receipt.
- Export Excel; create and restore a backup.
- Verify cashier login limits and cashier permissions.
- Restart the app and confirm products, sales, and settings remain available.
